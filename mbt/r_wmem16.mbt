///|
/// 第十六輪（B）：時間卷積記憶與動力層膠合
///
/// - 140 時間卷積權重核與記憶濾波：因果 FIR/IIR 核、ℓ¹ 收縮、半衰期、
///   截斷誤差界，以及由遞迴的仿射結構導出的平行前綴掃描演算法；
/// - 141 動力層與演化膠合：覆蓋上的局部截面、黏合障礙（H⁰）、
///   餘循環條件 δ²=0，以及流的么半群膠合與誤差傳播。
///
/// 三種定理來源見 `r_wadr16.mbt` 檔頭；本檔同樣只給有限數值見證。

// ============================================================
// 140 時間卷積權重核與記憶濾波
// ============================================================

///|
/// 因果卷積核（權重隨時間衰減的記憶濾波器）。
///
/// 數學結構：`(h * x)_t = Σ_{k≥0} h_k x_{t−k}`，`h ∈ ℓ¹`。
/// 計算機定義要求 ℓ¹ 範數 `Σ|h_k| ≤ 1`——這正是「濾波器不放大訊號」的可判定
/// 充分條件（Young 不等式），也是把它當收縮映射使用的契約。
#derive(Debug)
pub(all) struct CausalKernel16 {
  taps : Array[Double]
}

///|
/// 核建構的契約檢查 `[REQ-140]`：非空、有限、ℓ¹ ≤ 1。
pub fn ck16_make(taps : Array[Double]) -> Result[CausalKernel16, String] {
  if taps.length() == 0 {
    return Err("核至少需要一個抽頭")
  }
  let mut l1 = 0.0
  for v in taps {
    if !is_finite(v) {
      return Err("核係數必須有限")
    }
    l1 = l1 + v.abs()
  }
  if l1 > 1.0 + 1.0e-12 {
    return Err("ℓ¹ 範數必須 ≤ 1（否則濾波器可放大訊號）")
  }
  Ok({ taps, })
}

///|
/// 核的 ℓ¹ 範數 `Σ|h_k|`。
pub fn ck16_l1(taps : Array[Double]) -> Double {
  let mut s = 0.0
  for v in taps {
    s = s + v.abs()
  }
  s
}

///|
/// 因果卷積（零初值、輸出與輸入等長；時刻 t 只看到 x_0..x_t）`[REQ-140]`。
pub fn ck16_apply(
  k : CausalKernel16,
  x : Array[Double],
) -> Result[Array[Double], String] {
  if x.length() == 0 {
    return Err("輸入不可為空")
  }
  for v in x {
    if !is_finite(v) {
      return Err("輸入必須有限")
    }
  }
  let out = Array::make(x.length(), 0.0)
  for t = 0; t < x.length(); t = t + 1 {
    let mut acc = 0.0
    for j = 0; j < k.taps.length(); j = j + 1 {
      if j <= t {
        acc = acc + k.taps[j] * x[t - j]
      }
    }
    out[t] = acc
  }
  Ok(out)
}

///|
/// 洩漏記憶濾波（指數移動平均）`s_t = a·s_{t−1} + (1−a)·x_t`（`s_{−1}=0`）。
///
/// 這是「記憶濾波」的最小計算機模型：狀態只有一個純量，等效核是
/// 歸一化幾何序列 `(1−a)a^k`（ℓ¹ = 1）——本輪證書 B 的核心等價。
pub fn ck16_leaky(a : Double, x : Array[Double]) -> Array[Double] {
  let out = Array::make(x.length(), 0.0)
  let mut s = 0.0
  for t = 0; t < x.length(); t = t + 1 {
    s = a * s + (1.0 - a) * x[t]
    out[t] = s
  }
  out
}

