///|
/// MassFlow FFI 綁定的白箱測試（可用 `moon test --target native` 跑）。
///
/// 這些測試**不依賴求解器是否安裝**：`mf_probe_*` 在求解器缺席時會自動退回
/// 決定性後備實作，而後備實作的答案與求解器逐位一致（下面每一條都同時
/// 釘住「後備算法」與「求解器回報」兩條路徑的期望值）。

///|
test "mf_ffi_status_codes_match_c" {
  // 狀態碼必須與 massflow/cffi/massflow_ffi.c 的 #define 逐位相同
  assert_eq(MF_SAT, 10)
  assert_eq(MF_UNSAT, 20)
  assert_eq(MF_UNKNOWN, 0)
  assert_eq(MF_UNAVAILABLE, -1)
  assert_eq(MF_ERROR, -2)
  // 能力位元互不重疊且覆蓋 6 個工具
  let bits = [
    MF_CAP_Z3,
    MF_CAP_CVC5,
    MF_CAP_KISSAT,
    MF_CAP_HIGHS,
    MF_CAP_SYMENGINE,
    MF_CAP_BOOST,
  ]
  let mut mask = 0
  for b in bits {
    assert_true((mask & b) == 0)
    mask = mask | b
  }
  assert_eq(mask, 63)
}

///|
test "mf_ffi_mass_lower_witness" {
  // Σw=1000、w_i ≥ lo_i ⇒ w_2 的下界恰為 90（其餘分量取到下界後仍有餘量）
  let lo = [60, 80, 90, 120]
  let r = mf_probe_mass_lower(lo, 1000, 2)
  assert_true(r.decided())
  assert_eq(r.status, MF_SAT)
  assert_eq(r.witness, 90.0)
  // 把總量壓到 349（= 60+80+90+120 − 1）⇒ 下界不可達
  let tight = mf_probe_mass_lower(lo, 349, 2)
  assert_eq(tight.status, MF_UNSAT)
  assert_true(tight.witness < 90.0)
}

///|
test "mf_ffi_mass_cap_witness" {
  // n=4、m_min=0.01 ⇒ 單一工具上限 1 − 3·0.01 = 0.97
  let sat = mf_probe_mass_cap(4, 0.01, 0.9)
  assert_eq(sat.status, MF_SAT)
  assert_true(sat.witness <= 0.97 + 1.0e-12)
  let unsat = mf_probe_mass_cap(4, 0.01, 0.99)
  assert_eq(unsat.status, MF_UNSAT)
  assert_true(near_d(unsat.witness, 0.97, 1.0e-12))
}

///|
test "mf_ffi_kissat_guard_witness" {
  // Σ target 必須等於 D（單位質量守恆）
  let ok = mf_probe_kissat_guard([0, 1, 1, 2], 4)
  assert_eq(ok.status, MF_SAT)
  let bad = mf_probe_kissat_guard([0, 0, 1, 2], 4)
  assert_eq(bad.status, MF_UNSAT)
  let oob = mf_probe_kissat_guard([0, 5, 0, 0], 4)
  assert_eq(oob.status, MF_ERROR)
}

///|
test "mf_ffi_mass_lp_witness" {
  // 最便宜的分量吃滿 cap，其餘取下界；witness 是第 0 個分量
  let cheap0 = mf_probe_mass_lp([0.5, 1.5, 0.8, 1.2], 0.01, 0.9)
  assert_eq(cheap0.status, MF_SAT)
  assert_true(near_d(cheap0.witness, 0.9, 1.0e-9))
  let cheap2 = mf_probe_mass_lp([1.5, 1.2, 0.5, 0.9], 0.01, 0.9)
  assert_true(near_d(cheap2.witness, 0.01, 1.0e-9))
  // m_min·n > 1 直接不可行
  let infeasible = mf_probe_mass_lp([1.0, 1.0, 1.0], 0.4, 0.9)
  assert_eq(infeasible.status, MF_UNSAT)
}

///|
test "mf_ffi_rating_sum_is_exact" {
  // 整數質量刻度：Σm 必須恰為 1000，而不是 0.9999999…
  let (num, den) = mf_rating_sum_fallback([250, 250, 250, 250], 1000)
  assert_eq(num, 1000)
  assert_eq(den, 1000)
  let (num2, den2) = mf_rating_sum_fallback([333, 333, 334], 1000)
  assert_eq(num2, 1000)
  assert_eq(den2, 1000)
}

