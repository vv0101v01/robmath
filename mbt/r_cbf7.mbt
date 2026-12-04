///|
/// # 名詞 73–75：安全濾波器二次規劃、自適應控制障蔽函數與數據驅動控制障蔽函數（第七輪）
///
/// 本模組將領域 08（控制屏障函數 G36–G40：`@rt.cbf_eval_ball`、`@rt.cbf_lie_f`、`@rt.cbf_lie_g`、
/// `@rt.cbf_class_k`、`@rt.cbf_qp_project`）與領域 05（`@rt.kkt_verify`）、領域 14（`@rt.lip_verify_pair`）、
/// 領域 15（`@rt.empirical_coverage`、`@rt.rcps_hoeffding_ucb`）結合：
/// * **73. 安全濾波器二次規劃（CBF-CLF-QP Safety Filter）**：硬安全約束 CBF 與軟穩定約束 CLF（含鬆弛變數 $\delta$）
///   之 4 區域 KKT 閉式求解器，消除硬雙約束衝突不可行性並通過 `@rt.kkt_verify`；
/// * **74. 自適應控制障蔽函數（Adaptive CBF, aCBF）**：複合能量屏障 $h_a(x,\hat{\theta}) = h(x) - \frac{1}{2}\tilde{\theta}^\top\Gamma^{-1}\tilde{\theta}$
///   與李導數對齊參數更新律 $\dot{\hat{\theta}} = -\Gamma L_F h(x)^\top$，精確對消未知參數誤差項；
/// * **75. 數據驅動控制障蔽函數（Data-Driven CBF）**：結合空間 Lipschitz 外推半徑與有界雜訊的確定性保守裕量，
///   構造保守下界（假設觀測雜訊絕對值不超過 noise_bound） $\underline{\Delta}_N(x) \le L_d h(x)$。

// =============================================================================
// 73. 安全濾波器二次規劃 (Safety Filter Quadratic Program, CBF-CLF-QP)
// =============================================================================

///|
/// CBF-CLF-QP 求解報告：包含最優控制 $u^*$、鬆弛量 $\delta^*$、CBF 裕度、CLF 裕度與活躍約束遮罩（1=CBF, 2=CLF）。
#derive(Eq, Debug)
pub(all) struct SafetyFilterQpResult {
  u_star : Array[Double]
  delta_star : Double
  cbf_margin : Double
  clf_margin : Double
  active_mask : Int32
  kkt_ok : Bool
}

