///|
test "支柱：稀疏必達超越 64 狀態與策略見證" {
  let acts : Array[Array[Array[Int32]]] = []
  for s = 0; s < 130; s = s + 1 {
    let next = if s < 129 { s + 1 } else { 129 }
    acts.push([[next], [s]])
  }
  let g = sparse_game9(acts).unwrap()
  let target = Array::make(130, false)
  target[129] = true
  let (levels, policies) = sparse_must_reach9(g, target, 129).unwrap()
  assert_true(!levels[128][0] && levels[129][0])
  assert_eq(policies[128][0], 0)
  let initial = Array::make(130, false)
  initial[0] = true
  assert_true(sparse_post9(g, initial).unwrap()[1])
  assert_true(sparse_game9([[[2]]]) is Err(_))
  assert_true(sparse_game9([[[]]]) is Err(_))
}

///|
test "支柱：有限候選 CEGIS 與仿真" {
  let g = sparse_game9([[[1]], [[1]], [[2]]]).unwrap()
  let init = [true, false, false]
  let safe = [true, true, false]
  let result = invariant_cegis9(g, init, safe, [
    [true, false, false],
    [true, true, false],
  ]).unwrap()
  assert_eq(result.chosen, 1)
  assert_eq(result.counterexamples.length(), 1)
  assert_true(result.counterexamples[0].contains("閉合"))
  assert_true(graph_simulation9([[1], [1]], [[1], [1]], [0, 1]).unwrap())
  assert_false(graph_simulation9([[1], [1]], [[0], [1]], [0, 1]).unwrap())
  assert_true(graph_simulation9([[2]], [[0]], [0]) is Err(_))
}

///|
test "CEGAR 真反例和未完成不再混淆" {
  let rf = RegFile16::new()
  let adj : Array[Array[Int32]] = [[1], [4], [3], [5], [1], [5]]
  let partition : Array[Array[Int32]] = [[0], [1, 2], [3, 4], [5]]
  assert_true(
    cegar_status9(rf, 6, adj, 1UL, 32UL, partition, 0).unwrap()
    is RefinementUnknown9,
  )
  assert_true(
    cegar_status9(rf, 6, adj, 1UL, 32UL, partition, 3).unwrap() is AbstractSafe9,
  )
  assert_true(
    cegar_status9(rf, 6, adj, 4UL, 32UL, partition, 3).unwrap()
    is ConcreteUnsafe9,
  )
}

///|
test "PCTL 近一但非一與非有限機率攔截" {
  let p = @rt.Mat::new(3, 3, [
    0.0,
    1.0 - 1.0e-13,
    1.0e-13,
    0.0,
    1.0,
    0.0,
    0.0,
    0.0,
    1.0,
  ]).unwrap()
  let cls = pctl_qualitative9(p, [true, false, false], [false, true, false]).unwrap()
  assert_true(cls[0] is ProbabilityBetween9)
  assert_true(cls[1] is ProbabilityOne9)
  assert_true(cls[2] is ProbabilityZero9)
  assert_false(pctl_check_threshold([1.0 - 5.0e-13], 1.0)[0])
  let invalid = @rt.Mat::new(2, 2, [0.0 / 0.0, 0.0, 0.0, 1.0]).unwrap()
  assert_true(
    pctl_qualitative9(invalid, [true, false], [false, true]) is Err(_),
  )
  assert_true(
    pctl_until_probs(RegFile16::new(), invalid, [true, false], [false, true], 1)
    is Err(_),
  )
}

///|
test "完整有限 InfoNCE 與計算預算" {
  let rf = RegFile16::new()
  let j = @rt.joint_dist_new(rf, 2, 2, [0.5, 0.0, 0.0, 0.5]).unwrap()
  let zero = @rt.Mat::zeros(2, 2)
  assert_true(near(infonce_exact9(j, zero, 2, 10).unwrap(), 0.0, 1.0e-12))
  let critic = @rt.Mat::new(2, 2, [@math.ln(4.0), 0.0, 0.0, @math.ln(4.0)]).unwrap()
  let exact = infonce_exact9(j, critic, 2, 10).unwrap()
  assert_true(near(exact, 0.5 * @math.log2(1.6), 1.0e-12))
  assert_true(exact < @rt.mutual_info(rf, j))
  assert_true(infonce_exact9(j, critic, 5, 2) is Err(_))
}

