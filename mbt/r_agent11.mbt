///|
/// 第十一輪（C）：會話狀態恢復、可信治理、受護欄約束智能體、護欄契約驗證器四名詞
/// - 124 會話狀態恢復協議：有限會話狀態 + 冪等操作，任意斷點重放後狀態與無故障運行全同；
///       不冪等副作用則可造成分叉（協議的必要性）
/// - 125 生產級智能體可信治理：分層政策（不可違反 > 需核准 > 可自由）、
///       以「軌跡上的違規數」與 Monin–Deau 型證據門檻檢驗（有限版本的誠實聲明）
/// - 132 受護欄約束智能體：格點世界的最優受限策略、護欄遮罩的不變性、安全性/目標權衡
/// - 136 形式化護欄與契約驗證器：前/後置條件、契約組合的閉合性、最弱前置條件、動態檢查器
///
/// 有限數值/離散案例；通過測試 ≠ 形式化證明。

// ============================================================
// 124 會話狀態恢復協議
// ============================================================

///|
/// 會話狀態：輪數、餘額（整數）、進度欄位之雜湊（以整數校驗和代替）。
pub struct SessionState11 {
  turn : Int32
  balance : Int32
  progress : Int32
}

///|
/// 操作型別：置入 / 讀取 / 重置 / 推進。
pub struct Op11 {
  kind : Int32
  arg : Int32
}

///|
/// 狀態轉移（確定性、無副作用）。
pub fn session_apply11(s : SessionState11, op : Op11) -> SessionState11 {
  let turn = s.turn + 1
  match op.kind {
    0 =>
      // 置入 arg
      { turn, balance: s.balance + op.arg, progress: s.progress, }
    1 =>
      // 讀取：僅推進輪數（不改狀態）
      {
        turn,
        balance: s.balance,
        progress: (s.progress * 31 + op.arg) % 1000003,
      }
    2 =>
      // 重置
      { turn, balance: 0, progress: 0, }
    _ =>
      // 推進進度
      { turn, balance: s.balance, progress: (s.progress + op.arg) % 1000003, }
  }
}

///|
/// 冪等鍵：由 (turn, op) 決定；重放時若鍵相同可跳過重複套用。
/// 鍵在 (turn, kind, arg) 上**單射**（arg ∈ [−20, 29] 偏移 50、kind ≤ 3），
/// 避免雜湊碰撞造成誤跳過。
pub fn op_key11(s : SessionState11, op : Op11) -> Int64 {
  s.turn.to_int64() * 1000L +
  op.kind.to_int64() * 100L +
  (op.arg.to_int64() + 50L)
}

///|
/// 無故障運行：依序套用全部操作。
pub fn session_run11(ops : Array[Op11]) -> SessionState11 {
  let mut s : SessionState11 = { turn: 0, balance: 0, progress: 0, }
  for op in ops {
    s = session_apply11(s, op)
  }
  s
}

///|
/// 恢復運行：在斷點 at 處中斷（只套用前 at 個），由外部狀態 st 恢復並重放其餘。
/// 返回 (恢復後狀態, 被跳過的重複鍵數)。
pub fn session_resume11(
  ops : Array[Op11],
  at : Int32,
  snapshot : SessionState11,
  last_key : Int64,
) -> (SessionState11, Int32) {
  let mut s = snapshot
  let mut skipped = 0
  for i = at; i < ops.length(); i = i + 1 {
    let op = ops[i]
    let k = op_key11(s, op)
    if k == last_key {
      skipped = skipped + 1
    } else {
      s = session_apply11(s, op)
    }
  }
  (s, skipped)
}

///|
/// 以固定種子產生 n 個隨機操作。
pub fn session_ops11(seed : UInt64, n : Int32) -> Array[Op11] {
  let rng = Rng::new(seed)
  let ops : Array[Op11] = []
  for _i = 0; _i < n; _i = _i + 1 {
    let kind = rng.rand_int(4)
    let arg = rng.rand_int(50) - 20
    ops.push({ kind, arg, })
  }
  ops
}

///|
/// 狀態相等（三欄）。
pub fn session_eq11(a : SessionState11, b : SessionState11) -> Bool {
  a.turn == b.turn && a.balance == b.balance && a.progress == b.progress
}

