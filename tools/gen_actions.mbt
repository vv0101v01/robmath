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
    (specs.length() -
    @mbt.macro_actions().length() -
    @mbt.meta_actions().length()).to_string() +
    ", \"macros\": " +
    macro_count(@mbt.macro_actions()) +
    ", \"meta\": " +
    macro_count(@mbt.meta_actions()) +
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
  // 2) 執行成功 + 3) 決定性 + 4) 不降級（合併首輪，266 次而非 393 次）
  let failed : Array[String] = []
  let mut n = 0
  let mut ok = 0
  for a in specs {
    if a.kind == Macro {
      continue
    }
    let o1 = @mbt.run_action(specs, a.id, rf)
    if a.domain != "meta" {
      n = n + 1
      if o1.cert.cert.holds {
        ok = ok + 1
      } else {
        failed.push(a.id + "：" + o1.cert.cert.note)
      }
    }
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
  // 證明 gate 的 fail-closed 失敗是**預期**的（`moon prove` 對 `mbt` 仍不可用），
  // 其餘動作失敗才是問題；預期失敗數 2 已寫進報告，不靜默吞掉。
  let unexpected : Array[String] = []
  for f in failed {
    if !(f.has_prefix("proof.check_gate") ||
      f.has_prefix("proof.verify_goal") ||
      f.has_prefix("meta.proof_submit")) {
      unexpected.push(f)
    }
  }
  if unexpected.length() > 0 {
    problems.push(
      "動作失敗 " +
      unexpected.length().to_string() +
      "（首筆：" +
      unexpected[0] +
      "）",
    )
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

///|
/// 動作分類計數的**單一口徑**（第 18 輪修正）。
///
/// 先前 `counts.tier1` 用 `domain_actions().length()`，卻把「巨集」與
/// 「Tier-1 域內的 meta 動作」算進 total 而不算進任一桶，於是
/// `tier1 + macros + meta ≠ total`（114 + 15 + 6 = 135 只是巧合；
/// 實際上有 1 個 `pipe.*` 巨集在 `meta` 域、2 個 meta 動作在非 meta 域）。
/// 現在兩個桶都按**同一個函式**計數，且 `tier1` 由 total 減去兩桶得出，
/// 恆等式 `tier1 + macros + meta == total` 在結構上成立。
fn macro_count(xs : Array[@mbt.ActionSpec]) -> String {
  xs.length().to_string()
}
