///|
/// Phase 1 知識圖的中間資料結構與層級判定。
///
/// 生成器（`gen_agent.mbt`）以本檔的型別描述「檔案 → 函式 → 呼叫 → 名詞」
/// 四級資產；所有層級資訊集中在 `agent_layers()`，並由 `agent-kb --check`
/// 的自對帳硬門檻釘死（檔案覆蓋 100%、名詞 137、函式總數一致）。

///|
/// 單一原始碼檔案的分層記錄（`mbt/*.mbt` 全量 105 檔 + 其他資產）。
pub(all) struct FileLayer {
  path : String
  size : Int32
  layer : String
  role : String
  required : Bool
}

///|
/// 一個名詞的屬性（由 `concepts_data.mbt` 提供資料）。
pub(all) struct ConceptMeta {
  id : String
  term : String
  layer : String
  category : String
  impl_file : String
  default_tier : String
}

///|
/// 一個公開函式的知識圖節點。
pub(all) struct FnNode {
  /// 全域唯一名稱：`<file>::<name>`（方法為 `<file>::<Type>::<method>`）
  id : String
  name : String
  short : String
  file : String
  layer : String
  line : Int32
  /// 語法可解析的呼叫目標（strict：自由函式 + 顯式 `Type::method`）
  callees : Array[String]
  /// 對 `@rt` 的符號使用次數
  rt_calls : Int32
  /// 無法在無型別資訊下精確歸屬的 `.method()` 呼叫數（不參與圖）
  unresolved : Int32
}

///|
/// 分層判定：依檔案名 → 層級與角色。
///
/// 與規劃書 §2.3 的分層表一一對應；未列名者依命名規則歸入 L8（報告/
/// 測試/案例/工具）。`agent-kb --check` 會驗證每個檔案都恰有一個層級。
pub fn classify_file(name : String) -> (String, String) {
  match name {
    // L0：工作區與 ABI 快照
    "moon.mod"
    | "moon.pkg"
    | "moon.work"
    | ".gitmodules"
    | ".gitignore"
    | ".gitattributes"
    | "LICENSE"
    | "pkg.generated.mbti"
    | "mbt/moon.pkg"
    | "mbt/pkg.generated.mbti" => ("L0", "workspace_abi")
    // L1：形式證明
    "proof/spec.mbtp"
    | "proof/arith.mbt"
    | "proof/numeric.mbt"
    | "proof/search.mbt"
    | "proof/proof_wbtest.mbt"
    | "proof/moon.pkg"
    | "proof/pkg.generated.mbti"
    | "mbt/r_proof13.mbt" => ("L1", "formal_proof")
    // L2：精確算術／區間／線代基座
    "mbt/r_core.mbt"
    | "mbt/r_rat12.mbt"
    | "mbt/r_iv12.mbt"
    | "mbt/r_linalg10.mbt"
    | "mbt/r_resultant14.mbt"
    | "mbt/r_ipm14.mbt"
    | "mbt/r_rho14.mbt"
    | "mbt/r_mdtable.mbt"
    | "mbt/r_sha256.mbt" => ("L2", "kernel_exact")
    "mbt/r_linalg_core.mbt" => ("L2", "kernel_linalg")
    "mbt/r_timer.mbt" => ("L2", "kernel_time")
    // L3：邏輯／型別／可計算／靜態驗證
    "mbt/r_kleene.mbt"
    | "mbt/r_lukasiewicz.mbt"
    | "mbt/r_belnap.mbt"
    | "mbt/r_halting.mbt"
    | "mbt/r_temporal2.mbt"
    | "mbt/r_proof4.mbt"
    | "mbt/r_arch5.mbt"
    | "mbt/r_alglogic6.mbt"
    | "mbt/r_bound6.mbt"
    | "mbt/r_logics7.mbt"
    | "mbt/r_setreach7.mbt"
    | "mbt/r_pillar9.mbt"
    | "mbt/r_laws12.mbt"
    | "mbt/r_symbolic12.mbt"
    | "mbt/r_verify12.mbt"
    | "mbt/r_static14.mbt"
    | "mbt/r_loop14.mbt" => ("L3", "logic_type")
    // L4：動力學／控制／可達性
    "mbt/r_hybrid.mbt"
    | "mbt/r_opt.mbt"
    | "mbt/r_lyap2.mbt"
    | "mbt/r_cbf2.mbt"
    | "mbt/r_hinf2.mbt"
    | "mbt/r_reach3.mbt"
    | "mbt/r_inv3.mbt"
    | "mbt/r_lip3.mbt"
    | "mbt/r_limits4.mbt"
    | "mbt/r_dyn6.mbt"
    | "mbt/r_mi_iss7.mbt"
    | "mbt/r_cbf7.mbt"
    | "mbt/r_robust7.mbt"
    | "mbt/r_reach.mbt"
    | "mbt/r_feas6.mbt"
    | "mbt/r_reach_inv8.mbt"
    | "mbt/r_lip8.mbt" => ("L4", "dynamics_control")
    // L5：資訊／機率／風險／因果
    "mbt/r_entropy.mbt"
    | "mbt/r_risk3.mbt"
    | "mbt/r_info2.mbt"
    | "mbt/r_causal4.mbt"
    | "mbt/r_condent6.mbt"
    | "mbt/r_genmi6.mbt"
    | "mbt/r_risk8.mbt"
    | "mbt/r_causal8.mbt"
    | "mbt/r_information9.mbt"
    | "mbt/r_prob9.mbt" => ("L5", "info_causal")
    // L6：原生神經／張量／權重合併
    "mbt/r_tensor10.mbt"
    | "mbt/r_merge10.mbt"
    | "mbt/r_flow10.mbt"
    | "mbt/r_neuro10.mbt"
    | "mbt/r_operator10.mbt"
    | "mbt/r_wadr16.mbt"
    | "mbt/r_wmem16.mbt"
    | "mbt/r_wcausal16.mbt"
    | "mbt/r_wres16.mbt"
    | "mbt/r_wspacetime16.mbt"
    | "mbt/r_wflowmatch16.mbt"
    | "mbt/r_wsde16.mbt" => ("L6", "neural_merge")
    // L7：湧現／元學習／智能體治理
    "mbt/r_dynamics11.mbt"
    | "mbt/r_emerge11.mbt"
    | "mbt/r_agent11.mbt"
    | "mbt/r_fewshot11.mbt"
    | "mbt/r_safety11.mbt"
    | "mbt/r_orbit11.mbt"
    | "mbt/r_cert_weighted.mbt"
    | "mbt/r_evidence.mbt"
    | "mbt/r_weights.mbt"
    | "mbt/r_agent_kb.mbt" => ("L7", "agent_governance")
    _ => classify_rest(name)
  }
}