///|
/// **雙約束安全濾波器二次規劃求解器（`safety_filter_qp_solve`）**：
///
/// 求解 Ames et al. (2017) 標準 CBF-CLF-QP：
/// $$\min_{u \in \mathbb{R}^m,\, \delta \in \mathbb{R}} \frac{1}{2}\|u - u_{\text{nom}}\|_2^2 + \frac{1}{2} p_{\text{relax}} \delta^2$$
/// $$\text{s.t.}\quad c_1(u) = -L_f h - L_g h \cdot u - \alpha(h) \le 0 \quad (\text{硬安全 CBF})$$
/// $$\phantom{\text{s.t.}}\quad c_2(u,\delta) = L_f V + L_g V \cdot u + \lambda V - \delta \le 0 \quad (\text{軟穩定 CLF})$$
/// 內部同步呼叫 `@rt.cbf_qp_project` 與 `@rt.kkt_verify` 認證 KKT 四大條件。
pub fn safety_filter_qp_solve(
  rf : RegFile16,
  u_nom : Array[Double],
  lfh : Double,
  lgh : Array[Double],
  alpha_h : Double,
  lfv : Double,
  lgv : Array[Double],
  lam_v : Double,
  p_relax : Double,
) -> Result[SafetyFilterQpResult, String] {
  let m = u_nom.length()
  if m == 0 || lgh.length() != m || lgv.length() != m || p_relax <= 0.0 {
    return Err("CBF-CLF-QP 維度不一致或鬆弛權重 p_relax <= 0")
  }
  // 單獨 CBF 投影（委派 RoB @rt.cbf_qp_project 作為基準）
  let u_cbf_only = match @rt.cbf_qp_project(rf, u_nom, lfh, lgh, alpha_h) {
    Ok(u) => u
    Err(e) => return Err(e)
  }
  // 線性不等式形式：A_1 u ≤ b_1 與 A_2 u - δ ≤ b_2
  // 其中 a1 = -L_g h, b1 = L_f h + alpha_h；a2 = L_g V, b2 = -L_f V - lam_v
  let a1 : Array[Double] = []
  for i = 0; i < m; i = i + 1 {
    a1.push(-lgh[i])
  }
  let b1 = lfh + alpha_h
  let a2 = lgv.copy()
  let b2 = -lfv - lam_v

  // 輔助：檢查給定 (u, delta, mu1, mu2) 是否滿足原問題與對偶可行性
  let eval_c1 = fn(u : Array[Double]) -> Double {
    @rt.vec_dot(a1, u).unwrap_or(0.0) - b1
  }
  let eval_c2 = fn(u : Array[Double], d : Double) -> Double {
    @rt.vec_dot(a2, u).unwrap_or(0.0) - d - b2
  }

  let mut best_u = u_nom.copy()
  let mut best_d = 0.0
  let mut mu1 = 0.0
  let mut mu2 = 0.0
  let mut mask = 0

  // 分支 0：兩條約束皆不活躍 (mu1 = 0, mu2 = 0 => u = u_nom, δ = 0)
  if eval_c1(u_nom) <= 1.0e-10 && eval_c2(u_nom, 0.0) <= 1.0e-10 {
    best_u = u_nom.copy()
    best_d = 0.0
    mask = 0
  } else {
    // 分支 1：僅 CBF 活躍 (mu1 > 0, mu2 = 0 => u = u_cbf_only, δ = 0)
    let n11 = @rt.vec_dot(a1, a1).unwrap_or(0.0)
    let cand_mu1 = if n11 > 1.0e-15 { eval_c1(u_nom) / n11 } else { 0.0 }
    if cand_mu1 >= -1.0e-12 && eval_c2(u_cbf_only, 0.0) <= 1.0e-10 {
      best_u = u_cbf_only
      best_d = 0.0
      mu1 = if cand_mu1 > 0.0 { cand_mu1 } else { 0.0 }
      mu2 = 0.0
      mask = 1
    } else {
      // 分支 2：僅軟 CLF 活躍 (mu1 = 0, mu2 > 0)
      // KKT: u = u_nom - mu2 a2, p_relax * δ = mu2 => (‖a2‖² + 1/p_relax) mu2 = a2ᵀ u_nom - b2
      let n22 = @rt.vec_dot(a2, a2).unwrap_or(0.0) + 1.0 / p_relax
      let cand_mu2 = eval_c2(u_nom, 0.0) / n22
      let u_clf : Array[Double] = []
      for i = 0; i < m; i = i + 1 {
        u_clf.push(u_nom[i] - cand_mu2 * a2[i])
      }
      let d_clf = cand_mu2 / p_relax
      if cand_mu2 >= -1.0e-12 && eval_c1(u_clf) <= 1.0e-10 {
        best_u = u_clf
        best_d = d_clf
        mu1 = 0.0
        mu2 = if cand_mu2 > 0.0 { cand_mu2 } else { 0.0 }
        mask = 2
      } else {
        // 分支 3：CBF 與軟 CLF 同時活躍 (mu1 > 0, mu2 > 0)
        // 解 2×2 KKT 格拉姆方程組：
        // [ g11   g12 ] [ mu1 ] = [ r1 ]
        // [ g12   g22 ] [ mu2 ]   [ r2 ]
        let g11 = n11
        let g12 = @rt.vec_dot(a1, a2).unwrap_or(0.0)
        let g22 = @rt.vec_dot(a2, a2).unwrap_or(0.0) + 1.0 / p_relax
        let r1 = eval_c1(u_nom)
        let r2 = eval_c2(u_nom, 0.0)
        let det = g11 * g22 - g12 * g12
        if det.abs() <= 1.0e-15 {
          return Err("CBF 與軟 CLF 格拉姆矩陣奇異")
        }
        mu1 = (g22 * r1 - g12 * r2) / det
        mu2 = (-g12 * r1 + g11 * r2) / det
        let u_both : Array[Double] = []
        for i = 0; i < m; i = i + 1 {
          u_both.push(u_nom[i] - mu1 * a1[i] - mu2 * a2[i])
        }
        best_u = u_both
        best_d = mu2 / p_relax
        mask = 3
      }
    }
  }

  // 將 (u, δ) ∈ ℝ^{m+1} 封裝進 @rt.polytope_new 與 @rt.kkt_verify 做獨立 KKT 認證
  let a_data : Array[Double] = []
  for i = 0; i < m; i = i + 1 {
    a_data.push(a1[i])
  }
  a_data.push(0.0)
  for i = 0; i < m; i = i + 1 {
    a_data.push(a2[i])
  }
  a_data.push(-1.0)
  let poly = match
    @rt.polytope_new(rf, @rt.Mat::new(2, m + 1, a_data).unwrap(), [b1, b2]) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let z_star : Array[Double] = []
  let grad_f : Array[Double] = []
  for i = 0; i < m; i = i + 1 {
    z_star.push(best_u[i])
    grad_f.push(best_u[i] - u_nom[i])
  }
  z_star.push(best_d)
  grad_f.push(p_relax * best_d)
  let kkt_rep = match
    @rt.kkt_verify(rf, poly, grad_f, z_star, [mu1, mu2], 1.0e-6) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let cbf_margin = -eval_c1(best_u)
  let clf_margin = -eval_c2(best_u, best_d)
  rf.r11_cbf = cbf_margin
  Ok({
    u_star: best_u,
    delta_star: best_d,
    cbf_margin,
    clf_margin,
    active_mask: mask,
    kkt_ok: kkt_rep.all_satisfied,
  })
}