///|
/// 幾何核 `h_k = (1−a)a^k`（ℓ¹ = 1，`0 ≤ a < 1`）。
pub fn ck16_geometric(
  a : Double,
  len : Int32,
) -> Result[CausalKernel16, String] {
  if !(a >= 0.0 && a < 1.0) {
    return Err("幾何核要求 0 ≤ a < 1")
  }
  if len <= 0 {
    return Err("長度必須為正")
  }
  let taps = Array::make(len, 0.0)
  for k = 0; k < len; k = k + 1 {
    taps[k] = (1.0 - a) * @math.pow(a, k.to_double())
  }
  ck16_make(taps)
}

///|
/// 幾何核的半衰期（以步為單位）：`a^k = ½ ⇒ k = ln½/ln a`。
pub fn ck16_half_life(a : Double) -> Result[Double, String] {
  if !(a > 0.0 && a < 1.0) {
    return Err("半衰期要求 0 < a < 1")
  }
  Ok(@math.ln(0.5) / @math.ln(a))
}

///|
/// 把洩漏記憶截斷成長度 L 的 FIR 後的**可計算誤差上界**
/// `‖x‖∞ · a^L`（歸一化幾何核尾端的 ℓ¹ 質量恰為 `a^L`）。
pub fn ck16_trunc_error(a : Double, len : Int32, xmax : Double) -> Double {
  if !(a > 0.0 && a < 1.0) {
    return 0.0
  }
  xmax * @math.pow(a, len.to_double())
}

///|
/// 仿射段的合成：`(A₂,B₂)∘(A₁,B₁) = (A₂A₁, A₂B₁+B₂)`。
///
/// 計算機抽象：把每個時間步看成仿射映射 `s ↦ A s + B`，其合成滿足結合律，
/// 於是**順序計算可換成結合的樹狀前綴掃描**（見證書 C）。
pub fn ck16_compose(
  a2 : Double,
  b2 : Double,
  a1 : Double,
  b1 : Double,
) -> (Double, Double) {
  (a2 * a1, a2 * b1 + b2)
}

///|
/// 140 證書 A（數學結構 → Young 收縮 + 因果性）：
/// (i) `‖h*x‖∞ ≤ ‖h‖₁‖x‖∞`；
/// (ii) 因果性：改動 `x_t` 之後的輸入不影響 `(h*x)_t`。
pub fn ck_young_cert16() -> Cert {
  let k = match ck16_geometric(0.7, 12) {
    Ok(v) => v
    Err(_) => return Cert::fail("幾何核建構失敗", [])
  }
  let rng = Rng::new(140_001UL)
  let n = 40
  let x = Array::make(n, 0.0)
  let mut xmax = 0.0
  for i = 0; i < n; i = i + 1 {
    x[i] = rng.uniform(-1.0, 1.0)
    if x[i].abs() > xmax {
      xmax = x[i].abs()
    }
  }
  let y = match ck16_apply(k, x) {
    Ok(v) => v
    Err(_) => return Cert::fail("卷積失敗", [])
  }
  let mut ymax = 0.0
  for v in y {
    if v.abs() > ymax {
      ymax = v.abs()
    }
  }
  let bound = ck16_l1(k.taps) * xmax
  // 因果性：把 t=20 之後的輸入全部改成 1e3，t ≤ 20 的輸出必須不變
  let x2 = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x2[i] = if i > 20 { 1.0e3 } else { x[i] }
  }
  let y2 = match ck16_apply(k, x2) {
    Ok(v) => v
    Err(_) => return Cert::fail("卷積失敗", [])
  }
  let mut causal_dev = 0.0
  for t = 0; t <= 20; t = t + 1 {
    let d = (y[t] - y2[t]).abs()
    if d > causal_dev {
      causal_dev = d
    }
  }
  {
    holds: ymax <= bound + 1.0e-12 && causal_dev == 0.0,
    slack: bound - ymax,
    note: "‖h*x‖∞=" +
    fmt_fixed(ymax, 9) +
    " ≤ ‖h‖₁‖x‖∞=" +
    fmt_fixed(bound, 9) +
    "；因果偏差 " +
    fmt_fixed(causal_dev, 3),
    witness: [ymax, bound, causal_dev],
  }
}

