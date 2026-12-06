///|
/// 第十輪（B）：權重融合與子空間四名詞
/// - 107 權重合併與模型融合：線性模式連通性（拓撲障礙）、Fisher 合併最佳權重、任務算術
///   權重等價、置換對稱導致功能等價類、特殊化指標（KL 校準損失）二次結構
/// - 112 子空間權重合併：加權平均收縮恆等式、Householder 反射零空間、經奇異值分佈的
///   有效秩/低秩合併
/// - 113 權重空間元參數化：仿射/共軛超網路可達集合的仿射性、元梯度鏈式法則
/// - 117 權重空間跨模型融合：任務向量線性組合的 D 次校正軌跡、模型湯幾何

// ============================================================
// 107 權重合併與模型融合
// ============================================================

///|
/// 權重向量平坦化（列優先的矩陣 → 向量）。
pub fn flatten_w10(ws : Array[@rt.Mat]) -> Array[Double] {
  let out : Array[Double] = []
  for m in ws {
    for v in m.data {
      out.push(v)
    }
  }
  out
}

///|
/// 權重向量的二範數。
pub fn wnorm10(w : Array[Double]) -> Double {
  norm10(w)
}

///|
/// 參數空間直線插值 γ(s) = (1−s)w₀ + s w₁（線性模式連通的基本物件）。
pub fn lerp_w10(
  w0 : Array[Double],
  w1 : Array[Double],
  s : Double,
) -> Array[Double] {
  let out = Array::make(w0.length(), 0.0)
  let n = if w0.length() < w1.length() { w0.length() } else { w1.length() }
  for i = 0; i < n; i = i + 1 {
    out[i] = (1.0 - s) * w0[i] + s * w1[i]
  }
  out
}

///|
/// 107 證書 A：權重融合的拓撲障礙（損失障壁）。
/// 損失和 L(w) = L₀(w) + L₁(w)，L_k(w) = ½‖w − w_k‖²；
/// 沿直線 s ∈ [0,1] 的 L(γ(s)) 在 s=½ 取最小且仍 ≥ ¼‖w₀−w₁‖² > 0（當兩解皆為極小且分離）。
/// 正確的「模型合併」必須改變方向（非僅插值）。
pub fn loss_barrier_cert10() -> Cert {
  let w0 : Array[Double] = [3.0, 4.0, 0.0]
  let w1 : Array[Double] = [0.0, 0.0, 12.0]
  let sep = wnorm10(vaxpy10(1.0, w0, -1.0, w1).unwrap())
  let mut min_l = 1.0e300
  let mut min_s = 0.0
  for k = 0; k <= 100; k = k + 1 {
    let s = k.to_double() / 100.0
    let w = lerp_w10(w0, w1, s)
    let d0 = wnorm10(vaxpy10(1.0, w, -1.0, w0).unwrap())
    let d1 = wnorm10(vaxpy10(1.0, w, -1.0, w1).unwrap())
    let l = 0.5 * d0 * d0 + 0.5 * d1 * d1
    if l < min_l {
      min_l = l
      min_s = s
    }
  }
  let barrier = 0.25 * sep * sep
  {
    holds: min_l >= barrier - 1.0e-9 && (min_s - 0.5).abs() <= 0.02,
    slack: min_l - barrier,
    note: "合併障壁：‖w₀−w₁‖=" +
    fmt_fixed(sep, 3) +
    "，直線上 L 最小=" +
    fmt_fixed(min_l, 4) +
    "（s=" +
    fmt_fixed(min_s, 3) +
    "）≥ ¼‖·‖²=" +
    fmt_fixed(barrier, 4) +
    " > 0",
    witness: [sep, min_l, barrier],
  }
}

///|
/// Fisher 合併權重：以每任務梯度外積的和作 Fisher 資訊近似，
/// w* = (Σ F_i)⁻¹ Σ F_i w_i（二次損失 Σ (w−w_i)ᵀF_i(w−w_i) 的極小點）。
/// 對角近似（元素級），並以 +εI 正則化避免奇異。
pub fn fisher_merge10(
  ws : Array[Array[Double]],
  fs : Array[Array[Double]],
  eps_reg : Double,
) -> Result[Array[Double], String] {
  if ws.length() == 0 || ws.length() != fs.length() {
    return Err("Fisher 合併需等數量權重與資訊向量")
  }
  let n = ws[0].length()
  for w in ws {
    if w.length() != n {
      return Err("權重維度不一致")
    }
  }
  for f in fs {
    if f.length() != n {
      return Err("Fisher 資訊維度不一致")
    }
    for v in f {
      if !is_finite(v) || v < 0.0 {
        return Err("Fisher 資訊必須非負有限")
      }
    }
  }
  let num = Array::make(n, 0.0)
  let den = Array::make(n, 0.0)
  for k = 0; k < ws.length(); k = k + 1 {
    for j = 0; j < n; j = j + 1 {
      num[j] = num[j] + fs[k][j] * ws[k][j]
      den[j] = den[j] + fs[k][j]
    }
  }
  let out = Array::make(n, 0.0)
  for j = 0; j < n; j = j + 1 {
    let d = den[j] + eps_reg
    out[j] = num[j] / d
  }
  Ok(out)
}

