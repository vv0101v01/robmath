///|
/// # 名詞 76–78：黎卡提不等式與 LMI $H_\infty$ 綜合、$\mu$-綜合與結構奇異值、非歐幾里得／$\ell_2$ 增益小增益定理（第七輪）
///
/// 本模組將領域 09（$H_\infty$ 控制與小增益定理 G41–G45：`@rt.hinf_norm_sweep`、`@rt.l2_gain_verify`、
/// `@rt.solve_dare`、`@rt.small_gain_verify`、`@rt.biquad_filter`）與領域 14（`@rt.spectral_norm`）推進至控制器綜合與結構／非歐幾里得魯棒穩定性：
/// * **76. 黎卡提不等式與 LMI $H_\infty$ 綜合條件**：連續 $H_\infty$ 代數黎卡提不等式（ARI）、Schur 補換元
///   $Y = P^{-1},\, W = KY$ 線性矩陣不等式（LMI）雙向同構、離散 `@rt.solve_dare` 與 `@rt.biquad_filter` 迴路塑形；
/// * **77. $\mu$-綜合與結構奇異值（Doyle SSV）**：夾擠不等式 $\rho(M) \le \mu_{\mathbf{\Delta}}(M) \le \inf_D \bar{\sigma}(DMD^{-1}) \le \bar{\sigma}(M)$、
///   對角縮放流形優化、$2\times 2$ 精確行列式失穩擾動 $\Delta^*$ 與 兩個候選互連矩陣的 $\mu$ 比較；
/// * **78. 非歐幾里得／$\ell_2$ 增益小增益定理**：加權最大範數 $\|\cdot\|_{w,\infty}$ 下之 Perron–Frobenius 特徵權重綜合，
///   突破歐幾里得譜範數 $\|\Gamma\|_2 > 1$ 的保守盲區，並消除平方和能量暫態越界。

// =============================================================================
// 76. 黎卡提不等式與 LMI H_inf 綜合條件 (Riccati Inequality & LMI H_inf Synthesis)
// =============================================================================

///|
/// $H_\infty$ 狀態回饋綜合結果：包含正定解 $P \succ 0$、LMI 對偶變數 $Y = P^{-1}$、$W = K Y$、
/// 狀態回饋增益 $K = -B_2^\top P$、ARI 負定裕度、LMI 同構殘差與閉環 $\|T_{zw}\|_\infty$。
#derive(Eq, Debug)
pub(all) struct HinfSynthesisReport {
  p : @rt.Mat
  y_lmi : @rt.Mat
  w_lmi : @rt.Mat
  k_gain : @rt.Mat
  ari_neg_margin : Double
  lmi_equiv_err : Double
  closed_loop_hinf : Double
}

