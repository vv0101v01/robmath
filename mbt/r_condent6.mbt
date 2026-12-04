///|
/// # 名詞 58–60：有條件交叉熵、有條件最小熵與序列條件熵率（第六輪）
///
/// 本模組將領域 03（條件熵 G11–G15：`@rt.dist_new`、`@rt.shannon_entropy`、
/// `@rt.joint_dist_new`、`@rt.cond_entropy`、`@rt.kl_divergence`、`@rt.entropy_chain_verify`）
/// 延伸至三個核心資訊量：
/// * **58. 有條件交叉熵（Conditional Cross-Entropy）**：`H(P, Q | X) = H_P(Y|X) + E_X[D_KL(P_{Y|X} ‖ Q_{Y|X})]`、
///   條件 Gibbs 不等式與對數損失恰當評分規則（Proper Scoring Rule）校準算法；
/// * **59. 有條件最小熵（Conditional Min-Entropy）**：König–Renner 猜測熵 `H_∞(Y|X) = −log₂ Σ_x max_y P(x,y)`、
///   MAP 最小 Bayes 錯誤率恆等式，以及「Shannon 條件熵高但最小熵崩潰」之密碼學洩露反例；
/// * **60. 序列條件熵率（Sequential Conditional Entropy Rate）**：齊次 Markov 鏈熵率
///   `ℋ(𝒳) = lim (1/n) H(X₁..Xₙ) = −Σ πᵢ Pᵢⱼ log₂ Pᵢⱼ` 與 **Shannon–McMillan–Breiman 漸近等分割（AEP）** 軌跡估計器。

// =============================================================================
// 58. 有條件交叉熵 (Conditional Cross-Entropy)
// =============================================================================

///|
/// 直接由聯合分佈 `P(X,Y)` 與模型分佈 `Q(X,Y)` 計算有條件交叉熵：
/// `H(P, Q | X) = −Σ_{x,y} P(x,y) log₂ Q(y | x)`（其中 `X` 為列條件變數、`Y` 為行預測目標）。
pub fn cond_cross_entropy_direct(
  p : @rt.JointDist,
  q : @rt.JointDist,
) -> Result[Double, String] {
  if p.nx != q.nx || p.ny != q.ny {
    return Err("條件交叉熵之 P 與 Q 維度不一致")
  }
  let qx = @rt.joint_marginal_x(q).probs
  let mut acc = 0.0
  for x = 0; x < p.nx; x = x + 1 {
    for y = 0; y < p.ny; y = y + 1 {
      let pxy = p.probs[x * p.ny + y]
      if pxy > 0.0 {
        let qxy = q.probs[x * q.ny + y]
        if qx[x] <= 0.0 || qxy <= 0.0 {
          return Err("條件交叉熵支撐集違規：P(x,y)>0 但 Q(y|x)=0")
        }
        let q_y_given_x = qxy / qx[x]
        acc = acc - pxy * @math.log2(q_y_given_x)
      }
    }
  }
  Ok(acc)
}

///|
/// 透過條件 Gibbs 分解計算有條件交叉熵（呼叫 `@rt.cond_entropy` 與 `@rt.kl_divergence`）：
/// `H(P, Q | X) = H_P(Y | X) + Σ_x P_X(x) D_KL(P_{Y|X=x} ‖ Q_{Y|X=x})`。
/// 回傳 `(H(P,Q|X), H_P(Y|X), E_X[D_KL])`。
pub fn cond_cross_entropy_decomposed(
  rf : RegFile16,
  p : @rt.JointDist,
  q : @rt.JointDist,
) -> Result[(Double, Double, Double), String] {
  if p.nx != q.nx || p.ny != q.ny {
    return Err("條件交叉熵分解之維度不一致")
  }
  let h_cond = @rt.cond_entropy(rf, p)
  let px = @rt.joint_marginal_x(p).probs
  let mut exp_kl = 0.0
  for x = 0; x < p.nx; x = x + 1 {
    if px[x] > 0.0 {
      let p_slice = Array::make(p.ny, 0.0)
      let q_slice = Array::make(q.ny, 0.0)
      for y = 0; y < p.ny; y = y + 1 {
        p_slice[y] = p.probs[x * p.ny + y]
        q_slice[y] = q.probs[x * q.ny + y]
      }
      let p_cond = match @rt.dist_new(rf, p_slice) {
        Ok(d) => d
        Err(e) => return Err(e)
      }
      let q_cond = match @rt.dist_new(rf, q_slice) {
        Ok(d) => d
        Err(e) => return Err(e)
      }
      let kl = match @rt.kl_divergence(rf, p_cond, q_cond) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      exp_kl = exp_kl + px[x] * kl
    }
  }
  rf.r3_ent = h_cond + exp_kl
  Ok((h_cond + exp_kl, h_cond, exp_kl))
}

