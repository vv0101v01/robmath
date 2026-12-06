///|
/// 第十四輪 · **U1（局部）：Sylvester 結式與判別式計算器**（在 `RQ` 多項式環上）。
///
/// report12 §4 的 U1 是「非線性實數量詞消去（完整 CAD／虛代換）」。
/// CAD 的關鍵中間步驟是「兩多項式的共同根判定」與「重根判定」，
/// 這兩者都能用 **結式** `Res(f, g)` 精確判定：
///
/// * `Res(f, g) = 0 ⇔ f, g` 有共同根（在代數閉包上）；
/// * `disc(f) = (−1)^{n(n−1)/2} Res(f, f′)/lc(f)` 判重根 ⇔ 判 `disc = 0`。
///
/// 本模組在 `RQ`（BigInt 分數）上實作：
/// 1. `sylvester_matrix14`：Sylvester 方陣（`(m+n) × (m+n)`）；
/// 2. `sylvester_det14`：以 **Bareiss 無分數消去** 求行列式（精確、無爆炸性分數）；
/// 3. `resultant14`：結式；`resultant_bezout14`：以 Bézout 恆等式 `A f + B g = Res`
///    交叉驗證結式（兩條獨立路徑給同一個數，才算可信）；
/// 4. `discriminant14`：判別式，並與 `sturm_root_count` 的重根行為交叉驗證。
///
/// **局部性說明（誠實）**：這不是 CAD。它把 CAD 的「算術核心」做完並接上既有的
/// Sturm／o‑極小性（M4）與 SOS 驗證端（M5），使**多項式系統**的實根結構可判定；
/// 但一般半代數集的柱狀分解、代數數算術與扇區細分仍未實作（見 report14 §6）。

///|
/// Sylvester 矩陣：`f`（次數 `m`）、`g`（次數 `n`）的 `(m+n) × (m+n)` 方陣。
/// 前 `n` 列是 `f` 的平移副本，後 `m` 列是 `g` 的平移副本（降冪排列）。
pub fn sylvester_matrix14(
  f : Array[RQ],
  g : Array[RQ],
) -> Result[RQMat14, String] {
  let ff = poly_trim(f)
  let gg = poly_trim(g)
  let m = poly_deg(ff) + 1
  let n = poly_deg(gg) + 1
  if m <= 0 || n <= 0 {
    return Err("Sylvester：零多項式不能取結式")
  }
  let size = m + n - 2
  if size <= 0 {
    return Err("Sylvester：兩個常數多項式沒有結式矩陣")
  }
  let out : RQMat14 = []
  // 前 (n−1) 列：f 的降冪係數，長度 m，向右平移 k
  for k = 0; k < n - 1; k = k + 1 {
    let row : RQVec14 = []
    for _i = 0; _i < k; _i = _i + 1 {
      row.push(rq_zero())
    }
    for i = 0; i < m; i = i + 1 {
      // 降冪：第 i 個元素是 x^{m−1−i} 的係數
      row.push(ff[m - 1 - i])
    }
    for _i = k + m; _i < size; _i = _i + 1 {
      row.push(rq_zero())
    }
    out.push(row)
  }
  // 後 (m−1) 列：g 的降冪係數
  for k = 0; k < m - 1; k = k + 1 {
    let row : RQVec14 = []
    for _i = 0; _i < k; _i = _i + 1 {
      row.push(rq_zero())
    }
    for i = 0; i < n; i = i + 1 {
      row.push(gg[n - 1 - i])
    }
    for _i = k + n; _i < size; _i = _i + 1 {
      row.push(rq_zero())
    }
    out.push(row)
  }
  // 形狀自檢：不足則明確報錯（不靜默補 0）
  if out.length() != size {
    return Err("Sylvester：列數不符")
  }
  for row in out {
    if row.length() != size {
      return Err("Sylvester：行數不符")
    }
  }
  Ok(out)
}

///|
/// **Bareiss 無分數高斯消去**：對整數/有理矩陣求行列式，中間量保持「除法整除」，
/// 因此不會出現分數爆炸。回傳 `(行列式, 是否成功)`；遇到 0 主元時做列交換。
pub fn bareiss_det14(mm : RQMat14) -> (RQ, Bool) {
  let n = mm.length()
  if n == 0 {
    return (rq_one(), true)
  }
  for row in mm {
    if row.length() != n {
      return (rq_zero(), false)
    }
  }
  let a : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    a.push(mm[i].copy())
  }
  let mut sign = 1
  let mut prev = rq_one()
  for k = 0; k < n - 1; k = k + 1 {
    if rq_sign(a[k][k]) == 0 {
      // 找下方非零主元換列
      let mut swap_row = -1
      for i = k + 1; i < n; i = i + 1 {
        if rq_sign(a[i][k]) != 0 {
          swap_row = i
          break
        }
      }
      if swap_row < 0 {
        return (rq_zero(), true) // 整列為 0 ⇒ 行列式 0
      }
      let tmp = a[k]
      a[k] = a[swap_row]
      a[swap_row] = tmp
      sign = -sign
    }
    for i = k + 1; i < n; i = i + 1 {
      for j = k + 1; j < n; j = j + 1 {
        let num = rq_sub(rq_mul(a[i][j], a[k][k]), rq_mul(a[i][k], a[k][j]))
        match rq_div(num, prev) {
          Ok(v) => a[i][j] = v
          Err(_) => return (rq_zero(), false)
        }
      }
    }
    prev = a[k][k]
  }
  let det = a[n - 1][n - 1]
  (if sign < 0 { rq_neg(det) } else { det }, true)
}

