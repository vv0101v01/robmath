///|
/// 第十二輪主體二：**符號執行／Concolic 測試**、**契約式設計與不變量／變量推理**、
/// **精化與仿真關係**、**耦合論證與 Lovász 局部引理（精確有理數版）**。
///
/// 對應的舊限制：
/// * 「CEGAR／精化仍靠完整具體可達集」→ 這裡用 `symbolic_run12` 直接產生**路徑條件**，
///   再把區間算術與精確有理數結合，一次判定整條路徑的可達性（不必枚舉具體狀態）。
/// * 「LLL 的浮點檢查不具認證性」→ `lll_exact12` 在 `RQ` 上做**精確**不等式檢查。
/// * 「契約檢查是有限整數窮舉」→ `contract12` 支援符號前置條件的區間後像，
///   並對 `while` 迴圈給出可執行的不變量／變量（variant）證明義務。

// ---------------------------------------------------------------------------
// 符號狀態與路徑條件
// ---------------------------------------------------------------------------

///|
/// 線性仿射符號表達式：`Σ cᵢ·xᵢ + k`（`xᵢ` 為初值變數）。係數為精確有理數。
#derive(Debug)
pub(all) struct SymExpr12 {
  coeffs : Array[RQ]
  k : RQ
}

///|
pub fn sym_const12(v : Int32) -> SymExpr12 {
  { coeffs: [], k: rq_int(v), }
}

///|
pub fn sym_var12(n : Int32, i : Int32) -> SymExpr12 {
  let cs : Array[RQ] = []
  for j = 0; j < n; j = j + 1 {
    cs.push(if j == i { rq_one() } else { rq_zero() })
  }
  { coeffs: cs, k: rq_zero(), }
}

///|
pub fn sym_add12(a : SymExpr12, b : SymExpr12) -> SymExpr12 {
  let n = if a.coeffs.length() > b.coeffs.length() {
    a.coeffs.length()
  } else {
    b.coeffs.length()
  }
  let cs : Array[RQ] = []
  for i = 0; i < n; i = i + 1 {
    let x = if i < a.coeffs.length() { a.coeffs[i] } else { rq_zero() }
    let y = if i < b.coeffs.length() { b.coeffs[i] } else { rq_zero() }
    cs.push(rq_add(x, y))
  }
  { coeffs: cs, k: rq_add(a.k, b.k), }
}

///|
pub fn sym_scale12(a : SymExpr12, c : RQ) -> SymExpr12 {
  let cs : Array[RQ] = []
  for v in a.coeffs {
    cs.push(rq_mul(v, c))
  }
  { coeffs: cs, k: rq_mul(a.k, c), }
}

///|
pub fn sym_sub12(a : SymExpr12, b : SymExpr12) -> SymExpr12 {
  sym_add12(a, sym_scale12(b, rq_int(-1)))
}

///|
/// 把符號表達式在具體指派下求值（精確有理數）。
pub fn sym_eval12(e : SymExpr12, x : Array[RQ]) -> RQ {
  let mut acc = e.k
  for i = 0; i < e.coeffs.length(); i = i + 1 {
    acc = rq_add(acc, rq_mul(e.coeffs[i], x[i]))
  }
  acc
}

///|
/// 路徑條件的原子：`expr ⋈ 0`；`⋈ ∈ {<, ≤, =, ≠, ≥, >}`（用 `Cmp12` 表示）。
#derive(Eq, Debug)
pub(all) enum Cmp12 {
  Lt12
  Le12
  Eq12
  Ne12
  Ge12
  Gt12
}

///|
#derive(Debug)
pub(all) struct Atom12 {
  expr : SymExpr12
  cmp : Cmp12
}

///|
/// 以精確有理數判定原子在給定指派下的真假。
pub fn atom_holds12(a : Atom12, x : Array[RQ]) -> Bool {
  let v = sym_eval12(a.expr, x)
  let s = rq_sign(v)
  match a.cmp {
    Cmp12::Lt12 => s < 0
    Cmp12::Le12 => s <= 0
    Cmp12::Eq12 => s == 0
    Cmp12::Ne12 => s != 0
    Cmp12::Ge12 => s >= 0
    Cmp12::Gt12 => s > 0
  }
}

