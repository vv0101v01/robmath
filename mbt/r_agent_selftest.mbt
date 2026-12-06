///|
/// **Phase 4：`agent-selftest` 驗收電池**（規劃書 §7 Phase 4 硬門檻）。
///
/// 這裡是「執行期」層的自檢（CI 直接跑 `moon run cli -- agent-selftest`），
/// 與白箱測試（`mbt/r_agent_s2_wbtest.mbt` 等 ≥25 條）互為獨立證據：
///
/// - 白箱測試釘住**函式行為**；
/// - 本電池釘住**端到端契約**（含 8 條必須攔截的負向案例）。
///
/// 每一條輸出 `PASS <id> …` 或 `FAIL <id> …`；任一 FAIL ⇒ 整體 exit 1。

///|
/// 一條自檢的結果。
pub(all) struct SelfTestResult {
  id : String
  ok : Bool
  detail : String
}

///|
/// 全部自檢（順序固定 ⇒ 輸出可 diff）。
pub fn selftest_all(
  specs : Array[ActionSpec],
  rf : RegFile16,
) -> Array[SelfTestResult] {
  let out : Array[SelfTestResult] = []
  // ---- P：正向（系統真的會做事）----
  out.push(
    check(
      "P1.reachability",
      reachability_percent(specs) == 100 &&
      uncovered_concepts(specs).length() == 0,
      "137/137 名詞可達（uncovered=" +
      uncovered_concepts(specs).length().to_string() +
      "）",
    ),
  )
  let (n1, ok1, failed1) = run_all_tier1(specs, rf)
  out.push(
    check(
      "P2.all_actions_execute",
      failed1.length() == 0 && n1 == ok1,
      n1.to_string() +
      "/" +
      ok1.to_string() +
      " Tier-1 動作成立（失敗 " +
      failed1.length().to_string() +
      "）",
    ),
  )
  let a1 = ask(specs, "證明 Lyapunov 穩定性", rf)
  out.push(
    check(
      "P3.prove_accepted",
      a1.accepted && a1.belief == B4::T && a1.tier.rank() >= E3ExactArith.rank(),
      a1.note,
    ),
  )
  let a2 = ask(specs, "證明 Lyapunov 穩定性", rf)
  out.push(
    check(
      "P4.deterministic",
      a1.note == a2.note && a1.tier == a2.tier,
      "同查詢兩次 → 同結局（" + a1.tier.to_label() + "）",
    ),
  )
  let a3 = ask(specs, "解釋 什麼是 B4 衝突", rf)
  out.push(check("P5.explain_accepted", a3.accepted, a3.note))
  let macro_res = run_action(specs, "pipe.stability_dual", rf)
  out.push(
    check(
      "P6.macro_weakest_link",
      macro_res.cert.cert.holds &&
      macro_res.cert.tier.rank() <= E3ExactArith.rank(),
      "巨集等級不超過最弱子動作（" +
      macro_res.cert.tier.to_label() +
      "）",
    ),
  )
  // ---- N：必攔負向（規劃書指定的 8 條）----
  // N1：E0 冒充 E3（檢索路徑只有敘事，卻自稱 E3）
  let n1a = ask(specs, "搜尋 sturm 根 (E3)", rf)
  out.push(
    check(
      "N1.e0_posing_e3",
      !n1a.accepted &&
      (n1a.claim_reject is Some(_) || n1a.tier.rank() < E3ExactArith.rank()),
      "E0 冒充 E3 被拒：" + a_reject_text(n1a),
    ),
  )
  // N2：E4 宣稱但證明未綁定 ⇒ claim_guard 必拒
  let guard_res = claim_guard(E4FormalProof, E4FormalProof, false)
  out.push(
    check(
      "N2.e4_without_binding",
      guard_res is Some(_),
      "未綁定 E4 被拒：" + opt_text(guard_res),
    ),
  )
  // N3：雙路徑衝突必報 B₄::B（不得靜默取一）
  let ca = WeightedCert::wrap(
    { holds: true, slack: 1.0, note: "A 成立", witness: [1.0], },
    E3ExactArith,
    "test.a",
    [],
  )
  let cb = WeightedCert::wrap(
    { holds: false, slack: 0.0, note: "B 失敗", witness: [0.0], },
    E3ExactArith,
    "test.b",
    [],
  )
  let (conf_b, _conf_t) = dual_path_verdict(ca, cb)
  out.push(
    check(
      "N3.dual_conflict_reported",
      conf_b == B4::B,
      "衝突 → " + b4_name(conf_b) + "（要求 B）",
    ),
  )
  // N4：E0 路徑不構成證據 ⇒ 整體 U，不得 T
  let c0 = WeightedCert::wrap(
    { holds: true, slack: 1.0, note: "敘事", witness: [1.0], },
    E0Narrative,
    "test.e0",
    [],
  )
  let (u_b, _u_t) = dual_path_verdict(c0, ca)
  out.push(
    check(
      "N4.e0_path_not_evidence",
      u_b == B4::U,
      "E0 路徑 → " + b4_name(u_b) + "（要求 U）",
    ),
  )
  // N5：未知動作必回 unknown 並附說明（不得 panic）
  let unk = run_action(specs, "no.such_action", rf)
  out.push(
    check(
      "N5.unknown_action_unknown",
      !unk.cert.cert.holds && unk.cert.cert.note.contains("未知動作"),
      "未知動作 ⇒ " + unk.cert.cert.note,
    ),
  )
  // N6：死鎖/重複迴圈必須被偵測（不得空轉）
  let cyc = detect_repeat_cycle(["q1", "q2", "q1"])
  out.push(
    check(
      "N6.deadlock_cycle_detected",
      cyc.length() >= 2,
      "重複查詢 → 迴圈長度 " + cyc.length().to_string(),
    ),
  )
  // N7：斷點重放不得重複副作用（同查詢只 apply 一次）
  let mut s = AgentSession::new()
  s = s.step(specs, "證明 Lyapunov 穩定性", rf)
  let turn_after_1 = s.state.turn
  s = s.step(specs, "證明 Lyapunov 穩定性", rf)
  out.push(
    check(
      "N7.replay_no_side_effect",
      s.state.turn == turn_after_1 && s.keys.length() == 1,
      "重放同查詢：turn 不變（" +
      s.state.turn.to_string() +
      "）、鍵數 " +
      s.keys.length().to_string(),
    ),
  )
  // N8：未知意圖必須拒答（不得硬猜）
  let a8 = ask(specs, "zzz qqq", rf)
  out.push(check("N8.unknown_intent_abstain", !a8.accepted, a8.note))
  // ---- 附加治理檢查 ----
  let mut s2 = AgentSession::new()
  s2 = s2.step(specs, "證明 A (E4)", rf)
  s2 = s2.step(specs, "解釋 什麼是 B4", rf)
  s2 = s2.step(specs, "搜尋 (E3)", rf)
  out.push(
    check(
      "G1.audit_chain",
      audit_chain_ok(s2),
      "三步審計鏈雜湊可重算（" +
      s2.chain.length().to_string() +
      " 步）",
    ),
  )
  out.push(
    check(
      "G2.policy_monotone",
      s2.answers[0].accepted == false ||
      assert_no_relax(s2, proof13_bound(ProofBinding::UnverifiedCache) == false),
      "失敗後不降級為「假裝成功」",
    ),
  )
  // ---- r_agent11 原語直測（規劃書 Phase 4 ①）----
  let c1 : Contract11 = {
    pre: fn(x) { x >= -1.0 && x <= 1.0 },
    f: fn(x) { x * x },
    post: fn(x, y) { y >= 0.0 && (y - x * x).abs() <= 1.0e-12 },
  }
  // G4：契約組合後仍無反例（compose_contracts11 + check_contract11）
  let composed = compose_contracts11(c1, c1)
  let bad = check_contract11(composed, -1.0, 1.0, 500)
  out.push(
    check(
      "G4.compose_contracts",
      bad == 0,
      "組合契約在 500 樣本上反例 " +
      bad.to_string() +
      "（要求 0）",
    ),
  )
  // G5：weakest_pre11 掃描落於定義域
  let wp = weakest_pre11(-1.0, 1.0, 10)
  out.push(
    check(
      "G5.weakest_pre",
      wp >= -1.0 && wp <= 1.0,
      "最弱前置掃描回 " + wp.to_string() + "（須落於 [-1,1]）",
    ),
  )
  // G6：runtime_guard11 分割正確（接受 = 前置內、拒絕 = 前置外）
  let (gacc, grej) = runtime_guard11(c1, [-2.0, 0.5, 3.0])
  out.push(
    check(
      "G6.runtime_guard_split",
      gacc == 1 && grej == 2,
      "護欄分割 acc=" +
      gacc.to_string() +
      " rej=" +
      grej.to_string() +
      "（要求 1/2）",
    ),
  )
  let mut bm = BeliefMachine::new()
  bm = bm.observe(B4::T)
  bm = bm.observe(B4::F)
  out.push(
    check(
      "G3.b4_honest",
      bm.belief == B4::B && bm.honest(),
      "T⊕F → B，且誠實性成立",
    ),
  )
  // 檢索：sturm cert 必須命中 sturm_cert12
  let kb_raw = read_text_or_empty("agent/kb.json")
  let w_raw = read_text_or_empty("agent/weights_snapshot.json")
  let docs = build_docs(kb_raw, w_raw)
  let hits = bm25_search(docs, "sturm cert", 3)
  let mut hit_sturm = false
  for h in hits {
    if h.id.contains("sturm_cert12") {
      hit_sturm = true
    }
  }
  out.push(
    check(
      "R1.bm25_hit",
      docs.length() > 0 && hit_sturm,
      "docs=" +
      docs.length().to_string() +
      "、top3 命中 sturm_cert12=" +
      hit_sturm.to_string(),
    ),
  )
  out.push(
    check(
      "R2.bm25_no_hit",
      bm25_search(docs, "quantum chromodynamics", 3).length() == 0,
      "無關查詢零命中（不自作聰明）",
    ),
  )
  out
}

