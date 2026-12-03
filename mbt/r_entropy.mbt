///|
/// [REQ-07] 條件香農熵 H(X|Y)、[REQ-08] 熵鏈式法則、
/// [REQ-09] 條件差分熵 h(X|Y)，以及 [REQ-12] 熵域不等式不可判定性。
///
/// 計算機定義：
///   H(X|Y)  = -Σ_{x,y} p(x,y) log₂ p(x|y)  （與 RoB `@rt.cond_entropy` 交叉驗證）
///   h(X|Y)  = h(X,Y) - h(Y)  （微分熵；高斯情形 = ½ ln((2πe)^n det Σ_{X|Y})）
///   h(X)    = ½ ln((2πe)^n det Σ)
/// 推導出的定理（全部以計算驗證，而非引用）：
///   E1 非負性：H(X|Y) ≥ 0（連續情形 h 可為負！這是離散/連續的分水嶺）
///   E2 鏈式法則：H(X,Y) = H(Y) + H(X|Y) = H(X) + H(Y|X)
///   E3 條件化不增熵：H(X|Y) ≤ H(X) ⟺ I(X;Y) ≥ 0
///   E4 對稱差：H(X|Y) - H(Y|X) = H(X) - H(Y)（由 E2 立即得出）
///   E5 差分熵鏈式：h(X,Y) = h(Y) + h(X|Y)
///   E6 Fischer/Hadamard：det Σ ≤ det Σ_XX · det Σ_YY ⟺ h(X|Y) ≤ h(X)
///   E7 線性變換平移：h(AX) = h(X) + ln|det A|
///   E8 DPI：X→Y→Z 馬可夫 ⇒ I(X;Z) ≤ I(X;Y)（以 @rt.dpi_verify 認證）
///   E9 Ingleton 非 Shannon 型：Shannon 型不等式全成立，Ingleton 差卻為負
///   E10 熵域非多面體（Matúš）：可數無窮族線性不等式才可能刻畫 Γ̄₄，
///       因此本模組以「不等式族探測器」而非「有限清單」實作 —— 見 `region_scan`

///|
/// 2×2 轉置（行優先）—— 用於把 RoB 的 H(row|col) 轉成 H(col|row)
pub fn joint_transpose(j : JointDist) -> JointDist {
  let probs = Array::make(j.nx * j.ny, 0.0)
  for x = 0; x < j.nx; x = x + 1 {
    for y = 0; y < j.ny; y = y + 1 {
      probs[y * j.nx + x] = j.probs[x * j.ny + y]
    }
  }
  { nx: j.ny, ny: j.nx, probs, }
}

///|
/// [REQ-07] H(X|Y)：以「轉置 + RoB 官方實作」精確計算，避免自寫一份而失去交叉驗證價值
pub fn cond_entropy_xy(rf : RegFile16, j : JointDist) -> Double {
  @rt.cond_entropy(rf, joint_transpose(j))
}

///|
/// H(Y|X)：直接呼叫 RoB（其 nx 為「給定」變數）
pub fn cond_entropy_yx(rf : RegFile16, j : JointDist) -> Double {
  @rt.cond_entropy(rf, j)
}

///|
/// **E2 + E4 計算認證**：鏈式法則與對稱差
#derive(Debug)
pub(all) struct ChainCert {
  h_xy : Double
  h_x : Double
  h_y : Double
  h_x_given_y : Double
  h_y_given_x : Double
  chain_res_x : Double
  chain_res_y : Double
  symmetry_gap : Double
  mutual_info : Double
}

///|
/// 對任意離散聯合分布計算 E2/E4，全部以 RoB 執行期為基準
pub fn chain_cert(rf : RegFile16, j : JointDist) -> ChainCert {
  let h_xy = @rt.joint_entropy(j)
  let h_x = @rt.shannon_entropy(@rt.joint_marginal_x(j))
  let h_y = @rt.shannon_entropy(@rt.joint_marginal_y(j))
  let h_x_y = cond_entropy_xy(rf, j)
  let h_y_x = cond_entropy_yx(rf, j)
  let mi = @rt.mutual_info(rf, j)
  {
    h_xy,
    h_x,
    h_y,
    h_x_given_y: h_x_y,
    h_y_given_x: h_y_x,
    chain_res_x: (h_xy - (h_y + h_x_y)).abs(),
    chain_res_y: (h_xy - (h_x + h_y_x)).abs(),
    symmetry_gap: h_x_y - h_y_x - (h_x - h_y),
    mutual_info: mi,
  }
}

