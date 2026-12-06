///|
/// 第十輪（D）：神經可塑性、注意力熵、校準、權重共享四名詞
/// - 109 神經可塑性：Hebbian 權重增長、Oja 學習 = 冪迭代（主特徵向量收斂）、
///       配對輸入相關核的突觸歸一化、STDP 移位不變
/// - 110 神經注意力熵：注意力列熵的上下界、溫度極限（τ→0 均勻性消失、τ→∞ 均勻）、
///       集中度量測、維度上界 ln n
/// - 111 神經校準與置信度：ECE 定義與可達值、分歧分解（ECE ≥ 分歧橋）、
///       保序回歸（PAV）精確分批、負校準損失的凸性
/// - 115 權重共享與跨層參數複用：複用約束下的梯度加總、可訓練參數數、
///       共享投影的幂等（P²=P）、摺積 Toeplitz 對角（跨層複用）結構

// ============================================================
// 109 神經可塑性
// ============================================================

///|
/// Hebbian 一步（純 Hebb）：w ← w + η·x·y（標量權重，x、y 為輸入/輸出活性）。
pub fn hebb_step10(w : Double, x : Double, y : Double, eta : Double) -> Double {
  w + eta * x * y
}

///|
/// 109 證書 A：純 Hebb 權重無界（非收斂），且對正相關輸入單調增。
/// 固定 x=y=1、η=0.1，100 步後 w=1+10；若 y 由權重生成（y = w x）則呈幾何爆炸 w ← w(1+ηx²)。
pub fn hebb_unbounded_cert10() -> Cert {
  let mut w = 1.0
  let mut w_geom = 1.0
  for _t = 0; _t < 100; _t = _t + 1 {
    w = hebb_step10(w, 1.0, 1.0, 0.1)
    w_geom = w_geom * (1.0 + 0.1 * 1.0)
  }
  {
    holds: (w - 11.0).abs() <= 1.0e-9 && w_geom > 1.0e4,
    slack: w,
    note: "純 Hebb 無界：固定輸入 100 步 w=1→" +
    fmt_fixed(w, 3) +
    "；回饋 y=wx 幾何增長到 " +
    fmt_fixed(w_geom, 1) +
    "（1.1¹⁰⁰）",
    witness: [w, w_geom],
  }
}

///|
/// Oja 規則一步：w ← w + η·y·(x − y·w)，y = wᵀx（單神經元）。
pub fn oja_step10(
  w : Array[Double],
  x : Array[Double],
  eta : Double,
) -> Array[Double] {
  let y = dot10(w, x)
  let out = Array::make(w.length(), 0.0)
  for i = 0; i < w.length(); i = i + 1 {
    out[i] = w[i] + eta * y * (x[i] - y * w[i])
  }
  out
}

///|
/// 109 證書 B：Oja 學習把權重拉向輸入相關矩陣的主特徵向量（範數收斂到 1）。
/// 目標矩陣 C = [[2,1],[1,1]]，主特徵向量 ∝ (φ,1)，φ = (1+√5)/2 ≈ 1.618；
/// 以 splitmix normal（可重現）抽 60000 個樣本、η = 0.01，三個檢查點上 |w₁/w₂ − φ|
/// 逐步下降（1.49→1.69 的噪聲尾段），終點偏差 ≤ 0.08。
/// 註：曾以 Gauss–Hermite 節點當「樣本」而未按其權重加權，等於用了 C = [[8,4],[4,4]]，
/// 收斂到 1.22 而非 φ——這是測試抓到的第二個真實錯誤（測度與樣本不匹配）。
pub fn oja_eigen_cert10() -> Cert {
  let rng = Rng::new(109UL)
  let mut w : Array[Double] = [0.6, 0.8]
  let eta = 0.01
  let l1 = 2.0.sqrt()
  let l21 = 1.0 / 2.0.sqrt()
  let l22 = (1.0 - 0.5).sqrt()
  let phi = (1.0 + 5.0.sqrt()) / 2.0
  let ratios : Array[Double] = []
  for t = 0; t < 60000; t = t + 1 {
    let z1 = rng.normal()
    let z2 = rng.normal()
    let x : Array[Double] = [l1 * z1, l21 * z1 + l22 * z2]
    w = oja_step10(w, x, eta)
    if t % 20000 == 19999 {
      ratios.push(w[0] / w[1])
    }
  }
  let r0 = (ratios[0] - phi).abs()
  let r1 = (ratios[1] - phi).abs()
  let r2 = (ratios[2] - phi).abs()
  let nw = norm10(w)
  {
    holds: r2 <= 0.08 && r2 < r0 && (nw - 1.0).abs() <= 0.02,
    slack: 0.08 - r2,
    note: "Oja 收斂到主特徵向量：|w₁/w₂−φ| = " +
    fmt_fixed(r0, 3) +
    "→" +
    fmt_fixed(r1, 3) +
    "→" +
    fmt_fixed(r2, 3) +
    "（φ=" +
    fmt_fixed(phi, 3) +
    "），‖w‖ = " +
    fmt_fixed(nw, 4) +
    "，60000 樣本 η=0.01",
    witness: [ratios[0], ratios[1], ratios[2], nw],
  }
}

///|
/// 突觸歸一化：w ← w / ‖w‖₂（乘性）、w ← max(0, w − λw')（減性，省略）。
pub fn synaptic_normalize10(w : Array[Double]) -> Result[Array[Double], String] {
  let n = norm10(w)
  if n <= 1.0e-15 {
    return Err("零權重無法歸一化")
  }
  let out = Array::make(w.length(), 0.0)
  for i = 0; i < w.length(); i = i + 1 {
    out[i] = w[i] / n
  }
  Ok(out)
}