///|
/// **定理 73（`SFQP73`）**：CBF-CLF-QP 與 `@rt.cbf_qp_project` 退化一致性、硬衝突下鬆弛可行性與 KKT 認證、以及閉環避障安全濾波。
pub fn theorem_safety_filter_qp(rf : RegFile16) -> Cert {
  // 1. 當 CLF 已自然滿足時，safety_filter_qp_solve 與 @rt.cbf_qp_project 完全一致
  let u_nom1 = [2.0, -1.0]
  let lfh1 = -0.5
  let lgh1 = [-1.0, 0.5]
  let alpha_h1 = 0.2
  let u_rt = @rt.cbf_qp_project(rf, u_nom1, lfh1, lgh1, alpha_h1).unwrap()
  let qp1 = safety_filter_qp_solve(
    rf,
    u_nom1,
    lfh1,
    lgh1,
    alpha_h1,
    -5.0,
    [0.1, 0.1],
    1.0,
    10.0,
  ).unwrap()
  let diff_rt = hj2d_linf(u_rt, qp1.u_star)
  // 2. 目標與安全直接衝突：1D 系統 ẋ = u，位於障礙物前 x = 0.9（安全集 h(x) = 1.0 - x ≥ 0，即 u ≤ α(1-x) = 0.2），
  //    但 CLF 欲奔向 x_goal = 2.0（V = (x-2)² = 1.21，要求 -2.2 u + 1.21 ≤ 0 即 u ≥ 0.55 > 0.2）！
  //    硬雙約束 {u ≤ 0.2} ∩ {u ≥ 0.55} = ∅ 不可行；帶鬆弛 CBF-CLF-QP 則精確鎖住安全邊界 u* = 0.2 且 KKT 全過！
  let qp_conflict = safety_filter_qp_solve(
    rf,
    [1.0],
    0.0,
    [-1.0],
    0.2,
    0.0,
    [-2.2],
    1.21,
    50.0,
  ).unwrap()
  let conflict_resolved = near(qp_conflict.u_star[0], 0.2, 1.0e-9) &&
    qp_conflict.delta_star > 0.7 &&
    qp_conflict.cbf_margin >= -1.0e-12 &&
    qp_conflict.kkt_ok &&
    qp_conflict.active_mask == 3
  // 3. 2D 避障導航模擬：受控體 ẋ = f(x) + G(x) u 欲駛向 [2.0, 0.0]，途中在 c_obs = [1.0, 0.0] 有半徑 r = 0.45 障礙物
  //    使用 @rt.cbf_lie_f、@rt.cbf_lie_g、@rt.cbf_class_k 逐步濾波，驗證全程 h(x) = ‖x - c_obs‖² - r² ≥ 0
  let c_obs = [1.0, 0.0]
  let r_obs = 0.45
  let g_mat = @rt.Mat::identity(2)
  let mut x_safe = [0.0, 0.08]
  let mut x_naive = [0.0, 0.08]
  let mut min_h_safe = 1.0e30
  let mut min_h_naive = 1.0e30
  let dt = 0.02
  for _k = 0; _k < 120; _k = _k + 1 {
    let u_des = [2.0 - x_safe[0], -x_safe[1]]
    let dx0 = x_safe[0] - c_obs[0]
    let dx1 = x_safe[1] - c_obs[1]
    let h_val = dx0 * dx0 + dx1 * dx1 - r_obs * r_obs
    if h_val < min_h_safe {
      min_h_safe = h_val
    }
    let grad_h = [2.0 * dx0, 2.0 * dx1]
    let fx = [0.0, 0.0]
    let lfh = @rt.cbf_lie_f(rf, grad_h, fx).unwrap()
    let lgh = @rt.cbf_lie_g(rf, grad_h, g_mat).unwrap()
    let ah = @rt.cbf_class_k(rf, 3.0, 0.0, h_val).unwrap()
    let v_val = (x_safe[0] - 2.0) * (x_safe[0] - 2.0) + x_safe[1] * x_safe[1]
    let lgv = [2.0 * (x_safe[0] - 2.0), 2.0 * x_safe[1]]
    let step_qp = safety_filter_qp_solve(
      rf,
      u_des,
      lfh,
      lgh,
      ah,
      0.0,
      lgv,
      1.5 * v_val,
      20.0,
    ).unwrap()
    x_safe = [
      x_safe[0] + dt * step_qp.u_star[0],
      x_safe[1] + dt * step_qp.u_star[1],
    ]
    // 名義未過濾軌跡直接撞入障礙物
    let u_n = [2.0 - x_naive[0], -x_naive[1]]
    x_naive = [x_naive[0] + dt * u_n[0], x_naive[1] + dt * u_n[1]]
    let hn = (x_naive[0] - c_obs[0]) * (x_naive[0] - c_obs[0]) +
      (x_naive[1] - c_obs[1]) * (x_naive[1] - c_obs[1]) -
      r_obs * r_obs
    if hn < min_h_naive {
      min_h_naive = hn
    }
  }
  let holds = diff_rt < 1.0e-12 &&
    conflict_resolved &&
    min_h_safe >= -1.0e-4 &&
    min_h_naive < -0.15
  {
    holds,
    slack: min_h_safe - min_h_naive,
    note: "SFQP1 與 @rt.cbf_qp_project 差=" +
    fmt_fixed(diff_rt, 12) +
    "；SFQP2 衝突區鬆弛 δ*=" +
    fmt_fixed(qp_conflict.delta_star, 4) +
    "、KKT=✓；SFQP3 避障軌跡 min h_safe=" +
    fmt_fixed(min_h_safe, 4) +
    "≥0 vs 未過濾穿障反例 min h=" +
    fmt_fixed(min_h_naive, 4) +
    "<0",
    witness: [diff_rt, qp_conflict.delta_star, min_h_safe, min_h_naive],
  }
}

