///|
/// 有限受控擾動轉移系統：actions[s][a] 是該控制動作所有可能後繼的位元集合。
/// 每個動作必須有非空後繼；64 個狀態以內。
pub(all) struct DisturbedGraph8 {
  n : Int32
  actions : Array[Array[UInt64]]
}

///|
/// 驗證非阻塞有限轉移關係；複製各列以避免呼叫者修改。
pub fn disturbed_graph8(
  actions : Array[Array[UInt64]],
) -> Result[DisturbedGraph8, String] {
  let n = actions.length()
  if n == 0 || n > 64 {
    return Err("狀態數須為 1..64")
  }
  let copy : Array[Array[UInt64]] = []
  for row in actions {
    if row.length() == 0 {
      return Err("每一狀態須至少有一個動作")
    }
    for mask in row {
      if mask == 0UL || (n < 64 && mask >> n != 0UL) {
        return Err("後繼為空或越界")
      }
    }
    copy.push(row.copy())
  }
  Ok({ n, actions: copy, })
}

///|
/// 公開結構可能被修改或偽造；每個操作前重新檢查形狀及遮罩。
fn validate_graph8(g : DisturbedGraph8) -> Bool {
  if g.n <= 0 || g.n > 64 || g.actions.length() != g.n {
    return false
  }
  for row in g.actions {
    if row.length() == 0 {
      return false
    }
    for mask in row {
      if mask == 0UL || (g.n < 64 && mask >> g.n != 0UL) {
        return false
      }
    }
  }
  true
}

///|
/// 檢查位元集合是否在模型狀態域內。
fn valid_mask8(g : DisturbedGraph8, mask : UInt64) -> Bool {
  g.n == 64 || mask >> g.n == 0UL
}

///|
/// 87：一步存在前向映像；聯集控制與擾動的所有後繼。
pub fn disturbed_post8(
  g : DisturbedGraph8,
  states : UInt64,
) -> Result[UInt64, String] {
  if !validate_graph8(g) || !valid_mask8(g, states) {
    return Err("狀態遮罩越界")
  }
  let mut out = 0UL
  for s = 0; s < g.n; s = s + 1 {
    if (states & (1UL << s)) != 0UL {
      for succ in g.actions[s] {
        out = out | succ
      }
    }
  }
  Ok(out)
}

///|
/// 85、87：含初態的 0..k 前向映像序列；所有動作、擾動的可能軌跡皆被包含。
/// 末項是恰好 k 步，不是至多 k 步的聯集。
pub fn disturbed_forward8(
  g : DisturbedGraph8,
  init : UInt64,
  k : Int32,
) -> Result[Array[UInt64], String] {
  if !validate_graph8(g) || k < 0 || !valid_mask8(g, init) {
    return Err("步數或初始集合無效")
  }
  let trace = [init]
  let mut cur = init
  for _i = 0; _i < k; _i = _i + 1 {
    cur = disturbed_post8(g, cur).unwrap()
    trace.push(cur)
  }
  Ok(trace)
}

///|
/// 86：在至多 k 步必達 target 的狀態。量詞次序 ∃ 控制 ∀ 擾動；
/// 控制可依當前狀態回饋。R₀=T；Rₖ₊₁=T∪CPre(Rₖ)。
pub fn robust_eventual8(
  rf : RegFile16,
  g : DisturbedGraph8,
  target : UInt64,
  k : Int32,
) -> Result[Array[UInt64], String] {
  if !validate_graph8(g) || k < 0 || !valid_mask8(g, target) {
    return Err("步數或目標集合無效")
  }
  let trace = [target]
  let mut cur = target
  for _i = 0; _i < k; _i = _i + 1 {
    let pre = match @rt.graph_cpre(rf, g.actions, cur) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    cur = target | pre
    trace.push(cur)
  }
  Ok(trace)
}