///|
test "矩形 Markov 通道與偽造 Σ 證書" {
  let rf = RegFile16::new()
  let j = @rt.joint_dist_new(rf, 2, 2, [0.25, 0.25, 0.25, 0.25]).unwrap()
  let bad = @rt.Mat::new(2, 2, [0.8, 0.8, 0.5, 0.5]).unwrap()
  assert_true(markov_channel_pushforward(rf, j, bad) is Err(_))
  let good = @rt.Mat::new(2, 2, [0.8, 0.2, 0.5, 0.5]).unwrap()
  assert_true(markov_channel_pushforward(rf, j, good) is Ok(_))
  let forged : @rt.SigmaPair = { value: -3.0, witness_tag: "pretend", }
  assert_false(sigma_to_cert(forged, []).holds)
  assert_false(sigma_to_cert_checked(forged, [], (v, _) => v >= 0.0).holds)
}

///|
test "最大耦合與有限機率方法" {
  let p = [0.7, 0.2, 0.1]
  let q = [0.1, 0.3, 0.6]
  let (m, tv) = maximal_coupling9(p, q).unwrap()
  let mut mismatch = 0.0
  for i = 0; i < 3; i = i + 1 {
    let mut row = 0.0
    let mut col = 0.0
    for j = 0; j < 3; j = j + 1 {
      row = row + m.at(i, j)
      col = col + m.at(j, i)
      if i != j {
        mismatch = mismatch + m.at(i, j)
      }
    }
    assert_true(near(row, p[i], 1.0e-12) && near(col, q[i], 1.0e-12))
  }
  assert_true(near(tv, 0.6, 1.0e-12) && near(tv, mismatch, 1.0e-12))
  let edges = [[false, true, false], [true, false, true], [false, true, false]]
  assert_true(
    local_lemma_check9([0.1, 0.1, 0.1], [0.2, 0.2, 0.2], edges).unwrap(),
  )
  assert_false(
    local_lemma_check9([0.3, 0.3, 0.3], [0.2, 0.2, 0.2], edges).unwrap(),
  )
  assert_true(local_lemma_check9([0.1], [0.2], [[true]]) is Err(_))
}

///|
test "餘歸納最大雙模擬含循環與死鎖反例" {
  let r = strong_bisimulation9([[1], [0], [3], [2], []], [
    1UL, 2UL, 1UL, 2UL, 1UL,
  ]).unwrap()
  assert_true(r[0][2] && r[1][3])
  assert_false(r[0][4])
  assert_false(r[0][1])
  assert_true(strong_bisimulation9([[1]], [0UL]) is Err(_))
}

///|
test "仿真安全證書拒絕缺少初態和危險映射" {
  let c = [[1], [1], [2]]
  let a = [[1], [1], [2]]
  let map = [0, 1, 2]
  assert_true(
    simulation_safety9(
      c,
      a,
      map,
      [true, false, false],
      [true, false, false],
      [false, false, true],
      [false, false, true],
    ).unwrap(),
  )
  assert_false(
    simulation_safety9(
      c,
      a,
      map,
      [true, false, false],
      [false, true, false],
      [false, false, true],
      [false, false, true],
    ).unwrap(),
  )
  assert_false(
    simulation_safety9(
      c,
      a,
      map,
      [true, false, false],
      [true, false, false],
      [false, true, false],
      [false, false, true],
    ).unwrap(),
  )
  assert_false(
    simulation_safety9(
      c,
      a,
      map,
      [true, false, false],
      [true, false, false],
      [false, true, false],
      [false, true, false],
    ).unwrap(),
  )
}