///|
/// L8 的細分判定（案例、報告、測試、CLI、工具、敘事、CI）。
fn classify_rest(name : String) -> (String, String) {
  if name.has_prefix("mbt/r_examples") {
    ("L8a", "harness")
  } else if name.has_prefix("mbt/r_requirements.mbt") {
    ("L8a", "metadata")
  } else if name.has_prefix("mbt/r_suite.mbt") {
    ("L8a", "aggregation")
  } else if name.has_prefix("mbt/r_report") {
    ("L8b", "renderer")
  } else if name.has_suffix("_wbtest.mbt") {
    ("L8c", "gate")
  } else if name.has_prefix("cli/") {
    ("L8d", "interface")
  } else if name.has_prefix("tools/") {
    ("L8e", "toolchain")
  } else if name.has_prefix("sha256/") {
    ("L8e", "toolchain")
  } else if name.has_prefix("toml/") {
    ("L8e", "toolchain")
  } else if name.has_prefix(".github/") || name.has_prefix(".githooks/") {
    ("L8g", "gate")
  } else if name.has_prefix("agent/") {
    ("L8f", "agent_memory")
  } else if name.has_prefix("docs/") || name.has_suffix(".md") {
    ("L8f", "narrative")
  } else {
    ("L8", "misc")
  }
}

///|
/// 名詞 ID → 主實作檔案（供節點掛載 `implements` 邊）。
pub fn concept_impl_file(meta : Array[ConceptMeta], id : String) -> String {
  for m in meta {
    if m.id == id {
      return m.impl_file
    }
  }
  ""
}