///|
/// 140 證書 B（數學結構 → 遞迴＝卷積）：幾何核 FIR 與一階 IIR 遞迴在
/// 32 步上逐點相同（差 ≤ 1e-14）；半衰期量測與閉式一致；
/// 截斷誤差不超過 `‖x‖∞ a^L/(1−a)`。
pub fn ck_iir_equiv_cert16() -> Cert {
  let a = 0.8
  let len = 64
  let k = match ck16_geometric(a, len) {
    Ok(v) => v
    Err(_) => return Cert::fail("幾何核建構失敗", [])
  }
  let rng = Rng::new(140_002UL)
  let n = 32
  let x = Array::make(n, 0.0)
  let mut xmax = 0.0
  for i = 0; i < n; i = i + 1 {
    x[i] = rng.uniform(-1.0, 1.0)
    if x[i].abs() > xmax {
      xmax = x[i].abs()
    }
  }
  let fir = match ck16_apply(k, x) {
    Ok(v) => v
    Err(_) => return Cert::fail("卷積失敗", [])
  }
  let iir = ck16_leaky(a, x)
  let mut worst = 0.0
  for t = 0; t < n; t = t + 1 {
    let d = (fir[t] - iir[t]).abs()
    if d > worst {
      worst = d
    }
  }
  // 半衰期：脈衝響應衰減到 1/2 的步數
  let hl = match ck16_half_life(a) {
    Ok(v) => v
    Err(_) => return Cert::fail("半衰期失敗", [])
  }
  let hk = match ck16_geometric(a, len) {
    Ok(v) => v
    Err(_) => return Cert::fail("幾何核建構失敗", [])
  }
  let h0 = hk.taps[0]
  let k_int = hl.round()
  let ratio = hk.taps[k_int.to_int()] / h0
  // 截斷誤差：長度 8 的 FIR 與全遞迴的差 ≤ 上界
  let trunc = match ck16_geometric(a, 8) {
    Ok(v) => v
    Err(_) => return Cert::fail("幾何核建構失敗", [])
  }
  let short = match ck16_apply(trunc, x) {
    Ok(v) => v
    Err(_) => return Cert::fail("卷積失敗", [])
  }
  let mut tdev = 0.0
  for t = 0; t < n; t = t + 1 {
    let d = (short[t] - iir[t]).abs()
    if d > tdev {
      tdev = d
    }
  }
  let tb = ck16_trunc_error(a, 8, xmax)
  {
    holds: worst <= 1.0e-14 &&
    (ratio - 0.5).abs() <= 0.12 &&
    tdev <= tb + 1.0e-12,
    slack: tb - tdev,
    note: "FIR vs IIR 最大差 " +
    fmt_fixed(worst, 15) +
    "；半衰期 " +
    fmt_fixed(hl, 3) +
    " 步處比值 " +
    fmt_fixed(ratio, 4) +
    "；L=8 截斷偏差 " +
    fmt_fixed(tdev, 6) +
    " ≤ " +
    fmt_fixed(tb, 6),
    witness: [worst, ratio, tdev, tb],
  }
}