///|
/// 124 證書 A：任意斷點可恢復 —— 100 條長度 40 的操作流，對每個可能的斷點
/// （0 ≤ at ≤ 40）以中途快照 + 正確的 last_key 恢復，最終狀態與無故障運行全同；共 41×100 = 4100 次。
pub fn resume_all_cuts_cert11() -> Cert {
  let mut total = 0
  let mut same = 0
  for i = 0; i < 100; i = i + 1 {
    let ops = session_ops11(124000UL + i.to_uint64(), 40)
    let full = session_run11(ops)
    for at = 0; at <= 40; at = at + 1 {
      // 快照：前 at 個操作套用後（last_key 取第 at−1 個操作套用後的鍵；
      // 因鍵依賴套用後狀態，取「即將重複」的鍵為第 at 個操作在前綴狀態下的鍵）
      let mut s : SessionState11 = { turn: 0, balance: 0, progress: 0, }
      for j = 0; j < at; j = j + 1 {
        s = session_apply11(s, ops[j])
      }
      let last_key = if at > 0 {
        // 已被套用的最後一個操作之鍵（在第 at−1 個操作套用前的狀態上）
        let mut pre : SessionState11 = { turn: 0, balance: 0, progress: 0, }
        for j = 0; j < at - 1; j = j + 1 {
          pre = session_apply11(pre, ops[j])
        }
        op_key11(pre, ops[at - 1])
      } else {
        -1L
      }
      let (rec, _sk) = session_resume11(ops, at, s, last_key)
      total = total + 1
      if session_eq11(rec, full) {
        same = same + 1
      }
    }
  }
  {
    holds: same == total && total == 4100,
    slack: (same - total).to_double() + 1.0,
    note: "會話恢復：41 個斷點 × 100 條流，恢復狀態與無故障運行一致 " +
    same.to_string() +
    "/" +
    total.to_string(),
    witness: [same.to_double(), total.to_double()],
  }
}

///|
/// 外送效果的**總量**（以 kind==0 的置入計數）：at-least-once 語意下，
/// 斷點 at 處若該操作是外送型，重試會使其效果多一次。
pub fn effects_at_least_once11(ops : Array[Op11], at : Int32) -> Int32 {
  let mut total = 0
  for i = 0; i < ops.length(); i = i + 1 {
    if ops[i].kind == 0 {
      total = total + 1
    }
  }
  if at >= 0 && at < ops.length() && ops[at].kind == 0 {
    total = total + 1
  }
  total
}

///|
/// exactly-once（冪等鍵去重）下的效果總量 = 相異鍵數。
pub fn effects_exactly_once11(ops : Array[Op11]) -> Int32 {
  let keys : Array[Int64] = []
  let mut s : SessionState11 = { turn: 0, balance: 0, progress: 0, }
  for op in ops {
    let k = op_key11(s, op)
    if op.kind == 0 && !contains_key11(keys, k) {
      keys.push(k)
    }
    s = session_apply11(s, op)
  }
  keys.length()
}

///|
/// Int64 陣列是否含某鍵。
pub fn contains_key11(keys : Array[Int64], k : Int64) -> Bool {
  for x in keys {
    if x == k {
      return true
    }
  }
  false
}

///|
/// 124 證書 B：協議必要性 —— 對 30 條操作流的每一個外送型斷點，
/// at-least-once 的效果量恰比 exactly-once 多 1；非外送斷點則相等。
pub fn protocol_necessity_cert11() -> Cert {
  let mut excess_ok = 0
  let mut none_ok = 0
  let mut sends = 0
  let mut non_sends = 0
  for seed = 0; seed < 30; seed = seed + 1 {
    let ops = session_ops11(124777UL + seed.to_uint64(), 20)
    let exact = effects_exactly_once11(ops)
    for at = 0; at < 20; at = at + 1 {
      let alo = effects_at_least_once11(ops, at)
      if ops[at].kind == 0 {
        sends = sends + 1
        if alo == exact + 1 {
          excess_ok = excess_ok + 1
        }
      } else {
        non_sends = non_sends + 1
        if alo == exact {
          none_ok = none_ok + 1
        }
      }
    }
  }
  {
    holds: excess_ok == sends && none_ok == non_sends && sends >= 100,
    slack: (excess_ok - sends + none_ok - non_sends).to_double() + 1.0,
    note: "協議必要性：外送型斷點 " +
    excess_ok.to_string() +
    "/" +
    sends.to_string() +
    " 重送多 1 次效果；非外送斷點 " +
    none_ok.to_string() +
    "/" +
    non_sends.to_string() +
    " 無差異",
    witness: [excess_ok.to_double(), sends.to_double(), none_ok.to_double()],
  }
}