///|
/// 88：以完整有限圖驗 k 歸納；基地含 0..k−1 步，步進量化所有長 k 安全路徑。
/// 返回 false 只表示未證成，不代表性質一定錯。
pub fn kinduction8(
  rf : RegFile16,
  g : DisturbedGraph8,
  init : UInt64,
  safe : UInt64,
  k : Int32,
) -> Result[Bool, String] {
  if !validate_graph8(g) ||
    k <= 0 ||
    !valid_mask8(g, init) ||
    !valid_mask8(g, safe) {
    return Err("k 或狀態遮罩無效")
  }
  let adj : Array[UInt64] = []
  for row in g.actions {
    let mut m = 0UL
    for a in row {
      m = m | a
    }
    adj.push(m)
  }
  let graph = @rt.BitGraph::new(g.n, adj).unwrap()
  // 避開底層 64 位遮罩位移邊界，直接以 safe 補集比較。
  let mut r = init
  for _i = 0; _i < k; _i = _i + 1 {
    if (r & safe.lnot()) != 0UL {
      return Ok(false)
    }
    r = @rt.graph_post(rf, graph, r)
  }
  let mut frontier = safe
  for _i = 1; _i < k; _i = _i + 1 {
    frontier = @rt.graph_post(rf, graph, frontier) & safe
  }
  Ok((@rt.graph_post(rf, graph, frontier) & safe.lnot()) == 0UL)
}

///|
/// 89：以已有 SOS／Positivstellensatz 恆等式檢查代數與半代數不變量的連續流導數。
/// 只有代數條件檢驗，初始集、解存在性與演化域仍由使用者提供。
pub fn invariant_algebra8(
  p : MPoly,
  field : Array[MPoly],
  squares : Array[MPoly],
) -> Result[Bool, String] {
  match mpoly_lie_derivative(p, field) {
    Ok(d) => Ok(sos_verify(d, squares))
    Err(e) => Err(e)
  }
}

///|
/// 90：檢驗排序與長度契約；此為執行期檢查，不是靜態依賴型別。
pub fn sorted_length_invariant8(xs : Array[Int32], n : Int32) -> Bool {
  if n < 0 || xs.length() != n {
    return false
  }
  for i = 1; i < n; i = i + 1 {
    if xs[i - 1] > xs[i] {
      return false
    }
  }
  true
}

///|
/// 提取「至多 k 步必達」時的首步策略：已在目標或不在集合用 -1；
/// 其餘狀態選第一個後繼包含於 R[k-1] 的動作。後續步應按剩餘步數重新調用。
pub fn robust_policy8(
  rf : RegFile16,
  g : DisturbedGraph8,
  target : UInt64,
  k : Int32,
) -> Result[Array[Int32], String] {
  if k <= 0 {
    return Err("策略提取需要 k≥1")
  }
  let layers = match robust_eventual8(rf, g, target, k) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let previous = layers[k - 1]
  let policy = Array::make(g.n, -1)
  for state = 0; state < g.n; state = state + 1 {
    let bit = 1UL << state
    if (layers[k] & bit) != 0UL && (target & bit) == 0UL {
      for action = 0; action < g.actions[state].length(); action = action + 1 {
        let succ = g.actions[state][action]
        if (succ & previous.lnot()) == 0UL {
          policy[state] = action
          break
        }
      }
    }
  }
  Ok(policy)
}

///|
/// 排序陣列插入，保持非降順序及長度加一；先拒絕無效輸入。
pub fn sorted_insert8(
  xs : Array[Int32],
  value : Int32,
) -> Result[Array[Int32], String] {
  if !sorted_length_invariant8(xs, xs.length()) {
    return Err("輸入未排序")
  }
  let out : Array[Int32] = []
  let mut inserted = false
  for x in xs {
    if !inserted && value <= x {
      out.push(value)
      inserted = true
    }
    out.push(x)
  }
  if !inserted {
    out.push(value)
  }
  Ok(out)
}