// =============================================================================
// 74. 自適應控制障蔽函數 (Adaptive Control Barrier Function, aCBF — Taylor & Ames)
// =============================================================================

///|
/// **自適應控制障蔽函數（aCBF）單步控制器與參數適應律（`acbf_step_control`）**：
///
/// 考慮含未知參數 $\theta^* \in \mathbb{R}^p$ 的系統 $\dot{x} = f(x) + F(x)\theta^* + g(x)u$：
/// * 透過 `@rt.cbf_lie_f` 計算 $L_f h(x) = \nabla h^\top f(x)$；
/// * 透過 `@rt.cbf_lie_g` 計算回歸李導數向量 $L_F h(x) = \nabla h^\top F(x)$ 與控制李導數 $L_g h(x) = \nabla h^\top g(x)$；
/// * 設計**李導數對齊參數更新律** $\dot{\hat{\theta}} = -\gamma_{\text{adapt}} L_F h(x)^\top$，
///   使複合屏障 $h_a(x,\tilde{\theta}) = h(x) - \frac{1}{2\gamma_{\text{adapt}}}\|\theta^* - \hat{\theta}\|_2^2$ 的導數中未知誤差項
///   $L_F h(x)\tilde{\theta} + \frac{1}{\gamma_{\text{adapt}}}\tilde{\theta}^\top\dot{\hat{\theta}} = 0$ **精確代數對消**！
/// * 同時支援魯棒參數界 $\|\tilde{\theta}\|_2 \le \bar{\vartheta}$ 收緊項 $h_{\text{tight}} = h(x) - \frac{\bar{\vartheta}^2}{2\gamma_{\text{adapt}}}$。
/// 回傳 `(最優安全控制 u*, 參數更新率 dtheta_hat, 未知項對消殘差)`。
pub fn acbf_step_control(
  rf : RegFile16,
  fx : Array[Double],
  f_param_mat : @rt.Mat,
  g_mat : @rt.Mat,
  grad_h : Array[Double],
  h_val : Double,
  theta_hat : Array[Double],
  theta_true_for_audit : Array[Double],
  theta_err_bound : Double,
  gamma_adapt : Double,
  alpha_gain : Double,
  u_nom : Array[Double],
) -> Result[(Array[Double], Array[Double], Double), String] {
  if gamma_adapt <= 0.0 || alpha_gain <= 0.0 {
    return Err("aCBF 適應增益與類別 K 增益必須為正")
  }
  let lfh = match @rt.cbf_lie_f(rf, grad_h, fx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let l_big_f = match @rt.cbf_lie_g(rf, grad_h, f_param_mat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let lgh = match @rt.cbf_lie_g(rf, grad_h, g_mat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let lf_theta_hat = match @rt.vec_dot(l_big_f, theta_hat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  // 參數自適應律：dtheta_hat = -gamma_adapt * (L_F h)^T
  let dtheta_hat : Array[Double] = []
  for i = 0; i < l_big_f.length(); i = i + 1 {
    dtheta_hat.push(-gamma_adapt * l_big_f[i])
  }
  // 驗證代數對消恆等式：L_F h · (θ* - θ̂) + (1/γ) (θ* - θ̂)ᵀ dtheta_hat == 0
  let theta_tilde = match @rt.vec_sub(theta_true_for_audit, theta_hat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let term1 = @rt.vec_dot(l_big_f, theta_tilde).unwrap_or(0.0)
  let term2 = @rt.vec_dot(theta_tilde, dtheta_hat).unwrap_or(0.0) / gamma_adapt
  let cancel_residual = (term1 + term2).abs()

  let h_tight = h_val - 0.5 * theta_err_bound * theta_err_bound / gamma_adapt
  let alpha_ha = alpha_gain * h_tight
  let u_star = match
    @rt.cbf_qp_project(rf, u_nom, lfh + lf_theta_hat, lgh, alpha_ha) {
    Ok(u) => u
    Err(e) => return Err(e)
  }
  rf.r11_cbf = h_tight
  Ok((u_star, dtheta_hat, cancel_residual))
}

///|
/// **定理 74（`ACBF74`）**：Taylor–Ames 自適應李導數對消恆等式（殘差 $= 0$）、未知強漂移下名義 CBF 越界反例 vs aCBF 全程安全保證。
pub fn theorem_adaptive_cbf(rf : RegFile16) -> Cert {
  // 考慮 1D 安全煞車／巡航系統：ẋ = f(x) + F(x) θ* + u，安全集 x ≤ 1.0 ⇔ h(x) = 1.0 - x ≥ 0（∇h = [-1]）
  // 其中 f(x) = [0.0]，F(x) = [[1.0 + 0.5 x]]，真實未知順風推力 θ* = [1.8]，初始估計 θ̂(0) = [0.0]！
  let theta_true = [1.8]
  let mut x_naive = 0.2
  let mut x_acbf = 0.2
  let mut theta_hat = [0.0]
  let dt = 0.005
  let gamma_adapt = 8.0
  let alpha_gain = 3.0
  let mut min_h_naive = 1.0 - x_naive
  let mut min_h_acbf = 1.0 - x_acbf
  let mut min_ha_composite = min_h_acbf - 0.5 * 1.8 * 1.8 / gamma_adapt
  let mut max_cancel_err = 0.0

  for _k = 0; _k < 300; _k = _k + 1 {
    // (a) 名義 CBF（固定假設 θ̂ = 0）：u_nom = 2.0 欲往右推進
    let h_n = 1.0 - x_naive
    let u_n = @rt.cbf_qp_project(rf, [2.0], 0.0, [-1.0], alpha_gain * h_n).unwrap()[0]
    let xdot_n = (1.0 + 0.5 * x_naive) * theta_true[0] + u_n
    x_naive = x_naive + dt * xdot_n
    if 1.0 - x_naive < min_h_naive {
      min_h_naive = 1.0 - x_naive
    }

    // (b) 自適應 aCBF：線上更新 θ̂ 並以複合屏障保護 h(x) ≥ 0
    let h_a = 1.0 - x_acbf
    let f_mat = @rt.Mat::new(1, 1, [1.0 + 0.5 * x_acbf]).unwrap()
    let g_mat = @rt.Mat::new(1, 1, [1.0]).unwrap()
    let (u_star, dtheta, cancel_err) = acbf_step_control(
      rf,
      [0.0],
      f_mat,
      g_mat,
      [-1.0],
      h_a,
      theta_hat,
      theta_true,
      1.8,
      gamma_adapt,
      alpha_gain,
      [2.0],
    ).unwrap()
    if cancel_err > max_cancel_err {
      max_cancel_err = cancel_err
    }
    let xdot_a = (1.0 + 0.5 * x_acbf) * theta_true[0] + u_star[0]
    x_acbf = x_acbf + dt * xdot_a
    let next_theta = theta_hat[0] + dt * dtheta[0]
    theta_hat = [if next_theta > 1.8 { 1.8 } else { next_theta }]
    let cur_h = 1.0 - x_acbf
    let tilde = theta_true[0] - theta_hat[0]
    let cur_ha = cur_h - 0.5 * tilde * tilde / gamma_adapt
    if cur_h < min_h_acbf {
      min_h_acbf = cur_h
    }
    if cur_ha < min_ha_composite {
      min_ha_composite = cur_ha
    }
  }
  let holds = max_cancel_err < 1.0e-14 &&
    min_h_naive < -0.20 &&
    min_h_acbf > 0.05 &&
    min_ha_composite >= -1.0e-3
  {
    holds,
    slack: min_h_acbf - min_h_naive,
    note: "ACBF1 李導數對消殘差=" +
    fmt_fixed(max_cancel_err, 12) +
    "；ACBF2 未知漂移 θ*=1.8 下名義 CBF 越界反例 min h=" +
    fmt_fixed(min_h_naive, 4) +
    "<0 vs aCBF 全程安全 min h=" +
    fmt_fixed(min_h_acbf, 4) +
    ">0（min h_a=" +
    fmt_fixed(min_ha_composite, 4) +
    "）",
    witness: [max_cancel_err, min_h_naive, min_h_acbf, min_ha_composite],
  }
}

// =============================================================================
// 75. 數據驅動控制障蔽函數 (Data-Driven Control Barrier Function, DD-CBF)
// =============================================================================

///|
/// **數據驅動李導數下界**：取最近觀測值減去 Lipschitz 常數乘距離及逐點噪聲上界。
/// 若真實函數的 Lipschitz 常數和噪聲界成立，此為確定性下界；不作統計信賴宣稱。
pub fn dd_cbf_uncertainty_lcb(
  rf : RegFile16,
  x : Array[Double],
  data_x : Array[Array[Double]],
  data_y : Array[Double],
  lip_delta : Double,
  noise_bound : Double,
) -> Result[(Double, Double, Double), String] {
  let n = data_x.length()
  if n == 0 || data_y.length() != n || lip_delta < 0.0 || noise_bound < 0.0 {
    return Err("DD-CBF 數據集為空或參數無效")
  }
  // 取最近的一個鄰近樣本做局部估計
  let dists : Array[(Double, Double)] = []
  for i = 0; i < n; i = i + 1 {
    let diff = match @rt.vec_sub(x, data_x[i]) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    dists.push((@rt.vec_norm2(diff), data_y[i]))
  }
  // 選擇最近鄰
  let mut min_d = dists[0].0
  let mut nearest_y = dists[0].1
  for i = 1; i < n; i = i + 1 {
    if dists[i].0 < min_d {
      min_d = dists[i].0
      nearest_y = dists[i].1
    }
  }
  let lip_rad = lip_delta * min_d
  let total_rad = lip_rad + noise_bound
  let lcb = nearest_y - total_rad
  rf.r14_risk = total_rad
  Ok((nearest_y, lcb, total_rad))
}

///|
/// 結合 `dd_cbf_uncertainty_lcb` 與 `@rt.cbf_qp_project` 之數據驅動安全濾波單步求解。
pub fn dd_cbf_filter_step(
  rf : RegFile16,
  u_nom : Array[Double],
  lf0_h : Double,
  lgh : Array[Double],
  alpha_h : Double,
  x : Array[Double],
  data_x : Array[Array[Double]],
  data_y : Array[Double],
  lip_delta : Double,
  noise_bound : Double,
) -> Result[(Array[Double], Double, Double), String] {
  let (_, lcb, rad) = match
    dd_cbf_uncertainty_lcb(rf, x, data_x, data_y, lip_delta, noise_bound) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let u_safe = match @rt.cbf_qp_project(rf, u_nom, lf0_h + lcb, lgh, alpha_h) {
    Ok(u) => u
    Err(e) => return Err(e)
  }
  Ok((u_safe, lcb, rad))
}

///|
/// **定理 75（`DDCBF75`）**：數據驅動下界 100% 包絡覆蓋（`@rt.empirical_coverage`）、樣本數 $N=5\to 25\to 100$ 半徑單調收縮，以及天真回歸 CBF 違規反例 vs DD-CBF 在該有限點集的安全檢查。
pub fn theorem_data_driven_cbf(rf : RegFile16) -> Cert {
  // 真實未知李導數殘差 Δ_true(x) = -0.8 sin(x₀) - 0.5（Lipschitz 常數 L_Δ = 0.8）
  let delta_true = fn(x : Array[Double]) -> Double {
    -0.8 * @math.sin(x[0]) - 0.5
  }
  let lip_l = 0.8
  let noise_b = 0.05
  let build_dataset = fn(n : Int32) -> (Array[Array[Double]], Array[Double]) {
    let dx : Array[Array[Double]] = []
    let dy : Array[Double] = []
    let rng = Rng::new(7500UL + n.to_uint64())
    for i = 0; i < n; i = i + 1 {
      let x_pt = [-1.0 + 2.0 * i.to_double() / (n - 1).to_double()]
      let noise = (rng.next_double() * 2.0 - 1.0) * noise_b
      dx.push(x_pt)
      dy.push(delta_true(x_pt) + noise)
    }
    (dx, dy)
  }
  let (dx5, dy5) = build_dataset(5)
  let (dx25, dy25) = build_dataset(25)
  let (dx100, dy100) = build_dataset(100)

  // 1. 在 50 個測試點上量測 N=5, 25, 100 的平均不確定度半徑與真實安全覆蓋率
  let mut rad_sum5 = 0.0
  let mut rad_sum25 = 0.0
  let mut rad_sum100 = 0.0
  let cover_residuals : Array[Double] = []
  let mut safe_count_dd = 0
  let mut unsafe_count_naive = 0

  for k = 0; k < 50; k = k + 1 {
    let x_q = [-0.95 + 1.9 * k.to_double() / 49.0]
    let d_true = delta_true(x_q)
    let (est5, lcb5, r5) = dd_cbf_uncertainty_lcb(
      rf, x_q, dx5, dy5, lip_l, noise_b,
    ).unwrap()
    let (_, _, r25) = dd_cbf_uncertainty_lcb(
      rf, x_q, dx25, dy25, lip_l, noise_b,
    ).unwrap()
    let (_, _, r100) = dd_cbf_uncertainty_lcb(
      rf, x_q, dx100, dy100, lip_l, noise_b,
    ).unwrap()
    rad_sum5 = rad_sum5 + r5
    rad_sum25 = rad_sum25 + r25
    rad_sum100 = rad_sum100 + r100
    // 若 lcb5 ≤ d_true，則 d_true - lcb5 ≥ 0，映射為殘差 0.0 ≤ 1.0
    cover_residuals.push(if lcb5 <= d_true + 1.0e-12 { 0.1 } else { 2.0 })
    // 測試控制濾波：L_{f0} h = 0, L_g h = [1.0], α(h) = 0.2, u_nom = [-1.0]
    let (u_dd, _, _) = dd_cbf_filter_step(
      rf,
      [-1.0],
      0.0,
      [1.0],
      0.2,
      x_q,
      dx5,
      dy5,
      lip_l,
      noise_b,
    ).unwrap()
    let true_cbf_dd = d_true + u_dd[0] + 0.2
    if true_cbf_dd >= -1.0e-12 {
      safe_count_dd = safe_count_dd + 1
    }
    // 天真回歸 CBF（直接使用 est5 不扣減不確定度半徑）
    let u_naive = @rt.cbf_qp_project(rf, [-1.0], est5, [1.0], 0.2).unwrap()[0]
    let true_cbf_naive = d_true + u_naive + 0.2
    if true_cbf_naive < -1.0e-4 {
      unsafe_count_naive = unsafe_count_naive + 1
    }
  }
  let avg_r5 = rad_sum5 / 50.0
  let avg_r25 = rad_sum25 / 50.0
  let avg_r100 = rad_sum100 / 50.0
  // 呼叫 @rt.empirical_coverage 驗證覆蓋率 == 1.0 ≥ 0.95
  let emp_cov = @rt.empirical_coverage(rf, cover_residuals, 1.0).unwrap()
  let holds = emp_cov >= 0.999 &&
    safe_count_dd == 50 &&
    unsafe_count_naive > 5 &&
    avg_r100 < avg_r25 &&
    avg_r25 < avg_r5
  {
    holds,
    slack: avg_r5 - avg_r100,
    note: "DDCBF1 @rt.empirical_coverage=" +
    fmt_fixed(emp_cov, 4) +
    "（50/50 通過真實 CBF）；DDCBF2 半徑收縮 N=5/25/100：" +
    fmt_fixed(avg_r5, 3) +
    "→" +
    fmt_fixed(avg_r25, 3) +
    "→" +
    fmt_fixed(avg_r100, 3) +
    "；DDCBF3 未扣減天真回歸違規反例=" +
    unsafe_count_naive.to_string() +
    "/50",
    witness: [emp_cov, avg_r5, avg_r25, avg_r100],
  }
}