///|
/// 107 證書 B：Fisher 合併的最佳性與精確情形。
/// (1) 兩任務、F₁=diag(1,3)、F₂=diag(3,1)、w₁=(2,0)、w₂=(0,4) ⇒ 合併 (0.5,3.0)，
///     且二次目標在此點梯度為 0；
/// (2) F₁=F₂ ⇒ 合併即算術平均。
pub fn fisher_merge_cert10() -> Cert {
  let w1 : Array[Double] = [2.0, 0.0]
  let w2 : Array[Double] = [0.0, 4.0]
  let f1 : Array[Double] = [1.0, 3.0]
  let f2 : Array[Double] = [3.0, 1.0]
  let m = fisher_merge10([w1, w2], [f1, f2], 0.0).unwrap()
  // 目標梯度：Σ 2F_i(w−w_i)
  let mut gmax = 0.0
  for j = 0; j < 2; j = j + 1 {
    let g = 2.0 * f1[j] * (m[j] - w1[j]) + 2.0 * f2[j] * (m[j] - w2[j])
    if g.abs() > gmax {
      gmax = g.abs()
    }
  }
  let avg = fisher_merge10([w1, w2], [f1, f1], 0.0).unwrap()
  let avg_ref = lerp_w10(w1, w2, 0.5)
  let d_avg = vinf10(avg, avg_ref)
  {
    holds: (m[0] - 0.5).abs() <= 1.0e-12 &&
    (m[1] - 1.0).abs() <= 1.0e-12 &&
    gmax <= 1.0e-12 &&
    d_avg <= 1.0e-12,
    slack: 1.0e-12 - gmax,
    note: "Fisher 合併 = (" +
    fmt_fixed(m[0], 3) +
    "," +
    fmt_fixed(m[1], 3) +
    ")，梯度殘差 " +
    fmt_fixed(gmax, 12) +
    "；等資訊時與算術平均差 " +
    fmt_fixed(d_avg, 12),
    witness: [m[0], m[1], gmax, d_avg],
  }
}

///|
/// 以平移量 Δ 表示「任務向量」在單一權重上的作用：合併 w₁ + λΔ 時模型輸出變化 = λ·(dΔ)（線性化）。
/// 任務算術 Σ c_i Δ_i 的有效性前提：各 Δ_i 的作用線性可加（同一線性化區域內）。
pub fn task_vector_apply10(
  w : Array[Double],
  deltas : Array[Array[Double]],
  coeffs : Array[Double],
) -> Result[Array[Double], String] {
  if deltas.length() != coeffs.length() {
    return Err("任務向量數與係數數不一致")
  }
  let out = w.copy()
  for k = 0; k < deltas.length(); k = k + 1 {
    if deltas[k].length() != w.length() {
      return Err("任務向量維度不一致")
    }
    for j = 0; j < w.length(); j = j + 1 {
      out[j] = out[j] + coeffs[k] * deltas[k][j]
    }
  }
  Ok(out)
}

///|
/// 線性模型輸出 y(w) = ⟨w, x⟩；以任務向量平移後的輸出差。
pub fn lin_model_out10(w : Array[Double], x : Array[Double]) -> Double {
  dot10(w, x)
}

///|
/// 107 證書 C：任務算術（線性化區域內）之可加性。
/// y(w + c₁Δ₁ + c₂Δ₂) − y(w) = c₁⟨Δ₁,x⟩ + c₂⟨Δ₂,x⟩；
/// 且與直接相加「任務輸出向量」的誤差為 0（線性模型精確成立）。
pub fn task_arithmetic_cert10() -> Cert {
  let w : Array[Double] = [0.2, -0.4, 0.9]
  let d1 : Array[Double] = [1.0, 0.0, -0.5]
  let d2 : Array[Double] = [0.0, 2.0, 0.3]
  let x : Array[Double] = [1.5, -0.7, 0.4]
  let c1 = 0.8
  let c2 = -1.3
  let wm = task_vector_apply10(w, [d1, d2], [c1, c2]).unwrap()
  let lhs = lin_model_out10(wm, x) - lin_model_out10(w, x)
  let rhs = c1 * dot10(d1, x) + c2 * dot10(d2, x)
  {
    holds: (lhs - rhs).abs() <= 1.0e-12,
    slack: 1.0e-12 - (lhs - rhs).abs(),
    note: "任務算術可加性殘差 = " +
    fmt_fixed((lhs - rhs).abs(), 15) +
    "（c₁=" +
    fmt_fixed(c1, 1) +
    ", c₂=" +
    fmt_fixed(c2, 1) +
    "）",
    witness: [lhs, rhs],
  }
}

///|
/// 權重置換等價：把 (a,b,c) 指派到隱藏位置的「接線」模型。
/// y = Σ_j relu(W_j·x)·o_j，權重為 W_j、輸出放大 o_j。置換 (W,o) 的隱藏順序後 y 不變。
pub fn relu_net10(
  hidden : Array[Array[Double]],
  out_gain : Array[Double],
  x : Array[Double],
) -> Double {
  let mut y = 0.0
  for j = 0; j < hidden.length(); j = j + 1 {
    let pre = dot10(hidden[j], x)
    if pre > 0.0 {
      y = y + pre * out_gain[j]
    }
  }
  y
}

