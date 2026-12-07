///|
/// 第十五輪 · **U6：Clarabel SDP 搜尋端（完全打通）**。
///
/// 第十四輪的 `r_ipm14` 是「精確有理數上的有限步牛頓路徑跟隨」，只能處理
/// 1–2 變數的小實例（`sos_search14` 只掃描一條有理數線）。本模組把搜尋端換成
/// **Clarabel**（Rust 內點法 SDP 求解器，經 `tools/clarabel_solve.py` 橋接），
/// MoonBit 端負責五件事：
///
/// 1. 把 SOS 問題匯出為 JSON（`sdp_export15`）；
/// 2. 解析 Clarabel 回傳的浮點 Gram 矩陣（`sdp_import15`）；
/// 3. 以連分數做**有理重構**（`rq_approx_double`）；
/// 4. 以**精確線性修復**把重構值拉回等式面（`sdp_repair15`）；
/// 5. 以既有的 `sos_verify12` 做**精確驗證**（`sdp_verify15`）。
///
/// 架構原則（與 U4 的 fplll 分工相同）：**搜尋用浮點求解器，檢查用精確有理數**。
/// Clarabel 的浮點輸出只是候選；只有通過精確驗證的 Gram 矩陣才算「找到 SOS」。
/// 重構／修復／驗證任一步失敗 ⇒ 明確回報失敗，絕不冒充成功。
///
/// **誠實邊界**：Clarabel 回報「不可行」只是浮點證據（例如 Motzkin 多項式），
/// 不是機器形式證明；本模組對「不可行」只回報 `false`（未找到 SOS），
/// 不宣稱「已證明非 SOS」。「找到」則是精確可驗的（`sos_verify12`）。

// ---------------------------------------------------------------------------
// 1. 問題與解的型別
// ---------------------------------------------------------------------------

///|
/// SOS 問題：找對稱 `Q ⪰ 0` 使 `zᵀQz = p`，其中 `z` 是 `basis` 的單項式向量。
/// `p` 以 `(i, j, c)` 稀疏係數表示（`xⁱyʲ` 的係數 `c`）。
#derive(Debug)
pub(all) struct SdpProblem15 {
  basis : Array[(Int32, Int32)]
  p : Array[(Int32, Int32, RQ)]
}

///|
/// Clarabel 回傳的解（浮點候選，**尚未驗證**）。
#derive(Debug)
pub(all) struct SdpSolution15 {
  status : String
  q : Array[Array[Double]]
  t : Double
  r_prim : Double
  r_dual : Double
  iterations : Int32
}

// ---------------------------------------------------------------------------
// 2. JSON 匯出（問題 → Clarabel）
// ---------------------------------------------------------------------------

///|
/// 把 SDP 問題匯出為 Clarabel 橋接器（`tools/clarabel_solve.py`）的輸入 JSON。
/// `p` 的係數以 `[i, j, num, den]` 精確有理數傳輸（避免浮點誤差污染問題本身）。
pub fn sdp_export15(problem : SdpProblem15) -> String {
  let mut s = "{\"basis\": ["
  let mut first = true
  for b in problem.basis {
    if !first {
      s = s + ","
    }
    first = false
    s = s + "[" + b.0.to_string() + "," + b.1.to_string() + "]"
  }
  s = s + "], \"p\": ["
  first = true
  for term in problem.p {
    if !first {
      s = s + ","
    }
    first = false
    s = s +
      "[" +
      term.0.to_string() +
      "," +
      term.1.to_string() +
      "," +
      term.2.num.to_string() +
      "," +
      term.2.den.to_string() +
      "]"
  }
  s + "], \"objective\": \"max_t\"}"
}

// ---------------------------------------------------------------------------
// 3. JSON 匯入（Clarabel → 浮點候選）
// ---------------------------------------------------------------------------

///|
/// 取 JSON 物件的欄位（非物件或缺失回 `None`）。
fn json_field(j : @json.Json, key : String) -> @json.Json? {
  match j {
    Object(obj) => obj.get(key)
    _ => None
  }
}