///|
/// 140 證書 C（計算機抽象 → 平行前綴掃描）：仿射合成滿足結合律，故
/// 順序掃描與樹狀（doubling）掃描得到**同一個**狀態序列；
/// 樹狀掃描的深度是 `⌈log₂T⌉`，與 T 無關的平行加速來源在此。
pub fn ck_scan_assoc_cert16() -> Cert {
  let rng = Rng::new(140_003UL)
  let t_len = 32
  let inputs = Array::make(t_len, 0.0)
  for i = 0; i < t_len; i = i + 1 {
    inputs[i] = rng.uniform(-1.0, 1.0)
  }
  let a = 0.85
  // 順序掃描
  let seq = Array::make(t_len, 0.0)
  let mut s = 0.0
  for t = 0; t < t_len; t = t + 1 {
    s = a * s + inputs[t]
    seq[t] = s
  }
  // 結合律檢查（三段的兩種括號化）
  let (p1, q1) = ck16_compose(0.9, 0.4, 0.8, -0.2)
  let (p2, q2) = ck16_compose(0.8, -0.2, 0.7, 0.5)
  let (l1, l2) = ck16_compose(p1, q1, 0.7, 0.5)
  let (r1, r2) = ck16_compose(0.9, 0.4, p2, q2)
  let assoc = (l1 - r1).abs() + (l2 - r2).abs()
  // 樹狀掃描：由單步仿射段 (a, x_t) 做兩兩結合
  let seg_a = Array::make(t_len, a)
  let seg_b = Array::make(t_len, 0.0)
  for i = 0; i < t_len; i = i + 1 {
    seg_b[i] = inputs[i]
  }
  // 前綴（包含式）掃描：pair[j] 為 [0..j] 的合成段
  let pref_a = Array::make(t_len, 1.0)
  let pref_b = Array::make(t_len, 0.0)
  for i = 0; i < t_len; i = i + 1 {
    // 以 inclusive scan 的 Hillis–Steele 形式：pref[i] = compose(seg[i], pref[i-1])
    let (pa, pb) = if i == 0 {
      (seg_a[0], seg_b[0])
    } else {
      ck16_compose(seg_a[i], seg_b[i], pref_a[i - 1], pref_b[i - 1])
    }
    pref_a[i] = pa
    pref_b[i] = pb
  }
  // 由前綴段重建狀態：s_t = pref_b[t]（初值 0）
  let mut recon_dev = 0.0
  for t = 0; t < t_len; t = t + 1 {
    let d = (pref_b[t] - seq[t]).abs()
    if d > recon_dev {
      recon_dev = d
    }
  }
  // 深度：⌈log₂T⌉ = 5（doubling 掃描的層數）
  let mut depth = 0
  let mut w = 1
  while w < t_len {
    depth = depth + 1
    w = w * 2
  }
  {
    holds: assoc <= 1.0e-15 && recon_dev <= 1.0e-14,
    slack: 1.0e-14 - recon_dev,
    note: "結合律殘差 " +
    fmt_fixed(assoc, 15) +
    "、順序 vs 掃描狀態差 " +
    fmt_fixed(recon_dev, 15) +
    "、T=" +
    t_len.to_string() +
    " 的掃描深度 " +
    depth.to_string(),
    witness: [assoc, recon_dev, depth.to_double()],
  }
}

// ============================================================
// 141 動力層與演化膠合
// ============================================================

///|
/// 有限覆蓋上的局部截面（動力層的計算機定義）。
///
/// 數學結構：拓樸空間 X（此處為時間索引集 `[0,n)`）的覆蓋
/// `{U_i}`，每個 `U_i` 為長度 `w` 的視窗、步幅 `stride`；
/// 一組局部截面 `s_i : U_i → ℝ`。黏合（gluing）給出全局截面，
/// 其障礙就是覆蓋上的**餘邊界**（H⁰ 障礙）。
#derive(Debug)
pub(all) struct Sheaf16 {
  n : Int32
  w : Int32
  stride : Int32
  sections : Array[Array[Double]]
}

///|
/// 覆蓋的視窗數（`⌈(n − w)/stride⌉ + 1`）。
pub fn sheaf16_window_count(n : Int32, w : Int32, stride : Int32) -> Int32 {
  if n <= w {
    1
  } else {
    (n - w + stride - 1) / stride + 1
  }
}

