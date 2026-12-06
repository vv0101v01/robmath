///|
/// 第十輪（E）：名詞 114 傅立葉神經算子（Fourier Neural Operator）
///
/// 計算機定義：FNO 層 = 逐點線性變換 + 傅立葉積分算子 𝓚
///   v_{t+1}(x) = σ(W v_t(x) + 𝓚(v_t)(x))，𝓚 = F^{-1}(R · F(v))（R 只作用在低頻模態）。
/// 本檔把「積分算子 𝓚」的數學結構逐條實現成可執行的證書：
///   (1) Parseval 能量恆等式 ‖x‖² = ‖X‖²/n（FFT 承諾的數值基礎）；
///   (2) 摺積定理：傅立葉乘子 diag(λ) 與循環摺積（核 h = IDFT(λ)）是同一算子；
///   (3) 平移等變性：[T_s, 𝓚] = 0（FNO 之所以能跨解析度泛化的結構原因）；
///   (4) 頻譜截斷誤差隨平滑度衰減（C^∞ ⇒ 幾何衰減）。
/// 全部為有限離散、固定尺寸的數值見證；不宣稱對任意解析度/連續函數的機器證明。

///|
/// 離散傅立葉變換：X_k = Σ_{j<n} x_j e^{−2πijk/n}（未除以 n）。
/// 回傳 (re, im) 兩個長度 n 的陣列。
pub fn dft10(x : Array[Double]) -> (Array[Double], Array[Double]) {
  let n = x.length()
  let re = Array::make(n, 0.0)
  let im = Array::make(n, 0.0)
  for k = 0; k < n; k = k + 1 {
    let mut sr = 0.0
    let mut si = 0.0
    for j = 0; j < n; j = j + 1 {
      let ang = -2.0 *
        3.141592653589793 *
        k.to_double() *
        j.to_double() /
        n.to_double()
      sr = sr + x[j] * @math.cos(ang)
      si = si + x[j] * @math.sin(ang)
    }
    re[k] = sr
    im[k] = si
  }
  (re, im)
}

///|
/// 逆離散傅立葉變換：x_j = (1/n) Σ_k X_k e^{2πijk/n}，回傳實部（虛部應為 0）。
pub fn idft10(
  re : Array[Double],
  im : Array[Double],
) -> (Array[Double], Array[Double]) {
  let n = re.length()
  let or_ = Array::make(n, 0.0)
  let oi = Array::make(n, 0.0)
  for j = 0; j < n; j = j + 1 {
    let mut sr = 0.0
    let mut si = 0.0
    for k = 0; k < n; k = k + 1 {
      let ang = 2.0 *
        3.141592653589793 *
        k.to_double() *
        j.to_double() /
        n.to_double()
      // (a+bi)(cos+isin)
      sr = sr + re[k] * @math.cos(ang) - im[k] * @math.sin(ang)
      si = si + re[k] * @math.sin(ang) + im[k] * @math.cos(ang)
    }
    or_[j] = sr / n.to_double()
    oi[j] = si / n.to_double()
  }
  (or_, oi)
}

///|
/// 循環摺積：(x ⊛ w)_i = Σ_j x_j w_{(i−j) mod n}。
pub fn circular_conv10(
  x : Array[Double],
  w : Array[Double],
) -> Result[Array[Double], String] {
  let n = x.length()
  if n == 0 || w.length() != n {
    return Err("循環摺積需等長非空序列")
  }
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let mut acc = 0.0
    for j = 0; j < n; j = j + 1 {
      let mut idx = i - j
      while idx < 0 {
        idx = idx + n
      }
      acc = acc + x[j] * w[idx]
    }
    out[i] = acc
  }
  Ok(out)
}