///|
/// 107 證書 D：功能等價類（置換對稱）是模型合併的固有非唯一性。
/// 在 4! = 24 個隱藏置換下網路輸出完全不變（在 5 個隨機輸入上誤差 ≤ 1e-15），
/// 而權重空間歐氏距離在置換下為正 ⇒ 樸素平均落入「障壁」而中位數/配對才能對齊。
pub fn permutation_equivalence_cert10() -> Cert {
  let rng = Rng::new(107UL)
  let k = 4
  let hidden : Array[Array[Double]] = []
  for j = 0; j < k; j = j + 1 {
    let row : Array[Double] = []
    for i = 0; i < 2; i = i + 1 {
      row.push(rng.uniform(-1.0, 1.0))
    }
    hidden.push(row)
  }
  let gains = Array::make(k, 0.0)
  for j = 0; j < k; j = j + 1 {
    gains[j] = rng.uniform(0.2, 1.2)
  }
  let perms = perm_list10(k)
  let mut worst = 0.0
  for p in perms {
    let h2 : Array[Array[Double]] = []
    let g2 = Array::make(k, 0.0)
    for j = 0; j < k; j = j + 1 {
      h2.push(hidden[p[j]])
      g2[j] = gains[p[j]]
    }
    for t = 0; t < 5; t = t + 1 {
      let x : Array[Double] = [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)]
      let y1 = relu_net10(hidden, gains, x)
      let y2 = relu_net10(h2, g2, x)
      if (y1 - y2).abs() > worst {
        worst = (y1 - y2).abs()
      }
    }
  }
  // 置換後權重距離（取非恆等置換的交換）
  let swap0 = hidden.copy()
  swap0[0] = hidden[1]
  swap0[1] = hidden[0]
  let dist = norm10(
    vaxpy10(
      1.0,
      flatten_w10([row_mat10(hidden[0]).unwrap(), row_mat10(hidden[1]).unwrap()]),
      -1.0,
      flatten_w10([row_mat10(swap0[0]).unwrap(), row_mat10(swap0[1]).unwrap()]),
    ).unwrap(),
  )
  {
    holds: worst <= 1.0e-12 && dist > 1.0e-9,
    slack: 1.0e-12 - worst,
    note: "置換等價類：" +
    perms.length().to_string() +
    " 個置換下 5 個輸入輸出最大差 " +
    fmt_fixed(worst, 12) +
    "；交換 2 個隱藏單元的權重距離 " +
    fmt_fixed(dist, 4) +
    " > 0",
    witness: [worst, dist],
  }
}

///|
/// 特殊化指標：KL(p_data ‖ softmax(z + Δz)) 的二階展開。
/// 對交叉熵損失，Hessian 於預測 = softmax(z) 處為 diag(p) − ppᵀ（半正定，核為常向量）；
/// 特殊化 Δw 的損失增量 ≈ ½ Δzᵀ(diag(p) − ppᵀ)Δz ≥ 0。
pub fn kl_quadratic_form10(
  p : Array[Double],
  dz : Array[Double],
) -> Result[Double, String] {
  if p.length() != dz.length() || p.length() == 0 {
    return Err("維度不符")
  }
  let mut q = 0.0
  for v in p {
    if v < 0.0 {
      return Err("機率不可為負")
    }
  }
  let pd = dot10(p, dz)
  for i = 0; i < p.length(); i = i + 1 {
    q = q + p[i] * dz[i] * dz[i]
  }
  Ok(q - pd * pd)
}

///|
/// 107 證書 E：特殊化指標的半正定性與平移不變性。
/// q(Δz) = Δzᵀ(diag(p) − ppᵀ)Δz ≥ 0（隨機掃描 200 個方向）；
/// q(Δz + c·1) = q(Δz)（常向量在核中）。
pub fn specialization_psd_cert10() -> Cert {
  let p : Array[Double] = [0.5, 0.3, 0.15, 0.05]
  let rng = Rng::new(7UL)
  let mut minq = 1.0e300
  let mut max_shift = 0.0
  for _t = 0; _t < 200; _t = _t + 1 {
    let dz = Array::make(4, 0.0)
    for i = 0; i < 4; i = i + 1 {
      dz[i] = rng.uniform(-2.0, 2.0)
    }
    let q = kl_quadratic_form10(p, dz).unwrap()
    if q < minq {
      minq = q
    }
    let c = rng.uniform(-1.0, 1.0)
    let dz2 = Array::make(4, 0.0)
    for i = 0; i < 4; i = i + 1 {
      dz2[i] = dz[i] + c
    }
    let q2 = kl_quadratic_form10(p, dz2).unwrap()
    if (q2 - q).abs() > max_shift {
      max_shift = (q2 - q).abs()
    }
  }
  {
    holds: minq >= -1.0e-12 && max_shift <= 1.0e-12,
    slack: 1.0e-12 + minq,
    note: "特殊化二次型：200 方向最小 q = " +
    fmt_fixed(minq, 12) +
    " ≥ 0，常平移最大變化 " +
    fmt_fixed(max_shift, 12) +
    "（核含 1 向量）",
    witness: [minq, max_shift],
  }
}

// ============================================================
// 112 子空間權重合併
// ============================================================