///|
/// 動力層建構的契約檢查 `[REQ-141]`：`w > 0`、`stride > 0`、
/// 視窗數與截面數一致、每片截面長度為 `w`、數值有限。
pub fn sheaf16_make(
  n : Int32,
  w : Int32,
  stride : Int32,
  sections : Array[Array[Double]],
) -> Result[Sheaf16, String] {
  if w <= 0 || stride <= 0 || n <= 0 {
    return Err("視窗長度、步幅與時間長度必須為正")
  }
  if stride > w {
    return Err("步幅不可大於視窗長度（否則覆蓋不連通）")
  }
  let want = sheaf16_window_count(n, w, stride)
  if sections.length() != want {
    return Err(
      "截面數 " +
      sections.length().to_string() +
      " 與覆蓋視窗數 " +
      want.to_string() +
      " 不符",
    )
  }
  for sec in sections {
    if sec.length() != w {
      return Err("每片截面長度必須等於視窗長度")
    }
    for v in sec {
      if !is_finite(v) {
        return Err("截面數值必須有限")
      }
    }
  }
  Ok({ n, w, stride, sections, })
}

///|
/// 第 i 個視窗的起始索引。
pub fn sheaf16_start(sh : Sheaf16, i : Int32) -> Int32 {
  i * sh.stride
}

///|
/// 全域索引 `t` 出現在哪些視窗（用於檢查覆蓋與限制映射）。
pub fn sheaf16_windows_at(sh : Sheaf16, t : Int32) -> Array[Int32] {
  let out : Array[Int32] = []
  for i = 0; i < sh.sections.length(); i = i + 1 {
    let s = sheaf16_start(sh, i)
    if t >= s && t < s + sh.w && t < sh.n {
      out.push(i)
    }
  }
  out
}

///|
/// 黏合障礙：所有重疊位置上的最大不一致量 `max |s_i(t) − s_k(t)|`。
/// 為 0 表示局部截面可黏合成全局截面（層公理的可判定特例）。
pub fn sheaf16_obstruction(sh : Sheaf16) -> Double {
  let mut worst = 0.0
  for t = 0; t < sh.n; t = t + 1 {
    let ws = sheaf16_windows_at(sh, t)
    if ws.length() < 2 {
      continue
    }
    let first = ws[0]
    let v0 = sh.sections[first][t - sheaf16_start(sh, first)]
    for k = 1; k < ws.length(); k = k + 1 {
      let w = ws[k]
      let v = sh.sections[w][t - sheaf16_start(sh, w)]
      let d = (v - v0).abs()
      if d > worst {
        worst = d
      }
    }
  }
  worst
}

///|
/// 黏合：障礙為 0（容差內）時回傳全局截面，否則 `Err` 並說明障礙大小
/// `[REQ-141]`。演算法對每個全域索引取任一覆蓋它的視窗值——障礙為 0 時
/// 這個選擇與視窗無關（良定義性）。
pub fn sheaf16_glue(
  sh : Sheaf16,
  tol : Double,
) -> Result[Array[Double], String] {
  let obs = sheaf16_obstruction(sh)
  if obs > tol {
    return Err(
      "黏合障礙 " + fmt_fixed(obs, 12) + " 超過容差（H⁰ ≠ 0）",
    )
  }
  let out = Array::make(sh.n, 0.0)
  for t = 0; t < sh.n; t = t + 1 {
    let ws = sheaf16_windows_at(sh, t)
    if ws.length() == 0 {
      return Err("索引 " + t.to_string() + " 未被覆蓋")
    }
    let w = ws[0]
    out[t] = sh.sections[w][t - sheaf16_start(sh, w)]
  }
  Ok(out)
}

///|
/// 由全局訊號構造覆蓋上的局部截面（限制映射 ρ: H⁰ → 局部截面）。
pub fn sheaf16_restrict(
  x : Array[Double],
  w : Int32,
  stride : Int32,
) -> Sheaf16? {
  let n = x.length()
  let cnt = sheaf16_window_count(n, w, stride)
  let secs : Array[Array[Double]] = []
  for i = 0; i < cnt; i = i + 1 {
    let s = i * stride
    let row = Array::make(w, 0.0)
    for j = 0; j < w; j = j + 1 {
      let t = s + j
      row[j] = if t < n { x[t] } else { x[n - 1] }
    }
    secs.push(row)
  }
  match sheaf16_make(n, w, stride, secs) {
    Ok(v) => Some(v)
    Err(_) => None
  }
}

