///|
/// **Phase 0 交付物：雙軌權重系統的零破壞核心資料結構**
/// （規劃書 §3.6；缺陷 B 的修正）。
///
/// `Cert` 是 260 條可執行定理共用的憑證型別，全 `mbt/` 計有 291 處
/// struct literal 直接建構它。若直接在 `Cert` 上加 `tier` 欄位，會造成
/// 291 處破壞性改寫。本檔改採**外層封裝**：
///
/// ```text
///   WeightedCert { cert: Cert, tier: EvidenceTier, belief: BeliefState, … }
///        └─ 原生 Cert 一字不改，ABI 100% 向後相容，260 條定理零修改
/// ```
///
/// 兩個關鍵不變量（由白箱測試釘死）：
/// 1. **嚴格全序**：`E0 < E1 < E2 < E3 < E4`，權重 0.20 / 0.50 / 0.70 / 0.85 / 1.00
///    與 `agent/weights.toml` 同源；
/// 2. **最弱環節傳播**：複合計畫 `cert_and(a,b)` 的證據等級為
///    `min(tier_a, tier_b)`（不會因為串上一個 E4 就升級 E0 的前提）。

///|
/// 證據等級（嚴格全序 E0 < E1 < E2 < E3 < E4）。
#derive(Eq, Debug)
pub(all) enum EvidenceTier {
  /// 純敘事文字／未驗證的 LLM 輸出（報告、RAG 語料）
  E0Narrative
  /// 可判定枚舉／BMC／k-歸納／數值實例
  E1BoundedTest
  /// `DIv12` 對外舍入區間（依賴 IEEE-754 假設）
  E2OutwardIv
  /// `RQ`/BigInt 精確代數、Sturm、SOS、結式、IPM、ℚ[ε]
  E3ExactArith
  /// `moon prove`（Why3 + Z3/CVC5）且 `proof.proof.json` 雜湊綁定通過
  E4FormalProof
}

///|
/// 等級 → 權重（與 `agent/weights.toml` 的 `[evidence_tier]` 同源；
/// Phase 2 的 `agent-weights --check` 會逐值對帳）。
pub fn EvidenceTier::weight(self : EvidenceTier) -> Double {
  match self {
    E0Narrative => 0.20
    E1BoundedTest => 0.50
    E2OutwardIv => 0.70
    E3ExactArith => 0.85
    E4FormalProof => 1.00
  }
}

///|
/// 序數（0–4），供 `min` 傳播與排序使用。
pub fn EvidenceTier::rank(self : EvidenceTier) -> Int32 {
  match self {
    E0Narrative => 0
    E1BoundedTest => 1
    E2OutwardIv => 2
    E3ExactArith => 3
    E4FormalProof => 4
  }
}

///|
/// 依序數還原等級（越界夾在 E0/E4 之間，保持全序封閉）。
pub fn evidence_tier_of_rank(r : Int32) -> EvidenceTier {
  if r <= 0 {
    E0Narrative
  } else if r == 1 {
    E1BoundedTest
  } else if r == 2 {
    E2OutwardIv
  } else if r == 3 {
    E3ExactArith
  } else {
    E4FormalProof
  }
}

///|
/// 最弱環節（`min`）：複合計畫的證據等級。
pub fn evidence_tier_min(a : EvidenceTier, b : EvidenceTier) -> EvidenceTier {
  evidence_tier_of_rank(if a.rank() < b.rank() { a.rank() } else { b.rank() })
}

///|
/// 最強環節（`max`）：同一結論的多路獨立證據可升級。
pub fn evidence_tier_max(a : EvidenceTier, b : EvidenceTier) -> EvidenceTier {
  evidence_tier_of_rank(if a.rank() > b.rank() { a.rank() } else { b.rank() })
}

///|
/// Belnap 四值信念狀態（直接映射 `r_belnap.mbt::B4` 的四值雙格）。
#derive(Eq, Debug)
pub(all) enum BeliefState {
  /// N：未知／不可判定／超出預算（應拒答）
  NoneUnknown
  /// F：已得具體反例或不可行對偶證書
  FalseRefuted
  /// T：已通過對應等級之憑證檢查
  TrueVerified
  /// B：敘事與證書、或雙路徑結果互相矛盾（觸發警報）
  BothConflict
}