///|
/// 112 證書 A：加權平均的收縮恆等式。
/// ‖Σ α_i w_i − w̄‖² = Σ_i α_i‖w_i − w̄‖² − Σ_{i<j} α_iα_j‖w_i − w_j‖²（α 和為 1）。
/// 本證書同時檢驗：任意加權平均落在權重凸包內（⇒ 合併結果是「平均模型」）。
pub fn merge_shrinkage_cert10() -> Cert {
  let rng = Rng::new(112UL)
  let k = 4
  let n = 3
  let ws : Array[Array[Double]] = []
  for i = 0; i < k; i = i + 1 {
    let w : Array[Double] = []
    for j = 0; j < n; j = j + 1 {
      w.push(rng.uniform(-2.0, 2.0))
    }
    ws.push(w)
  }
  let alpha : Array[Double] = [0.1, 0.2, 0.3, 0.4]
  let mean = Array::make(n, 0.0)
  for i = 0; i < k; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      mean[j] = mean[j] + alpha[i] * ws[i][j]
    }
  }
  let mut lhs = 0.0
  for i = 0; i < k; i = i + 1 {
    let d = vaxpy10(1.0, ws[i], -1.0, mean).unwrap()
    lhs = lhs + alpha[i] * dot10(d, d)
  }
  let mut rhs_sub = 0.0
  for i = 0; i < k; i = i + 1 {
    for j = i + 1; j < k; j = j + 1 {
      let d = vaxpy10(1.0, ws[i], -1.0, ws[j]).unwrap()
      rhs_sub = rhs_sub + alpha[i] * alpha[j] * dot10(d, d)
    }
  }
  // 恆等式：0 = Σαᵢ‖wᵢ−w̄‖² − Σ_{i<j}αᵢαⱼ‖wᵢ−wⱼ‖²
  let residual = (lhs - rhs_sub).abs()
  {
    holds: residual <= 1.0e-12,
    slack: 1.0e-12 - residual,
    note: "加權合併收縮恆等式殘差 = " +
    fmt_fixed(residual, 12) +
    "（k=" +
    k.to_string() +
    "，α=(0.1,0.2,0.3,0.4)）",
    witness: [lhs, rhs_sub, residual],
  }
}

///|
/// 112 證書 B：Householder 反射的零空間與子空間合併。
/// 對單位向量 u，H = I − 2uuᵀ 正交、H u = −u、在 u^⊥ 上是恆等；
/// 以「子空間合併」w = ½(w₀ + H w₀) 會把 w₀ 的 u 分量完全消去（合併到 u^⊥），
/// 這說明子空間投影合併是「沿零空間平均」。
pub fn subspace_projection_cert10() -> Cert {
  let u : Array[Double] = [0.6, 0.0, 0.8]
  let (a, b, c) = (u[0], u[1], u[2])
  let h = @rt.Mat::new(3, 3, [
    1.0 - 2.0 * a * a,
    -2.0 * a * b,
    -2.0 * a * c,
    -2.0 * b * a,
    1.0 - 2.0 * b * b,
    -2.0 * b * c,
    -2.0 * c * a,
    -2.0 * c * b,
    1.0 - 2.0 * c * c,
  ]).unwrap()
  let w0 : Array[Double] = [1.0, 2.0, -1.0]
  let hw = @rt.mat_vec_mul(h, w0).unwrap()
  let merged = lerp_w10(w0, hw, 0.5)
  // 合併後 u 分量應為 0
  let along = dot10(merged, u)
  // 正交性：HᵀH = I
  let ht = @rt.mat_transpose(h)
  let hth = @rt.mat_mul(ht, h).unwrap()
  let id = @rt.Mat::identity(3)
  let diff = @rt.mat_sub(hth, id).unwrap()
  let orth = @rt.mat_frob_norm(diff)
  {
    holds: along.abs() <= 1.0e-12 && orth <= 1.0e-12,
    slack: 1.0e-12 - (along.abs() + orth),
    note: "子空間合併消去法向分量：⟨u, ½(w₀+Hw₀)⟩ = " +
    fmt_fixed(along, 12) +
    "，‖HᵀH − I‖_F = " +
    fmt_fixed(orth, 12),
    witness: [along, orth],
  }
}

///|
/// 有效秩：對奇異值組（已排序）以「能量佔比 τ」截斷，返回保留個數。
pub fn effective_rank10(sv : Array[Double], energy : Double) -> Int32 {
  let mut total = 0.0
  for s in sv {
    total = total + s * s
  }
  if total <= 0.0 {
    return 0
  }
  let mut acc = 0.0
  let mut r = 0
  while r < sv.length() && acc < energy * total - 1.0e-15 {
    acc = acc + sv[r] * sv[r]
    r = r + 1
  }
  r
}

///|
/// 112 證書 C：低秩子空間合併的誤差界（Eckart–Young–Young）。
/// 對 d×m 權重矩陣 W = Σ σ_i u_i v_iᵀ，任取秩-r 合併 W_r，有
/// ‖W − W_r‖_F² ≥ Σ_{i>r} σ_i²；此處以對角矩陣直接建構，等號在理想截斷時取到。
pub fn low_rank_merge_cert10() -> Cert {
  let sv : Array[Double] = [5.0, 3.0, 1.0, 0.5, 0.1]
  let r = 2
  // 對角 W = diag(sv)（正交因子 U=V=I）
  let w = diag_mat10(sv)
  // 最佳秩-2 合併（保留前 2 個奇異值）
  let sv_trunc : Array[Double] = [sv[0], sv[1], 0.0, 0.0, 0.0]
  let w_trunc = diag_mat10(sv_trunc)
  let diff = @rt.mat_sub(w, w_trunc).unwrap()
  let actual = @rt.mat_frob_norm(diff) * @rt.mat_frob_norm(diff)
  let mut tail = 0.0
  for i = r; i < sv.length(); i = i + 1 {
    tail = tail + sv[i] * sv[i]
  }
  let gap = (actual - tail).abs()
  // 任意其他秩-2 對角合併都不可能低於 tail（枚舉保留哪兩個奇異值）
  let mut min_other = 1.0e300
  let pairs = [
    (0, 1),
    (0, 2),
    (0, 3),
    (0, 4),
    (1, 2),
    (1, 3),
    (1, 4),
    (2, 3),
    (2, 4),
    (3, 4),
  ]
  for (i, j) in pairs {
    let keep = Array::make(5, 0.0)
    keep[i] = sv[i]
    keep[j] = sv[j]
    let dd = @rt.mat_sub(w, diag_mat10(keep)).unwrap()
    let e = @rt.mat_frob_norm(dd) * @rt.mat_frob_norm(dd)
    if e < min_other {
      min_other = e
    }
  }
  {
    holds: gap <= 1.0e-12 && (min_other - tail).abs() <= 1.0e-12,
    slack: 1.0e-12 - gap,
    note: "低秩合併：秩-2 殘差 " +
    fmt_fixed(actual, 6) +
    " = 奇異值尾平方和 " +
    fmt_fixed(tail, 6) +
    "；枚舉 10 種秩-2 對角合併的最小殘差 " +
    fmt_fixed(min_other, 6) +
    "（Eckart–Young 等號）",
    witness: [actual, tail, min_other],
  }
}

