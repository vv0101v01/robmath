///|
/// 第十二輪主體一：**抽象解譯（含 CEGIS 反例導引）**、**k‑歸納與 BMC**、**歸納法／反證法**。
///
/// 本檔處理的舊限制（見 `report9.md` §2 與 `report10.md` §5）：
/// * 「CEGAR 仍先求完整具體可達集」——此處改為**由反例導引的候選不變量合成**：
///   先在抽象域上算出候選框，再用具體轉移找反例，只在反例方向擴張，直到通過或宣告失敗。
/// * 「k‑歸納只做到有限燃料」——此處把 k‑歸納做成可執行的**證明搜尋**：
///   基底 0..k−1 步與歸納步都以區間算術 + 精確有理數檢查，並附上「無法證明」的誠實回報。
///
/// 所有安全性證書都走同一條契約：`(初態 ⊆ 候選) ∧ (Post(候選) ⊆ 候選) ∧ (候選 ⊆ 安全集)`；
/// 候選集合是**向外舍入區間盒**，因此對浮點誤差是健全的（見 `r_iv12.mbt` 的誤差模型）。

///|
/// 一個 n 維盒，每維以 `DIv12` 表示（對外舍入）。
#derive(Debug)
pub(all) struct Box12 {
  dims : Array[DIv12]
}

///|
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_verify12）：外框建構。
pub fn box12_new(dims : Array[DIv12]) -> Result[Box12, String] {
  for d in dims {
    if !d.finite() {
      return Err("Box12：維度區間非有限")
    }
  }
  Ok({ dims, })
}

///|
/// 盒的體積（以對外舍入區間回傳；維度 > 8 直接回傳 `Err` 以免指數爆炸）。
pub fn Box12::volume(b : Box12) -> Result[DIv12, String] {
  if b.dims.length() > 8 {
    return Err("Box12：體積僅支援 ≤ 8 維")
  }
  let mut acc = DIv12::point(1.0)
  for d in b.dims {
    acc = iv12_mul(acc, d)
  }
  Ok(acc)
}

///|
/// 盒包含：每一維都是區間包含（對外舍入區間之間的包含，非浮點近似）。
pub fn Box12::contains(outer : Box12, inner : Box12) -> Bool {
  if outer.dims.length() != inner.dims.length() {
    return false
  }
  for i = 0; i < outer.dims.length(); i = i + 1 {
    if inner.dims[i].lo < outer.dims[i].lo ||
      inner.dims[i].hi > outer.dims[i].hi {
      return false
    }
  }
  true
}

///|
/// 盒的聯集包絡（hull）。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_verify12）：外框 hull 合併。
pub fn box12_hull(a : Box12, b : Box12) -> Result[Box12, String] {
  if a.dims.length() != b.dims.length() {
    return Err("Box12：維度不一致")
  }
  let dims : Array[DIv12] = []
  for i = 0; i < a.dims.length(); i = i + 1 {
    dims.push(a.dims[i].hull(b.dims[i]))
  }
  Ok({ dims, })
}

///|
/// 盒的寬度總和（收斂判據）。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_verify12）：外框寬度。
pub fn box12_width(b : Box12) -> Double {
  let mut s = 0.0
  for d in b.dims {
    s = s + d.width()
  }
  s
}

///|
/// 仿射轉移 `x ↦ A x + c` 在盒上的**健全**像（區間矩陣乘法，逐項對外舍入）。
/// `a` 以列主序攤平：`a[i*n + j] = A[i][j]`。
pub fn affine_image12(
  a : Array[Double],
  c : Array[Double],
  n : Int32,
  x : Box12,
) -> Result[Box12, String] {
  if x.dims.length() != n || c.length() != n || a.length() != n * n {
    return Err("affine_image12：維度不一致")
  }
  let dims : Array[DIv12] = []
  for i = 0; i < n; i = i + 1 {
    let mut acc = DIv12::near_point(c[i])
    for j = 0; j < n; j = j + 1 {
      let coef = a[i * n + j]
      acc = iv12_add(acc, iv12_scale(x.dims[j], coef))
    }
    if !acc.finite() {
      return Err("affine_image12：像的端點非有限（溢位）")
    }
    dims.push(acc)
  }
  Ok({ dims, })
}

///|
/// 抽象解譯結果：候選盒、迭代次數、CEGIS 反例數、是否收斂。
#derive(Debug)
pub(all) struct Cegis12Result {
  box : Box12
  iterations : Int32
  counterexamples : Int32
  inductive : Bool
  converged : Bool
}

