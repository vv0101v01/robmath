///|
/// 第十五輪 · **U4：格 LLL 歸約與憑證驗證**。
///
/// 表格 U4 的方法：LLL 輸出自帶證書——size-reduction（`|μ| ≤ ½`）＋
/// Lovász 條件＋么模變換矩陣，全部用精確算術可檢查；搜尋用 fplll，
/// 檢查用精確有理數。本模組在 `RQ` 上實作 LLL 歸約（δ = 3/4）並輸出
/// 么模變換矩陣 `U`，驗證端（`lll_verify15`）獨立檢查四件事：
/// 1. `B' = U·B`（`U` 真的是變換矩陣）；
/// 2. size-reduction：全部 `|μᵢⱼ| ≤ ½`；
/// 3. Lovász 條件：`δ‖b*ᵢ₋₁‖² ≤ ‖b*ᵢ + μᵢ,ᵢ₋₁b*ᵢ₋₁‖²`；
/// 4. 么模性：`U` 為整數矩陣且 `|det U| = 1`。
///
/// **誠實邊界**：這是精確有理數上的 LLL（小維度），不是 fplll 的
/// 浮點快速版；但「輸出 + 驗證」的分工與表格一致——驗證端不信任搜尋端。

// ---------------------------------------------------------------------------
// 1. 精確線性代數小工具（RQ 矩陣）
// ---------------------------------------------------------------------------

///|
/// 矩陣乘積 `A·B`（`A` 為 `m×n`，`B` 為 `n×p`）。
pub fn rq_mat_mul15(a : RQMat14, b : RQMat14) -> RQMat14 {
  let m = a.length()
  let n = if m > 0 { a[0].length() } else { 0 }
  let p = if b.length() > 0 { b[0].length() } else { 0 }
  let out : RQMat14 = []
  for i = 0; i < m; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j < p; j = j + 1 {
      let mut acc = rq_zero()
      for k = 0; k < n; k = k + 1 {
        acc = rq_add(acc, rq_mul(a[i][k], b[k][j]))
      }
      row.push(acc)
    }
    out.push(row)
  }
  out
}

///|
/// 單位矩陣。
pub fn rq_eye15(n : Int32) -> RQMat14 {
  let out : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j < n; j = j + 1 {
      row.push(if i == j { rq_one() } else { rq_zero() })
    }
    out.push(row)
  }
  out
}

///|
/// 向量內積。
fn rq_dot15(a : RQVec14, b : RQVec14) -> RQ {
  let mut acc = rq_zero()
  for i = 0; i < a.length(); i = i + 1 {
    acc = rq_add(acc, rq_mul(a[i], b[i]))
  }
  acc
}

///|
/// 向量範數平方。
fn rq_norm2_15(a : RQVec14) -> RQ {
  rq_dot15(a, a)
}

// ---------------------------------------------------------------------------
// 2. Gram–Schmidt（精確）
// ---------------------------------------------------------------------------

///|
/// Gram–Schmidt 正交化：回傳 `(b_star, mu)`，其中
/// `b_i = Σ_{j≤i} mu[i][j]·b*_j`（`mu[i][i] = 1`）。
/// 基線性無關時成功；相關時回 `Err`。
pub fn gram_schmidt15(basis : RQMat14) -> Result[(RQMat14, RQMat14), String] {
  let n = basis.length()
  if n == 0 {
    return Err("Gram-Schmidt：空基")
  }
  let width = basis[0].length()
  for row in basis {
    if row.length() != width {
      return Err("Gram-Schmidt：維度不符")
    }
  }
  let b_star : RQMat14 = []
  let mu : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    let v = basis[i].copy()
    let mu_row : Array[RQ] = []
    for j = 0; j < i; j = j + 1 {
      let denom = rq_norm2_15(b_star[j])
      if rq_sign(denom) == 0 {
        return Err("Gram-Schmidt：基線性相關")
      }
      let m = rq_div(rq_dot15(basis[i], b_star[j]), denom).unwrap_or(rq_zero())
      mu_row.push(m)
      // v -= m * b_star[j]
      for k = 0; k < v.length(); k = k + 1 {
        v[k] = rq_sub(v[k], rq_mul(m, b_star[j][k]))
      }
    }
    mu_row.push(rq_one())
    for _j = i + 1; _j < n; _j = _j + 1 {
      mu_row.push(rq_zero())
    }
    if rq_sign(rq_norm2_15(v)) == 0 {
      return Err("Gram-Schmidt：基線性相關")
    }
    b_star.push(v)
    mu.push(mu_row)
  }
  Ok((b_star, mu))
}