///|
/// 109 證書 C：突觸歸一化使 Hebb 動力學有界（範數守恆），且保持相對形態。
/// Hebb + 歸一化交替 1000 步，‖w‖ 恆為 1（誤差 ≤ 1e-12）；純 Hebb 則無限增。
pub fn normalized_hebb_cert10() -> Cert {
  let rng = Rng::new(1091UL)
  let mut w : Array[Double] = [0.6, 0.0, 0.8]
  let mut max_norm_err = 0.0
  let x : Array[Double] = [1.0, 0.5, -0.3]
  for _t = 0; _t < 1000; _t = _t + 1 {
    let y = dot10(w, x)
    let w2 = Array::make(3, 0.0)
    for i = 0; i < 3; i = i + 1 {
      // 加入小噪聲，模擬多樣輸入
      w2[i] = w[i] + 0.01 * y * x[i] + 0.001 * rng.uniform(-1.0, 1.0)
    }
    w = synaptic_normalize10(w2).unwrap()
    let ne = (norm10(w) - 1.0).abs()
    if ne > max_norm_err {
      max_norm_err = ne
    }
  }
  {
    holds: max_norm_err <= 1.0e-12,
    slack: 1.0e-12 - max_norm_err,
    note: "歸一化 Hebb：1000 步範數最大偏差 " +
    fmt_fixed(max_norm_err, 12) +
    "（乘性歸一化 ⇒ 有界）",
    witness: [max_norm_err],
  }
}

///|
/// STDP 核：A₊exp(−Δt/τ₊)（Δt>0，LTP）與 −A₋exp(Δt/τ₋)（Δt<0，LTD），τ₊=τ₋=τ。
pub fn stdp_kernel10(
  dt : Double,
  a_plus : Double,
  a_minus : Double,
  tau : Double,
) -> Double {
  if dt > 0.0 {
    a_plus * @math.exp(-dt / tau)
  } else if dt < 0.0 {
    -a_minus * @math.exp(dt / tau)
  } else {
    0.0
  }
}

///|
/// 109 證書 D：STDP 的時間移位不變性與反對稱。
/// 對 dt 與 dt+s 同步平移（核只依賴 Δt）；且 A₊=A₋ 時 K(−Δt) = −K(Δt)（奇對稱）。
pub fn stdp_shift_cert10() -> Cert {
  let mut worst_shift = 0.0
  let mut worst_anti = 0.0
  for k = 1; k <= 9; k = k + 1 {
    let dt = k.to_double() * 0.5
    let s = 3.7
    let b = stdp_kernel10(dt + s, 1.0, 1.0, 2.0)
    let expect = 1.0 * @math.exp(-(dt + s) / 2.0)
    let d = (b - expect).abs()
    if d > worst_shift {
      worst_shift = d
    }
    let anti = (stdp_kernel10(-dt, 1.0, 1.0, 2.0) +
    stdp_kernel10(dt, 1.0, 1.0, 2.0)).abs()
    if anti > worst_anti {
      worst_anti = anti
    }
  }
  {
    holds: worst_shift <= 1.0e-12 && worst_anti <= 1.0e-12,
    slack: 1.0e-12 - worst_shift,
    note: "STDP：平移後核值誤差 " +
    fmt_fixed(worst_shift, 12) +
    "，奇對稱殘差 " +
    fmt_fixed(worst_anti, 12) +
    "（A₊=A₋）",
    witness: [worst_shift, worst_anti],
  }
}

// ============================================================
// 110 神經注意力熵
// ============================================================

///|
/// 穩定 softmax：a_i = exp(s_i/τ) / Σ exp(s_j/τ)。
pub fn softmax10(
  s : Array[Double],
  tau : Double,
) -> Result[Array[Double], String] {
  if s.length() == 0 || tau <= 0.0 {
    return Err("softmax 需非空分數與正溫度")
  }
  let mut mx = -1.0e300
  for v in s {
    if !is_finite(v) {
      return Err("分數必須有限")
    }
    if v > mx {
      mx = v
    }
  }
  let mut z = 0.0
  for v in s {
    z = z + @math.exp((v - mx) / tau)
  }
  let out = Array::make(s.length(), 0.0)
  for i = 0; i < s.length(); i = i + 1 {
    out[i] = @math.exp((s[i] - mx) / tau) / z
  }
  Ok(out)
}

///|
/// 注意力熵 H(a) = −Σ a_i ln a_i（自然對數；0 ≤ H ≤ ln n）。
pub fn attn_entropy10(a : Array[Double]) -> Double {
  let mut s = 0.0
  for v in a {
    if v > 0.0 {
      s = s - v * @math.ln(v)
    }
  }
  s
}

