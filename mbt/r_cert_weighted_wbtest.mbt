///|
/// Phase 0 驗收測試：證據等級全序、最弱環節傳播、自檢攔截、
/// `WeightedCert` 零破壞封裝與雙路徑仲裁。
///
/// 對應規劃書 §7 Phase 0 的硬門檻與 §3.2「證據降級傳播規則」。

///|
test "EvidenceTier 嚴格全序與權重同源" {
  assert_eq(E0Narrative.rank(), 0)
  assert_eq(E1BoundedTest.rank(), 1)
  assert_eq(E2OutwardIv.rank(), 2)
  assert_eq(E3ExactArith.rank(), 3)
  assert_eq(E4FormalProof.rank(), 4)
  // 權重嚴格遞增（與 agent/weights.toml 同源）
  assert_true(E0Narrative.weight() < E1BoundedTest.weight())
  assert_true(E1BoundedTest.weight() < E2OutwardIv.weight())
  assert_true(E2OutwardIv.weight() < E3ExactArith.weight())
  assert_true(E3ExactArith.weight() < E4FormalProof.weight())
  assert_eq(E0Narrative.weight(), 0.20)
  assert_eq(E4FormalProof.weight(), 1.00)
  // rank ↔ tier 往返
  for r = 0; r <= 4; r = r + 1 {
    assert_eq(evidence_tier_of_rank(r).rank(), r)
  }
}

///|
test "最弱環節傳播：E4 前提串 E0 未驗證前提 ⇒ 結論仍為 E0" {
  // 搜尋與驗證解耦：E0 只當啟發式候選，獨立 E3 重驗 ⇒ 結論 E3
  let search_then_verify = {
    premise_tier: E0Narrative,
    verified_tier: Some(E3ExactArith),
    heuristic: true,
  }
  assert_eq(step_conclusion_tier(search_then_verify), E3ExactArith)
  // E0 直接當未驗證前提 ⇒ 降為 E0
  let unverified_premise = {
    premise_tier: E0Narrative,
    verified_tier: None,
    heuristic: false,
  }
  assert_eq(step_conclusion_tier(unverified_premise), E0Narrative)
  // 複合計畫：E4 步 + E0 步 ⇒ 最弱環節 E0
  let plan = [
    {
      premise_tier: E0Narrative,
      verified_tier: Some(E4FormalProof),
      heuristic: false,
    },
    unverified_premise,
  ]
  assert_eq(plan_conclusion_tier(plan), E0Narrative)
}

///|
test "自檢攔截：E0 冒充 E3 / 未綁定 proof 宣稱 E4 必須被拒" {
  // E0 證據宣稱 E3 ⇒ 拒絕
  let g1 = claim_guard(E3ExactArith, E0Narrative, false)
  assert_true(g1 is Some(_))
  // 宣稱 E4 但 proof 未綁定 ⇒ 拒絕（即使證據等級湊巧是 E4）
  let g2 = claim_guard(E4FormalProof, E4FormalProof, false)
  assert_true(g2 is Some(_))
  // 宣稱 E4 且綁定通過 ⇒ 放行
  let g3 = claim_guard(E4FormalProof, E4FormalProof, true)
  assert_true(g3 is None)
  // 宣稱 E2 且實際 E3 ⇒ 允許（保守宣稱不違規）
  let g4 = claim_guard(E2OutwardIv, E3ExactArith, false)
  assert_true(g4 is None)
}

///|
test "WeightedCert 零破壞封裝：291 處原生 Cert literal 不受影響" {
  let native = Cert::with_slack(2.5, "原生憑證")
  // 原生建構子照常可用（未修改 struct）
  assert_true(native.holds)
  let wc = WeightedCert::wrap(native, E3ExactArith, "alg.sturm_roots", [
    "46", "47",
  ])
  assert_eq(wc.tier, E3ExactArith)
  assert_eq(wc.w_evid, 0.85)
  assert_eq(wc.belief, TrueVerified)
  assert_eq(wc.concept_ids.length(), 2)
  // w_margin = σ(2.5/1.0) ≈ 0.9241
  assert_true(wc.w_margin > 0.9 && wc.w_margin < 0.94)
  // 失敗憑證沒有裕度加分
  let failed = WeightedCert::wrap(
    Cert::fail("反例", [1.0]),
    E1BoundedTest,
    "x",
    [],
  )
  assert_eq(failed.w_margin, 0.0)
  assert_eq(failed.belief, FalseRefuted)
}

///|
test "WeightedCert::formal：proof 未綁定時自動降級 E1 並標記" {
  let c = Cert::with_slack(1.0, "契約")
  let wc_bad = WeightedCert::formal(c, UnverifiedCache, "", "proof.verify_goal")
  assert_eq(wc_bad.tier, E1BoundedTest)
  assert_eq(wc_bad.proof_hash, "")
  assert_true(wc_bad.cert.note.contains("降級 E1"))
  let wc_ok = WeightedCert::formal(
    c,
    BoundToSource,
    "abc123",
    "proof.verify_goal",
  )
  assert_eq(wc_ok.tier, E4FormalProof)
  assert_eq(wc_ok.proof_hash, "abc123")
}

///|
test "WeightedCert::meet 取最弱環節並串接審計鏈" {
  let a = WeightedCert::wrap(Cert::with_slack(5.0, "A"), E4FormalProof, "a", [])
  let b = WeightedCert::wrap(Cert::with_slack(0.5, "B"), E1BoundedTest, "b", [])
  let m = WeightedCert::meet(a, b)
  assert_eq(m.tier, E1BoundedTest)
  assert_eq(m.cert.slack, 0.5)
  assert_true(m.cert.holds)
  // parents = [a.action_id? actually pre-existing + both ids]
  assert_true(m.parents.length() >= 2)
}

///|
test "雙路徑仲裁：T/T → T（升級）、T/F → B（衝突）、F/F → F" {
  let ok3 = WeightedCert::wrap(
    Cert::with_slack(1.0, "s3"),
    E3ExactArith,
    "s3",
    [],
  )
  let ok4 = WeightedCert::wrap(
    Cert::with_slack(2.0, "e4"),
    E4FormalProof,
    "e4",
    [],
  )
  let bad = WeightedCert::wrap(
    Cert::fail("violated", []),
    E1BoundedTest,
    "bad",
    [],
  )
  let (b1, t1) = dual_check(ok3, ok4)
  assert_eq(b1, TrueVerified)
  assert_eq(t1, E4FormalProof)
  let (b2, t2) = dual_check(ok3, bad)
  assert_eq(b2, BothConflict)
  assert_eq(t2, E1BoundedTest)
  let (b3, _t3) = dual_check(bad, bad)
  assert_eq(b3, FalseRefuted)
}

///|
test "B4 ↔ BeliefState 往返一致" {
  assert_eq(BeliefState::from_b4(B4::T), TrueVerified)
  assert_eq(BeliefState::from_b4(B4::F), FalseRefuted)
  assert_eq(BeliefState::from_b4(B4::U), NoneUnknown)
  assert_eq(BeliefState::from_b4(B4::B), BothConflict)
  for b in [B4::T, B4::F, B4::U, B4::B] {
    assert_eq(BeliefState::from_b4(b).to_b4(), b)
  }
}

///|
test "margin_weight 邊界：slack=0 ⇒ 0.5、極端值飽和" {
  assert_true(near(margin_weight(0.0, 1.0), 0.5, 1.0e-12))
  assert_eq(margin_weight(1000.0, 1.0), 1.0)
  assert_eq(margin_weight(-1000.0, 1.0), 0.0)
  assert_eq(margin_weight(1.0, 0.0), 0.0)
}
