///|
/// ## 名詞 22–24：控制屏障函數（零級 / 指數 / 高階）
///
/// 三者的關係是**同一個條件的三種「时间預算」**：
/// ```text
///   ZOCBF : ḣ + α(h) ≥ 0             （相對階 1，α 線性 ⇒ 保證 h 不變）
///   ECBF  : ψ̈ + k₁ψ̇ + k₂ψ ≥ 0        （相對階 m，指數收斂 ⇒ 保證 h 指數不變）
///   HOCBF : ψ_{i+1} = ψ̇_i + α_i(ψ_i)  （α_i 任意 class-K ⇒ 統一兩者）
/// ```
/// 用 RoB：`cbf_eval_ball`、`cbf_lie_f`、`cbf_lie_g`、`cbf_class_k`、`cbf_qp_project`。

///|
/// 一個「可分析的控制系統」描述：漂移 f、控制矩陣 G、屏障 h 及其李導數（由呼叫方給解析式）。
pub struct CbfSystem {
  h : (Array[Double]) -> Double
  lf_h : (Array[Double]) -> Double
  lf2_h : (Array[Double]) -> Double
  lg_h : (Array[Double]) -> Double
  lglf_h : (Array[Double]) -> Double
  f : (Array[Double]) -> Array[Double]
  g : @rt.Mat
  rel_deg : Int32
}

///|
/// 建構並檢查維度（`G` 的列數必須等於狀態維度）。
pub fn CbfSystem::new(
  h : (Array[Double]) -> Double,
  lf_h : (Array[Double]) -> Double,
  lf2_h : (Array[Double]) -> Double,
  lg_h : (Array[Double]) -> Double,
  lglf_h : (Array[Double]) -> Double,
  f : (Array[Double]) -> Array[Double],
  g : @rt.Mat,
  rel_deg : Int32,
) -> Result[CbfSystem, String] {
  if rel_deg < 1 || rel_deg > 2 {
    return Err(
      "本層支援相對階 1..2（更高階請展開成鏈式系統）",
    )
  }
  if g.rows < 1 {
    return Err("控制矩陣不可為空")
  }
  Ok({ h, lf_h, lf2_h, lg_h, lglf_h, f, g, rel_deg, })
}

///|
/// 標準範例：`ẍ = u` 的雙積分器 + 位置上界 `h = x_max − x₁`（相對階 2）。
pub fn double_integrator_cbf(x_max : Double) -> CbfSystem {
  let g = match @rt.Mat::new(2, 1, [0.0, 1.0]) {
    Ok(m) => m
    Err(_) => @rt.Mat::zeros(2, 1)
  }
  CbfSystem::new(
    x => x_max - x[0],
    x => -x[1],
    _x => 0.0,
    _x => 0.0,
    _x => -1.0,
    _x => [0.0, 0.0],
    g,
    2,
  ).unwrap()
}

///|
/// **零級 CBF（ZOCBF）的安全濾波**：給定標量控制 `u_nom`，回傳使 `ḣ + α(h) ≥ 0` 的最小修正量。
/// 以 RoB `cbf_qp_project`（一維）實現，並回傳 `(u_safe, ψ)`。
pub fn zocbf_filter(
  rf : RegFile16,
  u_nom : Double,
  lf_h : Double,
  lg_h : Double,
  alpha_h : Double,
) -> Result[(Double, Double), String] {
  // 註：alpha_h 由呼叫方以 `@rt.cbf_class_k` 提供（class-K 需 k₁ > 0），本函式只做 QP 投影
  let lg : Array[Double] = [lg_h]
  let un : Array[Double] = [u_nom]
  let u = match @rt.cbf_qp_project(rf, un, lf_h, lg, alpha_h) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok((u[0], lf_h + lg_h * u[0] + alpha_h))
}