///|
/// **衍生算法（條件交叉熵溫度校準器 Temperature Scaling Calibration）**：
/// 在給定未校準對數機率 `logits[x][y]` 下，於溫度網格 `T ∈ [t_min, t_max]` 搜尋使
/// 條件交叉熵 `H(P, Q_T | X)` 最小的最佳溫度 `T*`，驗證恰當評分規則將 `Q_{T*}` 拉向真實後驗 `P(Y|X)`。
pub fn cond_ce_temperature_calibrate(
  rf : RegFile16,
  p : @rt.JointDist,
  logits : @rt.Mat,
  temps : Array[Double],
) -> Result[(Double, Double, Double), String] {
  if logits.rows != p.nx || logits.cols != p.ny || temps.length() == 0 {
    return Err("溫度校準參數維度錯誤")
  }
  let px = @rt.joint_marginal_x(p).probs
  let mut best_t = temps[0]
  let mut best_ce = 1.0e300
  let mut uncal_ce = 1.0e300
  for t in temps {
    if t <= 0.0 {
      continue
    }
    let q_weights = Array::make(p.nx * p.ny, 0.0)
    for x = 0; x < p.nx; x = x + 1 {
      let mut row_sum = 0.0
      let row_exp = Array::make(p.ny, 0.0)
      for y = 0; y < p.ny; y = y + 1 {
        let e = @math.exp(logits.at(x, y) / t)
        row_exp[y] = e
        row_sum = row_sum + e
      }
      for y = 0; y < p.ny; y = y + 1 {
        q_weights[x * p.ny + y] = px[x] * (row_exp[y] / row_sum)
      }
    }
    let q = match @rt.joint_dist_new(rf, p.nx, p.ny, q_weights) {
      Ok(jd) => jd
      Err(e) => return Err(e)
    }
    let (ce, _, _) = match cond_cross_entropy_decomposed(rf, p, q) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    if (t - 1.0).abs() < 1.0e-9 {
      uncal_ce = ce
    }
    if ce < best_ce {
      best_ce = ce
      best_t = t
    }
  }
  Ok((best_t, best_ce, uncal_ce))
}

