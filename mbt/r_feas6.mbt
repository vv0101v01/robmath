///|
/// # 名詞 64–66：有效前沿與弱帕累托集、機會約束可行域與遞迴可行域（第六輪）
///
/// 本模組將領域 05（最佳可行域 G21–G25：`@rt.polytope_new`、`@rt.polytope_project`、
/// `@rt.polytope_pgd_min`、`@rt.kkt_verify`、`@rt.active_set_mask`）延伸至多目標、隨機與動態序列可行域：
/// * **64. 有效前沿與弱帕累托集（Efficient Frontier & Weak Pareto Set）**：強支配 `≺_s` vs 帕累托支配 `≺`、
///   平台退化分離反例，以及衍生之 **Steuer 擴增 Chebyshev `L_∞` 純量化**（突破線性加權和對非凸前沿的盲區）；
/// * **65. 機會約束可行域（Chance-Constrained Feasible Region）**：高斯精確二階錐（SOCP）重構 vs
///   分佈穩健 Cantelli（DRCC）重構、`α ≤ 0.5` 凸性與 `α > 0.5` 非凸反例；
/// * **66. 遞迴可行域（Recursive Feasible Region in MPC）**：`N` 步可控前驅序列 `𝒳_k = 𝒳 ∩ Pre(𝒳_{k−1})`、
///   無終端不變集之有限步死鎖反例，以及 **Kerrigan–Mayne 終端控制不變遞迴可行性定理**。

// =============================================================================
// 64. 有效前沿與弱帕累托集 (Efficient Frontier & Weak Pareto Set)
// =============================================================================

///|
/// 強支配（Componentwise Strict Dominance `a ≺_s b`）：在所有目標維度上皆嚴格更小（`∀i, a[i] < b[i]`）。
pub fn componentwise_strictly_dominates(
  a : Array[Double],
  b : Array[Double],
) -> Bool {
  if a.length() == 0 || a.length() != b.length() {
    return false
  }
  for i = 0; i < a.length(); i = i + 1 {
    if a[i] >= b[i] - 1.0e-12 {
      return false
    }
  }
  true
}

///|
/// 計算弱帕累托集 `𝒫_w(Y) = {y ∈ Y | ∄y' ∈ Y, y' ≺_s y}`。
/// 恆滿足 `pareto_front(Y) ⊆ weak_pareto_front(Y)`。
pub fn weak_pareto_front(pts : Array[Array[Double]]) -> Array[Array[Double]] {
  let out : Array[Array[Double]] = []
  let n = pts.length()
  for i = 0; i < n; i = i + 1 {
    let mut s_dom = false
    for j = 0; j < n; j = j + 1 {
      if i != j && componentwise_strictly_dominates(pts[j], pts[i]) {
        s_dom = true
        break
      }
    }
    if !s_dom {
      out.push(pts[i])
    }
  }
  out
}

///|
/// **衍生算法（Steuer 擴增 Chebyshev `L_∞` 純量化掃描器）**：
/// 對給定理想點（utopia point）`z*`、權重網格與擴增係數 `aug_rho ≥ 0`，求解：
/// `argmin_{y ∈ pts} { max_i w_i (y_i − z*_i) + aug_rho · Σ_i w_i (y_i − z*_i) }`。
/// * 當 `aug_rho = 0` 時，解必落在弱帕累托集 `𝒫_w`；
/// * 當 `aug_rho > 0`（如 `1e-3`）時，嚴格剔除所有水平／垂直平台上的弱帕累托退化點，
///   且能完整捕獲線性加權和無法觸及的**非凸凹陷有效前沿點**！
pub fn chebyshev_pareto_scan(
  pts : Array[Array[Double]],
  utopia : Array[Double],
  aug_rho : Double,
  weight_steps : Int32,
) -> Array[Array[Double]] {
  let chosen : Array[Array[Double]] = []
  if pts.length() == 0 || weight_steps < 2 {
    return chosen
  }
  for k = 1; k < weight_steps; k = k + 1 {
    let w1 = k.to_double() / weight_steps.to_double()
    let w2 = 1.0 - w1
    let w = [w1, w2]
    let mut best_val = 1.0e300
    let mut best_idx = 0
    for idx = 0; idx < pts.length(); idx = idx + 1 {
      let p = pts[idx]
      let mut max_term = -1.0e300
      let mut sum_term = 0.0
      for i = 0; i < 2; i = i + 1 {
        let diff = p[i] - utopia[i]
        let t = w[i] * diff
        if t > max_term {
          max_term = t
        }
        sum_term = sum_term + t
      }
      let score = max_term + aug_rho * sum_term
      if score < best_val {
        best_val = score
        best_idx = idx
      }
    }
    let pick = pts[best_idx]
    let mut exists = false
    for q in chosen {
      if near(q[0], pick[0], 1.0e-12) && near(q[1], pick[1], 1.0e-12) {
        exists = true
        break
      }
    }
    if !exists {
      chosen.push(pick)
    }
  }
  chosen
}