///|
test "受控前驅窮舉兩狀態所有非空後繼、目標與策略見證" {
  for x = 1; x < 4; x = x + 1 {
    for y = 1; y < 4; y = y + 1 {
      let a : Array[Int32] = []
      let b : Array[Int32] = []
      for t = 0; t < 2; t = t + 1 {
        if (x & (1 << t)) != 0 {
          a.push(t)
        }
        if (y & (1 << t)) != 0 {
          b.push(t)
        }
      }
      let g = sparse_game9([[a, b], [b, a]]).unwrap()
      for mask = 0; mask < 4; mask = mask + 1 {
        let target = [(mask & 1) != 0, (mask & 2) != 0]
        let (pre, pol) = sparse_cpre9(g, target).unwrap()
        let expected = (x & mask) == x || (y & mask) == y
        for s = 0; s < 2; s = s + 1 {
          assert_eq(pre[s], expected)
          if pre[s] {
            for t in g.actions[s][pol[s]] {
              assert_true(target[t])
            }
          } else {
            assert_eq(pol[s], -1)
          }
        }
      }
    }
  }
}

///|
test "PCTL 無界 until 用剩餘存活質量給上下界" {
  let p = @rt.Mat::new(4, 4, [
    0.0, 0.3, 0.6, 0.1, 0.0, 0.4, 0.5, 0.1, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0,
  ]).unwrap()
  let bounds = pctl_until_bounds9(
    p,
    [true, true, false, false],
    [false, false, true, false],
    1.0e-12,
    300,
  ).unwrap()
  assert_true(bounds.converged)
  assert_true(bounds.steps > 1 && bounds.steps < 300)
  assert_true(bounds.lower[0] <= 0.85 && bounds.upper[0] >= 0.85)
  assert_true(bounds.upper[0] - bounds.lower[0] <= 1.0e-12)
  assert_true(bounds.lower[1] <= 5.0 / 6.0 && bounds.upper[1] >= 5.0 / 6.0)
  // 第十二輪修正：這條鏈的 until 機率由正邊支持圖證得**恰為 1**，
  // 故不再靠浮點收斂判定（舊版因 1e-13 在 Double 相消而把上界壓到略小於 1，屬不健全）。
  let slow = @rt.Mat::new(2, 2, [1.0 - 1.0e-13, 1.0e-13, 0.0, 1.0]).unwrap()
  let exact = pctl_until_bounds9(
    slow,
    [true, false],
    [false, true],
    1.0e-8,
    300,
  ).unwrap()
  assert_true(exact.converged)
  assert_true(exact.lower[0] == 1.0 && exact.upper[0] == 1.0)
  // 真正落在 (0,1) 的極慢鏈：300 步仍留下幾乎全部存活質量，區間不可虛稱精確。
  let mixed = @rt.Mat::new(3, 3, [
    1.0 - 2.0e-13,
    1.0e-13,
    1.0e-13,
    0.0,
    1.0,
    0.0,
    0.0,
    0.0,
    1.0,
  ]).unwrap()
  // s0 自環（留在 Φ₁∧¬Φ₂），另有兩個 1e-13 的出口：進 s1（命中 Φ₂）或 s3（失敗吸收）。
  // 真值為 1/2，定性上屬「介於 0 與 1」；300 步後存活質量仍 ≈1，因此區間必須保持很寬。
  let wide = pctl_until_bounds9(
    mixed,
    [true, true, true],
    [false, true, false],
    1.0e-8,
    300,
  ).unwrap()
  assert_false(wide.converged)
  assert_true(wide.lower[0] < wide.upper[0])
  assert_true(wide.upper[0] - wide.lower[0] > 0.99)
  assert_true(pctl_until_bounds9(p, [true], [false], 1.0e-3, 3) is Err(_))
  assert_true(
    pctl_until_bounds9(
      p,
      [true, true, false, false],
      [false, false, true, false],
      -1.0,
      3,
    )
    is Err(_),
  )
}
