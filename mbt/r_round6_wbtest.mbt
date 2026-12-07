///|
test "第六輪：名詞 52–54（Heyting 代數、MV-代數、Paraconsistent 四值推理）" {
  let rf = RegFile16::new()
  let c52 = theorem_heyting_ipl(rf)
  if !c52.holds {
    fail("HEY52 失敗: " + c52.note)
  }
  let c53 = theorem_mv_algebra(rf)
  if !c53.holds {
    fail("MV53 失敗: " + c53.note)
  }
  let c54 = theorem_paraconsistent(rf)
  if !c54.holds {
    fail("PARA54 失敗: " + c54.note)
  }
  // HeytingPoset 錯誤路徑與 Gödel 蘊涵邊界
  assert_true(near(heyting_implies(rf, 0.3, 0.8).unwrap(), 1.0, 1.0e-12))
  assert_true(near(heyting_implies(rf, 0.8, 0.3).unwrap(), 0.3, 1.0e-12))
  assert_true(near(heyting_neg(rf, 0.0).unwrap(), 1.0, 1.0e-12))
  assert_true(near(heyting_neg(rf, 0.4).unwrap(), 0.0, 1.0e-12))
  match HeytingPoset::new(0, []) {
    Ok(_) => fail("n=0 應被拒絕")
    Err(_) => ()
  }
  // MV-代數與 Mundici 函子錯誤路徑
  match mundici_gamma(1.0, 0.0) {
    Ok(_) => fail("u=0 應被拒絕")
    Err(_) => ()
  }
  assert_true(near(mv_distance(rf, 0.2, 0.7).unwrap(), 0.5, 1.0e-12))
}

///|
test "第六輪：名詞 55–57（事件觸發切換、滑動模態轉變、受控 Markov 決策轉變核）" {
  let rf = RegFile16::new()
  let c55 = theorem_event_triggered(rf)
  if !c55.holds {
    fail("ETS55 失敗: " + c55.note)
  }
  let c56 = theorem_sliding_mode(rf)
  if !c56.holds {
    fail("SMC56 失敗: " + c56.note)
  }
  let c57 = theorem_mdp_kernel(rf)
  if !c57.holds {
    fail("MDP57 失敗: " + c57.note)
  }
  // 邊界錯誤路徑：不可控橫截條件 cᵀb = 0 應被拒絕
  match sliding_projector([1.0, 0.0], [0.0, 1.0]) {
    Ok(_) => fail("cᵀb = 0 應被拒絕")
    Err(_) => ()
  }
  let m1 = @rt.Mat::identity(1)
  match event_trigger_threshold_max(m1, m1, m1, -1.0) {
    Ok(_) => fail("λ_min ≤ 0 應被拒絕")
    Err(_) => ()
  }
}

///|
test "第六輪：名詞 58–60（有條件交叉熵、有條件最小熵、序列條件熵率）" {
  let rf = RegFile16::new()
  let c58 = theorem_cond_cross_entropy(rf)
  if !c58.holds {
    fail("CCE58 失敗: " + c58.note)
  }
  let c59 = theorem_cond_min_entropy(rf)
  if !c59.holds {
    fail("CME59 失敗: " + c59.note)
  }
  let c60 = theorem_seq_entropy_rate(rf)
  if !c60.holds {
    fail("SER60 失敗: " + c60.note)
  }
  // 獨立二元對稱馬可夫鏈 P = [[0.5, 0.5], [0.5, 0.5]] 熵率 = 1.0 bit
  let p_sym = @rt.Mat::new(2, 2, [0.5, 0.5, 0.5, 0.5]).unwrap()
  let (rate, stat_dist) = markov_entropy_rate(rf, p_sym).unwrap()
  let h_stat = @rt.shannon_entropy(stat_dist)
  assert_true(near(rate, 1.0, 1.0e-9))
  assert_true(near(h_stat, 1.0, 1.0e-9))
}

///|
test "第六輪：名詞 61–63（Post 對應問題、LRA 與非線性擴展邊界、非線性 Lyapunov 判定邊界）" {
  let rf = RegFile16::new()
  let c61 = theorem_pcp(rf)
  if !c61.holds {
    fail("PCP61 失敗: " + c61.note)
  }
  let c62 = theorem_lra_nonlinear_boundary(rf)
  if !c62.holds {
    fail("LRA62 失敗: " + c62.note)
  }
  let c63 = theorem_nonlinear_lyap_boundary(rf)
  if !c63.holds {
    fail("LYB63 失敗: " + c63.note)
  }
  // 前綴相容性直接測試
  assert_true(pcp_prefix_compatible("ab", "aba"))
  assert_false(pcp_prefix_compatible("ab", "ac"))
}

///|
test "第六輪：名詞 64–66（有效前沿與弱帕累托集、機會約束可行域、遞迴可行域）" {
  let rf = RegFile16::new()
  let c64 = theorem_efficient_weak_pareto(rf)
  if !c64.holds {
    fail("EWP64 失敗: " + c64.note)
  }
  let c65 = theorem_chance_constrained(rf)
  if !c65.holds {
    fail("CCF65 失敗: " + c65.note)
  }
  let c66 = theorem_recursive_feasibility(rf)
  if !c66.holds {
    fail("REC66 失敗: " + c66.note)
  }
  // Cantelli 安全係數：α = 0.2 ⇒ √(0.8 / 0.2) = 2.0
  let k_dr = cantelli_safety_factor(rf, 0.2).unwrap()
  assert_true(near(k_dr, 2.0, 1.0e-12))
  match cantelli_safety_factor(rf, 1.2) {
    Ok(_) => fail("α ≥ 1 應被精煉守衛拒絕")
    Err(_) => ()
  }
}

///|
test "第六輪：名詞 67–68（f-互資訊與泛化互資訊、定向互資訊）與全專案 295 條套件對帳" {
  let rf = RegFile16::new()
  let c67 = theorem_f_mutual_info(rf)
  if !c67.holds {
    fail("FMI67 失敗: " + c67.note)
  }
  let c68 = theorem_directed_info(rf)
  if !c68.holds {
    fail("DMI68 失敗: " + c68.note)
  }
  // 驗證 f(1) = 0 對全部 5 種 Csiszár 生成元皆成立
  assert_true(near(f_generator_eval(FKL, 1.0), 0.0, 1.0e-15))
  assert_true(near(f_generator_eval(FTotalVar, 1.0), 0.0, 1.0e-15))
  assert_true(near(f_generator_eval(FChiSquare, 1.0), 0.0, 1.0e-15))
  assert_true(near(f_generator_eval(FHellinger2, 1.0), 0.0, 1.0e-15))
  assert_true(near(f_generator_eval(FJensenShannon, 1.0), 0.0, 1.0e-15))
  // 驗證第 6 輪全 17 條定理與全專案 295/295 套件（第十二輪 13 條 + 第十三輪 16 條）、155 個需求表、report6 渲染
  let ext6 = extension_theorems6(rf)
  assert_eq(ext6.length(), 17)
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  // Phase 0：總數 295；未綁定 proof ⇒ 279 通過（16 條 E4 契約待綁定）
  assert_eq(total, 360)
  assert_eq(pass, 360 - 16)
  assert_eq(requirements().length(), 155)
  let rep6 = render_report6()
  assert_true(rep6.contains("HEY52"))
  assert_true(rep6.contains("DMI68"))
  assert_true(rep6.contains("151 / 151"))
}