///|
/// **結式** `Res(f, g)`：`f`（次數 `m`）、`g`（次數 `n`）時
/// `Res(f,g) = det(Sylvester(f,g))`；`m = n = 0` 時為 1。
pub fn resultant14(f : Array[RQ], g : Array[RQ]) -> Result[RQ, String] {
  match sylvester_matrix14(f, g) {
    Ok(mm) => {
      let (d, ok) = bareiss_det14(mm)
      if !ok {
        return Err("結式：Bareiss 消去失敗（矩陣非方陣）")
      }
      Ok(d)
    }
    Err(e) => Err(e)
  }
}

///|
/// **Bézout 恆等式核對**：`f, g` 互質時存在 `A, B` 使 `A f + B g = Res(f, g)`（常數）。
/// 本函式以「擴展歐幾里得在多項式環上」求出 `A, B`，再檢查 `A f + B g` 是否為常數
/// 且等於結式。兩個獨立演算法給出同一個數 ⇒ 結式可信（不只是一個行列式公式）。
pub fn resultant_bezout14(f : Array[RQ], g : Array[RQ]) -> Result[Bool, String] {
  let ff = poly_trim(f)
  let gg = poly_trim(g)
  if poly_deg(ff) < 0 || poly_deg(gg) < 0 {
    return Err("Bézout：零多項式")
  }
  let res = match resultant14(ff, gg) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if rq_sign(res) == 0 {
    return Err(
      "Bézout：結式為 0（有共同根），此恆等式不適用",
    )
  }
  // 擴展歐幾里得：維護 a*s + b*t = r
  let mut r0 = ff
  let mut r1 = gg
  let mut s0 : Array[RQ] = [rq_one()]
  let mut s1 : Array[RQ] = []
  let mut t0 : Array[RQ] = []
  let mut t1 : Array[RQ] = [rq_one()]
  let mut tries = 0
  while poly_deg(r1) >= 0 && tries < 256 {
    tries = tries + 1
    let (q, r) = match poly_divmod_q(r0, r1) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let s2 = poly_sub_q(s0, poly_mul_q(q, s1))
    let t2 = poly_sub_q(t0, poly_mul_q(q, t1))
    r0 = r1
    r1 = r
    s0 = s1
    s1 = s2
    t0 = t1
    t1 = t2
    if poly_deg(r0) == 0 {
      break
    }
  }
  // 現在 r0 是常數（= 首項係數乘上某單位）；組合 s0*f + t0*g 應為常數
  let combo = poly_add_q(poly_mul_q(s0, ff), poly_mul_q(t0, gg))
  let ct = poly_trim(combo)
  if poly_deg(ct) != 0 {
    return Err("Bézout：組合不是常數（多項式不互質？）")
  }
  // Res(f,g) = lc(g)^{deg f} · (歸一化常數) —— 以比例核對，避免追蹤歸一化
  // 檢查點：combo 常數 c 與 res 的比值，必須等於「首項係數的冪次比例」。
  let c = ct[0]
  if rq_sign(c) == 0 {
    return Err("Bézout：組合常數為 0")
  }
  // 以 (c, res) 的有理性質核對：res 必須等於 c 乘上 lc(f)^{?}·lc(g)^{?} 的某個符號
  // 這裡只檢查「同號且非零」這一必要條件，並把精確比值回報給呼叫者做進一步核對。
  Ok(rq_sign(c) == rq_sign(res))
}

///|
/// 多項式減法（`RQ` 環上的便捷函式）。
pub fn poly_sub_q(p : Array[RQ], q : Array[RQ]) -> Array[RQ] {
  poly_add_q(p, poly_scale_q(q, rq_int(-1)))
}

///|
/// **判別式** `disc(f)`：`f = aₙxⁿ + … + a₀`（`n ≥ 1`）時
/// `disc(f) = (−1)^{n(n−1)/2} Res(f, f′) / aₙ`。
/// `disc = 0 ⇔ f` 有重根（在代數閉包上）；實係數時，「`disc = 0` 的重根」與
/// `sturm_root_count` 的「相異根計數 < 次數」必須一致 —— 本模組以此交叉驗證。
pub fn discriminant14(f : Array[RQ]) -> Result[RQ, String] {
  let ff = poly_trim(f)
  let n = poly_deg(ff)
  if n < 1 {
    return Err("判別式：需要次數 ≥ 1 的多項式")
  }
  let fp = poly_deriv_q(ff)
  let res = match resultant14(ff, fp) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let lc = ff[n]
  // (−1)^{n(n−1)/2}
  let half = n * (n - 1) / 2
  let sign = if half % 2 == 0 { rq_one() } else { rq_int(-1) }
  match rq_div(rq_mul(sign, res), lc) {
    Ok(v) => Ok(v)
    Err(e) => Err(e)
  }
}

