///|
/// 第十六輪白箱測試：名詞 138–151，每個名詞各一個可執行測試。
/// 本輪證書是有限數值／離散案例；通過不代表對一般連續或無限狀態系統的形式證明。

///|
fn round16_failure(certs : Array[Cert]) -> String {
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
test "第十六輪 138：權重空間擴散—平流—反應方程" {
  let issue = round16_failure([
    wadr_positivity_cert16(),
    wadr_balance_cert16(),
    wadr_circulant_cert16(),
    wadr_split_order_cert16(),
  ])
  if issue != "" {
    fail("名詞 138 失敗: " + issue)
  }
}

///|
test "第十六輪 139：熵正則最優傳輸與 Sinkhorn" {
  let issue = round16_failure([
    w2_quantile_cert16(),
    w2_geodesic_cert16(),
    jko_contraction_cert16(),
    sinkhorn_entropic_cert16(),
  ])
  if issue != "" {
    fail("名詞 139 失敗: " + issue)
  }
}

///|
test "第十六輪 140：因果核與記憶濾波" {
  let issue = round16_failure([
    ck_young_cert16(),
    ck_iir_equiv_cert16(),
    ck_scan_assoc_cert16(),
  ])
  if issue != "" {
    fail("名詞 140 失敗: " + issue)
  }
  assert_true(near(ck16_l1([0.5, 0.25, 0.125]), 0.875, 1.0e-15))
}

///|
test "第十六輪 141：動態層黏合" {
  let issue = round16_failure([
    sheaf_glue_cert16(),
    sheaf_cocycle_cert16(),
    evo_glue_cert16(),
  ])
  if issue != "" {
    fail("名詞 141 失敗: " + issue)
  }
}

///|
test "第十六輪 142：鞅與因果 OT 計劃" {
  let issue = round16_failure([
    mart_quadratic_variation_cert16(),
    doob_decompose_cert16(),
    proj_check_cert16(),
    mart_cost_cert16(),
  ])
  if issue != "" {
    fail("名詞 142 失敗: " + issue)
  }
}

///|
test "第十六輪 143：動態圖拉普拉斯" {
  let issue = round16_failure([
    lap_energy_cert16(),
    lap_spectral_flow_cert16(),
    lap_switching_cert16(),
  ])
  if issue != "" {
    fail("名詞 143 失敗: " + issue)
  }
}

///|
test "第十六輪 144：解析度不變算子" {
  let issue = round16_failure([
    res_semigroup_cert16(),
    res_resample_order_cert16(),
    res_norm_invariant_cert16(),
  ])
  if issue != "" {
    fail("名詞 144 失敗: " + issue)
  }
}

///|
test "第十六輪 145：連續時間圖與權重流" {
  let issue = round16_failure([
    ctg_conservation_cert16(),
    ctg_modal_cert16(),
    ctg_uniformization_cert16(),
  ])
  if issue != "" {
    fail("名詞 145 失敗: " + issue)
  }
}

///|
test "第十六輪 146：時空分離與可分解算子" {
  let issue = round16_failure([
    stsep_commute_cert16(),
    stsep_energy_cert16(),
    stsep_uncertainty_cert16(),
    stsep_cost_cert16(),
  ])
  if issue != "" {
    fail("名詞 146 失敗: " + issue)
  }
}

///|
test "第十六輪 147：事件與尖峰驅動計算" {
  let issue = round16_failure([
    spike_order_cert16(),
    spike_iir_cert16(),
    spike_scale_cert16(),
    spike_underflow_cert16(),
  ])
  if issue != "" {
    fail("名詞 147 失敗: " + issue)
  }
}

///|
test "第十六輪 148：流匹配與整流流迭代採樣" {
  let issue = round16_failure([
    rf_straight_cert16(),
    rf_pathlen_cert16(),
    rf_reflow_cert16(),
  ])
  if issue != "" {
    fail("名詞 148 失敗: " + issue)
  }
  let mid = rf16_interp([0.0, 0.0], [2.0, 4.0], 0.5)
  assert_true(near(mid[0], 1.0, 1.0e-15))
  assert_true(near(mid[1], 2.0, 1.0e-15))
}

///|
test "第十六輪 149：多尺度均質化與慢快分離" {
  let issue = round16_failure([
    homo_harmonic_cert16(),
    homo_averaging_cert16(),
    homo_microstep_cert16(),
  ])
  if issue != "" {
    fail("名詞 149 失敗: " + issue)
  }
  let eff = homo16_effective([1.0, 4.0]).unwrap()
  assert_true(near(eff, 1.6, 1.0e-12))
}

///|
test "第十六輪 150：得分式擴散與機率流" {
  let issue = round16_failure([
    score_tweedie_cert16(),
    score_fpe_cert16(),
    score_sampler_cert16(),
  ])
  if issue != "" {
    fail("名詞 150 失敗: " + issue)
  }
  let sc = score16_make(0.3, 0.8, 1.3).unwrap()
  assert_true(near(score16_alpha(sc, 0.0), 1.0, 1.0e-15))
  // 機率流漂移在 t=0 應等於 −½β(x + 得分)，且與閉式一致
  let drift = score16_drift(sc, 0.4, 0.0)
  let closed = -0.5 * 1.3 * (0.4 + score16_score(sc, 0.4, 0.0))
  assert_true(near(drift, closed, 1.0e-15))
  assert_true(near(score16_var(sc, 0.0), 0.64, 1.0e-15))
  assert_true(near(score16_mean(sc, 0.0), 0.3, 1.0e-15))
}

///|
test "第十六輪 151：隨機熱力學漲落定理" {
  let issue = round16_failure([
    ft_jarzynski_cert16(),
    ft_crooks_cert16(),
    ft_dissipation_cert16(),
  ])
  if issue != "" {
    fail("名詞 151 失敗: " + issue)
  }
  let ft = ft16_make(1.0, 1.0, 1.0, 1.0).unwrap()
  assert_true(near(ft16_free_energy(ft), -0.5, 1.0e-15))
  assert_true(ft16_dissipation(ft) > 0.0)
}

///|
test "第十六輪案例數與套件統計（274 條）" {
  let rf = RegFile16::new()
  let ex = round16_examples(rf)
  assert_eq(ex.length(), 14)
  for item in ex {
    assert_true(item.1.holds)
  }
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  assert_eq(total, 274)
  assert_eq(pass, total - 16)
}

///|
test "第十六輪 工具鏈：多功效計時器自檢" {
  let c = timer_cert16()
  if !c.holds {
    fail("計時器自檢失敗: " + c.note)
  }
  // 虛擬時鐘完全確定：同樣操作必得同樣讀數
  let t = timer16_virtual()
  timer16_reset(t)
  timer16_start(t)
  timer16_advance(t, 42UL)
  timer16_stop(t)
  assert_eq(timer16_elapsed_ns(t), 42_000_000UL)
  assert_eq(timer16_stat(t, "none").count, 0)
}