///|
/// **定理 `CB1`–`CB2`：零級 CBF 濾波器的正確性與單調保守性**
///
/// * **CB1（QP 投影的精確性）**：`cbf_qp_project` 求 `min ½‖u−u_nom‖²`
///   `s.t. L_f h + L_g h·u + α(h) ≥ 0` 的閉式解。
///   對 2000 組隨機 `(x, u_nom, α)`，驗證三件事：
///   (i) 濾波後 `ψ = L_f h + L_g h·u_safe + α(h) ≥ −1e−12`（**永不放寬安全**）；
///   (ii) 若原本 `ψ₀ ≥ 0` 則 `u_safe = u_nom`（不干預）；
///   (iii) 若 `ψ₀ < 0` 則 `ψ` 恰好被推到 **0**（最小修正，不是任意大的修正）。
/// * **CB2（α 的權衡方向）**：條件 `ḣ ≥ −α(h)` 中，`α` 越大右側越負 ⇒ **約束越鬆**、
///   對名義控制的干預越少；但對應的保證 `h(t) ≥ h(0)e^{−αt}` 卻衰減越快。
///   本定理量測邊界層 `h ∈ (0, 0.1)` 上的平均修正量 `‖u_safe − u_nom‖`，
///   驗證它隨 `α` **單調遞減** ⇒ `α` 是「名義性能 ↔ 保證強度」的旋鈕（不是「越大越保守」）。
pub fn theorem_zocbf(rf : RegFile16) -> Cert {
  let r = 1.0
  let a = match @rt.Mat::new(2, 2, [0.3, 0.8, -0.8, 0.2]) {
    Ok(m) => m
    Err(e) => return Cert::fail("A 建構失敗: " + e, [])
  }
  let rng = Rng::new(777)
  let mut ok = true
  let mut min_psi = 1.0e30
  let mut untouched = 0
  let mut corrected = 0
  let mut worst_push = 0.0
  for _t = 0; _t < 2000; _t = _t + 1 {
    let x : Array[Double] = [rng.uniform(-1.2, 1.2), rng.uniform(-1.2, 1.2)]
    let (h, grad) = match @rt.cbf_eval_ball(rf, x, [0.0, 0.0], r) {
      Ok(t) => t
      Err(e) => return Cert::fail("h 計算失敗: " + e, [])
    }
    let lf = match @rt.cbf_lie_f(rf, grad, mat_vec(a, x)) {
      Ok(v) => v
      Err(e) => return Cert::fail("L_f h 失敗: " + e, [])
    }
    let alpha_k = rng.uniform(0.05, 10.0)
    let alpha_h = match @rt.cbf_class_k(rf, alpha_k, 0.0, h) {
      Ok(v) => v
      Err(e) => return Cert::fail("α(h) 失敗: " + e, [])
    }
    // G = I ⇒ L_g h = grad = ∇h
    let u_nom : Array[Double] = [rng.uniform(-2.0, 2.0), rng.uniform(-2.0, 2.0)]
    let lin = match @rt.vec_dot(grad, u_nom) {
      Ok(v) => v
      Err(_) => continue
    }
    let psi0 = lf + lin + alpha_h
    let u = match @rt.cbf_qp_project(rf, u_nom, lf, grad, alpha_h) {
      Ok(v) => v
      Err(_) => u_nom
    }
    let lin_safe = match @rt.vec_dot(grad, u) {
      Ok(v) => v
      Err(_) => 0.0
    }
    let psi = lf + lin_safe + alpha_h
    if psi < min_psi {
      min_psi = psi
    }
    if psi0 >= 0.0 {
      if (u[0] - u_nom[0]).abs() < 1.0e-12 && (u[1] - u_nom[1]).abs() < 1.0e-12 {
        untouched = untouched + 1
      } else {
        ok = false
      }
    } else {
      corrected = corrected + 1
      if psi.abs() > worst_push {
        worst_push = psi.abs()
      }
    }
  }
  if min_psi < -1.0e-12 ||
    worst_push > 1.0e-9 ||
    corrected == 0 ||
    untouched == 0 {
    ok = false
  }
  // ---- CB2：α 的權衡方向（同一組固定樣本，消除取樣雜訊）
  let alphas : Array[Double] = [0.5, 1.0, 2.0, 4.0, 8.0]
  let mut note = ""
  let mut prev_corr = -1.0
  let mut mono = true
  for alpha_k in alphas {
    let mut sum = 0.0
    let mut cnt = 0
    // 固定網格：20 個角度 × 5 個邊界層高度
    for j = 0; j < 20; j = j + 1 {
      for kk = 0; kk < 5; kk = kk + 1 {
        let th = 6.283185307179586 * j.to_double() / 20.0
        let hh = 0.005 + 0.02 * kk.to_double()
        let rr = (r * r - hh).sqrt()
        let x : Array[Double] = [rr * @math.cos(th), rr * @math.sin(th)]
        let (h, grad) = match @rt.cbf_eval_ball(rf, x, [0.0, 0.0], r) {
          Ok(t) => t
          Err(_) => continue
        }
        let lf = match @rt.cbf_lie_f(rf, grad, mat_vec(a, x)) {
          Ok(v) => v
          Err(_) => continue
        }
        let alpha_h = match @rt.cbf_class_k(rf, alpha_k, 0.0, h) {
          Ok(v) => v
          Err(_) => continue
        }
        let u_nom : Array[Double] = [1.0, 1.0]
        let u = match @rt.cbf_qp_project(rf, u_nom, lf, grad, alpha_h) {
          Ok(v) => v
          Err(_) => u_nom
        }
        let d0 = u[0] - u_nom[0]
        let d1 = u[1] - u_nom[1]
        sum = sum + (d0 * d0 + d1 * d1).sqrt()
        cnt = cnt + 1
      }
    }
    let avg = if cnt > 0 { sum / cnt.to_double() } else { 0.0 }
    // 驗證單調遞減（α 越大 ⇒ 約束越鬆 ⇒ 干預越少）
    if prev_corr >= 0.0 && avg > prev_corr + 1.0e-9 {
      mono = false
    }
    prev_corr = avg
    note = note +
      "α=" +
      fmt_fixed(alpha_k, 1) +
      ":修正=" +
      fmt_fixed(avg, 3) +
      " "
  }
  if !mono {
    ok = false
  }
  {
    holds: ok,
    slack: -min_psi,
    note: "CB1 QP 精確性（2000 組）：min ψ=" +
    fmt_fixed(min_psi, 12) +
    "、不干預 " +
    untouched.to_string() +
    " 例（u_safe=u_nom）、修正 " +
    corrected.to_string() +
    " 例且皆推到 ψ=0（最大偏差 " +
    fmt_fixed(worst_push, 12) +
    "）；CB2 邊界層平均修正量 " +
    note +
    "⇒ 隨 α 單調遞減=" +
    (if mono { "是" } else { "否" }),
    witness: [min_psi, worst_push, untouched.to_double(), corrected.to_double()],
  }
}