///|
/// 取 JSON 欄位的字串值（缺失或型別不符回 `None`）。
fn json_str_field(j : @json.Json, key : String) -> String? {
  match json_field(j, key) {
    Some(String(s)) => Some(s)
    _ => None
  }
}

///|
/// 取 JSON 欄位的數字值（缺失或型別不符回 `None`）。
fn json_num_field(j : @json.Json, key : String) -> Double? {
  match json_field(j, key) {
    Some(Number(n, ..)) => Some(n)
    _ => None
  }
}

///|
/// 解析 Clarabel 橋接器的輸出 JSON。解析失敗回 `Err`（fail-closed）。
pub fn sdp_import15(text : String) -> Result[SdpSolution15, String] {
  let root = @json.parse(text) catch {
    _ => return Err("sdp_import15：JSON 解析失敗")
  }
  let status = match json_str_field(root, "status") {
    Some(v) => v
    None => return Err("sdp_import15：缺 status")
  }
  let q_json = match json_field(root, "Q") {
    Some(Array(a)) => a
    _ => return Err("sdp_import15：缺 Q 或 Q 不是陣列")
  }
  let q : Array[Array[Double]] = []
  for row_json in q_json {
    let row_arr = match row_json {
      Array(v) => v
      _ => return Err("sdp_import15：Q 的列不是陣列")
    }
    let row : Array[Double] = []
    for cell in row_arr {
      match cell {
        Number(v, ..) => row.push(v)
        _ => return Err("sdp_import15：Q 元素不是數字")
      }
    }
    q.push(row)
  }
  let t = json_num_field(root, "t").unwrap_or(0.0)
  let r_prim = json_num_field(root, "r_prim").unwrap_or(-1.0)
  let r_dual = json_num_field(root, "r_dual").unwrap_or(-1.0)
  let iterations = json_num_field(root, "iterations").unwrap_or(-1.0).to_int()
  Ok(SdpSolution15::{ status, q, t, r_prim, r_dual, iterations, })
}

// ---------------------------------------------------------------------------
// 4. 有理重構：浮點 → 精確有理數（連分數漸近分數）
// ---------------------------------------------------------------------------

///|
/// **有理重構**：把浮點數 `x` 近似為分母 `≤ max_den` 的最簡有理數。
///
/// 演算法：先以 `rq_of_double_exact` 把 `x` 變成精確有理數，再對其跑歐幾里得
/// 演算法產生連分數部分商，累積漸近分數 `pₖ/qₖ`；一旦 `qₖ > max_den` 就停，
/// 回傳上一個漸近分數。整個過程在 BigInt 上精確進行，沒有浮點誤差。
///
/// 非有限輸入回 0（呼叫者須先檢查 `status`）。
pub fn rq_approx_double(x : Double, max_den : BigInt) -> RQ {
  if !is_finite(x) {
    return rq_zero()
  }
  let r = rq_of_double_exact(x).unwrap_or(rq_zero())
  let neg = rq_sign(r) < 0
  let mut num = if neg { rq_neg(r).num } else { r.num }
  let mut den = r.den
  // 漸近分數 p_k/q_k 的遞迴：p_{-2}=0, p_{-1}=1; q_{-2}=1, q_{-1}=0
  let mut pm2 = BigInt::from_int(0)
  let mut pm1 = BigInt::from_int(1)
  let mut qm2 = BigInt::from_int(1)
  let mut qm1 = BigInt::from_int(0)
  let mut best_p = BigInt::from_int(0)
  let mut best_q = BigInt::from_int(1)
  let mut iter = 0
  while iter < 256 {
    if den.compare_int(0) == 0 {
      break
    }
    let a = num / den
    let rem = num % den
    let p = a * pm1 + pm2
    let q = a * qm1 + qm2
    if q.compare(max_den) > 0 {
      break
    }
    best_p = p
    best_q = q
    if rem.compare_int(0) == 0 {
      break
    }
    pm2 = pm1
    pm1 = p
    qm2 = qm1
    qm1 = q
    num = den
    den = rem
    iter = iter + 1
  }
  let res = rq_ratio(best_p, best_q)
  if neg {
    rq_neg(res)
  } else {
    res
  }
}