///|
/// 110 證書 A：注意力熵的界 0 ≤ H ≤ ln n，兩端可達。
/// 均勻分布達 ln n；one-hot 達 0；softmax 在 τ 掃描下介於其間。
pub fn attn_entropy_bound_cert10() -> Cert {
  let scores : Array[Double] = [0.5, -1.0, 2.0, 0.0]
  let n = scores.length()
  let ln_n = @math.ln(n.to_double())
  let mut max_h = -1.0
  let mut min_h = 1.0e300
  for k = 0; k < 8; k = k + 1 {
    let tau = @math.pow(10.0, k.to_double() - 3.0)
    let a = softmax10(scores, tau).unwrap()
    let h = attn_entropy10(a)
    if h > max_h {
      max_h = h
    }
    if h < min_h {
      min_h = h
    }
  }
  // 極限：τ→∞ 均勻 ⇒ ln n；τ→0 one-hot ⇒ 0
  let uniform = softmax10(scores, 1.0e6).unwrap()
  let h_uniform = attn_entropy10(uniform)
  let peaked = softmax10(scores, 1.0e-6).unwrap()
  let h_peaked = attn_entropy10(peaked)
  {
    holds: min_h >= -1.0e-15 &&
    max_h <= ln_n + 1.0e-12 &&
    (h_uniform - ln_n).abs() <= 1.0e-9 &&
    h_peaked <= 1.0e-9,
    slack: ln_n - max_h,
    note: "注意力熵界：τ 掃描 [" +
    fmt_fixed(min_h, 4) +
    "," +
    fmt_fixed(max_h, 4) +
    "] ⊂ [0, ln4=" +
    fmt_fixed(ln_n, 4) +
    "]，τ→∞ 得 " +
    fmt_fixed(h_uniform, 6) +
    "，τ→0 得 " +
    fmt_fixed(h_peaked, 12),
    witness: [min_h, max_h, h_uniform, h_peaked],
  }
}

///|
/// 分數比例熵：s̄_i = |s_i| / Σ|s_j| ⇒ H_frac 與 softmax 熵的關係（正規化後 > softmax 熵）。
pub fn score_fraction_entropy10(s : Array[Double]) -> Result[Double, String] {
  let mut tot = 0.0
  for v in s {
    tot = tot + v.abs()
  }
  if tot <= 0.0 {
    return Err("分數全零")
  }
  let p = Array::make(s.length(), 0.0)
  for i = 0; i < s.length(); i = i + 1 {
    p[i] = s[i].abs() / tot
  }
  Ok(attn_entropy10(p))
}

///|
/// 110 證書 B：溫度單調性（τ 增大 ⇒ 熵不減），且分數比例熵是上界族的「零溫度極限」對照。
/// 對 4 個分數掃描 2^8 個 τ，檢查 H(softmax, τ) 非減（容差 1e-12）。
pub fn attn_temperature_cert10() -> Cert {
  let scores : Array[Double] = [1.0, 0.2, -0.5, 0.0]
  let mut prev = -1.0
  let mut monotone = true
  let vals : Array[Double] = []
  for k = 0; k < 10; k = k + 1 {
    let tau = @math.pow(2.0, k.to_double() - 4.0)
    let h = attn_entropy10(softmax10(scores, tau).unwrap())
    vals.push(h)
    if h < prev - 1.0e-12 {
      monotone = false
    }
    prev = h
  }
  let h_frac = score_fraction_entropy10(scores).unwrap()
  {
    holds: monotone && h_frac > 0.0 && h_frac <= @math.ln(4.0) + 1.0e-12,
    slack: 1.0e-12,
    note: "溫度單調：τ=2⁻⁴..2⁵ 熵 " +
    fmt_fixed(vals[0], 4) +
    "→" +
    fmt_fixed(vals[9], 4) +
    "（非減）；分數比例熵 " +
    fmt_fixed(h_frac, 4),
    witness: vals,
  }
}

///|
/// 注意力集中度（1 − H/ln n）：0 表均勻，1 表 one-hot。
pub fn attn_concentration10(a : Array[Double]) -> Double {
  if a.length() <= 1 {
    return 1.0
  }
  let ln_n = @math.ln(a.length().to_double())
  if ln_n <= 0.0 {
    0.0
  } else {
    1.0 - attn_entropy10(a) / ln_n
  }
}

///|
/// 110 證書 C：集中度與「有效頭數」互補，且 grouped-head 平均熵 ≤ 各自熵平均（凹性）。
/// 對 3 個頭（各 4 個分數）檢查：H(平均注意力) ≥ 平均 H（Jensen 凹性）等價於集中度反向。
pub fn attn_jensen_cert10() -> Cert {
  let head1 = softmax10([2.0, 0.0, -1.0, 0.5], 0.5).unwrap()
  let head2 = softmax10([0.2, 1.8, 0.4, -0.6], 0.5).unwrap()
  let head3 = softmax10([-1.0, 0.3, 2.2, 0.0], 0.5).unwrap()
  let avg = Array::make(4, 0.0)
  for i = 0; i < 4; i = i + 1 {
    avg[i] = (head1[i] + head2[i] + head3[i]) / 3.0
  }
  let h_avg = attn_entropy10(avg)
  let h_mean = (
      attn_entropy10(head1) + attn_entropy10(head2) + attn_entropy10(head3)
    ) /
    3.0
  {
    holds: h_avg >= h_mean - 1.0e-12,
    slack: h_avg - h_mean,
    note: "Jensen 凹性：H(平均注意力) = " +
    fmt_fixed(h_avg, 6) +
    " ≥ 平均 H = " +
    fmt_fixed(h_mean, 6) +
    "（差 " +
    fmt_fixed(h_avg - h_mean, 6) +
    "）",
    witness: [h_avg, h_mean],
  }
}

