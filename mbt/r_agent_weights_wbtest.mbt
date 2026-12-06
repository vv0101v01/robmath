///|
/// Phase 2 驗收測試：TOML 子集解析、RouteConfig 硬斷言、
/// Pareto 詞典序路由（定理 P1 的落地）、pinned 豁免、最弱環節、
/// Conformal 棄權閘門。

///|
test "TOML 子集解析：section/key/型別/行尾註解/字串陣列" {
  let raw = "# 注釋\n[schema]\nversion = \"2.0\"\n\n[coefficients]\nevidence = 0.32   # 行尾註解\nlearn = 0.10\n\n[pinned]\nmodules = [\"proof/\", \"mbt/r_core.mbt\"]\nflag = true\n"
  let t = @toml.parse_toml(raw)
  assert_eq(@toml.toml_string(t, "schema:version"), "2.0")
  assert_true(near(@toml.toml_float(t, "coefficients:evidence"), 0.32, 1.0e-12))
  assert_true(near(@toml.toml_float(t, "coefficients:learn"), 0.10, 1.0e-12))
  assert_true(@toml.toml_bool(t, "pinned:flag"))
  let mods = @toml.toml_str_array(t, "pinned:modules")
  assert_eq(mods.length(), 2)
  assert_eq(mods[0], "proof/")
  assert_eq(mods[1], "mbt/r_core.mbt")
}

///|
test "科學記號與負數解析" {
  assert_true(near(@toml.parse_simple_double("1.0e-9"), 1.0e-9, 1.0e-18))
  assert_true(near(@toml.parse_simple_double("-2.5E2"), -250.0, 1.0e-9))
  assert_true(near(@toml.parse_simple_double("40"), 40.0, 1.0e-12))
}

///|
test "RouteConfig 預設值通過四條硬斷言，且與 weights.toml 同源" {
  let cfg = RouteConfig::default_()
  assert_true(cfg.validate() is None)
  // 讀真實的 agent/weights.toml（CI 與本機同路徑）
  let raw = @fs.read_file_to_string("agent/weights.toml") catch { _ => "" }
  if raw.length() > 0 {
    let t = @toml.parse_toml(raw)
    let loaded = RouteConfig::from_toml(t)
    assert_true(loaded is Ok(_))
    if loaded is Ok(c) {
      assert_true(near(c.l_e, cfg.l_e, 1.0e-12))
      assert_true(near(c.l_l, cfg.l_l, 1.0e-12))
      assert_true(near(c.l_s, cfg.l_s, 1.0e-12))
    }
  }
}

///|
test "硬斷言違規必須被拒：Σλ≠1、l_e<0.30、l_l>0.15" {
  let bad_sum : RouteConfig = { ..RouteConfig::default_(), l_e: 0.40, }
  assert_true(bad_sum.validate() is Some(_))
  let bad_eved : RouteConfig = {
    ..RouteConfig::default_(),
    l_e: 0.25,
    l_s: 0.23,
  }
  assert_true(bad_eved.validate() is Some(_))
  let bad_learn : RouteConfig = {
    ..RouteConfig::default_(),
    l_l: 0.20,
    l_s: 0.06,
  }
  assert_true(bad_learn.validate() is Some(_))
}

///|
fn mk_cand(
  id : String,
  tier : EvidenceTier,
  w_rel : Double,
  w_struct : Double,
  cost : Int32,
) -> ActionCandidate {
  {
    id,
    tier,
    w_margin: 0.5,
    w_rel,
    w_struct,
    w_concept: 0.1,
    w_learn: 0.0,
    cost_ms: cost,
    pinned: false,
  }
}