///|
/// **定理 58（`CCE58`）**：條件交叉熵雙路徑恆等式、條件 Gibbs 不等式、鏈式分解與溫度校準降損定理。
pub fn theorem_cond_cross_entropy(rf : RegFile16) -> Cert {
  let p = @rt.joint_dist_new(rf, 2, 3, [0.30, 0.15, 0.05, 0.05, 0.15, 0.30]).unwrap()
  let rng = Rng::new(5801)
  let mut max_decomp_err = 0.0
  let mut max_chain_err = 0.0
  let mut min_excess_kl = 1.0e300
  let mut gibbs_ok = true
  for _t = 0; _t < 60; _t = _t + 1 {
    let qw : Array[Double] = []
    for _i = 0; _i < 6; _i = _i + 1 {
      qw.push(rng.uniform(0.05, 1.0))
    }
    let q = @rt.joint_dist_new(rf, 2, 3, qw).unwrap()
    let ce_dir = cond_cross_entropy_direct(p, q).unwrap_or(0.0)
    let (ce_dec, h_py_x, kl_exp) = cond_cross_entropy_decomposed(rf, p, q).unwrap_or(
      (0.0, 0.0, 0.0),
    )
    let derr = (ce_dir - ce_dec).abs()
    if derr > max_decomp_err {
      max_decomp_err = derr
    }
    if kl_exp < -1.0e-12 || ce_dec + 1.0e-12 < h_py_x {
      gibbs_ok = false
    }
    if kl_exp < min_excess_kl {
      min_excess_kl = kl_exp
    }
    // 鏈式分解：H(P_XY, Q_XY) = H(P_X, Q_X) + H(P, Q | X)
    let px = @rt.joint_marginal_x(p)
    let qx = @rt.joint_marginal_x(q)
    let mut ce_joint = 0.0
    for i = 0; i < 6; i = i + 1 {
      if p.probs[i] > 0.0 {
        ce_joint = ce_joint - p.probs[i] * @math.log2(q.probs[i])
      }
    }
    let mut ce_x = 0.0
    for x = 0; x < 2; x = x + 1 {
      if px.probs[x] > 0.0 {
        ce_x = ce_x - px.probs[x] * @math.log2(qx.probs[x])
      }
    }
    let cerr = (ce_joint - (ce_x + ce_dir)).abs()
    if cerr > max_chain_err {
      max_chain_err = cerr
    }
  }
  // 當 Q = P 時，超額 KL 必為 0，且 @rt.entropy_chain_verify 殘差為 0
  let (ce_self, h_self, kl_self) = cond_cross_entropy_decomposed(rf, p, p).unwrap()
  let (_, _, _, chain_res) = @rt.entropy_chain_verify(rf, p)
  // 過度自信 logits (乘上 3 倍放大) 經溫度校準 T*=3.0 後精確恢復最小熵 H_P(Y|X)
  let logits = @rt.Mat::new(2, 3, [
    3.0 * @math.ln(0.60),
    3.0 * @math.ln(0.30),
    3.0 * @math.ln(0.10),
    3.0 * @math.ln(0.10),
    3.0 * @math.ln(0.30),
    3.0 * @math.ln(0.60),
  ]).unwrap()
  let (best_t, cal_ce, uncal_ce) = cond_ce_temperature_calibrate(
    rf,
    p,
    logits,
    [0.5, 1.0, 2.0, 3.0, 4.0],
  ).unwrap()
  let holds = max_decomp_err < 1.0e-13 &&
    max_chain_err < 1.0e-13 &&
    gibbs_ok &&
    kl_self.abs() < 1.0e-14 &&
    (ce_self - h_self).abs() < 1.0e-14 &&
    chain_res < 1.0e-14 &&
    near(best_t, 3.0, 1.0e-9) &&
    (cal_ce - h_self).abs() < 1.0e-12 &&
    uncal_ce > cal_ce + 0.1
  {
    holds,
    slack: uncal_ce - cal_ce,
    note: "CCE1 雙路徑差=" +
    fmt_fixed(max_decomp_err, 12) +
    "、鏈式誤差=" +
    fmt_fixed(max_chain_err, 12) +
    "；CCE2 Gibbs H(P,Q|X)≥H(Y|X) 60/60 成立（Q=P 超額=" +
    fmt_fixed(kl_self, 12) +
    "）；CCE3 溫度校準 T*=" +
    fmt_fixed(best_t, 1) +
    " 損失 " +
    fmt_fixed(uncal_ce, 4) +
    "→" +
    fmt_fixed(cal_ce, 4),
    witness: [max_decomp_err, max_chain_err, uncal_ce, cal_ce],
  }
}

// =============================================================================
// 59. 有條件最小熵 (Conditional Min-Entropy — König–Renner Operational Guessing)
// =============================================================================

///|
/// 計算給定觀測 `X`（列）下對目標 `Y`（行）的最佳单次猜測成功率（MAP Guessing Probability）：
/// `P_guess(Y | X) = Σ_x P(x) max_y P(y | x) = Σ_x max_y P(x, y)`，以及對應 MAP 決策規則 `y*(x)`。
pub fn map_guessing_probability(j : @rt.JointDist) -> (Double, Array[Int32]) {
  let mut p_guess = 0.0
  let map_rule = Array::make(j.nx, 0)
  for x = 0; x < j.nx; x = x + 1 {
    let mut best_p = -1.0
    let mut best_y = 0
    for y = 0; y < j.ny; y = y + 1 {
      let pxy = j.probs[x * j.ny + y]
      if pxy > best_p {
        best_p = pxy
        best_y = y
      }
    }
    if best_p > 0.0 {
      p_guess = p_guess + best_p
    }
    map_rule[x] = best_y
  }
  (p_guess, map_rule)
}