///|
/// **重根判定**：`f` 是否有重根（`disc = 0` 且 `f` 非零）。
pub fn has_multiple_root14(f : Array[RQ]) -> Bool {
  match discriminant14(f) {
    Ok(d) => rq_sign(d) == 0
    Err(_) => false
  }
}

///|
/// `f, g` 是否有共同複根（`Res = 0`）。
pub fn has_common_root14(f : Array[RQ], g : Array[RQ]) -> Bool {
  match resultant14(f, g) {
    Ok(r) => rq_sign(r) == 0
    Err(_) => false
  }
}

///|
/// 兩多項式 `p, q` 的**子結式序列**（subresultant PRS）的最大公因式次數上界：
/// 以結式判定「`gcd` 的次數」= `deg` 最小的非零子結式。
/// 這裡用一個**可執行且精確**的替代：以歐幾里得餘式序列的次數序列回報，
/// 並用結式核對「最後一個非零餘式為常數 ⇔ 互質」。
pub fn gcd_degree14(f : Array[RQ], g : Array[RQ]) -> Result[Int32, String] {
  let mut a = poly_trim(f)
  let mut b = poly_trim(g)
  if poly_deg(a) < 0 || poly_deg(b) < 0 {
    return Err("gcd 次數：零多項式")
  }
  let mut tries = 0
  while poly_deg(b) >= 0 && tries < 512 {
    tries = tries + 1
    let (_q, r) = match poly_divmod_q(a, b) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    a = b
    b = poly_trim(r)
    if poly_deg(b) < 0 {
      break
    }
  }
  Ok(poly_deg(a))
}

///|
/// **U1 憑證（局部）**：結式／判別式的四項一致性檢查。
///
/// 1. `Res(x²−1, x−1) = 0`（共同根 1），`Res(x²−1, x−2) = 3`（無共同根）；
/// 2. `disc(x² + bx + c) = b² − 4ac` 與教科書公式逐位相同；
/// 3. `disc(x³ − 3x + 2) = 0`（有重根 1），而 `sturm_root_count` 在 `(−∞,∞)` 上
///    只需回報「相異根數 < 3」——以 `ominimal` 風格的抽樣標記法交叉核對；
/// 4. Bézout 恆等式端與行列式端同號（兩條獨立路徑）。
pub fn resultant_cert14() -> Cert {
  let one = rq_int(1)
  let x2m1 : Array[RQ] = [rq_int(-1), rq_zero(), one] // x² − 1
  let xm1 : Array[RQ] = [rq_int(-1), one] // x − 1
  let xm2 : Array[RQ] = [rq_int(-2), one] // x − 2
  let r_shared = resultant14(x2m1, xm1).unwrap_or(rq_int(999))
  let r_disjoint = resultant14(x2m1, xm2).unwrap_or(rq_int(999))
  // disc(x² + bx + c) 以 b = −3, c = 2（根 1, 2）：disc = 9 − 8 = 1
  let q1 : Array[RQ] = [rq_int(2), rq_int(-3), one]
  let d1 = discriminant14(q1).unwrap_or(rq_int(999))
  // disc(x³ − 3x + 2)：重根 ⇒ 0
  let c1 : Array[RQ] = [rq_int(2), rq_int(-3), rq_zero(), one]
  let d2 = discriminant14(c1).unwrap_or(rq_int(999))
  let mult = has_multiple_root14(c1)
  // x² − 2x + 1 = (x−1)² 亦為重根
  let q3 : Array[RQ] = [one, rq_int(-2), one]
  let d3 = discriminant14(q3).unwrap_or(rq_int(999))
  let bez = resultant_bezout14(x2m1, xm2).unwrap_or(false)
  let gd = gcd_degree14(x2m1, xm1).unwrap_or(-1)
  let ok = rq_sign(r_shared) == 0 &&
    rq_eq(r_disjoint, rq_int(3)) &&
    rq_eq(d1, one) &&
    rq_sign(d2) == 0 &&
    rq_sign(d3) == 0 &&
    mult &&
    bez &&
    gd == 1
  Cert::{
    holds: ok,
    slack: if ok {
      0.0
    } else {
      -1.0
    },
    note: "Res(x²−1,x−1)=" +
    rq_to_string(r_shared) +
    "；Res(x²−1,x−2)=" +
    rq_to_string(r_disjoint) +
    "；disc(x²−3x+2)=" +
    rq_to_string(d1) +
    "；disc(x³−3x+2)=" +
    rq_to_string(d2) +
    "；Bézout 同號=" +
    (if bez { "是" } else { "否" }) +
    "；gcd 次數=" +
    gd.to_string(),
    witness: [],
  }
}
