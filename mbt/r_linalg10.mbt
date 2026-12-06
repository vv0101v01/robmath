///|
/// 第十輪共用線性代數基座（名詞 103–119 共同依賴）。
///
/// 設計原則：
/// - 只放「多個名詞會共用」的最小算子，避免各檔重複實作造成技術債：
///   跡、Frobenius 內積、向量加減縮放、交換律/結合律數值檢查、Sylvester 解、
///   列正交化投影、上三角投影、Jacobian 有限差分、對稱化、行列式（≤16 階）、
///   轉移核檢查、行隨機平均與列 L1 距離。
/// - 一切回傳 `Result` 或明確的布林/數值，呼叫者負責驗證維度與有限性。
/// - 浮點運算不具區間向外舍入保證；本層只提供「有限誤差的數值見證」，
///   不得宣稱一般實數精確算術。

///|
/// 跡（方陣對角線和）；非方陣回傳 Err。
pub fn trace10(m : @rt.Mat) -> Result[Double, String] {
  if m.rows != m.cols {
    return Err("跡僅定義於方陣")
  }
  let mut acc = 0.0
  for i = 0; i < m.rows; i = i + 1 {
    acc = acc + m.at(i, i)
  }
  Ok(acc)
}

///|
/// Frobenius 內積 ⟨A,B⟩ = Σ A_ij B_ij；維度不符回傳 Err。
pub fn inner_fro10(a : @rt.Mat, b : @rt.Mat) -> Result[Double, String] {
  if a.rows != b.rows || a.cols != b.cols {
    return Err("Frobenius 內積維度不匹配")
  }
  let mut acc = 0.0
  for i = 0; i < a.data.length(); i = i + 1 {
    acc = acc + a.data[i] * b.data[i]
  }
  Ok(acc)
}

///|
/// 向量加減縮放：out = αa + βb（同維度）。
pub fn vaxpy10(
  alpha : Double,
  a : Array[Double],
  beta : Double,
  b : Array[Double],
) -> Result[Array[Double], String] {
  if a.length() != b.length() {
    return Err("vaxpy10 維度不匹配")
  }
  let out : Array[Double] = Array::make(a.length(), 0.0)
  for i = 0; i < a.length(); i = i + 1 {
    out[i] = alpha * a[i] + beta * b[i]
  }
  Ok(out)
}

///|
/// 純量乘：α·A。
pub fn mat_scale10(alpha : Double, a : @rt.Mat) -> @rt.Mat {
  let out = @rt.Mat::zeros(a.rows, a.cols)
  for i = 0; i < a.data.length(); i = i + 1 {
    out.data[i] = alpha * a.data[i]
  }
  out
}

///|
/// 向量差的最大絕對值（∞-範數），用於誤差回報。
pub fn vinf10(a : Array[Double], b : Array[Double]) -> Double {
  let mut best = 0.0
  let n = if a.length() < b.length() { a.length() } else { b.length() }
  for i = 0; i < n; i = i + 1 {
    let d = (a[i] - b[i]).abs()
    if d > best {
      best = d
    }
  }
  if a.length() != b.length() {
    1.0e300
  } else {
    best
  }
}