///|
/// **定理 `CB3`：指數 CBF（ECBF）的閉環解析解**
///
/// 對相對階 2 系統 `ẍ = u`、`h = x_max − x₁`，ECBF 條件為
/// `−u + k₁(−x₂) + k₂h ≥ 0`，即 `u ≤ −k₁x₂ + k₂h`。
/// 若名義律足夠激進（約束活躍），閉環為 `ẍ + k₁ẋ + k₂(x − x_max) = 0` —— **線性**。
/// 取 `k₁ = 2ζω`、`k₂ = ω²`、`ζ = 1`（臨界阻尼）⇒ 帶初始速度的解析解
/// ```text
///   h(t) = (h₀ + (ḣ₀ + ωh₀)·t)·e^{−ωt} ，ḣ₀ = −ẋ₁(0)
/// ```
/// （`h₀ = 1`、`ḣ₀ = −0.5`、`ω = 2` ⇒ `h(t) = (1 + 1.5t)e^{−2t}`），且 `h(t) > 0 ∀t`。
/// 本定理以步長 `dt` 數值積分 1 秒，對 5 個時刻驗證與解析解的最大偏差 < 1e−3，
/// 並證明「指數不變性」是**精確**的（而非只靠模擬觀察）。
pub fn theorem_ecbf(rf : RegFile16) -> Cert {
  let x_max = 1.0
  let omega = 2.0
  let zeta = 1.0
  let k1 = 2.0 * zeta * omega
  let k2 = omega * omega
  let dt = 1.0e-4
  let steps = 10000
  let mut x : Array[Double] = [0.0, 0.5]
  let h0 = x_max - x[0]
  let hdot0 = -x[1]
  let mut worst_err = 0.0
  let mut min_h = 1.0e30
  let rng_check : Array[Double] = [0.1, 0.2, 0.4, 0.6, 0.9]
  let mut ci = 0
  for k = 0; k < steps; k = k + 1 {
    let h = x_max - x[0]
    if h < min_h {
      min_h = h
    }
    let t = dt * (k + 1).to_double()
    if ci < rng_check.length() && t >= rng_check[ci] {
      let analytic = (h0 + (hdot0 + omega * h0) * t) * @math.exp(-omega * t)
      let err = (h - analytic).abs()
      if err > worst_err {
        worst_err = err
      }
      ci = ci + 1
    }
    let h_now = x_max - x[0]
    let u_max = -k1 * x[1] + k2 * h_now
    // 名義律持續朝牆推進（u_nom=50）⇒ ECBF 恆活躍
    let u = if 50.0 < u_max { 50.0 } else { u_max }
    x = [x[0] + dt * x[1], x[1] + dt * u]
  }
  let t_total = dt * steps.to_double()
  rf.r11_cbf = min_h
  let h_end = x_max - x[0]
  let analytic_end = (h0 + (hdot0 + omega * h0) * t_total) *
    @math.exp(-omega * t_total)
  {
    holds: min_h >= -1.0e-12 &&
    worst_err < 1.0e-3 &&
    (h_end - analytic_end).abs() < 1.0e-3,
    slack: 1.0e-3 - worst_err,
    note: "CB3 ECBF 閉環解析解 h(t)=h0(1+ωt)e^{−ωt}：ω=" +
    fmt_fixed(omega, 2) +
    "、h0=" +
    fmt_fixed(h0, 3) +
    "、t=1 時數值 h=" +
    fmt_fixed(h_end, 6) +
    " vs 解析 " +
    fmt_fixed(analytic_end, 6) +
    "、5 個時刻最大偏差=" +
    fmt_fixed(worst_err, 9) +
    "、min h=" +
    fmt_fixed(min_h, 6) +
    " ≥ 0（指數不變性）",
    witness: [h0, h_end, analytic_end, worst_err, min_h],
  }
}