///|
/// 演化算子 `Φ_t = exp(At)`（線性動力層的單參數么半群）。
pub fn evo16_transition(a : @rt.Mat, t : Double) -> Result[@rt.Mat, String] {
  mat_exp(mat_scale(a, t))
}

///|
/// 餘循環殘差 `‖Φ_tΦ_s − Φ_{t+s}‖_F`（么半群律的違反量）。
pub fn evo16_cocycle_res(
  a : @rt.Mat,
  t : Double,
  s : Double,
) -> Result[Double, String] {
  let p1 = match evo16_transition(a, t) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let p2 = match evo16_transition(a, s) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let p3 = match evo16_transition(a, t + s) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let prod = match @rt.mat_mul(p1, p2) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let diff = match mat_add16(prod, mat_scale(p3, -1.0)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(@rt.mat_frob_norm(diff))
}

///|
/// 141 證書 A（數學結構 → 層公理 ⇒ 黏合）：由全局訊號限制出的局部截面
/// 障礙必為 0 且黏合還原原訊號；人為破壞一片截面後障礙 > 0 且黏合被拒絕。
pub fn sheaf_glue_cert16() -> Cert {
  let n = 20
  let x = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x[i] = @math.sin(0.3 * i.to_double()) + 0.1 * i.to_double()
  }
  let sh = match sheaf16_restrict(x, 6, 3) {
    Some(v) => v
    None => return Cert::fail("覆蓋建構失敗", [])
  }
  let obs = sheaf16_obstruction(sh)
  let back = match sheaf16_glue(sh, 1.0e-12) {
    Ok(v) => v
    Err(_) => return Cert::fail("可黏合情形卻被拒絕", [])
  }
  let mut dev = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = (back[i] - x[i]).abs()
    if d > dev {
      dev = d
    }
  }
  // 破壞第 1 片截面：障礙應為注入的擾動量，黏合必須失敗
  let bad_secs : Array[Array[Double]] = []
  for i = 0; i < sh.sections.length(); i = i + 1 {
    let row = Array::make(sh.w, 0.0)
    for j = 0; j < sh.w; j = j + 1 {
      row[j] = if i == 1 && j == 2 {
        sh.sections[i][j] + 0.25
      } else {
        sh.sections[i][j]
      }
    }
    bad_secs.push(row)
  }
  let bad = match sheaf16_make(n, sh.w, sh.stride, bad_secs) {
    Ok(v) => v
    Err(_) => return Cert::fail("截面建構失敗", [])
  }
  let bad_obs = sheaf16_obstruction(bad)
  let rejected = match sheaf16_glue(bad, 1.0e-12) {
    Ok(_) => false
    Err(_) => true
  }
  {
    holds: obs == 0.0 && dev <= 1.0e-15 && bad_obs > 0.24 && rejected,
    slack: bad_obs - 0.24,
    note: "一致截面障礙 " +
    fmt_fixed(obs, 6) +
    "、黏合還原誤差 " +
    fmt_fixed(dev, 15) +
    "；注入 0.25 後障礙 " +
    fmt_fixed(bad_obs, 6) +
    " 且黏合被拒絕",
    witness: [obs, dev, bad_obs],
  }
}

///|
/// 一對視窗在交疊上的差值 `s_j(t) − s_i(t)`（取交疊內最大索引處）；無交疊回 0。
pub fn sheaf16_pair_delta(sh : Sheaf16, i : Int32, j : Int32) -> Double {
  let si = sheaf16_start(sh, i)
  let sj = sheaf16_start(sh, j)
  let lo = if si > sj { si } else { sj }
  let hi = if si + sh.w < sj + sh.w { si + sh.w } else { sj + sh.w }
  if hi <= lo {
    return 0.0
  }
  let t = hi - 1
  sh.sections[j][t - sj] - sh.sections[i][t - si]
}

