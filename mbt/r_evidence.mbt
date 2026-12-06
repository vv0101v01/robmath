///|
/// Phase 0/2 證據升級決策（Weakest-Link Propagation 的**可執行形式**）。
///
/// 規劃書 §3.2 的關鍵規則：
/// - `E0` 僅用於**啟發式搜尋/提出候選**（LLM 猜 `V(x)`、猜證明草圖），
///   若隨後由 `E3`/`E4` 獨立重驗通過 → **結論仍為 E3/E4**（搜尋與驗證解耦，
///   Soundness Preserving）；
/// - `E0` 若直接當作**未驗證前提** → 結論立即降為 `E0` 並被自檢攔截。
///
/// 本模組把這兩條規則寫成純函式，供 Phase 3 的路由器與 Phase 4 的
/// 雙路徑仲裁共用；白箱測試釘死行為（含「E0 冒充 E3」必攔）。

///|
/// 一步計畫的證據輪廓：
/// - `premise_tier`：作為**未驗證前提**被引用的最高等級（通常 E0/E1）
/// - `verified_tier`：本步**獨立重驗**實際達到的等級（None = 未重驗）
pub(all) struct StepEvidence {
  premise_tier : EvidenceTier
  verified_tier : EvidenceTier?
  /// 此步是否為「啟發式搜尋」性質（LLM 候選生成 ⇒ 允許 E0 前提）
  heuristic : Bool
}

///|
/// 單步結論的證據等級：
/// - 若通過獨立重驗 ⇒ 取重驗等級（前提即使是 E0 也不拖累，見 §3.2）；
/// - 若無重驗且前提高於本步可宣稱上限 E1 ⇒ 降為前提等級（不得升級）；
/// - 純敘事步驟（無重驗、無 E0 之外的東西）⇒ E0。
pub fn step_conclusion_tier(step : StepEvidence) -> EvidenceTier {
  match step.verified_tier {
    Some(v) => v
    None =>
      if step.heuristic {
        E0Narrative
      } else {
        evidence_tier_min(step.premise_tier, E1BoundedTest)
      }
  }
}

///|
/// 複合計畫的結論等級：逐步取結論等級，再對整個計畫取**最弱環節**。
pub fn plan_conclusion_tier(steps : Array[StepEvidence]) -> EvidenceTier {
  if steps.length() == 0 {
    return E0Narrative
  }
  let mut acc = E4FormalProof
  for s in steps {
    acc = evidence_tier_min(acc, step_conclusion_tier(s))
  }
  acc
}

///|
/// 自檢攔截器：禁止「無 E4 綁定卻宣稱 E4」，也禁止前提降級升級。
/// 回傳 `Some(原因)` 表示必須拒絕該宣稱。
pub fn claim_guard(
  claimed : EvidenceTier,
  evidence : EvidenceTier,
  proof_bound : Bool,
) -> String? {
  if claimed == E4FormalProof && !proof_bound {
    return Some(
      "E4 宣稱缺少 proof.proof.json 雜湊綁定（必須重跑 moon prove 並通過 proof-hash）",
    )
  }
  if claimed.rank() > evidence.rank() {
    return Some(
      "宣稱等級 " +
      claimed.to_label() +
      " 高於實際證據 " +
      evidence.to_label() +
      "（禁止證據升級）",
    )
  }
  None
}

///|
/// 等級短標籤（"E0".."E4"）。
pub fn EvidenceTier::to_label(self : EvidenceTier) -> String {
  match self {
    E0Narrative => "E0"
    E1BoundedTest => "E1"
    E2OutwardIv => "E2"
    E3ExactArith => "E3"
    E4FormalProof => "E4"
  }
}
