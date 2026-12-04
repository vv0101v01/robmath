///|
/// # 名詞 55–57：事件觸發切換、滑動模態轉變與受控 Markov 決策核（第六輪）
///
/// 本模組將領域 02（狀態轉變 G06–G10：`@rt.state_new`、`@rt.state_trans_linear`、
/// `@rt.state_switch_dwell`、`@rt.state_guard_zcross`、`@rt.state_reset_swap`）
/// 完整接入三大控制與隨機決策模型：
/// * **55. 事件觸發切換（Event-Triggered Switching）**：Tabuada 誤差守衛 `‖e‖ ≤ σ‖x‖`、
///   最小事件間隔（MIET / 非 Zeno 保證）與通訊節省率定理；
/// * **56. 滑動模態轉變（Sliding Mode Transition）**：Filippov 凸包、Utkin 等效控制 `u_eq`、
///   斜投影算子 `P_s = I − b cᵀ/(cᵀb)`、有限時間到達界 `t_r ≤ |s(0)|/η` 與邊界層消抖振算法；
/// * **57. 受控 Markov 決策轉變核（Controlled MDP Kernel）**：Bellman 最優算子 `γ`-壓縮、
///   `@rt.banach_contract` 先驗界，以及衍生之 **Howard 策略迭代（Policy Iteration）** 單調收斂定理。

// =============================================================================
// 55. 事件觸發切換 (Event-Triggered Switching)
// =============================================================================

///|
/// Tabuada 事件觸發臨界閾值：`σ* = λ_min(Q) / (2 · ‖P B K‖_F)`。
/// 當觸發參數 `0 < σ < σ*` 時，保證連續時間 `V̇ ≤ −(1 − σ/σ*) λ_min(Q) ‖x‖² < 0`。
pub fn event_trigger_threshold_max(
  p : @rt.Mat,
  b : @rt.Mat,
  k : @rt.Mat,
  q_min_eig : Double,
) -> Result[Double, String] {
  if q_min_eig <= 0.0 {
    return Err("Q 的最小特徵值必須嚴格大於 0")
  }
  let bk = match @rt.mat_mul(b, k) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let pbk = match @rt.mat_mul(p, bk) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let norm_pbk = @rt.mat_frob_norm(pbk)
  if norm_pbk <= 1.0e-15 {
    return Err("‖P B K‖ 過小，無法定義非平凡觸發界")
  }
  Ok(q_min_eig / (2.0 * norm_pbk))
}

///|
/// 事件觸發模擬結果：`(終態 V, 觸發次數, 最小事件間隔步數, 最大單步 ΔV)`。
#derive(Eq, Debug)
pub(all) struct EventTriggerReport {
  v_init : Double
  v_final : Double
  trigger_count : Int32
  min_inter_event_steps : Int32
  max_dv : Double
}

