///|
/// 第十一輪案例（名詞 120–137，各一則代表見證）。
/// 一個 term 對應一列；完整子證書由 `r_round11_wbtest.mbt` 逐條驗證。
pub fn round11_examples(rf : RegFile16) -> Array[(String, Cert)] {
  let _ = rf
  [
    ("R120 微梯度累積", accum_snr_cert11()),
    ("R121 對稱表徵", symmetric_emergence_cert11()),
    ("R122 隱式狀態機", state_tracking_cert11()),
    ("R123 少樣本歸納", version_space_cert11()),
    ("R124 會話恢復", resume_all_cuts_cert11()),
    ("R125 可信治理", governance_audit_cert11()),
    ("R126 軌道重入", orbit_reentry_cert11()),
    ("R127 零樣本圖算法", zero_shot_graph_cert11()),
    ("R128 死鎖相變", deadlock_transition_cert11()),
    ("R129 對抗偏轉", exit_time_staircase_cert11()),
    ("R130 多臨界點", landau_multicritical_cert11()),
    ("R131 安全自覺", self_aware_bound_cert11()),
    ("R132 護欄智能體", guardrail_tradeoff_cert11()),
    ("R133 符號神經翻譯", translation_depth_cert11()),
    ("R134 證明搜尋頓悟", lemma_insight_cert11()),
    ("R135 少樣本元訓練", few_shot_cert11()),
    ("R136 契約驗證器", contract_checker_cert11()),
    ("R137 對抗魯棒性", robustness_jump_cert11()),
  ]
}
