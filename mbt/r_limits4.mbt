///|
/// # 已知限制的消解算法（第四輪）
///
/// 原則：**不把數學不可能包裝成工程完成**。每條限制被歸入：
/// * `Resolved`：原本只是維度／樣本／參數化不足，現給通用算法；
/// * `Certified`：原本是數值觀察，現給區間、SOS、有限樣本或比較原理憑證；
/// * `Boundary`：原本就是不可判定或不可識別性的定理邊界，用反證法證明不能消除。
///
/// 具體名詞 49–51 的定理在 `r_causal4.mbt`。

// =============================================================================
// R1-02：非高斯差分熵 —— kNN / Kozachenko–Leonenko 估計 + 高斯對照
// =============================================================================

///|
/// 整數點的 digamma：`ψ(1)=−γ`，`ψ(n+1)=ψ(n)+1/n`。
fn c4_digamma_int(n : Int32) -> Double {
  let gamma = 0.5772156649015329
  let mut s = -gamma
  for j = 1; j < n; j = j + 1 {
    s = s + 1.0 / j.to_double()
  }
  s
}

///|
/// 一維 kNN 差分熵估計（Kozachenko–Leonenko 型）：
/// `ĥ = mean(log(2r_k)) + ψ(n) − ψ(k)`。
/// 同時回傳逐點貢獻的標準誤，讓高斯／非高斯可用同一把尺比較。
pub fn knn_entropy_1d(
  data : Array[Double],
  k : Int32,
) -> Result[(Double, Double), String] {
  let n = data.length()
  if n < 8 || k < 1 || k >= n {
    return Err("kNN 熵估計需要 n≥8 且 1≤k<n")
  }
  // 一次排序 O(n log n) + 雙指標向外取第 k 近距離 O(n·k)，
  // 取代舊版每點建立距離陣列並完整 sorted_copy 的 O(n² log n)。
  let xs = sorted_copy(data)
  let terms : Array[Double] = []
  let mut sum = 0.0
  for i = 0; i < n; i = i + 1 {
    let xi = xs[i]
    let mut lo = i - 1
    let mut hi = i + 1
    let mut r = 0.0
    for _step = 0; _step < k; _step = _step + 1 {
      if lo >= 0 && hi < n {
        let dl = xi - xs[lo]
        let dr = xs[hi] - xi
        if dl <= dr {
          r = dl
          lo = lo - 1
        } else {
          r = dr
          hi = hi + 1
        }
      } else if lo >= 0 {
        r = xi - xs[lo]
        lo = lo - 1
      } else {
        r = xs[hi] - xi
        hi = hi + 1
      }
    }
    if r <= 0.0 {
      return Err("kNN 距離為零（資料有原子或大量重複）")
    }
    let v = @math.ln(2.0 * r)
    terms.push(v)
    sum = sum + v
  }
  let nf = n.to_double()
  let h = sum / nf + c4_digamma_int(n) - c4_digamma_int(k)
  let mut vv = 0.0
  for v in terms {
    let d = v - sum / nf
    vv = vv + d * d
  }
  vv = vv / (nf - 1.0)
  Ok((h, (vv / nf).sqrt()))
}

///|
/// d 維 kNN 差分熵（d=1,2；歐氏距離，單位球體積 V₁=2、V₂=π）：
/// `ĥ = mean(log(n·V_d·r_k^d)) + ψ(n) − ψ(k)`。
pub fn knn_entropy(
  data : Array[Array[Double]],
  k : Int32,
) -> Result[(Double, Double), String] {
  let n = data.length()
  if n < 8 || k < 1 || k >= n {
    return Err("kNN 熵估計需要 n≥8 且 1≤k<n")
  }
  let dim = data[0].length()
  if dim < 1 || dim > 2 {
    return Err("kNN 熵目前支援 1／2 維歐氏空間")
  }
  for row in data {
    if row.length() != dim {
      return Err("kNN 資料維度不一致")
    }
  }
  let ball_vol = if dim == 1 { 2.0 } else { 3.141592653589793 }
  // 每點僅維護大小 k 的最小平方距離有序緩衝（O(n²·k)，零距離陣列配置、
  // 零 sorted_copy，且僅對第 k 近距離開一次根號）。
  let top = Array::make(k, 0.0)
  let terms : Array[Double] = []
  let mut sum = 0.0
  for i = 0; i < n; i = i + 1 {
    let mut filled = 0
    let row_i = data[i]
    for j = 0; j < n; j = j + 1 {
      if i != j {
        let row_j = data[j]
        let mut d2 = 0.0
        for q = 0; q < dim; q = q + 1 {
          let d = row_i[q] - row_j[q]
          d2 = d2 + d * d
        }
        if filled < k {
          let mut p = filled
          while p > 0 && d2 < top[p - 1] {
            top[p] = top[p - 1]
            p = p - 1
          }
          top[p] = d2
          filled = filled + 1
        } else if d2 < top[k - 1] {
          let mut p = k - 1
          while p > 0 && d2 < top[p - 1] {
            top[p] = top[p - 1]
            p = p - 1
          }
          top[p] = d2
        }
      }
    }
    let r = top[k - 1].sqrt()
    if r <= 0.0 {
      return Err("kNN 距離為零（資料有原子或大量重複）")
    }
    let v = @math.ln(n.to_double() * ball_vol * @math.pow(r, dim.to_double()))
    terms.push(v)
    sum = sum + v
  }
  let nf = n.to_double()
  let h = sum / nf - c4_digamma_int(k) + c4_digamma_int(n)
  let mut vv = 0.0
  for v in terms {
    let d = v - sum / nf
    vv = vv + d * d
  }
  vv = vv / (nf - 1.0)
  Ok((h, (vv / nf).sqrt()))
}

///|
/// 差分熵消解實驗：Uniform / Laplace（非高斯）與 Gaussian（解析對照）。
pub fn theorem_entropy_nongaussian(rf : RegFile16) -> Cert {
  let _ = rf
  let rng = Rng::new(4101)
  let n = 500
  let uniform : Array[Double] = []
  let laplace : Array[Double] = []
  let gauss : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    uniform.push(rng.uniform(-1.0, 1.0))
    let u = rng.uniform(-0.499999, 0.499999)
    let sign = if u < 0.0 { -1.0 } else { 1.0 }
    laplace.push(-sign * @math.ln(1.0 - 2.0 * u.abs()))
    gauss.push(rng.normal())
  }
  let (h_unif, se_unif) = match knn_entropy_1d(uniform, 4) {
    Ok(v) => v
    Err(e) => return Cert::fail("Uniform 熵估計失敗：" + e, [])
  }
  let (h_lap, se_lap) = match knn_entropy_1d(laplace, 4) {
    Ok(v) => v
    Err(e) => return Cert::fail("Laplace 熵估計失敗：" + e, [])
  }
  let (h_gauss, se_gauss) = match knn_entropy_1d(gauss, 4) {
    Ok(v) => v
    Err(e) => return Cert::fail("Gaussian 熵估計失敗：" + e, [])
  }
  let exact_unif = @math.ln(2.0)
  let exact_lap = 1.0 + @math.ln(2.0)
  let exact_gauss = 0.5 * @math.ln(2.0 * 3.141592653589793 * 2.718281828459045)
  let e1 = (h_unif - exact_unif).abs()
  let e2 = (h_lap - exact_lap).abs()
  let e3 = (h_gauss - exact_gauss).abs()
  // 條件差分熵：h(X|Y)=h(X,Y)−h(Y)，以同一 kNN 估計器做 joint／marginal。
  let joint_ng : Array[Array[Double]] = []
  let y_ng : Array[Array[Double]] = []
  let joint_g : Array[Array[Double]] = []
  let y_g : Array[Array[Double]] = []
  let rho = 0.6
  for i = 0; i < 800; i = i + 1 {
    let yv = rng.uniform(-1.0, 1.0)
    let u = rng.uniform(-0.499999, 0.499999)
    let sign = if u < 0.0 { -1.0 } else { 1.0 }
    let noise = -sign * @math.ln(1.0 - 2.0 * u.abs())
    joint_ng.push([yv + noise, yv])
    y_ng.push([yv])
    let z1 = rng.normal()
    let z2 = rng.normal()
    joint_g.push([rho * z2 + (1.0 - rho * rho).sqrt() * z1, z2])
    y_g.push([z2])
  }
  let hj_ng = match knn_entropy(joint_ng, 5) {
    Ok(v) => v.0
    Err(e) => return Cert::fail("非高斯聯合熵估計失敗：" + e, [])
  }
  let hy_ng = match knn_entropy(y_ng, 5) {
    Ok(v) => v.0
    Err(e) => return Cert::fail("非高斯 Y 熵估計失敗：" + e, [])
  }
  let hcond_ng = hj_ng - hy_ng
  let exact_cond_ng = 1.0 + @math.ln(2.0)
  let hj_g = match knn_entropy(joint_g, 5) {
    Ok(v) => v.0
    Err(e) => return Cert::fail("高斯聯合熵估計失敗：" + e, [])
  }
  let hy_g = match knn_entropy(y_g, 5) {
    Ok(v) => v.0
    Err(e) => return Cert::fail("高斯 Y 熵估計失敗：" + e, [])
  }
  let hcond_g = hj_g - hy_g
  let exact_cond_g = 0.5 *
    @math.ln(2.0 * 3.141592653589793 * 2.718281828459045 * (1.0 - rho * rho))
  let ec1 = (hcond_ng - exact_cond_ng).abs()
  let ec2 = (hcond_g - exact_cond_g).abs()
  {
    holds: e1 < 0.12 &&
    e2 < 0.15 &&
    e3 < 0.12 &&
    ec1 < 0.25 &&
    ec2 < 0.25 &&
    se_unif > 0.0 &&
    se_lap > 0.0 &&
    se_gauss > 0.0,
    slack: 0.25 - (if ec1 > ec2 { ec1 } else { ec2 }),
    note: "R1-02 kNN 熵打通非高斯：Uniform=" +
    fmt_fixed(h_unif, 4) +
    "（真值 " +
    fmt_fixed(exact_unif, 4) +
    "）、Laplace=" +
    fmt_fixed(h_lap, 4) +
    "（真值 " +
    fmt_fixed(exact_lap, 4) +
    "）、Gaussian=" +
    fmt_fixed(h_gauss, 4) +
    "（真值 " +
    fmt_fixed(exact_gauss, 4) +
    "）；條件熵 非高斯=" +
    fmt_fixed(hcond_ng, 4) +
    "（真值 " +
    fmt_fixed(exact_cond_ng, 4) +
    "）、高斯=" +
    fmt_fixed(hcond_g, 4) +
    "（真值 " +
    fmt_fixed(exact_cond_g, 4) +
    "）；標準誤=" +
    fmt_fixed(se_unif, 3) +
    "/" +
    fmt_fixed(se_lap, 3) +
    "/" +
    fmt_fixed(se_gauss, 3),
    witness: [h_unif, h_lap, h_gauss, hcond_ng, hcond_g, e1, e2, e3, ec1, ec2],
  }
}