///|
/// 交換律數值殘差：‖A·B − B·A‖_F / max(1, ‖A·B‖_F)，維度需皆為方陣且可乘。
pub fn commutator_res10(a : @rt.Mat, b : @rt.Mat) -> Result[Double, String] {
  if a.rows != a.cols || b.rows != b.cols || a.rows != b.rows {
    return Err("交換律檢查需同階方陣")
  }
  let ab = match @rt.mat_mul(a, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let ba = match @rt.mat_mul(b, a) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let d = match @rt.mat_sub(ab, ba) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let num = @rt.mat_frob_norm(d)
  let den = if @rt.mat_frob_norm(ab) > 1.0 {
    @rt.mat_frob_norm(ab)
  } else {
    1.0
  }
  Ok(num / den)
}

///|
/// 結合律數值殘差：‖(AB)C − A(BC)‖_F / max(1, ‖(AB)C‖_F)。
pub fn assoc_res10(
  a : @rt.Mat,
  b : @rt.Mat,
  c : @rt.Mat,
) -> Result[Double, String] {
  let ab = match @rt.mat_mul(a, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let bc = match @rt.mat_mul(b, c) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let l = match @rt.mat_mul(ab, c) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let r = match @rt.mat_mul(a, bc) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let d = match @rt.mat_sub(l, r) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let den = if @rt.mat_frob_norm(l) > 1.0 { @rt.mat_frob_norm(l) } else { 1.0 }
  Ok(@rt.mat_frob_norm(d) / den)
}

///|
/// 對稱部分 (M + Mᵀ)/2。
pub fn symmetrize10(m : @rt.Mat) -> Result[@rt.Mat, String] {
  if m.rows != m.cols {
    return Err("對稱化需方陣")
  }
  let t = @rt.mat_transpose(m)
  let s = match @rt.mat_add(m, t) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(mat_scale10(0.5, s))
}

///|
/// Sylvester 方程式 A X + X B = C 的解（Kronecker 向量化 + 高斯消去）。
/// 維度：A 為 n×n、B 為 m×m、C 為 n×m ⇒ X 為 n×m。
/// 前提：I_m⊗A + Bᵀ⊗I_n 非奇異（譜可分）；奇異即回傳 Err（不假裝有解）。
pub fn sylvester_solve10(
  a : @rt.Mat,
  b : @rt.Mat,
  c : @rt.Mat,
) -> Result[@rt.Mat, String] {
  if a.rows != a.cols || b.rows != b.cols {
    return Err("Sylvester 需方陣 A、B")
  }
  let n = a.rows
  let m = b.rows
  if c.rows != n || c.cols != m {
    return Err("C 維度必須為 n×m")
  }
  let nn = n * m
  // K = I_m ⊗ A + Bᵀ ⊗ I_n，行優先 idx = i*m + j（i 對應 A 列、j 對應 B 列）
  let k = @rt.Mat::zeros(nn, nn)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < m; j = j + 1 {
      let row = i * m + j
      for i2 = 0; i2 < n; i2 = i2 + 1 {
        k.set(row, i2 * m + j, a.at(i, i2))
      }
      for j2 = 0; j2 < m; j2 = j2 + 1 {
        k.set(row, i * m + j2, k.at(row, i * m + j2) + b.at(j2, j))
      }
    }
  }
  let rhs : Array[Double] = Array::make(nn, 0.0)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < m; j = j + 1 {
      rhs[i * m + j] = c.at(i, j)
    }
  }
  // 帶部分選主元的高斯消去
  for col = 0; col < nn; col = col + 1 {
    let mut piv = col
    let mut best = k.at(col, col).abs()
    for r = col + 1; r < nn; r = r + 1 {
      let v = k.at(r, col).abs()
      if v > best {
        best = v
        piv = r
      }
    }
    if best < 1.0e-12 {
      return Err("Kronecker 系統奇異（譜可能相交）")
    }
    if piv != col {
      for j = 0; j < nn; j = j + 1 {
        let tmp = k.at(col, j)
        k.set(col, j, k.at(piv, j))
        k.set(piv, j, tmp)
      }
      let t2 = rhs[col]
      rhs[col] = rhs[piv]
      rhs[piv] = t2
    }
    let d = k.at(col, col)
    for r = 0; r < nn; r = r + 1 {
      if r != col {
        let f = k.at(r, col) / d
        if f != 0.0 {
          for j = col; j < nn; j = j + 1 {
            k.set(r, j, k.at(r, j) - f * k.at(col, j))
          }
          rhs[r] = rhs[r] - f * rhs[col]
        }
      }
    }
  }
  let x = @rt.Mat::zeros(n, m)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < m; j = j + 1 {
      x.set(i, j, rhs[i * m + j] / k.at(i * m + j, i * m + j))
    }
  }
  Ok(x)
}