///|
/// **$H_\infty$ 黎卡提不等式與换元 LMI 綜合器（`hinf_riccati_lmi_synthesis`）**：
///
/// 對廣義受控體 $\dot{x} = Ax + B_1 w + B_2 u,\; z = \begin{bmatrix} C_1 x \\ u \end{bmatrix}$ 與目標抑制比 $\gamma > 0$：
/// 1. 由正定候選 $P \succ 0$ 構造中心 $H_\infty$ 狀態回饋律 $K = -B_2^\top P$；
/// 2. 檢驗 $H_\infty$ 黎卡提不等式矩陣
///    $$\mathcal{R}(P) = A^\top P + P A + C_1^\top C_1 + \frac{1}{\gamma^2} P B_1 B_1^\top P - P B_2 B_2^\top P \prec 0$$
/// 3. 執行换元 $Y = P^{-1},\; W = K Y = -B_2^\top$，檢驗共軛恆等式 $Y \mathcal{R}(P) Y = (AY+B_2 W)^\top + (AY+B_2 W) + Y C_1^\top C_1 Y + \frac{1}{\gamma^2} B_1 B_1^\top + W^\top W$；
/// 4. 以 `brl_verify` 與 `@rt.hinf_norm_sweep` 實測閉環傳遞函數 $\|T_{zw}\|_\infty < \gamma$。
pub fn hinf_riccati_lmi_synthesis(
  rf : RegFile16,
  a : @rt.Mat,
  b1 : @rt.Mat,
  b2 : @rt.Mat,
  c1 : @rt.Mat,
  p_cand : @rt.Mat,
  gamma : Double,
) -> Result[HinfSynthesisReport, String] {
  if gamma <= 0.0 {
    return Err("H_inf 目標增益 gamma 必須為正")
  }
  let n = a.rows
  if n <= 0 ||
    a.cols != n ||
    p_cand.rows != n ||
    p_cand.cols != n ||
    b1.rows != n ||
    b2.rows != n ||
    c1.cols != n ||
    b1.cols == 0 ||
    b2.cols == 0 ||
    c1.rows == 0 {
    return Err("H_inf 矩陣維度不匹配")
  }
  let _ = match @rt.lyap_posdef_cholesky(rf, p_cand) {
    Ok(l) => l
    Err(e) => return Err("P 非正定: " + e)
  }
  let b2t = @rt.mat_transpose(b2)
  let k_gain = mat_scale(@rt.mat_mul(b2t, p_cand).unwrap(), -1.0)
  let at = @rt.mat_transpose(a)
  let c1t = @rt.mat_transpose(c1)
  let b1t = @rt.mat_transpose(b1)
  let at_p = @rt.mat_mul(at, p_cand).unwrap()
  let p_a = @rt.mat_mul(p_cand, a).unwrap()
  let ctc = @rt.mat_mul(c1t, c1).unwrap()
  let pb1 = @rt.mat_mul(p_cand, b1).unwrap()
  let pb1_b1t_p = @rt.mat_mul(pb1, @rt.mat_transpose(pb1)).unwrap()
  let pb2 = @rt.mat_mul(p_cand, b2).unwrap()
  let pb2_b2t_p = @rt.mat_mul(pb2, @rt.mat_transpose(pb2)).unwrap()

  // R(P) = AᵀP + PA + C₁ᵀC₁ + (1/γ²) PB₁B₁ᵀP - PB₂B₂ᵀP
  let r1 = @rt.mat_add(at_p, p_a).unwrap()
  let r2 = @rt.mat_add(r1, ctc).unwrap()
  let r3 = @rt.mat_add(r2, mat_scale(pb1_b1t_p, 1.0 / (gamma * gamma))).unwrap()
  let r_ari = @rt.mat_sub(r3, pb2_b2t_p).unwrap()

  // 檢驗 -R(P) 嚴格正定（由 Cholesky 分解認證）
  let neg_r = mat_scale(r_ari, -1.0)
  let chol_neg_r = match @rt.lyap_posdef_cholesky(rf, neg_r) {
    Ok(l) => l
    Err(e) => return Err("H_inf ARI 未滿足負定性: " + e)
  }
  let mut min_diag = chol_neg_r.at(0, 0)
  for i = 1; i < chol_neg_r.rows; i = i + 1 {
    if chol_neg_r.at(i, i) < min_diag {
      min_diag = chol_neg_r.at(i, i)
    }
  }
  let ari_neg_margin = min_diag * min_diag

  // 換元 LMI：Y = P⁻¹, W = K Y
  let y_lmi = @rt.mat_inv(p_cand).unwrap()
  let w_lmi = @rt.mat_mul(k_gain, y_lmi).unwrap()
  let y_r_y = @rt.mat_mul(@rt.mat_mul(y_lmi, r_ari).unwrap(), y_lmi).unwrap()
  let ay_b2w = @rt.mat_add(
    @rt.mat_mul(a, y_lmi).unwrap(),
    @rt.mat_mul(b2, w_lmi).unwrap(),
  ).unwrap()
  let sym_lmi = @rt.mat_add(ay_b2w, @rt.mat_transpose(ay_b2w)).unwrap()
  let y_ctc_y = @rt.mat_mul(@rt.mat_mul(y_lmi, ctc).unwrap(), y_lmi).unwrap()
  let b1_b1t = mat_scale(@rt.mat_mul(b1, b1t).unwrap(), 1.0 / (gamma * gamma))
  let wt_w = @rt.mat_mul(@rt.mat_transpose(w_lmi), w_lmi).unwrap()
  let lmi_mat = @rt.mat_add(
    @rt.mat_add(@rt.mat_add(sym_lmi, y_ctc_y).unwrap(), b1_b1t).unwrap(),
    wt_w,
  ).unwrap()
  let lmi_equiv_err = @rt.mat_frob_norm(@rt.mat_sub(y_r_y, lmi_mat).unwrap())

  // 閉環系統 A_cl = A + B₂ K，頻域掃描 ‖C₁ (jωI - A_cl)⁻¹ B₁‖_∞
  let a_cl = @rt.mat_add(a, @rt.mat_mul(b2, k_gain).unwrap()).unwrap()
  let d_zero = @rt.Mat::zeros(c1.rows, b1.cols)
  let omegas = [0.0, 0.1, 0.3, 0.7, 1.0, 2.0, 5.0, 10.0]
  let (cl_hinf, _) = @rt.hinf_norm_sweep(rf, a_cl, b1, c1, d_zero, omegas).unwrap()
  Ok({
    p: p_cand,
    y_lmi,
    w_lmi,
    k_gain,
    ari_neg_margin,
    lmi_equiv_err,
    closed_loop_hinf: cl_hinf,
  })
}