// ---------------------------------------------------------------------------
// 5. 等式系統與精確線性修復
// ---------------------------------------------------------------------------

///|
/// 上三角向量化的索引：`(i, j)`（`i ≤ j`）在列優先上三角中的位置。
/// 順序為 `[Q00, Q01, Q11, Q02, Q12, Q22, …]`（與橋接器一致）。
pub fn tri_index15(i : Int32, j : Int32) -> Int32 {
  j * (j + 1) / 2 + i
}

///|
/// 從問題建立等式系統 `E q = b`：`q` 是上三角向量化的 Gram 矩陣，
/// 每個單項式指數給一條等式（係數守恆）。
/// 回傳 `(E, b)`，`E` 為 `k × m`（`m = n(n+1)/2`）。
pub fn sdp_equalities15(
  problem : SdpProblem15,
) -> (Array[Array[RQ]], Array[RQ]) {
  let n = problem.basis.length()
  let m = n * (n + 1) / 2
  // 收集所有出現的指數
  let exps : Array[(Int32, Int32)] = []
  for a = 0; a < n; a = a + 1 {
    for b = 0; b < n; b = b + 1 {
      let e = (
        problem.basis[a].0 + problem.basis[b].0,
        problem.basis[a].1 + problem.basis[b].1,
      )
      let mut seen = false
      for x in exps {
        if x.0 == e.0 && x.1 == e.1 {
          seen = true
        }
      }
      if !seen {
        exps.push(e)
      }
    }
  }
  for term in problem.p {
    let e = (term.0, term.1)
    let mut seen = false
    for x in exps {
      if x.0 == e.0 && x.1 == e.1 {
        seen = true
      }
    }
    if !seen {
      exps.push(e)
    }
  }
  let e_mat : Array[Array[RQ]] = []
  let b_vec : Array[RQ] = []
  for e in exps {
    let row : Array[RQ] = []
    for _j = 0; _j < m; _j = _j + 1 {
      row.push(rq_zero())
    }
    let seen_pairs : Array[(Int32, Int32)] = []
    for a = 0; a < n; a = a + 1 {
      for b = 0; b < n; b = b + 1 {
        if problem.basis[a].0 + problem.basis[b].0 == e.0 &&
          problem.basis[a].1 + problem.basis[b].1 == e.1 {
          let (i, j) = if a <= b { (a, b) } else { (b, a) }
          let mut dup = false
          for s in seen_pairs {
            if s.0 == i && s.1 == j {
              dup = true
            }
          }
          if !dup {
            seen_pairs.push((i, j))
            let idx = tri_index15(i, j)
            let w = if i == j { rq_one() } else { rq_int(2) }
            row[idx] = rq_add(row[idx], w)
          }
        }
      }
    }
    let mut coeff = rq_zero()
    for term in problem.p {
      if term.0 == e.0 && term.1 == e.1 {
        coeff = rq_add(coeff, term.2)
      }
    }
    e_mat.push(row)
    b_vec.push(coeff)
  }
  (e_mat, b_vec)
}