///|
/// 最近整數（精確，ties 朝上）：`round(x) = ⌊x + ½⌋`。
fn rq_round15(x : RQ) -> BigInt {
  // x + 1/2 的 floor
  let y = rq_add(x, rq_half())
  // floor of rational: num/den, den > 0
  let q = y.num / y.den
  let r = y.num % y.den
  if r.compare_int(0) < 0 {
    q - BigInt::from_int(1)
  } else {
    q
  }
}

// ---------------------------------------------------------------------------
// 3. LLL 歸約（精確，δ = 3/4）
// ---------------------------------------------------------------------------

///|
/// **LLL 歸約**：輸入基 `B`（`n` 個向量，存為行），回傳 `(B', U)` 使
/// `B' = U·B`，`U` 么模，且 `B'` 滿足 size-reduction 與 Lovász 條件（δ = 3/4）。
/// 全部以精確有理數運算。
pub fn lll_reduce15(basis : RQMat14) -> Result[(RQMat14, RQMat14), String] {
  let n = basis.length()
  if n == 0 {
    return Err("LLL：空基")
  }
  match gram_schmidt15(basis) {
    Err(e) => return Err(e)
    Ok(_) => ignore(())
  }
  // 深拷貝（Array 是參考型別；不可 mutate 呼叫者的基）
  let b : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    b.push(basis[i].copy())
  }
  let u = rq_eye15(n)
  let delta = rq_ratio(BigInt::from_int(3), BigInt::from_int(4))
  let mut k = 1
  let mut steps = 0
  while k < n {
    steps = steps + 1
    if steps > 10000 {
      return Err("LLL：迭代上限（應不會發生）")
    }
    // 每次行操作都會改變較低索引的 μ，必須重新計算。
    for j = k - 1; j >= 0; j = j - 1 {
      let (_bs, mu) = match gram_schmidt15(b) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let r = rq_round15(mu[k][j])
      if r.compare_int(0) != 0 {
        let rq_r = rq_ratio(r, BigInt::from_int(1))
        // b_k -= r * b_j；U 的第 k 行 -= r * U 的第 j 行
        for t = 0; t < b[k].length(); t = t + 1 {
          b[k][t] = rq_sub(b[k][t], rq_mul(rq_r, b[j][t]))
        }
        for t = 0; t < n; t = t + 1 {
          u[k][t] = rq_sub(u[k][t], rq_mul(rq_r, u[j][t]))
        }
      }
    }
    // Lovász 檢查
    let gs2 = match gram_schmidt15(b) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let (bs2, mu2) = gs2
    let lhs = rq_mul(delta, rq_norm2_15(bs2[k - 1]))
    let rhs = rq_add(
      rq_norm2_15(bs2[k]),
      rq_mul(rq_mul(mu2[k][k - 1], mu2[k][k - 1]), rq_norm2_15(bs2[k - 1])),
    )
    if rq_le(lhs, rhs) {
      k = k + 1
    } else {
      // 交換 b_{k-1}, b_k（U 同步）
      let tmp_b = b[k - 1]
      b[k - 1] = b[k]
      b[k] = tmp_b
      let tmp_u = u[k - 1]
      u[k - 1] = u[k]
      u[k] = tmp_u
      if k > 1 {
        k = k - 1
      }
    }
  }
  Ok((b, u))
}