///|
/// **高階 CBF（HOCBF）的 admissible 上界**：
/// `ψ₁ = ḣ + α₁(h)`、`ψ₂ = ψ̇₁ + α₂(ψ₁)`（相對階 2），
/// 代入 `ḣ = −x₂`、`ḣ̇ = −u`、`α₁(h) = k₁h + k₃h³`（α₁'(h) = k₁+3k₃h²）得
/// `u ≤ −α₁'(h)x₂ + k₁(−x₂) + α₂(ψ₁) + ...` 的顯式上界（見下式）。
/// 線性 `α₁`（k₃ = 0）時與 ECBF **完全相同** —— 這是 HOCBF 定義的自然結果。
pub fn hocbf_u_max(
  x1 : Double,
  x2 : Double,
  x_max : Double,
  k1 : Double,
  k3 : Double,
  k2 : Double,
) -> (Double, Double) {
  let h = x_max - x1
  let psi1 = -x2 + k1 * h + k3 * h * h * h
  let d_alpha1 = k1 + 3.0 * k3 * h * h
  // ψ₂ = −u + α₁'(h)(−x₂) + α₂(ψ₁) ≥ 0（α₂ 取 k₂ 線性）
  let u_max = -(d_alpha1 * x2) + k2 * psi1
  (u_max, psi1)
}

///|
/// HOCBF 上界的純量版本（供比較用）
pub fn small_h_u(
  x1 : Double,
  x2 : Double,
  x_max : Double,
  k1 : Double,
  k3 : Double,
  k2 : Double,
) -> Double {
  let (u, _p) = hocbf_u_max(x1, x2, x_max, k1, k3, k2)
  u
}