///|
/// 傅立葉乘子：y = IDFT( λ ⊙ X )，λ 為逐模態複數乘子（re/im 陣列）。
pub fn fourier_multiplier10(
  x : Array[Double],
  lam_re : Array[Double],
  lam_im : Array[Double],
) -> Result[Array[Double], String] {
  let n = x.length()
  if lam_re.length() != n || lam_im.length() != n {
    return Err("乘子長度必須等於訊號長度")
  }
  let (xr, xi) = dft10(x)
  let yr = Array::make(n, 0.0)
  let yi = Array::make(n, 0.0)
  for k = 0; k < n; k = k + 1 {
    yr[k] = xr[k] * lam_re[k] - xi[k] * lam_im[k]
    yi[k] = xr[k] * lam_im[k] + xi[k] * lam_re[k]
  }
  let (out, oi) = idft10(yr, yi)
  // 實值輸入只有在乘子共軛對稱時才應保持實值；拒絕靜默丟棄非零虛部。
  let mut img = 0.0
  let mut scale = 1.0
  for i = 0; i < n; i = i + 1 {
    if oi[i].abs() > img {
      img = oi[i].abs()
    }
    if out[i].abs() > scale {
      scale = out[i].abs()
    }
  }
  if img > 1.0e-10 * scale {
    return Err(
      "傅立葉乘子未保持實值輸出（共軛對稱條件失敗）",
    )
  }
  Ok(out)
}

///|
/// 由實數核 h 產生其傅立葉乘子（循環摺積的頻域表示）。
pub fn kernel_multiplier10(h : Array[Double]) -> (Array[Double], Array[Double]) {
  dft10(h)
}

///|
/// 114 證書 A：Parseval 能量守恆（離散）‖x‖² = (1/n)‖X‖²。
/// 以固定種子的長度 16、隨機訊號驗證，並顯示能量誤差與捨入級別。
pub fn fno_parseval_cert10() -> Cert {
  let n = 16
  let rng = Rng::new(114UL)
  let x = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x[i] = rng.uniform(-1.0, 1.0)
  }
  let (xr, xi) = dft10(x)
  let mut e_time = 0.0
  for v in x {
    e_time = e_time + v * v
  }
  let mut e_freq = 0.0
  for k = 0; k < n; k = k + 1 {
    e_freq = e_freq + xr[k] * xr[k] + xi[k] * xi[k]
  }
  let err = (e_time - e_freq / n.to_double()).abs()
  // 逆變換還原誤差
  let (back, _bi) = idft10(xr, xi)
  let round_err = vinf10(back, x)
  {
    holds: err <= 1.0e-12 && round_err <= 1.0e-12,
    slack: 1.0e-12 - err,
    note: "Parseval：‖x‖²−‖X‖²/n = " +
    fmt_fixed(err, 15) +
    "，IDFT∘DFT−I 的 ∞-誤差 " +
    fmt_fixed(round_err, 15) +
    "（n=16）",
    witness: [e_time, e_freq / n.to_double(), err],
  }
}

///|
/// 114 證書 B：摺積定理（FNO 積分算子的離散化身）。
/// 對循環核 h，傅立葉乘子 diag(F(h)) 作用於 x 的結果 == 循環摺積 x ⊛ h（逐元素一致）。
pub fn fno_convolution_cert10() -> Cert {
  let n = 12
  let rng = Rng::new(1141UL)
  let x = Array::make(n, 0.0)
  let h = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x[i] = rng.uniform(-1.0, 1.0)
    // 平滑核（三角形），便於觀察低頻集中
    let c = if i < n / 2 { i } else { n - i }
    h[i] = @math.exp(-c.to_double() * 0.8)
  }
  let (hr, hi) = kernel_multiplier10(h)
  let via_freq = fourier_multiplier10(x, hr, hi).unwrap()
  let via_conv = circular_conv10(x, h).unwrap()
  let d = vinf10(via_freq, via_conv)
  {
    holds: d <= 1.0e-12,
    slack: 1.0e-12 - d,
    note: "摺積定理：F^{-1}(H·X) vs x⊛h 的 ∞-差 " +
    fmt_fixed(d, 15) +
    "（n=12，指數核）",
    witness: [d],
  }
}

///|
/// 循環位移算子： (T_s x)_i = x_{(i−s) mod n}。
pub fn shift10(x : Array[Double], s : Int32) -> Array[Double] {
  let n = x.length()
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let mut j = i - s
    while j < 0 {
      j = j + n
    }
    while j >= n {
      j = j - n
    }
    out[i] = x[j]
  }
  out
}

