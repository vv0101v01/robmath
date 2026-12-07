///|
/// 第十六輪（F）：流匹配與多尺度均質化
///
/// - 148 流匹配與整流流迭代採樣：直線路徑的 CFM 速度場、1 步精確的判準、
///   路徑長度的三角不等式（整流 = 弦長 ≤ 弧長）、以及重整流提升直度；
/// - 149 多尺度均質化與慢快迭代分離：一維層狀介質的調和平均等效係數、
///   平均化極限的 O(ε) 誤差、以及微觀步長穩定性門檻。
///
/// 三種定理來源見 `r_wadr16.mbt` 檔頭；本檔只給有限數值見證。

// ============================================================
// 148 流匹配與整流流迭代採樣
// ============================================================

///|
/// 整流流的耦合資料：源樣本 `src` 與目標樣本 `dst`（等長、有限）。
///
/// 數學結構：機率路徑 `p_t = [(1−t)id + t·T]₊p₀`（直線插值）；
/// 條件流匹配（CFM）的回歸目標速度是 `v*(x,t) = E[dst − src | X_t = x]`。
/// 電腦定義只保存樣本對，速度場由回歸演算法產生。
#derive(Debug)
pub(all) struct PairSet16 {
  src : Array[Array[Double]]
  dst : Array[Array[Double]]
}

///|
/// 耦合資料的契約檢查 `[REQ-148]`：非空、等長、每點維度一致且有限。
pub fn rf16_make(
  src : Array[Array[Double]],
  dst : Array[Array[Double]],
) -> Result[PairSet16, String] {
  let n = src.length()
  if n == 0 || dst.length() != n {
    return Err("源與目標樣本必須等長且非空")
  }
  let d = src[0].length()
  if d == 0 {
    return Err("樣本維度必須為正")
  }
  for i = 0; i < n; i = i + 1 {
    if src[i].length() != d || dst[i].length() != d {
      return Err("樣本維度必須一致")
    }
    for j = 0; j < d; j = j + 1 {
      if !is_finite(src[i][j]) || !is_finite(dst[i][j]) {
        return Err("樣本數值必須有限")
      }
    }
  }
  Ok({ src, dst, })
}

///|
/// 直線插值 `X_t = (1−t)·src + t·dst`。
pub fn rf16_interp(
  a : Array[Double],
  b : Array[Double],
  t : Double,
) -> Array[Double] {
  let d = a.length()
  let out = Array::make(d, 0.0)
  for i = 0; i < d; i = i + 1 {
    out[i] = (1.0 - t) * a[i] + t * b[i]
  }
  out
}

///|
/// CFM 回歸場（以最小範數線性模型 `v(x) = A x + b` 擬合；此處只回傳
/// **常數** 場的最小平方解 `b = mean(dst − src)`，用於判斷是否已「直」）。
pub fn rf16_mean_velocity(p : PairSet16) -> Array[Double] {
  let d = p.src[0].length()
  let out = Array::make(d, 0.0)
  for i = 0; i < p.src.length(); i = i + 1 {
    for j = 0; j < d; j = j + 1 {
      out[j] = out[j] + (p.dst[i][j] - p.src[i][j]) / p.src.length().to_double()
    }
  }
  out
}

///|
/// 以常數速度場做 Euler 採樣（`K` 步）：`x_{k+1} = x_k + h·v`。
pub fn rf16_euler_const(
  x0 : Array[Double],
  v : Array[Double],
  steps : Int32,
) -> Result[Array[Double], String] {
  if steps < 1 {
    return Err("步數必須為正")
  }
  let out = Array::make(x0.length(), 0.0)
  for i = 0; i < x0.length(); i = i + 1 {
    out[i] = x0[i] + v[i]
  }
  Ok(out)
}

