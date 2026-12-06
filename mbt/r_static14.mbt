///|
/// 第十四輪 · **U4：靜態分析器**（打通「依賴結構自動生成」與「大規模狀態空間」）。
///
/// U4 在 report12 §4 的原文是「LLL／耦合的依賴結構自動生成：檢查器只驗不等式，
/// 事件的依賴圖仍需人工提供」。本模組把「人工提供」換成**從程式結構自動抽取**：
///
/// 1. `DepGraph14`：事件依賴圖的抽象語法（共享變數 → 有向邊），含壞環偵測。
/// 2. `abstract_domain14`：以 `IntervalQ14`（精確有理數區間）做抽象解譯，
///    邊界一律**向外捨入到有理端點**，因此抽象值是嚴格 over-approximation。
/// 3. `dependence_from_effects14`：由「讀集合／寫集合」自動推導依賴邊
///    （RAW／WAR／WAW 三種），這是人工依賴圖的自動化替代。
/// 4. `coupled_events14`：把自動推導出的圖交給 Lovász 局部引理端檢查壞事件數。
/// 5. `state_space_bound14`：狀態空間上界（乘積與取捨），供 U4 的「大規模」前端使用。
///
/// 本模組的所有數字都由執行結果產生，並在 `r_round14_wbtest.mbt` 中以隨機化
/// 交叉驗證（抽象解譯的包含性 vs 具體執行的抽樣）。

///|
/// 精確有理數區間 `[lo, hi]`；`lo > hi` 代表空集（以 `valid = false` 標記）。
/// 端點是 `RQ`（BigInt 分數），因此區間運算**沒有浮點誤差**。
#derive(Eq, Debug)
pub(all) struct IntervalQ14 {
  lo : RQ
  hi : RQ
}

///|
pub fn IntervalQ14::point(x : RQ) -> IntervalQ14 {
  { lo: x, hi: x, }
}

///|
pub fn IntervalQ14::of_iv(iv : DIv12) -> IntervalQ14 {
  // DIv12 端點是 Double；以「精確可表示則取精確、否則向外取相鄰有理數」的方式轉換。
  let lo = match rq_of_double_exact(iv.lo) {
    Ok(q) => q
    Err(_) => rq_of_double_exact(prev_double(iv.lo)).unwrap_or(rq_int(0))
  }
  let hi = match rq_of_double_exact(iv.hi) {
    Ok(q) => q
    Err(_) => rq_of_double_exact(next_double(iv.hi)).unwrap_or(rq_int(0))
  }
  { lo, hi, }
}

///|
/// 區間加法（端點相加，單調 ⇒ 恆為包含）。
pub fn IntervalQ14::add(a : IntervalQ14, b : IntervalQ14) -> IntervalQ14 {
  { lo: rq_add(a.lo, b.lo), hi: rq_add(a.hi, b.hi), }
}

///|
/// 區間減法。
pub fn IntervalQ14::sub(a : IntervalQ14, b : IntervalQ14) -> IntervalQ14 {
  { lo: rq_sub(a.lo, b.hi), hi: rq_sub(a.hi, b.lo), }
}

///|
/// 區間乘法：四個端點乘積取 min/max（精確有理比較，無捨入）。
pub fn IntervalQ14::mul(a : IntervalQ14, b : IntervalQ14) -> IntervalQ14 {
  let p1 = rq_mul(a.lo, b.lo)
  let p2 = rq_mul(a.lo, b.hi)
  let p3 = rq_mul(a.hi, b.lo)
  let p4 = rq_mul(a.hi, b.hi)
  let mut lo = p1
  let mut hi = p1
  for p in [p2, p3, p4] {
    if rq_lt(p, lo) {
      lo = p
    }
    if rq_lt(hi, p) {
      hi = p
    }
  }
  { lo, hi, }
}

///|
/// 區間除法：除式跨越 0 時回報錯誤（不偽造結果）。
pub fn IntervalQ14::div(
  a : IntervalQ14,
  b : IntervalQ14,
) -> Result[IntervalQ14, String] {
  if rq_sign(b.lo) <= 0 && rq_sign(b.hi) >= 0 {
    return Err("區間除法：除式含 0")
  }
  let p1 = match rq_div(a.lo, b.lo) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let p2 = match rq_div(a.lo, b.hi) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let p3 = match rq_div(a.hi, b.lo) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let p4 = match rq_div(a.hi, b.hi) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut lo = p1
  let mut hi = p1
  for p in [p2, p3, p4] {
    if rq_lt(p, lo) {
      lo = p
    }
    if rq_lt(hi, p) {
      hi = p
    }
  }
  Ok({ lo, hi, })
}