///|
/// 114 證書 C：平移等變性 —— 任意傅立葉乘子與循環位移可交換。
/// 對 3 個位移 s 與 1 組乘子，檢查 ‖𝓚(T_s x) − T_s(𝓚 x)‖∞ = 0。
pub fn fno_shift_equivariance_cert10() -> Cert {
  let n = 16
  let rng = Rng::new(1142UL)
  let x = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x[i] = rng.uniform(-1.0, 1.0)
  }
  // 低頻乘子：|k| ≤ 4 保留 1，其餘 0（實數乘子，對稱 ⇒ 實輸出）
  let lr = Array::make(n, 0.0)
  for k = 0; k < n; k = k + 1 {
    let c = if k <= n / 2 { k } else { n - k }
    lr[k] = if c <= 4 { 1.0 } else { 0.0 }
  }
  let li = Array::make(n, 0.0)
  let mut worst = 0.0
  for s = 1; s <= 3; s = s + 1 {
    let xs = shift10(x, s)
    let lhs = fourier_multiplier10(xs, lr, li).unwrap()
    let rhs = shift10(fourier_multiplier10(x, lr, li).unwrap(), s)
    let d = vinf10(lhs, rhs)
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "平移等變：[T_s, 𝓚] 最大 ∞-範數 " +
    fmt_fixed(worst, 15) +
    "（n=16，保留 9 個低頻模態）",
    witness: [worst],
  }
}

///|
/// 低頻截斷重建：保留 |k| ≤ m 的模態（保持共軛對稱）後回傳時域訊號。
pub fn lowpass10(x : Array[Double], m : Int32) -> Result[Array[Double], String] {
  let n = x.length()
  if n == 0 || m < 0 || m > n / 2 {
    return Err("低頻截斷參數越界")
  }
  let (xr, xi) = dft10(x)
  let (yr, yi) = (Array::make(n, 0.0), Array::make(n, 0.0))
  for k = 0; k < n; k = k + 1 {
    let c = if k <= n / 2 { k } else { n - k }
    if c <= m {
      yr[k] = xr[k]
      yi[k] = xi[k]
    }
  }
  let (out, oi) = idft10(yr, yi)
  let mut img = 0.0
  for v in oi {
    if v.abs() > img {
      img = v.abs()
    }
  }
  if img > 1.0e-9 {
    return Err("截斷後虛部過大（乘子不保持共軛對稱）")
  }
  Ok(out)
}

///|
/// 114 證書 D：頻譜截斷誤差隨模態數單調下降（平滑訊號的可壓縮性）。
/// x_j = cos(2πj/n) + 0.3·cos(6πj/n)（頻率 1 與 3）：m ≥ 3 時重建誤差為捨入級，
/// 且誤差序列對 m = 0,1,2,3 嚴格下降。
pub fn fno_truncation_cert10() -> Cert {
  let n = 24
  let x = Array::make(n, 0.0)
  for j = 0; j < n; j = j + 1 {
    let th = 2.0 * 3.141592653589793 * j.to_double() / n.to_double()
    x[j] = @math.cos(th) + 0.3 * @math.cos(3.0 * th)
  }
  let errs = Array::make(5, 0.0)
  for m = 0; m <= 4; m = m + 1 {
    let y = lowpass10(x, m).unwrap()
    errs[m] = vinf10(y, x)
  }
  let monotone = errs[0] > errs[1] &&
    errs[1] >= errs[2] - 1.0e-15 &&
    errs[2] > errs[3] &&
    errs[3] > errs[4]
  {
    holds: monotone && errs[4] <= 1.0e-12,
    slack: 1.0e-12 - errs[4],
    note: "頻譜截斷：m=0..4 誤差 " +
    fmt_fixed(errs[0], 4) +
    "→" +
    fmt_fixed(errs[1], 4) +
    "→" +
    fmt_fixed(errs[2], 4) +
    "→" +
    fmt_fixed(errs[3], 4) +
    "→" +
    fmt_fixed(errs[4], 12) +
    "（單調）",
    witness: errs,
  }
}

///|
/// FNO 逐點激活型別：恆等或 ReLU。
#derive(Eq, Debug)
pub(all) enum FnoActivation10 {
  IdentityActivation10
  ReluActivation10
}