///|
/// **精確線性求解**：解 `E δ = d`（`E` 為 `k × m`）。以高斯消去（精確有理數）
/// 求一組解，自由變數取 0；系統不一致回 `Err`。
pub fn rq_solve_linear15(
  e : Array[Array[RQ]],
  d : Array[RQ],
) -> Result[Array[RQ], String] {
  let k = e.length()
  if k == 0 {
    return Ok([])
  }
  let m = e[0].length()
  // 增廣矩陣 [E | d]
  let aug : Array[Array[RQ]] = []
  for i = 0; i < k; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j < m; j = j + 1 {
      row.push(e[i][j])
    }
    row.push(d[i])
    aug.push(row)
  }
  let pivot_col : Array[Int32] = []
  let mut r = 0
  for c = 0; c < m; c = c + 1 {
    if r >= k {
      break
    }
    let mut piv = -1
    for i = r; i < k; i = i + 1 {
      if rq_sign(aug[i][c]) != 0 {
        piv = i
        break
      }
    }
    if piv == -1 {
      continue
    }
    if piv != r {
      let tmp = aug[r]
      aug[r] = aug[piv]
      aug[piv] = tmp
    }
    for i = r + 1; i < k; i = i + 1 {
      if rq_sign(aug[i][c]) != 0 {
        let f = rq_div(aug[i][c], aug[r][c]).unwrap_or(rq_zero())
        for j = c; j <= m; j = j + 1 {
          aug[i][j] = rq_sub(aug[i][j], rq_mul(f, aug[r][j]))
        }
      }
    }
    pivot_col.push(c)
    r = r + 1
  }
  // 一致性檢查：剩餘列全 0 但右端非 0 ⇒ 無解
  for i = r; i < k; i = i + 1 {
    let mut allzero = true
    for j = 0; j < m; j = j + 1 {
      if rq_sign(aug[i][j]) != 0 {
        allzero = false
      }
    }
    if allzero && rq_sign(aug[i][m]) != 0 {
      return Err("rq_solve_linear15：等式系統不一致")
    }
  }
  // 回代（自由變數 = 0）
  let delta : Array[RQ] = []
  for _j = 0; _j < m; _j = _j + 1 {
    delta.push(rq_zero())
  }
  let mut i = r - 1
  while i >= 0 {
    let c = pivot_col[i]
    let mut acc = aug[i][m]
    for j = c + 1; j < m; j = j + 1 {
      acc = rq_sub(acc, rq_mul(aug[i][j], delta[j]))
    }
    delta[c] = rq_div(acc, aug[i][c]).unwrap_or(rq_zero())
    i = i - 1
  }
  Ok(delta)
}

///|
/// **重構 + 修復**：把 Clarabel 的浮點候選重構成精確有理 Gram 矩陣，
/// 並以精確線性修復把等式殘差清零（`E q = b` 嚴格成立）。
/// 回傳修復後的矩陣；等式系統不一致時回 `Err`。
pub fn sdp_repair15(
  problem : SdpProblem15,
  q_double : Array[Array[Double]],
  max_den : BigInt,
) -> Result[RQMat14, String] {
  let n = problem.basis.length()
  let m = n * (n + 1) / 2
  if q_double.length() != n {
    return Err("sdp_repair15：矩陣維度不符")
  }
  let (e_mat, b_vec) = sdp_equalities15(problem)
  // 重構為向量 r（上三角列優先）
  let rvec : Array[RQ] = []
  for j = 0; j < n; j = j + 1 {
    for i = 0; i <= j; i = i + 1 {
      let v = q_double[i][j]
      if is_finite(v) && v.abs() < 1.0e-9 {
        rvec.push(rq_zero())
      } else {
        rvec.push(rq_approx_double(v, max_den))
      }
    }
  }
  // 殘差 d = b - E r
  let dvec : Array[RQ] = []
  for row_i = 0; row_i < e_mat.length(); row_i = row_i + 1 {
    let mut acc = b_vec[row_i]
    for j = 0; j < m; j = j + 1 {
      acc = rq_sub(acc, rq_mul(e_mat[row_i][j], rvec[j]))
    }
    dvec.push(acc)
  }
  let delta = match rq_solve_linear15(e_mat, dvec) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  // q' = r + delta，還原為矩陣
  let out : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j < n; j = j + 1 {
      let (a, b) = if i <= j { (i, j) } else { (j, i) }
      row.push(rq_add(rvec[tri_index15(a, b)], delta[tri_index15(a, b)]))
    }
    out.push(row)
  }
  Ok(out)
}

