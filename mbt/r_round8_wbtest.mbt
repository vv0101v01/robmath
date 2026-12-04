///|
test "第八輪 18 個案例" {
  let xs = round8_examples(RegFile16::new())
  assert_eq(xs.length(), 18)
  for (id, c) in xs {
    if !c.holds {
      fail(id + "：" + c.note)
    }
  }
}

///|
test "有限圖擾動量詞及 64 位邊界" {
  let rf = RegFile16::new()
  let g = disturbed_graph8([[6UL, 2UL], [8UL], [4UL], [8UL]]).unwrap()
  assert_eq(disturbed_post8(g, 1UL).unwrap(), 6UL)
  assert_eq(robust_eventual8(rf, g, 8UL, 2).unwrap()[2], 11UL)
  assert_true(disturbed_graph8([[0UL]]) is Err(_))
  assert_true(disturbed_graph8([[2UL]]) is Err(_))
  assert_true(disturbed_forward8(g, 16UL, 1) is Err(_))
  let a : Array[Array[UInt64]] = []
  for i = 0; i < 64; i = i + 1 {
    a.push([1UL << i])
  }
  let full = disturbed_graph8(a).unwrap()
  assert_true(kinduction8(rf, full, 1UL, 1UL, 1).unwrap())
  assert_eq(disturbed_post8(full, 1UL << 63).unwrap(), 1UL << 63)
}

///|
test "線上先預測再更新與不同時間順序" {
  let a = online_radius_new8(0.4, 0.2, 0.5).unwrap()
  let b = online_radius_new8(0.4, 0.2, 0.5).unwrap()
  let (q, covered) = online_radius_observe8(a, 0.8).unwrap()
  assert_true(near(q, 0.4, 1.0e-12) && !covered)
  let (_, late) = online_radius_observe8(a, 0.3).unwrap()
  let _ = online_radius_observe8(b, 0.3).unwrap()
  let (_, late_b) = online_radius_observe8(b, 0.8).unwrap()
  assert_true(late && !late_b)
  assert_true(online_telescope_error8(a) < 1.0e-12)
  assert_true(online_radius_observe8(a, -1.0) is Err(_))
}

///|
test "選擇閾值平手及全部棄權" {
  let rf = RegFile16::new()
  let (threshold, cost, coverage) = selective_optimal_threshold8(
    [0.5, 0.5],
    [0.0, 1.0],
    0.1,
  ).unwrap()
  assert_true(threshold > 1.0 && near(cost, 0.1, 1.0e-12) && coverage == 0.0)
  assert_true(selective_eval8(rf, [0.5, 0.5], [0.0, 1.0], threshold) is Err(_))
  assert_true(selective_optimal_threshold8([1.1], [0.0], 0.5) is Err(_))
}

///|
test "規格、測量階層與參數拒絕" {
  assert_true(certify_bounded8(2.0, 1.0) is Err(_))
  assert_true(extract_bounded8({ value: 3.0, limit: 2.0, }) is Err(_))
  let v = measurement_invariance8(
    false,
    [1.0],
    [1.0],
    [0.0],
    [0.0],
    [1.0],
    [1.0],
    0.0,
  ).unwrap()
  assert_eq(v, (false, false, false, false))
  assert_true(mixture_mediation8([0.5], [1.0], [1.0], [1.0], 1.0) is Err(_))
  assert_true(lipschitz_compose8(-1.0, 1.0) is Err(_))
  assert_true(holder_samples8([1.0], [1.0], 0.0, 1.0, 0.0) is Err(_))
  assert_true(
    smooth_descent_upper8(0.0, [1.0], [0.0], [0.0, 1.0], 1.0) is Err(_),
  )
}

///|
test "必達回饋策略與資料結構轉換" {
  let rf = RegFile16::new()
  let g = disturbed_graph8([[6UL, 2UL], [8UL], [4UL], [8UL]]).unwrap()
  let layers = robust_eventual8(rf, g, 8UL, 2).unwrap()
  let policy = robust_policy8(rf, g, 8UL, 2).unwrap()
  assert_eq(policy[0], 1)
  for s = 0; s < g.n; s = s + 1 {
    if policy[s] >= 0 {
      assert_eq(g.actions[s][policy[s]] & layers[1].lnot(), 0UL)
    }
  }
  assert_true(robust_policy8(rf, g, 8UL, 0) is Err(_))
  let out = sorted_insert8([1, 2, 2, 4], 3).unwrap()
  assert_eq(out, [1, 2, 2, 3, 4])
  assert_true(sorted_length_invariant8(out, 5))
  assert_true(sorted_insert8([2, 1], 3) is Err(_))
}

///|
test "滾動保角只使用歷史資料" {
  let rf = RegFile16::new()
  assert_true(rolling_conformal8(rf, [0.1, 0.2], 2, 0.1) is Err(_))
  let q = rolling_conformal8(rf, [10.0, 0.1, 0.2, 0.3, 0.4], 4, 0.25).unwrap()
  assert_true(near(q, 0.4, 1.0e-12))
  let q2 = rolling_conformal8(rf, [10.0, 0.1, 0.2, 0.3, 0.4, 5.0], 4, 0.25).unwrap()
  assert_true(near(q2, 5.0, 1.0e-12))
}

///|
test "窮舉二狀態受擾動圖的一步必達運算" {
  let rf = RegFile16::new()
  for a = 1; a < 4; a = a + 1 {
    for b = 1; b < 4; b = b + 1 {
      let g = disturbed_graph8([[a.to_uint64()], [b.to_uint64()]]).unwrap()
      for t = 0; t < 4; t = t + 1 {
        let target = t.to_uint64()
        let mut expected = target
        if (a.to_uint64() & target.lnot()) == 0UL {
          expected = expected | 1UL
        }
        if (b.to_uint64() & target.lnot()) == 0UL {
          expected = expected | 2UL
        }
        let layers = robust_eventual8(rf, g, target, 1).unwrap()
        assert_eq(layers[1], expected)
      }
    }
  }
}