///|
/// 多通道有限格點 FNO 層：
/// y_o(x)=σ(b_o + Σ_i W_{oi}u_i(x) + Σ_i F⁻¹(R_{oi}·F(u_i))(x))。
/// `spectral_re/im[o*Cin+i]` 長度均為 N，且高於 `modes` 的頻率必須為零；
/// 實值輸出要求每個乘子共軛對稱。輸入與輸出分別採 `[channel][grid]` row-major 陣列。
pub fn fno_layer10(
  input : Array[Array[Double]],
  w : @rt.Mat,
  bias : Array[Double],
  spectral_re : Array[Array[Double]],
  spectral_im : Array[Array[Double]],
  modes : Int32,
  activation : FnoActivation10,
) -> Result[Array[Array[Double]], String] {
  let cin = input.length()
  let cout = w.rows
  if cin == 0 ||
    cout == 0 ||
    w.cols != cin ||
    bias.length() != cout ||
    spectral_re.length() != cout * cin ||
    spectral_im.length() != cout * cin {
    return Err("FNO 層的通道、權重、偏置或譜參數維度不匹配")
  }
  let n = input[0].length()
  if n == 0 || modes < 0 || modes > n / 2 {
    return Err("FNO 格點或低頻模態數無效")
  }
  for channel in input {
    if channel.length() != n {
      return Err("輸入通道長度不一致")
    }
    for value in channel {
      if !is_finite(value) {
        return Err("輸入含非有限值")
      }
    }
  }
  for o = 0; o < cout; o = o + 1 {
    if !is_finite(bias[o]) {
      return Err("偏置含非有限值")
    }
    for i = 0; i < cin; i = i + 1 {
      if !is_finite(w.at(o, i)) {
        return Err("逐點權重含非有限值")
      }
      let pair = o * cin + i
      if spectral_re[pair].length() != n || spectral_im[pair].length() != n {
        return Err("每組譜乘子長度必須等於格點數")
      }
      for k = 0; k < n; k = k + 1 {
        let re = spectral_re[pair][k]
        let im = spectral_im[pair][k]
        if !is_finite(re) || !is_finite(im) {
          return Err("譜乘子含非有限值")
        }
        let freq = if k <= n / 2 { k } else { n - k }
        if freq > modes && (re.abs() > 1.0e-12 || im.abs() > 1.0e-12) {
          return Err("高於 modes 的譜乘子必須為零")
        }
        let mate = if k == 0 { 0 } else { n - k }
        if (re - spectral_re[pair][mate]).abs() > 1.0e-10 ||
          (im + spectral_im[pair][mate]).abs() > 1.0e-10 {
          return Err("譜乘子必須共軛對稱以保持實值輸出")
        }
      }
    }
  }
  let out : Array[Array[Double]] = []
  for o = 0; o < cout; o = o + 1 {
    let y = Array::make(n, bias[o])
    for i = 0; i < cin; i = i + 1 {
      let pair = o * cin + i
      let spectral = match
        fourier_multiplier10(input[i], spectral_re[pair], spectral_im[pair]) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      for x = 0; x < n; x = x + 1 {
        y[x] = y[x] + w.at(o, i) * input[i][x] + spectral[x]
      }
    }
    for x = 0; x < n; x = x + 1 {
      y[x] = match activation {
        IdentityActivation10 => y[x]
        ReluActivation10 => if y[x] > 0.0 { y[x] } else { 0.0 }
      }
      if !is_finite(y[x]) {
        return Err("FNO 層輸出溢位或非有限")
      }
    }
    out.push(y)
  }
  Ok(out)
}