///|
test "Pareto 詞典序：高證據低頻節點不會被線性排序抹掉（定理 P1）" {
  let cfg = RouteConfig::default_()
  // A：E4 形式證明、相關性低、結構低（冷門但高證據）
  // B：E1 實驗、相關性高、結構高（熱門但低證據）
  // 純線性排序（0.32*1.0 vs 0.32*0.5 + 0.25*1.0 + 0.16*1.0）會把 A 排到 B 之後；
  // Pareto 路由必須讓 A 出現在前緣內。
  let a = mk_cand("A_formal", E4FormalProof, 0.0, 0.0, 0)
  let b = mk_cand("B_hot", E1BoundedTest, 1.0, 1.0, 0)
  let routed = route_lexicographic(cfg, [a, b], 0)
  assert_eq(routed.length(), 2)
  // 兩個都不被支配（evid 維 A 勝、rel 維 B 勝）⇒ 都在前緣
  // 前緣內的加權分：A = 0.32·1.0 + … ≈ 0.47；B = 0.32·0.5 + 0.25 + 0.16 + … ≈ 0.62
  // B 較高屬於預期（相關性要緊），但 A 必須仍在候選中且不被 filter 掉。
  assert_true(routed.contains("A_formal"))
  assert_true(routed.contains("B_hot"))
  // 線性純量化對照：A 的分數
  let sa = route_score(cfg, a, false)
  let sb = route_score(cfg, b, false)
  assert_true(sb > sa)
  // 但證據門檻 E2 時，B（E1）被濾掉、A 保留 ⇒ 「證據優先」的硬約束生效
  let strict : RouteConfig = { ..cfg, tau_evid: 0.70, }
  let routed2 = route_lexicographic(strict, [a, b], 0)
  assert_eq(routed2.length(), 1)
  assert_eq(routed2[0], "A_formal")
}

///|
test "硬過濾：證據門檻與預算；pinned 豁免門檻" {
  let cfg = RouteConfig::default_()
  let low = mk_cand("low", E0Narrative, 0.9, 0.9, 0)
  let good = mk_cand("good", E2OutwardIv, 0.5, 0.5, 10)
  let costly = mk_cand("costly", E3ExactArith, 0.5, 0.5, 999)
  let filtered = filter_candidates(cfg, [low, good, costly], 100)
  let ids : Array[String] = []
  for c in filtered {
    ids.push(c.id)
  }
  assert_eq(ids.length(), 1)
  assert_eq(ids[0], "good")
  // pinned 豁免（即使 E0 也保留）
  let pinned : ActionCandidate = { ..low, pinned: true, }
  let filtered2 = filter_candidates(cfg, [pinned, good], 100)
  assert_eq(filtered2.length(), 2)
}

///|
test "最弱環節：計畫等級取 min，空計畫為 E0" {
  assert_eq(weakest_link_tier([]), E0Narrative)
  assert_eq(weakest_link_tier([E4FormalProof, E3ExactArith]), E3ExactArith)
  assert_eq(
    weakest_link_tier([E4FormalProof, E0Narrative, E3ExactArith]),
    E0Narrative,
  )
}

///|
test "Conformal 棄權閘門：信心低於閾值 ⇒ B₄::N" {
  let cfg = RouteConfig::default_()
  // 路由為空 ⇒ N
  let (b1, _) = abstain_decision(cfg, [], E4FormalProof)
  assert_eq(b1, NoneUnknown)
  // 計畫證據低於門檻 ⇒ N
  let (b2, _) = abstain_decision(cfg, ["a"], E0Narrative)
  assert_eq(b2, NoneUnknown)
  // 達標 ⇒ T
  let (b3, _) = abstain_decision(cfg, ["a"], E2OutwardIv)
  assert_eq(b3, TrueVerified)
}

///|
test "conformal_threshold 接線 r_risk3：風險-覆蓋權衡選出有限閾值" {
  let rf = RegFile16::new()
  // 信心越高越可能正確（單調資料）
  let conf : Array[Double] = [0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9, 0.95]
  let losses : Array[Double] = [1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0]
  match conformal_threshold(rf, conf, losses, 0.05) {
    Some((tau, risk, cov)) => {
      assert_true(tau >= 0.1 - 1.0e-12)
      assert_true(risk <= 1.0 + 1.0e-12)
      assert_true(cov >= 0.0 - 1.0e-12 && cov <= 1.0 + 1.0e-12)
    }
    None => fail("conformal_threshold 不應為 None（有 8 筆樣本）")
  }
  // 空樣本 ⇒ None
  let empty : Array[Double] = []
  assert_true(conformal_threshold(rf, empty, empty, 0.05) is None)
}
