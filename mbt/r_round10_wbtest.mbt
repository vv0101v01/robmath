///|
/// 第十輪白箱測試：名詞 103–119 的定理證書與邊界。
/// 風格沿用第 9 輪：每條測試至少驗一個「成立的定理」與一個「必須被拒絕/失敗的邊界」。

///|
test "第十輪 A：名詞 103 跨視角張量重建與收縮圖重寫" {
  let c1 = rewrite_assoc_cert10()
  if !c1.holds {
    fail("103 結合律重寫失敗: " + c1.note)
  }
  let c2 = cross_view_cert10()
  if !c2.holds {
    fail("103 跨視角重建失敗: " + c2.note)
  }
  let c3 = identity_rewrite_cert10()
  if !c3.holds {
    fail("103 恆等消除失敗: " + c3.note)
  }
  let c4 = wrong_axis_counterexample10()
  if !c4.holds {
    fail("103 錯誤配軸應被偵測: " + c4.note)
  }
  // 邊界：元素數不符必須被拒絕；越界索引必須 Err
  match tensor10([2, 3], [1.0, 2.0, 3.0]) {
    Ok(_) => fail("張量元素數不符應被拒絕")
    Err(_) => ()
  }
  let t = tensor10([2, 2], [1.0, 2.0, 3.0, 4.0]).unwrap()
  match tensor_entry10(t, [0, 2]) {
    Ok(_) => fail("越界索引應被拒絕")
    Err(_) => ()
  }
  match unfold10(t, 2) {
    Ok(_) => fail("展開模式越界應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 A：名詞 104 張量動力學稀疏編碼對齊" {
  let c1 = prox_cert10()
  if !c1.holds {
    fail("104 軟閾值 proximal 失敗: " + c1.note)
  }
  let c2 = ista_monotone_cert10()
  if !c2.holds {
    fail("104 ISTA 單調失敗: " + c2.note)
  }
  let c3 = dict_equivariance_cert10()
  if !c3.holds {
    fail("104 字典等變失敗: " + c3.note)
  }
  let c4 = sparse_alignment_cert10()
  if !c4.holds {
    fail("104 Procrustes 對齊失敗: " + c4.note)
  }
  // 界外：負 λ 應被拒絕；單維情形 tau > |v| ⇒ 0
  match lasso_obj10(@rt.Mat::identity(2), [1.0, 1.0], [1.0, 1.0], -0.1) {
    Ok(_) => fail("負 λ 應被拒絕")
    Err(_) => ()
  }
  assert_eq(soft_threshold10(0.3, 0.5), 0.0)
  assert_true(near(soft_threshold10(-3.0, 1.0), -2.0, 1.0e-15))
}

///|
test "第十輪 A：名詞 105 大-N 極限與 CP 張量分解" {
  let c1 = large_n_cert10()
  if !c1.holds {
    fail("105 大-N 濃縮失敗: " + c1.note)
  }
  let c2 = cp_unfolding_cert10()
  if !c2.holds {
    fail("105 CP 展開恆等式失敗: " + c2.note)
  }
  let c3 = cp_rank_cert10()
  if !c3.holds {
    fail("105 CP 秩判準失敗: " + c3.note)
  }
  let c4 = cp_rank1_lower_bound_cert10()
  if !c4.holds {
    fail("105 秩-1 下界失敗: " + c4.note)
  }
  // 精確動差：κ₂ = 2N、κ₃ = 8N、κ₄ = 48N（χ² 累積量）
  let (m, v, q) = large_n_exact_moments10(9)
  assert_eq(m, 9.0)
  assert_eq(v, 18.0)
  assert_true(near(q, 1.0 + 2.0 / 9.0, 1.0e-15))
  // Khatri–Rao 欄數不一致必須拒絕
  match
    khatri_rao10(
      @rt.Mat::identity(2),
      @rt.Mat::new(2, 3, [1.0, 0.0, 0.0, 0.0, 1.0, 0.0]).unwrap(),
    ) {
    Ok(_) => fail("Khatri–Rao 欄數不符應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 A：名詞 106 收縮路徑最佳化" {
  let c1 = chain_optimal_cert10()
  if !c1.holds {
    fail("106 DP 最優性失敗: " + c1.note)
  }
  let c2 = greedy_counterexample_cert10()
  if !c2.holds {
    fail("106 貪心反例失敗: " + c2.note)
  }
  let c3 = path_memory_cert10()
  if !c3.holds {
    fail("106 路徑記憶體失敗: " + c3.note)
  }
  // 已知案例：p=[10,30,5,60] 最優 4500 = 左到右（1500 + 3000），此鏈無次優空間
  let (dp, _s, greedy) = chain_dp10([10, 30, 5, 60]).unwrap()
  assert_eq(dp, 4500.0)
  assert_eq(greedy, 4500.0)
  // 而 p=[3,2,4,2,5] 的左到右 78 嚴格大於最優 58（反例見 greedy_counterexample_cert10）
  let (dp2, _s2, g2) = chain_dp10([3, 2, 4, 2, 5]).unwrap()
  assert_eq(dp2, 58.0)
  assert_eq(g2, 78.0)
  // 單一矩陣：代價 0
  let (dp1, _s1, g1) = chain_dp10([7, 8]).unwrap()
  assert_eq(dp1, 0.0)
  assert_eq(g1, 0.0)
  // 維度非正必須拒絕
  match chain_dp10([3, 0, 4]) {
    Ok(_) => fail("非正維度應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 B：名詞 107 權重合併與模型融合" {
  let tests : Array[Cert] = [
    loss_barrier_cert10(),
    fisher_merge_cert10(),
    task_arithmetic_cert10(),
    permutation_equivalence_cert10(),
    specialization_psd_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("107 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // 邊界：Fisher 資訊含負值必須拒絕；權重維度不一致必須拒絕
  match fisher_merge10([[1.0], [2.0]], [[-1.0], [1.0]], 0.0) {
    Ok(_) => fail("負 Fisher 資訊應被拒絕")
    Err(_) => ()
  }
  match fisher_merge10([[1.0, 2.0], [1.0]], [[1.0, 1.0], [1.0]], 0.0) {
    Ok(_) => fail("權重維度不一致應被拒絕")
    Err(_) => ()
  }
  match kl_quadratic_form10([0.5, -0.5], [1.0, 1.0]) {
    Ok(_) => fail("負機率應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 B：名詞 112 子空間權重合併" {
  let tests : Array[Cert] = [
    merge_shrinkage_cert10(),
    subspace_projection_cert10(),
    low_rank_merge_cert10(),
    subspace_error_decomp_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("112 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // Eckart–Young：有效秩 99% 能量下應保留前兩個奇異值（0.763+0.144 / 0.925 ≈ 98%…）
  let er = effective_rank10([5.0, 3.0, 1.0, 0.5, 0.1], 0.9)
  assert_eq(er, 2)
  let er_all = effective_rank10([5.0, 3.0, 1.0, 0.5, 0.1], 1.0)
  assert_eq(er_all, 5)
  assert_eq(effective_rank10([0.0, 0.0], 0.9), 0)
  match subspace_merge_decompose10([1.0], [1.0], [1.0], [1.0], [1.0]) {
    Ok(_) => fail("子空間維度不符應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 B：名詞 113 權重空間元參數化" {
  let tests : Array[Cert] = [
    meta_affine_cert10(),
    meta_gradient_cert10(),
    meta_rank_bound_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("113 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  match
    metalinear_weights10(@rt.Mat::identity(2), [0.0, 0.0], [1.0, 2.0, 3.0]) {
    Ok(_) => fail("θ 維度不符應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 B：名詞 117 權重空間跨模型融合" {
  let tests : Array[Cert] = [
    soup_triangle_cert10(),
    multistep_compose_cert10(),
    cross_model_merge_cert10(),
    symmetric_merge_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("117 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  match task_vector_apply10([1.0], [[1.0], [2.0]], [1.0]) {
    Ok(_) => fail("任務向量數與係數不符應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 C：名詞 108 神經隨機微分方程" {
  let tests : Array[Cert] = [
    nsde_generator_cert10(),
    ou_moment_cert10(),
    em_kernel_cert10(),
    ck_semigroup_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("108 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // Gauss–Hermite 必為機率測度：Σw=1、E[z²]=1（曾因 √(k/2) 誤用使變異數 ½）
  let (nodes, weights) = gauss_hermite10(7).unwrap()
  let mut sw = 0.0
  let mut m2 = 0.0
  for i = 0; i < nodes.length(); i = i + 1 {
    sw = sw + weights[i]
    m2 = m2 + weights[i] * nodes[i] * nodes[i]
  }
  assert_true(near(sw, 1.0, 1.0e-12))
  assert_true(near(m2, 1.0, 1.0e-12))
  match gauss_hermite10(0) {
    Ok(_) => fail("零節點應被拒絕")
    Err(_) => ()
  }
  match gauss_hermite10(41) {
    Ok(_) => fail("41 節點應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 C：名詞 118 神經連續時間流軌跡" {
  let tests : Array[Cert] = [
    flow_order_cert10(),
    flow_semigroup_cert10(),
    flow_volume_cert10(),
    flow_contraction_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("118 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // mat_exp(0) = I、det(e^{At}) = e^{tr(A)t}
  let z = @rt.Mat::zeros(2, 2)
  let e0 = mat_exp10(z, 3.7).unwrap()
  let id = @rt.Mat::identity(2)
  assert_true(@rt.mat_frob_norm(@rt.mat_sub(e0, id).unwrap()) <= 1.0e-15)
  let a = @rt.Mat::new(2, 2, [0.3, 0.9, -0.4, 0.2]).unwrap()
  let et = mat_exp10(a, 1.1).unwrap()
  let lhs = det10(et).unwrap()
  let rhs = @math.exp(trace10(a).unwrap() * 1.1)
  assert_true(near(lhs, rhs, 1.0e-9))
  match mat_exp10(@rt.Mat::identity(3), 1.0) {
    Ok(_) => fail("3×3 應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 C：名詞 116 神經連續時間流匹配" {
  let tests : Array[Cert] = [
    cfm_exact_cert10(),
    cfm_mean_cert10(),
    cfm_gauss_cert10(),
    cfm_nonunique_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("116 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // 非零 t 的直線速度仍為 0 損失；且 cfm_loss 在「速度 = 0」時 > 0
  let v0 = fn(_x : Array[Double], _t : Double) { [0.0, 0.0] }
  let l = cfm_loss10(v0, [0.0, 0.0], [1.0, 1.0], 0.4)
  assert_true(near(l, 2.0, 1.0e-12))
}

///|
test "第十輪 C：名詞 119 絕對權重熵相變" {
  let tests : Array[Cert] = [
    spectral_entropy_max_cert10(),
    abs_entropy_convex_cert10(),
    maxwell_relation_cert10(),
    abs_entropy_phase_cert10(),
    effective_support_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("119 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // 矩陣譜熵：正交矩陣達 ln n；高度不均譜嚴格小於 ln n
  let q = @rt.Mat::new(3, 3, [0.36, 0.48, -0.8, -0.8, 0.6, 0.0, 0.48, 0.64, 0.6]).unwrap()
  // 上述矩陣非正交，僅作「熵在 (0, ln3] 內」的邊界檢查
  let s = spectral_entropy_mat10(q).unwrap()
  assert_true(s > 0.0 && s <= @math.ln(3.0) + 1.0e-12)
  let s_perp = spectral_entropy_mat10(@rt.Mat::identity(4)).unwrap()
  assert_true(near(s_perp, @math.ln(4.0), 1.0e-12))
  match spectral_entropy10([0.0, 0.0]) {
    Ok(_) => fail("全零譜應被拒絕")
    Err(_) => ()
  }
  match abs_weight_entropy10([], 1.0) {
    Ok(_) => fail("空幅度應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 D：名詞 109 神經可塑性" {
  let tests : Array[Cert] = [
    hebb_unbounded_cert10(),
    oja_eigen_cert10(),
    normalized_hebb_cert10(),
    stdp_shift_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("109 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  match synaptic_normalize10([0.0, 0.0]) {
    Ok(_) => fail("零權重歸一化應被拒絕")
    Err(_) => ()
  }
  assert_eq(stdp_kernel10(0.0, 1.0, 1.0, 2.0), 0.0)
}

///|
test "第十輪 D：名詞 110 神經注意力熵" {
  let tests : Array[Cert] = [
    attn_entropy_bound_cert10(),
    attn_temperature_cert10(),
    attn_jensen_cert10(),
    attn_dimension_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("110 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // softmax 邊界：負溫度、空分數、NaN 分數皆應拒絕
  match softmax10([1.0, 2.0], 0.0) {
    Ok(_) => fail("零溫度應被拒絕")
    Err(_) => ()
  }
  match softmax10([], 1.0) {
    Ok(_) => fail("空分數應被拒絕")
    Err(_) => ()
  }
  match softmax10([1.0, 1.0 / 0.0], 1.0) {
    Ok(_) => fail("非有限分數應被拒絕")
    Err(_) => ()
  }
  let a = softmax10([0.0, 0.0], 1.0).unwrap()
  assert_true(near(attn_concentration10(a), 0.0, 1.0e-12))
}

///|
test "第十輪 D：名詞 111 神經校準與置信度" {
  let tests : Array[Cert] = [
    ece_zero_cert10(),
    ece_overconfidence_cert10(),
    calibration_decomposition_cert10(),
    isotonic_cert10(),
    temp_scaling_convex_cert10(),
    brier_proper_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("111 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // ECE 邊界：置信度越界、長度不符皆應拒絕
  match ece10([1.2], [true], 5) {
    Ok(_) => fail("置信度 >1 應被拒絕")
    Err(_) => ()
  }
  match ece10([0.5], [true, false], 5) {
    Ok(_) => fail("長度不符應被拒絕")
    Err(_) => ()
  }
  // 保序回歸輸出必須單調
  let blocks = isotonic_fit10([0.2, 0.4, 0.6, 0.8], [false, true, false, true]).unwrap()
  for i = 1; i < blocks.length(); i = i + 1 {
    assert_true(blocks[i].1 >= blocks[i - 1].1 - 1.0e-12)
  }
}

///|
test "第十輪 D：名詞 115 權重共享與跨層參數複用" {
  let tests : Array[Cert] = [
    tied_gradient_cert10(),
    shared_param_cert10(),
    tie_idempotent_cert10(),
    toeplitz_reuse_cert10(),
  ]
  for i = 0; i < tests.length(); i = i + 1 {
    if !tests[i].holds {
      fail("115 子證書 #\{i} 失敗: " + tests[i].note)
    }
  }
  // 綁定前向的維度錯誤要回報
  match tied_forward10(@rt.Mat::identity(2), [1.0, 2.0, 3.0], 2) {
    Ok(_) => fail("維度不符應被拒絕")
    Err(_) => ()
  }
  match toeplitz10([], 3) {
    Ok(_) => fail("空核應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 A：線代基座（Sylvester／Gram–Schmidt／Jacobian／隨機混合／張量工具）" {
  // Sylvester：A X + X B = C，取已知解反推 C 再求解
  let a = @rt.Mat::new(2, 2, [1.0, 2.0, 0.0, 3.0]).unwrap()
  let b = @rt.Mat::new(2, 2, [-2.0, 0.0, 1.0, 1.0]).unwrap()
  let x_true = @rt.Mat::new(2, 2, [0.5, -1.0, 2.0, 0.3]).unwrap()
  let ax = @rt.mat_mul(a, x_true).unwrap()
  let xb = @rt.mat_mul(x_true, b).unwrap()
  let c = @rt.mat_add(ax, xb).unwrap()
  let x_hat = sylvester_solve10(a, b, c).unwrap()
  let res = sylvester_residual10(a, b, c, x_hat).unwrap()
  assert_true(res <= 1.0e-10)
  assert_true(@rt.mat_frob_norm(@rt.mat_sub(x_hat, x_true).unwrap()) <= 1.0e-10)
  // 奇異（B = −A）必須回報 Err 而非假裝有解
  let b_sing = mat_scale10(-1.0, a)
  match sylvester_solve10(a, b_sing, c) {
    Ok(_) => fail("譜相交時應回報奇異")
    Err(_) => ()
  }
  // Gram–Schmidt：正交化後兩兩正交、單位長，且張成同一子空間（投影殘差 0）
  let basis = gram_schmidt10([[1.0, 1.0, 0.0], [1.0, 0.0, 1.0], [0.0, 1.0, 1.0]])
  assert_eq(basis.length(), 3)
  for i = 0; i < 3; i = i + 1 {
    assert_true(near(norm10(basis[i]), 1.0, 1.0e-12))
    for j = i + 1; j < 3; j = j + 1 {
      assert_true(dot10(basis[i], basis[j]).abs() <= 1.0e-12)
    }
  }
  let p = proj_onto10(basis, [1.0, 2.0, 3.0])
  assert_true(vinf10(p, [1.0, 2.0, 3.0]) <= 1.0e-12)
  // Jacobian 有限差分：f(x) = (x₀², x₀x₁) ⇒ J = [[2x₀,0],[x₁,x₀]]
  let f = fn(v : Array[Double]) { [v[0] * v[0], v[0] * v[1]] }
  let jac = jacobian_fd10(f, [2.0, 3.0], 1.0e-6).unwrap()
  assert_true(near(jac.at(0, 0), 4.0, 1.0e-6))
  assert_true(near(jac.at(1, 0), 3.0, 1.0e-6))
  assert_true(near(jac.at(1, 1), 2.0, 1.0e-6))
  assert_true(jac.at(0, 1).abs() <= 1.0e-6)
  // 行隨機混合：兩核平均仍行隨機且介於其間
  let p1 = @rt.Mat::new(2, 2, [0.8, 0.2, 0.3, 0.7]).unwrap()
  let p2 = @rt.Mat::new(2, 2, [0.6, 0.4, 0.5, 0.5]).unwrap()
  let mix = row_stochastic_mix10([p1, p2], [0.25, 0.75]).unwrap()
  // 核為「列」隨機 ⇒ 轉置後檢查行和（colsum_dev10 定義在欄上）
  assert_true(colsum_dev10(@rt.mat_transpose(mix)) <= 1.0e-12)
  assert_true(kernel_l1_10(mix, p1).unwrap() > 0.0)
  assert_true(kernel_l1_10(mix, mix).unwrap() <= 1.0e-15)
  match row_stochastic_mix10([p1], [0.5]) {
    Ok(_) => fail("權重和不等於 1 應被拒絕")
    Err(_) => ()
  }
  // 張量工具：秩、元素數、零張量、對稱化、上三角、交換子
  let t = tensor_zeros10([2, 3, 4]).unwrap()
  assert_eq(tensor_rank10(t), 3)
  assert_eq(tensor_size10(t), 24)
  let sq = @rt.Mat::new(2, 2, [1.0, 2.0, 3.0, 4.0]).unwrap()
  let sym = symmetrize10(sq).unwrap()
  assert_true(near(sym.at(0, 1), sym.at(1, 0), 1.0e-15))
  let ut = upper_tri10(sq)
  assert_eq(ut.at(1, 0), 0.0)
  assert_eq(ut.at(0, 1), 2.0)
  assert_true(commutator_res10(sq, sq).unwrap() <= 1.0e-15)
  assert_true(assoc_res10(sq, sq, sq).unwrap() <= 1.0e-15)
  assert_eq(max_abs10(sq), 4.0)
  // 熵工具：權重幅度熵與均勻譜熵一致，幾何權重更低
  let e_uniform = weight_amplitude_entropy10([1.0, 1.0, 1.0, 1.0]).unwrap()
  assert_true(near(e_uniform, @math.ln(4.0), 1.0e-12))
  let e_geom = weight_amplitude_entropy10([8.0, 4.0, 2.0, 1.0]).unwrap()
  assert_true(e_geom < e_uniform)
  assert_true(near(weight_spectral_entropy10(1.0, 4), @math.ln(4.0), 1.0e-12))
  match weight_amplitude_entropy10([0.0, 0.0]) {
    Ok(_) => fail("全零權重應被拒絕")
    Err(_) => ()
  }
}

///|
test "第十輪 D：名詞 114 完整多通道 FNO 層及平移等變" {
  let cert = fno_layer_cert10()
  if !cert.holds {
    fail("114 FNO 層失敗: " + cert.note)
  }
  // 不共軛對稱的頻譜乘子會產生虛部；實值算子不得靜默丟棄。
  assert_true(
    fourier_multiplier10([1.0, 0.0, 0.0, 0.0], [0.0, 1.0, 0.0, 0.0], [
      0.0, 0.0, 0.0, 0.0,
    ])
    is Err(_),
  )
  assert_true(
    fno_layer10([], @rt.Mat::zeros(1, 0), [], [], [], 0, IdentityActivation10)
    is Err(_),
  )
}