// ---------------------------------------------------------------------------
// 4. 憑證驗證（獨立檢查，不信任搜尋端）
// ---------------------------------------------------------------------------

///|
/// **LLL 憑證驗證**：獨立檢查 `(B', U)` 是否為 `B` 的合法 LLL 歸約。
/// 四項檢查全部精確：`B' = U·B`、size-reduction、Lovász、`|det U| = 1`。
/// （基向量為 `B` 的行；行運算對應左乘 `U`。）
pub fn lll_verify15(basis : RQMat14, reduced : RQMat14, u : RQMat14) -> Bool {
  let n = basis.length()
  if n == 0 || reduced.length() != n || u.length() != n {
    return false
  }
  let width = basis[0].length()
  for i = 0; i < n; i = i + 1 {
    if basis[i].length() != width ||
      reduced[i].length() != width ||
      u[i].length() != n {
      return false
    }
    for entry in u[i] {
      if entry.den.compare_int(1) != 0 {
        return false
      }
    }
  }
  // (1) B' = U·B
  let prod = rq_mat_mul15(u, basis)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < prod[i].length(); j = j + 1 {
      if !rq_eq(prod[i][j], reduced[i][j]) {
        return false
      }
    }
  }
  // (4) |det U| = 1
  let (det_u, det_ok) = bareiss_det14(u)
  if !det_ok {
    return false
  }
  let abs_det = rq_abs(det_u)
  if !rq_eq(abs_det, rq_one()) {
    return false
  }
  // (2)(3) Gram-Schmidt 檢查
  let gs = match gram_schmidt15(reduced) {
    Ok(v) => v
    Err(_) => return false
  }
  let (bs, mu) = gs
  let delta = rq_ratio(BigInt::from_int(3), BigInt::from_int(4))
  let half = rq_half()
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < i; j = j + 1 {
      if rq_lt(half, rq_abs(mu[i][j])) {
        return false
      }
    }
    if i > 0 {
      let lhs = rq_mul(delta, rq_norm2_15(bs[i - 1]))
      let rhs = rq_add(
        rq_norm2_15(bs[i]),
        rq_mul(rq_mul(mu[i][i - 1], mu[i][i - 1]), rq_norm2_15(bs[i - 1])),
      )
      if !rq_le(lhs, rhs) {
        return false
      }
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 5. U4 憑證
// ---------------------------------------------------------------------------

///|
/// **U4 憑證**：對一個 2D 格基做 LLL 歸約，驗證端獨立檢查四項全過；
/// 並檢查「未歸約的基」被驗證端拒絕（驗證器不是恆真）。
pub fn lll_cert15() -> Cert {
  // 基：(6, 0), (3, 4)；LLL 應給出較短的基
  let basis : RQMat14 = [[rq_int(6), rq_zero()], [rq_int(3), rq_int(4)]]
  let reduced_ok = match lll_reduce15(basis) {
    Ok((reduced, u)) => {
      let verified = lll_verify15(basis, reduced, u)
      // 歸約後第一向量應不比原來長（LLL 的基本保證）
      let n0 = rq_norm2_15(basis[0])
      let n1 = rq_norm2_15(reduced[0])
      verified && rq_le(n1, n0)
    }
    Err(_) => false
  }
  // 未歸約基必須被拒絕（(6,0),(3,4) 不滿足 size-reduction：mu = 1/2... 需檢查）
  // 選一個明確不滿足的：(10, 0), (9, 1)：mu_10 = 9/10 > 1/2
  let bad_basis : RQMat14 = [[rq_int(10), rq_zero()], [rq_int(9), rq_int(1)]]
  let bad_rejected = !lll_verify15(bad_basis, bad_basis, rq_eye15(2))
  let ok = reduced_ok && bad_rejected
  Cert::{
    holds: ok,
    slack: if ok {
      1.0
    } else {
      -1.0
    },
    note: "格 LLL：歸約+四項驗證=" +
    reduced_ok.to_string() +
    "；未歸約基拒絕=" +
    bad_rejected.to_string(),
    witness: [],
  }
}