///|
/// **定理 64（`EWP64`）**：`𝒫(Y) ⊊ 𝒫_w(Y)` 平台退化分離反例、非凸有效前沿之線性加權盲區 vs 擴增 Chebyshev 完全恢復，以及多面體有效點 KKT 驗證。
pub fn theorem_efficient_weak_pareto(rf : RegFile16) -> Cert {
  // 構造含「非凸凹陷有效前沿」與「水平／垂直弱帕累托退化平台」之目標點集：
  // 強帕累托有效前沿（3 點，其中 (0.7, 0.7) 位於非凸凹陷處，因 0.7 + 0.7 = 1.4 > 1.0）：
  //   E1 = (0.0, 1.0), E2 = (0.7, 0.7), E3 = (1.0, 0.0)
  // 弱帕累托但非強帕累托平台退化點（2 點）：
  //   W1 = (0.0, 1.5)（被 E1 帕累托支配，但不被強支配）、W2 = (1.5, 0.0)（被 E3 帕累托支配）
  // 內部被強支配點（1 點）：
  //   D1 = (1.2, 1.2)
  let pts : Array[Array[Double]] = [
    [0.0, 1.0],
    [0.7, 0.7],
    [1.0, 0.0],
    [0.0, 1.5],
    [1.5, 0.0],
    [1.2, 1.2],
  ]
  let strict_front = pareto_front(pts)
  let weak_front = weak_pareto_front(pts)
  // 1. 線性加權和掃描：在非凸點 (0.7, 0.7) 上，對任意 w∈(0,1)，w*0.7+(1-w)*0.7 = 0.7 > min(w, 1-w) ≤ 0.5，故永遠漏掉 E2！
  let lin_found = scalarization_scan(pts, 40)
  let cheb_found = chebyshev_pareto_scan(pts, [-0.1, -0.1], 0.001, 40)
  // 2. 在多面體可行域 x₁ ≥ 0, x₂ ≥ 0, x₁ + x₂ ≥ 1 上，以 @rt.polytope_pgd_min 求有效點並驗 KKT 與 active_set_mask
  let poly = @rt.polytope_new(
    rf,
    @rt.Mat::new(3, 2, [-1.0, 0.0, 0.0, -1.0, -1.0, -1.0]).unwrap(),
    [0.0, 0.0, -1.0],
  ).unwrap()
  let (x_eff, _) = @rt.polytope_pgd_min(
    rf,
    poly,
    @rt.Mat::identity(2),
    [0.0, 0.0],
    [1.0, 1.0],
    0.1,
    120,
  ).unwrap()
  let act_mask = @rt.active_set_mask(rf, poly, x_eff, 1.0e-4).unwrap_or(0UL)
  let kkt = @rt.kkt_verify(
    rf,
    poly,
    [x_eff[0], x_eff[1]],
    x_eff,
    [0.0, 0.0, 0.5],
    1.0e-4,
  ).unwrap()
  let holds = strict_front.length() == 3 &&
    weak_front.length() == 5 &&
    lin_found.supported.length() == 2 &&
    cheb_found.length() == 3 &&
    kkt.all_satisfied &&
    act_mask != 0UL
  {
    holds,
    slack: (weak_front.length() - strict_front.length()).to_double(),
    note: "EWP1 強帕累托 |𝒫|=" +
    strict_front.length().to_string() +
    " ⊊ 弱帕累托 |𝒫_w|=" +
    weak_front.length().to_string() +
    "（分離 2 個平台退化點）；EWP2 非凸凹陷點 (0.7,0.7) 線性純量化僅得 " +
    lin_found.supported.length().to_string() +
    "/3 點，擴增 Chebyshev 恢復 " +
    cheb_found.length().to_string() +
    "/3 點；EWP3 KKT 認證=" +
    (if kkt.all_satisfied { "✓" } else { "✗" }),
    witness: [
      strict_front.length().to_double(),
      weak_front.length().to_double(),
      lin_found.supported.length().to_double(),
      cheb_found.length().to_double(),
    ],
  }
}

