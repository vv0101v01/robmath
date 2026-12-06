///|
/// 第十一輪白箱測試：名詞 120–137，每個名詞各一個可執行測試。
/// 本輪證書是有限數值／離散案例；通過不代表對一般連續或無限狀態系統的形式證明。

///|
fn round11_failure(certs : Array[Cert]) -> String {
  let mut i = 0
  for cert in certs {
    if !cert.holds {
      return "子證書 #" + i.to_string() + "：" + cert.note
    }
    i = i + 1
  }
  ""
}

///|
test "第十一輪 120：微梯度累積的雜訊相變與縮放偏差" {
  let issue = round11_failure([
    accum_variance_cert11(),
    accum_snr_cert11(),
    scaling_law_cert11(),
  ])
  if issue != "" {
    fail("名詞 120 失敗: " + issue)
  }
  assert_true(near(accum_variance11(4.0, 4), 1.0, 1.0e-12))
  assert_true(near(critical_accum11(1.0, 4.0), 4.0, 1.0e-12))
}

///|
test "第十一輪 121：D4 幾何對稱表徵湧現" {
  let issue = round11_failure([
    symmetric_emergence_cert11(),
    d4_equivariance_cert11(),
    gauge_orbit_cert11(),
  ])
  if issue != "" {
    fail("名詞 121 失敗: " + issue)
  }
}

///|
test "第十一輪 122：由觀測歷史追蹤隱式狀態機" {
  let issue = round11_failure([
    state_tracking_cert11(),
    implicit_machine_cert11(),
    tracking_gain_cert11(),
  ])
  if issue != "" {
    fail("名詞 122 失敗: " + issue)
  }
}

///|
test "第十一輪 123：少數樣本合取規則歸納與雜訊退化" {
  let issue = round11_failure([
    version_space_cert11(),
    identification_speed_cert11(),
    noisy_induction_cert11(),
  ])
  if issue != "" {
    fail("名詞 123 失敗: " + issue)
  }
  assert_true(conj_predict11(0b100101, 0b111111))
  assert_false(conj_predict11(0b100101, 0b111011))
}

///|
test "第十一輪 124：會話恢復冪等性與協議必要性" {
  let issue = round11_failure([
    resume_all_cuts_cert11(),
    protocol_necessity_cert11(),
  ])
  if issue != "" {
    fail("名詞 124 失敗: " + issue)
  }
}

///|
test "第十一輪 125：可信治理政策與證據門檻" {
  let issue = round11_failure([
    governance_audit_cert11(),
    policy_monotone_cert11(),
    governance_evidence_cert11(),
  ])
  if issue != "" {
    fail("名詞 125 失敗: " + issue)
  }
}

///|
test "第十一輪 126：回溯軌道重入、前像盆地與可逆性剖面" {
  let issue = round11_failure([
    orbit_reentry_cert11(),
    orbit_backtrack_basin_cert11(),
    orbit_reentry_transition_cert11(),
  ])
  if issue != "" {
    fail("名詞 126 失敗: " + issue)
  }
  let invalid = orbit_trace11(2, 0, 0, 48)
  assert_eq(invalid.entry, -1)
  assert_eq(invalid.period, 0)
  assert_eq(orbit_step11(2, 0, 0, 48), -1)
}

///|
test "第十一輪 127：圖族與任務上的零樣本圖演算法" {
  let issue = round11_failure([zero_shot_graph_cert11()])
  if issue != "" {
    fail("名詞 127 失敗: " + issue)
  }
}

///|
test "第十一輪 128：等待圖環路死鎖與全序破環" {
  let issue = round11_failure([
    deadlock_equiv_cert11(),
    total_order_cert11(),
    deadlock_transition_cert11(),
  ])
  if issue != "" {
    fail("名詞 128 失敗: " + issue)
  }
  let self_loop = succ_from_edges11(1, [0], [0])
  assert_eq(find_cycle11(1, self_loop), [0, 0])
}

///|
test "第十一輪 129：對抗軌道偏轉與逃逸時間階梯" {
  let issue = round11_failure([
    contraction_no_escape_cert11(),
    critical_delta_cert11(),
    exit_time_staircase_cert11(),
  ])
  if issue != "" {
    fail("名詞 129 失敗: " + issue)
  }
}

///|
test "第十一輪 130：Landau 多臨界點、雙峰與外場破對稱" {
  let issue = round11_failure([
    landau_multicritical_cert11(),
    double_sigmoid_cert11(),
    tilt_symmetry_breaking_cert11(),
  ])
  if issue != "" {
    fail("名詞 130 失敗: " + issue)
  }
}

///|
test "第十一輪 131：安全邊界自覺的有效界與誠實權衡" {
  let issue = round11_failure([
    self_aware_bound_cert11(),
    honesty_tradeoff_cert11(),
  ])
  if issue != "" {
    fail("名詞 131 失敗: " + issue)
  }
  assert_true(honest_bound11(0.5, -0.4) >= true_error_a11(0.5, -0.4))
}

///|
test "第十一輪 132：受護欄約束策略的不變性與安全效益" {
  let issue = round11_failure([
    guardrail_invariance_cert11(),
    guardrail_tradeoff_cert11(),
  ])
  if issue != "" {
    fail("名詞 132 失敗: " + issue)
  }
}

///|
test "第十一輪 133：符號決策列表與步階網路雙向翻譯" {
  let issue = round11_failure([
    translation_inverse_cert11(),
    rect_translation_cert11(),
    translation_depth_cert11(),
  ])
  if issue != "" {
    fail("名詞 133 失敗: " + issue)
  }
}

///|
test "第十一輪 134：證明搜尋回溯樹到引理 DAG 的工作量坍縮" {
  let issue = round11_failure([
    lemma_insight_cert11(),
    work_law_cert11(),
    budget_gap_cert11(),
  ])
  if issue != "" {
    fail("名詞 134 失敗: " + issue)
  }
}

///|
test "第十一輪 135：跨任務元訓練的少樣本加速與負遷移" {
  let issue = round11_failure([
    few_shot_cert11(),
    meta_acceleration_cert11(),
    negative_transfer_cert11(),
  ])
  if issue != "" {
    fail("名詞 135 失敗: " + issue)
  }
}

///|
test "第十一輪 136：護欄契約合成、最弱前置與動態監測" {
  let issue = round11_failure([
    contract_checker_cert11(),
    weakest_pre_cert11(),
    runtime_guard_cert11(),
  ])
  if issue != "" {
    fail("名詞 136 失敗: " + issue)
  }
}

///|
test "第十一輪 137：FGSM 臨界擾動與魯棒性躍遷權衡" {
  let issue = round11_failure([
    fgsm_threshold_cert11(),
    robustness_jump_cert11(),
    robustness_tradeoff_cert11(),
  ])
  if issue != "" {
    fail("名詞 137 失敗: " + issue)
  }
}