///|
/// `B4` → `BeliefState`（T→T、F→F、U→N、B→B）。
pub fn BeliefState::from_b4(b : B4) -> BeliefState {
  match b {
    B4::T => TrueVerified
    B4::F => FalseRefuted
    B4::U => NoneUnknown
    B4::B => BothConflict
  }
}

///|
/// `BeliefState` → `B4`（往返一致）。
pub fn BeliefState::to_b4(self : BeliefState) -> B4 {
  match self {
    TrueVerified => B4::T
    FalseRefuted => B4::F
    NoneUnknown => B4::U
    BothConflict => B4::B
  }
}

///|
/// 裕度 → 權重的 sigmoid 壓縮：`w_margin = σ(slack / τ)`，
/// `holds = false` 時定義為 0（不給失敗憑證任何裕度加分）。
pub fn margin_weight(slack : Double, tau_m : Double) -> Double {
  if !is_finite(slack) || tau_m <= 0.0 {
    return 0.0
  }
  let z = slack / tau_m
  if z > 40.0 {
    return 1.0
  }
  if z < -40.0 {
    return 0.0
  }
  1.0 / (1.0 + @math.exp(-z))
}

///|
/// 零破壞外層封裝：保留既有 `pub(all) struct Cert` 不動。
pub(all) struct WeightedCert {
  /// 原生憑證 `{ holds, slack, note, witness }`
  cert : Cert
  /// 最高有效證據等級（經最弱環節傳播）
  tier : EvidenceTier
  /// B₄ 信念狀態
  belief : BeliefState
  /// 歸屬名詞 ID（"01".."151"）
  concept_ids : Array[String]
  /// 產出此憑證的 ActionSpec ID（Phase 3 起填）
  action_id : String
  /// E4 必填：`proof.proof.json` 綁定的來源摘要（否則空字串）
  proof_hash : String
  /// 0.20..1.00，由 `tier.weight()` 導出
  w_evid : Double
  /// `σ(slack/τ)`；`holds = false` 時為 0
  w_margin : Double
  /// 經 `r_neuro10` 溫度／等張校準後之信心度（Phase 5 前恆等於 w_evid）
  confidence_cal : Double
  /// 實測執行耗時（毫秒；Phase 4 起填）
  cost_ms : Int32
  /// 上游依賴憑證 ID（可重放審計鏈）
  parents : Array[String]
}

///|
/// 由原生憑證升級為加權憑證：`w_evid` 與 `w_margin` 自動導出。
/// `belief` 由 `holds` 推得（`holds=true → T`，`false → F`）；
/// 矛盾狀態只能由 `dual_check` 顯式標記。
pub fn WeightedCert::wrap(
  cert : Cert,
  tier : EvidenceTier,
  action_id : String,
  concept_ids : Array[String],
) -> WeightedCert {
  let w_evid = tier.weight()
  {
    cert,
    tier,
    belief: if cert.holds {
      TrueVerified
    } else {
      FalseRefuted
    },
    concept_ids,
    action_id,
    proof_hash: "",
    w_evid,
    w_margin: if cert.holds {
      margin_weight(cert.slack, 1.0)
    } else {
      0.0
    },
    confidence_cal: w_evid,
    cost_ms: 0,
    parents: [],
  }
}

