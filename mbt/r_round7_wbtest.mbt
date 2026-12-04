///|
test "round7 theorem_mine_variational" {
  let c = theorem_mine_variational(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_iss_lyapunov" {
  let c = theorem_iss_lyapunov(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_composite_quadratic_lyap" {
  let c = theorem_composite_quadratic_lyap(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_lasalle_invariance" {
  let c = theorem_lasalle_invariance(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_safety_filter_qp" {
  let c = theorem_safety_filter_qp(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_adaptive_cbf" {
  let c = theorem_adaptive_cbf(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_data_driven_cbf" {
  let c = theorem_data_driven_cbf(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_riccati_lmi_hinf" {
  let c = theorem_riccati_lmi_hinf(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_mu_ssv" {
  let c = theorem_mu_ssv(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_non_euclidean_small_gain" {
  let c = theorem_non_euclidean_small_gain(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_differential_dynamic_logic" {
  let c = theorem_differential_dynamic_logic(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_pctl" {
  let c = theorem_pctl(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_truncated_ltl" {
  let c = theorem_truncated_ltl(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_cegar_refinement" {
  let c = theorem_cegar_refinement(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_polynomial_zonotope" {
  let c = theorem_polynomial_zonotope(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 theorem_face_flowpipe_stepping" {
  let c = theorem_face_flowpipe_stepping(RegFile16::new())
  if !c.holds {
    fail(c.note)
  }
}

///|
test "round7 安全濾波 KKT 四種活躍集" {
  let rf = RegFile16::new()
  let cases = [
    ([0.0], 1.0, [1.0], -1.0, [1.0], 0),
    ([-2.0], 1.0, [1.0], -4.0, [1.0], 1),
    ([0.0], 5.0, [1.0], 1.0, [1.0], 2),
    ([1.0], 0.2, [-1.0], 1.21, [-2.2], 3),
  ]
  for (u, ah, gh, lv, gv, mask) in cases {
    let q = safety_filter_qp_solve(rf, u, 0.0, gh, ah, lv, gv, 0.0, 50.0).unwrap()
    assert_true(q.kkt_ok)
    assert_eq(q.active_mask, mask)
    assert_true(q.cbf_margin >= -1.0e-8 && q.clf_margin >= -1.0e-8)
  }
}

///|
test "round7 非法輸入與精化預算" {
  let rf = RegFile16::new()
  let p = @rt.Mat::new(2, 2, [0.2, 0.2, 0.0, 1.0]).unwrap()
  assert_true(
    pctl_until_probs(rf, p, [true, false], [false, true], 1) is Err(_),
  )
  let adj : Array[Array[Int32]] = [[1], [1]]
  assert_true(cegar_verify_loop(rf, 2, adj, 1UL, 2UL, [[0], [0]], 1) is Err(_))
  assert_true(cegar_verify_loop(rf, 2, adj, 1UL, 4UL, [[0], [1]], 1) is Err(_))
  let m = @rt.Mat::new(2, 2, [0.3, -5.0, 0.02, 0.3]).unwrap()
  assert_true(ssv_2x2_exact(rf, m) is Err(_))
  let pz : PolyZonotope = {
    n: 1,
    p_factors: 1,
    c: [0.0],
    g_dep: [[1.0]],
    exp_mat: [[-1]],
    g_ind: [],
  }
  assert_true(poly_zono_eval(pz, [0.0], []) is Err(_))
  assert_true(poly_zono_to_zonotope(rf, pz) is Err(_))
}
