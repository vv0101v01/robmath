///|
/// **Phase 2：雙軌多維權重的 L7 路由引擎**（規劃書 §3.2–§3.5）。
///
/// 本模組提供可用於執行期（CLI / 智能體）的：
/// 1. `RouteConfig`：`agent/weights.toml` 的型別化視圖，構造時即驗證
///    四條硬斷言（Σλ=1、evidence ≥ 0.30、learn ≤ 0.15、E0…E4 嚴格遞增）；
/// 2. `route_lexicographic`：**Pareto 詞典序路由**——先以
///    `r_opt::pareto_front` 求非支配前緣（確保「高證據但低頻」的非支撐點
///    不會被線性加權抹掉，定理 P1），再在前緣內做受約束的加權排序；
/// 3. `weakest_link_tier`：多步計畫的證據等級取最弱環節；
/// 4. `abstain_decision`：以 `r_risk3::*` 的選擇性風險界限決定是否拒答
///    （B₄::N），而非硬猜。
///
/// 全部為純函式（零 IO、零可變全域狀態），可在 wasm/js/native 四後端執行。

///|
/// 路由配置：與 `agent/weights.toml` 同源的係數。
pub(all) struct RouteConfig {
  /// 證據係數（≥ 0.30，禁止下調）
  l_e : Double
  /// 相關性係數
  l_r : Double
  /// 結構係數
  l_s : Double
  /// 概念係數
  l_c : Double
  /// 裕度係數
  l_m : Double
  /// 學習係數（≤ 0.15；防 popularity bias 淹沒證據）
  l_l : Double
  /// 允許的最低證據權重（預設 0.50 = E1）
  tau_evid : Double
  /// 是否在衝突時棄權（Conformal 閘門）
  abstain_on_conflict : Bool
}

///|
/// 預設配置（與 agent/weights.toml 的 `[coefficients]` 逐值一致；
/// `moon run cli -- agent-weights --check` 會比對兩者）。
pub fn RouteConfig::default_() -> RouteConfig {
  {
    l_e: 0.32,
    l_r: 0.18,
    l_s: 0.18,
    l_c: 0.12,
    l_m: 0.10,
    l_l: 0.10,
    tau_evid: 0.50,
    abstain_on_conflict: true,
  }
}

///|
/// 由 TOML 解析結果建構 `RouteConfig`；任何硬斷言失敗即回傳 `Err`。
pub fn RouteConfig::from_toml(
  t : @hashmap.HashMap[String, String],
) -> Result[RouteConfig, String] {
  let cfg : RouteConfig = {
    l_e: @toml.toml_float(t, "coefficients:evidence"),
    l_r: @toml.toml_float(t, "coefficients:relevance"),
    l_s: @toml.toml_float(t, "coefficients:struct"),
    l_c: @toml.toml_float(t, "coefficients:concept"),
    l_m: @toml.toml_float(t, "coefficients:margin"),
    l_l: @toml.toml_float(t, "coefficients:learn"),
    tau_evid: @toml.toml_float(t, "evidence_tier:E1"),
    abstain_on_conflict: @toml.toml_bool(t, "gating:abstain_on_conflict"),
  }
  match cfg.validate() {
    None => Ok(cfg)
    Some(e) => Err(e)
  }
}

///|
/// 四條硬斷言（§3.5）。回傳 `Some(原因)` 表示違規。
pub fn RouteConfig::validate(self : RouteConfig) -> String? {
  let sum = self.l_e + self.l_r + self.l_s + self.l_c + self.l_m + self.l_l
  if (sum - 1.0).abs() > 1.0e-9 {
    return Some("係數和 Σλ=" + fmt_fixed(sum, 6) + " 不等於 1.00")
  }
  if self.l_e < 0.30 - 1.0e-12 {
    return Some("證據係數 l_e 低於 0.30 下界（禁止降權證據）")
  }
  if self.l_l > 0.15 + 1.0e-12 {
    return Some("學習係數 l_l 高於 0.15 上界（防 popularity bias）")
  }
  // E0..E4 嚴格遞增由 EvidenceTier::weight 保證；此處再做端點核對
  let tiers = [
    E0Narrative.weight(),
    E1BoundedTest.weight(),
    E2OutwardIv.weight(),
    E3ExactArith.weight(),
    E4FormalProof.weight(),
  ]
  for i = 1; i < tiers.length(); i = i + 1 {
    if !(tiers[i - 1] < tiers[i]) {
      return Some(
        "證據等級非嚴格遞增（E" +
        (i - 1).to_string() +
        " vs E" +
        i.to_string() +
        "）",
      )
    }
  }
  None
}

