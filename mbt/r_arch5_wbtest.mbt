///|
test "第五輪：名詞 46–48（精煉／Π／Σ 型別）與跨回合結構支柱 ARCH1–ARCH5" {
  let rf = RegFile16::new()
  let c46 = theorem_refinement_subtyping(rf)
  if !c46.holds {
    fail("TY46 失敗: " + c46.note)
  }
  let c47 = theorem_pi_dependent_dimension(rf)
  if !c47.holds {
    fail("TY47 失敗: " + c47.note)
  }
  let c48 = theorem_sigma_witness_duality(rf)
  if !c48.holds {
    fail("TY48 失敗: " + c48.note)
  }
  let a1 = theorem_interval_zono_cegar_bridge(rf)
  if !a1.holds {
    fail("ARCH1 失敗: " + a1.note)
  }
  let a2 = theorem_tarski_park_duality(rf)
  if !a2.holds {
    fail("ARCH2 失敗: " + a2.note)
  }
  let a3 = theorem_symbolic_lyap_cbf_comparison(rf)
  if !a3.holds {
    fail("ARCH3 失敗: " + a3.note)
  }
  let a4 = theorem_causal_iv_dsem_unification(rf)
  if !a4.holds {
    fail("ARCH4 失敗: " + a4.note)
  }
  let a5 = theorem_adaptive_risk_and_dkw(rf)
  if !a5.holds {
    fail("ARCH5 失敗: " + a5.note)
  }
  let all = arch5_theorem_suite(rf)
  assert_eq(all.length(), 8)
  for c in all {
    assert_true(c.holds)
  }
}

///|
test "第五輪：形式偏微分、HOCBF 比較矩陣與報告產生器邊界" {
  let rf = RegFile16::new()
  // MPoly::partial 與 mpoly_lie_derivative：p(x,y) = 3x²y − 2y³ ⇒ ∂_x p = 6xy, ∂_y p = 3x² − 6y²
  let x = MPoly::variable(2, 0)
  let y = MPoly::variable(2, 1)
  let p = x.mul(x).mul(y).scale(3.0).sub(y.mul(y).mul(y).scale(2.0))
  let px = p.partial(0)
  let py = p.partial(1)
  assert_true(near(px.eval([2.0, -1.5]), -18.0, 1.0e-12))
  assert_true(near(py.eval([2.0, -1.5]), 12.0 - 13.5, 1.0e-12))
  // 越界偏微分為 0
  assert_true(near(p.partial(5).eval([2.0, -1.5]), 0.0, 1.0e-12))
  // hocbf_comparison_matrix 負增益拒絕
  let bad_w = hocbf_comparison_matrix([1.0, -0.5])
  assert_true(
    match bad_w {
      Err(_) => true
      Ok(_) => false
    },
  )
  // report5 輸出包含結構支柱與 51 個名詞統計
  let rep5 = render_report5()
  assert_true(rep5.contains("ARCH1"))
  assert_true(rep5.contains("ARCH5"))
  assert_true(rep5.contains("134 / 134"))
  let _ = rf
}