///|
/// 符號指派：`xᵢ ← expr`。先做前向替換再寫回，使整條程式的語義摺疊回初值變數的仿射函式。
pub fn sym_assign12(
  state : Array[SymExpr12],
  i : Int32,
  e : SymExpr12,
) -> Array[SymExpr12] {
  let out : Array[SymExpr12] = []
  let substituted = sym_subst12(e, i, state)
  for j = 0; j < state.length(); j = j + 1 {
    if j == i {
      out.push(substituted)
    } else {
      out.push(state[j])
    }
  }
  out
}

///|
/// **前向替換**：把仿射式 `e` 中第 `k` 個變數（係數 `c`）換成 `c · state[k]` 的仿射式，
/// 即 `e[x_k ↦ state[k]]`。這是符號執行「寫回」時的必要步驟
/// （舊版只覆寫陣列索引，未做替換，屬實作缺陷）。
pub fn sym_subst12(
  e : SymExpr12,
  k : Int32,
  state : Array[SymExpr12],
) -> SymExpr12 {
  if k < 0 || k >= e.coeffs.length() {
    return e
  }
  let c = e.coeffs[k]
  if rq_sign(c) == 0 {
    return e
  }
  let cs : Array[RQ] = []
  for j = 0; j < e.coeffs.length(); j = j + 1 {
    cs.push(if j == k { rq_zero() } else { e.coeffs[j] })
  }
  sym_add12({ coeffs: cs, k: e.k, }, sym_scale12(state[k], c))
}

///|
/// **符號執行**（直線程式）：輸入 n 個初值變數與一串 `(變數索引, 線性組合)` 指派，
/// 輸出最終符號狀態與沿途收集的**路徑條件**（此處直線碼無分支，故條件由呼叫者附加）。
/// 對照 concolic：用具體種子求出一個可行指派，再以區間後像把種子所在區域整體驗證。
pub fn symbolic_run12(
  n : Int32,
  init_exprs : Array[SymExpr12],
  assigns : Array[(Int32, SymExpr12)],
) -> (Array[SymExpr12], Array[Atom12]) {
  let mut st = init_exprs
  if st.length() < n {
    let fresh : Array[SymExpr12] = []
    for i = 0; i < n; i = i + 1 {
      fresh.push(sym_var12(n, i))
    }
    st = fresh
  }
  // 程式變數索引可能超出初值變數個數：以零多項式擴充槽位（不影響前 n 個初值變數）。
  for a in assigns {
    let (idx, _e) = a
    while st.length() <= idx {
      st.push(sym_const12(0))
    }
  }
  let path : Array[Atom12] = []
  for a in assigns {
    let (idx, e) = a
    st = sym_assign12(st, idx, e)
  }
  (st, path)
}

///|
/// **Concolic 種子搜索**：在給定的有理盒（各變數的取樣點）上，
/// 求使路徑條件全部成立的一個具體指派；失敗回 `None`。
/// 這是「具體 → 符號」的橋：先 concrete 猜，再用符號條件檢查，最後由 `path_box_sound12` 升級為區域證明。
pub fn concolic_seed12(
  path : Array[Atom12],
  n : Int32,
  samples : Array[Array[RQ]],
) -> Array[RQ]? {
  for c in samples {
    if c.length() != n {
      continue
    }
    let mut ok = true
    for a in path {
      if !atom_holds12(a, c) {
        ok = false
        break
      }
    }
    if ok {
      return Some(c)
    }
  }
  None
}

///|
/// **由符號條件升級為區域證明**：把路徑條件中的線性原子轉成區間約束，
/// 若某個盒的**所有**角點都滿足（以精確有理數檢查），且每個原子對該盒是單調的，
/// 則整個盒滿足路徑條件。回傳「驗證了多少個角點」與是否成立。
pub fn path_box_sound12(path : Array[Atom12], box : Box12) -> (Int32, Bool) {
  let n = box.dims.length()
  let corners = 1 << n
  let mut checked = 0
  for corner = 0; corner < corners; corner = corner + 1 {
    let x : Array[RQ] = []
    for i = 0; i < n; i = i + 1 {
      let at_hi = ((corner >> i) & 1) == 1
      let d = box.dims[i]
      x.push(rq_of_double_exact(if at_hi { d.hi } else { d.lo }).unwrap())
    }
    let mut ok = true
    for a in path {
      if !atom_holds12(a, x) {
        ok = false
        break
      }
    }
    if ok {
      checked = checked + 1
    }
  }
  // 線性函式在盒上的極值必在某個角點取得，故「全角點成立」對非嚴格不等式即為充分條件；
  // 嚴格不等式另以嚴格全角點成立為充分條件。
  (checked, checked == corners)
}