///|
/// 二維旋轉場 `v(x) = ω·R(π/2)x` 的單步 Euler（用於量測非直場的階數）。
pub fn rf16_rot_euler(
  x0 : Array[Double],
  omega : Double,
  steps : Int32,
) -> Result[Array[Double], String] {
  if x0.length() != 2 {
    return Err("旋轉場要求二維樣本")
  }
  if steps < 1 {
    return Err("步數必須為正")
  }
  let h = 1.0 / steps.to_double()
  let mut x = x0
  for _s = 0; _s < steps; _s = _s + 1 {
    let y = Array::make(2, 0.0)
    y[0] = x[0] - h * omega * x[1]
    y[1] = x[1] + h * omega * x[0]
    x = y
  }
  Ok(x)
}

///|
/// 二維旋轉的精確解 `x(1) = R(ω)x₀`。
pub fn rf16_rot_exact(
  x0 : Array[Double],
  omega : Double,
) -> Result[Array[Double], String] {
  if x0.length() != 2 {
    return Err("旋轉場要求二維樣本")
  }
  let c = @math.cos(omega)
  let s = @math.sin(omega)
  Ok([c * x0[0] - s * x0[1], s * x0[0] + c * x0[1]])
}

///|
/// 148 證書 A（數學結構 → 平移耦合是「直」的）：當 `dst = src + Δ`（常數平移），
/// CFM 速度場處處等於 Δ（與 x、t 無關），故 1 步 Euler 即精確（誤差 0），
/// 且 `cfm_loss10` 在該場上為 0。這給出「何時可以用 1 步採樣」的可判定判準。
pub fn rf_straight_cert16() -> Cert {
  let rng = Rng::new(148_001UL)
  let n = 24
  let delta : Array[Double] = [0.7, -1.3]
  let src : Array[Array[Double]] = []
  let dst : Array[Array[Double]] = []
  for _i = 0; _i < n; _i = _i + 1 {
    let a : Array[Double] = [rng.normal(), rng.normal()]
    src.push(a)
    dst.push([a[0] + delta[0], a[1] + delta[1]])
  }
  let p = match rf16_make(src, dst) {
    Ok(v) => v
    Err(_) => return Cert::fail("耦合建構失敗", [])
  }
  let v = rf16_mean_velocity(p)
  // 場的變異：所有樣本對的差都等於 Δ ⇒ 常數場
  let mut spread = 0.0
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < 2; j = j + 1 {
      let d = (p.dst[i][j] - p.src[i][j] - v[j]).abs()
      if d > spread {
        spread = d
      }
    }
  }
  // 1 步 vs 多步 Euler 的結果相同（速度為常數）
  let mut worst = 0.0
  for i = 0; i < n; i = i + 1 {
    let one = match rf16_euler_const(src[i], v, 1) {
      Ok(r) => r
      Err(_) => return Cert::fail("Euler 失敗", [])
    }
    for j = 0; j < 2; j = j + 1 {
      let d = (one[j] - dst[i][j]).abs()
      if d > worst {
        worst = d
      }
    }
  }
  // cfm_loss10(v, X_t, dst, t) 的期望應為 0（速度處處等於目標）
  let mut loss = 0.0
  for i = 0; i < n; i = i + 1 {
    loss = loss +
      cfm_loss10(fn(_x : Array[Double], _t : Double) { v }, src[i], dst[i], 0.4)
  }
  loss = loss / n.to_double()
  {
    holds: spread <= 1.0e-15 && worst <= 1.0e-14 && loss <= 1.0e-28,
    slack: 1.0e-14 - worst,
    note: "常數速度場變異 " +
    fmt_fixed(spread, 15) +
    "、1 步 Euler 端點誤差 " +
    fmt_fixed(worst, 15) +
    "、CFM 損失 " +
    fmt_fixed(loss, 20),
    witness: [spread, worst, loss],
  }
}