///|
/// **事件觸發狀態空間模擬器**：
/// 完整串接 RoB 領域 02 原語 `@rt.state_new`、`@rt.state_trans_linear`、`@rt.state_guard_zcross`、
/// `@rt.state_switch_dwell` 與 `@rt.state_reset_swap`。
/// 守衛函數為 `g(x, e) = ‖e‖₂ − σ‖x‖₂`；當 `g ≥ 0` 且滿足 `min_dwell` 時觸發取樣更新 `x_held ← x`。
pub fn event_triggered_simulate(
  rf : RegFile16,
  a_c : @rt.Mat,
  b_c : @rt.Mat,
  k_gain : @rt.Mat,
  p_lyap : @rt.Mat,
  x0 : Array[Double],
  sigma : Double,
  min_dwell : Int32,
  dt : Double,
  steps : Int32,
) -> Result[EventTriggerReport, String] {
  let n = x0.length()
  if a_c.rows != n || a_c.cols != n || b_c.rows != n || k_gain.cols != n {
    return Err("事件觸發系統維度不一致")
  }
  if sigma < 0.0 || dt <= 0.0 || steps <= 0 || min_dwell < 1 {
    return Err("事件觸發參數非法")
  }
  let st = match @rt.state_new(rf, x0, 32) {
    Ok(s) => s
    Err(e) => return Err(e)
  }
  let a_d = match @rt.mat_add(@rt.Mat::identity(n), mat_scale(a_c, dt)) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let b_d = mat_scale(b_c, dt)
  let mut x_held = x0.copy()
  let v0 = match @rt.lyap_quad(rf, p_lyap, st.curr) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut v_prev = v0
  let mut triggers = 1 // t=0 初始取樣
  let mut min_iet = steps
  let mut max_dv = -1.0e300
  let mut prev_g = -1.0e-6
  for _step = 0; _step < steps; _step = _step + 1 {
    let err_vec = match @rt.vec_sub(x_held, st.curr) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let err_norm = @rt.vec_norm2(err_vec)
    let x_norm = @rt.vec_norm2(st.curr)
    let g_curr = err_norm - sigma * x_norm
    let cross = @rt.state_guard_zcross(rf, prev_g, g_curr)
    let need_trigger = cross == @rt.CrossingKind::RisingEdge || g_curr >= 0.0
    if need_trigger {
      let current_dwell = st.dwell_steps
      let target_mode = 1 - st.mode
      if @rt.state_switch_dwell(rf, st, target_mode, min_dwell) {
        if current_dwell < min_iet {
          min_iet = current_dwell
        }
        x_held = st.curr.copy()
        triggers = triggers + 1
        prev_g = -sigma * x_norm
      } else {
        prev_g = g_curr
      }
    } else {
      prev_g = g_curr
    }
    let u = match @rt.mat_vec_mul(k_gain, x_held) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let _ = match @rt.state_trans_linear(rf, st, a_d, b_d, u) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let _ = match @rt.state_reset_swap(rf, st, None) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let v_now = match @rt.lyap_quad(rf, p_lyap, st.curr) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let dv = v_now - v_prev
    if dv > max_dv {
      max_dv = dv
    }
    v_prev = v_now
  }
  Ok({
    v_init: v0,
    v_final: v_prev,
    trigger_count: triggers,
    min_inter_event_steps: min_iet,
    max_dv,
  })
}

///|
/// **定理 55（`ETS55`）**：Tabuada 事件觸發穩定性、最小事件間隔（MIET > 0 無 Zeno）與通訊節省率 vs 超臨界失穩反例。
pub fn theorem_event_triggered(rf : RegFile16) -> Cert {
  let a_c = @rt.Mat::new(2, 2, [0.0, 1.0, 1.0, -0.5]).unwrap()
  let b_c = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let k_gain = @rt.Mat::new(1, 2, [-3.0, -2.0]).unwrap()
  let bk = @rt.mat_mul(b_c, k_gain).unwrap()
  let a_cl = @rt.mat_add(a_c, bk).unwrap()
  let p_lyap = match lyap_solve_ct(a_cl, @rt.Mat::identity(2)) {
    Ok(p) => p
    Err(e) => return Cert::fail("事件觸發 Lyapunov 求解失敗：" + e, [])
  }
  let sigma_star = match event_trigger_threshold_max(p_lyap, b_c, k_gain, 1.0) {
    Ok(s) => s
    Err(e) => return Cert::fail("事件觸發閾值失敗：" + e, [])
  }
  let steps = 400
  // 1. 次臨界合法觸發 σ = 0.6 * σ*，min_dwell = 2
  let rep_safe = match
    event_triggered_simulate(
      rf,
      a_c,
      b_c,
      k_gain,
      p_lyap,
      [1.2, -0.8],
      0.6 * sigma_star,
      2,
      0.01,
      steps,
    ) {
    Ok(r) => r
    Err(e) => return Cert::fail("合法事件觸發模擬失敗：" + e, [])
  }
  // 2. 超臨界反例：σ = 35 * σ*（過寬閾值導致控制嚴重滯後，出現單步 ΔV > 0）
  let rep_bad = match
    event_triggered_simulate(
      rf,
      a_c,
      b_c,
      k_gain,
      p_lyap,
      [1.2, -0.8],
      35.0 * sigma_star,
      2,
      0.01,
      steps,
    ) {
    Ok(r) => r
    Err(e) => return Cert::fail("超臨界事件觸發模擬失敗：" + e, [])
  }
  let comm_saving = 1.0 - rep_safe.trigger_count.to_double() / steps.to_double()
  let holds = rep_safe.v_final < 0.01 * rep_safe.v_init &&
    rep_safe.max_dv < 0.0 &&
    rep_safe.min_inter_event_steps >= 2 &&
    comm_saving > 0.65 &&
    rep_bad.max_dv > 0.0
  {
    holds,
    slack: comm_saving,
    note: "ETS1 σ*=" +
    fmt_fixed(sigma_star, 4) +
    "、V:" +
    fmt_fixed(rep_safe.v_init, 3) +
    "→" +
    fmt_fixed(rep_safe.v_final, 5) +
    "、max ΔV=" +
    fmt_fixed(rep_safe.max_dv, 6) +
    "；ETS2 MIET=" +
    rep_safe.min_inter_event_steps.to_string() +
    " 步、節省通訊=" +
    fmt_fixed(comm_saving * 100.0, 1) +
    "%；ETS3 超臨界反例 max ΔV=" +
    fmt_fixed(rep_bad.max_dv, 4) +
    ">0",
    witness: [sigma_star, rep_safe.v_final, comm_saving, rep_bad.max_dv],
  }
}