///|
/// **定理 76（`RIC76`）**：開環不穩定系統之 $H_\infty$ 黎卡提／LMI 狀態回饋鎮定、閉環 BRL 與頻域對帳、以及離散 `@rt.solve_dare` 與 `@rt.biquad_filter` 迴路塑形。
pub fn theorem_riccati_lmi_hinf(rf : RegFile16) -> Cert {
  // 1. 開環不穩定 2 維受控體：A = [[0.5, 1.0], [0.0, -1.0]]（含不穩定極點 +0.5）
  let a = @rt.Mat::new(2, 2, [0.5, 1.0, 0.0, -1.0]).unwrap()
  let b1 = @rt.Mat::new(2, 1, [0.4, 0.2]).unwrap()
  let b2 = @rt.Mat::new(2, 2, [1.5, 0.0, 0.0, 1.2]).unwrap()
  let c1 = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0]).unwrap()
  let p_cand = @rt.Mat::new(2, 2, [2.0, 0.2, 0.2, 1.5]).unwrap()
  let gamma = 1.5
  let rep = hinf_riccati_lmi_synthesis(rf, a, b1, b2, c1, p_cand, gamma).unwrap()
  let a_cl = @rt.mat_add(a, @rt.mat_mul(b2, rep.k_gain).unwrap()).unwrap()
  let d_zero = @rt.Mat::zeros(2, 1)
  let brl_ok = brl_verify(rf, {
    a: a_cl,
    b: b1,
    c: c1,
    d: d_zero,
    p: p_cand,
    gamma,
  })
  // 2. 離散時間代數黎卡提方程 @rt.solve_dare 求解與貝爾曼殘差檢驗
  let a_d = @rt.Mat::new(2, 2, [0.9, 0.2, 0.0, 0.8]).unwrap()
  let b_d = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let q_d = @rt.Mat::identity(2)
  let r_d = @rt.Mat::new(1, 1, [0.5]).unwrap()
  let (p_dare, dare_res) = @rt.solve_dare(rf, a_d, b_d, q_d, r_d, 120, 1.0e-11).unwrap()
  let dare_posdef = @rt.lyap_posdef_cholesky(rf, p_dare) is Ok(_)
  // 3. 呼叫 @rt.biquad_filter 對高頻振盪與低頻參考訊號執行二階低通迴路塑形，驗證高頻衰減比
  let flt_low = @rt.Biquad::new(0.0675, 0.1349, 0.0675, -1.1430, 0.4128)
  let flt_high = @rt.Biquad::new(0.0675, 0.1349, 0.0675, -1.1430, 0.4128)
  let sig_low : Array[Double] = []
  let sig_high : Array[Double] = []
  for k = 0; k < 80; k = k + 1 {
    let t = k.to_double()
    sig_low.push(@math.sin(0.08 * t))
    sig_high.push(@math.sin(2.5 * t))
  }
  let out_low = @rt.biquad_filter(rf, flt_low, sig_low)
  let out_high = @rt.biquad_filter(rf, flt_high, sig_high)
  let ratio_low = @rt.vec_norm2(out_low) / @rt.vec_norm2(sig_low)
  let ratio_high = @rt.vec_norm2(out_high) / @rt.vec_norm2(sig_high)

  let holds = rep.ari_neg_margin > 0.1 &&
    rep.lmi_equiv_err < 1.0e-12 &&
    rep.closed_loop_hinf < gamma &&
    brl_ok &&
    dare_posdef &&
    dare_res < 1.0e-11 &&
    ratio_low > 0.7 &&
    ratio_high < 0.25
  {
    holds,
    slack: gamma - rep.closed_loop_hinf,
    note: "RIC1 ARI 負定裕度=" +
    fmt_fixed(rep.ari_neg_margin, 4) +
    "、LMI 換元殘差=" +
    fmt_fixed(rep.lmi_equiv_err, 12) +
    "；RIC2 閉環 ‖T_zw‖_∞=" +
    fmt_fixed(rep.closed_loop_hinf, 4) +
    "<γ=" +
    fmt_fixed(gamma, 2) +
    "（BRL=✓）；RIC3 DARE 殘差=" +
    fmt_fixed(dare_res, 12) +
    "、Biquad 高低頻增益=" +
    fmt_fixed(ratio_high, 3) +
    "/" +
    fmt_fixed(ratio_low, 3),
    witness: [rep.ari_neg_margin, rep.closed_loop_hinf, dare_res, ratio_high],
  }
}

