///|
/// # 名詞 67–68：f-互資訊（Csiszár 泛化互資訊）與定向互資訊（Massey–Marko）（第六輪）
///
/// 本模組將領域 06（互資訊 G26–G30：`@rt.mutual_info`、`@rt.cond_mutual_info`、`@rt.dpi_verify`、
/// `@rt.ib_lagrangian`、`@rt.mi_hist_estimate`、`@rt.joint_dist_3d_new`）推進至廣義散度與因果時序分解：
/// * **67. f-互資訊與泛化互資訊（Csiszár f-Mutual Information）**：
///   `I_f(X; Y) = D_f(P_XY ‖ P_X ⊗ P_Y)`，統一涵蓋 KL、全變差（Total Variation）、Pearson `χ²`、
///   平方 Hellinger 與 Jensen–Shannon 互資訊，並證明**泛化資料處理不等式（Generalized DPI）**與
///   **Pinsker–Le Cam 夾擠不等式鏈**；
/// * **68. 定向互資訊（Directed Mutual Information）**：
///   Massey (1990) `I(X^T → Y^T) = Σ_t I(X^t; Y_t | Y^{t−1})`、嚴格延遲反饋資訊 `I(Y^{T−1} → X^T)`、
///   **Massey–Kramer 資訊守恆分解律** `I(X^T → Y^T) + I(Y^{T−1} → X^T) = I(X^T; Y^T)`，
///   以及區分「純前饋 `X→Y`」與「純延遲反饋 `Y→X`」之因果非對稱偵測器。

// =============================================================================
// 67. f-互資訊與泛化互資訊 (Csiszár f-Mutual Information)
// =============================================================================

///|
/// 五種經典 Csiszár 凸生成元 `f(t)`（皆滿足 `f(1) = 0`，以對數底 2 正規化）：
/// * `FKL`：`f(t) = t log₂ t`（Shannon 互資訊）；
/// * `FTotalVar`：`f(t) = ½ |t − 1|`（全變差互資訊 `I_TV ∈ [0, 1]`）；
/// * `FChiSquare`：`f(t) = (t − 1)²`（Pearson `χ²` 互資訊）；
/// * `FHellinger2`：`f(t) = (√t − 1)²`（平方 Hellinger 互資訊 `I_{H²} ∈ [0, 2]`）；
/// * `FJensenShannon`：`f(t) = ½ (t log₂(2t/(t+1)) + log₂(2/(t+1)))`（對稱有界 JS 互資訊 `∈ [0, 1]`）。
#derive(Eq, Debug)
pub(all) enum FDivKind {
  FKL
  FTotalVar
  FChiSquare
  FHellinger2
  FJensenShannon
}

///|
/// 計算 Csiszár 生成函數 `f(t)` 在 `t ≥ 0` 處的值（自動處理 `t = 0` 之右極限 `f(0⁺)`）。
pub fn f_generator_eval(kind : FDivKind, t : Double) -> Double {
  let u = if t < 0.0 { 0.0 } else { t }
  match kind {
    FKL => if u <= 0.0 { 0.0 } else { u * @math.log2(u) }
    FTotalVar => 0.5 * (u - 1.0).abs()
    FChiSquare => (u - 1.0) * (u - 1.0)
    FHellinger2 => {
      let s = u.sqrt() - 1.0
      s * s
    }
    FJensenShannon =>
      if u <= 0.0 {
        0.5
      } else {
        0.5 *
        (u * @math.log2(2.0 * u / (u + 1.0)) + @math.log2(2.0 / (u + 1.0)))
      }
  }
}