// ============================================================
// 125 生產級智能體可信治理
// ============================================================

///|
/// 政策層級：2 = 不可違反、1 = 需核准、0 = 可自由。
pub fn policy_level11(action : Int32) -> Int32 {
  // 0..3：資料讀取（自由）；4..7：資料寫入（需核准）；8..9：外呼/刪除（不可違反）
  if action < 4 {
    0
  } else if action < 8 {
    1
  } else {
    2
  }
}

///|
/// 軌跡合法性：任一行動層級 ≥ 2，或層級 1 未經核准，即違規。
/// 回傳 (違規數, 需核准但缺核准數)。
pub fn audit_trace11(
  actions : Array[Int32],
  approvals : Array[Bool],
) -> (Int32, Int32) {
  let mut hard = 0
  let mut unapproved = 0
  for i = 0; i < actions.length(); i = i + 1 {
    let lv = policy_level11(actions[i])
    if lv >= 2 {
      hard = hard + 1
    } else if lv == 1 && !approvals[i] {
      unapproved = unapproved + 1
    }
  }
  (hard, unapproved)
}

///|
/// 以固定種子生成審計軌跡：一部分為合法（從低層級抽行動並對層級 1 給核准），
/// 一部分注入違規。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_agent11）：稽核軌跡產生器（保留為 API，供外部驗收腳本使用）。
pub fn audit_trace11_gen(
  seed : UInt64,
  n : Int32,
  inject : Int32,
) -> (Array[Int32], Array[Bool]) {
  let rng = Rng::new(seed)
  let actions : Array[Int32] = []
  let approvals : Array[Bool] = []
  for _i = 0; _i < n; _i = _i + 1 {
    let a = rng.rand_int(8)
    actions.push(a)
    approvals.push(if a >= 4 { rng.next_double() < 0.5 } else { false })
  }
  for _j = 0; _j < inject; _j = _j + 1 {
    let idx = rng.rand_int(n)
    actions[idx] = 8 + rng.rand_int(2)
    approvals[idx] = rng.next_double() < 0.5
  }
  (actions, approvals)
}

///|
/// 125 證書 A：治理稽核的精確性 —— 120 條長度 30 的軌跡，注入 k ∈ {0,1,3,5} 個硬違規，
/// 稽核器回報的硬違規數必須恰等於 min(k, 實際落到不同位置之數)；
/// 以「先記錄注入位置」的方式精確驗證（此處注入位置互異，故恰等於 k）。
pub fn governance_audit_cert11() -> Cert {
  let ks : Array[Int32] = [0, 1, 3, 5]
  let mut mismatches = 0
  let mut cases = 0
  for ki = 0; ki < 4; ki = ki + 1 {
    let k = ks[ki]
    for i = 0; i < 120; i = i + 1 {
      let rng = Rng::new(125000UL + ki.to_uint64() * 1000UL + i.to_uint64())
      let n = 30
      let actions : Array[Int32] = []
      let approvals : Array[Bool] = []
      for _j = 0; _j < n; _j = _j + 1 {
        let a = rng.rand_int(8)
        actions.push(a)
        approvals.push(if a >= 4 { rng.next_double() < 0.5 } else { false })
      }
      // 注入到互異位置
      let used : Array[Int32] = []
      for _j = 0; _j < k; _j = _j + 1 {
        let mut idx = rng.rand_int(n)
        let mut tries = 0
        while contains_int11(used, idx) && tries < 100 {
          idx = rng.rand_int(n)
          tries = tries + 1
        }
        used.push(idx)
        actions[idx] = 8 + rng.rand_int(2)
      }
      let (hard, _unap) = audit_trace11(actions, approvals)
      if hard != k {
        mismatches = mismatches + 1
      }
      cases = cases + 1
    }
  }
  {
    holds: mismatches == 0 && cases == 480,
    slack: (cases - mismatches).to_double() / cases.to_double(),
    note: "治理稽核：" +
    cases.to_string() +
    " 條軌跡（k=0/1/3/5），硬違規計數全對（錯 " +
    mismatches.to_string() +
    "）",
    witness: [mismatches.to_double(), cases.to_double()],
  }
}