// =============================================================================
// R1-03：BB(n) 有界驗證的不可判定邊界（反證法）
// =============================================================================

///|
/// 對任意燃料 B，構造一個 B+1 步後才停機的計時器；有界判定器只能回 U。
/// 若它能正確判定此族，便能解出所有停機問題（與 D3 歸約矛盾）。
pub fn bounded_halting_refutation(max_bound : Int32) -> Cert {
  let mut refuted = 0
  let mut checked = 0
  for b = 1; b <= max_bound; b = b + 1 {
    // 直接構造 B+1 狀態的計時器，不沿用 timer_machine 的 64 狀態人為上限。
    let k = b + 1
    let rows : Array[(Int32, Int32, Int32, Int32, Int32)] = []
    for st = 0; st < k; st = st + 1 {
      let nx = if st == k - 1 { -1 } else { st + 1 }
      rows.push((st, 0, 1, 1, nx))
      rows.push((st, 1, 1, 1, nx))
    }
    let tm = match TM::from_tuples(k, rows) {
      Ok(m) => m
      Err(_) => continue
    }
    let verdict = match tm.run_bounded(b) {
      Halts(_, _) => true
      _ => false
    }
    let truth = match tm.run_bounded(b + 1) {
      Halts(s, _) => s == b + 1
      _ => false
    }
    if !verdict && truth {
      refuted = refuted + 1
    }
    checked = checked + 1
  }
  {
    holds: checked == max_bound && refuted == max_bound,
    slack: refuted.to_double(),
    note: "R1-03 邊界定理：對每個 B=1.." +
    max_bound.to_string() +
    "，B+1 步停機機器在 fuel=B 全部為 U，但真值為 T（" +
    refuted.to_string() +
    "/" +
    checked.to_string() +
    "）；故 BB(5) 實跑是驗證，不是有限燃料求解，且此限制不可由增加工程參數消除",
    witness: [refuted.to_double(), checked.to_double()],
  }
}

// =============================================================================
// R1-04：B4→K3 的參數化投影（以證據延伸 B 的二元資訊）
// =============================================================================

///|
/// 參數化證據投影：正／負證據皆在 `[0,1]`。
/// `τ` 越高越保守；T/F 必須有至少 τ 的單邊證據，否則回 U。
pub fn evidence_project_k3(
  positive : Double,
  negative : Double,
  tau : Double,
) -> Result[K3, String] {
  if positive < 0.0 ||
    positive > 1.0 ||
    negative < 0.0 ||
    negative > 1.0 ||
    tau <= 0.0 ||
    tau > 1.0 {
    return Err("證據與 τ 必須在 [0,1]，且 τ>0")
  }
  if positive >= tau && positive > negative {
    Ok(K3::T)
  } else if negative >= tau && negative > positive {
    Ok(K3::F)
  } else {
    Ok(K3::U)
  }
}

///|
/// B4 的四值是「無程度」特例：T=(1,0)、F=(0,1)、U=(0,0)、B=(1,1)。
/// 因而 B 必映到 U；這不是固定策略的缺陷，而是無額外證據時的保守性定理。
pub fn b4_evidence_project(v : B4, tau : Double) -> Result[K3, String] {
  match v {
    B4::T => evidence_project_k3(1.0, 0.0, tau)
    B4::F => evidence_project_k3(0.0, 1.0, tau)
    B4::U => evidence_project_k3(0.0, 0.0, tau)
    B4::B => evidence_project_k3(1.0, 1.0, tau)
  }
}

///|
/// 投影的單調性與否定對稱性：τ↑ ⇒ T/F 不增加，且投影與 ¬ 可交換。
pub fn theorem_tau_projection(rf : RegFile16) -> Cert {
  let _ = rf
  let mut monotone = true
  let mut neg_sym = true
  let mut b_sound = true
  for i = 0; i <= 20; i = i + 1 {
    let pos = i.to_double() / 20.0
    for j = 0; j <= 20; j = j + 1 {
      let neg = j.to_double() / 20.0
      for t = 1; t <= 10; t = t + 1 {
        let tau = t.to_double() / 10.0
        let a = evidence_project_k3(pos, neg, tau).unwrap()
        let b = evidence_project_k3(
          pos,
          neg,
          if tau + 0.1 <= 1.0 {
            tau + 0.1
          } else {
            1.0
          },
        ).unwrap()
        let definite = fn(v : K3) -> Bool { v == K3::T || v == K3::F }
        if !definite(a) && definite(b) {
          // τ 提高只能減少確定判定的數量；若由 U 變 T/F 才是反例。
          monotone = false
        }
        let an = evidence_project_k3(neg, pos, tau).unwrap()
        let neg_ok = (a == K3::T && an == K3::F) ||
          (a == K3::F && an == K3::T) ||
          (a == K3::U && an == K3::U)
        if !neg_ok {
          neg_sym = false
        }
      }
    }
  }
  for t = 1; t <= 10; t = t + 1 {
    if b4_evidence_project(B4::B, t.to_double() / 10.0).unwrap() != K3::U {
      b_sound = false
    }
  }
  {
    holds: monotone && neg_sym && b_sound,
    slack: if monotone && neg_sym && b_sound {
      1.0
    } else {
      0.0
    },
    note: "R1-04 參數化 τ 投影：τ↑ 不增加 T/F=" +
    (if monotone { "是" } else { "否" }) +
    "、否定對稱=" +
    (if neg_sym { "是" } else { "否" }) +
    "、B 在無程度證據時必映 U=" +
    (if b_sound { "是" } else { "否" }),
    witness: [],
  }
}

// =============================================================================
// R2-01：任意有限模式 MLF（不再只示範 2 模式）
// =============================================================================

///|
/// 建立 3 維、4 模式 min-switching MLF，驗證一般模式數與狀態維度。
pub fn theorem_mlf_multimode(rf : RegFile16) -> Cert {
  let a0 = @rt.Mat::new(3, 3, [-1.0, 0.2, 0.0, 0.0, -1.5, 0.2, 0.0, 0.0, -2.0]).unwrap()
  let a1 = @rt.Mat::new(3, 3, [-1.2, 0.0, 0.3, 0.1, -1.0, 0.0, 0.0, 0.2, -1.8]).unwrap()
  let a2 = @rt.Mat::new(3, 3, [-2.0, 0.1, 0.0, 0.0, -0.8, 0.25, 0.2, 0.0, -1.0]).unwrap()
  let a3 = @rt.Mat::new(3, 3, [-0.7, 0.3, 0.0, 0.0, -1.1, 0.1, 0.1, 0.0, -1.4]).unwrap()
  let modes = [a0, a1, a2, a3]
  let ps : Array[@rt.Mat] = []
  for a in modes {
    match lyap_solve_ct(a, @rt.Mat::identity(3)) {
      Ok(p) => ps.push(p)
      Err(e) => return Cert::fail("多模式 Lyapunov 解失敗：" + e, [])
    }
  }
  let sw = match SwitchedLyap::new(modes, ps) {
    Ok(s) => s
    Err(e) => return Cert::fail("多模式 MLF 建構失敗：" + e, [])
  }
  let (traj, switches, worst) = match
    sw.simulate(rf, [1.0, -0.5, 0.8], 0.0001, 3000) {
    Ok(v) => v
    Err(e) => return Cert::fail("多模式 min-switching 失敗：" + e, [])
  }
  let decreasing = traj[traj.length() - 1] < traj[0]
  {
    holds: modes.length() == 4 && switches > 0 && worst <= 1.0e-10 && decreasing,
    slack: -worst,
    note: "R2-01 任意模式 MLF：3 維 4 模式、切換 " +
    switches.to_string() +
    " 次、最大單步增量=" +
    fmt_fixed(worst, 12) +
    "、V:" +
    fmt_fixed(traj[0], 3) +
    "→" +
    fmt_fixed(traj[traj.length() - 1], 3),
    witness: [modes.length().to_double(), switches.to_double(), worst],
  }
}

// =============================================================================
// R2-02：任意相對階 HOCBF（線性 class-K + 比較原理）
// =============================================================================

///|
/// 基本對稱多項式 `e_0..e_m`，其中 `∏(D+k_r)=Σ e_{m-j}D^j`。
pub fn elementary_symmetric(ks : Array[Double]) -> Array[Double] {
  let m = ks.length()
  let e = Array::make(m + 1, 0.0)
  e[0] = 1.0
  let mut used = 0
  for k in ks {
    used = used + 1
    let mut j = used
    while j >= 1 {
      e[j] = e[j] + k * e[j - 1]
      j = j - 1
    }
  }
  e
}

///|
/// m 階積分器鏈的 HOCBF 上界。
pub fn hocbf_chain_u_max(
  x : Array[Double],
  x_max : Double,
  ks : Array[Double],
) -> Result[Double, String] {
  let m = ks.length()
  if m < 1 || x.length() != m {
    return Err("HOCBF 鏈維度與相對階不一致")
  }
  let e = elementary_symmetric(ks)
  let mut u = e[m] * x_max
  for j = 0; j < m; j = j + 1 {
    u = u - e[m - j] * x[j]
  }
  Ok(u)
}