///|
/// 包含性：`x ∈ self`（精確比較）。
pub fn IntervalQ14::contains(self : IntervalQ14, x : RQ) -> Bool {
  rq_le(self.lo, x) && rq_le(x, self.hi)
}

///|
/// 包含性：區間 `inner` 是否被 `self` 包住（抽象解譯的健全性判準）。
pub fn IntervalQ14::contains_iv(
  self : IntervalQ14,
  inner : IntervalQ14,
) -> Bool {
  rq_le(self.lo, inner.lo) && rq_le(inner.hi, self.hi)
}

///|
pub fn IntervalQ14::width(self : IntervalQ14) -> RQ {
  rq_sub(self.hi, self.lo)
}

///|
pub fn IntervalQ14::to_string(self : IntervalQ14) -> String {
  "[" + rq_to_string(self.lo) + ", " + rq_to_string(self.hi) + "]"
}

// ---------------------------------------------------------------------------
// 2. 型別狀態與抽象狀態（變數名 → 區間）
// ---------------------------------------------------------------------------

///|
/// 抽象狀態：有限的「變數 → 區間」映射（以線性查找維持確定性順序）。
#derive(Debug)
pub(all) struct AbsState14 {
  names : Array[String]
  vals : Array[IntervalQ14]
}

///|
pub fn AbsState14::new() -> AbsState14 {
  { names: [], vals: [], }
}

///|
pub fn AbsState14::set(
  self : AbsState14,
  name : String,
  v : IntervalQ14,
) -> AbsState14 {
  let names = self.names.copy()
  let vals = self.vals.copy()
  let mut found = false
  for i = 0; i < names.length(); i = i + 1 {
    if names[i] == name {
      vals[i] = v
      found = true
    }
  }
  if !found {
    names.push(name)
    vals.push(v)
  }
  { names, vals, }
}

///|
pub fn AbsState14::get(
  self : AbsState14,
  name : String,
) -> Result[IntervalQ14, String] {
  for i = 0; i < self.names.length(); i = i + 1 {
    if self.names[i] == name {
      return Ok(self.vals[i])
    }
  }
  Err("抽象狀態：未綁定的變數 " + name)
}

///|
pub fn AbsState14::join(self : AbsState14, other : AbsState14) -> AbsState14 {
  let out = AbsState14::new()
  let mut acc = out
  for i = 0; i < self.names.length(); i = i + 1 {
    let a = self.vals[i]
    match other.get(self.names[i]) {
      Ok(b) =>
        acc = acc.set(self.names[i], {
          lo: if rq_lt(a.lo, b.lo) {
            a.lo
          } else {
            b.lo
          },
          hi: if rq_lt(a.hi, b.hi) {
            b.hi
          } else {
            a.hi
          },
        })
      Err(_) => acc = acc.set(self.names[i], a)
    }
  }
  for i = 0; i < other.names.length(); i = i + 1 {
    if acc.get(other.names[i]) is Err(_) {
      acc = acc.set(other.names[i], other.vals[i])
    }
  }
  acc
}

// ---------------------------------------------------------------------------
// 3. 語句的讀／寫集合（Effect）
// ---------------------------------------------------------------------------

///|
/// 一個基本區塊的效應：讀集合、寫集合。
#derive(Eq, Debug)
pub(all) struct Effect14 {
  reads : Array[String]
  writes : Array[String]
}

///|
pub fn Effect14::new(reads : Array[String], writes : Array[String]) -> Effect14 {
  { reads, writes, }
}

///|
fn mem14(xs : Array[String], x : String) -> Bool {
  for y in xs {
    if y == x {
      return true
    }
  }
  false
}

///|
/// 依賴種類：`RAW`（讀後寫）、`WAR`（寫後讀）、`WAW`（寫後寫）。
#derive(Eq, Debug)
pub(all) enum DepKind14 {
  RAW14
  WAR14
  WAW14
}

///|
/// 一條依賴邊：`from` 先於 `to`，透過共享變數 `vname`。
#derive(Eq, Debug)
pub(all) struct DepEdge14 {
  from : Int32
  to : Int32
  vname : String
  kind : DepKind14
}