///|
fn a_reject_text(a : AgentAnswer) -> String {
  match a.claim_reject {
    Some(x) => x
    None => "（自稱未被拒，但等級 " + a.tier.to_label() + " 不足）"
  }
}

///|
fn opt_text(s : String?) -> String {
  match s {
    Some(x) => "拒因：" + x
    None => "未攔截（錯誤）"
  }
}

///|
fn check(id : String, ok : Bool, detail : String) -> SelfTestResult {
  { id, ok, detail, }
}

///|
/// 檔案讀取（失敗時回空字串，使自檢在缺少產物時明確 FAIL 而非 crash）。
pub fn read_text_or_empty(path : String) -> String {
  @fs.read_file_to_string(path) catch {
    _ => ""
  }
}

///|
/// 渲染自檢報告：`(通過數, 總數, 文字)`。
pub fn render_selftest(
  results : Array[SelfTestResult],
) -> (Int32, Int32, String) {
  let acc = StringBuilder()
  let mut pass = 0
  for r in results {
    if r.ok {
      pass = pass + 1
      acc.write_string("PASS " + r.id + " — " + r.detail + "\n")
    } else {
      acc.write_string("FAIL " + r.id + " — " + r.detail + "\n")
    }
  }
  acc.write_string(
    "agent-selftest: " +
    pass.to_string() +
    " / " +
    results.length().to_string() +
    (if pass == results.length() { " PASS\n" } else { " FAIL\n" }),
  )
  (pass, results.length(), acc.to_string())
}