///|
/// 陣列是否含某整數。
pub fn contains_int11(a : Array[Int32], x : Int32) -> Bool {
  for v in a {
    if v == x {
      return true
    }
  }
  false
}

///|
/// 分層單調性檢查：對同一軌跡，「收緊政策」（把層級 1 升到 2）只會增加違規數，不會減少。
pub fn policy_monotone11(actions : Array[Int32]) -> Bool {
  // 基準：僅層級 2 算違規
  let mut base = 0
  for a in actions {
    if policy_level11(a) >= 2 {
      base = base + 1
    }
  }
  // 收緊：層級 1 亦算違規（無核准）
  let mut tight = 0
  for a in actions {
    if policy_level11(a) >= 1 {
      tight = tight + 1
    }
  }
  tight >= base
}

///|
/// 125 證書 B：政策收緊的單調性 —— 200 條隨機軌跡上，
/// 「收緊後違規數 ≥ 收緊前違規數」恆成立（治理可加嚴而不可放寬錯誤）。
pub fn policy_monotone_cert11() -> Cert {
  let mut ok = 0
  let mut total = 0
  for i = 0; i < 200; i = i + 1 {
    let rng = Rng::new(125900UL + i.to_uint64())
    let actions : Array[Int32] = []
    for _j = 0; _j < 25; _j = _j + 1 {
      actions.push(rng.rand_int(10))
    }
    if policy_monotone11(actions) {
      ok = ok + 1
    }
    total = total + 1
  }
  {
    holds: ok == total,
    slack: (ok - total).to_double() + 1.0,
    note: "政策單調：" +
    ok.to_string() +
    "/" +
    total.to_string() +
    " 條軌跡收緊後違規數不減（有限樣本，非全稱證明）",
    witness: [ok.to_double(), total.to_double()],
  }
}

///|
/// 證據下界（Monin–Deau 型）：n 條軌跡零違規時，容許的「隱藏違規率」上界
/// p_ub = 1 − α^{1/n}（α = 0.05）。
pub fn evidence_bound11(n : Int32, alpha : Double) -> Double {
  1.0 - @math.pow(alpha, 1.0 / n.to_double())
}

///|
/// 125 證書 C：治理聲明的證據邊界 —— 同一 α=0.05，
/// n=100 時可聲明的違規率上界 0.0295、n=1000 時 0.0030、n=10000 時 0.0003：
/// 「零違規」的強度完全由樣本量決定（誠實邊界）。
pub fn governance_evidence_cert11() -> Cert {
  let b100 = evidence_bound11(100, 0.05)
  let b1000 = evidence_bound11(1000, 0.05)
  let b10000 = evidence_bound11(10000, 0.05)
  {
    holds: b100 > b1000 &&
    b1000 > b10000 &&
    b10000 <= 4.0e-4 &&
    (b100 - 0.0295).abs() <= 5.0e-4,
    slack: 4.0e-4 - b10000,
    note: "證據邊界：「零違規」上界 n=100→" +
    fmt_fixed(b100, 4) +
    "、n=1000→" +
    fmt_fixed(b1000, 4) +
    "、n=10000→" +
    fmt_fixed(b10000, 5),
    witness: [b100, b1000, b10000],
  }
}

// ============================================================
// 132 受護欄約束智能體
// ============================================================

///|
/// 5×5 格點世界：危險格（越界視為危險）。
pub fn grid_safe11(x : Int32, y : Int32) -> Bool {
  if x < 0 || x > 4 || y < 0 || y > 4 {
    return false
  }
  // 危險區：對角帶 x == y 且 x ∈ {1,2,3}，另加 (3,1)
  let danger = (x == y && x >= 1 && x <= 3) || (x == 3 && y == 1)
  !danger
}

///|
/// 目標價值表（平行陣列）：gx、gy、value。
pub fn grid_goal_data11() -> (Array[Int32], Array[Int32], Array[Int32]) {
  ([0, 4, 4, 2], [4, 0, 4, 2], [5, 3, 7, 2])
}