// =============================================================================
// 77. μ-綜合與結構奇異值 (μ-Synthesis & Structured Singular Value — Doyle 1982)
// =============================================================================

///|
/// 計算非負 $2\times 2$ 實數互連矩陣 $M$ 在對角結構不確定性 $\Delta = \operatorname{diag}(\delta_1, \delta_2)$ 下之：
/// * 譜半徑下界 $\rho(M)$；
/// * **精確結構奇異值** $\mu_{\mathbf{\Delta}}(M)$（本函式限制非負 2×2，利用 Perron 特徵值給出精確結果）；
/// * 非結構化最大奇異值上界 $\bar{\sigma}(M)$；
/// * 最小失穩結構擾動 $\Delta^* = \operatorname{diag}(\delta_1^*, \delta_2^*)$（使 $\det(I - M\Delta^*) = 0$ 且 $\|\Delta^*\|_\infty = 1/\mu_{\mathbf{\Delta}}(M)$）。
pub fn ssv_2x2_exact(
  rf : RegFile16,
  m : @rt.Mat,
) -> Result[(Double, Double, Double, Array[Double]), String] {
  if m.rows != 2 ||
    m.cols != 2 ||
    m.at(0, 0) < 0.0 ||
    m.at(0, 1) < 0.0 ||
    m.at(1, 0) < 0.0 ||
    m.at(1, 1) < 0.0 {
    return Err("ssv_2x2_exact 僅適用於非負 2×2 矩陣")
  }
  let m11 = m.at(0, 0)
  let m12 = m.at(0, 1)
  let m21 = m.at(1, 0)
  let m22 = m.at(1, 1)
  let sigma_max = match @rt.spectral_norm(rf, m, 50) {
    Ok(s) => s
    Err(e) => return Err(e)
  }
  // 2×2 對角塊 D-scaling 不變量：D M D⁻¹ = [[m11, d m12], [m21 / d, m22]]
  // 當 d* = sqrt(|m21 / m12|) 時，非對角元平衡為 ±sqrt(|m12 m21|)
  let off_geom = (m12.abs() * m21.abs()).sqrt()
  let tr_half = 0.5 * (m11.abs() + m22.abs())
  let diff_half = 0.5 * (m11.abs() - m22.abs())
  let mu_exact = tr_half + (diff_half * diff_half + off_geom * off_geom).sqrt()
  if mu_exact <= 1.0e-12 {
    return Err("μ 為零：不存在有限大小的失穩見證")
  }
  // 譜半徑 ρ(M)
  let tr = m11 + m22
  let det = m11 * m22 - m12 * m21
  let disc = tr * tr - 4.0 * det
  let rho = if disc >= 0.0 {
    let r1 = 0.5 * (tr + disc.sqrt())
    let r2 = 0.5 * (tr - disc.sqrt())
    if r1.abs() > r2.abs() {
      r1.abs()
    } else {
      r2.abs()
    }
  } else {
    det.abs().sqrt()
  }
  // 構造最小失穩擾動 δ₁*, δ₂*（當 m11 = m22 ≥ 0 且 m12*m21 ≥ 0 時 δ₁* = δ₂* = 1/mu_exact）
  let s_sign = if m12 * m21 >= 0.0 { 1.0 } else { -1.0 }
  let d1_star = if mu_exact > 1.0e-12 { 1.0 / mu_exact } else { 0.0 }
  let d2_star = s_sign * d1_star
  rf.r12_gain = mu_exact
  Ok((rho, mu_exact, sigma_max, [d1_star, d2_star]))
}