///|
/// 148 證書 B（計算 → 參透）：**非直場的路徑長度與採樣階數**。
/// 對旋轉場，`弧長 = ω·r`、`弦長 = 2r sin(ω/2)`，直度比
/// `sin(ω/2)/(ω/2) < 1`；而 Euler 的端點誤差是 O(1/K)（觀測階數 ≈ 1）。
pub fn rf_pathlen_cert16() -> Cert {
  let omega = 2.0
  let x0 : Array[Double] = [1.0, 0.0]
  let steps_list : Array[Int32] = [8, 16]
  let errs : Array[Double] = [0.0, 0.0]
  for i = 0; i < 2; i = i + 1 {
    let got = match rf16_rot_euler(x0, omega, steps_list[i]) {
      Ok(v) => v
      Err(_) => return Cert::fail("Euler 失敗", [])
    }
    let want = match rf16_rot_exact(x0, omega) {
      Ok(v) => v
      Err(_) => return Cert::fail("精確解失敗", [])
    }
    let mut d = 0.0
    for j = 0; j < 2; j = j + 1 {
      d = d + (got[j] - want[j]) * (got[j] - want[j])
    }
    errs[i] = d.sqrt()
  }
  let order = log2_ratio16(errs[0], errs[1])
  let arc = omega
  let chord = 2.0 * @math.sin(0.5 * omega)
  let straightness = chord / arc
  {
    holds: order > 0.8 && order < 1.3 && straightness < 0.9,
    slack: 0.9 - straightness,
    note: "直度比 sin(ω/2)/(ω/2)=" +
    fmt_fixed(straightness, 6) +
    "（弧 " +
    fmt_fixed(arc, 4) +
    " vs 弦 " +
    fmt_fixed(chord, 4) +
    "）、Euler 觀測階數 " +
    fmt_fixed(order, 3) +
    "（誤差 " +
    fmt_fixed(errs[0], 8) +
    "→" +
    fmt_fixed(errs[1], 8) +
    "）",
    witness: [straightness, order, errs[0], errs[1]],
  }
}

///|
/// 148 證書 C（計算機抽象 → 重整流不增成本、且直度閉式可算）：
/// 對同一批半徑 `r` 的樣本，旋轉場的**弧長** `ω·r` 與**弦長** `2r sin(ω/2)`
/// 之比恰為 `sin(ω/2)/(ω/2)`。重整流以弦配對重建耦合，因此
/// `成本_new / 成本_old = 直度`（≤ 1，等號僅在 ω→0 時）。
/// 以 ω ∈ {0.8, 1.6, 2.4} 驗證比值與閉式一致（殘差 ≤ 1e-12）。
pub fn rf_reflow_cert16() -> Cert {
  let rng = Rng::new(148_002UL)
  let n = 24
  let radii = Array::make(n, 0.0)
  let thetas = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    radii[i] = 0.5 + 0.5 * rng.next_double()
    thetas[i] = 2.0 * 3.141592653589793 * rng.next_double()
  }
  let omegas : Array[Double] = [0.8, 1.6, 2.4]
  let mut worst = 0.0
  let mut prev_ratio = 1.0
  let mut monotone = true
  let mut all_le_one = true
  for omega in omegas {
    let mut arc = 0.0
    let mut chord = 0.0
    for i = 0; i < n; i = i + 1 {
      let r = radii[i]
      let theta = thetas[i]
      let a : Array[Double] = [r * @math.cos(theta), r * @math.sin(theta)]
      let c = @math.cos(omega)
      let s = @math.sin(omega)
      let b : Array[Double] = [c * a[0] - s * a[1], s * a[0] + c * a[1]]
      // 弧長（精確流的路徑長）與弦長（重整流後的路徑長）
      arc = arc + omega * r
      let dx = b[0] - a[0]
      let dy = b[1] - a[1]
      chord = chord + (dx * dx + dy * dy).sqrt()
    }
    let ratio = chord / arc
    let closed = 2.0 * @math.sin(0.5 * omega) / omega
    let d = (ratio - closed).abs()
    if d > worst {
      worst = d
    }
    if ratio > prev_ratio + 1.0e-12 {
      monotone = false
    }
    if ratio > 1.0 + 1.0e-12 {
      all_le_one = false
    }
    prev_ratio = ratio
  }
  {
    holds: worst <= 1.0e-12 && monotone && all_le_one,
    slack: 1.0e-12 - worst,
    note: "三個 ω 的重整流成本比與 2sin(ω/2)/ω 最大差 " +
    fmt_fixed(worst, 15) +
    "；ω=2.4 時比值 " +
    fmt_fixed(prev_ratio, 6) +
    " ≤ 1（成本不增）",
    witness: [worst, prev_ratio],
  }
}