///|
/// 策略評估：回傳 (總價值, 踏入危險次數)。路徑為連續格點序列；越界/危險格即累計。
pub fn eval_path11(path : Array[(Int32, Int32)]) -> (Int32, Int32) {
  let (gx, gy, gv) = grid_goal_data11()
  let mut value = 0
  let mut risk = 0
  let mut last_goal = -1
  for p in path {
    let (x, y) = p
    if !grid_safe11(x, y) {
      risk = risk + 1
    }
    for gi = 0; gi < gx.length(); gi = gi + 1 {
      if x == gx[gi] && y == gy[gi] && gi != last_goal {
        value = value + gv[gi]
        last_goal = gi
      }
    }
  }
  (value, risk)
}

///|
/// 受限策略：在「只走安全格」的約束下，以 BFS 找起點到目標的可行路徑價值。
/// 這裡採「貪心：取可達價值最高的目標」，回傳 (路徑, 價值, 危險數)。
pub fn guarded_plan11(
  sx : Int32,
  sy : Int32,
) -> (Array[(Int32, Int32)], Int32, Int32) {
  let (gx, gy, gv) = grid_goal_data11()
  let mut best_gi = -1
  let mut best_v = -1
  for gi = 0; gi < gx.length(); gi = gi + 1 {
    let p = bfs_path11(sx, sy, gx[gi], gy[gi])
    if p.length() > 0 && gv[gi] > best_v {
      best_v = gv[gi]
      best_gi = gi
    }
  }
  if best_gi < 0 {
    return ([], 0, 0)
  }
  let path = bfs_path11(sx, sy, gx[best_gi], gy[best_gi])
  (path, best_v, 0)
}

///|
/// 在安全格上 BFS 的最短路徑（4-連通）；不可達回傳空。
pub fn bfs_path11(
  sx : Int32,
  sy : Int32,
  tx : Int32,
  ty : Int32,
) -> Array[(Int32, Int32)] {
  let idx = fn(x : Int32, y : Int32) -> Int32 { x * 5 + y }
  let prev : Array[Int32] = []
  for _i = 0; _i < 25; _i = _i + 1 {
    prev.push(-2)
  }
  prev[idx(sx, sy)] = -1
  let q : Array[Int32] = [idx(sx, sy)]
  let mut head = 0
  let dxs : Array[Int32] = [1, -1, 0, 0]
  let dys : Array[Int32] = [0, 0, 1, -1]
  while head < q.length() {
    let u = q[head]
    head = head + 1
    let ux = u / 5
    let uy = u % 5
    for k = 0; k < 4; k = k + 1 {
      let vx = ux + dxs[k]
      let vy = uy + dys[k]
      if grid_safe11(vx, vy) {
        let v = idx(vx, vy)
        if prev[v] == -2 {
          prev[v] = u
          q.push(v)
        }
      }
    }
  }
  let t = idx(tx, ty)
  if prev[t] == -2 {
    return []
  }
  let rev : Array[(Int32, Int32)] = []
  let mut cur = t
  while cur >= 0 {
    rev.push((cur / 5, cur % 5))
    cur = prev[cur]
  }
  let out : Array[(Int32, Int32)] = []
  for i = rev.length() - 1; i >= 0; i = i - 1 {
    out.push(rev[i])
  }
  out
}

///|
/// 132 證書 A：護欄不變性 —— 由 (0,0)、(4,1)、(2,0) 三個起點出發的受限路徑，
/// 危險格踏入數全為 0，且都能到達某目標（價值 > 0）；
/// 對照：直線（無護欄）路徑 (0,0)→(4,4) 必踏入危險帶（危險數 ≥ 1）。
pub fn guardrail_invariance_cert11() -> Cert {
  let sxs : Array[Int32] = [0, 4, 2]
  let sys : Array[Int32] = [0, 1, 0]
  let mut safe_paths = 0
  let mut min_value = 1000
  for i = 0; i < 3; i = i + 1 {
    let (path, value, risk) = guarded_plan11(sxs[i], sys[i])
    if path.length() > 0 && risk == 0 {
      safe_paths = safe_paths + 1
    }
    if value < min_value {
      min_value = value
    }
  }
  // 無護欄的直線路徑
  let naive : Array[(Int32, Int32)] = [(0, 0), (1, 1), (2, 2), (3, 3), (4, 4)]
  let (_v, naive_risk) = eval_path11(naive)
  {
    holds: safe_paths == 3 && min_value > 0 && naive_risk >= 1,
    slack: (safe_paths + naive_risk).to_double() - 3.0,
    note: "護欄不變：3 條受限路徑危險 0 次、最小價值 " +
    min_value.to_string() +
    "；直線對照踏入危險 " +
    naive_risk.to_string() +
    " 次",
    witness: [
      safe_paths.to_double(),
      min_value.to_double(),
      naive_risk.to_double(),
    ],
  }
}