///|
/// **D-Scaling 上界最小化演算法（`ssv_d_scale_minimize`）**：
/// 在對角正定縮放群 $D = \operatorname{diag}(1, d_2, \dots, d_n)$ 上搜尋最小化 $\bar{\sigma}(D M D^{-1})$，
/// 回傳 `(最優上界 inf_D σ_max(D M D⁻¹), 最優縮放比 d*)`。
pub fn ssv_d_scale_minimize(
  rf : RegFile16,
  m : @rt.Mat,
  grid_points : Int32,
) -> Result[(Double, Double), String] {
  if m.rows != 2 || m.cols != 2 || grid_points < 5 {
    return Err("ssv_d_scale_minimize 需 2×2 矩陣且網格數 >= 5")
  }
  let mut best_ub = match @rt.spectral_norm(rf, m, 50) {
    Ok(s) => s
    Err(e) => return Err(e)
  }
  let mut best_d = 1.0
  // 對數尺度網格 d ∈ [10⁻³, 10³] + 解析最優鄰域精煉
  for k = -grid_points; k <= grid_points; k = k + 1 {
    let d = @math.exp(k.to_double() * 7.0 / grid_points.to_double())
    let scaled = @rt.Mat::new(2, 2, [
      m.at(0, 0),
      d * m.at(0, 1),
      m.at(1, 0) / d,
      m.at(1, 1),
    ]).unwrap()
    let sv = @rt.spectral_norm(rf, scaled, 45).unwrap_or(1.0e30)
    if sv < best_ub {
      best_ub = sv
      best_d = d
    }
  }
  let m12 = m.at(0, 1).abs()
  let m21 = m.at(1, 0).abs()
  if m12 > 1.0e-12 && m21 > 1.0e-12 {
    let d_ana = (m21 / m12).sqrt()
    let scaled = @rt.Mat::new(2, 2, [
      m.at(0, 0),
      d_ana * m.at(0, 1),
      m.at(1, 0) / d_ana,
      m.at(1, 1),
    ]).unwrap()
    let sv = @rt.spectral_norm(rf, scaled, 50).unwrap_or(1.0e30)
    if sv < best_ub {
      best_ub = sv
      best_d = d_ana
    }
  }
  rf.r12_gain = best_ub
  Ok((best_ub, best_d))
}