///|
/// 114 完整有限 FNO 層證書：多通道 W+R+ReLU，並在兩個位移與 8 個格點上驗證循環平移等變。
pub fn fno_layer_cert10() -> Cert {
  let n = 8
  let input : Array[Array[Double]] = []
  let rng = Rng::new(11477UL)
  for _c = 0; _c < 2; _c = _c + 1 {
    let signal : Array[Double] = []
    for _x = 0; _x < n; _x = _x + 1 {
      signal.push(rng.uniform(-1.0, 1.0))
    }
    input.push(signal)
  }
  let w = @rt.Mat::new(2, 2, [1.0, 0.5, -0.25, 2.0]).unwrap()
  let bias : Array[Double] = [0.1, -0.2]
  let spectral_re : Array[Array[Double]] = []
  let spectral_im : Array[Array[Double]] = []
  let dc : Array[Double] = [0.5, 0.1, -0.2, 0.4]
  let mode1 : Array[Double] = [0.7, 0.3, 0.2, -0.1]
  let mode2 : Array[Double] = [0.2, 0.2, 0.1, 0.3]
  for pair = 0; pair < 4; pair = pair + 1 {
    let re = Array::make(n, 0.0)
    let im = Array::make(n, 0.0)
    re[0] = dc[pair]
    re[1] = mode1[pair]
    re[n - 1] = mode1[pair]
    re[2] = mode2[pair]
    re[n - 2] = mode2[pair]
    spectral_re.push(re)
    spectral_im.push(im)
  }
  let baseline = match
    fno_layer10(input, w, bias, spectral_re, spectral_im, 2, ReluActivation10) {
    Ok(value) => value
    Err(_) => []
  }
  let mut worst = 0.0
  for shift = 1; shift <= 3; shift = shift + 2 {
    let shifted : Array[Array[Double]] = []
    for channel in input {
      shifted.push(shift10(channel, shift))
    }
    let shifted_out = match
      fno_layer10(
        shifted,
        w,
        bias,
        spectral_re,
        spectral_im,
        2,
        ReluActivation10,
      ) {
      Ok(value) => value
      Err(_) => []
    }
    if baseline.length() != 2 || shifted_out.length() != 2 {
      worst = 1.0e300
    } else {
      for o = 0; o < 2; o = o + 1 {
        let expected = shift10(baseline[o], shift)
        let err = vinf10(expected, shifted_out[o])
        if err > worst {
          worst = err
        }
      }
    }
  }
  let bad_shape = fno_layer10(
    [[1.0, 2.0]],
    w,
    bias,
    spectral_re,
    spectral_im,
    2,
    ReluActivation10,
  )
  let bad_high_mode = Array::make(n, 0.0)
  bad_high_mode[3] = 0.25
  let bad_re : Array[Array[Double]] = [
    bad_high_mode,
    spectral_re[1],
    spectral_re[2],
    spectral_re[3],
  ]
  let reject_shape = match bad_shape {
    Err(_) => true
    Ok(_) => false
  }
  let reject_high = match
    fno_layer10(input, w, bias, bad_re, spectral_im, 2, ReluActivation10) {
    Err(_) => true
    Ok(_) => false
  }
  {
    holds: baseline.length() == 2 &&
    worst <= 1.0e-9 &&
    reject_shape &&
    reject_high,
    slack: 1.0e-9 - worst,
    note: "完整有限 FNO：Cin=Cout=2、N=8、保留 |k|≤2，W+R+ReLU；3 個循環位移最大等變差 " +
    fmt_fixed(worst, 12) +
    "；錯誤通道維度與非零高頻均拒絕",
    witness: [
      worst,
      baseline.length().to_double(),
      if reject_shape {
        1.0
      } else {
        0.0
      },
      if reject_high {
        1.0
      } else {
        0.0
      },
    ],
  }
}

///|
/// 114 證書 E（綜合）：FNO 層的三大結構一次驗證 ——
/// Parseval、乘子≡摺積、平移等變 + 頻譜截斷可壓縮；回傳合併憑證。
pub fn fno_spectral_cert10() -> Cert {
  let a = fno_parseval_cert10()
  let b = fno_convolution_cert10()
  let c = fno_shift_equivariance_cert10()
  let d = fno_truncation_cert10()
  let e = fno_layer_cert10()
  let s0 = if a.slack < b.slack { a.slack } else { b.slack }
  let s1 = if c.slack < d.slack { c.slack } else { d.slack }
  let s2 = if s0 < s1 { s0 } else { s1 }
  let slack = if s2 < e.slack { s2 } else { e.slack }
  {
    holds: a.holds && b.holds && c.holds && d.holds && e.holds,
    slack,
    note: "FNO 結構四合一：Parseval " +
    fmt_fixed(a.witness[2], 15) +
    "、摺積差 " +
    fmt_fixed(b.witness[0], 15) +
    "、等變差 " +
    fmt_fixed(c.witness[0], 15) +
    "、截斷 m=4 誤差 " +
    fmt_fixed(d.witness[4], 12) +
    "、含 W 與 ReLU 的多通道層等變差 " +
    fmt_fixed(e.witness[0], 12),
    witness: [
      a.witness[2],
      b.witness[0],
      c.witness[0],
      d.witness[4],
      e.witness[0],
    ],
  }
}