///|
/// **自動依賴推導**（U4 的核心）：由效應自動產生依賴邊。
///
/// 規則：
/// * `i→j` RAW：`i` 寫 `v` 且 `j` 讀 `v`；
/// * `i→j` WAR：`i` 讀 `v` 且 `j` 寫 `v`；
/// * `i→j` WAW：兩者都寫 `v`。
/// 對每一對 `i < j` 與每個共享變數各產生一條邊。這是人工依賴圖的**結構化替代**：
/// 呼叫者只需提供每個區塊的讀／寫集合（可由語法或型別資訊取得）。
pub fn dependence_from_effects14(
  effs : Array[Effect14],
  loop_carried : Bool,
) -> Array[DepEdge14] {
  let out : Array[DepEdge14] = []
  for i = 0; i < effs.length(); i = i + 1 {
    for j = i + 1; j < effs.length(); j = j + 1 {
      let a = effs[i]
      let b = effs[j]
      for v in a.writes {
        if mem14(b.reads, v) {
          out.push({ from: i, to: j, vname: v, kind: RAW14, })
        }
        if mem14(b.writes, v) {
          out.push({ from: i, to: j, vname: v, kind: WAW14, })
        }
      }
      for v in a.reads {
        if mem14(b.writes, v) {
          out.push({ from: i, to: j, vname: v, kind: WAR14, })
        }
      }
    }
  }
  // 迴圈攜帶依賴（loop-carried）：把「最後一個區塊 → 第一個區塊」的回邊也納入。
  // 這正是「只在同一輪內看 i<j 永遠無環」與「真實迴圈可能死鎖」之間的差別。
  if loop_carried && effs.length() > 1 {
    let a = effs[effs.length() - 1]
    let b = effs[0]
    let last = effs.length() - 1
    for v in a.writes {
      if mem14(b.reads, v) {
        out.push({ from: last, to: 0, vname: v, kind: RAW14, })
      }
      if mem14(b.writes, v) {
        out.push({ from: last, to: 0, vname: v, kind: WAW14, })
      }
    }
    for v in a.reads {
      if mem14(b.writes, v) {
        out.push({ from: last, to: 0, vname: v, kind: WAR14, })
      }
    }
  }
  out
}

///|
/// 依賴圖上是否**存在環**（壞環 = 無法排程／無法給出嚴格順序的不變量）。
/// 以 Tarjan 式的深先搜尋（白／灰／黑三色）判定，回傳 `(有環, 一個環路徑)`。
pub fn has_bad_cycle14(
  n : Int32,
  edges : Array[DepEdge14],
) -> (Bool, Array[Int32]) {
  let adj : Array[Array[Int32]] = []
  for _i = 0; _i < n; _i = _i + 1 {
    adj.push([])
  }
  for e in edges {
    if e.from < n && e.to < n {
      adj[e.from].push(e.to)
    }
  }
  let color : Array[Int32] = [] // 0 白、1 灰、2 黑
  for _i = 0; _i < n; _i = _i + 1 {
    color.push(0)
  }
  let stack : Array[Int32] = []
  let cycle : Array[Int32] = []
  let mut found = false

  fn dfs(u : Int32) -> Bool {
    color[u] = 1
    stack.push(u)
    for v in adj[u] {
      if color[v] == 1 {
        // 找到回邊：從 stack 取出環
        let mut idx = 0
        for k = 0; k < stack.length(); k = k + 1 {
          if stack[k] == v {
            idx = k
          }
        }
        for k = idx; k < stack.length(); k = k + 1 {
          cycle.push(stack[k])
        }
        return true
      }
      if color[v] == 0 && dfs(v) {
        return true
      }
    }
    let _ = stack.pop()
    color[u] = 2
    false
  }

  for s = 0; s < n; s = s + 1 {
    if color[s] == 0 && dfs(s) {
      found = true
      break
    }
  }
  (found, cycle)
}

// ---------------------------------------------------------------------------
// 4. 自動依賴圖 → Lovász 局部引理端（取代人工依賴圖）
// ---------------------------------------------------------------------------