// =============================================================================
// 65. 機會約束可行域 (Chance-Constrained Feasible Region)
// =============================================================================

///|
/// 分佈穩健 Cantelli 安全係數：`κ_DR(α) = √((1 − α) / α)`。
/// 透過 `refine_scalar`（名詞 46）強制校驗風險容忍度 `α ∈ (0, 1)`。
pub fn cantelli_safety_factor(
  rf : RegFile16,
  alpha : Double,
) -> Result[Double, String] {
  let a_ref = match
    refine_scalar(rf, alpha, "alpha_in_0_1", fn(v) { v > 0.0 && v < 1.0 }) {
    Ok(r) => r.value
    Err(e) => return Err(e)
  }
  Ok(((1.0 - a_ref) / a_ref).sqrt())
}

///|
/// 構造加性隨機約束 `aᵢᵀ x + ξᵢ ≤ bᵢ`（`Std(ξᵢ) = σᵢ`）在安全係數 `z` 下的確定性收緊多面體：
/// `A x ≤ b − z · σ`。
pub fn chance_tightened_polytope(
  rf : RegFile16,
  a : @rt.Mat,
  b : Array[Double],
  row_sigmas : Array[Double],
  z_factor : Double,
) -> Result[@rt.Polytope, String] {
  if a.rows != b.length() || b.length() != row_sigmas.length() {
    return Err("機會約束多面體維度不匹配")
  }
  let b_tight = Array::make(b.length(), 0.0)
  for i = 0; i < b.length(); i = i + 1 {
    if row_sigmas[i] < 0.0 {
      return Err("標準差不可為負")
    }
    b_tight[i] = b[i] - z_factor * row_sigmas[i]
  }
  @rt.polytope_new(rf, a, b_tight)
}

///|
/// 二階錐（SOCP）機會約束裕度：
/// 對隨機梯度 `(a + Δa)ᵀ x ≤ b`（`Cov(Δa) = Σ`），計算確定性安全裕度：
/// `margin(x) = b − aᵀ x − z · √(xᵀ Σ x)`（其中 `xᵀ Σ x` 由 `@rt.lyap_quad` 計算）。
pub fn soc_chance_margin(
  rf : RegFile16,
  a_mean : Array[Double],
  b_rhs : Double,
  cov_sigma : @rt.Mat,
  x : Array[Double],
  z_factor : Double,
) -> Result[Double, String] {
  let ax = match @rt.vec_dot(a_mean, x) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let quad = match @rt.lyap_quad(rf, cov_sigma, x) {
    Ok(v) => if v < 0.0 { 0.0 } else { v }
    Err(e) => return Err(e)
  }
  let margin = b_rhs - ax - z_factor * quad.sqrt()
  rf.r14_risk = margin
  Ok(margin)
}