///|
/// König–Renner 有條件最小熵：`H_∞(Y | X) = −log₂ P_guess(Y | X)`。
/// 同步回傳 `(H_∞(Y|X), 無條件最小熵 H_∞(Y), 最小 Bayes 錯誤率 R_Bayes = 1 − P_guess)`。
pub fn cond_min_entropy(
  rf : RegFile16,
  j : @rt.JointDist,
) -> (Double, Double, Double) {
  let (p_guess, _) = map_guessing_probability(j)
  let h_inf_cond = if p_guess > 0.0 { -@math.log2(p_guess) } else { 0.0 }
  let py = @rt.joint_marginal_y(j).probs
  let mut max_py = 0.0
  for p in py {
    if p > max_py {
      max_py = p
    }
  }
  let h_inf_uncond = if max_py > 0.0 { -@math.log2(max_py) } else { 0.0 }
  let bayes_err = 1.0 - p_guess
  rf.r3_ent = h_inf_cond
  rf.r14_risk = bayes_err
  (h_inf_cond, h_inf_uncond, bayes_err)
}

///|
/// 構造「針尖-均勻混合分佈（Spike-and-Uniform）」反例：
/// 當 `X = 0`（機率 `p_leak`）時秘密 `Y = 0` 完全暴露；當 `X = 1`（機率 `1 − p_leak`）時 `Y` 在 `m` 個值上均勻分佈。
/// 用於證明：即便 Shannon 條件熵 `H(Y|X) = (1 − p_leak) log₂ m` 任意大，
/// 有條件最小熵仍被鎖死在 `H_∞(Y|X) ≤ −log₂(p_leak)`！
pub fn spike_uniform_leakage_channel(
  rf : RegFile16,
  m : Int32,
  p_leak : Double,
) -> Result[@rt.JointDist, String] {
  if m < 2 || p_leak <= 0.0 || p_leak >= 1.0 {
    return Err("針尖-均勻通道參數需滿足 m≥2 且 p_leak∈(0,1)")
  }
  let weights = Array::make(2 * m, 0.0)
  weights[0] = p_leak
  let rem = (1.0 - p_leak) / m.to_double()
  for y = 0; y < m; y = y + 1 {
    weights[m + y] = rem
  }
  @rt.joint_dist_new(rf, 2, m, weights)
}

///|
/// **定理 59（`CME59`）**：Rényi 階層 `H_∞(Y|X) ≤ H(Y|X)`、觀測單調性 `H_∞(Y|X) ≤ H_∞(Y)`、Bayes 錯誤率對偶與針尖洩露反例。
pub fn theorem_cond_min_entropy(rf : RegFile16) -> Cert {
  let rng = Rng::new(5901)
  let mut hierarchy_ok = true
  let mut monotone_ok = true
  let mut bayes_duality_err = 0.0
  for _t = 0; _t < 80; _t = _t + 1 {
    let w : Array[Double] = []
    for _i = 0; _i < 12; _i = _i + 1 {
      w.push(rng.uniform(0.01, 1.0))
    }
    let j = @rt.joint_dist_new(rf, 3, 4, w).unwrap()
    let h_shannon = @rt.cond_entropy(rf, j)
    let (h_inf_c, h_inf_u, bayes_err) = cond_min_entropy(rf, j)
    let (p_guess, rule) = map_guessing_probability(j)
    if h_inf_c > h_shannon + 1.0e-12 {
      hierarchy_ok = false
    }
    if h_inf_c > h_inf_u + 1.0e-12 {
      monotone_ok = false
    }
    // 獨立計算經驗 MAP 錯誤率 Σ_x Σ_{y ≠ y*(x)} P(x,y)
    let mut err_direct = 0.0
    for x = 0; x < 3; x = x + 1 {
      for y = 0; y < 4; y = y + 1 {
        if y != rule[x] {
          err_direct = err_direct + j.probs[x * 4 + y]
        }
      }
    }
    let b_diff = (bayes_err - err_direct).abs() +
      (p_guess + err_direct - 1.0).abs()
    if b_diff > bayes_duality_err {
      bayes_duality_err = b_diff
    }
  }
  // 針尖-均勻密碼學反例：m = 16, p_leak = 0.5
  let spike = spike_uniform_leakage_channel(rf, 16, 0.5).unwrap()
  let h_shannon_spike = @rt.cond_entropy(rf, spike) // 0.5 * 0 + 0.5 * 4 = 2.0 bits
  let (h_inf_spike, _, _) = cond_min_entropy(rf, spike) // -log2(0.5 + 0.5/16) = 0.9125 bits
  let gap_spike = h_shannon_spike - h_inf_spike
  let holds = hierarchy_ok &&
    monotone_ok &&
    bayes_duality_err < 1.0e-14 &&
    near(h_shannon_spike, 2.0, 1.0e-12) &&
    h_inf_spike < 1.0 &&
    gap_spike > 1.0
  {
    holds,
    slack: gap_spike,
    note: "CME1 H_∞(Y|X)≤H(Y|X) 與 H_∞(Y|X)≤H_∞(Y) 80/80 成立、Bayes 對偶誤差=" +
    fmt_fixed(bayes_duality_err, 12) +
    "；CME2 針尖洩露反例：Shannon H(Y|X)=" +
    fmt_fixed(h_shannon_spike, 4) +
    " bits 看似安全，但 H_∞(Y|X)=" +
    fmt_fixed(h_inf_spike, 4) +
    " bits < 1（落差=" +
    fmt_fixed(gap_spike, 4) +
    "）",
    witness: [h_shannon_spike, h_inf_spike, gap_spike, bayes_duality_err],
  }
}