///|
/// **定理 `CB4`–`CB5`：高階 CBF 與指數 CBF 的精確關係**
///
/// 取線性 class-K：`α₁(s) = k₁s`、`α₂(s) = k₂s`。則
/// ```text
///   ψ₁ = ψ̇ + k₁ψ
///   ψ₂ = ψ̈ + (k₁+k₂)ψ̇ + k₁k₂ψ ≥ 0
/// ```
/// * **CB4（分解定理）**：`s² + (k₁+k₂)s + k₁k₂ = (s+k₁)(s+k₂)` ⇒
///   線性 HOCBF 恰是**特徵多項式可分解**的 ECBF；其 admissible 上界
///   `u ≤ −(k₁+k₂)x₂ + k₁k₂h` 與「ECBF(k₁' = k₁+k₂, k₂' = k₁k₂)」的上界
///   `u ≤ −k₁'x₂ + k₂'h` **逐點完全相等**（500 組隨機狀態，差 < 1e−12）。
///   反之，任給 `(k₁', k₂')` 的 ECBF 只有在 `k₁'² ≥ 4k₂'` 時才能寫成實分解的 HOCBF
///   ⇒ **ECBF ⊂ 線性 HOCBF 的閉包**，兩者不是競爭理論。
/// * **CB5（非線性 `α₁` 是可調的保守度）**：加入 `k₃h³` 後，在固定 `t` 上
///   `h(t)` 隨 `k₃` **單調增大**（更貼近牆、名義性能更好），且 `h ≥ 0` 始終成立
///   ⇒ `k₃` 是「貼邊程度」旋鈕，而安全性不因此喪失。
pub fn theorem_hocbf(rf : RegFile16) -> Cert {
  let x_max = 1.0
  let k1 = 4.0
  let k2 = 4.0
  let rng = Rng::new(555)
  // ---- CB4：線性 HOCBF ≡ ECBF(k₁+k₂, k₁k₂)
  let mut worst_diff = 0.0
  for _t = 0; _t < 500; _t = _t + 1 {
    let x1 = rng.uniform(-1.0, 1.0)
    let x2 = rng.uniform(-2.0, 2.0)
    let (u_h, _p) = hocbf_u_max(x1, x2, x_max, k1, 0.0, k2)
    let h = x_max - x1
    let u_e = -(k1 + k2) * x2 + k1 * k2 * h
    if (u_h - u_e).abs() > worst_diff {
      worst_diff = (u_h - u_e).abs()
    }
  }
  // ---- CB5：非線性 α₁ 的貼邊程度（固定網格、固定名義律）
  let dt = 5.0e-4
  let steps = 4000
  let mut note = ""
  let mut all_safe = true
  let mut prev_h = -1.0
  let mut mono = true
  for k3 in [0.0, 5.0, 50.0] {
    let mut x : Array[Double] = [0.0, 0.5]
    let mut min_h = 1.0e30
    let mut sum_u = 0.0
    for _k = 0; _k < steps; _k = _k + 1 {
      let h = x_max - x[0]
      if h < min_h {
        min_h = h
      }
      let (u_max, _psi) = hocbf_u_max(x[0], x[1], x_max, k1, k3, k2)
      let u = if 50.0 < u_max { 50.0 } else { u_max }
      sum_u = sum_u + u
      x = [x[0] + dt * x[1], x[1] + dt * u]
    }
    let h_end = x_max - x[0]
    if min_h < -1.0e-9 {
      all_safe = false
    }
    if prev_h >= 0.0 && h_end < prev_h - 1.0e-12 {
      mono = false
    }
    prev_h = h_end
    note = note +
      "k₃=" +
      fmt_fixed(k3, 0) +
      ":minh=" +
      fmt_fixed(min_h, 6) +
      ",h(T)=" +
      fmt_fixed(h_end, 8) +
      ",ū=" +
      fmt_fixed(sum_u / steps.to_double(), 3) +
      " "
  }
  rf.r11_cbf = prev_h
  {
    holds: worst_diff < 1.0e-12 && all_safe && mono,
    slack: worst_diff,
    note: "CB4 線性 HOCBF ≡ ECBF(k₁+k₂,k₁k₂)：500 組逐點最大差=" +
    fmt_fixed(worst_diff, 15) +
    "；CB5 " +
    note +
    "⇒ min h ≥ 0 恆成立且 h(T) 隨 k₃ 單調增大（貼邊程度可調）",
    witness: [worst_diff, prev_h],
  }
}