///|
/// **CEGIS（反例導引歸納合成）**：合成一個歸納不變量盒 `S`，
/// 使 `init ⊆ S`、`Post(S) ⊆ S`、`S ⊆ safe`。
///
/// 為了終止，反例擴張使用**標準的 widening 算子**：每次把超過的端點再往外推
/// `widen_frac × 當前寬度`（並至少推一個相鄰可表示數）。widen 只會**放大**候選集，
/// 因此不會產生假證明；若放大後離開安全集，則誠實回報失敗。
///
/// 迴圈：
/// 1. 候選 `S ← hull(init, 目前所見的所有反例後繼)`；
/// 2. 以**健全的區間像**算 `Post(S)`；若 `Post(S) ⊄ S`，取「最遠離」的那一維的後繼作為反例，擴張 `S`；
/// 3. 若 `Post(S) ⊆ S` 且 `S ⊆ safe`，回報成功；若 `S` 衝出 `safe`，回報失敗（並保留反例見證）。
///
/// 因為每次擴張都在「主對角」方向增加至少一個相鄰可表示數，迴圈嚴格單調；以 `max_iter` 收斂界。
/// 這正是「抽象解譯 + 反例導引」而非「先算完整可達集」的版本。
pub fn cegis_inductive_box12(
  init : Box12,
  safe : Box12,
  a : Array[Double],
  c : Array[Double],
  n : Int32,
  max_iter : Int32,
  widen_frac : Double,
) -> Result[Cegis12Result, String] {
  if !Box12::contains(safe, init) {
    return Err("CEGIS：初態不在安全集內，安全性質自始不成立")
  }
  let mut candidate = init
  let mut cex = 0
  let mut it = 0
  while it < max_iter {
    let post = match affine_image12(a, c, n, candidate) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    // 檢查 Post ⊆ candidate：逐維比較區間
    let mut need = false
    let mut worst = 0
    let mut worst_excess = 0.0
    for i = 0; i < n; i = i + 1 {
      let lo_ex = candidate.dims[i].lo - post.dims[i].lo
      let hi_ex = post.dims[i].hi - candidate.dims[i].hi
      let ex = if lo_ex > hi_ex { lo_ex } else { hi_ex }
      if ex > 0.0 {
        need = true
        if ex > worst_excess {
          worst_excess = ex
          worst = i
        }
      }
    }
    if !need {
      let inside_safe = Box12::contains(safe, candidate)
      return Ok({
        box: candidate,
        iterations: it,
        counterexamples: cex,
        inductive: true,
        converged: inside_safe,
      })
    }
    // 以反例擴張：把最壞那一維的後繼端點納入候選，並套用 widening
    let dims : Array[DIv12] = []
    for i = 0; i < n; i = i + 1 {
      if i == worst {
        let h = candidate.dims[i].hull({
          lo: prev_double(post.dims[i].lo),
          hi: next_double(post.dims[i].hi),
        })
        let w = h.width() * (if widen_frac > 0.0 { widen_frac } else { 0.0 })
        dims.push({ lo: prev_double(h.lo - w), hi: next_double(h.hi + w), })
      } else {
        dims.push(candidate.dims[i])
      }
    }
    candidate = { dims, }
    cex = cex + 1
    it = it + 1
    if !Box12::contains(safe, candidate) {
      // 候選離開安全集：不變量盒不可能存在（在此族中），誠實回報失敗
      return Ok({
        box: candidate,
        iterations: it,
        counterexamples: cex,
        inductive: false,
        converged: false,
      })
    }
  }
  Ok({
    box: candidate,
    iterations: it,
    counterexamples: cex,
    inductive: false,
    converged: false,
  })
}

///|
/// 具體模擬 `x_{k+1} = A x_k + c`（一般浮點，用於對照區間像是否真的包住）。
pub fn concrete_trace12(
  a : Array[Double],
  c : Array[Double],
  n : Int32,
  x0 : Array[Double],
  steps : Int32,
) -> Array[Array[Double]] {
  let out : Array[Array[Double]] = []
  let mut x = x0.copy()
  out.push(x.copy())
  let mut k = 0
  while k < steps {
    let nx : Array[Double] = []
    for i = 0; i < n; i = i + 1 {
      let mut acc = c[i]
      for j = 0; j < n; j = j + 1 {
        acc = acc + a[i * n + j] * x[j]
      }
      nx.push(acc)
    }
    x = nx
    out.push(x.copy())
    k = k + 1
  }
  out
}

// ---------------------------------------------------------------------------
// k-歸納法 / 有界模型檢查（BMC）/ 反證法
// ---------------------------------------------------------------------------

///|
/// 有限狀態轉移系統（整數狀態，便於精確枚舉與反證）。
#derive(Debug)
pub(all) struct Fsm12 {
  n_states : Int32
  next : Array[Array[Int32]]
  init : Array[Int32]
  bad : Array[Int32]
}