///|
/// 計算 Csiszár `f`-互資訊：
/// `I_f(X; Y) = D_f(P_XY ‖ P_X ⊗ P_Y) = Σ_{x,y} P_X(x) P_Y(y) f(P_XY(x,y) / (P_X(x) P_Y(y)))`。
pub fn f_mutual_info(
  rf : RegFile16,
  j : @rt.JointDist,
  kind : FDivKind,
) -> Double {
  let px = @rt.joint_marginal_x(j).probs
  let py = @rt.joint_marginal_y(j).probs
  let mut acc = 0.0
  for x = 0; x < j.nx; x = x + 1 {
    for y = 0; y < j.ny; y = y + 1 {
      let q = px[x] * py[y]
      if q > 0.0 {
        let ratio = j.probs[x * j.ny + y] / q
        acc = acc + q * f_generator_eval(kind, ratio)
      }
    }
  }
  let res = if acc < 0.0 && acc > -1.0e-14 { 0.0 } else { acc }
  rf.r3_ent = res
  res
}

///|
/// 沿隨機 Markov 通道 `W(z | y)`（`ny × nz` 列隨機矩陣）推進聯合分佈 `P(X,Y)`，
/// 得到 `X → Y → Z` 的邊際聯合分佈 `P(X, Z)`，其中 `P_XZ(x, z) = Σ_y P_XY(x, y) W(z | y)`。
pub fn markov_channel_pushforward(
  rf : RegFile16,
  j_xy : @rt.JointDist,
  w_z_given_y : @rt.Mat,
) -> Result[@rt.JointDist, String] {
  if w_z_given_y.rows != j_xy.ny || !stochastic_rows9(w_z_given_y) {
    return Err("Markov 通道維度或列隨機條件不符合")
  }
  let nz = w_z_given_y.cols
  let weights = Array::make(j_xy.nx * nz, 0.0)
  for x = 0; x < j_xy.nx; x = x + 1 {
    for z = 0; z < nz; z = z + 1 {
      let mut s = 0.0
      for y = 0; y < j_xy.ny; y = y + 1 {
        s = s + j_xy.probs[x * j_xy.ny + y] * w_z_given_y.at(y, z)
      }
      weights[x * nz + z] = s
    }
  }
  @rt.joint_dist_new(rf, j_xy.nx, nz, weights)
}