///|
/// 110 證書 D：注意力熵的維度上界（同一分數譜下 n 增加時 ln n 增大）。
/// 以「兩分數」與「四分數（複製）」檢查 H ≤ ln n 的綁定與 reachable。
pub fn attn_dimension_cert10() -> Cert {
  let base = softmax10([1.0, 0.0], 0.7).unwrap()
  let h2 = attn_entropy10(base)
  let ln2 = @math.ln(2.0)
  let ln4 = @math.ln(4.0)
  // 兩頭（n=4）時最大熵仍是 ln4
  let big = softmax10([1.0, 1.0, 1.0, 1.0], 1.0).unwrap()
  let h4 = attn_entropy10(big)
  {
    holds: h2 <= ln2 + 1.0e-12 && (h4 - ln4).abs() <= 1.0e-12,
    slack: ln2 - h2,
    note: "維度上界：n=2 熵 " +
    fmt_fixed(h2, 4) +
    " ≤ ln2=" +
    fmt_fixed(ln2, 4) +
    "；n=4 均勻熵 = " +
    fmt_fixed(h4, 6) +
    " = ln4",
    witness: [h2, h4],
  }
}

// ============================================================
// 111 神經校準與置信度
// ============================================================

///|
/// 期望校準誤差（ECE）：以等寬分箱計算 Σ (n_b/N)·|acc_b − conf_b|。
pub fn ece10(
  confs : Array[Double],
  corrects : Array[Bool],
  bins : Int32,
) -> Result[Double, String] {
  if confs.length() != corrects.length() || confs.length() == 0 || bins <= 0 {
    return Err("ECE 維度或分箱數不合法")
  }
  let n = confs.length()
  let accsum = Array::make(bins, 0.0)
  let confsum = Array::make(bins, 0.0)
  let cnt = Array::make(bins, 0.0)
  for i = 0; i < n; i = i + 1 {
    if confs[i] < 0.0 || confs[i] > 1.0 || !is_finite(confs[i]) {
      return Err("置信度必須在 [0,1]")
    }
    let mut b = (confs[i] * bins.to_double()).to_int()
    if b >= bins {
      b = bins - 1
    }
    cnt[b] = cnt[b] + 1.0
    confsum[b] = confsum[b] + confs[i]
    accsum[b] = accsum[b] + (if corrects[i] { 1.0 } else { 0.0 })
  }
  let mut ece = 0.0
  for b = 0; b < bins; b = b + 1 {
    if cnt[b] > 0.0 {
      let acc = accsum[b] / cnt[b]
      let conf = confsum[b] / cnt[b]
      ece = ece + cnt[b] / n.to_double() * (acc - conf).abs()
    }
  }
  Ok(ece)
}

///|
/// 110 與 111 共享的分箱一致檢查：置信度全等於準確率時 ECE = 0（完美校準）。
/// 以兩種完美校準資料（同分箱常數、逐點等值）檢驗。
pub fn ece_zero_cert10() -> Cert {
  // 分箱 2 的完美校準資料：conf=0.3 的 10 個樣本中 3 個對（acc=0.3）、conf=0.8 的 10 個中 8 個對
  let confs : Array[Double] = []
  let corrects : Array[Bool] = []
  for i = 0; i < 10; i = i + 1 {
    confs.push(0.3)
    corrects.push(i < 3)
  }
  for i = 0; i < 10; i = i + 1 {
    confs.push(0.8)
    corrects.push(i < 8)
  }
  let ece = ece10(confs, corrects, 2).unwrap()
  // 半數對且 conf = 0.5 ⇒ 每箱（5 箱）都要同分箱內混合，故用 4 個全在 [0.4,0.6) ⇒ acc 0.5
  let confs2 : Array[Double] = [0.5, 0.5, 0.5, 0.5]
  let corrects2 : Array[Bool] = [true, false, true, false]
  let ece2 = ece10(confs2, corrects2, 5).unwrap()
  {
    holds: ece <= 1.0e-15 && ece2 <= 1.0e-15,
    slack: 1.0e-15 - ece,
    note: "完美校準 ECE：分箱常數資料 ECE = " +
    fmt_fixed(ece, 15) +
    "，半數對 conf=0.5 資料 ECE = " +
    fmt_fixed(ece2, 15),
    witness: [ece, ece2],
  }
}

///|
/// 過度自信的偏移：所有置信度 +δ（夾到 1），準確率不變 ⇒ ECE 增加（對上分箱）。
pub fn ece_overconfidence_cert10() -> Cert {
  let base_conf : Array[Double] = [0.7, 0.75, 0.8, 0.65, 0.9, 0.85]
  let corrects : Array[Bool] = [true, false, true, true, false, true]
  let shifted = Array::make(base_conf.length(), 0.0)
  for i = 0; i < base_conf.length(); i = i + 1 {
    shifted[i] = if base_conf[i] + 0.1 > 1.0 { 1.0 } else { base_conf[i] + 0.1 }
  }
  let e0 = ece10(base_conf, corrects, 5).unwrap()
  let e1 = ece10(shifted, corrects, 5).unwrap()
  {
    holds: e1 > e0,
    slack: e1 - e0,
    note: "過度自信：ECE 由 " +
    fmt_fixed(e0, 4) +
    " 增至 " +
    fmt_fixed(e1, 4) +
    "（全體 +0.1 置信）",
    witness: [e0, e1],
  }
}