///|
/// **E1 非負性定理**：任意離散聯合分布上 H(X|Y) ≥ 0 且 H(Y|X) ≥ 0
pub fn theorem_cond_entropy_nonneg(rf : RegFile16) -> Cert {
  let j = @rt.joint_dist_new(rf, 3, 4, [
    0.1, 0.05, 0.2, 0.0, 0.15, 0.0, 0.1, 0.05, 0.02, 0.03, 0.0, 0.3,
  ]).unwrap()
  let c = chain_cert(rf, j)
  let slack = if c.h_x_given_y < c.h_y_given_x {
    c.h_x_given_y
  } else {
    c.h_y_given_x
  }
  Cert::with_slack(slack, "E1 H(X|Y)=" + fmt_fixed(c.h_x_given_y, 6) + " ≥ 0")
}

///|
/// **E2 鏈式法則定理**（兩個方向）
pub fn theorem_chain_rule(rf : RegFile16) -> Cert {
  let j = @rt.joint_dist_new(rf, 3, 3, [
    0.2, 0.1, 0.0, 0.05, 0.25, 0.1, 0.0, 0.05, 0.25,
  ]).unwrap()
  let c = chain_cert(rf, j)
  let err = if c.chain_res_x > c.chain_res_y {
    c.chain_res_x
  } else {
    c.chain_res_y
  }
  Cert::with_slack(
    1.0e-12 - err,
    "E2 H(X,Y)=H(Y)+H(X|Y) 殘差=" + fmt_fixed(err, 15),
  )
}

///|
/// **E4 對稱差定理**：H(X|Y) - H(Y|X) = H(X) - H(Y)
pub fn theorem_cond_entropy_symmetry(rf : RegFile16) -> Cert {
  let j = @rt.joint_dist_new(rf, 2, 5, [
    0.1, 0.2, 0.0, 0.05, 0.15, 0.0, 0.1, 0.2, 0.0, 0.2,
  ]).unwrap()
  let c = chain_cert(rf, j)
  Cert::with_slack(
    1.0e-12 - c.symmetry_gap.abs(),
    "E4 gap=" + fmt_fixed(c.symmetry_gap, 15),
  )
}

///|
/// **E3 條件化不增熵**：H(X|Y) ≤ H(X) ⟺ I(X;Y) ≥ 0
pub fn theorem_conditioning_reduces(rf : RegFile16) -> Cert {
  let j = @rt.joint_dist_new(rf, 4, 4, [
    0.1, 0.0, 0.0, 0.05, 0.0, 0.15, 0.05, 0.0, 0.0, 0.05, 0.2, 0.0, 0.05, 0.0, 0.0,
    0.35,
  ]).unwrap()
  let c = chain_cert(rf, j)
  let slack = c.h_x - c.h_x_given_y
  {
    holds: slack >= -1.0e-12 && c.mutual_info >= -1.0e-12,
    slack,
    note: "E3 I(X;Y)=" +
    fmt_fixed(c.mutual_info, 6) +
    " ≥ 0 ⇒ H(X|Y) ≤ H(X)",
    witness: [],
  }
}