///|
/// **定理 65（`CCF65`）**：機會約束單調嵌套、`α ≤ 0.5` 二階錐凸性 vs `α > 0.5` 非凸反例，以及極端偏態分佈下 Cantelli DRCC 保證。
pub fn theorem_chance_constrained(rf : RegFile16) -> Cert {
  // 1. 風險水準 α = 0.05：高斯分位數 z_G ≈ 1.64485 vs Cantelli κ_DR = √(0.95/0.05) = √19 ≈ 4.3589
  let z_g05 = 1.6448536269514722
  let z_g10 = 1.2815515655446004
  let k_dr05 = cantelli_safety_factor(rf, 0.05).unwrap()
  let a = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0]).unwrap()
  let b = [10.0, 10.0]
  let sigmas = [1.0, 1.0]
  let poly_dr05 = chance_tightened_polytope(rf, a, b, sigmas, k_dr05).unwrap()
  let poly_g05 = chance_tightened_polytope(rf, a, b, sigmas, z_g05).unwrap()
  let poly_g10 = chance_tightened_polytope(rf, a, b, sigmas, z_g10).unwrap()
  // 取 poly_dr05 邊界點 x_dr = [10 - k_dr05, 10 - k_dr05]，必同時屬於 poly_g05 與 poly_g10（單調嵌套）
  let x_dr = [10.0 - k_dr05, 10.0 - k_dr05]
  let nest_ok = @rt.polytope_max_violation(poly_dr05, x_dr).unwrap() <= 1.0e-12 &&
    @rt.polytope_max_violation(poly_g05, x_dr).unwrap() < -2.0 &&
    @rt.polytope_max_violation(poly_g10, x_dr).unwrap() < -3.0
  // 2. 二階錐凸性（z > 0, α ≤ 0.5）vs 非凸反例（z < 0, α > 0.5）：
  // 設 a_mean = [0, 0], b_rhs = 1.0, Σ = I，約束為 z * ‖x‖₂ ≤ b_rhs
  // 當 α > 0.5（取 z = -1.0, b_rhs = -1.0，即 ‖x‖₂ ≥ 1.0）：
  // x_a = [1, 0] 與 x_b = [-1, 0] 皆滿足 margin = 0 ≥ 0，但中點 [0, 0] 的 margin = -1 < 0（非凸反例！）
  let cov = @rt.Mat::identity(2)
  let m_a_pos = soc_chance_margin(rf, [0.0, 0.0], 1.0, cov, [0.5, 0.0], 2.0).unwrap()
  let m_b_pos = soc_chance_margin(rf, [0.0, 0.0], 1.0, cov, [0.0, 0.5], 2.0).unwrap()
  let m_mid_pos = soc_chance_margin(rf, [0.0, 0.0], 1.0, cov, [0.25, 0.25], 2.0).unwrap()
  let convex_ok = m_a_pos >= 0.0 && m_b_pos >= 0.0 && m_mid_pos > 0.25
  let m_a_neg = soc_chance_margin(rf, [0.0, 0.0], -1.0, cov, [1.0, 0.0], -1.0).unwrap()
  let m_b_neg = soc_chance_margin(rf, [0.0, 0.0], -1.0, cov, [-1.0, 0.0], -1.0).unwrap()
  let m_mid_neg = soc_chance_margin(rf, [0.0, 0.0], -1.0, cov, [0.0, 0.0], -1.0).unwrap()
  let nonconvex_counterexample = m_a_neg >= 0.0 &&
    m_b_neg >= 0.0 &&
    m_mid_neg < -0.99
  // 3. 極端偏態雙點分佈（均值 0、變異數 1）：P(ξ = 3) = 0.1, P(ξ = -1/3) = 0.9
  // 對 α = 0.05，高斯上界 z_G = 1.645 < 3.0 在 ξ=3 時違約（違約率 0.10 > 0.05），
  // 但 Cantelli κ_DR = 4.3589 > 3.0 100% 覆蓋（違約率 0.0 ≤ 0.05）！
  let skewed_vals = [(3.0, 0.10), (-1.0 / 3.0, 0.90)]
  let mut gauss_cov = 0.0
  let mut dr_cov = 0.0
  for item in skewed_vals {
    let (xi, prob) = item
    if xi <= z_g05 {
      gauss_cov = gauss_cov + prob
    }
    if xi <= k_dr05 {
      dr_cov = dr_cov + prob
    }
  }
  let holds = nest_ok &&
    convex_ok &&
    nonconvex_counterexample &&
    gauss_cov < 0.95 &&
    dr_cov >= 0.95
  {
    holds,
    slack: dr_cov - gauss_cov,
    note: "CCF1 單調嵌套 𝒳_DR(0.05)⊂𝒳_G(0.05)⊂𝒳_G(0.10)=✓；CCF2 α≤0.5 凸性=✓、α>0.5 中點非凸反例 margin=" +
    fmt_fixed(m_mid_neg, 2) +
    "<0；CCF3 偏態同矩分佈下高斯覆蓋=" +
    fmt_fixed(gauss_cov, 2) +
    "<0.95 vs Cantelli DRCC 覆蓋=" +
    fmt_fixed(dr_cov, 2) +
    "≥0.95",
    witness: [k_dr05, z_g05, gauss_cov, dr_cov],
  }
}

