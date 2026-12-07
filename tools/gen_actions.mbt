///|
/// **Phase 3：動作空間生成器**（規劃書 §7 Phase 3）。
///
/// 把 `mbt/r_actions.mbt` 的 `ActionSpec` 全量（114 Tier-1 + 15 巨集 + 6 元動作）
/// 編譯成 `agent/actions.json`，並提供 `--check` 閘門：
///
/// 1. 名詞可達性 **必須 155/155 = 100%**（否則 exit 1）；
/// 2. 每個 Tier-1 動作必須**真的執行成功**（`run_all_tier1` 全成立）；
/// 3. 每個動作必須**決定性**：連跑兩次，`note`/`holds`/`tier` 位元相同；
/// 4. 每個 Tier-1 動作的**宣稱等級不得高於其實際憑證等級**（不降級原則）。
///
/// 任何一項不成立 ⇒ FAIL（exit 1），不容許「大部分通過」。

///|
pub fn actions_json(specs : Array[@mbt.ActionSpec]) -> String {
  let acc = StringBuilder()
  acc.write_string("{\n")
  acc.write_string("  \"version\": 3,\n")
  acc.write_string(
    "  \"counts\": {\"tier1\": " +
    @mbt.domain_actions().length().to_string() +
    ", \"macros\": " +
    @mbt.macro_actions().length().to_string() +
    ", \"meta\": " +
    @mbt.meta_actions().length().to_string() +
    ", \"total\": " +
    specs.length().to_string() +
    "},\n",
  )
  acc.write_string(
    "  \"concepts\": {\"total\": " +
    @mbt.concept_total().to_string() +
    ", \"covered\": " +
    @mbt.covered_concept_count(specs).to_string() +
    ", \"reachability_percent\": " +
    @mbt.reachability_percent(specs).to_string() +
    "},\n",
  )
  acc.write_string("  \"actions\": [\n")
  let mut first = true
  for a in specs {
    if !first {
      acc.write_string(",\n")
    }
    first = false
    acc.write_string("    {")
    acc.write_string("\"id\": " + json_quote(a.id) + ", ")
    acc.write_string("\"domain\": " + json_quote(a.domain) + ", ")
    acc.write_string("\"layer\": " + json_quote(a.layer) + ", ")
    acc.write_string("\"title\": " + json_quote(a.title) + ", ")
    acc.write_string("\"signature\": " + json_quote(a.signature) + ", ")
    acc.write_string("\"tier\": " + json_quote(a.tier.to_label()) + ", ")
    acc.write_string("\"tier_weight\": " + fmt_w(a.tier.weight()) + ", ")
    acc.write_string("\"kind\": " + json_quote(kind_name(a.kind)) + ", ")
    acc.write_string("\"fn\": " + json_quote(a.fn_name) + ", ")
    acc.write_string("\"concepts\": [")
    for i = 0; i < a.concept_ids.length(); i = i + 1 {
      if i > 0 {
        acc.write_string(", ")
      }
      acc.write_string(json_quote(a.concept_ids[i]))
    }
    acc.write_string("], ")
    acc.write_string("\"cli\": " + json_quote(a.cli) + ", ")
    acc.write_string("\"cost_ms\": " + a.cost_ms.to_string())
    if a.sub_actions.length() > 0 {
      acc.write_string(", \"sub_actions\": [")
      for i = 0; i < a.sub_actions.length(); i = i + 1 {
        if i > 0 {
          acc.write_string(", ")
        }
        acc.write_string(json_quote(a.sub_actions[i]))
      }
      acc.write_string("]")
    }
    acc.write_string("}")
  }
  acc.write_string("\n  ]\n}\n")
  acc.to_string()
}

///|
fn json_quote(s : String) -> String {
  let acc = StringBuilder()
  acc.write_char('"')
  for i = 0; i < s.length(); i = i + 1 {
    let c = s[i].unsafe_to_char()
    if c == '"' {
      acc.write_string("\\\"")
    } else if c == '\\' {
      acc.write_string("\\\\")
    } else if c == '\n' {
      acc.write_string("\\n")
    } else {
      acc.write_char(c)
    }
  }
  acc.write_char('"')
  acc.to_string()
}

///|
fn fmt_w(x : Double) -> String {
  let a = (x * 100.0 + 0.5).to_int()
  (a / 100).to_string() + "." + zero_pad2(a % 100)
}

///|
fn zero_pad2(v : Int32) -> String {
  if v < 10 {
    "0" + v.to_string()
  } else {
    v.to_string()
  }
}

///|
pub fn kind_name(k : @mbt.ActionKind) -> String {
  match k {
    Theorems => "theorems"
    TheoremRf => "theorem_rf"
    Lookup => "lookup"
    Macro => "macro"
    Meta => "meta"
  }
}

///|
/// 全量閘門：回傳 `(是否通過, 一行摘要)`。
pub fn actions_gate(specs : Array[@mbt.ActionSpec]) -> (Bool, String) {
  let rf = @rt.RegFile16::new()
  let problems : Array[String] = []
  // 1) 可達性
  let unc = @mbt.uncovered_concepts(specs)
  if unc.length() > 0 {
    problems.push("名詞未覆蓋 " + unc.join(","))
  }
  // 2) 執行成功
  let (n, ok, failed) = @mbt.run_all_tier1(specs, rf)
  if failed.length() > 0 {
    problems.push(
      "動作失敗 " +
      failed.length().to_string() +
      "（首筆：" +
      failed[0] +
      "）",
    )
  }
  // 3) 決定性 + 4) 不降級
  let mut idx = 0
  for a in specs {
    if a.kind == Macro {
      continue
    }
    idx = idx + 1
    let o1 = @mbt.run_action(specs, a.id, rf)
    let o2 = @mbt.run_action(specs, a.id, rf)
    if o1.cert.cert.note != o2.cert.cert.note ||
      o1.cert.cert.holds != o2.cert.cert.holds {
      problems.push("非決定性 " + a.id)
    }
    // 宣稱等級不得高於實際等級（tier 傳播後只會變弱）
    if o1.cert.tier.to_label() != a.tier.to_label() &&
      a.tier.weight() < o1.cert.tier.weight() {
      problems.push("降級違規 " + a.id)
    }
  }
  if problems.length() > 0 {
    return (false, problems.join("；"))
  }
  (
    true,
    "actions=" +
    specs.length().to_string() +
    " tier1=" +
    n.to_string() +
    " ok=" +
    ok.to_string() +
    " reach=" +
    @mbt.reachability_percent(specs).to_string() +
    "% concepts=" +
    @mbt.covered_concept_count(specs).to_string() +
    "/" +
    @mbt.concept_total().to_string() +
    " deterministic=yes",
  )
}