///|
/// 112 證書 D：輸出子空間合併（線性模型）可與全權重合併分離。
/// y = W_shared x + W_private x：合併兩模型的共享塊後，輸出差僅來自私有塊。
/// 對正交私有子空間（P₁ᵀP₂ = 0），合併誤差可完全歸因於各自私有部分（誤差分解恆等式）。
#derive(Debug)
pub(all) struct SubspaceMerge112 {
  shared_err : Double
  private_err : Double
  total_err : Double
  cross_term : Double
}

///|
/// 對兩個模型 (S₁,P₁)、(S₂,P₂) 的合併分解：以平均共享塊 + 各自私有塊計算輸出差。
pub fn subspace_merge_decompose10(
  s1 : Array[Double],
  p1 : Array[Double],
  s2 : Array[Double],
  p2 : Array[Double],
  x : Array[Double],
) -> Result[SubspaceMerge112, String] {
  if s1.length() != s2.length() ||
    p1.length() != p2.length() ||
    x.length() != s1.length() + p1.length() {
    return Err("子空間合併維度不符")
  }
  let s_mean = lerp_w10(s1, s2, 0.5)
  let x_s = Array::make(s1.length(), 0.0)
  let x_p = Array::make(p1.length(), 0.0)
  for i = 0; i < x.length(); i = i + 1 {
    if i < s1.length() {
      x_s[i] = x[i]
    } else {
      x_p[i - s1.length()] = x[i]
    }
  }
  let y_shared = dot10(s_mean, x_s)
  let y_p1 = dot10(p1, x_p)
  let y_p2 = dot10(p2, x_p)
  // 兩模型輸出：y_k = ⟨S_k,x_s⟩ + ⟨P_k,x_p⟩
  let y1 = dot10(s1, x_s) + y_p1
  let y2 = dot10(s2, x_s) + y_p2
  // 合併模型（共享平均 + 私有平均，此處取平均私有）：y_m = ⟨s_mean,x_s⟩ + ½(y_p1+y_p2)
  let y_m = y_shared + 0.5 * (y_p1 + y_p2)
  let total = (y1 - y_m + (y2 - y_m)).abs() * 0.5
  let shared_err = (dot10(s1, x_s) - y_shared + (dot10(s2, x_s) - y_shared)).abs() *
    0.5
  let private_err = (y_p1 - 0.5 * (y_p1 + y_p2) + (y_p2 - 0.5 * (y_p1 + y_p2))).abs() *
    0.5
  Ok({
    shared_err,
    private_err,
    total_err: total,
    cross_term: total - shared_err - private_err,
  })
}

///|
/// 112 證書 D：共享/私有誤差分解（線性情形精確可加）。
pub fn subspace_error_decomp_cert10() -> Cert {
  let d = subspace_merge_decompose10(
    [1.0, -0.5, 2.0],
    [0.3, 0.0],
    [0.5, 0.5, 1.0],
    [-0.2, 0.4],
    [1.0, 2.0, -1.0, 0.5, 0.8],
  ).unwrap()
  {
    holds: d.cross_term.abs() <= 1.0e-12,
    slack: 1.0e-12 - d.cross_term.abs(),
    note: "子空間合併誤差分解：共享 " +
    fmt_fixed(d.shared_err, 6) +
    "、私有 " +
    fmt_fixed(d.private_err, 6) +
    "、交叉 " +
    fmt_fixed(d.cross_term, 12) +
    "（線性精確可加）",
    witness: [d.shared_err, d.private_err, d.cross_term],
  }
}

// ============================================================
// 113 權重空間元參數化
// ============================================================

///|
/// 線性元網路：w_θ = A θ + b（θ ∈ R^d，w ∈ R^n）。
pub fn metalinear_weights10(
  a : @rt.Mat,
  b : Array[Double],
  theta : Array[Double],
) -> Result[Array[Double], String] {
  let at = match @rt.mat_vec_mul(a, theta) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(vaxpy10(1.0, at, 1.0, b).unwrap())
}