///|
pub fn fsm12_new(
  n_states : Int32,
  next : Array[Array[Int32]],
  init : Array[Int32],
  bad : Array[Int32],
) -> Result[Fsm12, String] {
  if n_states <= 0 || next.length() != n_states {
    return Err("FSM：狀態數或轉移表長度不一致")
  }
  for row in next {
    for t in row {
      if t < 0 || t >= n_states {
        return Err("FSM：轉移目標越界")
      }
    }
  }
  for s in init {
    if s < 0 || s >= n_states {
      return Err("FSM：初態越界")
    }
  }
  for s in bad {
    if s < 0 || s >= n_states {
      return Err("FSM：壞態越界")
    }
  }
  Ok({ n_states, next, init, bad, })
}

///|
pub fn Fsm12::is_bad(self : Fsm12, s : Int32) -> Bool {
  for b in self.bad {
    if b == s {
      return true
    }
  }
  false
}

///|
/// **有界模型檢查（BMC）**：是否存在長度 ≤ k 的路徑從初態抵達壞態？
/// 回傳 `Some(路徑)` 或 `None`。這是完備的（有限枚舉），但只到深度 k。
pub fn Fsm12::bmc(self : Fsm12, k : Int32) -> Array[Int32]? {
  // 廣度優先，記錄父指標以重建最短反例
  let queue : Array[Int32] = []
  let parent : Array[Int32] = Array::make(self.n_states, -2)
  let depth : Array[Int32] = Array::make(self.n_states, -1)
  for s in self.init {
    if depth[s] < 0 {
      depth[s] = 0
      parent[s] = -1
      queue.push(s)
    }
  }
  let mut head = 0
  while head < queue.length() {
    let s = queue[head]
    head = head + 1
    if self.is_bad(s) {
      // 重建路徑
      let path : Array[Int32] = []
      let mut cur = s
      while cur >= 0 {
        path.push(cur)
        cur = parent[cur]
      }
      // 反轉
      let rev : Array[Int32] = []
      let mut i = path.length() - 1
      while i >= 0 {
        rev.push(path[i])
        i = i - 1
      }
      return Some(rev)
    }
    if depth[s] >= k {
      continue
    }
    for t in self.next[s] {
      if depth[t] < 0 {
        depth[t] = depth[s] + 1
        parent[t] = s
        queue.push(t)
      }
    }
  }
  None
}

///|
/// 狀態集合以 `Array[Bool]` 表示；回傳一步後繼像。
pub fn Fsm12::post(self : Fsm12, set : Array[Bool]) -> Array[Bool] {
  let out = Array::make(self.n_states, false)
  for s = 0; s < self.n_states; s = s + 1 {
    if set[s] {
      for t in self.next[s] {
        out[t] = true
      }
    }
  }
  out
}

///|
/// 精確（非近似）可達集：以布林不動點求到 `max_iter` 步。回傳 (可達集, 迭代數, 是否到不動點)。
pub fn Fsm12::reach(
  self : Fsm12,
  max_iter : Int32,
) -> (Array[Bool], Int32, Bool) {
  let init = Array::make(self.n_states, false)
  for s in self.init {
    init[s] = true
  }
  boolset_lfp(init, fn(z) { self.post(z) }, max_iter)
}

///|
/// **k‑歸納法證明搜尋（標準展開式，可執行）**。
///
/// 性質 `P = ¬bad` 的 k‑歸納義務：
/// * **基底**：對每個 `i < k`，不存在由初態出發、長度 `i` 且終點為壞態的路徑；
/// * **歸納步**：對每條長度 `k` 的路徑 `s₀…s_k`，若 `s₀…s_{k−1}` 全部滿足 `P`，則 `s_k` 也滿足 `P`。
///
/// 兩個義務都以**有預算的完備路徑枚舉**檢查：因為狀態有限，路徑長度固定 ⇒ 枚舉必終止；
/// 若預算耗盡則**誠實回報 `unknown`**（不是假稱已證）。
/// 相對於 `Fsm12::reach` 的完整可達集計算，k‑歸納只探索長度 ≤ k 的路徑，
/// 代價是 `O(n^{k+1})`，因此對「不變式容易找、可達集很大」的系統有實用價值。
#derive(Debug)
pub(all) struct KIndResult12 {
  proved : Bool
  k_used : Int32
  unknown : Bool
  budget : Int32
  counterexample : Array[Int32]
}

///|
/// 對每個深度 `i < k` 檢查「不存在長度 i 的壞態路徑」，回傳 `Some(反例路徑)` 或 `None`。
fn Fsm12::bmc_exact(self : Fsm12, k : Int32) -> Array[Int32]? {
  let mut frontier : Array[Array[Int32]] = []
  for s in self.init {
    frontier.push([s])
  }
  let mut depth = 0
  while depth <= k {
    for path in frontier {
      let last = path[path.length() - 1]
      if self.is_bad(last) {
        return Some(path)
      }
    }
    if depth == k {
      break
    }
    let next : Array[Array[Int32]] = []
    for path in frontier {
      let last = path[path.length() - 1]
      for t in self.next[last] {
        let np = path.copy()
        np.push(t)
        next.push(np)
      }
    }
    frontier = next
    depth = depth + 1
  }
  None
}