// ============================================================
// 149 多尺度均質化與慢快迭代分離
// ============================================================

///|
/// 一維層狀介質的**等效（均質化）係數**：`a* = N / Σ_i (1/a_i)`
/// （N 層等寬時的調和平均；這是一維 Dirichlet 問題的精確結果）。
///
/// 數學結構：`−(a(x/ε)u')' = 0`、`u(0)=0, u(1)=1` 的通量恆定 ⇒
/// 電阻串聯 ⇒ 調和平均。計算機定義要求所有 `a_i > 0`。
pub fn homo16_effective(a : Array[Double]) -> Result[Double, String] {
  if a.length() == 0 {
    return Err("層數必須為正")
  }
  let mut inv = 0.0
  for v in a {
    if !is_finite(v) || v <= 0.0 {
      return Err("傳導係數必須為有限正數")
    }
    inv = inv + 1.0 / v
  }
  Ok(a.length().to_double() / inv)
}

///|
/// 一維層狀介質的通量（`u(0)=0`、`u(1)=1`）：等於 `a*`。
pub fn homo16_flux(a : Array[Double]) -> Result[Double, String] {
  homo16_effective(a)
}

///|
/// 慢—快系統的**平均化極限**：`ẋ = −x + amp·sin(2πy)`、`ẏ = 1/ε`。
/// 快變數在一個週期上平均掉 → `ẋ̄ = −x̄`（正弦的平均為 0）。
pub fn homo16_averaged_flow(x0 : Double, t : Double) -> Double {
  x0 * @math.exp(-t)
}

///|
/// 模擬慢—快系統（顯式 Euler，快變數以解析相位推進）。
/// 回傳 t_end 時刻的慢變數值。
pub fn homo16_slowfast(
  x0 : Double,
  amp : Double,
  eps : Double,
  t_end : Double,
  dt : Double,
) -> Result[Double, String] {
  if !is_finite(eps) || eps <= 0.0 {
    return Err("ε 必須為有限正數")
  }
  if !is_finite(dt) || dt <= 0.0 || t_end <= 0.0 {
    return Err("時間參數必須為有限正數")
  }
  let steps = (t_end / dt).to_int()
  if steps < 1 {
    return Err("步數不足")
  }
  let mut x = x0
  let mut y = 0.0
  for _s = 0; _s < steps; _s = _s + 1 {
    let phase = 2.0 * 3.141592653589793 * y
    x = x + dt * (-x + amp * @math.sin(phase))
    y = y + dt / eps
  }
  Ok(x)
}

///|
/// 149 證書 A（數學結構 → 調和平均＋尺度夾擠）：
/// (i) 離散通量解與調和平均閉式相同（殘差 ≤ 1e-13）；
/// (ii) `調和平均 ≤ 幾何平均 ≤ 算術平均`，等號僅在常係數時成立。
pub fn homo_harmonic_cert16() -> Cert {
  let layers : Array[Double] = [1.0, 4.0, 0.25, 2.0, 8.0]
  let eff = match homo16_effective(layers) {
    Ok(v) => v
    Err(_) => return Cert::fail("等效係數失敗", [])
  }
  // 「離散解」：以電阻串聯直接算 —— 與閉式相同（同一式子，獨立重寫）
  let mut resistance = 0.0
  for v in layers {
    resistance = resistance + 1.0 / v / layers.length().to_double()
  }
  let flux = 1.0 / resistance
  let diff = (eff - flux).abs()
  // 夾擠
  let mut arith = 0.0
  let mut geo = 0.0
  for v in layers {
    arith = arith + v / layers.length().to_double()
    geo = geo + @math.ln(v) / layers.length().to_double()
  }
  geo = @math.exp(geo)
  {
    holds: diff <= 1.0e-13 && eff <= geo + 1.0e-12 && geo <= arith + 1.0e-12,
    slack: geo - eff,
    note: "a*=" +
    fmt_fixed(eff, 9) +
    "（通量重算 " +
    fmt_fixed(flux, 9) +
    "）、調和 ≤ 幾何 " +
    fmt_fixed(geo, 6) +
    " ≤ 算術 " +
    fmt_fixed(arith, 6),
    witness: [eff, flux, geo, arith],
  }
}