// =============================================================================
// 66. 遞迴可行域 (Recursive Feasible Region in Constrained MPC)
// =============================================================================

///|
/// 計算給定安全集 `safe` 與終端集 `terminal` 下，視域 `k = 0..horizon` 的 `k` 步可行狀態集序列：
/// `𝒳_0 = terminal ∩ safe`，`𝒳_k = safe ∩ cpre(𝒳_{k−1})`。
/// 底層呼叫 `boolset_to_mask` 與 RoB `@rt.graph_cpre`（當 `|S| ≤ 64` 時同步驗證位元遮罩）。
pub fn mpc_nstep_feasible_sets(
  rf : RegFile16,
  n : Int32,
  drift : (Int32, Int32) -> (Int32, Int32),
  safe : Array[Bool],
  terminal : Array[Bool],
  horizon : Int32,
) -> Result[Array[Array[Bool]], String] {
  if n <= 0 ||
    safe.length() != n * n ||
    terminal.length() != n * n ||
    horizon < 1 {
    return Err("MPC 遞迴可行域維度或視域非法")
  }
  let sets : Array[Array[Bool]] = []
  let x0 = Array::make(n * n, false)
  for i = 0; i < n * n; i = i + 1 {
    x0[i] = safe[i] && terminal[i]
  }
  sets.push(x0)
  let mut cur = x0
  for _k = 1; _k <= horizon; _k = _k + 1 {
    let pre = c4_sparse_cpre(n, drift, cur)
    let next_set = Array::make(n * n, false)
    for i = 0; i < n * n; i = i + 1 {
      next_set[i] = safe[i] && pre[i]
    }
    sets.push(next_set)
    cur = next_set
  }
  rf.r6_frm = boolset_to_mask(cur)
  Ok(sets)
}

///|
/// 計算布林集合的基數 `|S|` 與子集關係 `A ⊆ B`。
pub fn boolset_cardinality_and_subset(
  a : Array[Bool],
  b : Array[Bool],
) -> (Int32, Bool) {
  let mut cnt = 0
  let mut sub = a.length() == b.length()
  for i = 0; i < a.length(); i = i + 1 {
    if a[i] {
      cnt = cnt + 1
      if i < b.length() && !b[i] {
        sub = false
      }
    }
  }
  (cnt, sub)
}