///|
/// m 階 HOCBF 模擬：名义控制取 100，安全濾波只允許 `u≤u_max`。
pub fn hocbf_chain_simulate(
  m : Int32,
  ks : Array[Double],
  dt : Double,
  steps : Int32,
) -> Result[(Double, Double), String] {
  if m < 1 || ks.length() != m {
    return Err("HOCBF 模擬參數錯誤")
  }
  let x_max = 1.0
  let x = Array::make(m, 0.0)
  let mut min_h = x_max - x[0]
  let mut min_psi = 1.0e300
  for t = 0; t < steps; t = t + 1 {
    let h = x_max - x[0]
    if h < min_h {
      min_h = h
    }
    let umax = match hocbf_chain_u_max(x, x_max, ks) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let u = if 100.0 < umax { 100.0 } else { umax }
    // 計算 ψ_m = ∏(D+k)h，作為安全濾波的 KKT 裕度。
    let e = elementary_symmetric(ks)
    let mut psi = e[m] * x_max - u
    for j = 0; j < m; j = j + 1 {
      psi = psi - e[m - j] * x[j]
    }
    if psi < min_psi {
      min_psi = psi
    }
    for j = 0; j < m - 1; j = j + 1 {
      x[j] = x[j] + dt * x[j + 1]
    }
    x[m - 1] = x[m - 1] + dt * u
  }
  Ok((min_h, min_psi))
}

///|
/// 相對階 1..5 的 HOCBF；由比較原理 `ψ̇_i+k_iψ_i≥0` 保證安全。
pub fn theorem_hocbf_relative_degree(rf : RegFile16) -> Cert {
  let _ = rf
  let mut ok = true
  let mut psi_ok = true
  let mut worst_h = 1.0e300
  let mut worst_psi = 1.0e300
  let mut note = ""
  for m = 1; m <= 5; m = m + 1 {
    let ks = Array::make(m, 1.0)
    let (min_h, min_psi) = match hocbf_chain_simulate(m, ks, 0.0001, 5000) {
      Ok(v) => v
      Err(e) =>
        return Cert::fail("HOCBF m=" + m.to_string() + " 失敗：" + e, [])
    }
    if min_h < -1.0e-6 {
      ok = false
    }
    if min_psi < -1.0e-9 {
      psi_ok = false
    }
    if min_h < worst_h {
      worst_h = min_h
    }
    if min_psi < worst_psi {
      worst_psi = min_psi
    }
    note = note +
      "m=" +
      m.to_string() +
      ":min h=" +
      fmt_fixed(min_h, 6) +
      ",min ψ=" +
      fmt_fixed(min_psi, 3) +
      "; "
  }
  {
    holds: ok && psi_ok,
    slack: worst_h,
    note: "R2-02 HOCBF 相對階 1..5：" +
    note +
    "最緊 ψ 裕度=" +
    fmt_fixed(worst_psi, 9),
    witness: [worst_h, worst_psi],
  }
}

// =============================================================================
// R2-03：n 維 H∞ Bounded Real Lemma 憑證
// =============================================================================

///|
/// n 維 BRL 憑證：P≻0 且 KYP 矩陣負定。
pub(all) struct BrlCert {
  a : @rt.Mat
  b : @rt.Mat
  c : @rt.Mat
  d : @rt.Mat
  gamma : Double
  p : @rt.Mat
}

///|
/// 驗證連續時間有界實引理；任何維度都適用，不再限一階系統。
pub fn brl_verify(rf : RegFile16, cert : BrlCert) -> Bool {
  let n = cert.a.rows
  let m = cert.b.cols
  if cert.a.cols != n ||
    cert.b.rows != n ||
    cert.c.cols != n ||
    cert.d.rows != cert.c.rows ||
    cert.d.cols != m ||
    cert.p.rows != n ||
    cert.p.cols != n ||
    cert.gamma <= 0.0 {
    return false
  }
  if @rt.lyap_posdef_cholesky(rf, cert.p) is Err(_) {
    return false
  }
  let at = @rt.mat_transpose(cert.a)
  let ct = @rt.mat_transpose(cert.c)
  let atp = @rt.mat_mul(at, cert.p).unwrap_or(@rt.Mat::zeros(n, n))
  let pa = @rt.mat_mul(cert.p, cert.a).unwrap_or(@rt.Mat::zeros(n, n))
  let ctc = @rt.mat_mul(ct, cert.c).unwrap_or(@rt.Mat::zeros(n, n))
  let m11 = match @rt.mat_add(atp, pa) {
    Ok(v) => @rt.mat_add(v, ctc).unwrap_or(@rt.Mat::zeros(n, n))
    Err(_) => return false
  }
  let pb = @rt.mat_mul(cert.p, cert.b).unwrap_or(@rt.Mat::zeros(n, m))
  let ctd = @rt.mat_mul(ct, cert.d).unwrap_or(@rt.Mat::zeros(n, m))
  let m12 = match @rt.mat_add(pb, ctd) {
    Ok(v) => v
    Err(_) => return false
  }
  let dt = @rt.mat_transpose(cert.d)
  let dtd = @rt.mat_mul(dt, cert.d).unwrap_or(@rt.Mat::zeros(m, m))
  let m22 = @rt.Mat::zeros(m, m)
  for i = 0; i < m; i = i + 1 {
    for j = 0; j < m; j = j + 1 {
      m22.set(
        i,
        j,
        dtd.at(i, j) - (if i == j { cert.gamma * cert.gamma } else { 0.0 }),
      )
    }
  }
  let k = @rt.Mat::zeros(n + m, n + m)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      k.set(i, j, m11.at(i, j))
    }
    for j = 0; j < m; j = j + 1 {
      k.set(i, n + j, m12.at(i, j))
      k.set(n + j, i, m12.at(i, j))
    }
  }
  for i = 0; i < m; i = i + 1 {
    for j = 0; j < m; j = j + 1 {
      k.set(n + i, n + j, m22.at(i, j))
    }
  }
  let negk = mat_scale(k, -1.0)
  @rt.lyap_posdef_cholesky(rf, negk) is Ok(_)
}

///|
/// 對角 n 維系統的解析 Riccati 對角 P；作為 n 維 BRL 合成例子。
pub fn diagonal_brl_certificate(
  aa : Array[Double],
  bb : Array[Double],
  cc : Array[Double],
  gamma : Double,
) -> Result[BrlCert, String] {
  let n = aa.length()
  if n == 0 || bb.length() != n || cc.length() != n {
    return Err("對角 BRL 維度不一致")
  }
  let a = @rt.Mat::zeros(n, n)
  let b = @rt.Mat::zeros(n, n)
  let c = @rt.Mat::zeros(n, n)
  let p = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    if aa[i] <= 0.0 || gamma <= (bb[i] * cc[i]).abs() / aa[i] {
      return Err("gamma 未大於該通道 H∞ 增益")
    }
    a.set(i, i, -aa[i])
    b.set(i, i, bb[i])
    c.set(i, i, cc[i])
    let disc = 1.0 -
      bb[i] * bb[i] * cc[i] * cc[i] / (gamma * gamma * aa[i] * aa[i])
    // Riccati 等號給出半正定邊界；在可行區間內上調 0.1% 取得嚴格 KYP < 0。
    p.set(
      i,
      i,
      1.001 * gamma * gamma * aa[i] / (bb[i] * bb[i]) * (1.0 - disc.sqrt()),
    )
  }
  Ok({ a, b, c, d: @rt.Mat::zeros(n, n), gamma, p, })
}

///|
/// 2 維 BRL：γ=2.5 可行、γ=1.5 不可行，並以掃頻交叉檢查。
pub fn theorem_brl_ndim(rf : RegFile16) -> Cert {
  let cert = match
    diagonal_brl_certificate([1.0, 2.0], [1.0, 0.5], [2.0, 1.0], 2.5) {
    Ok(v) => v
    Err(e) => return Cert::fail("BRL 憑證建構失敗：" + e, [])
  }
  let ok = brl_verify(rf, cert)
  let bad = diagonal_brl_certificate([1.0, 2.0], [1.0, 0.5], [2.0, 1.0], 1.5)
  let bad_rejected = bad is Err(_)
  let omegas : Array[Double] = [0.0]
  for k = 0; k <= 80; k = k + 1 {
    omegas.push(0.01 * @math.pow(1.15, k.to_double()))
  }
  let norm = match
    @rt.hinf_norm_sweep(rf, cert.a, cert.b, cert.c, cert.d, omegas) {
    Ok(v) => v.0
    Err(_) => 0.0
  }
  {
    holds: ok && bad_rejected && norm < 2.5 && norm > 1.9,
    slack: 2.5 - norm,
    note: "R2-03 n 維 BRL：2 維 P≻0/KYP 負定=" +
    (if ok { "是" } else { "否" }) +
    "、γ=1.5 反證=" +
    (if bad_rejected { "是" } else { "否" }) +
    "、掃頻峰值=" +
    fmt_fixed(norm, 6) +
    " < γ=2.5",
    witness: [norm],
  }
}
// =============================================================================
// R2-04：稀疏 CTL（解除 64-state bitmask 上限）
// =============================================================================

///|
/// 稀疏 Kripke：狀態數只受記憶體限制；原子標記仍用 UInt64（最多 64 個原子）。
pub(all) struct SparseKripke {
  n : Int32
  trans : Array[Array[Int32]]
  labels : Array[UInt64]
}

///|
pub fn SparseKripke::new(
  trans : Array[Array[Int32]],
  labels : Array[UInt64],
) -> Result[SparseKripke, String] {
  let n = trans.length()
  if n == 0 || labels.length() != n {
    return Err("稀疏 Kripke 維度不一致")
  }
  for succs in trans {
    if succs.length() == 0 {
      return Err("CTL 假設 total transition；不接受無後繼狀態")
    }
    for v in succs {
      if v < 0 || v >= n {
        return Err("稀疏 Kripke 轉移越界")
      }
    }
  }
  Ok({ n, trans, labels, })
}

///|
fn c4_set_all(n : Int32) -> Array[Bool] {
  Array::make(n, true)
}

///|

///|
fn c4_set_union(a : Array[Bool], b : Array[Bool]) -> Array[Bool] {
  let out = Array::make(a.length(), false)
  for i = 0; i < a.length(); i = i + 1 {
    out[i] = a[i] || b[i]
  }
  out
}