// =============================================================================
// 60. 序列條件熵率 (Sequential Conditional Entropy Rate — Markov Entropy Rate & AEP)
// =============================================================================

///|
/// 計算有限狀態齊次 Markov 鏈轉移矩陣 `P` 的唯一平穩分佈 `π`（滿足 `πᵀ P = πᵀ`），
/// 並以 `@rt.dist_new` 正規化封裝。
pub fn markov_stationary_dist(
  rf : RegFile16,
  p : @rt.Mat,
  max_iters : Int32,
) -> Result[@rt.Dist, String] {
  let n = p.rows
  if n <= 0 || p.cols != n {
    return Err("Markov 轉移矩陣必須為非空方陣")
  }
  for i = 0; i < n; i = i + 1 {
    let mut rsum = 0.0
    for j = 0; j < n; j = j + 1 {
      let v = p.at(i, j)
      if v < 0.0 {
        return Err("Markov 轉移機率不可為負")
      }
      rsum = rsum + v
    }
    if (rsum - 1.0).abs() > 1.0e-9 {
      return Err(
        "Markov 轉移矩陣第 " + i.to_string() + " 列和不等於 1",
      )
    }
  }
  let mut pi = Array::make(n, 1.0 / n.to_double())
  let pt = @rt.mat_transpose(p)
  for _it = 0; _it < max_iters; _it = _it + 1 {
    let next_pi = match @rt.mat_vec_mul(pt, pi) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    if hj2d_linf(next_pi, pi) < 1.0e-14 {
      pi = next_pi
      break
    }
    pi = next_pi
  }
  @rt.dist_new(rf, pi)
}

///|
/// 計算齊次 Markov 鏈之解析序列條件熵率：
/// `ℋ(𝒳) = −Σ_{i,j} π_i P_{ij} log₂ P_{ij} = H_π(X₂ | X₁)`。
/// 內部構造平穩雙步聯合分佈 `J_{ij} = π_i P_{ij}` 並直接呼叫 RoB `@rt.cond_entropy(rf, j)`。
pub fn markov_entropy_rate(
  rf : RegFile16,
  p : @rt.Mat,
) -> Result[(Double, @rt.Dist), String] {
  let pi = match markov_stationary_dist(rf, p, 300) {
    Ok(d) => d
    Err(e) => return Err(e)
  }
  let n = p.rows
  let weights = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      weights[i * n + j] = pi.probs[i] * p.at(i, j)
    }
  }
  let jd = match @rt.joint_dist_new(rf, n, n, weights) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let rate = @rt.cond_entropy(rf, jd)
  Ok((rate, pi))
}