///|
/// **E8 資料處理不等式（DPI）**：以馬可夫鏈 X → Y → Z 構造三次，驗證 I(X;Z) ≤ I(X;Y)
pub fn theorem_dpi(rf : RegFile16) -> Cert {
  // X → Y → Z：p(x,y,z) 由 p(x)p(y|x)p(z|y)。取 X∈{0,1}, Y∈{0,1}, Z∈{0,1}
  let px = [0.6, 0.4]
  let pyx = [[0.9, 0.1], [0.2, 0.8]]
  let pzy = [[0.7, 0.3], [0.4, 0.6]]
  let pxy : Array[Double] = []
  let pxz : Array[Double] = []
  for x = 0; x < 2; x = x + 1 {
    for y = 0; y < 2; y = y + 1 {
      pxy.push(px[x] * pyx[x][y])
    }
    // X 與 Z 的邊際：邊緣化 Y
    let mut pz0 = 0.0
    let mut pz1 = 0.0
    for y = 0; y < 2; y = y + 1 {
      pz0 = pz0 + pyx[x][y] * pzy[y][0]
      pz1 = pz1 + pyx[x][y] * pzy[y][1]
    }
    pxz.push(px[x] * pz0)
    pxz.push(px[x] * pz1)
  }
  let j_xy = @rt.joint_dist_new(rf, 2, 2, pxy).unwrap()
  let j_xz = @rt.joint_dist_new(rf, 2, 2, pxz).unwrap()
  let i_xy = @rt.mutual_info(rf, j_xy)
  let i_xz = @rt.mutual_info(rf, j_xz)
  let note = "E8 I(X;Z)=" +
    fmt_fixed(i_xz, 6) +
    " ≤ I(X;Y)=" +
    fmt_fixed(i_xy, 6)
  match @rt.dpi_verify(rf, i_xy, i_xz, 1.0e-9) {
    Ok(margin) => Cert::with_slack(margin, note)
    Err(msg) => Cert::fail("E8 失敗: " + msg, [])
  }
}

///|
/// 多維高斯：h = ½ ln((2πe)^n det Σ)
pub fn gaussian_entropy(dim : Int32, cov : @rt.Mat) -> Result[Double, String] {
  if cov.rows != dim || cov.cols != dim {
    return Err("協方差矩陣維度不符")
  }
  let det = match mat_det_1(cov) {
    Ok(d) => d
    Err(e) => return Err(e)
  }

  if det <= 0.0 {
    return Err("協方差矩陣必須正定（det ≤ 0 或奇異）")
  }
  let n = dim.to_double()
  Ok(
    0.5 *
    (n * @math.ln(2.0 * 3.141592653589793 * 2.718281828459045) + @math.ln(det)),
  )
}

///|
/// 以高斯消去法算行列式（附部分選主元）；維度上限 4，避免引入大型依賴
pub fn mat_det_1(m : @rt.Mat) -> Result[Double, String] {
  let n = m.rows
  if n != m.cols || n <= 0 || n > 4 {
    return Err("det 僅支援 1..4 階方陣")
  }
  let a = Array::make(n * n, 0.0)
  for i = 0; i < n * n; i = i + 1 {
    a[i] = m.data[i]
  }
  let mut det = 1.0
  for c = 0; c < n; c = c + 1 {
    let mut piv = c
    let mut best = a[c * n + c].abs()
    for r = c + 1; r < n; r = r + 1 {
      let v = a[r * n + c].abs()
      if v > best {
        best = v
        piv = r
      }
    }
    if best < 1.0e-15 {
      return Ok(0.0)
    }
    if piv != c {
      for k = 0; k < n; k = k + 1 {
        let tmp = a[c * n + k]
        a[c * n + k] = a[piv * n + k]
        a[piv * n + k] = tmp
      }
      det = -det
    }
    det = det * a[c * n + c]
    for r = c + 1; r < n; r = r + 1 {
      let f = a[r * n + c] / a[c * n + c]
      for k = c; k < n; k = k + 1 {
        a[r * n + k] = a[r * n + k] - f * a[c * n + k]
      }
    }
  }
  Ok(det)
}

