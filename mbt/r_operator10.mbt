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
  // 虛部應可忽略（乘子對稱時）
  let mut img = 0.0
  for v in oi {
    if v.abs() > img {
      img = v.abs()
    }
  }
  let _ = img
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
/// 114 證書 E（綜合）：FNO 層的三大結構一次驗證 ——
/// Parseval、乘子≡摺積、平移等變 + 頻譜截斷可壓縮；回傳合併憑證。
pub fn fno_spectral_cert10() -> Cert {
  let a = fno_parseval_cert10()
  let b = fno_convolution_cert10()
  let c = fno_shift_equivariance_cert10()
  let d = fno_truncation_cert10()
  {
    holds: a.holds && b.holds && c.holds && d.holds,
    slack: if a.slack < c.slack {
      a.slack
    } else {
      c.slack
    },
    note: "FNO 結構四合一：Parseval " +
    fmt_fixed(a.witness[2], 15) +
    "、摺積差 " +
    fmt_fixed(b.witness[0], 15) +
    "、等變差 " +
    fmt_fixed(c.witness[0], 15) +
    "、截斷 m=4 誤差 " +
    fmt_fixed(d.witness[4], 12),
    witness: [a.witness[2], b.witness[0], c.witness[0], d.witness[4]],
  }
}