// =============================================================================
// 56. 滑動模態轉變 (Sliding Mode Transition — Filippov & Utkin Equivalent Control)
// =============================================================================

///|
/// 构造滑動模態斜投影算子 `P_s = I − (b cᵀ) / (cᵀ b)`。
/// 當橫截條件 `cᵀ b ≠ 0` 成立時，`P_s` 沿控制通道 `b` 方向將狀態速度投射至滑動流形切空間 `ker(cᵀ)`。
pub fn sliding_projector(
  c : Array[Double],
  b : Array[Double],
) -> Result[@rt.Mat, String] {
  let n = c.length()
  if n == 0 || b.length() != n {
    return Err("滑動投影維度不一致")
  }
  let cb = match @rt.vec_dot(c, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if cb.abs() <= 1.0e-12 {
    return Err("違反滑動橫截條件：cᵀb = 0（相對階 > 1）")
  }
  let p = @rt.Mat::identity(n)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      p.set(i, j, p.at(i, j) - b[i] * c[j] / cb)
    }
  }
  Ok(p)
}

///|
/// Utkin 等效控制：`u_eq(x) = −(cᵀ A x) / (cᵀ b)`，使滑動面上 `ṡ = cᵀ(Ax + b u_eq) = 0`。
pub fn utkin_equivalent_control(
  a : @rt.Mat,
  b : Array[Double],
  c : Array[Double],
  x : Array[Double],
) -> Result[Double, String] {
  let cb = match @rt.vec_dot(c, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if cb.abs() <= 1.0e-12 {
    return Err("Utkin 等效控制違反橫截條件 cᵀb = 0")
  }
  let ax = match @rt.mat_vec_mul(a, x) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let cax = match @rt.vec_dot(c, ax) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(-cax / cb)
}

///|
/// 滑動模態模擬：
/// * `boundary_phi <= 0.0`：硬符號切換 `u = u_eq − (η / cᵀb) sgn(s)`；
/// * `boundary_phi > 0.0`：**衍生算法（邊界層飽和平滑化）** `u = u_eq − (η / cᵀb) sat(s / φ)`。
/// 回傳 `(實測到達時間, 終態 |s(T)|, 滑動面零越抖振次數, 終態範數 ‖x(T)‖)`。
pub fn sliding_mode_simulate(
  rf : RegFile16,
  a : @rt.Mat,
  b : Array[Double],
  c : Array[Double],
  x0 : Array[Double],
  eta : Double,
  boundary_phi : Double,
  dt : Double,
  steps : Int32,
) -> Result[(Double, Double, Int32, Double), String] {
  let n = x0.length()
  let cb = match @rt.vec_dot(c, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if cb.abs() <= 1.0e-12 || eta <= 0.0 || dt <= 0.0 || steps <= 0 {
    return Err("滑動模態模擬參數非法")
  }
  let st = match @rt.state_new(rf, x0, 32) {
    Ok(s) => s
    Err(e) => return Err(e)
  }
  let a_d = match @rt.mat_add(@rt.Mat::identity(n), mat_scale(a, dt)) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let b_mat = @rt.Mat::new(n, 1, b.copy()).unwrap()
  let b_d = mat_scale(b_mat, dt)
  let mut s_prev = @rt.vec_dot(c, st.curr).unwrap_or(0.0)
  let mut reach_time = steps.to_double() * dt
  let mut reached = false
  let mut crossings = 0
  let tol_reach = if boundary_phi > 0.0 { boundary_phi } else { eta * dt * 1.5 }
  for k = 0; k < steps; k = k + 1 {
    let s_curr = @rt.vec_dot(c, st.curr).unwrap_or(0.0)
    if !reached && s_curr.abs() <= tol_reach {
      reach_time = k.to_double() * dt
      reached = true
    }
    let _ = @rt.state_guard_zcross(rf, s_prev, s_curr)
    if k > 0 && s_prev * s_curr < -1.0e-15 {
      crossings = crossings + 1
    }
    s_prev = s_curr
    let u_eq = match utkin_equivalent_control(a, b, c, st.curr) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let sw = if boundary_phi <= 0.0 {
      if s_curr > 0.0 {
        1.0
      } else if s_curr < 0.0 {
        -1.0
      } else {
        0.0
      }
    } else {
      clamp(s_curr / boundary_phi, -1.0, 1.0)
    }
    let u = u_eq - eta * sw / cb
    let _ = match @rt.state_trans_linear(rf, st, a_d, b_d, [u]) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let _ = match @rt.state_reset_swap(rf, st, None) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  let s_final = @rt.vec_dot(c, st.curr).unwrap_or(0.0).abs()
  let x_norm = @rt.vec_norm2(st.curr)
  Ok((reach_time, s_final, crossings, x_norm))
}

///|
/// **定理 56（`SMC56`）**：Filippov 斜投影冪等／零空間正交定理、有限時間到達上界 `t_r ≤ |s(0)|/η` 與邊界層消抖振定理。
pub fn theorem_sliding_mode(rf : RegFile16) -> Cert {
  // 雙積分器 ẋ₁ = x₂, ẋ₂ = u；滑動面 s = c₁ x₁ + x₂ = 1.5 x₁ + x₂ = 0（降階流形 ẋ₁ = −1.5 x₁ 指數穩定）
  let a = @rt.Mat::new(2, 2, [0.0, 1.0, 0.0, 0.0]).unwrap()
  let b = [0.0, 1.0]
  let c = [1.5, 1.0]
  let ps = match sliding_projector(c, b) {
    Ok(m) => m
    Err(e) => return Cert::fail("滑動投影失敗：" + e, [])
  }
  // 1. 驗證 P_s² = P_s、cᵀ P_s = 0、P_s b = 0
  let ps2 = @rt.mat_mul(ps, ps).unwrap()
  let idemp_err = @rt.mat_frob_norm(@rt.mat_sub(ps2, ps).unwrap())
  let ps_t = @rt.mat_transpose(ps)
  let ct_ps = @rt.mat_vec_mul(ps_t, c).unwrap()
  let ps_b = @rt.mat_vec_mul(ps, b).unwrap()
  let null_err = @rt.vec_norm2(ct_ps) + @rt.vec_norm2(ps_b)
  // 2. 驗證有限時間到達界 t_r ≤ |s(0)| / η：初值 x0 = [1.0, 0.501] => s(0) = 2.001（不在 η·dt=0.005 格點上），η = 2.5 => t_r* ≈ 0.8s
  let x0 = [1.0, 0.501]
  let s0 = @rt.vec_dot(c, x0).unwrap()
  let eta = 2.5
  let tr_bound = s0.abs() / eta
  let (tr_hard, s_hard, cross_hard, norm_hard) = match
    sliding_mode_simulate(rf, a, b, c, x0, eta, 0.0, 0.002, 1500) {
    Ok(v) => v
    Err(e) => return Cert::fail("硬切換滑動模態失敗：" + e, [])
  }
  // 3. 邊界層 φ = 0.04：零越抖振降為 0，且 |s(T)| ≤ φ
  let (tr_bl, s_bl, cross_bl, norm_bl) = match
    sliding_mode_simulate(rf, a, b, c, x0, eta, 0.04, 0.002, 1500) {
    Ok(v) => v
    Err(e) => return Cert::fail("邊界層滑動模態失敗：" + e, [])
  }
  let holds = idemp_err < 1.0e-12 &&
    null_err < 1.0e-12 &&
    tr_hard <= tr_bound + 0.01 &&
    tr_bl <= tr_bound + 0.01 &&
    cross_hard > 100 &&
    cross_bl == 0 &&
    s_bl <= 0.04 &&
    norm_hard < 0.05 &&
    norm_bl < 0.05
  {
    holds,
    slack: (cross_hard - cross_bl).to_double(),
    note: "SMC1 斜投影 ‖P_s²−P_s‖=" +
    fmt_fixed(idemp_err, 9) +
    "、‖cᵀP_s‖+‖P_sb‖=" +
    fmt_fixed(null_err, 9) +
    "；SMC2 到達時間=" +
    fmt_fixed(tr_hard, 3) +
    "≤|s₀|/η=" +
    fmt_fixed(tr_bound, 3) +
    "；SMC3 硬切換抖振=" +
    cross_hard.to_string() +
    " 次 vs 邊界層抖振=" +
    cross_bl.to_string() +
    " 次（|s_T|=" +
    fmt_fixed(s_bl, 5) +
    "≤φ=0.04, |s_hard|=" +
    fmt_fixed(s_hard, 5) +
    "）",
    witness: [idemp_err, tr_hard, tr_bound, cross_hard.to_double()],
  }
}

// =============================================================================
// 57. 受控 Markov 決策轉變核 (Controlled Markov Decision Kernel & Bellman)
// =============================================================================

///|
/// 有限狀態受控 Markov 決策核 `(S, A, P(s'|s,a), R(s,a), γ)`。
/// 每個 `(s, a)` 的轉移列向量皆經由 RoB `@rt.dist_new` 正規化為機率單純形。
#derive(Eq, Debug)
pub(all) struct MdpKernel {
  num_states : Int32
  num_actions : Int32
  transitions : Array[Array[@rt.Dist]]
  rewards : @rt.Mat
  gamma : Double
}

///|
/// 建立受控 Markov 決策核並以 `@rt.dist_new` 校驗所有狀態-動作轉移分佈。
pub fn MdpKernel::new(
  rf : RegFile16,
  num_states : Int32,
  num_actions : Int32,
  raw_trans : Array[Array[Array[Double]]],
  rewards : @rt.Mat,
  gamma : Double,
) -> Result[MdpKernel, String] {
  if num_states <= 0 ||
    num_actions <= 0 ||
    raw_trans.length() != num_states ||
    rewards.rows != num_states ||
    rewards.cols != num_actions ||
    gamma <= 0.0 ||
    gamma >= 1.0 {
    return Err("MdpKernel 維度或折扣因子 γ∈(0,1) 非法")
  }
  let transitions : Array[Array[@rt.Dist]] = []
  for s = 0; s < num_states; s = s + 1 {
    if raw_trans[s].length() != num_actions {
      return Err("MdpKernel 動作數不一致")
    }
    let row : Array[@rt.Dist] = []
    for a = 0; a < num_actions; a = a + 1 {
      if raw_trans[s][a].length() != num_states {
        return Err("MdpKernel 轉移列長度不等於狀態數")
      }
      let d = match @rt.dist_new(rf, raw_trans[s][a]) {
        Ok(dist) => dist
        Err(e) => return Err(e)
      }
      row.push(d)
    }
    transitions.push(row)
  }
  Ok({ num_states, num_actions, transitions, rewards, gamma, })
}

///|
/// 單步 Bellman 最優算子 `(T* V)(s) = max_a { R(s,a) + γ Σ_{s'} P(s'|s,a) V(s') }`，
/// 同時回傳貪心策略 `π(s) = argmax_a Q(s,a)`。
pub fn mdp_bellman_step(
  mdp : MdpKernel,
  v : Array[Double],
) -> (Array[Double], Array[Int32]) {
  let next_v = Array::make(mdp.num_states, 0.0)
  let policy = Array::make(mdp.num_states, 0)
  for s = 0; s < mdp.num_states; s = s + 1 {
    let mut best_q = -1.0e300
    let mut best_a = 0
    for a = 0; a < mdp.num_actions; a = a + 1 {
      let mut ev = 0.0
      let probs = mdp.transitions[s][a].probs
      for sp = 0; sp < mdp.num_states; sp = sp + 1 {
        ev = ev + probs[sp] * v[sp]
      }
      let q = mdp.rewards.at(s, a) + mdp.gamma * ev
      if q > best_q {
        best_q = q
        best_a = a
      }
    }
    next_v[s] = best_q
    policy[s] = best_a
  }
  (next_v, policy)
}

///|
/// 值迭代（Value Iteration）：反覆套用 `mdp_bellman_step` 並以 `@rt.banach_contract` 給出先驗誤差界。
pub fn mdp_value_iteration(
  rf : RegFile16,
  mdp : MdpKernel,
  max_iters : Int32,
  tol : Double,
) -> (Array[Double], Array[Int32], Int32, Double) {
  let mut v = Array::make(mdp.num_states, 0.0)
  let (v1, p1) = mdp_bellman_step(mdp, v)
  let d0 = hj2d_linf(v1, v)
  v = v1
  let mut pol = p1
  let mut used = 1
  for it = 1; it < max_iters; it = it + 1 {
    let (vn, pn) = mdp_bellman_step(mdp, v)
    let diff = hj2d_linf(vn, v)
    v = vn
    pol = pn
    used = it + 1
    if diff <= tol {
      break
    }
  }
  let bound = @rt.banach_contract(rf, d0, mdp.gamma, used).unwrap_or(0.0)
  (v, pol, used, bound)
}

///|
/// **衍生算法（Howard 策略迭代 Policy Iteration）**：
/// 交替執行：
/// 1. **精確策略評估**：解線性系統 `(I − γ P^π) V^π = R^π`（呼叫 `@rt.mat_inv`）；
/// 2. **貪心策略改進**：`π⁺(s) = argmax_a Q^{π}(s,a)`。
/// 具二次／有限步超線性收斂，回傳 `(最優值函數 V*, 最優策略 π*, 迭代步數, 是否逐態單調不減)`。
pub fn mdp_policy_iteration(
  mdp : MdpKernel,
  max_iters : Int32,
) -> Result[(Array[Double], Array[Int32], Int32, Bool), String] {
  let n = mdp.num_states
  let mut policy = Array::make(n, 0)
  let mut v_prev = Array::make(n, -1.0e300)
  let mut monotone = true
  let mut used = 0
  for it = 0; it < max_iters; it = it + 1 {
    used = it + 1
    // 構造 (I - γ P^π) 與 r^π
    let a_mat = @rt.Mat::identity(n)
    let r_vec = Array::make(n, 0.0)
    for s = 0; s < n; s = s + 1 {
      let act = policy[s]
      r_vec[s] = mdp.rewards.at(s, act)
      let probs = mdp.transitions[s][act].probs
      for sp = 0; sp < n; sp = sp + 1 {
        a_mat.set(s, sp, a_mat.at(s, sp) - mdp.gamma * probs[sp])
      }
    }
    let a_inv = match @rt.mat_inv(a_mat) {
      Ok(m) => m
      Err(e) => return Err(e)
    }
    let v_cur = match @rt.mat_vec_mul(a_inv, r_vec) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    if it > 0 {
      for s = 0; s < n; s = s + 1 {
        if v_cur[s] + 1.0e-9 < v_prev[s] {
          monotone = false
        }
      }
    }
    v_prev = v_cur
    let (_, next_pol) = mdp_bellman_step(mdp, v_cur)
    let mut same = true
    for s = 0; s < n; s = s + 1 {
      if next_pol[s] != policy[s] {
        same = false
      }
    }
    policy = next_pol
    if same {
      break
    }
  }
  Ok((v_prev, policy, used, monotone))
}

///|
/// **定理 57（`MDP57`）**：Bellman 最優算子 `γ`-壓縮定理、Howard 策略迭代單調超線性收斂與值迭代對帳。
pub fn theorem_mdp_kernel(rf : RegFile16) -> Cert {
  // 3 狀態 × 2 動作受控 Markov 核（γ = 0.85）
  let raw_trans : Array[Array[Array[Double]]] = [
    [[0.7, 0.2, 0.1], [0.1, 0.6, 0.3]],
    [[0.2, 0.5, 0.3], [0.05, 0.25, 0.7]],
    [[0.6, 0.3, 0.1], [0.1, 0.2, 0.7]],
  ]
  let rewards = @rt.Mat::new(3, 2, [1.0, 2.2, 1.5, 3.0, 0.5, 4.0]).unwrap()
  let mdp = match MdpKernel::new(rf, 3, 2, raw_trans, rewards, 0.85) {
    Ok(m) => m
    Err(e) => return Cert::fail("MdpKernel 建立失敗：" + e, [])
  }
  // 1. 隨機對 (U, V) 檢驗 ‖T* U − T* V‖_∞ ≤ γ ‖U − V‖_∞
  let rng = Rng::new(5701)
  let mut max_ratio = 0.0
  let mut contraction_ok = true
  for _t = 0; _t < 80; _t = _t + 1 {
    let u = [
      rng.uniform(-5.0, 5.0),
      rng.uniform(-5.0, 5.0),
      rng.uniform(-5.0, 5.0),
    ]
    let v = [
      rng.uniform(-5.0, 5.0),
      rng.uniform(-5.0, 5.0),
      rng.uniform(-5.0, 5.0),
    ]
    let duv = hj2d_linf(u, v)
    if duv > 1.0e-9 {
      let (tu, _) = mdp_bellman_step(mdp, u)
      let (tv, _) = mdp_bellman_step(mdp, v)
      let dt = hj2d_linf(tu, tv)
      let ratio = dt / duv
      if ratio > max_ratio {
        max_ratio = ratio
      }
      if dt > mdp.gamma * duv + 1.0e-12 {
        contraction_ok = false
      }
    }
  }
  // 2. 值迭代 vs Howard 策略迭代
  let (v_vi, pol_vi, it_vi, banach_b) = mdp_value_iteration(
    rf, mdp, 200, 1.0e-11,
  )
  let (v_pi, pol_pi, it_pi, pi_mono) = match mdp_policy_iteration(mdp, 20) {
    Ok(v) => v
    Err(e) => return Cert::fail("策略迭代失敗：" + e, [])
  }
  let vi_pi_err = hj2d_linf(v_vi, v_pi)
  let pol_same = pol_vi[0] == pol_pi[0] &&
    pol_vi[1] == pol_pi[1] &&
    pol_vi[2] == pol_pi[2]
  let holds = contraction_ok &&
    max_ratio <= mdp.gamma + 1.0e-12 &&
    vi_pi_err < 1.0e-9 &&
    pol_same &&
    pi_mono &&
    it_pi <= 5 &&
    it_vi > it_pi &&
    banach_b >= 0.0 &&
    banach_b < 1.0e-8
  {
    holds,
    slack: mdp.gamma - max_ratio,
    note: "MDP1 Bellman 壓縮比=" +
    fmt_fixed(max_ratio, 4) +
    "≤γ=0.85；MDP2 策略迭代 " +
    it_pi.to_string() +
    " 步收斂（單調=" +
    (if pi_mono { "是" } else { "否" }) +
    "）vs 值迭代 " +
    it_vi.to_string() +
    " 步、‖V_PI−V_VI‖_∞=" +
    fmt_fixed(vi_pi_err, 11) +
    "、Banach 殘餘界=" +
    fmt_fixed(banach_b, 10),
    witness: [max_ratio, vi_pi_err, it_pi.to_double(), it_vi.to_double()],
  }
}