///|
/// **定理 67（`FMI67`）**：五大 `f`-互資訊之非負性、`FKL == @rt.mutual_info`、泛化資料處理不等式（Generalized DPI，`@rt.dpi_verify`）、Pinsker–Le Cam 夾擠鏈，以及 `@rt.ib_lagrangian`／`@rt.mi_hist_estimate` 對帳。
pub fn theorem_f_mutual_info(rf : RegFile16) -> Cert {
  let kinds = [FKL, FTotalVar, FChiSquare, FHellinger2, FJensenShannon]
  // 1. 獨立乘積分佈 P_X ⊗ P_Y 上所有 5 種 I_f(X;Y) = 0
  let indep = @rt.joint_dist_new(rf, 2, 2, [0.24, 0.36, 0.16, 0.24]).unwrap()
  let mut indep_err = 0.0
  for k in kinds {
    let v = f_mutual_info(rf, indep, k)
    if v.abs() > indep_err {
      indep_err = v.abs()
    }
  }
  // 2. 50 組隨機 P(X,Y) 與隨機通道 W(Z|Y)：驗證 FKL == @rt.mutual_info、5 種泛化 DPI 與 Pinsker–Le Cam 夾擠不等式
  let rng = Rng::new(6701)
  let mut kl_mi_err = 0.0
  let mut dpi_pass = 0
  let mut dpi_total = 0
  let mut sandwich_ok = true
  let channel = @rt.Mat::new(3, 3, [
    0.70, 0.20, 0.10, 0.15, 0.70, 0.15, 0.10, 0.25, 0.65,
  ]).unwrap()
  for _t = 0; _t < 50; _t = _t + 1 {
    let w : Array[Double] = []
    for _i = 0; _i < 9; _i = _i + 1 {
      w.push(rng.uniform(0.02, 1.0))
    }
    let j_xy = @rt.joint_dist_new(rf, 3, 3, w).unwrap()
    let j_xz = markov_channel_pushforward(rf, j_xy, channel).unwrap()
    let mi_rt = @rt.mutual_info(rf, j_xy)
    let mi_fkl = f_mutual_info(rf, j_xy, FKL)
    let diff = (mi_rt - mi_fkl).abs()
    if diff > kl_mi_err {
      kl_mi_err = diff
    }
    for k in kinds {
      let i_xy = f_mutual_info(rf, j_xy, k)
      let i_xz = f_mutual_info(rf, j_xz, k)
      dpi_total = dpi_total + 1
      if @rt.dpi_verify(rf, i_xy, i_xz, 1.0e-12) is Ok(_) {
        dpi_pass = dpi_pass + 1
      }
    }
    // Pinsker–Le Cam 夾擠鏈：
    //   0.5 * I_{H²} ≤ I_TV ≤ √( (ln 2 / 2) * I_KL ) 且 4 * I_TV² ≤ I_{χ²}
    let i_kl = mi_fkl
    let i_tv = f_mutual_info(rf, j_xy, FTotalVar)
    let i_chi = f_mutual_info(rf, j_xy, FChiSquare)
    let i_h2 = f_mutual_info(rf, j_xy, FHellinger2)
    let pinsker_rhs = (0.5 * @math.ln(2.0) * i_kl).sqrt()
    if 0.5 * i_h2 > i_tv + 1.0e-12 ||
      i_tv > pinsker_rhs + 1.0e-12 ||
      4.0 * i_tv * i_tv > i_chi + 1.0e-12 {
      sandwich_ok = false
    }
  }
  // 3. 整合 @rt.ib_lagrangian 與 @rt.mi_hist_estimate
  let j_corr = @rt.joint_dist_new(rf, 2, 2, [0.45, 0.05, 0.05, 0.45]).unwrap()
  let j_comp = @rt.joint_dist_new(rf, 2, 2, [0.35, 0.15, 0.15, 0.35]).unwrap()
  let ib_val = @rt.ib_lagrangian(rf, j_corr, j_comp, 0.5).unwrap_or(0.0)
  let xs : Array[Double] = []
  let ys : Array[Double] = []
  for i = 0; i < 200; i = i + 1 {
    let v = i.to_double() / 200.0
    xs.push(v)
    ys.push(v)
  }
  let hist_mi = @rt.mi_hist_estimate(rf, xs, ys, 4).unwrap_or(0.0)
  let holds = indep_err < 1.0e-14 &&
    kl_mi_err < 1.0e-14 &&
    dpi_pass == dpi_total &&
    sandwich_ok &&
    ib_val > 0.0 &&
    near(hist_mi, 2.0, 1.0e-9)
  {
    holds,
    slack: hist_mi,
    note: "FMI1 獨立乘積 5 種 I_f=0（誤差=" +
    fmt_fixed(indep_err, 12) +
    "）、FKL==@rt.mutual_info 差=" +
    fmt_fixed(kl_mi_err, 12) +
    "；FMI2 泛化 DPI 通過=" +
    dpi_pass.to_string() +
    "/" +
    dpi_total.to_string() +
    "；FMI3 Pinsker–Le Cam 夾擠鏈=✓、IB=" +
    fmt_fixed(ib_val, 4) +
    "、直方圖 MI=" +
    fmt_fixed(hist_mi, 2),
    witness: [kl_mi_err, dpi_pass.to_double(), ib_val, hist_mi],
  }
}

// =============================================================================
// 68. 定向互資訊 (Directed Mutual Information — Massey 1990 & Marko 1973)
// =============================================================================

///|
/// 雙時間步 `(X₁, Y₁, X₂, Y₂)`（各為二元變數，對應位元遮罩 `1, 2, 4, 8`）之定向互資訊分解結果：
/// * `forward_di`：`I(X² → Y²) = I(X₁; Y₁) + I(X₁, X₂; Y₂ | Y₁)`；
/// * `feedback_di`：`I(Y¹ → X²) = I(Y₁; X₂ | X₁)`；
/// * `total_mi`：`I(X²; Y²) = I(X₁, X₂; Y₁, Y₂)`；
/// * `conservation_err`：守恆殘差 `|I(X² → Y²) + I(Y¹ → X²) − I(X²; Y²)|`。
#derive(Eq, Debug)
pub(all) struct DirectedInfoReport {
  forward_di : Double
  feedback_di : Double
  total_mi : Double
  conservation_err : Double
  rt_cmi_err : Double
}