///|
/// **定理 66（`REC66`）**：Kerrigan–Mayne 遞迴可行性定理：
/// (1) **無終端控制不變性反例**：取 `𝒳_f = 𝒳_safe`（在強漂移下非控制不變），則 `𝒳_{k+1} ⊊ 𝒳_k` 逐層萎縮，
///     產生一步後死鎖（loss of recursive feasibility）之狀態；
/// (2) **終端控制不變正定理**：取控制不變子集 `𝒳_f ⊆ cpre(𝒳_f)` 為終端約束，則 `𝒳_0 ⊆ 𝒳_1 ⊆ … ⊆ 𝒳_N`
///     單調擴張，且 `𝒳_N ⊆ cpre(𝒳_N)` 100% 遞迴可行（零死鎖）！
pub fn theorem_recursive_feasibility(rf : RegFile16) -> Cert {
  // 5×5 網格：最頂列 i = 4 為障礙區（safe[4*5+j] = false，故 |𝒳_safe| = 20）；
  // 在鄰近障礙物的邊界層 i = 3 處存在強吸引漂移 drift = (2, 0)（單步控制 du ∈ {-1,0,1} 無法拉回 i ≤ 3），
  // 在緩衝層 i = 2 處漂移為 (0, 0)（可選 du = -1 一步進入 i = 1），
  // 而在內部區域 i ≤ 1 處漂移為 drift = (1, 0)（可選控制 du = -1 抵銷漂移保持不變）。
  let n = 5
  let drift = fn(i : Int32, _j : Int32) -> (Int32, Int32) {
    if i >= 3 {
      (2, 0)
    } else if i == 2 {
      (0, 0)
    } else {
      (1, 0)
    }
  }
  let safe = Array::make(n * n, true)
  for j = 0; j < n; j = j + 1 {
    safe[(n - 1) * n + j] = false
  }
  // 1. 反例：終端集直接取 safe（20 狀態，未做控制不變核修剪），則 i=3 的 5 個狀態在一步後死鎖（|𝒳_0|=20 → |𝒳_1|=15）
  let naive_sets = mpc_nstep_feasible_sets(rf, n, drift, safe, safe, 5).unwrap()
  let (c0_naive, _) = boolset_cardinality_and_subset(
    naive_sets[0],
    naive_sets[0],
  )
  let (c1_naive, _) = boolset_cardinality_and_subset(
    naive_sets[1],
    naive_sets[0],
  )
  let (c5_naive, _) = boolset_cardinality_and_subset(
    naive_sets[5],
    naive_sets[0],
  )
  let deadlock_states = c0_naive - c5_naive
  // 2. 正定理：以最大控制不變核 K*（|K*| = 15，即 {i ≤ 2}）之控制不變子集 𝒳_f = {i ≤ 1}（10 狀態）為終端約束，
  //    則 𝒳_0 (10) ⊂ 𝒳_1 (15) = … = 𝒳_5 (15) 單調擴張且 100% 遞迴可行（零死鎖）！
  let (kernel_idx, _) = viability_kernel_sparse(n, drift, safe, 32).unwrap()
  let k_star = Array::make(n * n, false)
  for idx in kernel_idx {
    k_star[idx] = true
  }
  let xf_seed = Array::make(n * n, false)
  for i = 0; i <= 1; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      xf_seed[i * n + j] = true
    }
  }
  let inv_sets = mpc_nstep_feasible_sets(rf, n, drift, safe, xf_seed, 5).unwrap()
  let mut all_in_cpre = true
  for k = 0; k < 5; k = k + 1 {
    let (_, sub_next) = boolset_cardinality_and_subset(
      inv_sets[k],
      inv_sets[k + 1],
    )
    if !sub_next {
      all_in_cpre = false
    }
  }
  let (c0_inv, _) = boolset_cardinality_and_subset(inv_sets[0], k_star)
  let (c_inv, _) = boolset_cardinality_and_subset(inv_sets[5], k_star)
  let holds = c0_naive > c1_naive &&
    deadlock_states == 5 &&
    c0_inv == 10 &&
    c_inv == 15 &&
    all_in_cpre
  {
    holds,
    slack: deadlock_states.to_double(),
    note: "REC1 無終端不變集反例：|𝒳_0|=" +
    c0_naive.to_string() +
    "→|𝒳_1|=" +
    c1_naive.to_string() +
    "→|𝒳_5|=" +
    c5_naive.to_string() +
    "（產生 " +
    deadlock_states.to_string() +
    " 個有限步死鎖狀態）；REC2 終端控制不變集 |𝒳_f|=" +
    c0_inv.to_string() +
    "→|𝒳_5|=|K*|=" +
    c_inv.to_string() +
    " 滿足 𝒳_k⊆𝒳_{k+1} 全視域遞迴可行=✓",
    witness: [
      c0_naive.to_double(),
      c5_naive.to_double(),
      c0_inv.to_double(),
      c_inv.to_double(),
    ],
  }
}