// ---------------------------------------------------------------------------
// 6. 精確驗證與完整管線
// ---------------------------------------------------------------------------

///|
/// **精確驗證**：有理 Gram 矩陣 `q` 是否真的是問題的 SOS 憑證。
/// 委由既有的 `sos_verify12`（逐係數相等 + 精確 PSD 檢查）。
pub fn sdp_verify15(problem : SdpProblem15, q : RQMat14) -> Bool {
  sos_verify12(problem.p, problem.basis, q)
}

///|
/// **完整管線**：Clarabel 浮點候選 → 有理重構 → 精確修復 → 精確驗證。
/// 依序嘗試分母上限 10, 10², …, 10⁸；第一個通過驗證的重構即回傳。
/// 全部失敗 ⇒ `(空矩陣, false)`（fail-closed）。
pub fn sdp_round_and_verify15(
  problem : SdpProblem15,
  sol : SdpSolution15,
) -> (RQMat14, Bool) {
  if sol.status != "Solved" {
    return ([], false)
  }
  let mut den = BigInt::from_int(10)
  let mut attempt = 0
  while attempt < 8 {
    match sdp_repair15(problem, sol.q, den) {
      Ok(q) => if sdp_verify15(problem, q) { return (q, true) }
      Err(_) =>
        // 修復失敗：試下一個分母上限
        ignore(())
    }
    den = den * BigInt::from_int(10)
    attempt = attempt + 1
  }
  ([], false)
}

// ---------------------------------------------------------------------------
// 7. 測試問題（附 Clarabel 實際回傳的浮點候選）
// ---------------------------------------------------------------------------

///|
/// 內建測試問題：每題附上 Clarabel 實際求解回傳的浮點 Gram 矩陣
/// （由 `tools/clarabel_solve.py` 對同一問題求解所得，見 `report15.md`）。
/// 這些浮點數是**搜尋候選**；本模組的任務是把它們重構成精確有理數並驗證。
pub fn sdp_problems15() -> Array[(String, SdpProblem15, Array[Array[Double]])] {
  // P1: p = x^4 + 2x^2 y^2 + y^4 = (x^2 + y^2)^2；Clarabel Q ≈ diag(1,2,1)
  let p1 = SdpProblem15::{
    basis: [(2, 0), (1, 1), (0, 2)],
    p: [(4, 0, rq_int(1)), (2, 2, rq_int(2)), (0, 4, rq_int(1))],
  }
  let q1 = [
    [0.9999999999999997, 0.0, -2.3958438500152926e-10],
    [0.0, 2.0000000004791687, 0.0],
    [-2.3958438500152926e-10, 0.0, 0.9999999999999997],
  ]
  // P2: p = x^4 + 4x^2 y^2 + y^4；Clarabel Q ≈ diag(1,4,1)
  let p2 = SdpProblem15::{
    basis: [(2, 0), (1, 1), (0, 2)],
    p: [(4, 0, rq_int(1)), (2, 2, rq_int(4)), (0, 4, rq_int(1))],
  }
  let q2 = [
    [0.9999999999999993, 0.0, -5.07898553456671e-10],
    [0.0, 4.000000001015799, 0.0],
    [-5.07898553456671e-10, 0.0, 0.9999999999999993],
  ]
  // P3: p = x^4 + 2x^3 y + 2x^2 y^2 + y^4（真非對角，max_t 最優點為無理點，
  //     必須經「重構 + 精確修復」才驗得過）
  let p3 = SdpProblem15::{
    basis: [(2, 0), (1, 1), (0, 2)],
    p: [
      (4, 0, rq_int(1)),
      (3, 1, rq_int(2)),
      (2, 2, rq_int(2)),
      (0, 4, rq_int(1)),
    ],
  }
  let q3 = [
    [1.0, 0.9999999999999999, -0.15993597534053092],
    [0.9999999999999999, 2.319871950681062, -3.829899669253574e-21],
    [-0.15993597534053092, -3.829899669253574e-21, 1.0],
  ]
  // P4: p = x^4 + x^2 y^2 + y^4；Clarabel Q ≈ I
  let p4 = SdpProblem15::{
    basis: [(2, 0), (1, 1), (0, 2)],
    p: [(4, 0, rq_int(1)), (2, 2, rq_int(1)), (0, 4, rq_int(1))],
  }
  let q4 = [
    [0.9999999999999998, 0.0, -7.741178364747616e-10],
    [0.0, 1.000000001548236, 0.0],
    [-7.741178364747616e-10, 0.0, 0.9999999999999998],
  ]
  // P5: p = x^6 + x^4 y^2 + x^2 y^4 + y^6（4×4 Gram）；Clarabel Q ≈ I_4
  let p5 = SdpProblem15::{
    basis: [(3, 0), (2, 1), (1, 2), (0, 3)],
    p: [
      (6, 0, rq_int(1)),
      (4, 2, rq_int(1)),
      (2, 4, rq_int(1)),
      (0, 6, rq_int(1)),
    ],
  }
  let q5 = [
    [1.0, 0.0, -2.337742585859739e-08, 0.0],
    [0.0, 1.0000000467548518, 0.0, -2.3377435871919713e-08],
    [-2.337742585859739e-08, 0.0, 1.0000000467548718, 0.0],
    [0.0, -2.3377435871919713e-08, 0.0, 1.0],
  ]
  [
    ("P1 (x^2+y^2)^2", p1, q1),
    ("P2 x^4+4x^2y^2+y^4", p2, q2),
    ("P3 非對角 Gram", p3, q3),
    ("P4 x^4+x^2y^2+y^4", p4, q4),
    ("P5 4x4 Gram", p5, q5),
  ]
}