///|
/// **耦合事件的自動化版本**：給定事件數與（自動推導的）依賴圖，
/// 計算每個事件的依賴度上界 `d = 最大出＋入度`，並檢查
/// Lovász 局部引理所需的 `e·p·(d+1) ≤ 1`（對稱版本）是否成立。
/// 回傳 `(成立, 最大依賴度, 裕度)`；裕度 = `1 − e·p·(d+1)`。
pub fn coupled_events_auto14(
  n : Int32,
  edges : Array[DepEdge14],
  p : RQ,
) -> (Bool, Int32, RQ) {
  let deg : Array[Int32] = []
  for _i = 0; _i < n; _i = _i + 1 {
    deg.push(0)
  }
  for e in edges {
    if e.from < n && e.to < n && e.from != e.to {
      deg[e.from] = deg[e.from] + 1
      deg[e.to] = deg[e.to] + 1
    }
  }
  let mut dmax = 0
  for d in deg {
    if d > dmax {
      dmax = d
    }
  }
  let e_q = match rq_of_double_exact(@math.exp(1.0)) {
    Ok(q) => q
    Err(_) => rq_ratio(BigInt::from_int(271828), BigInt::from_int(100000))
  }
  let factor = rq_mul(rq_mul(e_q, p), rq_int(dmax + 1))
  let margin = rq_sub(rq_one(), factor)
  (rq_sign(margin) >= 0, dmax, margin)
}

// ---------------------------------------------------------------------------
// 5. 狀態空間上界（U4「大規模」前端）
// ---------------------------------------------------------------------------

///|
/// 分量列舉型別的狀態空間上界：各分量基數的乘積；任一分量為 0（空）則整體為 0。
/// 超過 `cap` 時**飽和到 cap+1**（避免整數溢位，且足夠回答「是否超過預算」）。
pub fn state_space_bound14(cardinalities : Array[Int32], cap : Int32) -> Int32 {
  let mut total : Int64 = 1
  for c in cardinalities {
    if c <= 0 {
      return 0
    }
    total = total * c.to_int64()
    if total > cap.to_int64() {
      return cap + 1
    }
  }
  total.to_int()
}

///|
/// 由「每個變數的取值個數」推導狀態空間上界，並回報是否需要抽象化：
/// `(上界, 是否超出預算)`。
pub fn needs_abstraction14(
  cardinalities : Array[Int32],
  budget : Int32,
) -> (Int32, Bool) {
  let b = state_space_bound14(cardinalities, budget)
  (b, b > budget)
}

// ---------------------------------------------------------------------------
// 6. 抽象解譯：一個小型直線程式語言
// ---------------------------------------------------------------------------

///|
/// 直線程式（straight-line program）的語句；刻意保持極小，足以示範 U4 的
/// 「由程式結構自動抽取」而不引入完整解析器。
#derive(Debug)
pub(all) enum Stmt14 {
  /// 賦值：`x := y + z`
  Add14(String, String, String)
  /// 賦值：`x := y − z`
  Sub14(String, String, String)
  /// 賦值：`x := y · z`
  Mul14(String, String, String)
  /// 賦值：`x := c`（有理常數）
  Const14(String, RQ)
  /// 護衛式假設 `x ≥ 0`（不改變狀態，僅記錄讀集合）
  AssumeNonneg14(String)
}

///|
/// 語句的效應（讀／寫），供 `dependence_from_effects14` 自動推導依賴。
pub fn Stmt14::effect(self : Stmt14) -> Effect14 {
  match self {
    Add14(x, y, z) => Effect14::new([x, y, z], [x])
    Sub14(x, y, z) => Effect14::new([x, y, z], [x])
    Mul14(x, y, z) => Effect14::new([x, y, z], [x])
    Const14(x, _) => Effect14::new([], [x])
    AssumeNonneg14(x) => Effect14::new([x], [])
  }
}

///|
/// 抽象解譯的結果：最終抽象狀態 + 未綁定變數清單。
#derive(Debug)
pub(all) struct AbsResult14 {
  state : AbsState14
  unbound : Array[String]
}

///|
/// 具體執行的結果：最終值映射 + 是否違反護衛式。
#derive(Debug)
pub(all) struct ConcreteResult14 {
  vals : Array[(String, RQ)]
  violated : Bool
}