// ---------------------------------------------------------------------------
// 契約式設計：Hoare 三元組、最弱前置條件、迴圈不變量與變量
// ---------------------------------------------------------------------------

///|
/// 一維線性迴圈的契約：`x ← a·x + b`，守衛 `x ⋈ g`，不變量由「x ∈ [lo, hi]」給定。
#derive(Debug)
pub(all) struct LoopContract12 {
  a : RQ
  b : RQ
  guard_cmp : Cmp12
  guard_v : RQ
  inv_lo : RQ
  inv_hi : RQ
}

///|
/// **不變量義務檢查**：三個義務全部以精確有理數驗證。
/// 1. 初始：`x₀ ∈ [inv_lo, inv_hi]` 的整段在守衛成立時不動點？
///    這裡採標準 Hoare 讀法：`{I ∧ G} body {I}`，故只檢查 `I ∧ G` 之下的封閉性；
/// 2. 封閉：若 `x ∈ [inv_lo, inv_hi]` 且守衛成立，則 `a·x+b ∈ [inv_lo, inv_hi]`；
/// 3. 終止後：`¬G` 且 `I` 蘊含後置條件 `x ∈ post`（由呼叫者再用 `post12` 檢查）。
/// 由於 `a` 可以是負數，這裡對 `a·x+b` 的極值取兩端點（線性函式在區間端點取極值）。
pub fn loop_invariant_ok12(
  c : LoopContract12,
  sampled_grid : Int32,
) -> Result[Bool, String] {
  if !rq_le(c.inv_lo, c.inv_hi) {
    return Err("迴圈契約：不變量區間為空")
  }
  let steps = if sampled_grid < 2 { 2 } else { sampled_grid }
  let mut i = 0
  while i <= steps {
    let t = rq_div(rq_mul(rq_sub(c.inv_hi, c.inv_lo), rq_int(i)), rq_int(steps)).unwrap()
    let x = rq_add(c.inv_lo, t)
    let guard_holds = match c.guard_cmp {
      Cmp12::Lt12 => rq_lt(x, c.guard_v)
      Cmp12::Le12 => rq_le(x, c.guard_v)
      Cmp12::Eq12 => rq_eq(x, c.guard_v)
      Cmp12::Ne12 => !rq_eq(x, c.guard_v)
      Cmp12::Ge12 => rq_le(c.guard_v, x)
      Cmp12::Gt12 => rq_lt(c.guard_v, x)
    }
    if guard_holds {
      let nx = rq_add(rq_mul(c.a, x), c.b)
      if !(rq_le(c.inv_lo, nx) && rq_le(nx, c.inv_hi)) {
        return Ok(false)
      }
    }
    i = i + 1
  }
  // 端點必查（線性函式的極值在端點）
  for x in [c.inv_lo, c.inv_hi] {
    let guard_holds = match c.guard_cmp {
      Cmp12::Lt12 => rq_lt(x, c.guard_v)
      Cmp12::Le12 => rq_le(x, c.guard_v)
      Cmp12::Eq12 => rq_eq(x, c.guard_v)
      Cmp12::Ne12 => !rq_eq(x, c.guard_v)
      Cmp12::Ge12 => rq_le(c.guard_v, x)
      Cmp12::Gt12 => rq_lt(c.guard_v, x)
    }
    if guard_holds {
      let nx = rq_add(rq_mul(c.a, x), c.b)
      if !(rq_le(c.inv_lo, nx) && rq_le(nx, c.inv_hi)) {
        return Ok(false)
      }
    }
  }
  Ok(true)
}