///|
/// 按序號取測試問題（CLI `sdp-export` / `sdp-verify` 用）。
pub fn sdp_problem_at15(idx : Int32) -> SdpProblem15? {
  if idx == 5 {
    return Some(SdpProblem15::{
      basis: [
        (0, 0),
        (1, 0),
        (0, 1),
        (2, 0),
        (1, 1),
        (0, 2),
        (3, 0),
        (2, 1),
        (1, 2),
        (0, 3),
      ],
      p: [
        (4, 2, rq_one()),
        (2, 4, rq_one()),
        (0, 0, rq_one()),
        (2, 2, rq_int(-3)),
      ],
    })
  }
  let problems = sdp_problems15()
  if idx < 0 || idx >= problems.length() {
    None
  } else {
    Some(problems[idx].1)
  }
}

///|
/// **U6 憑證**：五題 Clarabel 候選全部經「重構 + 修復 + 精確驗證」通過；
/// 另加一題「假候選」必須被拒絕（驗證器不是恆真）。
pub fn sdp_cert15() -> Cert {
  let mut ok = true
  let mut notes = ""
  for item in sdp_problems15() {
    let (name, problem, q_double) = item
    let sol = SdpSolution15::{
      status: "Solved",
      q: q_double,
      t: 1.0,
      r_prim: 1.0e-9,
      r_dual: 1.0e-9,
      iterations: 5,
    }
    let (_q, verified) = sdp_round_and_verify15(problem, sol)
    if !verified {
      ok = false
    }
    notes = notes +
      name +
      "=" +
      (if verified { "驗證過" } else { "失敗" }) +
      "；"
  }
  // 反例：把 P1 的 Gram 矩陣改壞（Q11=3 使係數不守恆）必須被拒絕
  let bad_problem = sdp_problems15()[0].1
  let bad_q : RQMat14 = [
    [rq_int(1), rq_zero(), rq_zero()],
    [rq_zero(), rq_int(3), rq_zero()],
    [rq_zero(), rq_zero(), rq_int(1)],
  ]
  let bad_rejected = !sdp_verify15(bad_problem, bad_q)
  if !bad_rejected {
    ok = false
  }
  notes = notes +
    "假候選拒絕=" +
    (if bad_rejected { "是" } else { "否" })
  Cert::{
    holds: ok,
    slack: if ok {
      1.0
    } else {
      -1.0
    },
    note: "Clarabel 候選有理重構 + 精確修復 + sos_verify12 驗證：" +
    notes,
    witness: [],
  }
}