///|
/// E4 專用建構器：**只有** `proof.proof.json` 綁定通過（`BoundToSource`）
/// 才能產生 E4 加權憑證；否則自動降級為 E1 並在 note 標記，防止
/// 「未重跑 `moon prove` 卻宣稱 E4」。
///
/// 第 18 輪的已知缺口（誠實記錄，不是隱藏）：第 13 輪證明已從獨立
/// `proof/` 套件遷入 `mbt/`，但 `moon prove` 對 `mbt` 仍無法完成——
/// `vv0101v01/rob/src/rt` 產生的 WhyML 用了裸 `array 'a`，Why3 讀檔即
/// `harness_error`（16 個 goal 一個都跑不到）。因此本機一律降級 E1，
/// `proof.check_gate` 這個動作於 `agent-actions` 檢查中失敗是**正確行為**。
/// 修法有兩條，都留待後續：(a) 讓 `rob/src/rt` 在證明模式下產生
/// `FixedArray`；(b) 把 `RegFile16` 等型別改成 `mbt` 內的別名，
/// 再讓 `mbt` 不再 import `rt`。兩條都會動到下游 300+ 測試，故本輪不動。
pub fn WeightedCert::formal(
  cert : Cert,
  binding : ProofBinding,
  proof_hash : String,
  action_id : String,
) -> WeightedCert {
  let tier = if proof13_bound(binding) { E4FormalProof } else { E1BoundedTest }
  let wc = WeightedCert::wrap(cert, tier, action_id, [])
  let note = if proof13_bound(binding) {
    cert.note
  } else {
    cert.note + "［證明未綁定：本機未驗證，降級 E1］"
  }
  {
    ..wc,
    cert: { ..cert, note, },
    proof_hash: if proof13_bound(binding) {
      proof_hash
    } else {
      ""
    },
  }
}

///|
/// 複合計畫憑證：`holds` 取合取、`slack` 取最小值、`tier` **取最弱環節**，
/// `parents` 串接兩側（可重放審計鏈）。
pub fn WeightedCert::meet(a : WeightedCert, b : WeightedCert) -> WeightedCert {
  let cert = cert_and(a.cert, b.cert)
  let tier = evidence_tier_min(a.tier, b.tier)
  let parents : Array[String] = []
  for p in a.parents {
    parents.push(p)
  }
  for p in b.parents {
    parents.push(p)
  }
  parents.push(a.action_id)
  parents.push(b.action_id)
  {
    cert,
    tier,
    belief: if cert.holds {
      TrueVerified
    } else {
      FalseRefuted
    },
    concept_ids: a.concept_ids,
    action_id: "meet(" + a.action_id + "," + b.action_id + ")",
    proof_hash: if tier == E4FormalProof {
      a.proof_hash
    } else {
      ""
    },
    w_evid: tier.weight(),
    w_margin: if cert.holds {
      margin_weight(cert.slack, 1.0)
    } else {
      0.0
    },
    confidence_cal: tier.weight(),
    cost_ms: a.cost_ms + b.cost_ms,
    parents,
  }
}

///|
/// 雙路徑交叉驗證（§3.5 Step 4）：兩條獨立演算法路徑的結果比對。
/// - 兩者皆成立 → `T`（並升級為較高等級的 tier，多路獨立證據）；
/// - 一成一敗 → `B`（衝突警報，需人工／E3–E4 仲裁）；
/// - 兩者皆敗 → `F`（雙端反駁，結論更可信）。
pub fn dual_check(
  a : WeightedCert,
  b : WeightedCert,
) -> (BeliefState, EvidenceTier) {
  if a.cert.holds && b.cert.holds {
    (TrueVerified, evidence_tier_max(a.tier, b.tier))
  } else if a.cert.holds || b.cert.holds {
    (BothConflict, evidence_tier_min(a.tier, b.tier))
  } else {
    (FalseRefuted, evidence_tier_min(a.tier, b.tier))
  }
}

///|
/// 加權憑證的单行摘要（CLI 與報告共用）。
pub fn WeightedCert::line(self : WeightedCert) -> String {
  let tier_name = match self.tier {
    E0Narrative => "E0"
    E1BoundedTest => "E1"
    E2OutwardIv => "E2"
    E3ExactArith => "E3"
    E4FormalProof => "E4"
  }
  let belief_name = match self.belief {
    NoneUnknown => "N"
    FalseRefuted => "F"
    TrueVerified => "T"
    BothConflict => "B"
  }
  (if self.cert.holds { "PASS" } else { "FAIL" }) +
  "|" +
  tier_name +
  "|B4=" +
  belief_name +
  "|w_evid=" +
  fmt_fixed(self.w_evid, 2) +
  "|w_margin=" +
  fmt_fixed(self.w_margin, 4) +
  "|" +
  self.cert.note
}