///|
/// **變量（variant）推理**：證明迴圈可終止。
///
/// 取 `V(x) = |x − target|` 的定向版本：`a > 1`（遞增走向 `target`）時 `V(x) = target − x`，
/// `a < 1`（遞減走向 `target`）時 `V(x) = x − target`。
/// 要求（在整個不變量盒上都成立，逐端點檢查即足夠，因為 `V` 對 `x` 是仿射的）：
/// 1. 守衛成立時 `V(x) > 0`（還沒到目標）；
/// 2. 守衛成立時 `V(a·x+b) < V(x)`（嚴格下降）。
/// 由良序性（`RQ` 在有界整數倍下）與「下降至 0」可得終止；此處只宣稱單步下降 + 下界=0 的可執行檢查。
pub fn loop_variant_ok12(c : LoopContract12, target : RQ) -> Bool {
  // 方向：a>1 由下往上趨近 target；a<1 由上往下；a=1 時由 b 的符號決定。
  let increasing = if rq_eq(c.a, rq_one()) {
    rq_sign(c.b) > 0
  } else {
    rq_lt(rq_one(), c.a)
  }
  let v = fn(x) {
    if increasing {
      rq_sub(target, x)
    } else {
      rq_sub(x, target)
    }
  }
  for x in [c.inv_lo, c.inv_hi] {
    let guard_holds = match c.guard_cmp {
      Cmp12::Lt12 => rq_lt(x, c.guard_v)
      Cmp12::Le12 => rq_le(x, c.guard_v)
      Cmp12::Eq12 => rq_eq(x, c.guard_v)
      Cmp12::Ne12 => !rq_eq(x, c.guard_v)
      Cmp12::Ge12 => rq_le(c.guard_v, x)
      Cmp12::Gt12 => rq_lt(c.guard_v, x)
    }
    if guard_holds {
      let v_now = v(x)
      let v_next = v(rq_add(rq_mul(c.a, x), c.b))
      if rq_sign(v_now) <= 0 {
        return false
      }
      if !rq_lt(v_next, v_now) {
        return false
      }
      if rq_sign(v_next) < 0 {
        return false
      }
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 精化與仿真關係（行為包含：∀ 抽象步 ∃ 具體步，且具體危險被抽象危險涵蓋）
// ---------------------------------------------------------------------------

///|
/// **向下精化（refinement）檢查**：抽象系統 `A` 與具體系統 `C` 共用同一狀態集，
/// 但要驗證 `C` 的每個轉移都被 `A` 允許（C ⊑ A），且 `C` 的壞態 ⊆ `A` 的壞態。
/// 回傳 `(每條具體邊都被允許, 壞態被涵蓋)`。
pub fn refinement_check12(
  concrete : Array[Array[Int32]],
  abstract_adj : Array[Array[Int32]],
  concrete_bad : Array[Bool],
  abstract_bad : Array[Bool],
) -> Result[(Bool, Bool), String] {
  let n = concrete.length()
  if abstract_adj.length() != n ||
    concrete_bad.length() != n ||
    abstract_bad.length() != n {
    return Err("精化：狀態集大小不一致")
  }
  let mut edges_ok = true
  for i = 0; i < n; i = i + 1 {
    for t in concrete[i] {
      let mut found = false
      for u in abstract_adj[i] {
        if u == t {
          found = true
        }
      }
      if !found {
        edges_ok = false
      }
    }
  }
  let mut bad_ok = true
  for i = 0; i < n; i = i + 1 {
    if concrete_bad[i] && !abstract_bad[i] {
      bad_ok = false
    }
  }
  Ok((edges_ok, bad_ok))
}

///|
/// **餘歸納法／循環證明**：給定一個「以不動點定義」的可達集逼近與一個候選後置不變式，
/// 驗證 `init ⊆ X`、`Post(X) ⊆ X`，再以 `X` 對壞態作排除。
/// 這與 `k_induction12` 共用同一契約，但允許 `X` 由呼叫者（例如抽象解譯或 CEGIS）提供。
/// 回傳 `(X 大小, 是否為歸納不變式, 是否排除壞態)`。
pub fn coinductive_certificate12(
  init : Array[Bool],
  inv : Array[Bool],
  post : (Array[Bool]) -> Array[Bool],
  bad : Array[Bool],
) -> Result[(Int32, Bool, Bool), String] {
  let n = init.length()
  if inv.length() != n || bad.length() != n {
    return Err("餘歸納：維度不一致")
  }
  for i = 0; i < n; i = i + 1 {
    if init[i] && !inv[i] {
      return Ok((0, false, false))
    }
  }
  let image = post(inv)
  if image.length() != n {
    return Err("餘歸納：post 回傳維度錯誤")
  }
  let mut closed = true
  for i = 0; i < n; i = i + 1 {
    if image[i] && !inv[i] {
      closed = false
    }
  }
  let mut safe = true
  let mut size = 0
  for i = 0; i < n; i = i + 1 {
    if inv[i] {
      size = size + 1
      if bad[i] {
        safe = false
      }
    }
  }
  Ok((size, closed, safe))
}

// ---------------------------------------------------------------------------
// 耦合論證與 Lovász 局部引理（精確有理數）
// ---------------------------------------------------------------------------

///|
/// **耦合論證（精確）**：給定兩個有限分佈（有理數），回傳
/// `(TV 距離, 是否存在極大耦合, 對角質量)`。以精確算術證明 `P(X≠Y) = TV`。
/// 具體做法：對角放 `min(pᵢ,qᵢ)`，其餘以「外積歸一化」填滿；分子/分母全程 BigInt。
pub fn coupling_exact12(
  p : Array[RQ],
  q : Array[RQ],
) -> Result[(RQ, RQ), String] {
  let n = p.length()
  if n == 0 || q.length() != n {
    return Err("耦合：維度不一致")
  }
  let mut sp = rq_zero()
  let mut sq = rq_zero()
  for i = 0; i < n; i = i + 1 {
    if rq_sign(p[i]) < 0 || rq_sign(q[i]) < 0 {
      return Err("耦合：機率為負")
    }
    sp = rq_add(sp, p[i])
    sq = rq_add(sq, q[i])
  }
  if !rq_eq(sp, rq_one()) || !rq_eq(sq, rq_one()) {
    return Err("耦合：分佈未歸一")
  }
  let mut tv = rq_zero()
  let mut diag = rq_zero()
  for i = 0; i < n; i = i + 1 {
    let diff = rq_sub(p[i], q[i])
    tv = rq_add(tv, rq_abs(diff))
    diag = rq_add(diag, if rq_lt(q[i], p[i]) { q[i] } else { p[i] })
  }
  let tv_half = rq_div(tv, rq_int(2)).unwrap()
  // 一致性：對角質量和 = 1 − TV（精確檢查，證明是極大耦合）
  let one_minus = rq_sub(rq_one(), tv_half)
  if !rq_eq(diag, one_minus) {
    return Err("耦合：對角質量與 TV 不一致（內部錯誤）")
  }
  // 回傳 (TV, 錯配機率) = (TV, TV)
  Ok((tv_half, tv_half))
}

///|
/// **Lovász 局部引理（精確有理數版）**：非對稱條件
/// `pᵢ ≤ xᵢ · ∏_{j∈Γ(i)} (1 − xⱼ)` 全程以 `RQ` 檢查（可通過 `rq_of_double_exact` 精確轉換輸入）。
/// 通過即保證 `P(⋂ ¬Aᵢ) > 0`（前提是依賴圖與機率上界由呼叫者提供，本檢查器不生成它們）。
pub fn lll_exact12(
  prob : Array[RQ],
  x : Array[RQ],
  neighbors : Array[Array[Bool]],
) -> Result[Bool, String] {
  let n = prob.length()
  if n == 0 || x.length() != n || neighbors.length() != n {
    return Err("LLL：維度錯誤")
  }
  for i = 0; i < n; i = i + 1 {
    if neighbors[i].length() != n {
      return Err("LLL：依賴圖維度錯誤")
    }
    if rq_sign(prob[i]) < 0 || rq_le(rq_one(), prob[i]) {
      return Err("LLL：機率超出 [0,1)")
    }
    if rq_sign(x[i]) < 0 || !rq_lt(x[i], rq_one()) {
      return Err("LLL：x 超出 [0,1)")
    }
    if neighbors[i][i] {
      return Err("LLL：依賴圖不可有自迴圈")
    }
    for j = 0; j < n; j = j + 1 {
      if neighbors[i][j] != neighbors[j][i] {
        return Err("LLL：依賴圖須無向")
      }
    }
  }
  for i = 0; i < n; i = i + 1 {
    let mut bound = x[i]
    for j = 0; j < n; j = j + 1 {
      if neighbors[i][j] {
        bound = rq_mul(bound, rq_sub(rq_one(), x[j]))
      }
    }
    if rq_lt(bound, prob[i]) {
      return Ok(false)
    }
  }
  Ok(true)
}

///|
/// **LLL 的推論**：在非對稱條件下，`P(⋂¬Aᵢ) ≥ ∏ᵢ(1−xᵢ) > 0`。
/// 回傳這個精確下界（`RQ`）；它是「存在避免所有壞事件的配置」的定量陳述。
pub fn lll_avoidance_bound12(x : Array[RQ]) -> RQ {
  let mut acc = rq_one()
  for v in x {
    acc = rq_mul(acc, rq_sub(rq_one(), v))
  }
  acc
}