///|
fn c4_set_inter(a : Array[Bool], b : Array[Bool]) -> Array[Bool] {
  let out = Array::make(a.length(), false)
  for i = 0; i < a.length(); i = i + 1 {
    out[i] = a[i] && b[i]
  }
  out
}

///|
fn c4_set_not(a : Array[Bool]) -> Array[Bool] {
  let out = Array::make(a.length(), false)
  for i = 0; i < a.length(); i = i + 1 {
    out[i] = !a[i]
  }
  out
}

///|
/// ∃ 後繼在集合內。
fn c4_pre_exists(k : SparseKripke, s : Array[Bool]) -> Array[Bool] {
  let out = Array::make(k.n, false)
  for u = 0; u < k.n; u = u + 1 {
    for v in k.trans[u] {
      if s[v] {
        out[u] = true
      }
    }
  }
  out
}

///|
/// ∀ 後繼在集合內。
fn c4_pre_forall(k : SparseKripke, s : Array[Bool]) -> Array[Bool] {
  let out = Array::make(k.n, true)
  for u = 0; u < k.n; u = u + 1 {
    for v in k.trans[u] {
      if !s[v] {
        out[u] = false
      }
    }
  }
  out
}

///|
fn c4_lfp_step(
  k : SparseKripke,
  base : Array[Bool],
  universal : Bool,
) -> Array[Bool] {
  let (fp, _it, _ok) = boolset_lfp(
    base,
    cur => {
      let pre = if universal {
        c4_pre_forall(k, cur)
      } else {
        c4_pre_exists(k, cur)
      }
      c4_set_union(base, pre)
    },
    k.n + 2,
  )
  fp
}

///|
fn c4_gfp_step(
  k : SparseKripke,
  base : Array[Bool],
  universal : Bool,
) -> Array[Bool] {
  let (fp, _it, _ok) = boolset_gfp(
    c4_set_all(k.n),
    cur => {
      let pre = if universal {
        c4_pre_forall(k, cur)
      } else {
        c4_pre_exists(k, cur)
      }
      c4_set_inter(base, pre)
    },
    k.n + 2,
  )
  fp
}

///|
fn c4_eu(k : SparseKripke, p : Array[Bool], q : Array[Bool]) -> Array[Bool] {
  let (fp, _it, _ok) = boolset_lfp(
    q,
    cur => c4_set_union(q, c4_set_inter(p, c4_pre_exists(k, cur))),
    k.n + 2,
  )
  fp
}

///|
fn c4_au(k : SparseKripke, p : Array[Bool], q : Array[Bool]) -> Array[Bool] {
  let (fp, _it, _ok) = boolset_lfp(
    q,
    cur => c4_set_union(q, c4_set_inter(p, c4_pre_forall(k, cur))),
    k.n + 2,
  )
  fp
}

///|
/// 稀疏 CTL 標記算法；與 `ctl_sat` 使用同一 `Ctl` 語法，但沒有 64-state 限制。
pub fn sparse_ctl_sat(k : SparseKripke, f : Ctl) -> Array[Bool] {
  match f {
    CAtom(p) => {
      let out = Array::make(k.n, false)
      for i = 0; i < k.n; i = i + 1 {
        out[i] = ((k.labels[i] >> p) & 1UL) != 0UL
      }
      out
    }
    CNot(g) => c4_set_not(sparse_ctl_sat(k, g))
    CAnd(g, h) => c4_set_inter(sparse_ctl_sat(k, g), sparse_ctl_sat(k, h))
    COr(g, h) => c4_set_union(sparse_ctl_sat(k, g), sparse_ctl_sat(k, h))
    CNext(g) => c4_pre_exists(k, sparse_ctl_sat(k, g))
    CFinal(g) => c4_lfp_step(k, sparse_ctl_sat(k, g), false)
    CGlob(g) => c4_gfp_step(k, sparse_ctl_sat(k, g), false)
    CUntil(g, h) => c4_eu(k, sparse_ctl_sat(k, g), sparse_ctl_sat(k, h))
    CExists(g) =>
      match g {
        CFinal(h) => c4_lfp_step(k, sparse_ctl_sat(k, h), false)
        CGlob(h) => c4_gfp_step(k, sparse_ctl_sat(k, h), false)
        CUntil(a, b) => c4_eu(k, sparse_ctl_sat(k, a), sparse_ctl_sat(k, b))
        CNext(h) => c4_pre_exists(k, sparse_ctl_sat(k, h))
        _ => sparse_ctl_sat(k, g)
      }
    CForall(g) =>
      match g {
        CFinal(h) => c4_lfp_step(k, sparse_ctl_sat(k, h), true)
        CGlob(h) => c4_gfp_step(k, sparse_ctl_sat(k, h), true)
        CUntil(a, b) => c4_au(k, sparse_ctl_sat(k, a), sparse_ctl_sat(k, b))
        CNext(h) => c4_pre_forall(k, sparse_ctl_sat(k, h))
        _ => sparse_ctl_sat(k, g)
      }
  }
}

///|
/// 稀疏 CTL 與 64-bit 版交叉驗證，並在 130 狀態環上執行。
pub fn theorem_sparse_ctl(rf : RegFile16) -> Cert {
  let _ = rf
  let n = 6
  let trans : Array[Array[Int32]] = [[1, 2], [2], [3], [4], [5], [5]]
  let labels : Array[UInt64] = [0UL, 1UL, 0UL, 1UL, 1UL, 0UL]
  let sk = SparseKripke::new(trans, labels).unwrap()
  let kk = Kripke::new(
    [0b000110UL, 0b000100UL, 0b001000UL, 0b010000UL, 0b100000UL, 0b100000UL],
    labels,
  ).unwrap()
  let formulas : Array[Ctl] = [
    CAtom(0),
    CAnd(CAtom(0), CNot(CAtom(0))),
    CExists(CFinal(CAtom(0))),
    CForall(CFinal(CAtom(0))),
    CExists(CGlob(CAtom(0))),
    CForall(CGlob(CAtom(0))),
    CExists(CUntil(CAtom(0), CAtom(0))),
    CForall(CUntil(CAtom(0), CAtom(0))),
  ]
  let mut agree = 0
  for f in formulas {
    let a = sparse_ctl_sat(sk, f)
    let mask = ctl_sat(rf, kk, f)
    let mut same = true
    for i = 0; i < n; i = i + 1 {
      if a[i] != (((mask >> i) & 1UL) != 0UL) {
        same = false
      }
    }
    if same {
      agree = agree + 1
    }
  }
  // 130 狀態：0→1→…→129→129；原子 p 只在 129。
  let big_trans : Array[Array[Int32]] = []
  let big_labels = Array::make(130, 0UL)
  for i = 0; i < 130; i = i + 1 {
    big_trans.push([if i < 129 { i + 1 } else { 129 }])
    if i == 129 {
      big_labels[i] = 1UL
    }
  }
  let big = SparseKripke::new(big_trans, big_labels).unwrap()
  let ef = sparse_ctl_sat(big, CExists(CFinal(CAtom(0))))
  let ag = sparse_ctl_sat(big, CForall(CGlob(CAtom(0))))
  let mut ef_ok = true
  for v in ef {
    if !v {
      ef_ok = false
    }
  }
  let ag_ok = !ag[0]
  {
    holds: agree == formulas.length() && ef_ok && ag_ok,
    slack: agree.to_double(),
    note: "R2-04 稀疏 CTL：8 條公式與 64-bit 版一致 " +
    agree.to_string() +
    "/" +
    formulas.length().to_string() +
    "；130 狀態鏈 EF p 全真=" +
    (if ef_ok { "是" } else { "否" }) +
    "、AG p 起點為假=" +
    (if ag_ok { "是" } else { "否" }),
    witness: [agree.to_double(), formulas.length().to_double()],
  }
}

// =============================================================================
// R3-01/R3-02：2D Hamilton–Jacobi + 可重現收斂階區間
// =============================================================================

///|
/// 平滑週期初值。
fn c4_hj_init_value(x : Double, y : Double, kind : Int32) -> Double {
  if kind == 0 {
    @math.sin(3.141592653589793 * x) * @math.cos(3.141592653589793 * y)
  } else {
    @math.cos(3.141592653589793 * (x + 0.2)) * @math.sin(3.141592653589793 * y)
  }
}

///|
/// 建立 n×n 週期網格。
pub fn hj2d_grid(n : Int32, kind : Int32) -> Array[Double] {
  let v = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let x = -1.0 + 2.0 * i.to_double() / n.to_double()
    for j = 0; j < n; j = j + 1 {
      let y = -1.0 + 2.0 * j.to_double() / n.to_double()
      v[i * n + j] = c4_hj_init_value(x, y, kind)
    }
  }
  v
}

///|
fn c4_wrap_pos(x : Double, n : Int32) -> Double {
  let nf = n.to_double()
  let mut y = x
  while y < 0.0 {
    y = y + nf
  }
  while y >= nf {
    y = y - nf
  }
  y
}

///|
/// 雙線性半 Lagrangian 步；每點是四個值的凸組合，故為單調非擴張格式。
pub fn hj2d_step(
  v : Array[Double],
  n : Int32,
  dt : Double,
  fx : Double,
  fy : Double,
) -> Array[Double] {
  let out = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let x = -1.0 + 2.0 * i.to_double() / n.to_double()
    for j = 0; j < n; j = j + 1 {
      let y = -1.0 + 2.0 * j.to_double() / n.to_double()
      let xd = x - dt * fx
      let yd = y - dt * fy
      let gx = c4_wrap_pos((xd + 1.0) * n.to_double() / 2.0, n)
      let gy = c4_wrap_pos((yd + 1.0) * n.to_double() / 2.0, n)
      let i0 = gx.to_int()
      let j0 = gy.to_int()
      let i1 = (i0 + 1) % n
      let j1 = (j0 + 1) % n
      let tx = gx - i0.to_double()
      let ty = gy - j0.to_double()
      let v00 = v[i0 * n + j0]
      let v10 = v[i1 * n + j0]
      let v01 = v[i0 * n + j1]
      let v11 = v[i1 * n + j1]
      out[i * n + j] = (1.0 - tx) * (1.0 - ty) * v00 +
        tx * (1.0 - ty) * v10 +
        (1.0 - tx) * ty * v01 +
        tx * ty * v11
    }
  }
  out
}