///|
/// 2×2 分塊 Schur 補：Σ_{X|Y} = Σ_XX - Σ_XY Σ_YY⁻¹ Σ_YX
/// （回傳 2×2 或 1×1，直接以公式手算以便零依賴）
pub fn schur_complement_2x2(
  sxx : Array[Double],
  sxy : Array[Double],
  syy : Array[Double],
) -> Result[Array[Double], String] {
  // 全為 2×2 行優先
  if sxx.length() != 4 || sxy.length() != 4 || syy.length() != 4 {
    return Err("Schur 補需要三個 2×2 矩陣")
  }
  let det = syy[0] * syy[3] - syy[1] * syy[2]
  if det.abs() < 1.0e-15 {
    return Err("Σ_YY 奇異")
  }
  // inv(syy)
  let i00 = syy[3] / det
  let i01 = -syy[1] / det
  let i10 = -syy[2] / det
  let i11 = syy[0] / det
  // m = sxy * inv(syy)  (2×2)
  let m00 = sxy[0] * i00 + sxy[1] * i10
  let m01 = sxy[0] * i01 + sxy[1] * i11
  let m10 = sxy[2] * i00 + sxy[3] * i10
  let m11 = sxy[2] * i01 + sxy[3] * i11
  // result = sxx - m * syx ，其中 syx = sxy^T
  let r00 = sxx[0] - (m00 * sxy[0] + m01 * sxy[1])
  let r01 = sxx[1] - (m00 * sxy[2] + m01 * sxy[3])
  let r10 = sxx[2] - (m10 * sxy[0] + m11 * sxy[1])
  let r11 = sxx[3] - (m10 * sxy[2] + m11 * sxy[3])
  Ok([r00, r01, r10, r11])
}

///|
/// [REQ-09] **E5 差分熵鏈式法則**：h(X,Y) = h(Y) + h(X|Y)，
/// 其中 h(X|Y) = ½ ln((2πe)^n det Σ_{X|Y})。
#derive(Debug)
pub(all) struct DiffChainCert {
  h_joint : Double
  h_x : Double
  h_y : Double
  h_x_given_y : Double
  chain_residual : Double
  conditioning_gain : Double
  cond_is_negative : Bool
}

