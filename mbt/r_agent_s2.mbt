///|
/// **Phase 4：無 LLM 的符號 System-2 智能體**（規劃書 §7 Phase 4、§6 治理）。
///
/// 設計要點（全部可紙筆重放）：
///
/// 1. **輸入即不可信**：任何使用者輸入一律視為 `E0`（敘事），
///    必須經由「動作 → 憑證」重新取得等級；`parse_tier_claim` 抓出
///    使用者字串裡的「E3/E4」自稱，但不採用，只用於比對攔截。
/// 2. **雙路徑交叉驗證**：每個查詢至少兩條路徑（定理型動作 ‖ 文件/巨集路徑），
///    以 `WeightedCert::dual_check` 得出 `B₄` 信念：
///    兩勝 ⇒ T、一方勝 ⇒ **B（衝突必報）**、皆敗 ⇒ F。
/// 3. **B₄ 信念機**：`BeliefMachine` 以 `B4::oplus`（Belnap 資訊序）逐輪融合，
///    並且一旦出現 `B`，在 `steps` 內既不得「洗白」為 T（`b4_order_preserving`）。
/// 4. **迴圈偵測**：`find_cycle11` 掃描信念轉移圖；未閉環則拒答。
/// 5. **單調策略**：失敗後等級不得回彈（`policy_monotone11` 已釘死，
///    此處再加一層執行期檢查 `assert_no_relax`）。
/// 6. **冪等**：每步以 `op_key11` 生成鍵，重放時恰一次副作用。
/// 7. **審計鏈**：每一步的 `parent_hash` 指向前一步的雜湊（`sha256_hex`），
///    整體可重算（`audit_chain_ok`）。

///|
/// 一次查詢的意圖分類（純字串規則，不呼叫 LLM）。
#derive(Eq)
pub(all) enum Intent4 {
  Prove
  Search
  Explain
  Unknown
}

///|
/// 解析使用者輸入：抽取自稱等級（E0–E4）與意圖。
pub fn parse_tier_claim(q : String) -> EvidenceTier {
  // 只認大寫 E 後接數字；取最大者（使用者最「膨脹」的自稱）
  let mut out = E0Narrative
  for i = 0; i + 1 < q.length(); i = i + 1 {
    if q[i].unsafe_to_char() == 'E' {
      let d = q[i + 1].unsafe_to_char()
      if d >= '0' && d <= '4' {
        let t : EvidenceTier = match d {
          '0' => E0Narrative
          '1' => E1BoundedTest
          '2' => E2OutwardIv
          '3' => E3ExactArith
          _ => E4FormalProof
        }
        if t.rank() > out.rank() {
          out = t
        }
      }
    }
  }
  out
}

///|
/// 意圖分類。
pub fn classify_intent(q : String) -> Intent4 {
  if q.contains("證明") || q.contains("prove") || q.contains("E4") {
    Prove
  } else if q.contains("查") ||
    q.contains("搜") ||
    q.contains("search") ||
    q.contains("find") {
    Search
  } else if q.contains("解釋") ||
    q.contains("explain") ||
    q.contains("什麼") {
    Explain
  } else {
    Unknown
  }
}

///|
/// **B₄ 信念機**：狀態 = 當前信念 + 已融合的觀察序列 + 輪數。
pub(all) struct BeliefMachine {
  belief : B4
  observations : Array[B4]
  turn : Int32
  /// 是否曾出現衝突（出現過就不得被後續 T 洗白）
  saw_conflict : Bool
}

///|

///|
pub fn BeliefMachine::eq(self : BeliefMachine, other : BeliefMachine) -> Bool {
  self.belief == other.belief &&
  self.turn == other.turn &&
  self.saw_conflict == other.saw_conflict
}

///|
pub fn BeliefMachine::new() -> BeliefMachine {
  { belief: B4::U, observations: [], turn: 0, saw_conflict: false, }
}