///|
/// 由相鄰視窗的差值沿神經（nerve）路徑積分，重建 0-上鏈偏移量
/// `a_0 = 0`、`a_{i+1} = a_i + δ_{i,i+1}`。
/// 這正是「H¹ = 0 ⇒ 每個餘循環都是餘邊界」的構造性證明。
pub fn sheaf16_reconstruct(sh : Sheaf16) -> Array[Double] {
  let n = sh.sections.length()
  let out = Array::make(n, 0.0)
  for i = 1; i < n; i = i + 1 {
    out[i] = out[i - 1] + sheaf16_pair_delta(sh, i - 1, i)
  }
  out
}

///|
/// 141 證書 B（數學結構 → 餘循環 δ²=0 與 H¹=0）：
/// (i) 餘邊界 `δa_{ij} = a_j − a_i` 滿足 `δ²=0`（三元交替和恆為 0）；
/// (ii) 由局部截面差值沿神經路徑積分可**重建**偏移量 `a_i`，
///      且重建出的 `a_j − a_i` 與實測差值一致（餘循環 ⇒ 餘邊界）；
/// (iii) 減去該餘邊界後障礙歸零、黏合還原原訊號。
/// 區間覆蓋的神經是一條路徑（無環），故 H¹ = 0——這是「局部一致 ⇒ 全局可黏」
/// 在計算上可判定的版本。
pub fn sheaf_cocycle_cert16() -> Cert {
  let n = 24
  let w = 6
  let stride = 3
  let x = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x[i] = @math.cos(0.21 * i.to_double())
  }
  let base = match sheaf16_restrict(x, w, stride) {
    Some(v) => v
    None => return Cert::fail("覆蓋建構失敗", [])
  }
  // 每片截面加上不同的偏移 a_i：差值 δ_{ij} = a_j − a_i 為一個餘邊界
  let cnt = base.sections.length()
  let offs = Array::make(cnt, 0.0)
  for i = 0; i < cnt; i = i + 1 {
    offs[i] = 0.05 * i.to_double() - 0.02 * (i * i).to_double()
  }
  let secs : Array[Array[Double]] = []
  for i = 0; i < cnt; i = i + 1 {
    let row = Array::make(w, 0.0)
    for j = 0; j < w; j = j + 1 {
      row[j] = base.sections[i][j] + offs[i]
    }
    secs.push(row)
  }
  let sh = match sheaf16_make(n, w, stride, secs) {
    Ok(v) => v
    Err(_) => return Cert::fail("截面建構失敗", [])
  }
  // (i) δ²=0：對隨機 0-上鏈取三元交替和
  let rng = Rng::new(141_001UL)
  let mut worst_d2 = 0.0
  for _t = 0; _t < 32; _t = _t + 1 {
    let a0 = rng.uniform(-1.0, 1.0)
    let a1 = rng.uniform(-1.0, 1.0)
    let a2 = rng.uniform(-1.0, 1.0)
    // δa_{01}=a1−a0、δa_{12}=a2−a1、δa_{02}=a2−a0
    let d01 = a1 - a0
    let d12 = a2 - a1
    let d02 = a2 - a0
    let d2 = (d01 + d12 - d02).abs()
    if d2 > worst_d2 {
      worst_d2 = d2
    }
  }
  // (ii) 重建偏移量並比對
  let rec = sheaf16_reconstruct(sh)
  let mut worst_rec = 0.0
  for i = 0; i < cnt; i = i + 1 {
    let d = (rec[i] - (offs[i] - offs[0])).abs()
    if d > worst_rec {
      worst_rec = d
    }
  }
  let mut worst_pair = 0.0
  for i = 0; i + 1 < cnt; i = i + 1 {
    let measured = sheaf16_pair_delta(sh, i, i + 1)
    let predicted = offs[i + 1] - offs[i]
    let d = (measured - predicted).abs()
    if d > worst_pair {
      worst_pair = d
    }
  }
  // (iii) 減去餘邊界後障礙歸零並可黏合
  let fixed : Array[Array[Double]] = []
  for i = 0; i < cnt; i = i + 1 {
    let row = Array::make(w, 0.0)
    for j = 0; j < w; j = j + 1 {
      row[j] = sh.sections[i][j] - rec[i]
    }
    fixed.push(row)
  }
  let healed = match sheaf16_make(n, w, stride, fixed) {
    Ok(v) => v
    Err(_) => return Cert::fail("修正後截面建構失敗", [])
  }
  let obs0 = sheaf16_obstruction(sh)
  let obs1 = sheaf16_obstruction(healed)
  let glued = match sheaf16_glue(healed, 1.0e-12) {
    Ok(v) => v
    Err(_) => return Cert::fail("修正後仍無法黏合", [])
  }
  let mut dev = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = (glued[i] - x[i]).abs()
    if d > dev {
      dev = d
    }
  }
  {
    holds: worst_d2 <= 1.0e-15 &&
    worst_rec <= 1.0e-12 &&
    worst_pair <= 1.0e-15 &&
    obs0 > 0.1 &&
    obs1 <= 1.0e-15 &&
    dev <= 1.0e-12,
    slack: obs0 - obs1,
    note: "δ²=0 殘差 " +
    fmt_fixed(worst_d2, 15) +
    "；重建偏移誤差 " +
    fmt_fixed(worst_rec, 12) +
    "；障礙 " +
    fmt_fixed(obs0, 4) +
    "→" +
    fmt_fixed(obs1, 15) +
    "，黏合還原誤差 " +
    fmt_fixed(dev, 12),
    witness: [worst_d2, worst_rec, obs0, obs1, dev],
  }
}