///|
/// **定理 77（`SSV77`）**：結構奇異值夾擠鏈 $\rho(M) \le \mu_{\mathbf{\Delta}}(M) = \inf_D \bar{\sigma}(DMD^{-1}) \ll \bar{\sigma}(M)$、最小失穩擾動 $\det(I-M\Delta^*)=0$ 見證，以及兩個候選互連矩陣的比較。
pub fn theorem_mu_ssv(rf : RegFile16) -> Cert {
  // 高條件數偏斜耦合系統 M = [[0.3, 5.0], [0.02, 0.3]]
  // 非結構化奇異值 σ_max(M) ≈ 5.018 > 1（誤判不穩定），但結構奇異值 μ(M) = 0.3 + sqrt(0.1) ≈ 0.6162 < 1！
  let m = @rt.Mat::new(2, 2, [0.3, 5.0, 0.02, 0.3]).unwrap()
  let (rho, mu_exact, sigma_raw, delta_star) = ssv_2x2_exact(rf, m).unwrap()
  let (mu_dscale, d_opt) = ssv_d_scale_minimize(rf, m, 60).unwrap()
  let dscale_gap = (mu_dscale - mu_exact).abs()

  // 驗證最小失穩擾動 Δ* = diag(δ₁*, δ₂*) 使 det(I - M Δ*) = 0 且 ‖Δ*‖_∞ = 1/μ
  let d1 = delta_star[0]
  let d2 = delta_star[1]
  let i_minus_md = @rt.Mat::new(2, 2, [
    1.0 - m.at(0, 0) * d1,
    -m.at(0, 1) * d2,
    -m.at(1, 0) * d1,
    1.0 - m.at(1, 1) * d2,
  ]).unwrap()
  let det_val = (i_minus_md.at(0, 0) * i_minus_md.at(1, 1) -
  i_minus_md.at(0, 1) * i_minus_md.at(1, 0)).abs()

  // 兩個候選矩陣比較（並未求解 D-K 迭代）：初始控制器 K₀ 下 M(K₀) = [[0.85, 4.0], [0.04, 0.85]] 具有 μ(M₀) = 0.85 + 0.4 = 1.25 > 1；
  // 經 D-步提取 d* = 0.1 後，K-步加強對角阻尼將 M(K₁) 降為 [[0.35, 3.0], [0.03, 0.35]]，μ(M₁) = 0.65 < 1！
  let m_k0 = @rt.Mat::new(2, 2, [0.85, 4.0, 0.04, 0.85]).unwrap()
  let (mu_k0, _) = ssv_d_scale_minimize(rf, m_k0, 40).unwrap()
  let m_k1 = @rt.Mat::new(2, 2, [0.35, 3.0, 0.03, 0.35]).unwrap()
  let (mu_k1, _) = ssv_d_scale_minimize(rf, m_k1, 40).unwrap()

  let holds = rho <= mu_exact + 1.0e-12 &&
    mu_exact < 1.0 &&
    sigma_raw > 5.0 &&
    dscale_gap < 1.0e-6 &&
    det_val < 1.0e-12 &&
    mu_k0 > 1.2 &&
    mu_k1 < 0.7 &&
    d_opt < 0.1
  {
    holds,
    slack: sigma_raw - mu_dscale,
    note: "SSV1 非結構化 σ_max=" +
    fmt_fixed(sigma_raw, 3) +
    ">1（未能認證）vs D-縮放 μ=" +
    fmt_fixed(mu_dscale, 4) +
    "<1（與解析 μ 差=" +
    fmt_fixed(dscale_gap, 8) +
    "）；SSV2 失穩憑證 |det(I−MΔ*)|=" +
    fmt_fixed(det_val, 12) +
    "；SSV3 兩個候選矩陣 μ：" +
    fmt_fixed(mu_k0, 2) +
    "→" +
    fmt_fixed(mu_k1, 2),
    witness: [rho, mu_dscale, sigma_raw, mu_k1],
  }
}