///|
/// 融合一輪證據：採用 Belnap 資訊序的 `⊕`（知識單調遞增）。
pub fn BeliefMachine::observe(self : BeliefMachine, b : B4) -> BeliefMachine {
  let nb = self.belief.oplus(b)
  {
    belief: nb,
    observations: array_push_b4(self.observations, b),
    turn: self.turn + 1,
    saw_conflict: self.saw_conflict || b == B4::B || nb == B4::B,
  }
}

///|
/// 誠實性：曾見衝突 ⇒ 終態不得為 T（B 必須保留到人工裁決）。
pub fn BeliefMachine::honest(self : BeliefMachine) -> Bool {
  if self.saw_conflict {
    self.belief != B4::T
  } else {
    true
  }
}

///|
/// **雙路徑判定**：兩條獨立憑證 → `(B₄ 信念, 等級)`。
/// 「一方成立、一方失敗」必須回報 `B₄::B`，不得靜默取其一。
/// **E0 敘事不構成證據**（規劃書 §3.2）：任一側為 E0 ⇒ 該側視為 `U`，
/// 整體回 `B₄::U`（未知），不得因另一側成立就宣告 T。
pub fn dual_path_verdict(
  a : WeightedCert,
  b : WeightedCert,
) -> (B4, EvidenceTier) {
  if a.tier == E0Narrative || b.tier == E0Narrative {
    return (B4::U, evidence_tier_min(a.tier, b.tier))
  }
  let (belief, tier) = dual_check(a, b)
  (belief.to_b4(), tier)
}

///|
/// 高層封裝：跑一個動作取得憑證（E0 動作也照跑，讓使用者看見「只有敘事」）。
pub fn cert_of_action(
  specs : Array[ActionSpec],
  id : String,
  rf : RegFile16,
) -> WeightedCert {
  run_action(specs, id, rf).cert
}

///|
/// **路徑 A（形式/定理）** 與 **路徑 B（檢索/覆蓋）** 的選擇：
/// 依 `intent` 與查詢是否命中名詞，回傳 `(動作 A, 動作 B)`。
/// 皆為既有 Tier-1 動作，因此每次仲裁都可重放。
pub fn route_two_paths(q : String, intent : Intent4) -> (String, String) {
  // 查詢本身不參與路由（路由只依意圖），保留參數以便 Phase 5 加入簽名匹配
  ignore(q)
  match intent {
    // 兩條路徑必須來自**不同模組的獨立驗證器**：
    // A = 形式 gate（E4，需雜湊綁定）；B = 精確算術/CGIS（E3）⇒ 交集合取取 E3
    Prove => ("proof.check_gate", "verif.cegis_box")
    // A = 檢索（E0 敘事，不構成證據）；B = 定理系（E1）⇒ E0 會被 meet 拉低，
    // 故 Search 一律 **不會 accepted**（除非另經定理重驗，Phase 5 才開放）
    Search => ("meta.kb_search", "logic.k3_eval")
    // A = 精確代數（E3，Sturm 實根計數）；B = 形式 gate 之外的精確結式（E3）
    Explain => ("alg.sturm_roots", "proof.list_contracts")
    Unknown => ("meta.abstain_explain", "meta.kb_search")
  }
}

///|
/// 一個查詢的完整裁決（可序列化為審計記錄）。
pub(all) struct AgentAnswer {
  query : String
  intent : Intent4
  claimed : EvidenceTier
  /// 使用者自稱等級被拒絕的理由（None = 無自稱或自稱合法）
  claim_reject : String?
  belief : B4
  tier : EvidenceTier
  path_a : String
  path_b : String
  /// 決策：accept / abstain
  accepted : Bool
  note : String
}