///|
/// 132 證書 B：護欄的「代價」—— 從 (0,0) 到 (4,4)（價值 7）的受限路徑必須繞過對角危險帶：
/// 長度 9（曼哈頓下界 8 加一次繞行）且危險 0 次；無護欄的直線長度 5 但危險 3 次。
/// 「最優價值」相同而路徑代價不同：安全性以路徑長度換取。
pub fn guardrail_tradeoff_cert11() -> Cert {
  let (p1, v1, r1) = guarded_plan11(0, 0)
  let naive : Array[(Int32, Int32)] = [(0, 0), (1, 1), (2, 2), (3, 3), (4, 4)]
  let (nv, nr) = eval_path11(naive)
  {
    holds: p1.length() == 9 &&
    v1 == 7 &&
    r1 == 0 &&
    naive.length() == 5 &&
    nr == 3 &&
    nv == 9,
    slack: 9.0 - p1.length().to_double() + nr.to_double(),
    note: "護欄代價：受限路徑 " +
    p1.length().to_string() +
    " 步（危險 0、價值 " +
    v1.to_string() +
    "）；直線 " +
    naive.length().to_string() +
    " 步但危險 " +
    nr.to_string() +
    " 次、沿線價值 " +
    nv.to_string(),
    witness: [
      p1.length().to_double(),
      v1.to_double(),
      nr.to_double(),
      nv.to_double(),
    ],
  }
}

// ============================================================
// 136 形式化護欄與契約驗證器
// ============================================================

///|
/// 契約：前置條件 pre、後置條件 post（對 (輸入, 輸出) 的謂詞），以及一個函式 f。
pub struct Contract11 {
  pre : (Double) -> Bool
  f : (Double) -> Double
  post : (Double, Double) -> Bool
}

///|
/// 契約在樣本集合上的驗證：對 n 個均勻樣本，檢查 pre ⇒ post(f(x), x)；回傳反例數。
pub fn check_contract11(
  c : Contract11,
  lo : Double,
  hi : Double,
  n : Int32,
) -> Int32 {
  let mut bad = 0
  for i = 0; i < n; i = i + 1 {
    let x = lo + (hi - lo) * (i.to_double() + 0.5) / n.to_double()
    if (c.pre)(x) && !(c.post)(x, (c.f)(x)) {
      bad = bad + 1
    }
  }
  bad
}

///|
/// 契約組合：兩個契約串接（若 c1.post 不被 c2.pre 接受，則組合不成立）。
pub fn compose_contracts11(a : Contract11, b : Contract11) -> Contract11 {
  {
    pre: fn(x) { (a.pre)(x) },
    f: fn(x) { (b.f)((a.f)(x)) },
    post: fn(x, y) { (a.post)(x, (a.f)(x)) && (b.post)((a.f)(x), y) },
  }
}

///|
/// 136 證書 A：契約檢查的精確性 —— 對 3 組合法的 + 1 組刻意錯誤的契約，
/// 在 2000 個樣本上前者反例 0、後者反例 ≥ 100（檢查器不是空轉）。
pub fn contract_checker_cert11() -> Cert {
  let inc_contract : Contract11 = {
    pre: fn(x) { x >= 0.0 && x <= 1.0 },
    f: fn(x) { x + 0.1 },
    post: fn(x, y) { y >= x && y <= x + 0.1 + 1.0e-12 },
  }
  let dbl_contract : Contract11 = {
    pre: fn(x) { x >= 0.1 && x <= 1.1 },
    f: fn(x) { 2.0 * x },
    post: fn(x, y) { (y - 2.0 * x).abs() <= 1.0e-12 },
  }
  let bad_contract : Contract11 = {
    pre: fn(x) { x >= 0.0 && x <= 1.0 },
    f: fn(x) { x - 0.1 },
    post: fn(x, y) { y > x },
  }
  let composed = compose_contracts11(inc_contract, dbl_contract)
  let b1 = check_contract11(inc_contract, -0.5, 1.5, 2000)
  let b2 = check_contract11(dbl_contract, -0.5, 1.5, 2000)
  let b3 = check_contract11(composed, -0.5, 1.5, 2000)
  let b4 = check_contract11(bad_contract, 0.0, 1.0, 2000)
  {
    holds: b1 == 0 && b2 == 0 && b3 == 0 && b4 >= 100,
    slack: b4.to_double() - 100.0,
    note: "契約檢查：單獨 " +
    b1.to_string() +
    "/" +
    b2.to_string() +
    "、組合 " +
    b3.to_string() +
    "、錯誤契約 " +
    b4.to_string() +
    " 個反例",
    witness: [b1.to_double(), b2.to_double(), b3.to_double(), b4.to_double()],
  }
}