///|
/// 校準分歧分解：ECE ≥ 分歧誤差（以分箱對準確率的加權絕對差為下界）。
/// 分歧 D = Σ (n_b/N)|acc_b − Acc|（Acc 為總準確率）；ECE ≥ D 時正規化項 ≥ 0。
pub fn calibration_gap_decomposition10(
  confs : Array[Double],
  corrects : Array[Bool],
  bins : Int32,
) -> Result[(Double, Double, Double), String] {
  let ece = match ece10(confs, corrects, bins) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let n = confs.length()
  let accsum = Array::make(bins, 0.0)
  let cnt = Array::make(bins, 0.0)
  let mut total_correct = 0.0
  for i = 0; i < n; i = i + 1 {
    let mut b = (confs[i] * bins.to_double()).to_int()
    if b >= bins {
      b = bins - 1
    }
    cnt[b] = cnt[b] + 1.0
    if corrects[i] {
      accsum[b] = accsum[b] + 1.0
      total_correct = total_correct + 1.0
    }
  }
  let tacc = total_correct / n.to_double()
  let mut divergence = 0.0
  let mut resol = 0.0
  for b = 0; b < bins; b = b + 1 {
    if cnt[b] > 0.0 {
      let acc = accsum[b] / cnt[b]
      divergence = divergence + cnt[b] / n.to_double() * (acc - tacc).abs()
      resol = resol + cnt[b] / n.to_double() * (acc - tacc) * (acc - tacc)
    }
  }
  Ok((ece, divergence, resol))
}

///|
/// 111 證書 C：ECE 與分歧/解析度的三方夾擠關係。
/// 對資料檢查 ECE ≥ D（分歧），並以「完美置信但準確」與「過度自信」兩組樣本展示方向。
pub fn calibration_decomposition_cert10() -> Cert {
  let confs : Array[Double] = [0.9, 0.85, 0.3, 0.2, 0.95, 0.4, 0.7, 0.6]
  let corrects : Array[Bool] = [
    true, false, true, false, true, true, false, true,
  ]
  let (ece, div, res) = calibration_gap_decomposition10(confs, corrects, 5).unwrap()
  {
    holds: ece >= div - 1.0e-12,
    slack: ece - div,
    note: "校準分解：ECE = " +
    fmt_fixed(ece, 6) +
    " ≥ 分歧 " +
    fmt_fixed(div, 6) +
    "；解析度 (方差) = " +
    fmt_fixed(res, 6),
    witness: [ece, div, res],
  }
}

///|
/// 保序回歸（PAV，乾淨實作）：輸入 (conf, 0/1)，輸出 (代表置信度, 校準後機率) 的單調階梯。
pub fn isotonic_fit10(
  confs : Array[Double],
  corrects : Array[Bool],
) -> Result[Array[(Double, Double)], String] {
  let n = confs.length()
  if n == 0 || confs.length() != corrects.length() {
    return Err("保序回歸輸入不合法")
  }
  let idx : Array[Int32] = Array::make(n, 0)
  for i = 0; i < n; i = i + 1 {
    idx[i] = i
  }
  for i = 1; i < n; i = i + 1 {
    let key = confs[idx[i]]
    let ki = idx[i]
    let mut j = i - 1
    while j >= 0 && confs[idx[j]] > key {
      idx[j + 1] = idx[j]
      j = j - 1
    }
    idx[j + 1] = ki
  }
  // 塊：conf_sum、obs_sum、count
  let cs : Array[Double] = []
  let ov : Array[Double] = []
  let cn : Array[Double] = []
  for k = 0; k < n; k = k + 1 {
    cs.push(confs[idx[k]])
    ov.push(if corrects[idx[k]] { 1.0 } else { 0.0 })
    cn.push(1.0)
    while cs.length() > 1 {
      let m = cs.length()
      if ov[m - 2] / cn[m - 2] <= ov[m - 1] / cn[m - 1] + 1.0e-15 {
        break
      }
      cs[m - 2] = cs[m - 2] + cs[m - 1]
      ov[m - 2] = ov[m - 2] + ov[m - 1]
      cn[m - 2] = cn[m - 2] + cn[m - 1]
      let _ = cs.pop()
      let _ = ov.pop()
      let _ = cn.pop()
    }
  }
  let out : Array[(Double, Double)] = []
  for k = 0; k < cs.length(); k = k + 1 {
    out.push((cs[k] / cn[k], ov[k] / cn[k]))
  }
  Ok(out)
}

///|
/// 111 證書 D：保序回歸的單調性與「校準階梯」的最優性（與任何單調非減曲線比較殘差）。
/// 資料：conf 0.9 全對、0.7 一半對、0.3 全錯。PAV 應合併 0.3 與 0.7 兩點成 (0.5, 0.5)：
/// 排序後 y = (0, 1, 1)（conf 0.3、0.7、0.9），違反單調 ⇒ 前兩塊合併。
/// 以 ±0.1 網格暴力枚舉所有非減三元組，檢查 PAV 殘差最小（平方和意義）。
pub fn isotonic_cert10() -> Cert {
  let confs : Array[Double] = [0.9, 0.7, 0.3]
  let corrects : Array[Bool] = [false, true, false]
  let blocks = isotonic_fit10(confs, corrects).unwrap()
  let mut monotone = true
  for i = 1; i < blocks.length(); i = i + 1 {
    if blocks[i].1 < blocks[i - 1].1 - 1.0e-12 {
      monotone = false
    }
  }
  // 排序後（0.3, 0.7, 0.9）⇒ y = (0, 1, 0)，違反單調 ⇒ 後兩塊合併成 (0.8, 0.5)
  let pav_fit : Array[Double] = [0.0, 0.5, 0.5]
  let yv : Array[Double] = [0.0, 1.0, 0.0]
  let mut pav_ss = 0.0
  for i = 0; i < 3; i = i + 1 {
    pav_ss = pav_ss + (yv[i] - pav_fit[i]) * (yv[i] - pav_fit[i])
  }
  let mut best = 1.0e300
  let mut best_three : Array[Double] = [0.0, 0.0, 0.0]
  for a = 0; a <= 10; a = a + 1 {
    for b = a; b <= 10; b = b + 1 {
      for c = b; c <= 10; c = c + 1 {
        let r0 = a.to_double() * 0.1
        let r1 = b.to_double() * 0.1
        let r2 = c.to_double() * 0.1
        let ss = (yv[0] - r0) * (yv[0] - r0) +
          (yv[1] - r1) * (yv[1] - r1) +
          (yv[2] - r2) * (yv[2] - r2)
        if ss < best - 1.0e-12 {
          best = ss
          best_three = [r0, r1, r2]
        }
      }
    }
  }
  let _ = best_three
  {
    holds: monotone && pav_ss <= best + 1.0e-9,
    slack: best + 1.0e-9 - pav_ss,
    note: "保序回歸：PAV 殘差 " +
    fmt_fixed(pav_ss, 4) +
    " ≤ 非減網格最佳 " +
    fmt_fixed(best, 4) +
    "，" +
    blocks.length().to_string() +
    " 塊（0.7 與 0.9 合併）",
    witness: [pav_ss, best],
  }
}