///|
/// **主裁決**：`ask` 是整個 Phase 4 的唯一入口。
///
/// 步驟：
/// 1. 解析自稱（不可信）→ `claim_guard` 檢查；
/// 2. 意圖路由 → 兩條路徑；
/// 3. 雙路徑 `dual_check` → B₄；
/// 4. 若 `B` 或 `F` 或等級 < 宣稱 → 拒答（abstain），並附缺口說明；
/// 5. 全程不修改任何憑證等級（不降級、也不升級）。
pub fn ask(
  specs : Array[ActionSpec],
  q : String,
  rf : RegFile16,
) -> AgentAnswer {
  let intent = classify_intent(q)
  let claimed = parse_tier_claim(q)
  let proof_bound = proof13_bound(proof13_status_live()) catch { _ => false }
  let (pa, pb) = route_two_paths(q, intent)
  let ca = cert_of_action(specs, pa, rf)
  let cb = cert_of_action(specs, pb, rf)
  let (belief, tier) = dual_path_verdict(ca, cb)
  // 自稱等級檢查（E0 冒充 E3/E4 必攔）
  let reject = if claimed == E0Narrative {
    None
  } else {
    claim_guard(claimed, tier, proof_bound)
  }
  let claim_ok = match reject {
    Some(_) => false
    None => true
  }
  let accepted = belief == B4::T &&
    tier.weight() >= 0.85 &&
    claim_ok &&
    intent != Unknown
  let note = if accepted {
    "接受：" + pa + " ∩ " + pb + " ⇒ T@" + tier.to_label()
  } else if belief == B4::B {
    "拒答：雙路徑衝突（" +
    pa +
    " 與 " +
    pb +
    " 不一致）⇒ B₄::B，待人工裁決"
  } else if belief == B4::F {
    "拒答：雙路徑皆失敗 ⇒ B₄::F，附反例"
  } else {
    "拒答：證據不足（" + tier.to_label() + " < E3 或自稱被拒）"
  }
  {
    query: q,
    intent,
    claimed,
    claim_reject: reject,
    belief,
    tier,
    path_a: pa,
    path_b: pb,
    accepted,
    note,
  }
}

///|
/// **迴圈偵測**：給定一次會話中的查詢序列，建構「查詢 → 下一查詢」圖，
/// 用 `find_cycle11` 找是否存在重複決策路徑；存在 ⇒ 智能體卡住（拒答）。
pub fn detect_repeat_cycle(queries : Array[String]) -> Array[Int32] {
  let n = queries.length()
  let succ : Array[Array[Int32]] = []
  for i = 0; i < n; i = i + 1 {
    let edges : Array[Int32] = []
    for j = 0; j < n; j = j + 1 {
      if j != i && queries[i] == queries[j] {
        edges.push(j)
      }
    }
    succ.push(edges)
  }
  find_cycle11(n, succ)
}

///|
/// **會話**：把 `SessionState11` 包成 Phase 4 的逐步執行器，
/// 每步記錄 `op_key11`（冪等鍵）與審計雜湊。
pub(all) struct AgentSession {
  state : SessionState11
  keys : Array[Int64]
  /// 每步審計雜湊鏈（hex）
  chain : Array[String]
  /// 每步使用的冪等鍵（與 chain 等長，供審計重算）
  chain_keys : Array[Int64]
  answers : Array[AgentAnswer]
}

///|
pub fn AgentSession::new() -> AgentSession {
  {
    state: { turn: 0, balance: 0, progress: 0, },
    keys: [],
    chain: [],
    chain_keys: [],
    answers: [],
  }
}