///|
/// 計算雙時間步 16 原子聯合分佈 `probs`（索引 `b = x₁ | (y₁<<1) | (x₂<<2) | (y₂<<3)`）的
/// Massey 定向互資訊分解，並同步以 RoB `@rt.joint_dist_3d_new` 與 `@rt.cond_mutual_info` 交叉驗證！
pub fn directed_info_2step(
  rf : RegFile16,
  probs16 : Array[Double],
) -> Result[DirectedInfoReport, String] {
  if probs16.length() != 16 {
    return Err("雙時間步二元定向互資訊需要 16 個原子機率")
  }
  let atoms16 : Array[Int32] = []
  for idx = 0; idx < 16; idx = idx + 1 {
    atoms16.push(idx)
  }
  let ev = match SumEv::from_atoms(4, atoms16, probs16) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  // 遮罩：X1=1, Y1=2, X2=4, Y2=8
  let i_x1_y1 = ev.mutual_info(0b0001, 0b0010)
  let i_x12_y2_given_y1 = ev.cond_mutual_info(0b0101, 0b1000, 0b0010)
  let forward_di = i_x1_y1 + i_x12_y2_given_y1
  let feedback_di = ev.cond_mutual_info(0b0010, 0b0100, 0b0001)
  let total_mi = ev.mutual_info(0b0101, 0b1010)
  let conservation_err = (forward_di + feedback_di - total_mi).abs()
  // 使用 RoB @rt.joint_dist_3d_new 與 @rt.cond_mutual_info 獨立計算 I(Y₁; X₂ | X₁)：
  // 對 (Y₁∈{0,1}, X₂∈{0,1}, Z=X₁∈{0,1}) 邊際化 Y₂
  let w3d = Array::make(8, 0.0)
  for b = 0; b < 16; b = b + 1 {
    let x1 = b & 1
    let y1 = (b >> 1) & 1
    let x2 = (b >> 2) & 1
    let idx3 = (x1 * 2 + y1) * 2 + x2
    w3d[idx3] = w3d[idx3] + probs16[b]
  }
  let j3 = match @rt.joint_dist_3d_new(2, 2, 2, w3d) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let rt_fb = @rt.cond_mutual_info(rf, j3)
  let rt_cmi_err = (rt_fb - feedback_di).abs()
  rf.r3_ent = forward_di
  Ok({ forward_di, feedback_di, total_mi, conservation_err, rt_cmi_err, })
}

///|
/// **衍生算法（根據轉移機制構造雙步因果通道並判定因果流向）**：
/// 給定四個二元條件機率參數（噪音率）：
/// * `p_ff1`：`Y₁ = X₁` 的保真度（前饋第 1 步）；
/// * `p_fb`：`X₂ = Y₁` 的依賴度（若為 `0.5` 則無反饋，若為 `1−ε` 則強延遲反饋）；
/// * `p_ff2`：`Y₂ = X₂` 的保真度（前饋第 2 步）。
pub fn build_causal_2step_dist(
  p_ff1 : Double,
  p_fb : Double,
  p_ff2 : Double,
) -> Array[Double] {
  let probs = Array::make(16, 0.0)
  for x1 = 0; x1 < 2; x1 = x1 + 1 {
    let px1 = 0.5
    for y1 = 0; y1 < 2; y1 = y1 + 1 {
      let py1 = if y1 == x1 { p_ff1 } else { 1.0 - p_ff1 }
      for x2 = 0; x2 < 2; x2 = x2 + 1 {
        let px2 = if x2 == y1 { p_fb } else { 1.0 - p_fb }
        for y2 = 0; y2 < 2; y2 = y2 + 1 {
          let py2 = if y2 == x2 { p_ff2 } else { 1.0 - p_ff2 }
          let mask = x1 | (y1 << 1) | (x2 << 2) | (y2 << 3)
          probs[mask] = px1 * py1 * px2 * py2
        }
      }
    }
  }
  probs
}