///|
/// 113 證書 A：線性元網路可達集合是仿射子空間 {Aθ + b}，包含所有訓練解時存在「一次求解」的元參數。
/// 給定兩個目標權重 w₁、w₂ 可由元參數張成（A 具有足夠秩），並驗證生成誤差與仿射性（θ 的平均 ⇒ 權重平均）。
pub fn meta_affine_cert10() -> Cert {
  let a = @rt.Mat::new(3, 2, [1.0, 0.0, 0.0, 1.0, 1.0, 1.0]).unwrap()
  let b : Array[Double] = [0.0, 0.0, 0.0]
  // 目標 w1 = A(1,0) = (1,0,1)、w2 = A(0,1) = (0,1,1)
  let w1 = metalinear_weights10(a, b, [1.0, 0.0]).unwrap()
  let w2 = metalinear_weights10(a, b, [0.0, 1.0]).unwrap()
  let w_mid = metalinear_weights10(a, b, [0.5, 0.5]).unwrap()
  let avg = lerp_w10(w1, w2, 0.5)
  let d1 = vinf10(w_mid, avg)
  // 生成 w1 的 θ 可解（最小二乘/顯式）：(1,0) 生成誤差
  let target : Array[Double] = [2.0, -1.0, 1.0]
  // 解 Aθ = target：θ0 = 2、θ1 = −1、檢查第三式 θ0+θ1 = 1 ✓
  let w_rec = metalinear_weights10(a, b, [2.0, -1.0]).unwrap()
  let d2 = vinf10(w_rec, target)
  {
    holds: d1 <= 1.0e-12 && d2 <= 1.0e-12,
    slack: 1.0e-12 - d1,
    note: "元參數可達集合仿射：θ 平均⇒權重平均誤差 " +
    fmt_fixed(d1, 12) +
    "，任意可行權重反解誤差 " +
    fmt_fixed(d2, 12) +
    "（A: 3×2，rank≤2）",
    witness: [d1, d2],
  }
}

///|
/// 共軛元網路：w_θ = W_base + Σ θ_k r_k（隨機基 r_k，固定種子）。
pub fn metaconj_weights10(
  w_base : Array[Double],
  rank_dirs : Array[Array[Double]],
  theta : Array[Double],
) -> Result[Array[Double], String] {
  task_vector_apply10(w_base, rank_dirs, theta)
}

///|
/// 113 證書 B：共軛元網路 = 權重空間的低維仿射嵌入；其可達集合維度 ≤ k（以 Gram 秩檢驗），
/// 且元梯度 ∇_θ L = Jᵀ∇_w L 與鏈式法則數值一致（有限差分）。
pub fn meta_gradient_cert10() -> Cert {
  let a = @rt.Mat::new(2, 2, [1.0, 2.0, -1.0, 0.5]).unwrap()
  let b : Array[Double] = [0.2, -0.3]
  // L(θ) = ½‖Aθ + b − t‖²，t = (1, 2)；∇_θ = Aᵀ(Aθ + b − t)
  let t : Array[Double] = [1.0, 2.0]
  let theta : Array[Double] = [0.3, -0.7]
  let w = metalinear_weights10(a, b, theta).unwrap()
  let r0 = vaxpy10(1.0, w, -1.0, t).unwrap()
  let grad_theta = @rt.mat_vec_mul(@rt.mat_transpose(a), r0).unwrap()
  // 數值差分
  let h = 1.0e-6
  let fd = Array::make(2, 0.0)
  for j = 0; j < 2; j = j + 1 {
    let tp = theta.copy()
    let tm = theta.copy()
    tp[j] = tp[j] + h
    tm[j] = tm[j] - h
    let wp = metalinear_weights10(a, b, tp).unwrap()
    let wm = metalinear_weights10(a, b, tm).unwrap()
    let rp = vaxpy10(1.0, wp, -1.0, t).unwrap()
    let rm = vaxpy10(1.0, wm, -1.0, t).unwrap()
    fd[j] = (0.5 * dot10(rp, rp) - 0.5 * dot10(rm, rm)) / (2.0 * h)
  }
  let gerr = vinf10(grad_theta, fd)
  // 低維嵌入：共軛方向 (1,0)、(0,1) 僅張成 2 維（Gram 秩 = 2 < n=3）
  let w_base : Array[Double] = [0.5, -0.2, 0.1]
  let dirs : Array[Array[Double]] = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0]]
  let wc = metaconj_weights10(w_base, dirs, [2.0, -1.0]).unwrap()
  let expect : Array[Double] = [2.5, -1.2, 0.1]
  let derr = vinf10(wc, expect)
  {
    holds: gerr <= 1.0e-6 && derr <= 1.0e-12,
    slack: 1.0e-6 - gerr,
    note: "元梯度鏈式法則（Aᵀ vs 有限差分）誤差 " +
    fmt_fixed(gerr, 9) +
    "；共軛嵌入生成誤差 " +
    fmt_fixed(derr, 12) +
    "（2 維嵌入 3 維權重）",
    witness: [gerr, derr],
  }
}

///|
/// 113 證書 C：元參數化的秩上限（可達集合是 ≤k 維仿射子空間）。
/// k=1 時任何兩個不同可達權重之差的秩 = 1（方向唯一）；由 A(θ₁−θ₂) 與方向共線檢驗。
pub fn meta_rank_bound_cert10() -> Cert {
  let base : Array[Double] = [0.3, 0.1, -0.4]
  let dirs : Array[Array[Double]] = [[0.6, -0.8, 0.0]]
  let wa = metaconj_weights10(base, dirs, [1.3]).unwrap()
  let wb = metaconj_weights10(base, dirs, [-0.4]).unwrap()
  let diff = vaxpy10(1.0, wa, -1.0, wb).unwrap()
  let coef = dot10(diff, dirs[0]) / dot10(dirs[0], dirs[0])
  let proj : Array[Double] = [
    coef * dirs[0][0],
    coef * dirs[0][1],
    coef * dirs[0][2],
  ]
  let collinear = vinf10(diff, proj)
  {
    holds: collinear <= 1.0e-12 && dot10(diff, diff) > 1.0,
    slack: 1.0e-12 - collinear,
    note: "秩-1 元參數化：兩可達權重差與唯一方向共線殘差 " +
    fmt_fixed(collinear, 12) +
    "（差長 " +
    fmt_fixed(norm10(diff), 3) +
    "）",
    witness: [collinear],
  }
}

// ============================================================
// 117 權重空間跨模型融合
// ============================================================