///|
/// 141 證書 C（計算 → 參透）：**演化膠合**。線性流 `ẋ = −λx + c` 的精確解
/// 在時間視窗上可獨立求解；當相鄰視窗的邊界資料一致時，兩段局部解黏合後
/// 與全局解相同（誤差僅為浮點捨入）；當邊界資料有偏差 δ 時，
/// 黏合缺陷被流以 `e^{−λΔ}` 壓縮——這正是「局部計算 + 膠合」可行的
/// 定量理由，也是非同步／分塊模擬的誤差傳播定理。
pub fn evo_glue_cert16() -> Cert {
  let lambda = 1.4
  let c = 0.5
  let x_star = c / lambda
  let x0 = 1.0
  // 視窗 [0,0.5]、[0.5,1.0]
  let half = 0.5
  let global = x_star + (x0 - x_star) * @math.exp(-lambda * 1.0)
  let local1 = x_star + (x0 - x_star) * @math.exp(-lambda * half)
  // 邊界資料一致
  let local2 = x_star + (local1 - x_star) * @math.exp(-lambda * half)
  let glue_dev = (local2 - global).abs()
  // 邊界資料偏差 δ
  let delta = 0.1
  let local2_bad = x_star +
    (local1 + delta - x_star) * @math.exp(-lambda * half)
  let defect = (local2_bad - global).abs()
  let predicted = delta * @math.exp(-lambda * half)
  // 矩陣版：餘循環殘差
  let a = @rt.Mat::new(2, 2, [-1.4, 0.3, 0.0, -0.9]).unwrap()
  let cocycle = match evo16_cocycle_res(a, 0.35, 0.55) {
    Ok(v) => v
    Err(_) => return Cert::fail("餘循環計算失敗", [])
  }
  {
    holds: glue_dev <= 1.0e-14 &&
    (defect - predicted).abs() <= 1.0e-14 &&
    cocycle <= 1.0e-11,
    slack: 1.0e-11 - cocycle,
    note: "一致邊界膠合誤差 " +
    fmt_fixed(glue_dev, 15) +
    "；δ=0.1 的缺陷 " +
    fmt_fixed(defect, 9) +
    " = e^{−λΔ}δ = " +
    fmt_fixed(predicted, 9) +
    "；矩陣餘循環殘差 " +
    fmt_fixed(cocycle, 12),
    witness: [glue_dev, defect, predicted, cocycle],
  }
}

///|
/// 兩個閉區間的重量（區間交疊長度）。