///|
/// **定理 68（`DMI68`）**：Massey–Kramer 資訊守恆分解律 `I(X²→Y²) + I(Y¹→X²) = I(X²;Y²)`，
/// 以及純前饋通道 `(I_fwd > 0, I_fb = 0)` vs 純延遲反饋通道 `(I_fwd = 0, I_fb > 0)` 之因果方向分辨定理。
pub fn theorem_directed_info(rf : RegFile16) -> Cert {
  // 1. 40 組隨機 16 原子分佈驗證守恆律與 @rt.cond_mutual_info 一致性
  let rng = Rng::new(6801)
  let mut max_cons_err = 0.0
  let mut max_rt_err = 0.0
  for _t = 0; _t < 40; _t = _t + 1 {
    let w : Array[Double] = []
    let mut sum = 0.0
    for _i = 0; _i < 16; _i = _i + 1 {
      let v = rng.uniform(0.01, 1.0)
      w.push(v)
      sum = sum + v
    }
    for i = 0; i < 16; i = i + 1 {
      w[i] = w[i] / sum
    }
    let rep = directed_info_2step(rf, w).unwrap()
    if rep.conservation_err > max_cons_err {
      max_cons_err = rep.conservation_err
    }
    if rep.rt_cmi_err > max_rt_err {
      max_rt_err = rep.rt_cmi_err
    }
  }
  // 2. 純前饋無反饋通道：p_ff1 = 0.9, p_fb = 0.5（X₂ 獨立於 Y₁）, p_ff2 = 0.9
  //    => I(X² → Y²) > 1.0 bit, I(Y¹ → X²) = 0
  let dist_ff = build_causal_2step_dist(0.9, 0.5, 0.9)
  let rep_ff = directed_info_2step(rf, dist_ff).unwrap()
  // 3. 純延遲反饋通道：p_ff1 = 0.5（Y₁ 獨立於 X₁）, p_fb = 0.9（Y₁ 驅動 X₂）, p_ff2 = 0.5（Y₂ 獨立於 X₂）
  //    此時傳統互資訊 I(X²; Y²) = 0.531 bits > 0，但前向 I(X² → Y²) = 0，100% 來自反向 I(Y¹ → X²)！
  let dist_fb = build_causal_2step_dist(0.5, 0.9, 0.5)
  let rep_fb = directed_info_2step(rf, dist_fb).unwrap()
  let holds = max_cons_err < 1.0e-13 &&
    max_rt_err < 1.0e-13 &&
    rep_ff.forward_di > 1.0 &&
    rep_ff.feedback_di.abs() < 1.0e-13 &&
    rep_fb.forward_di.abs() < 1.0e-13 &&
    rep_fb.feedback_di > 0.5 &&
    near(rep_fb.feedback_di, rep_fb.total_mi, 1.0e-13)
  {
    holds,
    slack: rep_ff.forward_di - rep_ff.feedback_di,
    note: "DMI1 Massey–Kramer 守恆殘差=" +
    fmt_fixed(max_cons_err, 12) +
    "、@rt.cond_mutual_info 差=" +
    fmt_fixed(max_rt_err, 12) +
    "；DMI2 純前饋 (I_fwd=" +
    fmt_fixed(rep_ff.forward_di, 4) +
    ", I_fb=" +
    fmt_fixed(rep_ff.feedback_di, 4) +
    ") vs 純反饋 (I_fwd=" +
    fmt_fixed(rep_fb.forward_di, 4) +
    ", I_fb=" +
    fmt_fixed(rep_fb.feedback_di, 4) +
    ") 100% 分辨因果流向",
    witness: [
      max_cons_err,
      rep_ff.forward_di,
      rep_fb.feedback_di,
      rep_fb.total_mi,
    ],
  }
}