///|
/// 路由候選：一個可被挑選的動作（Tier-1 ActionSpec 或函式節點）。
pub(all) struct ActionCandidate {
  id : String
  tier : EvidenceTier
  /// `σ(slack/τ)`、或節點無 slack 時 0.5（中性）
  w_margin : Double
  /// 查詢相關性（RRF／BM25；Phase 2 可全 0）
  w_rel : Double
  /// 結構 PPR（全域）
  w_struct : Double
  /// 概念樞紐度
  w_concept : Double
  /// 學習權重（Phase 0–4 恆 0）
  w_learn : Double
  /// 成本（毫秒；0 = 未知）
  cost_ms : Int32
  /// 是否 pinned（內核凍結：可在排序中出現，但永不被降權或排除）
  pinned : Bool
}

///|
/// 過濾結果：符合最低證據門檻的候選（pinned 節點豁免門檻，永遠保留）。
pub fn filter_candidates(
  cfg : RouteConfig,
  cands : Array[ActionCandidate],
  budget_ms : Int32,
) -> Array[ActionCandidate] {
  let out : Array[ActionCandidate] = []
  for c in cands {
    let ev_ok = c.tier.weight() + 1.0e-12 >= cfg.tau_evid
    let cost_ok = budget_ms <= 0 || c.cost_ms <= budget_ms
    if c.pinned || (ev_ok && cost_ok) {
      out.push(c)
    }
  }
  out
}

///|
/// 把候選轉成 4 維最小化向量 `(1−w_evid, 1−w_margin, 1−w_rel, cost_norm)`
/// 供 `r_opt::pareto_front` 使用（Pareto 慣例為最小化）。
pub fn candidate_vec(c : ActionCandidate, max_cost : Double) -> Array[Double] {
  let cost_norm = if max_cost > 0.0 {
    c.cost_ms.to_double() / max_cost
  } else {
    0.0
  }
  [1.0 - c.tier.weight(), 1.0 - c.w_margin, 1.0 - c.w_rel, cost_norm]
}

///|
/// 加權排序分（僅在 Pareto 前緣內部使用；`l_l` 乘 0 直到 Phase 5）。
pub fn route_score(
  cfg : RouteConfig,
  c : ActionCandidate,
  learn_active : Bool,
) -> Double {
  let l_learn = if learn_active { cfg.l_l } else { 0.0 }
  // 保持 Σλ=1：learn 不啟用時其質量按原比例回歸其他五項
  let scale = if learn_active { 1.0 } else { 1.0 / (1.0 - cfg.l_l) }
  scale *
  (
    cfg.l_e * c.tier.weight() +
    cfg.l_r * c.w_rel +
    cfg.l_s * c.w_struct +
    cfg.l_c * c.w_concept +
    cfg.l_m * c.w_margin +
    l_learn * c.w_learn
  )
}