///|
/// 計算任意初始分佈 `μ₀` 下前 `horizon` 步的平均塊熵：
/// `(1 / T) H(X₁, …, X_T) = (1 / T) [ H(μ₀) + Σ_{t=1}^{T−1} H_{μ_{t−1}}(X_{t+1} | X_t) ]`。
pub fn markov_block_entropy_avg(
  rf : RegFile16,
  p : @rt.Mat,
  mu0 : @rt.Dist,
  horizon : Int32,
) -> Result[Double, String] {
  let n = p.rows
  if horizon <= 0 || mu0.probs.length() != n {
    return Err("塊熵視域或初始分佈維度非法")
  }
  let mut total_h = @rt.shannon_entropy(mu0)
  let mut mu = mu0.probs.copy()
  let pt = @rt.mat_transpose(p)
  for _t = 1; _t < horizon; _t = _t + 1 {
    let w = Array::make(n * n, 0.0)
    for i = 0; i < n; i = i + 1 {
      for j = 0; j < n; j = j + 1 {
        w[i * n + j] = mu[i] * p.at(i, j)
      }
    }
    let jd = match @rt.joint_dist_new(rf, n, n, w) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    total_h = total_h + @rt.cond_entropy(rf, jd)
    mu = match @rt.mat_vec_mul(pt, mu) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  Ok(total_h / horizon.to_double())
}

///|
/// **衍生算法（Shannon–McMillan–Breiman AEP 單軌跡經驗熵率估計器）**：
/// 在不可約非週期 Markov 鏈上模擬長度 `steps` 的單一樣本路徑 `x₀, x₁, …, x_T`，
/// 計算對數似然率 `−(1/T) Σ_{t=0}^{T−1} log₂ P(x_t, x_{t+1})`，依遍歷定理收斂至 `ℋ(𝒳)`。
pub fn markov_aep_empirical_rate(
  p : @rt.Mat,
  steps : Int32,
  seed : UInt64,
) -> Double {
  let n = p.rows
  let rng = Rng::new(seed)
  let mut cur = 0
  let mut nll = 0.0
  for _t = 0; _t < steps; _t = _t + 1 {
    let u = rng.next_double()
    let mut cdf = 0.0
    let mut next_s = n - 1
    for j = 0; j < n; j = j + 1 {
      cdf = cdf + p.at(cur, j)
      if u <= cdf {
        next_s = j
        break
      }
    }
    let pij = p.at(cur, next_s)
    if pij > 0.0 {
      nll = nll - @math.log2(pij)
    }
    cur = next_s
  }
  nll / steps.to_double()
}

///|
/// **定理 60（`SER60`）**：序列條件熵率 Cesàro 收斂、平穩不變性、`ℋ(𝒳) ≤ H(π)` 界與 AEP 單軌跡遍歷收斂。
pub fn theorem_seq_entropy_rate(rf : RegFile16) -> Cert {
  let p = @rt.Mat::new(3, 3, [
    0.70, 0.20, 0.10, 0.15, 0.65, 0.20, 0.25, 0.25, 0.50,
  ]).unwrap()
  let (rate, pi) = match markov_entropy_rate(rf, p) {
    Ok(v) => v
    Err(e) => return Cert::fail("Markov 熵率計算失敗：" + e, [])
  }
  // 驗證 πᵀ P = πᵀ
  let pt = @rt.mat_transpose(p)
  let pi_next = @rt.mat_vec_mul(pt, pi.probs).unwrap()
  let stat_err = hj2d_linf(pi_next, pi.probs)
  let h_stat = @rt.shannon_entropy(pi)
  // 非平穩初值 μ₀ = [0.90, 0.05, 0.05] 下，(1/T) H(X₁..X_T) 隨 T=2, 10, 60 收斂至 rate
  let mu0 = @rt.dist_new(rf, [0.90, 0.05, 0.05]).unwrap()
  let b2 = markov_block_entropy_avg(rf, p, mu0, 2).unwrap()
  let b10 = markov_block_entropy_avg(rf, p, mu0, 10).unwrap()
  let b60 = markov_block_entropy_avg(rf, p, mu0, 60).unwrap()
  let e2 = (b2 - rate).abs()
  let e10 = (b10 - rate).abs()
  let e60 = (b60 - rate).abs()
  // AEP 單軌跡 4000 步收斂
  let aep_est = markov_aep_empirical_rate(p, 4000, 6001)
  let aep_err = (aep_est - rate).abs()
  let holds = stat_err < 1.0e-12 &&
    rate > 0.0 &&
    rate <= h_stat + 1.0e-12 &&
    e60 < e10 &&
    e10 < e2 &&
    e60 < 0.02 &&
    aep_err < 0.03
  {
    holds,
    slack: h_stat - rate,
    note: "SER1 熵率 ℋ(𝒳)=" +
    fmt_fixed(rate, 4) +
    " ≤ H(π)=" +
    fmt_fixed(h_stat, 4) +
    "、平穩殘差=" +
    fmt_fixed(stat_err, 12) +
    "；SER2 塊熵誤差 T=2/10/60：" +
    fmt_fixed(e2, 4) +
    "→" +
    fmt_fixed(e10, 4) +
    "→" +
    fmt_fixed(e60, 4) +
    "；SER3 AEP 軌跡誤差=" +
    fmt_fixed(aep_err, 4),
    witness: [rate, h_stat, e60, aep_err],
  }
}