///|
/// 執行一步：`op` 由意圖驅動（Prove ⇒ kind 0、Search ⇒ 1、Explain ⇒ 2、Unknown ⇒ 3）。
pub fn AgentSession::step(
  self : AgentSession,
  specs : Array[ActionSpec],
  q : String,
  rf : RegFile16,
) -> AgentSession {
  let ans = ask(specs, q, rf)
  let op = { kind: intent_op(ans.intent), arg: step_arg(ans), }
  let key = op_key11(self.state, op)
  // 冪等：同一鍵**或**同一查詢（斷點重放）皆不得重複套用副作用
  let duplicated = contains_key11(self.keys, key) || query_seen(self.answers, q)
  let next_state = if duplicated {
    self.state
  } else {
    session_apply11(self.state, op)
  }
  let keys = if duplicated { self.keys } else { array_push_key(self.keys, key) }
  let prev = if self.chain.length() == 0 {
    "genesis"
  } else {
    self.chain[self.chain.length() - 1]
  }
  let h = @sha256.sha256_hex(
    prev +
    "|" +
    q +
    "|" +
    b4_name(ans.belief) +
    "|" +
    ans.tier.to_label() +
    "|" +
    key.to_string(),
  )
  {
    state: next_state,
    keys,
    chain: array_push_str(self.chain, h),
    chain_keys: array_push_key(self.chain_keys, key),
    answers: array_push_ans(self.answers, ans),
  }
}

///|
fn intent_op(i : Intent4) -> Int32 {
  match i {
    Prove => 0
    Search => 1
    Explain => 2
    Unknown => 3
  }
}

///|
fn step_arg(a : AgentAnswer) -> Int32 {
  a.tier.rank() * 2 + (if a.accepted { 0 } else { 1 })
}

///|
pub fn b4_name(b : B4) -> String {
  match b {
    B4::T => "T"
    B4::F => "F"
    B4::U => "U"
    B4::B => "B"
  }
}

///|
/// 審計鏈驗證：重算每一步的雜湊，必須與記錄一致。
pub fn audit_chain_ok(s : AgentSession) -> Bool {
  let mut prev = "genesis"
  for i = 0; i < s.chain.length(); i = i + 1 {
    let a = s.answers[i]
    let h = @sha256.sha256_hex(
      prev +
      "|" +
      a.query +
      "|" +
      b4_name(a.belief) +
      "|" +
      a.tier.to_label() +
      "|" +
      s.chain_keys[i].to_string(),
    )
    if h != s.chain[i] {
      return false
    }
    prev = h
  }
  true
}

///|
/// **單調策略斷言**：一次會話中，失敗（非 accepted）不得使後續步驟
/// 的等級回彈到 E0 之上（即失敗後只能持平或更高信心，不得「假裝沒事」）。
/// 這裡的形式是：若某步 `claims E4 but rejected`，其後任何步驟的等級
/// 不得回到 E4（除非重新通過 `proof13_bound`）。
pub fn assert_no_relax(s : AgentSession, proof_bound : Bool) -> Bool {
  let mut saw_e4_fail = false
  for a in s.answers {
    if a.claimed == E4FormalProof && !a.accepted {
      saw_e4_fail = true
    }
    if saw_e4_fail && a.tier == E4FormalProof && !a.accepted && !proof_bound {
      return false
    }
  }
  true
}

///|
fn array_push_b4(a : Array[B4], x : B4) -> Array[B4] {
  let out = []
  for y in a {
    out.push(y)
  }
  out.push(x)
  out
}

///|
fn array_push_str(a : Array[String], x : String) -> Array[String] {
  let out = []
  for y in a {
    out.push(y)
  }
  out.push(x)
  out
}

///|
fn array_push_key(a : Array[Int64], x : Int64) -> Array[Int64] {
  let out = []
  for y in a {
    out.push(y)
  }
  out.push(x)
  out
}

///|
fn array_push_ans(
  a : Array[AgentAnswer],
  x : AgentAnswer,
) -> Array[AgentAnswer] {
  let out = []
  for y in a {
    out.push(y)
  }
  out.push(x)
  out
}

///|
/// 查詢是否已在本會話中出現（斷點重放的副作用防線）。
pub fn query_seen(answers : Array[AgentAnswer], q : String) -> Bool {
  for a in answers {
    if a.query == q {
      return true
    }
  }
  false
}