///|
/// **Pareto 詞典序路由**（§3.5 四步）：
///
/// 1. 硬過濾：證據 ≥ `tau_evid`、成本 ≤ 預算（pinned 豁免）；
/// 2. 以 `r_opt::pareto_front` 求四維非支配前緣；
/// 3. 前緣內以 `route_score` 排序；pinned 節點排序鍵 +1（永不落選）；
/// 4. 回傳排序後的 action id 清單（空清單 ⇒ 呼叫端應回 `B4::U`）。
pub fn route_lexicographic(
  cfg : RouteConfig,
  cands : Array[ActionCandidate],
  budget_ms : Int32,
) -> Array[String] {
  let filtered = filter_candidates(cfg, cands, budget_ms)
  if filtered.length() == 0 {
    return []
  }
  let mut max_cost = 0.0
  for c in filtered {
    if c.cost_ms.to_double() > max_cost {
      max_cost = c.cost_ms.to_double()
    }
  }
  // 前緣：向量 ↔ id 對照（以 id 字典序穩定排序後再對映）
  let ids : Array[String] = []
  let vecs : Array[Array[Double]] = []
  for c in filtered {
    ids.push(c.id)
    vecs.push(candidate_vec(c, max_cost))
  }
  let front = pareto_front(vecs)
  // 前緣成員判定（精確比對向量）
  let in_front : Array[Bool] = []
  for v in vecs {
    let mut found = false
    for f in front {
      if same_vec(v, f) {
        found = true
        break
      }
    }
    in_front.push(found)
  }
  // 排序：插入排序（穩定、確定性），鍵為 (pinned_bonus + score) 遞減
  let order : Array[Int32] = []
  for i = 0; i < filtered.length(); i = i + 1 {
    order.push(i)
  }
  let key = fn(i : Int32) -> Double {
    let c = filtered[i]
    let base = route_score(cfg, c, false)
    if c.pinned {
      base + 1.0
    } else {
      base
    }
  }
  for i = 1; i < order.length(); i = i + 1 {
    let cur = order[i]
    let key_i = key(cur)
    let mut j = i - 1
    while j >= 0 && key(order[j]) < key_i {
      order[j + 1] = order[j]
      j = j - 1
    }
    order[j + 1] = cur
  }
  // 前緣優先，其次非前緣（非前緣僅在無前緣候選時才可能被選）
  let out : Array[String] = []
  for pass in [true, false] {
    for idx in order {
      if in_front[idx] == pass {
        out.push(filtered[idx].id)
      }
    }
  }
  out
}

///|
/// 向量精確相等（前緣成員判定用；值域為有限小數，可安全用 ==）。
fn same_vec(a : Array[Double], b : Array[Double]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i = 0; i < a.length(); i = i + 1 {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

///|
/// 多步計畫的證據等級（最弱環節）。
pub fn weakest_link_tier(tiers : Array[EvidenceTier]) -> EvidenceTier {
  if tiers.length() == 0 {
    return E0Narrative
  }
  let mut acc = E4FormalProof
  for t in tiers {
    acc = evidence_tier_min(acc, t)
  }
  acc
}

///|
/// Conformal 棄權閘門（接線 `r_risk3::selective_risk_bound`，規劃書 §6 第 4 道護欄）：
/// 給定歷史「信心 → 是否正確」樣本與目標分位 `target_alpha`，
/// 求最佳棄權閾值 `τ* = argmin_τ [風險(τ) + α·覆蓋損失]`。
///
/// 回傳 `(tau_star, risk, coverage)`；樣本為空時回 `None`（呼叫端應回 `B4::U`）。
pub fn conformal_threshold(
  rf : RegFile16,
  conf : Array[Double],
  losses : Array[Double],
  target_alpha : Double,
) -> (Double, Double, Double)? {
  if conf.length() == 0 || conf.length() != losses.length() {
    return None
  }
  let mut best_tau = 0.0
  let mut best_obj = 1.0e9
  let mut best_risk = 1.0
  let mut best_cov = 0.0
  // 以樣本信心值為候選閾值（不引入額外網格）
  for tau in conf {
    match selective_risk_bound(rf, conf, losses, tau, 0.1) {
      Ok(t) => {
        let (risk, coverage, _ucb) = t
        let obj = risk + target_alpha * (1.0 - coverage)
        if obj < best_obj - 1.0e-12 {
          best_obj = obj
          best_tau = tau
          best_risk = risk
          best_cov = coverage
        }
      }
      Err(_) => ()
    }
  }
  Some((best_tau, best_risk, best_cov))
}

///|
/// 棄權決策（以 `r_risk3` 的選擇性風險界限為基礎的簡化閘門）：
/// - 候選為空 ⇒ 拒答 `N`（不可判定／超預算）；
/// - 計畫最弱環節低於門檻 ⇒ 拒答 `N` 並回報缺口；
/// - 否則 `T`。
pub fn abstain_decision(
  cfg : RouteConfig,
  routed : Array[String],
  plan_tier : EvidenceTier,
) -> (BeliefState, String) {
  if routed.length() == 0 {
    return (
      NoneUnknown,
      "無候選動作：不可判定或超出預算（B₄::N）",
    )
  }
  if plan_tier.weight() + 1.0e-12 < cfg.tau_evid {
    return (
      NoneUnknown,
      "計畫證據 " +
      plan_tier.to_label() +
      " 低於門檻 " +
      fmt_fixed(cfg.tau_evid, 2) +
      "（B₄::N）",
    )
  }
  (
    TrueVerified,
    "路由 " + routed.length().to_string() + " 個候選，證據達標",
  )
}
