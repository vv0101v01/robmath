///|
/// 第四輪限制消解與名詞 49–51 的可執行驗收。

///|
test "第四輪限制消解定理全部成立" {
  let rf = RegFile16::new()
  let certs = [
    theorem_entropy_nongaussian(rf),
    bounded_halting_refutation(63),
    theorem_tau_projection(rf),
    theorem_mlf_multimode(rf),
    theorem_hocbf_relative_degree(rf),
    theorem_brl_ndim(rf),
    theorem_sparse_ctl(rf),
    theorem_interval_cegar_nd(rf),
    theorem_hj2d(rf),
    theorem_zono_exact(rf),
    theorem_stl_time_varying(rf),
    theorem_viability_sparse(rf),
    theorem_controllability_ndim(rf),
    theorem_nagumo_certificate(rf),
    theorem_lipschitz_interval(rf),
    theorem_risk_replication(rf),
    theorem_selective_tau_sweep(rf),
  ]
  for c in certs {
    if !c.holds {
      fail(c.line())
    }
  }
}

///|
test "名詞 49–51 定理全部成立" {
  let rf = RegFile16::new()
  for c in [theorem_scm(rf), theorem_two_sls(rf), theorem_dsem(rf)] {
    if !c.holds {
      fail(c.line())
    }
  }
}

///|
test "Zonotope 精確面積與頂點枚舉一致" {
  let rf = RegFile16::new()
  let sq = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0]).unwrap(),
  ).unwrap()
  assert_true((zono_area_2d(sq) - 4.0).abs() < 1.0e-12)
  assert_true((zono_area_2d(sq) - zono_area_vertices_2d(sq)).abs() < 1.0e-12)
  let three = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 3, [1.0, 0.0, 1.0, 0.0, 1.0, 1.0]).unwrap(),
  ).unwrap()
  assert_true((zono_area_2d(three) - 12.0).abs() < 1.0e-12)
  assert_true(
    (zono_area_2d(three) - zono_area_vertices_2d(three)).abs() < 1.0e-12,
  )
}

///|
test "區間 sin/cos 包絡隨半徑收緊且包含真值" {
  for r in [0.1, 0.5, 1.0, 2.0, 3.0] {
    let x = Iv::new(-r, r).unwrap()
    let sb = iv_sin_bound(x)
    let cb = iv_cos_bound(x)
    for k = 0; k <= 100; k = k + 1 {
      let v = -r + 2.0 * r * k.to_double() / 100.0
      assert_true(sb.contains(@math.sin(v)))
      assert_true(cb.contains(@math.cos(v)))
    }
  }
  let small = iv_cos_bound(Iv::new(-0.1, 0.1).unwrap())
  let large = iv_cos_bound(Iv::new(-2.0, 2.0).unwrap())
  assert_true(small.width() < large.width())
}