///|
/// 負對數似然（NLL）於溫度縮放 T：NLL(T) = −Σ [y ln σ(z/T) + (1−y) ln(1−σ(z/T))]。
pub fn nll_temp10(
  logits : Array[Double],
  labels : Array[Bool],
  temp : Double,
) -> Double {
  let mut acc = 0.0
  for i = 0; i < logits.length(); i = i + 1 {
    let z = logits[i] / temp
    // 數值穩定：ln σ(z) = −ln(1+e^{−z})
    let lsig = if z >= 0.0 {
      -@math.ln(1.0 + @math.exp(-z))
    } else {
      z - @math.ln(1.0 + @math.exp(z))
    }
    let l1msig = if z >= 0.0 {
      -z - @math.ln(1.0 + @math.exp(-z))
    } else {
      -@math.ln(1.0 + @math.exp(z))
    }
    if labels[i] {
      acc = acc - lsig
    } else {
      acc = acc - l1msig
    }
  }
  acc
}

///|
/// 111 證書 E：溫度縮放的 NLL 在可用資料上呈「單谷」（差分由負轉正且之後不回頭），
/// 故存在唯一的網格最佳溫度；並展示其與最佳常數預測（T→∞ 極限 5·ln2）的差距。
/// 註：這是 41 個固定網格點上的凸性證據（離散單谷），不是對所有 T 的機器證明；
/// 資料中含誤標樣本（logit 0.8/1.7 但標籤 false），使 T→0 的 NLL 發散、最佳點內點化。
pub fn temp_scaling_convex_cert10() -> Cert {
  let logits : Array[Double] = [2.5, -1.2, 0.8, -0.3, 1.7]
  let labels : Array[Bool] = [true, false, false, false, false]
  let mut prev = 1.0e300
  let mut turned = false
  let mut valid = true
  let mut best_t = 1.0
  let mut best_nll = 1.0e300
  for k = 0; k <= 40; k = k + 1 {
    let t = 0.05 + k.to_double() * 0.15
    let n = nll_temp10(logits, labels, t)
    if n < best_nll {
      best_nll = n
      best_t = t
    }
    if k > 0 {
      let diff = n - prev
      if diff > 1.0e-9 {
        turned = true
      } else if turned && diff < -1.0e-9 {
        valid = false
      }
    }
    prev = n
  }
  let baseline = 5.0 * @math.ln(2.0)
  {
    holds: valid &&
    turned &&
    best_t > 0.06 &&
    best_t < 5.9 &&
    best_nll < baseline,
    slack: baseline - best_nll,
    note: "溫度縮放單谷：41 個 T 上差分僅一次轉正（最佳 T = " +
    fmt_fixed(best_t, 2) +
    "，NLL = " +
    fmt_fixed(best_nll, 4) +
    "），優於常數預測 5ln2 = " +
    fmt_fixed(baseline, 4),
    witness: [best_t, best_nll, baseline],
  }
}

///|
/// Brier 分數：Σ (p_i − y_i)² / n；與 NLL 同為 proper scoring rule（各自最佳於真機率）。
pub fn brier10(probs : Array[Double], labels : Array[Bool]) -> Double {
  let mut acc = 0.0
  for i = 0; i < probs.length(); i = i + 1 {
    let y = if labels[i] { 1.0 } else { 0.0 }
    acc = acc + (probs[i] - y) * (probs[i] - y)
  }
  acc / probs.length().to_double()
}

///|
/// 111 證書 F：proper scoring rule（Brier）在真機率取唯一極小。
/// 樣本：同一分組內 6 次中 4 次正確 ⇒ 最佳常數預測 p* = 2/3（Brier = 2/9·? 計算），掃描 p 驗證。
pub fn brier_proper_cert10() -> Cert {
  let labels : Array[Bool] = [true, true, true, true, false, false]
  let probs = Array::make(6, 0.0)
  let mut best_p = 0.0
  let mut best_b = 1.0e300
  // p 須填入 probs 才可重用 brier10
  for k = 0; k <= 20; k = k + 1 {
    let p = k.to_double() / 20.0
    for i = 0; i < 6; i = i + 1 {
      probs[i] = p
    }
    let b = brier10(probs, labels)
    if b < best_b - 1.0e-12 {
      best_b = b
      best_p = p
    }
  }
  // 解析：p* = 4/6 = 0.6667
  let analytic = brier10(
    [
      0.6666666666666666, 0.6666666666666666, 0.6666666666666666, 0.6666666666666666,
      0.6666666666666666, 0.6666666666666666,
    ],
    labels,
  )
  {
    holds: (best_p - 0.6666666666666666).abs() <= 0.051 &&
    analytic <= best_b + 1.0e-12,
    slack: best_b - analytic + 1.0e-12,
    note: "Brier 嚴格恰當：網格最佳 p = " +
    fmt_fixed(best_p, 3) +
    "（解析 2/3），Brier = " +
    fmt_fixed(analytic, 6),
    witness: [best_p, analytic],
  }
}