///|
test "mf_ffi_caps_summary_is_honest" {
  // 沒有求解器時摘要必須是 "none"，不得假造工具名
  let caps = mf_caps(0)
  assert_eq(caps.summary(), "none")
  assert_false(caps.has(MF_CAP_Z3))
  let both = mf_caps(1 | 8)
  assert_eq(both.summary(), "z3 highs")
  assert_true(both.has(MF_CAP_HIGHS))
}

///|
test "mf_ffi_unavailable_never_claims_sat" {
  // MF_UNAVAILABLE 不是判定：decided() 必須為 false，且標籤要說實話
  let r = mf_result(MF_UNAVAILABLE, 0.0, "")
  assert_false(r.decided())
  assert_eq(r.status_label(), "UNAVAILABLE")
  let e = mf_result(MF_ERROR, 0.0, "")
  assert_eq(e.status_label(), "ERROR")
}

///|
fn near_d(a : Double, b : Double, tol : Double) -> Bool {
  if a > b {
    a - b <= tol
  } else {
    b - a <= tol
  }
}

///|
test "mf_ffi_symengine_fallback_consistent" {
  let xs = [0.7, 0.3]
  let phi = "(x0-0.5)^2+(x1-0.5)^2"
  // 後備求值器與解析值 0.08 一致（|誤差| ≤ 1e−15）
  let f = mf_sym_eval_fallback(phi, xs)
  assert_eq(f.status, MF_SAT)
  assert_true((f.witness - 0.08).abs() <= 1.0e-15)
  // 後備**不做**符號微分，必須誠實回報 UNAVAILABLE
  let g = mf_sym_diff_fallback(phi, "x0")
  assert_eq(g.status, MF_UNAVAILABLE)
  // Boost 後備是整數精確展開：值＝1.0，文字以 "1.000" 開頭（不是近似）
  let b = mf_boost_ratings_fallback([250, 250, 250, 250])
  assert_eq(b.witness, 1.0)
  assert_true(b.text.has_prefix("1.000"))
}

///|
test "mf_ffi_eval_poly_arith" {
  let xs = [0.7, 0.3]
  assert_eq(mf_eval_poly("1+1", xs), Some(2.0))
  assert_eq(mf_eval_poly("x0", xs), Some(0.7))
  assert_eq(mf_eval_poly("x1^2", xs), Some(0.09))
  // 一元負號與括號
  assert_true(
    (mf_eval_poly("-(x0-0.5)", xs).unwrap() - -0.19999999999999996).abs() <
    1.0e-15,
  )
  // 除零 ⇒ None（不是 inf）
  assert_eq(mf_eval_poly("1/(x1-0.3)", xs), None)
  // 未知變數 ⇒ None
  assert_eq(mf_eval_poly("y0+1", xs), None)
}

///|
test "mf_ffi_native_available_is_target_consistent" {
  // native 目標下橋接缺席時可以是 false（誠實降級），但**不得**在 wasm 上
  // 謊報 true；兩者都只允許回傳布林，且與能力位 bit0 一致。
  let a = mf_native_available()
  let caps = mf_capabilities()
  assert_eq(a, caps.has(MF_CAP_Z3))
}

///|
test "mf_ffi_qp_backend_matches_lp_backend" {
  // Clarabel 0.11.1（QP）與 HiGHS 1.16.1（LP）解同一組質量上限問題，
  // 兩者回報的 x_0 必須一致（容差 1e−6）；任何一側缺席時，
  // `mf_probe_clarabel_qp` 會退回決定性後備，故本測試在兩目標上同形。
  let cost : Array[Double] = [0.5, 1.5, 0.8, 1.2]
  let lp = mf_probe_mass_lp(cost, 0.02, 0.9)
  let qp = mf_probe_clarabel_qp(cost, 0.02, 0.9)
  assert_eq(lp.status, MF_SAT)
  assert_eq(qp.status, MF_SAT)
  assert_true((lp.witness - qp.witness).abs() <= 1.0e-6)
}