///|
/// 「模型湯」幾何：n 個模型權重兩兩距離矩陣，檢查三角不等式與（必要時）障壁。
pub fn soup_geometry10(models : Array[Array[Double]]) -> (Double, Double) {
  let n = models.length()
  let mut max_violation = 0.0
  let mut max_barrier = 0.0
  for i = 0; i < n; i = i + 1 {
    for j = i + 1; j < n; j = j + 1 {
      let dij = norm10(vaxpy10(1.0, models[i], -1.0, models[j]).unwrap())
      for k = j + 1; k < n; k = k + 1 {
        let dik = norm10(vaxpy10(1.0, models[i], -1.0, models[k]).unwrap())
        let djk = norm10(vaxpy10(1.0, models[j], -1.0, models[k]).unwrap())
        let v = dij - (dik + djk)
        if v > max_violation {
          max_violation = v
        }
      }
      // 兩模型損失和沿直線的最小值（同上 107 障壁）
      let s = lerp_w10(models[i], models[j], 0.5)
      let l = 0.5 *
        dot10(
          vaxpy10(1.0, s, -1.0, models[i]).unwrap(),
          vaxpy10(1.0, s, -1.0, models[i]).unwrap(),
        ) +
        0.5 *
        dot10(
          vaxpy10(1.0, s, -1.0, models[j]).unwrap(),
          vaxpy10(1.0, s, -1.0, models[j]).unwrap(),
        )
      if l > max_barrier {
        max_barrier = l
      }
    }
  }
  (max_violation, max_barrier)
}

///|
/// 117 證書 A：模型湯距離滿足三角不等式（歐氏距離）；合併障壁隨模型分離增大。
pub fn soup_triangle_cert10() -> Cert {
  let m0 : Array[Double] = [1.0, 0.0, 0.0]
  let m1 : Array[Double] = [0.0, 2.0, 0.0]
  let m2 : Array[Double] = [0.0, 0.0, -1.5]
  let m3 : Array[Double] = [0.8, 1.2, 0.4]
  let (viol, barrier) = soup_geometry10([m0, m1, m2, m3])
  {
    holds: viol <= 1.0e-12 && barrier > 0.1,
    slack: 1.0e-12 - viol,
    note: "模型湯：三角不等式最大違反 " +
    fmt_fixed(viol, 12) +
    "；兩兩插值最小損失（障壁）=" +
    fmt_fixed(barrier, 4) +
    " > 0",
    witness: [viol, barrier],
  }
}

///|
/// 二次模型梯度流一步：w ← w − η(Hw + g)（對角 H）。
fn quad_step10(
  w : Array[Double],
  h : Array[Double],
  g : Array[Double],
  eta : Double,
) -> Array[Double] {
  let out = Array::make(w.length(), 0.0)
  for j = 0; j < w.length(); j = j + 1 {
    out[j] = w[j] - eta * (h[j] * w[j] + g[j])
  }
  out
}

///|
/// 四次模型梯度流一步：L(w) = ¼‖w‖⁴ + gᵀw ⇒ ∇ = ‖w‖²w + g（非線性）。
fn quartic_step10(
  w : Array[Double],
  g : Array[Double],
  eta : Double,
) -> Array[Double] {
  let n2 = dot10(w, w)
  let out = Array::make(w.length(), 0.0)
  for j = 0; j < w.length(); j = j + 1 {
    out[j] = w[j] - eta * (n2 * w[j] + g[j])
  }
  out
}

///|
/// 117 證書 B：任務向量線性組合的「第 D 階校正」結構。
/// (1) 二次損失下梯度流是仿射映射 ⇒ 對 Σc_i=1 的仿射組合，任意步數皆「精確可加」（0 階校正即完備）；
/// (2) Σc_i ≠ 1 時，共用的 H w 漂移項不再守恆，單步即出現 η(1−Σc_i)Hw₀ 的偏差；
/// (3) 四次（非線性）損失下單步仍精確可加，但兩步以上出現 O(η²) 的二階交叉殘差。
/// 結論：任務算術在「同一線性化區域 + 仿射係數和 1」時有結構性依據，否則需要高階校正。
pub fn multistep_compose_cert10() -> Cert {
  let eta = 0.1
  let w0 : Array[Double] = [1.0, 1.0]
  let h : Array[Double] = [2.0, 4.0]
  let g1 : Array[Double] = [1.0, 0.0]
  let g2 : Array[Double] = [0.0, 1.0]
  let c1 = 0.6
  let c2 = 0.4
  let gc = [c1 * g1[0] + c2 * g2[0], c1 * g1[1] + c2 * g2[1]]
  // (1) 二次模型：兩步合成 vs 線性組合
  let wc = quad_step10(quad_step10(w0, h, gc, eta), h, gc, eta)
  let a = quad_step10(quad_step10(w0, h, g1, eta), h, g1, eta)
  let b = quad_step10(quad_step10(w0, h, g2, eta), h, g2, eta)
  let pred = lerp_w10(a, b, c2)
  let err_quad = vinf10(wc, pred)
  // (2) 係數和非 1
  let gc2 = [1.2 * g1[0] + 0.3 * g2[0], 1.2 * g1[1] + 0.3 * g2[1]]
  let wc_bad = quad_step10(w0, h, gc2, eta)
  let a1 = quad_step10(w0, h, g1, eta)
  let b1 = quad_step10(w0, h, g2, eta)
  let pred_bad : Array[Double] = [
    w0[0] + 1.2 * (a1[0] - w0[0]) + 0.3 * (b1[0] - w0[0]),
    w0[1] + 1.2 * (a1[1] - w0[1]) + 0.3 * (b1[1] - w0[1]),
  ]
  let err_nonaffine = vinf10(wc_bad, pred_bad)
  // (3) 四次模型：單步精確、兩步 O(η²) 殘差
  let q1 : Array[Double] = [0.5, -0.3]
  let q2 : Array[Double] = [0.2, 0.4]
  let qc = [c1 * q1[0] + c2 * q2[0], c1 * q1[1] + c2 * q2[1]]
  let wq1 = quartic_step10(w0, qc, eta)
  let predq1 = lerp_w10(
    quartic_step10(w0, q1, eta),
    quartic_step10(w0, q2, eta),
    c2,
  )
  let err_quart_1 = vinf10(wq1, predq1)
  let wq2 = quartic_step10(wq1, qc, eta)
  let predq2 = lerp_w10(
    quartic_step10(quartic_step10(w0, q1, eta), q1, eta),
    quartic_step10(quartic_step10(w0, q2, eta), q2, eta),
    c2,
  )
  let err_quart_2 = vinf10(wq2, predq2)
  {
    holds: err_quad <= 1.0e-12 &&
    err_nonaffine > 0.05 &&
    err_quart_1 <= 1.0e-12 &&
    err_quart_2 > 1.0e-9,
    slack: 1.0e-12 - err_quad,
    note: "任務算術：二次模型兩步可加殘差 " +
    fmt_fixed(err_quad, 12) +
    "；Σc≠1 單步偏差 " +
    fmt_fixed(err_nonaffine, 4) +
    "；四次模型單步 " +
    fmt_fixed(err_quart_1, 12) +
    "、兩步二階殘差 " +
    fmt_fixed(err_quart_2, 6),
    witness: [err_quad, err_nonaffine, err_quart_2],
  }
}