///|
/// 對 4 維高斯（X 為前 2 維、Y 為後 2 維）計算 E5/E6
pub fn diff_chain_cert(cov : @rt.Mat) -> Result[DiffChainCert, String] {
  if cov.rows != 4 || cov.cols != 4 {
    return Err(
      "需要 4×4 協方差矩陣（X 佔前 2 維、Y 佔後 2 維）",
    )
  }
  let sxx : Array[Double] = [
    cov.at(0, 0),
    cov.at(0, 1),
    cov.at(1, 0),
    cov.at(1, 1),
  ]
  let sxy : Array[Double] = [
    cov.at(0, 2),
    cov.at(0, 3),
    cov.at(1, 2),
    cov.at(1, 3),
  ]
  let syy : Array[Double] = [
    cov.at(2, 2),
    cov.at(2, 3),
    cov.at(3, 2),
    cov.at(3, 3),
  ]
  let schur = match schur_complement_2x2(sxx, sxy, syy) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let sxx_mat = @rt.Mat::new(2, 2, sxx).unwrap()
  let syy_mat = @rt.Mat::new(2, 2, syy).unwrap()
  let schur_mat = @rt.Mat::new(2, 2, schur).unwrap()
  let h_joint = match gaussian_entropy(4, cov) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let h_x = match gaussian_entropy(2, sxx_mat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let h_y = match gaussian_entropy(2, syy_mat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let h_cond = match gaussian_entropy(2, schur_mat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok({
    h_joint,
    h_x,
    h_y,
    h_x_given_y: h_cond,
    chain_residual: (h_joint - (h_y + h_cond)).abs(),
    conditioning_gain: h_x - h_cond,
    cond_is_negative: h_cond < 0.0,
  })
}

///|
/// **E5 差分熵鏈式法則定理**
pub fn theorem_diff_chain() -> Cert {
  let cov = @rt.Mat::new(4, 4, [
    2.0, 0.6, 0.4, 0.1, 0.6, 1.5, 0.2, 0.3, 0.4, 0.2, 1.8, 0.5, 0.1, 0.3, 0.5, 1.2,
  ]).unwrap()
  match diff_chain_cert(cov) {
    Ok(c) =>
      Cert::with_slack(
        1.0e-12 - c.chain_residual,
        "E5 h(X,Y)=h(Y)+h(X|Y) 殘差=" + fmt_fixed(c.chain_residual, 15),
      )
    Err(e) => Cert::fail("E5 失敗: " + e, [])
  }
}

///|
/// **E6 Fischer 不等式（Hadamard 推廣）**：det Σ ≤ det Σ_XX · det Σ_YY
/// ⟺ h(X|Y) ≤ h(X)（連續版的「條件化不增熵」）
pub fn theorem_fischer() -> Cert {
  let cov = @rt.Mat::new(4, 4, [
    1.0, 0.2, 0.7, 0.0, 0.2, 0.9, 0.1, 0.6, 0.7, 0.1, 1.1, 0.3, 0.0, 0.6, 0.3, 1.3,
  ]).unwrap()
  match diff_chain_cert(cov) {
    Ok(c) =>
      Cert::with_slack(
        c.conditioning_gain,
        "E6 h(X)=" +
        fmt_fixed(c.h_x, 6) +
        " ≥ h(X|Y)=" +
        fmt_fixed(c.h_x_given_y, 6) +
        "（Fischer）",
      )
    Err(e) => Cert::fail("E6 失敗: " + e, [])
  }
}

///|
/// **E1' 連續熵可為負**：高斯 N(0, σ²) 的 h = ½ ln(2πeσ²) < 0 ⟺ σ² < 1/(2πe)。
/// 這是離散熵（恆 ≥ 0）與微分熵的根本差異 —— 差分熵不是「不確定度的量」而是
/// 「相對於單位體積的資訊量」；排除了「把 h 當 H 用」這類常見誤用。
pub fn theorem_diff_entropy_negative() -> Cert {
  let small = gaussian_entropy(1, @rt.Mat::new(1, 1, [0.01]).unwrap()).unwrap()
  let large = gaussian_entropy(1, @rt.Mat::new(1, 1, [4.0]).unwrap()).unwrap()
  let threshold = 1.0 / (2.0 * 3.141592653589793 * 2.718281828459045)
  {
    holds: small < 0.0 && large > 0.0,
    slack: -small,
    note: "E1' h(σ²=0.01)=" +
    fmt_fixed(small, 4) +
    " < 0 < h(σ²=4)=" +
    fmt_fixed(large, 4) +
    "（臨界 σ²=1/2πe≈" +
    fmt_fixed(threshold, 6) +
    "）",
    witness: [small, large],
  }
}

///|
/// **E7 線性變換平移定理**：h(AX) = h(X) + ln|det A|（以 2 維高斯驗證）
pub fn theorem_linear_transform_shift() -> Cert {
  let sx = @rt.Mat::new(2, 2, [1.0, 0.3, 0.3, 2.0]).unwrap()
  let a = @rt.Mat::new(2, 2, [1.5, 0.2, -0.4, 0.9]).unwrap()
  let ax = @rt.mat_mul(a, sx).unwrap()
  // Σ_{AX} = A Σ_X Aᵀ
  let at = @rt.mat_transpose(a)
  let asa = @rt.mat_mul(ax, at).unwrap()
  let hx = gaussian_entropy(2, sx).unwrap()
  let hax = gaussian_entropy(2, asa).unwrap()
  let deta = mat_det_1(a).unwrap()
  let predicted = hx + @math.ln(deta.abs())
  let err = (hax - predicted).abs()
  Cert::with_slack(
    1.0e-10 - err,
    "E7 h(AX)-h(X)=" +
    fmt_fixed(hax - hx, 6) +
    " vs ln|det A|=" +
    fmt_fixed(@math.ln(deta.abs()), 6) +
    " err=" +
    fmt_fixed(err, 12),
  )
}

///|
/// **E9 Shannon 型不等式全數成立探測器**：
/// 枚舉全部基本不等式（單調性 H(S∪{i}) ≥ H(S)、次模性 H(S)+H(T) ≥ H(S∪T)+H(S∩T)），
/// 回傳最小裕度。若 > 0 而 Ingleton 差 < 0，即得「Ingleton 非 Shannon 型」的計算見證。
#derive(Debug)
pub(all) struct RegionProbe {
  min_monotone_slack : Double
  min_submodular_slack : Double
  ingleton_diff : Double
  ingleton_score : Double
  zhang_yeung_slack : Double
  classified_non_shannon : Bool
}

///|
pub fn region_probe(ev : SumEv) -> RegionProbe {
  let size = 1 << ev.n
  let mut min_mono = 1.0e300
  let mut min_sub = 1.0e300
  for s = 0; s < size; s = s + 1 {
    for i = 0; i < ev.n; i = i + 1 {
      if (s & (1 << i)) == 0 {
        let slack = ev.entropy(s | (1 << i)) - ev.entropy(s)
        if slack < min_mono {
          min_mono = slack
        }
      }
    }
  }
  for s = 0; s < size; s = s + 1 {
    for t = 0; t < size; t = t + 1 {
      let slack = ev.entropy(s) +
        ev.entropy(t) -
        ev.entropy(s | t) -
        ev.entropy(s & t)
      if slack < min_sub {
        min_sub = slack
      }
    }
  }
  let ings = if ev.n >= 4 {
    ev.ingleton_diff(0b0001, 0b0010, 0b0100, 0b1000)
  } else {
    0.0
  }
  let score = if ev.n >= 4 {
    ev.ingleton_score(0b0001, 0b0010, 0b0100, 0b1000)
  } else {
    0.0
  }
  let zy = if ev.n >= 4 {
    ev.zhang_yeung_slack(0b0001, 0b0010, 0b0100, 0b1000)
  } else {
    0.0
  }
  {
    min_monotone_slack: min_mono,
    min_submodular_slack: min_sub,
    ingleton_diff: ings,
    ingleton_score: score,
    zhang_yeung_slack: zy,
    classified_non_shannon: min_mono >= -1.0e-9 &&
    min_sub >= -1.0e-9 &&
    ings < -1.0e-9 &&
    zy >= -1.0e-9,
  }
}

///|
/// Dougherty–Freiling–Zeger 四原子分布族（參數 t ∈ [0, 0.5]）：
///   p(0000)=0.5-t, p(1111)=0.5-t, p(0101)=t, p(0110)=t
/// t = 0.15 即最小 Ingleton 分數 ≈ -0.0894 的著名例子。
pub fn dfz_family(t : Double) -> Result[SumEv, String] {
  if t < 0.0 || t > 0.5 {
    return Err("參數 t 必須位於 [0, 0.5]")
  }
  let atoms : Array[Int32] = [0b0000, 0b1111, 0b1010, 0b0110]
  let ws : Array[Double] = [0.5 - t, 0.5 - t, t, t]
  SumEv::from_atoms(4, atoms, ws)
}

///|
/// **E9 定理**：在 t=0.15 的分布上，Shannon 型全成立、Ingleton 為負
pub fn theorem_ingleton_not_shannon() -> Cert {
  match dfz_family(0.15) {
    Ok(ev) => {
      let p = region_probe(ev)
      {
        holds: p.classified_non_shannon,
        slack: p.min_submodular_slack,
        note: "E9 min(單調)=" +
        fmt_fixed(p.min_monotone_slack, 9) +
        " min(次模)=" +
        fmt_fixed(p.min_submodular_slack, 9) +
        " Ingleton=" +
        fmt_fixed(p.ingleton_diff, 6) +
        " ZY=" +
        fmt_fixed(p.zhang_yeung_slack, 6),
        witness: [p.ingleton_score],
      }
    }
    Err(e) => Cert::fail("E9: " + e, [])
  }
}

///|
/// **E10 熵域「非多面體」的計算呈現**（Matúš 2007）：
/// 由於 Γ̄ₙ (n ≥ 4) 不是多面體，任何有限的不等式清單都不完備。
/// 本函式以 t 掃描給出 Ingleton 分數曲線，並回傳 (t, score) 序列，
/// 讓「邊界是彎的 ⇒ 不可能由有限線性不等式刻畫」變成可觀察的數值現象。
pub fn region_scan(samples : Int32) -> Array[(Double, Double)] {
  let out : Array[(Double, Double)] = []
  let mut i = 0
  while i <= samples {
    let t = 0.5 * i.to_double() / samples.to_double()
    match dfz_family(t) {
      Ok(ev) => out.push((t, ev.ingleton_score(0b0001, 0b0010, 0b0100, 0b1000)))
      Err(_) => ()
    }
    i = i + 1
  }
  out
}

///|
/// 掃描中最小的 Ingleton 分數（(t*, score*)）
pub fn region_min_score(samples : Int32) -> (Double, Double) {
  let pts = region_scan(samples)
  let mut best_t = 0.0
  let mut best = 0.0
  let mut first = true
  for p in pts {
    let (t, s) = p
    if first || s < best {
      best = s
      best_t = t
      first = false
    }
  }
  (best_t, best)
}

///|
/// **E11 熵域凸性定理**：λh₁ + (1−λ)h₂ 仍為熵向量（時間共享），
/// 且 Ingleton 差在凸組合下滿足 d(λ) = λd₁ + (1−λ)d₂（線性）。
/// 由於 d₁ < 0 且 d₂ = 0，對所有 λ > 0 皆有 d(λ) < 0 ⇒ 違反 Ingleton 的集合是「開放錐」。
pub fn theorem_entropy_region_convex() -> Cert {
  let neg = match dfz_family(0.15) {
    Ok(v) => v
    Err(_) => return Cert::fail("E11 建構失敗", [])
  }
  // 完全獨立的四變數（d = 0）
  let indep = match
    SumEv::from_atoms(
      4,
      [
        0b0000, 0b0001, 0b0010, 0b0011, 0b0100, 0b0101, 0b0110, 0b0111, 0b1000, 0b1001,
        0b1010, 0b1011, 0b1100, 0b1101, 0b1110, 0b1111,
      ],
      [
        0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625,
        0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625,
      ],
    ) {
    Ok(v) => v
    Err(_) => return Cert::fail("E11 獨立分布建構失敗", [])
  }
  let d_neg = neg.ingleton_diff(0b0001, 0b0010, 0b0100, 0b1000)
  let d_ind = indep.ingleton_diff(0b0001, 0b0010, 0b0100, 0b1000)
  let mut ok = true
  let mut worst = 0.0
  for k = 1; k < 10; k = k + 1 {
    let lam = k.to_double() / 10.0
    let mix = neg.convex_mix(indep, lam)
    let d_mix = mix.ingleton_diff(0b0001, 0b0010, 0b0100, 0b1000)
    let predicted = lam * d_neg + (1.0 - lam) * d_ind
    let err = (d_mix - predicted).abs()
    if err > worst {
      worst = err
    }
    if err > 1.0e-12 {
      ok = false
    }
    // 時間共享的熵向量必為「幾乎熵向量」：Shannon 型不等式仍成立
    let probe = region_probe(mix)
    if probe.min_submodular_slack < -1.0e-9 {
      ok = false
    }
  }
  {
    holds: ok,
    slack: 1.0e-12 - worst,
    note: "E11 熵域凸性：d(λ)=λd₁+(1−λ)d₂ 誤差=" +
    fmt_fixed(worst, 15) +
    "；d₁=" +
    fmt_fixed(d_neg, 4) +
    " < 0 ⇒ 違反區為開放錐",
    witness: [d_neg, d_ind],
  }
}

///|
/// **E12 三元互動資訊可為負**：I(A;B;C) = H(A)+H(B)+H(C)−H(AB)−H(AC)−H(BC)+H(ABC)。
/// 以「兩兩獨立、三者完全耦合」的分布（XOR 型：C = A ⊕ B，A,B 獨立擲幣）
/// 得 I(A;B) = I(A;C) = I(B;C) = 0 且 I(A;B;C) = −1。
/// 這說明「互資訊」不能天真地推廣到三個以上變數（負互動 = 協同資訊）。
pub fn theorem_triple_interaction_negative() -> Cert {
  // 原子：(A,B) ∈ {00,01,10,11} 各 1/4，C = A xor B
  // 位元: 0→A, 1→B, 2→C
  let atoms : Array[Int32] = [0b000, 0b011, 0b101, 0b110]
  let ws : Array[Double] = [0.25, 0.25, 0.25, 0.25]
  match SumEv::from_atoms(3, atoms, ws) {
    Ok(ev) => {
      let triple = ev.triple_mi(0b001, 0b010, 0b100)
      let pair = ev.mutual_info(0b001, 0b010)
      {
        holds: near(triple, -1.0, 1.0e-9) && near(pair, 0.0, 1.0e-9),
        slack: -triple,
        note: "E12 XOR 分布: I(A;B)=" +
        fmt_fixed(pair, 6) +
        "、I(A;B;C)=" +
        fmt_fixed(triple, 6) +
        "（負互動 ⇒ 協同資訊，互資訊不可天真推廣）",
        witness: [triple],
      }
    }
    Err(e) => Cert::fail("E12 " + e, [])
  }
}

///|
/// **E13 熵向量的 L1 度量三角不等式**：以 3 個分布檢查 d(h₁,h₃) ≤ d(h₁,h₂)+d(h₂,h₃)。
/// 這是「熵向量空間」作為度量空間的基本性質（用於比較不同編碼/量化的資訊代價）。
pub fn theorem_entropy_metric() -> Cert {
  let a = match dfz_family(0.15) {
    Ok(v) => v
    Err(_) => return Cert::fail("E13 a", [])
  }
  let b = match dfz_family(0.30) {
    Ok(v) => v
    Err(_) => return Cert::fail("E13 b", [])
  }
  let c = match dfz_family(0.05) {
    Ok(v) => v
    Err(_) => return Cert::fail("E13 c", [])
  }
  let d13 = a.dist_l1(c)
  let d12 = a.dist_l1(b)
  let d23 = b.dist_l1(c)
  Cert::with_slack(
    d12 + d23 - d13,
    "E13 L1 三角不等式: d(a,c)=" +
    fmt_fixed(d13, 6) +
    " ≤ d(a,b)+d(b,c)=" +
    fmt_fixed(d12 + d23, 6),
  )
}

///|
/// **E14 位元原子輸入 API 的正確性**：`from_bits` 與 `from_atoms` 必須給出同一個熵向量
/// （雙實作差異測試，避免手工位元操作錯誤）。
pub fn theorem_from_bits_equivalence() -> Cert {
  let by_atoms = match dfz_family(0.15) {
    Ok(v) => v
    Err(_) => return Cert::fail("E14", [])
  }
  let by_bits = match
    SumEv::from_bits([
      ([false, false, false, false], 0.35),
      ([true, true, true, true], 0.35),
      ([false, true, false, true], 0.15),
      ([false, true, true, false], 0.15),
    ]) {
    Ok(v) => v
    Err(_) => return Cert::fail("E14 from_bits", [])
  }
  let d = by_atoms.dist_l1(by_bits)
  Cert::with_slack(
    1.0e-15 - d,
    "E14 from_bits ≡ from_atoms，L1 差=" + fmt_fixed(d, 18),
  )
}

///|
/// 熵相關定理套件
pub fn entropy_theorem_suite(rf : RegFile16) -> Array[Cert] {
  [
    theorem_cond_entropy_nonneg(rf),
    theorem_chain_rule(rf),
    theorem_cond_entropy_symmetry(rf),
    theorem_conditioning_reduces(rf),
    theorem_dpi(rf),
    theorem_diff_chain(),
    theorem_fischer(),
    theorem_diff_entropy_negative(),
    theorem_linear_transform_shift(),
    theorem_ingleton_not_shannon(),
    theorem_entropy_region_convex(),
    theorem_triple_interaction_negative(),
    theorem_entropy_metric(),
    theorem_from_bits_equivalence(),
  ]
}