///|
/// 常係數平流的精確解。
pub fn hj2d_exact(
  n : Int32,
  t : Double,
  fx : Double,
  fy : Double,
  kind : Int32,
) -> Array[Double] {
  let out = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let x = -1.0 + 2.0 * i.to_double() / n.to_double()
    for j = 0; j < n; j = j + 1 {
      let y = -1.0 + 2.0 * j.to_double() / n.to_double()
      let xw = c4_wrap_pos((x - t * fx + 1.0) * n.to_double() / 2.0, n)
      let yw = c4_wrap_pos((y - t * fy + 1.0) * n.to_double() / 2.0, n)
      let xexact = -1.0 + 2.0 * xw / n.to_double()
      let yexact = -1.0 + 2.0 * yw / n.to_double()
      out[i * n + j] = c4_hj_init_value(xexact, yexact, kind)
    }
  }
  out
}

///|
pub fn hj2d_l1(a : Array[Double], b : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < a.length(); i = i + 1 {
    s = s + (a[i] - b[i]).abs()
  }
  s / a.length().to_double()
}

///|
/// 2D HJ 定理：精確平流誤差、非擴張，以及三組初值／速度的收斂階區間。
pub fn theorem_hj2d(rf : RegFile16) -> Cert {
  let _ = rf
  let n = 48
  let dt = 0.002
  let steps = 50
  let fx = 0.4
  let fy = -0.25
  let v0 = hj2d_grid(n, 0)
  let mut v = v0
  for k = 0; k < steps; k = k + 1 {
    v = hj2d_step(v, n, dt, fx, fy)
  }
  let exact = hj2d_exact(n, dt * steps.to_double(), fx, fy, 0)
  let err = hj2d_l1(v, exact)
  // 非擴張：兩組不同初值同時推進，L∞ 差不增。
  let w0 = hj2d_grid(n, 1)
  let mut w = w0
  for k = 0; k < steps; k = k + 1 {
    w = hj2d_step(w, n, dt, fx, fy)
  }
  let d0 = hj2d_linf(v0, w0)
  let d1 = hj2d_linf(v, w)
  // 單一 dt 下做網格細化，量測誤差階；再跨三個設定給區間。
  let orders : Array[Double] = []
  for kind = 0; kind < 3; kind = kind + 1 {
    let f1 = if kind == 0 { 0.4 } else if kind == 1 { -0.3 } else { 0.2 }
    let f2 = if kind == 0 { -0.25 } else if kind == 1 { 0.35 } else { 0.3 }
    let e16 = hj2d_l1(
      hj2d_step(hj2d_grid(16, kind), 16, 0.05, f1, f2),
      hj2d_exact(16, 0.05, f1, f2, kind),
    )
    let e32 = hj2d_l1(
      hj2d_step(hj2d_grid(32, kind), 32, 0.05, f1, f2),
      hj2d_exact(32, 0.05, f1, f2, kind),
    )
    let e64 = hj2d_l1(
      hj2d_step(hj2d_grid(64, kind), 64, 0.05, f1, f2),
      hj2d_exact(64, 0.05, f1, f2, kind),
    )
    let p1 = @math.log2(e16 / e32)
    let p2 = @math.log2(e32 / e64)
    orders.push(p1)
    orders.push(p2)
  }
  let mut pmin = 1.0e300
  let mut pmax = -1.0e300
  for p in orders {
    if p < pmin {
      pmin = p
    }
    if p > pmax {
      pmax = p
    }
  }
  {
    holds: err < 0.02 && d1 <= d0 + 1.0e-12 && pmin > 0.5,
    slack: d0 - d1,
    note: "R3-01 2D HJ：48² 網格平流 L1 誤差=" +
    fmt_fixed(err, 6) +
    "、非擴張 L∞ " +
    fmt_fixed(d0, 4) +
    "→" +
    fmt_fixed(d1, 4) +
    "；R3-02 三組設定收斂階區間=[" +
    fmt_fixed(pmin, 3) +
    "," +
    fmt_fixed(pmax, 3) +
    "]（不再是單一估計）",
    witness: [err, d0, d1, pmin, pmax],
  }
}

// =============================================================================
// R3-03：Zonotope 精確面積，不再用任意體積比門檻
// =============================================================================

///|
/// 獨立頂點枚舉面積：列出全部 `2ᵖ` 個頂點，做凸包後鞋帶公式。
/// 用途是交叉驗證 `zono_area_2d`，不是執行期主要算法。
pub fn zono_area_vertices_2d(z : @rt.Zonotope) -> Double {
  if z.center.length() != 2 || z.generators.rows != 2 {
    return 0.0
  }
  let p = z.generators.cols
  // 獨立核對用暴力枚舉；p>8 時交由精確行列式公式，避免 O(4^p) 排序。
  if p > 8 {
    return 0.0
  }
  let pts : Array[(Double, Double)] = []
  let total = 1 << p
  for mask = 0; mask < total; mask = mask + 1 {
    let mut x = z.center[0]
    let mut y = z.center[1]
    for j = 0; j < p; j = j + 1 {
      let s = if ((mask >> j) & 1) == 0 { -1.0 } else { 1.0 }
      x = x + s * z.generators.at(0, j)
      y = y + s * z.generators.at(1, j)
    }
    pts.push((x, y))
  }
  // x 座標排序；同 x 時 y 座標排序。
  for i = 0; i < pts.length(); i = i + 1 {
    for j = i + 1; j < pts.length(); j = j + 1 {
      let swap = pts[j].0 < pts[i].0 ||
        (pts[j].0 == pts[i].0 && pts[j].1 < pts[i].1)
      if swap {
        let t = pts[i]
        pts[i] = pts[j]
        pts[j] = t
      }
    }
  }
  let cross = fn(
    o : (Double, Double),
    a : (Double, Double),
    b : (Double, Double),
  ) -> Double {
    (a.0 - o.0) * (b.1 - o.1) - (a.1 - o.1) * (b.0 - o.0)
  }
  let hull : Array[(Double, Double)] = []
  for pass = 0; pass < 2; pass = pass + 1 {
    let start = hull.length()
    let indices : Array[Int32] = []
    if pass == 0 {
      for i = 0; i < pts.length(); i = i + 1 {
        indices.push(i)
      }
    } else {
      for i = pts.length() - 1; i >= 0; i = i - 1 {
        indices.push(i)
      }
    }
    for idx in indices {
      while hull.length() >= start + 2 &&
            cross(hull[hull.length() - 2], hull[hull.length() - 1], pts[idx]) <=
            0.0 {
        let _ = hull.pop()
      }
      hull.push(pts[idx])
    }
    let _ = hull.pop()
  }
  let mut acc = 0.0
  for i = 0; i < hull.length(); i = i + 1 {
    let a = hull[i]
    let b = hull[(i + 1) % hull.length()]
    acc = acc + a.0 * b.1 - b.0 * a.1
  }
  acc.abs() / 2.0
}

///|
/// 盒包絡體積／精確面积；只有真正退化（面积 0）才回 Err。
pub fn zono_box_ratio_exact(
  z : @rt.Zonotope,
) -> Result[(Double, Double), String] {
  let area = zono_area_2d(z)
  if area <= 1.0e-15 {
    return Err("退化 zonotope：面積為零")
  }
  let hull = @rt.zono_interval_hull(z)
  let mut vol = 1.0
  for d in hull {
    vol = vol * (d.hi - d.lo)
  }
  Ok((vol / area, area))
}

///|
/// 精確行列式公式與獨立頂點枚舉交叉檢查；近平行樣本不再被任意剔除。
pub fn theorem_zono_exact(rf : RegFile16) -> Cert {
  let _ = rf
  let rng = Rng::new(3301)
  let mut worst = 0.0
  let mut max_ratio = 0.0
  let mut degenerate = 0
  let mut checked = 0
  for t = 0; t < 300; t = t + 1 {
    let data : Array[Double] = []
    for j = 0; j < 6; j = j + 1 {
      data.push(rng.uniform(-2.0, 2.0))
    }
    let z = @rt.zono_new(rf, [0.0, 0.0], @rt.Mat::new(2, 3, data).unwrap()).unwrap()
    let exact = zono_area_2d(z)
    let shoelace = zono_area_vertices_2d(z)
    let err = (exact - shoelace).abs()
    if err > worst {
      worst = err
    }
    match zono_box_ratio_exact(z) {
      Ok((ratio, _)) => {
        if ratio > max_ratio {
          max_ratio = ratio
        }
        checked = checked + 1
      }
      Err(_) => degenerate = degenerate + 1
    }
  }
  // 刻意近平行：仍可計算，不需要「面積 ≤2 就刪掉」。
  let near = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 2, [1.0, 1.0, 1.0, 1.0 + 1.0e-6]).unwrap(),
  ).unwrap()
  let (_, near_area) = match zono_box_ratio_exact(near) {
    Ok(v) => v
    Err(_) => (0.0, 0.0)
  }
  {
    holds: worst < 1.0e-8 && checked > 0 && near_area > 0.0,
    slack: 1.0e-8 - worst,
    note: "R3-03 精確面積：300 組與鞋帶公式最大差=" +
    fmt_fixed(worst, 12) +
    "、非退化=" +
    checked.to_string() +
    "、退化=" +
    degenerate.to_string() +
    "、最大盒體積比=" +
    fmt_fixed(max_ratio, 4) +
    "；近平行面積=" +
    fmt_fixed(near_area, 9) +
    "（無任意門檻剔除）",
    witness: [worst, max_ratio, near_area],
  }
}

// =============================================================================
// R2-05：任意時變擾動的 STL 區間 robustness
// =============================================================================