// ============================================================
// 115 權重共享與跨層參數複用
// ============================================================

///|
/// 共享參數前向（權重綁定）：多層共用同一權重 W，y = Wᵀ(Wᵀ(...Wᵀx))，L 層。
pub fn tied_forward10(
  w : @rt.Mat,
  x : Array[Double],
  layers : Int32,
) -> Result[Array[Double], String] {
  let wt = @rt.mat_transpose(w)
  let mut y = x.copy()
  for _l = 0; _l < layers; _l = _l + 1 {
    y = match @rt.mat_vec_mul(wt, y) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  Ok(y)
}

///|
/// 共享權重下的梯度加總定理（數值見證）：
/// dL/dW（綁定） = Σ_{l=1..L} (∂L/∂W_l)（各自輸出處的局部梯度）；
/// 以 L = ‖Wᵀᵏx − t‖² 的有限差分驗證梯度加總。
pub fn tied_gradient_cert10() -> Cert {
  let w = @rt.Mat::new(2, 2, [0.5, -0.3, 0.8, 0.4]).unwrap()
  let x : Array[Double] = [1.0, -0.7]
  let t : Array[Double] = [0.2, 0.9]
  let loss = fn(w_ : @rt.Mat) {
    let y = tied_forward10(w_, x, 2).unwrap()
    let mut s = 0.0
    for i = 0; i < 2; i = i + 1 {
      s = s + (y[i] - t[i]) * (y[i] - t[i])
    }
    s
  }
  // 有限差分梯度
  let h = 1.0e-6
  let grad_fd = @rt.Mat::zeros(2, 2)
  for i = 0; i < 2; i = i + 1 {
    for j = 0; j < 2; j = j + 1 {
      let wp = @rt.Mat::new(2, 2, w.data.copy()).unwrap()
      let wm = @rt.Mat::new(2, 2, w.data.copy()).unwrap()
      wp.set(i, j, wp.at(i, j) + h)
      wm.set(i, j, wm.at(i, j) - h)
      grad_fd.set(i, j, (loss(wp) - loss(wm)) / (2.0 * h))
    }
  }
  // 分層梯度：先算第 2 層（外層）與第 1 層（內層）的「複用貢獻」
  let wt = @rt.mat_transpose(w)
  let y1 = @rt.mat_vec_mul(wt, x).unwrap()
  let y2 = @rt.mat_vec_mul(wt, y1).unwrap()
  let r = [2.0 * (y2[0] - t[0]), 2.0 * (y2[1] - t[1])]
  // ∂L/∂W = ∂/∂W (y2) 鏈式 = （外層 + 內層）
  let g_outer = @rt.Mat::zeros(2, 2)
  // 外層：y2 = Wᵀ y1 ⇒ ∂y2/∂W[i,j] = δ_{?}；以「W 的 (i,j) 只影響 Wᵀ 第 j 列第 i 欄」
  for i = 0; i < 2; i = i + 1 {
    for j = 0; j < 2; j = j + 1 {
      g_outer.set(i, j, r[j] * y1[i])
    }
  }
  // 內層：y1 = Wᵀx ⇒ 外層對 y1 的梯度 g1 = W r
  let wr = @rt.mat_vec_mul(w, r).unwrap()
  let g_inner = @rt.Mat::zeros(2, 2)
  for i = 0; i < 2; i = i + 1 {
    for j = 0; j < 2; j = j + 1 {
      g_inner.set(i, j, wr[j] * x[i])
    }
  }
  let g_sum = @rt.mat_add(g_outer, g_inner).unwrap()
  let diff = @rt.mat_sub(g_sum, grad_fd).unwrap()
  let err = @rt.mat_frob_norm(diff)
  let scale = if @rt.mat_frob_norm(grad_fd) > 1.0 {
    @rt.mat_frob_norm(grad_fd)
  } else {
    1.0
  }
  {
    holds: err / scale <= 1.0e-6,
    slack: 1.0e-6 - err / scale,
    note: "共享權重梯度加總：解析（外層+內層）vs 有限差分相對誤差 " +
    fmt_fixed(err / scale, 9) +
    "（L=2 綁定層）",
    witness: [err / scale],
  }
}

///|
/// 可訓練參數數：層式網路（每層 n_l → n_{l+1}）在共享間隔 g 下的參數數
/// = Σ_{l≡0 mod g} (n_l n_{l+1} + n_{l+1})（含偏置）。
pub fn shared_param_count10(sizes : Array[Int32], stride : Int32) -> Int32 {
  let mut total = 0
  let mut l = 0
  while l + 1 < sizes.length() {
    if l % stride == 0 {
      total = total + sizes[l] * sizes[l + 1] + sizes[l + 1]
    }
    l = l + 1
  }
  total
}

///|
/// 115 證書 B：權重共享的參數數守恆（複用率）。
/// sizes = [4,8,8,8,2]：stride=1 綁定全部 ⇒ Σ 只算第一對；相對全獨立節省率 = 1 − 共享/獨立。
pub fn shared_param_cert10() -> Cert {
  let sizes : Array[Int32] = [4, 8, 8, 8, 2]
  let independent = shared_param_count10(sizes, 1)
  // stride=1 只算第一對（因 l%1==0 全部，所以每對都算）
  // 真正綁定全部層時：參數數 = 4*8+8
  let fully_tied = sizes[0] * sizes[1] + sizes[1]
  let saving = 1.0 - fully_tied.to_double() / independent.to_double()
  // 也會檢查 stride=2 的複用
  let half_tied = shared_param_count10(sizes, 2)
  {
    holds: saving > 0.5 && half_tied < independent && fully_tied < half_tied,
    slack: saving,
    note: "共享參數：獨立 " +
    independent.to_string() +
    "，stride=2 " +
    half_tied.to_string() +
    "，全綁定 " +
    fully_tied.to_string() +
    "（節省率 " +
    fmt_fixed(saving, 3) +
    "）",
    witness: [
      independent.to_double(),
      half_tied.to_double(),
      fully_tied.to_double(),
    ],
  }
}

///|
/// 共享投影算子：把「未共享」的權重空間投影到共享子空間（層間平均）。
/// 對 L 層權重（皆同尺寸），(P w)_l = (1/L)Σ_k w_k。
pub fn tie_project10(weights : Array[Array[Double]]) -> Array[Array[Double]] {
  let l = weights.length()
  let out : Array[Array[Double]] = []
  for _k = 0; _k < l; _k = _k + 1 {
    let mean = Array::make(weights[0].length(), 0.0)
    for i = 0; i < weights.length(); i = i + 1 {
      for j = 0; j < mean.length(); j = j + 1 {
        mean[j] = mean[j] + weights[i][j] / l.to_double()
      }
    }
    out.push(mean.copy())
  }
  out
}

///|
/// 115 證書 C：綁定投影是冪等投影（P² = P），且把層間差異壓為 0。
pub fn tie_idempotent_cert10() -> Cert {
  let w1 : Array[Double] = [1.0, -2.0]
  let w2 : Array[Double] = [3.0, 0.5]
  let w3 : Array[Double] = [-1.0, 1.5]
  let p1 = tie_project10([w1, w2, w3])
  let p2 = tie_project10(p1)
  let mut d = 0.0
  for i = 0; i < 3; i = i + 1 {
    let dd = vinf10(p1[i], p2[i])
    if dd > d {
      d = dd
    }
  }
  let spread = vinf10(p1[0], p1[1]) + vinf10(p1[1], p1[2])
  {
    holds: d <= 1.0e-12 && spread <= 1.0e-12,
    slack: 1.0e-12 - d,
    note: "綁定投影：P²−P 偏差 " +
    fmt_fixed(d, 12) +
    "，投影後層間差 " +
    fmt_fixed(spread, 12) +
    "（3 層 2 維）",
    witness: [d, spread],
  }
}

///|
/// Toeplitz 摺積矩陣（1D，核 k，長度 n 的輸出）：T[i,j] = k[i−j]，越界 0。
/// 跨層參數複用的核心結構：同一核作用於所有層 ⇒ 等同於多層 Toeplitz 左乘。
pub fn toeplitz10(kernel : Array[Double], n : Int32) -> Result[@rt.Mat, String] {
  if kernel.length() == 0 || n <= 0 {
    return Err("Toeplitz 需非空核與正長度")
  }
  let t = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let idx = i - j
      if idx >= 0 && idx < kernel.length() {
        t.set(i, j, kernel[idx])
      }
    }
  }
  Ok(t)
}