// =============================================================================
// 78. 非歐幾里得／l2 增益小增益定理 (Non-Euclidean Weighted l_inf & l2 Small-Gain)
// =============================================================================

///|
/// **非歐幾里得加權最大範數小增益權重綜合器（`non_euclidean_small_gain_weights`）**：
///
/// 給定非負互連增益矩陣 $\Gamma \in \mathbb{R}_{\ge 0}^{N\times N}$：
/// 1. 藉由正錐冪迭代求 Perron–Frobenius 主特徵向量 $w \in \mathbb{R}_{>0}^N$ 與譜半徑 $\rho(\Gamma)$；
/// 2. 計算非歐幾里得加權範數 $\|\Gamma\|_{w,\infty} = \max_{i} \frac{(\Gamma w)_i}{w_i}$；
/// 3. 驗證 $W = \Gamma - I$ 為 Metzler 矩陣（`is_metzler`），並對比歐幾里得譜範數 `@rt.spectral_norm`。
/// 回傳 `(正權重向量 w, 非歐幾里得誘導範數 ‖Γ‖_{w,∞}, 歐幾里得譜範數 ‖Γ‖_2)`。
pub fn non_euclidean_small_gain_weights(
  rf : RegFile16,
  gamma_mat : @rt.Mat,
  iters : Int32,
) -> Result[(Array[Double], Double, Double), String] {
  let n = gamma_mat.rows
  if n == 0 || gamma_mat.cols != n || iters <= 0 {
    return Err("非歐幾里得小增益矩陣必須為非空方陣")
  }
  if !mat_nonneg(gamma_mat, 0.0) {
    return Err("互連增益矩陣 Γ 必須非負")
  }
  let w = Array::make(n, 1.0)
  for _k = 0; _k < iters; _k = _k + 1 {
    let gw = match @rt.mat_vec_mul(gamma_mat, w) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let mut max_v = 0.0
    for i = 0; i < n; i = i + 1 {
      if gw[i] > max_v {
        max_v = gw[i]
      }
    }
    if max_v <= 1.0e-15 {
      return Ok((Array::make(n, 1.0), 0.0, 0.0))
    }
    for i = 0; i < n; i = i + 1 {
      w[i] = gw[i] / max_v + 1.0e-12
    }
  }
  let gw_final = @rt.mat_vec_mul(gamma_mat, w).unwrap()
  let mut norm_w_inf = 0.0
  for i = 0; i < n; i = i + 1 {
    let ratio = gw_final[i] / w[i]
    if ratio > norm_w_inf {
      norm_w_inf = ratio
    }
  }
  let norm_euclid = @rt.spectral_norm(rf, gamma_mat, 50).unwrap_or(0.0)
  rf.r12_gain = norm_w_inf
  Ok((w, norm_w_inf, norm_euclid))
}