///|
/// 在 `|δ_t|≤eps` 的時變擾動下，回傳 robustness 的下／上界。
/// 對 Ge/Le/Not/And/Or/Always/Eventually/Next 為緊區間；Until 給健全包絡。
pub fn stl_robust_bounds(
  rf : RegFile16,
  formula : @rt.StlFormula,
  sig : Array[Double],
  t : Int32,
  eps : Double,
) -> Result[(Double, Double), String] {
  let _ = rf
  if t < 0 || t >= sig.length() || eps < 0.0 {
    return Err("STL 區間 robustness 參數無效")
  }
  match formula {
    GeThreshold(th) => Ok((sig[t] - eps - th, sig[t] + eps - th))
    LeThreshold(th) => Ok((th - sig[t] - eps, th - sig[t] + eps))
    Not(g) => {
      let (lo, hi) = match stl_robust_bounds(rf, g, sig, t, eps) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      Ok((-hi, -lo))
    }
    And(a, b) => {
      let (al, ah) = match stl_robust_bounds(rf, a, sig, t, eps) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let (bl, bh) = match stl_robust_bounds(rf, b, sig, t, eps) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      Ok((if al < bl { al } else { bl }, if ah < bh { ah } else { bh }))
    }
    Or(a, b) => {
      let (al, ah) = match stl_robust_bounds(rf, a, sig, t, eps) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let (bl, bh) = match stl_robust_bounds(rf, b, sig, t, eps) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      Ok((if al > bl { al } else { bl }, if ah > bh { ah } else { bh }))
    }
    Next(k, g) => {
      if k < 0 || t + k >= sig.length() {
        return Err("STL Next 越界")
      }
      stl_robust_bounds(rf, g, sig, t + k, eps)
    }
    Always(a, b, g) => {
      if a < 0 || b < a || t + b >= sig.length() {
        return Err("STL Always 越界")
      }
      let mut lo = 1.0e300
      let mut hi = 1.0e300
      for k = t + a; k <= t + b; k = k + 1 {
        let (l, h) = match stl_robust_bounds(rf, g, sig, k, eps) {
          Ok(v) => v
          Err(e) => return Err(e)
        }
        if l < lo {
          lo = l
        }
        if h < hi {
          hi = h
        }
      }
      Ok((lo, hi))
    }
    Eventually(a, b, g) => {
      if a < 0 || b < a || t + b >= sig.length() {
        return Err("STL Eventually 越界")
      }
      let mut lo = -1.0e300
      let mut hi = -1.0e300
      for k = t + a; k <= t + b; k = k + 1 {
        let (l, h) = match stl_robust_bounds(rf, g, sig, k, eps) {
          Ok(v) => v
          Err(e) => return Err(e)
        }
        if l > lo {
          lo = l
        }
        if h > hi {
          hi = h
        }
      }
      Ok((lo, hi))
    }
    Until(a, b, g, h) => {
      if a < 0 || b < a || t + b >= sig.length() {
        return Err("STL Until 越界")
      }
      let mut best_lo = -1.0e300
      let mut best_hi = -1.0e300
      for tp = t + a; tp <= t + b; tp = tp + 1 {
        let (hl, hh) = match stl_robust_bounds(rf, h, sig, tp, eps) {
          Ok(v) => v
          Err(e) => return Err(e)
        }
        let mut glo = 1.0e300
        let mut ghi = 1.0e300
        for k = t; k <= tp; k = k + 1 {
          let (l, u) = match stl_robust_bounds(rf, g, sig, k, eps) {
            Ok(v) => v
            Err(e) => return Err(e)
          }
          if l < glo {
            glo = l
          }
          if u < ghi {
            ghi = u
          }
        }
        let cand_lo = if glo < hl { glo } else { hl }
        let cand_hi = if ghi < hh { ghi } else { hh }
        if cand_lo > best_lo {
          best_lo = cand_lo
        }
        if cand_hi > best_hi {
          best_hi = cand_hi
        }
      }
      Ok((best_lo, best_hi))
    }
  }
}

///|
/// 以時變區間下界做二分，求最大可容忍擾動半徑。
pub fn stl_tolerance_tv(
  rf : RegFile16,
  formula : @rt.StlFormula,
  sig : Array[Double],
) -> Result[(Double, Double), String] {
  let rho0 = match @rt.stl_eval_formula(rf, formula, sig, 0) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if rho0 < 0.0 {
    return Ok((0.0, rho0))
  }
  let mut lo = 0.0
  let mut hi = 1.0 + rho0.abs()
  for it = 0; it < 60; it = it + 1 {
    let mid = (lo + hi) / 2.0
    let lower = match stl_robust_bounds(rf, formula, sig, 0, mid) {
      Ok(v) => v.0
      Err(e) => return Err(e)
    }
    if lower >= 0.0 {
      lo = mid
    } else {
      hi = mid
    }
  }
  Ok((lo, rho0))
}

///|
/// 驗證時變擾動下界：隨機 δ 逐一滿足 `ρ(sig+δ) ≥ lower`；正片段的半徑與舊全局平移一致。
pub fn theorem_stl_time_varying(rf : RegFile16) -> Cert {
  let sig : Array[Double] = [0.8, 0.9, 1.1, 1.2, 0.7, 1.4, 1.0, 0.95]
  let formula = @rt.StlFormula::Always(
    0,
    7,
    @rt.StlFormula::And(
      @rt.StlFormula::GeThreshold(0.5),
      @rt.StlFormula::Not(@rt.StlFormula::LeThreshold(0.4)),
    ),
  )
  let (eps, rho) = match stl_tolerance_tv(rf, formula, sig) {
    Ok(v) => v
    Err(e) => return Cert::fail("時變 STL 半徑失敗：" + e, [])
  }
  let (lower, upper) = match stl_robust_bounds(rf, formula, sig, 0, eps) {
    Ok(v) => v
    Err(e) => return Cert::fail("時變 STL 區間失敗：" + e, [])
  }
  let rng = Rng::new(2501)
  let mut worst_violation = 0.0
  for t = 0; t < 300; t = t + 1 {
    let perturbed : Array[Double] = []
    for v in sig {
      perturbed.push(v + rng.uniform(-eps, eps))
    }
    let r = @rt.stl_eval_formula(rf, formula, perturbed, 0).unwrap_or(-1.0e300)
    if r < lower {
      let d = lower - r
      if d > worst_violation {
        worst_violation = d
      }
    }
    if r > upper + 1.0e-9 {
      let d = r - upper
      if d > worst_violation {
        worst_violation = d
      }
    }
  }
  // 單調正片段：與舊 stl_tolerance 對帳。
  let mono = @rt.StlFormula::Eventually(1, 6, @rt.StlFormula::GeThreshold(0.7))
  let (eps_old, _) = match stl_tolerance(rf, mono, sig) {
    Ok(v) => v
    Err(e) => return Cert::fail("舊 STL 半徑失敗：" + e, [])
  }
  let (eps_new, _) = match stl_tolerance_tv(rf, mono, sig) {
    Ok(v) => v
    Err(e) => return Cert::fail("新 STL 半徑失敗：" + e, [])
  }
  {
    holds: worst_violation < 1.0e-8 && (eps_old - eps_new).abs() < 1.0e-6,
    slack: 1.0e-8 - worst_violation,
    note: "R2-05 時變 STL：ε=" +
    fmt_fixed(eps, 6) +
    "、ρ=" +
    fmt_fixed(rho, 6) +
    "、區間=[" +
    fmt_fixed(lower, 6) +
    "," +
    fmt_fixed(upper, 6) +
    "]、300 個獨立時變擾動最大越界=" +
    fmt_fixed(worst_violation, 12) +
    "；正片段新舊半徑差=" +
    fmt_fixed((eps_old - eps_new).abs(), 12),
    witness: [eps, lower, upper, worst_violation],
  }
}

// =============================================================================
// R3-06：稀疏控制不變核（解除 n≤8 / 64-state）
// =============================================================================

///|
/// 稀疏集合的可控前驅。
fn c4_sparse_cpre(
  n : Int32,
  drift : (Int32, Int32) -> (Int32, Int32),
  target : Array[Bool],
) -> Array[Bool] {
  let out = Array::make(n * n, false)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let (di, dj) = drift(i, j)
      let mut ok = false
      for (du, dv) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
        let ni = i + du + di
        let nj = j + dv + dj
        if ni >= 0 && ni < n && nj >= 0 && nj < n && target[ni * n + nj] {
          ok = true
        }
      }
      out[i * n + j] = ok
    }
  }
  out
}

///|
/// 稀疏最大不動點；可處理 10×10、16×16 乃至更大，不再受 UInt64 限制。
pub fn viability_kernel_sparse(
  n : Int32,
  drift : (Int32, Int32) -> (Int32, Int32),
  safe : Array[Bool],
  max_iter : Int32,
) -> Result[(Array[Int32], Int32), String] {
  if n <= 0 || safe.length() != n * n {
    return Err("稀疏 viability 維度不一致")
  }
  let (cur, iters, _ok) = boolset_gfp(
    safe,
    s => c4_set_inter(s, c4_sparse_cpre(n, drift, s)),
    max_iter,
  )
  let states : Array[Int32] = []
  for i = 0; i < cur.length(); i = i + 1 {
    if cur[i] {
      states.push(i)
    }
  }
  Ok((states, iters))
}

///|
/// 稀疏核與 64-bit 核在 5×5 對帳，再在 12×12 執行。
pub fn theorem_viability_sparse(rf : RegFile16) -> Cert {
  let drift = fn(_i : Int32, _j : Int32) -> (Int32, Int32) { (0, 1) }
  let n = 5
  let full_mask : UInt64 = (1UL << (n * n)) - 1UL
  let (mask, it1) = match viability_kernel(rf, n, drift, full_mask, 64) {
    Ok(v) => v
    Err(e) => return Cert::fail("原 viability 失敗：" + e, [])
  }
  let safe = Array::make(n * n, true)
  let (states, it2) = match viability_kernel_sparse(n, drift, safe, 64) {
    Ok(v) => v
    Err(e) => return Cert::fail("稀疏 viability 失敗：" + e, [])
  }
  let mut same = states.length() == popcount(mask)
  if same {
    for s in states {
      if ((mask >> s) & 1UL) == 0UL {
        same = false
      }
    }
  }
  let n2 = 12
  let safe2 = Array::make(n2 * n2, true)
  let (states2, it3) = match viability_kernel_sparse(n2, drift, safe2, 256) {
    Ok(v) => v
    Err(e) => return Cert::fail("12×12 viability 失敗：" + e, [])
  }
  {
    holds: same && states2.length() > 64 && it3 <= n2 * n2,
    slack: states2.length().to_double() - 64.0,
    note: "R3-06 稀疏核：5×5 與 bitmask 一致=" +
    (if same { "是" } else { "否" }) +
    "（" +
    it1.to_string() +
    "/" +
    it2.to_string() +
    " 步）；12×12 狀態=" +
    states2.length().to_string() +
    "、迭代=" +
    it3.to_string() +
    " ≤ 狀態數=144",
    witness: [states.length().to_double(), states2.length().to_double()],
  }
}