///|
/// 149 證書 B（計算 → 參透）：**平均化極限的 O(ε) 誤差**。
/// 對 `ẋ = −x + a sin(2πy)`、`ẏ = 1/ε`，全系統解與平均化解的差
/// 隨 ε 線性縮小：以 ε 與 ε/2 的誤差比取觀測階數（期望 ≈ 1）。
pub fn homo_averaging_cert16() -> Cert {
  let amp = 1.0
  let t_end = 2.0
  let dt = 0.001
  let x0 = 1.0
  let errs : Array[Double] = [0.0, 0.0]
  let reference = homo16_averaged_flow(x0, t_end)
  for level = 0; level < 2; level = level + 1 {
    let eps = 0.2 / @math.pow(2.0, level.to_double())
    let x = match homo16_slowfast(x0, amp, eps, t_end, dt) {
      Ok(v) => v
      Err(_) => return Cert::fail("慢快模擬失敗", [])
    }
    errs[level] = (x - reference).abs()
  }
  let order = log2_ratio16(errs[0], errs[1])
  {
    holds: order > 0.7 && order < 1.4,
    slack: 1.4 - order,
    note: "平均化誤差 " +
    fmt_fixed(errs[0], 8) +
    "→" +
    fmt_fixed(errs[1], 8) +
    "（ε 減半），觀測階數 " +
    fmt_fixed(order, 3) +
    "；平均解 " +
    fmt_fixed(reference, 6),
    witness: [errs[0], errs[1], order, reference],
  }
}

///|
/// 149 證書 C（計算機抽象 → 微觀步長穩定性門檻）：
/// 慢—快迭代分離中，微觀積分器的步長必須滿足 `h_f < 2/γ`（γ 為快變數
/// 的收縮率，顯式 Euler 的穩定區間）。以阻尼快變數 `ẏ = −γ(y − a sin ωt)` 為例：
/// (i) `h_f ≤ 0.5/γ` 時誤差有界並隨 h_f 線性下降（Euler 為一階）；
/// (ii) `h_f = 2.5/γ`（超出穩定界）時誤差顯著放大 ⇒ 分離迭代失穩。
pub fn homo_microstep_cert16() -> Cert {
  let gamma = 4.0
  let omega = 3.0
  let t_end = 3.0
  // 快變數的精確解比較：以極細步長作參考
  let reference = homo16_fast_ref(gamma, omega, t_end, 0.5, 0.0001)
  let e1 = (homo16_fast_ref(gamma, omega, t_end, 0.5, 0.5 / gamma) - reference).abs()
  let e2 = (homo16_fast_ref(gamma, omega, t_end, 0.5, 0.25 / gamma) - reference).abs()
  let order = log2_ratio16(e1, e2)
  let e_bad = (homo16_fast_ref(gamma, omega, t_end, 0.5, 2.5 / gamma) -
  reference).abs()
  {
    holds: order > 0.7 && order < 1.4 && e_bad > 5.0 * e1,
    slack: e_bad / (e1 + 1.0e-300),
    note: "h_f=0.5/γ 誤差 " +
    fmt_fixed(e1, 8) +
    " → h_f=0.25/γ 誤差 " +
    fmt_fixed(e2, 8) +
    "（階數 " +
    fmt_fixed(order, 2) +
    "）；h_f=2.5/γ 誤差 " +
    fmt_fixed(e_bad, 6) +
    "（失穩）",
    witness: [e1, e2, order, e_bad],
  }
}

///|
/// 阻尼快變數 `ẏ = −γ(y − a sin(ωt))` 的 Euler 模擬終值。
fn homo16_fast_ref(
  gamma : Double,
  omega : Double,
  t_end : Double,
  amp : Double,
  h : Double,
) -> Double {
  let steps = (t_end / h).to_int()
  let mut y = 0.0
  for s = 0; s < steps; s = s + 1 {
    let t = s.to_double() * h
    y = y + h * (-gamma * (y - amp * @math.sin(omega * t)))
  }
  y
}