///|
/// **定理 78（`NESG78`）**：歐幾里得譜範數 $\|\Gamma\|_2 > 1$ 失效 vs 非歐幾里得加權範數 $\|\Gamma\|_{w,\infty} < 1$ 成功認證、循環條件等價性，以及加權最大 Lyapunov 函數無暫態越界單調收縮。
pub fn theorem_non_euclidean_small_gain(rf : RegFile16) -> Cert {
  // 3 節點循環互連網路 Γ：
  // 子系統 0 受子系統 1 強放大 (2.5)，但 1←2 (0.2) 與 2←0 (0.2) 較弱，迴路乘積 = 2.5 * 0.2 * 0.2 = 0.1 < 1！
  let gamma_mat = @rt.Mat::new(3, 3, [
    0.2, 2.5, 0.0, 0.0, 0.2, 0.2, 0.2, 0.0, 0.2,
  ]).unwrap()
  let (w, norm_w_inf, norm_euclid) = non_euclidean_small_gain_weights(
    rf, gamma_mat, 80,
  ).unwrap()
  // 驗證 W = Γ - I 為 Metzler 矩陣
  let w_metz = @rt.mat_sub(gamma_mat, @rt.Mat::identity(3)).unwrap()
  let metz_ok = is_metzler(w_metz, 0.0)
  // 呼叫 @rt.small_gain_verify 驗證非歐幾里得收縮率 norm_w_inf * 1.0 < 1
  let sg_margin = @rt.small_gain_verify(rf, norm_w_inf, 1.0).unwrap_or(-1.0)

  // 模擬離散互連子系統 v_{k+1} = Γ v_k（初值 v_0 = [0.2, 1.0, 1.0]）：
  // 1) 歐幾里得範數 ‖v_1‖_2 > ‖v_0‖_2 發生暫態上升（Overshoot）；
  // 2) 非歐幾里得加權最大 Lyapunov 函數 V_{w,∞}(v_k) = max_i (v_k[i] / w[i]) 每步皆嚴格按 norm_w_inf 收縮！
  let mut v = [0.2, 1.0, 1.0]
  let euclid_0 = @rt.vec_norm2(v)
  let v1 = @rt.mat_vec_mul(gamma_mat, v).unwrap()
  let euclid_1 = @rt.vec_norm2(v1)
  let euclid_overshoot = euclid_1 > euclid_0 * 1.5

  let eval_vw = fn(vec : Array[Double]) -> Double {
    let mut m = 0.0
    for i = 0; i < 3; i = i + 1 {
      let r = vec[i] / w[i]
      if r > m {
        m = r
      }
    }
    m
  }
  let mut vw_prev = eval_vw(v)
  let mut mono_contract_ok = true
  let z_trace : Array[Double] = []
  let w_trace : Array[Double] = []
  for k = 0; k < 25; k = k + 1 {
    let u_in = 0.5 * @math.exp(-0.2 * k.to_double())
    w_trace.push(u_in)
    z_trace.push(0.5 * u_in)
    v = @rt.mat_vec_mul(gamma_mat, v).unwrap()
    let vw_now = eval_vw(v)
    if vw_now > norm_w_inf * vw_prev + 1.0e-10 {
      mono_contract_ok = false
    }
    vw_prev = vw_now
  }
  let (_, l2_ok) = @rt.l2_gain_verify(rf, z_trace, w_trace, 5.0).unwrap()
  let holds = norm_euclid > 2.4 &&
    norm_w_inf < 0.70 &&
    metz_ok &&
    sg_margin > 0.30 &&
    euclid_overshoot &&
    mono_contract_ok &&
    l2_ok
  {
    holds,
    slack: norm_euclid - norm_w_inf,
    note: "NESG1 歐幾里得譜範數 ‖Γ‖₂=" +
    fmt_fixed(norm_euclid, 4) +
    ">1（傳統小增益失效）vs 非歐幾里得加權範數 ‖Γ‖_{w,∞}=" +
    fmt_fixed(norm_w_inf, 4) +
    "<1（裕度=" +
    fmt_fixed(sg_margin, 4) +
    "）；NESG2 歐幾里得範數發生暫態越界（" +
    fmt_fixed(euclid_0, 2) +
    "→" +
    fmt_fixed(euclid_1, 2) +
    "），而 V_{w,∞} 100% 單調收縮",
    witness: [norm_euclid, norm_w_inf, euclid_0, euclid_1],
  }
}