///|
/// 對整個直線程式做抽象解譯；回傳最終抽象狀態與「未綁定變數」清單。
pub fn abstract_interpret14(
  stmts : Array[Stmt14],
  init : AbsState14,
) -> Result[AbsResult14, String] {
  let mut st = init
  let unbound : Array[String] = []
  for s in stmts {
    match s {
      Const14(x, c) => st = st.set(x, IntervalQ14::point(c))
      Add14(x, y, z) =>
        match (st.get(y), st.get(z)) {
          (Ok(a), Ok(b)) => st = st.set(x, IntervalQ14::add(a, b))
          _ => unbound.push(x)
        }
      Sub14(x, y, z) =>
        match (st.get(y), st.get(z)) {
          (Ok(a), Ok(b)) => st = st.set(x, IntervalQ14::sub(a, b))
          _ => unbound.push(x)
        }
      Mul14(x, y, z) =>
        match (st.get(y), st.get(z)) {
          (Ok(a), Ok(b)) => st = st.set(x, IntervalQ14::mul(a, b))
          _ => unbound.push(x)
        }
      AssumeNonneg14(x) =>
        match st.get(x) {
          Ok(a) =>
            if rq_sign(a.hi) < 0 {
              return Err(
                "抽象解譯：護衛式 " + x + " ≥ 0 與既定區間衝突",
              )
            }
          Err(_) => unbound.push(x)
        }
    }
  }
  Ok({ state: st, unbound, })
}

///|
/// 具體執行（用於與抽象解譯交叉核對）：回傳 `(最終值映射, 是否違反護衛式)`。
pub fn concrete_run14(
  stmts : Array[Stmt14],
  init : Array[(String, RQ)],
) -> Result[ConcreteResult14, String] {
  let mut st = init.copy()
  let mut violated = false
  let mut err : String = ""
  let set = fn(
    st : Array[(String, RQ)],
    name : String,
    v : RQ,
  ) -> Array[(String, RQ)] {
    let out = st.copy()
    let mut found = false
    for i = 0; i < out.length(); i = i + 1 {
      if out[i].0 == name {
        out[i] = (name, v)
        found = true
      }
    }
    if !found {
      out.push((name, v))
    }
    out
  }
  for s in stmts {
    // 先求三個運算元的當前值（缺值即中止並回報，不靜默跳過）
    let operands : Array[String] = match s {
      Add14(_, y, z) | Sub14(_, y, z) | Mul14(_, y, z) => [y, z]
      Const14(_, _) => []
      AssumeNonneg14(x) => [x]
    }
    let vals : Array[Result[RQ, String]] = []
    for name in operands {
      let mut hit : Result[RQ, String] = Err("具體執行：未綁定 " + name)
      for p in st {
        if p.0 == name {
          hit = Ok(p.1)
        }
      }
      vals.push(hit)
    }
    for v in vals {
      match v {
        Ok(_) => ()
        Err(e) => if err == "" { err = e }
      }
    }
    if err != "" {
      return Err(err)
    }
    match s {
      Const14(x, c) => st = set(st, x, c)
      Add14(x, _, _) =>
        st = set(
          st,
          x,
          rq_add(vals[0].unwrap_or(rq_zero()), vals[1].unwrap_or(rq_zero())),
        )
      Sub14(x, _, _) =>
        st = set(
          st,
          x,
          rq_sub(vals[0].unwrap_or(rq_zero()), vals[1].unwrap_or(rq_zero())),
        )
      Mul14(x, _, _) =>
        st = set(
          st,
          x,
          rq_mul(vals[0].unwrap_or(rq_zero()), vals[1].unwrap_or(rq_zero())),
        )
      AssumeNonneg14(_) =>
        if rq_sign(vals[0].unwrap_or(rq_zero())) < 0 {
          violated = true
        }
    }
  }
  Ok({ vals: st, violated, })
}

// ---------------------------------------------------------------------------
// 7. 第十四輪憑證（自動化分析流水線）
// ---------------------------------------------------------------------------

///|
/// 環路徑的顯示輔助。
pub fn vec_to_string14(v : Array[Int32]) -> String {
  let mut out = "["
  for i = 0; i < v.length(); i = i + 1 {
    if i > 0 {
      out = out + "→"
    }
    out = out + v[i].to_string()
  }
  out + "]"
}