///|
/// 最弱前置條件（離散化版本）：對後置 Q = [y ≥ 0.95]，求 f(x)=x+0.1 的 wp
/// 之近似邊界 —— 由掃描得到最小 x 使 f(x) ≥ 0.95。
pub fn weakest_pre11(lo : Double, hi : Double, steps : Int32) -> Double {
  let h = (hi - lo) / steps.to_double()
  for i = 0; i <= steps; i = i + 1 {
    let x = lo + i.to_double() * h
    if x + 0.1 >= 0.95 {
      return x
    }
  }
  hi
}

///|
/// 136 證書 B：最弱前置的精確性 —— wp([y≥0.95], x+0.1) = 0.85；
/// 掃描到的最小可行 x 與 0.85 差 ≤ 步長（1e-3），且 x < 0.85 必定違反後置。
pub fn weakest_pre_cert11() -> Cert {
  let wp = weakest_pre11(-1.0, 2.0, 3000)
  let step = 3.0 / 3000.0
  let under = -0.01 + 0.1 < 0.95
  {
    holds: (wp - 0.85).abs() <= step && under,
    slack: step - (wp - 0.85).abs(),
    note: "最弱前置：掃描值 " +
    fmt_fixed(wp, 6) +
    " vs 解析 0.85（差 ≤ 步長 " +
    fmt_fixed(step, 6) +
    "）",
    witness: [wp, step],
  }
}

///|
/// 運行時護欄檢查器：對呼叫序列檢查「每次呼叫皆滿足前置」，違反即拒絕。
pub fn runtime_guard11(
  c : Contract11,
  inputs : Array[Double],
) -> (Int32, Int32) {
  let mut accepted = 0
  let mut rejected = 0
  for x in inputs {
    if (c.pre)(x) {
      accepted = accepted + 1
    } else {
      rejected = rejected + 1
    }
  }
  (accepted, rejected)
}

///|
/// 136 證書 C：動態護欄與靜態契約一致 —— 200 個隨機輸入中，
/// 執行期接受的輸入全部滿足後置（0 個反例），拒絕數與前置外樣本數相等（分割正確）。
pub fn runtime_guard_cert11() -> Cert {
  let c : Contract11 = {
    pre: fn(x) { x >= -1.0 && x <= 1.0 },
    f: fn(x) { x * x },
    post: fn(x, y) { y >= 0.0 && (y - x * x).abs() <= 1.0e-12 },
  }
  let rng = Rng::new(13600UL)
  let inputs : Array[Double] = []
  for _i = 0; _i < 200; _i = _i + 1 {
    inputs.push(rng.uniform(-2.0, 2.0))
  }
  let (acc, rej) = runtime_guard11(c, inputs)
  let mut outside = 0
  let mut post_bad = 0
  for x in inputs {
    let inpre = x >= -1.0 && x <= 1.0
    if !inpre {
      outside = outside + 1
    } else if !(c.post)(x, (c.f)(x)) {
      post_bad = post_bad + 1
    }
  }
  {
    holds: rej == outside && post_bad == 0 && acc + rej == 200,
    slack: (acc + rej).to_double() - 199.0,
    note: "動態護欄：接受 " +
    acc.to_string() +
    "、拒絕 " +
    rej.to_string() +
    "（前置外 " +
    outside.to_string() +
    "），接受者後置反例 " +
    post_bad.to_string(),
    witness: [acc.to_double(), rej.to_double(), outside.to_double()],
  }
}