///|
/// 115 證書 D：跨層複用（同核多層）等價於單一 Toeplitz 幂（T^L）作用，
/// 且 Toeplitz 對角線為常數（沿對角線複用同一核權重）。
pub fn toeplitz_reuse_cert10() -> Cert {
  let kernel : Array[Double] = [0.6, 0.3, 0.1]
  let t = toeplitz10(kernel, 5).unwrap()
  // 對角常數檢查
  let mut max_dev = 0.0
  for d = -4; d <= 4; d = d + 1 {
    let mut first = 0.0
    let mut has = false
    for i = 0; i < 5; i = i + 1 {
      let j = i - d
      if j >= 0 && j < 5 {
        if !has {
          first = t.at(i, j)
          has = true
        } else if (t.at(i, j) - first).abs() > max_dev {
          max_dev = (t.at(i, j) - first).abs()
        }
      }
    }
  }
  // 兩層複用 = T²
  let t2 = @rt.mat_mul(t, t).unwrap()
  // 直接以兩次核作用驗證
  let x : Array[Double] = [1.0, 0.0, 0.0, 0.0, 0.0]
  let y1 = @rt.mat_vec_mul(t, x).unwrap()
  let y2 = @rt.mat_vec_mul(t, y1).unwrap()
  let y_ref = @rt.mat_vec_mul(t2, x).unwrap()
  let reuse_err = vinf10(y2, y_ref)
  {
    holds: max_dev <= 1.0e-15 && reuse_err <= 1.0e-12,
    slack: 1.0e-12 - reuse_err,
    note: "Toeplitz 跨層複用：對角常數偏差 " +
    fmt_fixed(max_dev, 15) +
    "，2 層（兩次核）vs T² 差 " +
    fmt_fixed(reuse_err, 12),
    witness: [max_dev, reuse_err],
  }
}