///|
/// Parse an integer JSON token exactly, without conversion through Double.
fn json_integer15(j : @json.Json) -> BigInt? {
  let text = match j {
    Number(_, repr=Some(s)) => s
    _ => return None
  }
  let mut n = BigInt::from_int(0)
  let mut negative = false
  let mut digits = 0
  for c in text {
    if c == '-' && digits == 0 && !negative {
      negative = true
    } else if c >= '0' && c <= '9' {
      n = n * BigInt::from_int(10) + BigInt::from_int(c.to_int() - 48)
      digits = digits + 1
    } else {
      return None
    }
  }
  if digits == 0 {
    return None
  }
  Some(if negative { -n } else { n })
}

///|
/// Import a two-variable SOS problem from exact integer JSON tokens.
/// Nonnegative exponents are capped to prevent integer overflow and runaway input.
pub fn sdp_problem_import15(text : String) -> Result[SdpProblem15, String] {
  let root = @json.parse(text, preserve_number_repr=true) catch {
    _ => return Err("SDP 問題 JSON 解析失敗")
  }
  let bs = match json_field(root, "basis") {
    Some(Array(a)) => a
    _ => return Err("SDP 問題缺 basis")
  }
  let terms = match json_field(root, "p") {
    Some(Array(a)) => a
    _ => return Err("SDP 問題缺 p")
  }
  if bs.length() == 0 || bs.length() > 100 {
    return Err("basis 大小超出限制")
  }
  let basis : Array[(Int32, Int32)] = []
  for item in bs {
    let a = match item {
      Array(a) => a
      _ => return Err("basis 格式錯誤")
    }
    if a.length() != 2 {
      return Err("basis 格式錯誤")
    }
    let x = match json_integer15(a[0]) {
      Some(v) => v
      None => return Err("指數必須是整數")
    }
    let y = match json_integer15(a[1]) {
      Some(v) => v
      None => return Err("指數必須是整數")
    }
    if x.compare_int(0) < 0 ||
      y.compare_int(0) < 0 ||
      x.compare_int(1000000) > 0 ||
      y.compare_int(1000000) > 0 {
      return Err("指數超出限制")
    }
    let xi = match a[0] {
      Number(v, ..) => v.to_int()
      _ => 0
    }
    let yi = match a[1] {
      Number(v, ..) => v.to_int()
      _ => 0
    }
    basis.push((xi, yi))
  }
  let p : Array[(Int32, Int32, RQ)] = []
  for item in terms {
    let a = match item {
      Array(a) => a
      _ => return Err("p 格式錯誤")
    }
    if a.length() != 4 {
      return Err("p 格式錯誤")
    }
    let x = match json_integer15(a[0]) {
      Some(v) => v
      None => return Err("指數必須是整數")
    }
    let y = match json_integer15(a[1]) {
      Some(v) => v
      None => return Err("指數必須是整數")
    }
    let num = match json_integer15(a[2]) {
      Some(v) => v
      None => return Err("分子必須是整數")
    }
    let den = match json_integer15(a[3]) {
      Some(v) => v
      None => return Err("分母必須是整數")
    }
    if x.compare_int(0) < 0 ||
      y.compare_int(0) < 0 ||
      x.compare_int(2000000) > 0 ||
      y.compare_int(2000000) > 0 ||
      den.compare_int(0) == 0 {
      return Err("指數或分母無效")
    }
    let xi = match a[0] {
      Number(v, ..) => v.to_int()
      _ => 0
    }
    let yi = match a[1] {
      Number(v, ..) => v.to_int()
      _ => 0
    }
    p.push((xi, yi, rq_ratio(num, den)))
  }
  Ok(SdpProblem15::{ basis, p, })
}