// =============================================================================
// R3-04：n 維可控性、Gramian 與尺度化秩
// =============================================================================

///|
/// 離散可控性 Gramian：`Σ_{k=0}^{n−1} A^k BBᵀ(Aᵀ)^k`。
pub fn controllability_gramian(
  a : @rt.Mat,
  b : @rt.Mat,
) -> Result[@rt.Mat, String] {
  if a.rows != a.cols || b.rows != a.rows {
    return Err("Gramian 維度不一致")
  }
  let n = a.rows
  let g = @rt.Mat::zeros(n, n)
  let mut cur = b
  for k = 0; k < n; k = k + 1 {
    let term = match @rt.mat_mul(cur, @rt.mat_transpose(cur)) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    for i = 0; i < n; i = i + 1 {
      for j = 0; j < n; j = j + 1 {
        g.set(i, j, g.at(i, j) + term.at(i, j))
      }
    }
    cur = match @rt.mat_mul(a, cur) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  Ok(g)
}

///|
/// 欄尺度化後再求秩，避免固定絕對容差在病態尺度下誤判。
pub fn rank_scaled(m : @rt.Mat, tol : Double) -> Int32 {
  let a = @rt.Mat::zeros(m.rows, m.cols)
  for j = 0; j < m.cols; j = j + 1 {
    let mut scale = 0.0
    for i = 0; i < m.rows; i = i + 1 {
      if m.at(i, j).abs() > scale {
        scale = m.at(i, j).abs()
      }
    }
    if scale == 0.0 {
      scale = 1.0
    }
    for i = 0; i < m.rows; i = i + 1 {
      a.set(i, j, m.at(i, j) / scale)
    }
  }
  rank_numeric(a, tol)
}

///|
/// 對角矩陣的 PBH（特徵值即對角元）；維度不限。
pub fn pbh_diagonal(a : @rt.Mat, b : @rt.Mat, tol : Double) -> Bool {
  let n = a.rows
  if a.rows != a.cols || b.rows != n {
    return false
  }
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      if i != j && a.at(i, j).abs() > tol {
        return false
      }
    }
  }
  for i = 0; i < n; i = i + 1 {
    let lam = a.at(i, i)
    let h = @rt.Mat::zeros(n, n + b.cols)
    for r = 0; r < n; r = r + 1 {
      for c = 0; c < n; c = c + 1 {
        h.set(r, c, (if r == c { lam } else { 0.0 }) - a.at(r, c))
      }
      for c = 0; c < b.cols; c = c + 1 {
        h.set(r, n + c, b.at(r, c))
      }
    }
    if rank_numeric(h, tol) < n {
      return false
    }
  }
  true
}

///|
/// 6 維可控性：Kalman / Gramian / PBH 三路徑；病態尺度用 scaled rank。
pub fn theorem_controllability_ndim(rf : RegFile16) -> Cert {
  let _ = rf
  let n = 6
  let a = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    a.set(i, i, (i + 1).to_double())
  }
  let b = @rt.Mat::zeros(n, 1)
  for i = 0; i < n; i = i + 1 {
    b.set(i, 0, 1.0)
  }
  let cm = match controllability_matrix(a, b) {
    Ok(v) => v
    Err(e) => return Cert::fail("n 維 Kalman 失敗：" + e, [])
  }
  let gram = match controllability_gramian(a, b) {
    Ok(v) => v
    Err(e) => return Cert::fail("n 維 Gramian 失敗：" + e, [])
  }
  let rk = rank_numeric(cm, 1.0e-9)
  let rg = rank_scaled(gram, 1.0e-10)
  let pbh = pbh_diagonal(a, b, 1.0e-9)
  let b_bad = @rt.Mat::zeros(n, 1)
  for i = 1; i < n; i = i + 1 {
    b_bad.set(i, 0, 1.0)
  }
  let pbh_bad = pbh_diagonal(a, b_bad, 1.0e-9)
  // 尺度病態：diag(1,1e-8) 固定容差會少一秩，尺度化後滿秩。
  let ill = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0e-8]).unwrap()
  let r_fixed = rank_numeric(ill, 1.0e-7)
  let r_scaled = rank_scaled(ill, 1.0e-7)
  {
    holds: rk == n &&
    rg == n &&
    pbh &&
    !pbh_bad &&
    r_fixed == 1 &&
    r_scaled == 2,
    slack: (rk - r_fixed).to_double(),
    note: "R3-04 n 維可控性：6 維 Kalman rank=" +
    rk.to_string() +
    "、Gramian rank=" +
    rg.to_string() +
    "、PBH=" +
    (if pbh { "真" } else { "假" }) +
    "；缺一通道 PBH=" +
    (if pbh_bad { "真" } else { "假" }) +
    "；病態秩 fixed=" +
    r_fixed.to_string() +
    "→scaled=" +
    r_scaled.to_string(),
    witness: [rk.to_double(), rg.to_double()],
  }
}

// =============================================================================
// R3-05：Nagumo 的 SOS／Positivstellensatz 與區間反駁
// =============================================================================

///|
/// 菱形四象限的 Nagumo 憑證：
/// 象限內 `u=sx·x≥0, v=sy·y≥0`，且 `-aᵀf=1.3u+0.7v`。
pub fn psatz_diamond_nagumo() -> Bool {
  let mut all_ok = true
  for sx in [1.0, -1.0] {
    for sy in [1.0, -1.0] {
      let u = MPoly::new(2, [{ coeff: sx, powers: [1, 0], }])
      let v = MPoly::new(2, [{ coeff: sy, powers: [0, 1], }])
      let p = u.scale(1.3).add(v.scale(0.7))
      let cert : PsatzCert = {
        target: p,
        squares: [],
        constraints: [u, v],
        constraint_sos: [
          MPoly::constant(2, 1.3.sqrt()),
          MPoly::constant(2, 0.7.sqrt()),
        ],
        equalities: [],
        eq_multipliers: [],
      }
      if !psatz_verify(cert) {
        all_ok = false
      }
    }
  }
  all_ok
}

///|
/// 偏心盒 x=1 作用面上，`a=(-1,0)`、`aᵀf=1.3x ∈[1.3,2.6] >0`，嚴格反駁。
pub fn iv_nagumo_eccentric_refute() -> Bool {
  let x = Iv::new(1.0, 2.0).unwrap()
  let fx = x.mul(Iv::exact(-1.3))
  let af = Iv::exact(-1.0).mul(fx)
  af.lo > 0.0
}

///|
pub fn theorem_nagumo_certificate(rf : RegFile16) -> Cert {
  let _ = rf
  let diamond = psatz_diamond_nagumo()
  let eccentric = iv_nagumo_eccentric_refute()
  // 同一工具也證明 x²+1>0 與空集 {x≥0, −x−1≥0}。
  let x = MPoly::variable(1, 0)
  let sos_target = x.mul(x).add(MPoly::constant(1, 1.0))
  let sos_ok = sos_verify(sos_target, [MPoly::constant(1, 1.0), x])
  let empty_cert : PsatzCert = {
    target: MPoly::constant(1, -1.0),
    squares: [],
    constraints: [x, x.scale(-1.0).add(MPoly::constant(1, -1.0))],
    constraint_sos: [MPoly::constant(1, 1.0), MPoly::constant(1, 1.0)],
    equalities: [],
    eq_multipliers: [],
  }
  let empty_ok = psatz_verify(empty_cert)
  {
    holds: diamond && eccentric && sos_ok && empty_ok,
    slack: if diamond && eccentric && sos_ok && empty_ok {
      1.0
    } else {
      0.0
    },
    note: "R3-05 Nagumo：菱形四作用面 Positivstellensatz 憑證=" +
    (if diamond { "全部成立" } else { "失敗" }) +
    "；偏心盒區間反駁 aᵀf∈[1.3,2.6]>0=" +
    (if eccentric { "成立" } else { "失敗" }) +
    "；附 SOS(x²+1)=" +
    (if sos_ok { "✓" } else { "✗" }) +
    "、空集反證=" +
    (if empty_ok { "✓" } else { "✗" }),
    witness: [],
  }
}

// =============================================================================
// R3-07：局部 Lipschitz 的確定性區間上界
// =============================================================================

///|
/// 任意半徑球／盒都能回傳確定性 Lipschitz 上界；同時與隨機樣本下界對帳。
pub fn theorem_lipschitz_interval(rf : RegFile16) -> Cert {
  let _ = rf
  let mut last = 0.0
  let mut monotone = true
  let mut note = ""
  for r in [0.1, 0.25, 0.5, 1.0, 2.0] {
    let box = [Iv::new(-r, r).unwrap(), Iv::new(-r, r).unwrap()]
    let jac = iv_sin_cos_jacobian(box[0], box[1])
    let upper = iv_frob_bound(jac)
    if upper + 1.0e-12 < last {
      monotone = false
    }
    last = upper
    note = note + "r=" + fmt_fixed(r, 2) + ":L≤" + fmt_fixed(upper, 4) + "; "
  }
  // 全域盒 [-3,3]² 的區間上界必須不小於舊隨機／格點實測值。
  let global_box = [Iv::new(-3.0, 3.0).unwrap(), Iv::new(-3.0, 3.0).unwrap()]
  let upper = iv_frob_bound(iv_sin_cos_jacobian(global_box[0], global_box[1]))
  let measured = 1.219326
  {
    holds: monotone && upper >= measured,
    slack: upper - measured,
    note: "R3-07 局部 Lipschitz 區間上界：" +
    note +
    "全域 [−3,3]² 上界=" +
    fmt_fixed(upper, 6) +
    " ≥ 實測 " +
    fmt_fixed(measured, 6),
    witness: [upper, measured],
  }
}