///|
/// Sylvester 殘差 ‖A X + X B − C‖_F（呼叫者據此驗證解，而非信任求解器）。
pub fn sylvester_residual10(
  a : @rt.Mat,
  b : @rt.Mat,
  c : @rt.Mat,
  x : @rt.Mat,
) -> Result[Double, String] {
  let ax = match @rt.mat_mul(a, x) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let xb = match @rt.mat_mul(x, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let s = match @rt.mat_add(ax, xb) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let d = match @rt.mat_sub(s, c) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(@rt.mat_frob_norm(d))
}

///|
/// 列向量組的 Gram–Schmidt 正交化（修正版一次重複正交化，改善數值穩定性）。
/// 回傳正交基（行數與輸入列數相同、每列近單位且兩兩正交）。
pub fn gram_schmidt10(rows : Array[Array[Double]]) -> Array[Array[Double]] {
  let out : Array[Array[Double]] = []
  for v0 in rows {
    let v = v0.copy()
    for _pass = 0; _pass < 2; _pass = _pass + 1 {
      for q in out {
        let d = dot10(q, v)
        for i = 0; i < v.length(); i = i + 1 {
          v[i] = v[i] - d * q[i]
        }
      }
    }
    let nrm = norm10(v)
    if nrm > 1.0e-12 {
      for i = 0; i < v.length(); i = i + 1 {
        v[i] = v[i] / nrm
      }
      out.push(v)
    }
  }
  out
}

///|
/// 向量內積（長度取 min，不做丟錯；呼叫者先驗證）。
pub fn dot10(a : Array[Double], b : Array[Double]) -> Double {
  let n = if a.length() < b.length() { a.length() } else { b.length() }
  let mut acc = 0.0
  for i = 0; i < n; i = i + 1 {
    acc = acc + a[i] * b[i]
  }
  acc
}

///|
/// 向量 L2 範數。
pub fn norm10(a : Array[Double]) -> Double {
  dot10(a, a).sqrt()
}

///|
/// 正交投影到正交列組張成的子空間：P(x) = Σ_q ⟨q,x⟩ q。
pub fn proj_onto10(
  basis : Array[Array[Double]],
  x : Array[Double],
) -> Array[Double] {
  let out : Array[Double] = Array::make(x.length(), 0.0)
  for q in basis {
    let d = dot10(q, x)
    for i = 0; i < out.length(); i = i + 1 {
      if i < q.length() {
        out[i] = out[i] + d * q[i]
      }
    }
  }
  out
}

///|
/// 上三角投影：保留對角與上三角，其餘歸零。
pub fn upper_tri10(m : @rt.Mat) -> @rt.Mat {
  let out = @rt.Mat::zeros(m.rows, m.cols)
  for i = 0; i < m.rows; i = i + 1 {
    for j = 0; j < m.cols; j = j + 1 {
      if j >= i {
        out.set(i, j, m.at(i, j))
      }
    }
  }
  out
}

///|
/// Jacobian 有限差分（中心差分）：J_ij = (f_i(x + h e_j) − f_i(x − h e_j)) / 2h。
/// 前提：f 在 x 附近可微且步長 h 的捨入誤差可忽略；回傳的是數值近似，非符號導數。
pub fn jacobian_fd10(
  f : (Array[Double]) -> Array[Double],
  x : Array[Double],
  h : Double,
) -> Result[@rt.Mat, String] {
  if x.length() == 0 || h <= 0.0 {
    return Err("Jacobian 需要非空輸入與正步長")
  }
  let f0 = f(x)
  let rows = f0.length()
  if rows == 0 {
    return Err("f 輸出不得為空")
  }
  let jac = @rt.Mat::zeros(rows, x.length())
  for j = 0; j < x.length(); j = j + 1 {
    let xp = x.copy()
    let xm = x.copy()
    xp[j] = xp[j] + h
    xm[j] = xm[j] - h
    let fp = f(xp)
    let fm = f(xm)
    for i = 0; i < rows; i = i + 1 {
      jac.set(i, j, (fp[i] - fm[i]) / (2.0 * h))
    }
  }
  Ok(jac)
}

///|
/// 行列式（部分選主元高斯消去，維度 1..16）。
pub fn det10(m : @rt.Mat) -> Result[Double, String] {
  let n = m.rows
  if n != m.cols || n <= 0 || n > 16 {
    return Err("det10 僅支援 1..16 階方陣")
  }
  let a = @rt.Mat::zeros(n, n)
  for i = 0; i < m.data.length(); i = i + 1 {
    a.data[i] = m.data[i]
  }
  let mut det = 1.0
  for c = 0; c < n; c = c + 1 {
    let mut piv = c
    let mut best = a.at(c, c).abs()
    for r = c + 1; r < n; r = r + 1 {
      if a.at(r, c).abs() > best {
        best = a.at(r, c).abs()
        piv = r
      }
    }
    if best < 1.0e-15 {
      return Ok(0.0)
    }
    if piv != c {
      for j = 0; j < n; j = j + 1 {
        let t = a.at(c, j)
        a.set(c, j, a.at(piv, j))
        a.set(piv, j, t)
      }
      det = -det
    }
    det = det * a.at(c, c)
    for r = c + 1; r < n; r = r + 1 {
      let f = a.at(r, c) / a.at(c, c)
      for j = c; j < n; j = j + 1 {
        a.set(r, j, a.at(r, j) - f * a.at(c, j))
      }
    }
  }
  Ok(det)
}

///|
/// 轉移核基本檢查：方陣、元素有限且非負；「行隨機」另由各名詞自行以容差驗證。
pub fn kernel_nonneg10(p : @rt.Mat) -> Result[Unit, String] {
  if p.rows != p.cols || p.rows == 0 {
    return Err("轉移核需非空方陣")
  }
  for v in p.data {
    if !is_finite(v) || v < 0.0 {
      return Err("轉移核元素必須有限且非負")
    }
  }
  Ok(())
}

///|
/// 行和最大偏差 max_j |Σ_i P_ij − 1|（供隨機矩陣驗證；浮點容差由呼叫者決定）。
pub fn colsum_dev10(p : @rt.Mat) -> Double {
  let mut worst = 0.0
  for j = 0; j < p.cols; j = j + 1 {
    let mut s = 0.0
    for i = 0; i < p.rows; i = i + 1 {
      s = s + p.at(i, j)
    }
    let d = (s - 1.0).abs()
    if d > worst {
      worst = d
    }
  }
  worst
}

///|
/// 行隨機轉移的平均：P̄ = Σ_k w_k P_k，權重 w 需非負且和為 1（驗證後才回傳）。
pub fn row_stochastic_mix10(
  ps : Array[@rt.Mat],
  weights : Array[Double],
) -> Result[@rt.Mat, String] {
  if ps.length() == 0 || ps.length() != weights.length() {
    return Err("核數與權重數不一致")
  }
  let mut wsum = 0.0
  for w in weights {
    if !is_finite(w) || w < 0.0 {
      return Err("混合權重必須有限且非負")
    }
    wsum = wsum + w
  }
  if !near(wsum, 1.0, 1.0e-9) {
    return Err("混合權重和必須為 1")
  }
  let n = ps[0].rows
  let out = @rt.Mat::zeros(n, n)
  for k = 0; k < ps.length(); k = k + 1 {
    let _ = match kernel_nonneg10(ps[k]) {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    for i = 0; i < n; i = i + 1 {
      for j = 0; j < n; j = j + 1 {
        out.set(i, j, out.at(i, j) + weights[k] * ps[k].at(i, j))
      }
    }
  }
  Ok(out)
}

///|
/// 兩個同尺寸轉移核的列（分布）L1 距離平均：d(P,Q) = n⁻¹ Σ_i Σ_j |P_ij − Q_ij|。
pub fn kernel_l1_10(p : @rt.Mat, q : @rt.Mat) -> Result[Double, String] {
  if p.rows != q.rows || p.cols != q.cols || p.rows == 0 {
    return Err("核 L1 距離維度不匹配")
  }
  let mut acc = 0.0
  for i = 0; i < p.rows; i = i + 1 {
    for j = 0; j < p.cols; j = j + 1 {
      acc = acc + (p.at(i, j) - q.at(i, j)).abs()
    }
  }
  Ok(acc / p.rows.to_double())
}

///|
/// 矩陣最大絕對元素（∞-範數），供權重熵與校準界限使用。
pub fn max_abs10(m : @rt.Mat) -> Double {
  let mut best = 0.0
  for v in m.data {
    if v.abs() > best {
      best = v.abs()
    }
  }
  best
}

///|
/// 由向量建立單列矩陣（方便測試與權重融合，n ≥ 1）。
pub fn row_mat10(v : Array[Double]) -> Result[@rt.Mat, String] {
  if v.length() == 0 {
    return Err("空向量不可成矩陣")
  }
  @rt.Mat::new(1, v.length(), v.copy())
}

///|
/// 由向量建立單行矩陣。
pub fn col_mat10(v : Array[Double]) -> Result[@rt.Mat, String] {
  if v.length() == 0 {
    return Err("空向量不可成矩陣")
  }
  @rt.Mat::new(v.length(), 1, v.copy())
}

///|
/// 對角矩陣（由向量建立）。
pub fn diag_mat10(v : Array[Double]) -> @rt.Mat {
  let n = v.length()
  let m = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    m.set(i, i, v[i])
  }
  m
}