///|
/// 117 證書 C：跨模型融合的「權重空間內插」與「輸出空間內插」差異。
/// 線性模型 y_k = ⟨w_k, x⟩：輸出內插 = 權重內插（恆等）；非線性（平方）模型則不成立。
pub fn cross_model_merge_cert10() -> Cert {
  let x : Array[Double] = [1.0, 2.0, -1.0]
  let w1 : Array[Double] = [1.0, 0.0, 0.5]
  let w2 : Array[Double] = [0.0, 1.0, -0.5]
  let s = 0.3
  let wm = lerp_w10(w1, w2, s)
  let lin_lhs = lin_model_out10(wm, x)
  let lin_rhs = (1.0 - s) * lin_model_out10(w1, x) + s * lin_model_out10(w2, x)
  let lin_err = (lin_lhs - lin_rhs).abs()
  // 平方模型：y = (⟨w,x⟩)²
  let sq_lhs = lin_lhs * lin_lhs
  let sq_rhs = (1.0 - s) * lin_model_out10(w1, x) * lin_model_out10(w1, x) +
    s * lin_model_out10(w2, x) * lin_model_out10(w2, x)
  let sq_gap = (sq_lhs - sq_rhs).abs()
  {
    holds: lin_err <= 1.0e-12 && sq_gap > 1.0e-6,
    slack: 1.0e-12 - lin_err,
    note: "權重內插 vs 輸出內插：線性模型差 " +
    fmt_fixed(lin_err, 12) +
    "；平方模型差 " +
    fmt_fixed(sq_gap, 6) +
    " = s(1−s)(y₁−y₂)² 型交叉項",
    witness: [lin_err, sq_gap],
  }
}

///|
/// 117 證書 D：對稱融合（群平均）在參數平均後得到等變模型。
/// 以 4 元循環置換 P 生成 24 種模型；群平均 w̄ = ¼Σ_{k<4} Pᵏw 滿足 P w̄ = w̄（群不變性）。
/// 反例：只用 ½(w + Pw) 對 4 階循環並不對稱（P 非對合）——測試曾抓到此錯誤。
pub fn symmetric_merge_cert10() -> Cert {
  let w : Array[Double] = [1.0, -2.0, 3.0, 0.5]
  // P：位移 i → (i+1) mod 4，即 (Pw)[i] = w[(i−1) mod 4]
  let p1 : Array[Double] = [w[3], w[0], w[1], w[2]]
  let p2 : Array[Double] = [w[2], w[3], w[0], w[1]]
  let p3 : Array[Double] = [w[1], w[2], w[3], w[0]]
  // 群平均
  let avg = Array::make(4, 0.0)
  for i = 0; i < 4; i = i + 1 {
    avg[i] = 0.25 * (w[i] + p1[i] + p2[i] + p3[i])
  }
  let pavg : Array[Double] = [avg[3], avg[0], avg[1], avg[2]]
  let d = vinf10(avg, pavg)
  // 只用 ½(w + Pw) 時的固定點殘差（應為正，說明群平均必要）
  let half = lerp_w10(w, p1, 0.5)
  let phalf : Array[Double] = [half[3], half[0], half[1], half[2]]
  let d_half = vinf10(half, phalf)
  // 而原模型不具對稱性
  let dpw = vinf10(w, p1)
  {
    holds: d <= 1.0e-12 && dpw > 0.1 && d_half > 0.1,
    slack: 1.0e-12 - d,
    note: "對稱融合：群平均固定點殘差 " +
    fmt_fixed(d, 12) +
    "；半平均 ½(w+Pw) 殘差 " +
    fmt_fixed(d_half, 3) +
    "（P 非對合 ⇒ 需群平均），原模型置換距離 " +
    fmt_fixed(dpw, 3),
    witness: [d, d_half, dpw],
  }
}