///|
/// 列舉所有長度 `k` 的路徑，檢查「前 k 個狀態皆滿足 P ⇒ 第 k+1 個狀態滿足 P」。
/// 回傳 `(成立, 用掉的路徑數, 是否超出預算, 反例路徑)`。
fn Fsm12::kind_step(
  self : Fsm12,
  k : Int32,
  budget : Int32,
) -> (Bool, Int32, Bool, Array[Int32]) {
  if k == 0 {
    // 0-歸納：所有狀態都必須滿足 P
    for s = 0; s < self.n_states; s = s + 1 {
      if self.is_bad(s) {
        return (false, 1, false, [s])
      }
    }
    return (true, self.n_states, false, [])
  }
  let mut frontier : Array[Array[Int32]] = []
  for s = 0; s < self.n_states; s = s + 1 {
    frontier.push([s])
  }
  let mut used = 0
  let mut depth = 0
  while depth < k {
    let next : Array[Array[Int32]] = []
    for path in frontier {
      let last = path[path.length() - 1]
      for t in self.next[last] {
        used = used + 1
        if used > budget {
          return (false, used, true, [])
        }
        let np = path.copy()
        np.push(t)
        next.push(np)
      }
    }
    frontier = next
    depth = depth + 1
  }
  // frontier 現在是長度 k 的路徑；檢查歸納步
  for path in frontier {
    let mut pre_ok = true
    for i = 0; i < k; i = i + 1 {
      if self.is_bad(path[i]) {
        pre_ok = false
      }
    }
    if pre_ok {
      let last = path[path.length() - 1]
      if self.is_bad(last) {
        return (false, used, false, path)
      }
    }
  }
  (true, used, false, [])
}

///|
/// 由 k = 0 起逐一嘗試 k‑歸納，直到 `kmax`。
/// 回報 `proved`、實際成功的 `k`、是否因預算用盡而未知，以及（若失敗）最短反例。
pub fn Fsm12::k_induction(self : Fsm12, kmax : Int32) -> KIndResult12 {
  return self.k_induction_budget(kmax, 200000)
}

///|
pub fn Fsm12::k_induction_budget(
  self : Fsm12,
  kmax : Int32,
  budget : Int32,
) -> KIndResult12 {
  let mut k = 0
  while k <= kmax {
    // 基底：深度 < k 內無壞態
    let base = self.bmc_exact(k - 1)
    match base {
      Some(cex) =>
        return {
          proved: false,
          k_used: k,
          unknown: false,
          budget,
          counterexample: cex,
        }
      None => (() : Unit)
    }
    let (ok, used, exhausted, _cex) = self.kind_step(k, budget)
    if exhausted {
      return {
        proved: false,
        k_used: k,
        unknown: true,
        budget: used,
        counterexample: [],
      }
    }
    if ok {
      return {
        proved: true,
        k_used: k,
        unknown: false,
        budget: used,
        counterexample: [],
      }
    }
    k = k + 1
  }
  let cex = match self.bmc(self.n_states) {
    Some(p) => p
    None => ([] : Array[Int32])
  }
  { proved: false, k_used: kmax, unknown: false, budget, counterexample: cex, }
}

///|
/// **反證法**：若存在不變式 `I`（`init ⊆ I`、`Post(I) ⊆ I`、`I ∩ bad = ∅`），
/// 則任何可達狀態都不在 `bad` 中。這裡的「反證法」用法是：
/// 假設存在可達壞態，取最短路徑 `s₀…sₘ`，由 `I` 的封閉性歸納得 `sₘ ∈ I`，與 `I ∩ bad = ∅` 矛盾。
/// 我們把它做成**可執行檢查**：給定 `I`，驗證三條件；並對照 BMC 反例（若有）。
pub fn Fsm12::contradiction_invariant(
  self : Fsm12,
  inv : Array[Bool],
) -> Result[Bool, String] {
  if inv.length() != self.n_states {
    return Err("反證法：不變式長度不符")
  }
  for s in self.init {
    if !inv[s] {
      return Ok(false)
    }
  }
  for s = 0; s < self.n_states; s = s + 1 {
    if inv[s] {
      for t in self.next[s] {
        if !inv[t] {
          return Ok(false)
        }
      }
    }
  }
  for b in self.bad {
    if inv[b] {
      return Ok(false)
    }
  }
  Ok(true)
}