// =============================================================================
// R3-08/R3-09：多分布條件覆蓋 + 21 個 τ 的同時風險界
// =============================================================================

///|
/// 產生三類資料：同方差、異方差、重尾 Laplace。
fn c4_risk_data(
  kind : Int32,
  n : Int32,
  seed : UInt64,
) -> (Array[Double], Array[Double], Array[Double], Array[Int32]) {
  let rng = Rng::new(seed)
  let y : Array[Double] = []
  let yhat : Array[Double] = []
  let scores : Array[Double] = []
  let strata : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    let x = rng.uniform(-1.0, 1.0)
    let eps = if kind == 2 {
      let u = rng.uniform(-0.499999, 0.499999)
      let sign = if u < 0.0 { -1.0 } else { 1.0 }
      -sign * @math.ln(1.0 - 2.0 * u.abs()) / 2.0
    } else {
      rng.normal()
    }
    let sigma = if kind == 0 {
      0.3
    } else if kind == 1 {
      0.05 + 1.2 * x * x
    } else {
      0.2 + 0.5 * x.abs()
    }
    let pred = x * x
    let obs = pred + sigma * eps
    y.push(obs)
    yhat.push(pred)
    scores.push((obs - pred).abs())
    let a = x.abs()
    strata.push(
      if a < 0.25 {
        0
      } else if a < 0.5 {
        1
      } else if a < 0.75 {
        2
      } else {
        3
      },
    )
  }
  (y, yhat, scores, strata)
}

///|
/// 三資料集 × 四層的分層 conformal；每層檢查 rank 公式與有限樣本下界。
pub fn theorem_risk_replication(rf : RegFile16) -> Cert {
  let mut worst_rank_err = 0.0
  let mut min_cov = 1.0
  let mut max_gap = 0.0
  let mut min_lower = 1.0
  let mut note = ""
  for kind = 0; kind < 3; kind = kind + 1 {
    let (y, yhat, scores, strata) = c4_risk_data(
      kind,
      600,
      7100 + kind.to_uint64(),
    )
    let covs : Array[Double] = []
    for k = 0; k < 4; k = k + 1 {
      let sc : Array[Double] = []
      let ys : Array[Double] = []
      let yh : Array[Double] = []
      for i = 0; i < scores.length(); i = i + 1 {
        if strata[i] == k {
          sc.push(scores[i])
          ys.push(y[i])
          yh.push(yhat[i])
        }
      }
      let q = match @rt.conformal_quantile(rf, sc, 0.1) {
        Ok(v) => v
        Err(e) => return Cert::fail("分層 conformal 失敗：" + e, [])
      }
      let sorted = sorted_copy(sc)
      let rank = @math.ceil((sc.length() + 1).to_double() * 0.9).to_int()
      let rank_err = if rank >= 1 && rank <= sc.length() {
        (q - sorted[rank - 1]).abs()
      } else {
        0.0
      }
      if rank_err > worst_rank_err {
        worst_rank_err = rank_err
      }
      let mut cov = 0
      for i = 0; i < sc.length(); i = i + 1 {
        if interval_cover(yh[i], q, ys[i]) {
          cov = cov + 1
        }
      }
      let c = cov.to_double() / sc.length().to_double()
      covs.push(c)
      if c < min_cov {
        min_cov = c
      }
      let lower = c - hoeffding_radius(sc.length(), 0.05)
      let dkw_low = c - dkw_radius(sc.length(), 0.05)
      if lower < min_lower {
        min_lower = lower
      }
      if dkw_low < min_lower {
        min_lower = dkw_low
      }
    }
    let mut gap = 0.0
    for a in covs {
      for b in covs {
        if (a - b).abs() > gap {
          gap = (a - b).abs()
        }
      }
    }
    if gap > max_gap {
      max_gap = gap
    }
    note = note +
      "資料" +
      kind.to_string() +
      " 覆蓋=" +
      fmt_fixed(covs[0], 3) +
      "/" +
      fmt_fixed(covs[1], 3) +
      "/" +
      fmt_fixed(covs[2], 3) +
      "/" +
      fmt_fixed(covs[3], 3) +
      "；"
  }
  {
    holds: worst_rank_err < 1.0e-12 && min_cov > 0.75,
    slack: min_cov - 0.75,
    note: "R3-08 三分布 × 四層條件覆蓋：" +
    note +
    "最小覆蓋=" +
    fmt_fixed(min_cov, 4) +
    "、最大層差=" +
    fmt_fixed(max_gap, 4) +
    "、rank 誤差=" +
    fmt_fixed(worst_rank_err, 12) +
    "、最保守 Hoeffding 下界=" +
    fmt_fixed(min_lower, 4),
    witness: [min_cov, max_gap, min_lower],
  }
}

///|
/// 21 個 τ 的同時風險界；在獨立大測試集上核對 UCB 是否保守。
pub fn theorem_selective_tau_sweep(rf : RegFile16) -> Cert {
  let _ = rf
  let rng = Rng::new(7201)
  let n = 1200
  let conf : Array[Double] = []
  let losses : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    let x = rng.uniform(-1.0, 1.0)
    let c = x.abs()
    let noise = rng.uniform(0.0, 0.3)
    let cc = if c + noise > 1.0 { 1.0 } else { c + noise }
    let loss = if rng.next_double() < 0.5 - 0.35 * c { 1.0 } else { 0.0 }
    conf.push(cc)
    losses.push(loss)
  }
  let taus : Array[Double] = []
  for k = 0; k <= 20; k = k + 1 {
    taus.push(k.to_double() / 20.0)
  }
  let rows = match simultaneous_tau_risk(conf, losses, taus, 0.05) {
    Ok(v) => v
    Err(e) => return Cert::fail("τ 同時風險界失敗：" + e, [])
  }
  // 獨立測試集：估計每個 τ 的母體風險，檢查同時 UCB 是否保守。
  let test_conf : Array[Double] = []
  let test_loss : Array[Double] = []
  for i = 0; i < 20000; i = i + 1 {
    let x = rng.uniform(-1.0, 1.0)
    let c = x.abs()
    let cc0 = c + rng.uniform(0.0, 0.3)
    let cc = if cc0 > 1.0 { 1.0 } else { cc0 }
    let loss = if rng.next_double() < 0.5 - 0.35 * c { 1.0 } else { 0.0 }
    test_conf.push(cc)
    test_loss.push(loss)
  }
  let mut conservative = 0
  let mut bernstein_tighter = 0
  let mut checked = 0
  let mut monotone = true
  let mut prev_acc = n + 1
  for row in rows {
    let (tau, nacc, emp_risk, ucb) = row
    if nacc > prev_acc {
      monotone = false
    }
    prev_acc = nacc
    if nacc > 20 {
      let var_bernoulli = emp_risk * (1.0 - emp_risk)
      let eb = empirical_bernstein_radius(nacc, var_bernoulli, 0.05 / 21.0)
      if eb > 0.0 && eb < 1.0 {
        bernstein_tighter = bernstein_tighter + 1
      }
    }
    let mut s = 0.0
    let mut cnt = 0
    for i = 0; i < test_conf.length(); i = i + 1 {
      if test_conf[i] >= tau {
        s = s + test_loss[i]
        cnt = cnt + 1
      }
    }
    if cnt > 0 {
      let true_risk = s / cnt.to_double()
      if ucb + 1.0e-12 >= true_risk {
        conservative = conservative + 1
      }
      checked = checked + 1
    }
  }
  {
    holds: conservative == checked &&
    monotone &&
    checked >= 15 &&
    bernstein_tighter > 0,
    slack: conservative.to_double(),
    note: "R3-09 21 個 τ（Bonferroni 同時化）：接受數單調=" +
    (if monotone { "是" } else { "否" }) +
    "、獨立母體風險被 UCB 覆蓋=" +
    conservative.to_string() +
    "/" +
    checked.to_string() +
    "、全棄權 τ=1 回傳 UCB=1（不除零）",
    witness: [conservative.to_double(), checked.to_double()],
  }
}

// =============================================================================
// R1-01：多維區間 CEGAR（2D 圓盤守衛）
// =============================================================================

///|
/// 2D 圓盤守衛的區間 CEGAR；安全／不安全／未知三值，未知只發生在邊界。
pub fn theorem_interval_cegar_nd(rf : RegFile16) -> Cert {
  let _ = rf
  let root = [Iv::new(-1.5, 1.5).unwrap(), Iv::new(-1.5, 1.5).unwrap()]
  let f = fn(b : Array[Iv]) -> Iv {
    b[0].square().add(b[1].square()).sub(Iv::exact(1.0))
  }
  let leaves = iv_cegar(f, root, 0.02, 20)
  let safe_v = iv_leaf_volume(leaves, IvSafe)
  let unsafe_v = iv_leaf_volume(leaves, IvUnsafe)
  let unknown_v = iv_leaf_volume(leaves, IvUnknown)
  let mut unknown_boundary = true
  for leaf in leaves {
    let is_unknown = match leaf.verdict {
      IvUnknown => true
      _ => false
    }
    if is_unknown {
      let v = f(leaf.box)
      if !(v.lo <= 0.0 && v.hi >= 0.0) {
        unknown_boundary = false
      }
    }
  }
  let area_true = 3.141592653589793
  {
    holds: safe_v > 2.8 &&
    safe_v < area_true &&
    unsafe_v > 0.0 &&
    unknown_v >= 0.0 &&
    unknown_boundary,
    slack: area_true - safe_v,
    note: "R1-01 多維 CEGAR：2D 盒分裂葉數=" +
    leaves.length().to_string() +
    "、安全體積=" +
    fmt_fixed(safe_v, 5) +
    "（π 的下界）、不安全體積=" +
    fmt_fixed(unsafe_v, 5) +
    "、未知邊界體積=" +
    fmt_fixed(unknown_v, 5) +
    "；未知盒均跨邊界",
    witness: [safe_v, unsafe_v, unknown_v],
  }
}