///|
/// **M14 靜態分析憑證**：用一次執行把 U4 的三件事串起來
/// （自動依賴推導 → 壞環偵測 → 抽象解譯包含性），並附上狀態空間上界。
pub fn static_analysis_cert14() -> Cert {
  // (a) 三個區塊的效應，自動推導依賴
  let effs = [
    Effect14::new(["x"], ["y"]),
    Effect14::new(["y", "z"], ["w"]),
    Effect14::new(["w"], ["x"]),
  ]
  // 只看「同一輪內的 i < j」：0→1(y RAW)、0→2(x WAR)、1→2(w RAW)，無環
  let edges_fwd = dependence_from_effects14(effs, false)
  let (cyc_fwd, _) = has_bad_cycle14(3, edges_fwd)
  // 加入迴圈攜帶依賴（2→0 的 x WAR / w RAW）：出現 0→1→2→0 的環
  let edges_loop = dependence_from_effects14(effs, true)
  let (cyc_loop, cycle_path) = has_bad_cycle14(3, edges_loop)
  // (b) 同一個程式「以暫存緩衝去環」（第 2 塊寫到緩衝 b，第 0 塊不再讀回），
  //     迴圈攜帶依賴消失 ⇒ 環消失。這正是 `dependence_from_effects14(.., true)` 的用處：
  //     它讓「人工宣稱已去環」變成**可被機器反駁**的判定。
  let effs_sched = [
    Effect14::new(["x"], ["y"]),
    Effect14::new(["y", "z"], ["w"]),
    Effect14::new(["w"], ["b"]),
  ]
  let edges_sched = dependence_from_effects14(effs_sched, true)
  let (cyc_sched, _) = has_bad_cycle14(3, edges_sched)
  // (c) 抽象解譯：x ∈ [1,2], y ∈ [3,4] ⇒ x·y + (y − x) ∈ [?, ?]，具體取樣必在其中
  let mut st = AbsState14::new()
  st = st.set("x", { lo: rq_int(1), hi: rq_int(2), })
  st = st.set("y", { lo: rq_int(3), hi: rq_int(4), })
  let prog = [
    Stmt14::Mul14("p", "x", "y"),
    Stmt14::Sub14("d", "y", "x"),
    Stmt14::Add14("r", "p", "d"),
  ]
  let abs_res = abstract_interpret14(prog, st).unwrap_or({
    state: st,
    unbound: [],
  })
  let st2 = abs_res.state
  let unbound = abs_res.unbound
  let r_abs = st2.get("r").unwrap_or(IntervalQ14::point(rq_zero()))
  // r 的抽象值：p ∈ [3,8]，d ∈ [1,3] ⇒ r ∈ [4,11]
  let expect : IntervalQ14 = { lo: rq_int(4), hi: rq_int(11), }
  let contains_ok = r_abs.contains_iv(expect) && expect.contains_iv(r_abs)
  // 具體取樣四角
  let mut samples_ok = true
  for xs in [1, 2] {
    for ys in [3, 4] {
      let cres = concrete_run14(prog, [("x", rq_int(xs)), ("y", rq_int(ys))]).unwrap_or({
          vals: [],
          violated: false,
        },
      )
      let vals = cres.vals
      let mut rv = rq_zero()
      for p in vals {
        if p.0 == "r" {
          rv = p.1
        }
      }
      if !r_abs.contains(rv) {
        samples_ok = false
      }
    }
  }
  // 8·16·32·64·128 = 33,554,432，遠超 1,000,000 的預算 ⇒ 必須抽象化（U4 的存在理由）
  let (space, over) = needs_abstraction14([8, 16, 32, 64, 128], 1_000_000)
  // 期望：輪內無環、加入迴圈攜帶後有環、改名後仍無環（示範「去環」的正確性）
  let ok = !cyc_fwd &&
    cyc_loop &&
    !cyc_sched &&
    contains_ok &&
    samples_ok &&
    unbound.length() == 0 &&
    over &&
    space == 1_000_001
  Cert::{
    holds: ok,
    slack: if ok {
      0.0
    } else {
      -1.0
    },
    note: "輪內依賴環=" +
    (if cyc_fwd { "有（應無）" } else { "無" }) +
    "；迴圈攜帶環=" +
    (if cyc_loop { "偵測到 " } else { "漏檢" }) +
    vec_to_string14(cycle_path) +
    "；改名去環後=" +
    (if cyc_sched { "仍有環（應無）" } else { "無環" }) +
    "；抽象區間 r=" +
    r_abs.to_string() +
    " 精確；四角取樣全含=" +
    (if samples_ok { "是" } else { "否" }) +
    "；狀態空間上界=" +
    space.to_string() +
    (if over { "（超預算）" } else { "（未超預算）" }),
    witness: [],
  }
}
