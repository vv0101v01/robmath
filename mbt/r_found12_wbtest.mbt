///|
/// 第十二輪基石測試：對外舍入區間、精確有理數、Sturm／Fourier–Motzkin／Bernstein。
/// 這些測試是後續所有「打通」證書的地基，因此必須逐條在精確算術上對帳。

///|
test "next_double/prev_double 與可表示數的相鄰性" {
  assert_true(prev_double(1.0) < 1.0)
  assert_true(next_double(1.0) > 1.0)
  assert_true(prev_double(next_double(1.0)) == 1.0)
  assert_true(next_double(prev_double(1.0)) == 1.0)
  assert_true(prev_double(0.0) < 0.0)
  assert_true(next_double(0.0) > 0.0)
  assert_true(prev_double(-1.0) < -1.0)
  assert_true(next_double(-1.0) > -1.0)
  // 0.1 + 0.2 的浮點結果嚴格小於真值 0.3：區間必須能包住差異
  let iv = iv12_add(DIv12::near_point(0.1), DIv12::near_point(0.2))
  assert_true(iv.contains(0.3))
}

///|
test "精確 Double → 有理數（IEEE 位元拆解）" {
  let r = rq_of_double_exact(0.5).unwrap()
  assert_eq(rq_to_string(r), "1/2")
  let q = rq_of_double_exact(0.1).unwrap()
  assert_eq(rq_to_string(q), "3602879701896397/36028797018963968")
  let neg = rq_of_double_exact(-3.0).unwrap()
  assert_eq(rq_to_string(neg), "-3")
  let tiny = rq_of_double_exact(@double.min_positive).unwrap()
  assert_eq(tiny.num.compare_int(1), 0)
  assert_true(tiny.den.compare_int(0) > 0)
}

///|
test "區間算術的包含性（以精確有理數核對，零容差）" {
  let a : DIv12 = { lo: 1.0, hi: 2.0, }
  let b : DIv12 = { lo: 0.1, hi: 0.3, }
  let s = iv12_add(a, b)
  // 逐點以精確有理數檢查 1.5 + 0.2 ∈ [s.lo, s.hi]
  let q = rq_add(
    rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    rq_of_double_exact(0.2).unwrap(),
  )
  assert_true(rq_in_iv12(q, s))
  let m = iv12_mul(a, b)
  let qm = rq_mul(
    rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    rq_of_double_exact(0.2).unwrap(),
  )
  assert_true(rq_in_iv12(qm, m))
  let d = iv12_div(a, b).unwrap()
  let qd = rq_div(
    rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    rq_of_double_exact(0.25).unwrap(),
  ).unwrap()
  assert_true(rq_in_iv12(qd, d))
  assert_true(iv12_div(a, (DIv12::{ lo: -1.0, hi: 1.0, } : DIv12)) is Err(_))
}

///|
test "多項式單調值域與正性（精確有理數 Sturm）" {
  // p(x) = x² − 2：在 [1,2] 上有單根 2^(1/2)
  let p : Array[RQ] = [rq_int(-2), rq_int(0), rq_int(1)]
  assert_eq(sturm_root_count(p, rq_int(1), rq_int(2)).unwrap(), 1)
  assert_eq(sturm_root_count(p, rq_int(2), rq_int(3)).unwrap(), 0)
  // p(x) = x² + 1 無實根：在整段上恆正
  let pos : Array[RQ] = [rq_int(1), rq_int(0), rq_int(1)]
  assert_eq(sturm_root_count(pos, rq_int(-5), rq_int(5)).unwrap(), 0)
  assert_true(positive_on_interval12(pos, rq_int(-5), rq_int(5)).unwrap())
  // (x−1)²：在 [0,2] 內有一個根（重根仍計一次）
  let sq : Array[RQ] = [rq_int(1), rq_int(-2), rq_int(1)]
  assert_eq(sturm_root_count(sq, rq_int(0), rq_int(2)).unwrap(), 1)
}

///|
test "o-極小性：可定義集 = 有限點 ∪ 開區間（精確取樣）" {
  let p : Array[RQ] = [rq_int(-2), rq_int(0), rq_int(1)]
  let (n, ok) = ominimal_cell_count12(p, rq_int(-3), rq_int(3), 40).unwrap()
  assert_eq(n, 2)
  assert_true(ok)
}

///|
test "Fourier–Motzkin：線性實數量詞消去（精確）" {
  // ∃x,y. x ≥ 1 ∧ x ≤ 3 ∧ y ≥ x ∧ y ≤ 4 → 可滿足
  let cs : Array[LinIneq12] = [
    lin_ineq_q([1, 0], -1, false),
    lin_ineq_q([-1, 0], 3, false),
    lin_ineq_q([-1, 1], 0, false),
    lin_ineq_q([0, -1], 4, false),
  ]
  assert_true(fm_satisfiable12(cs))
  // ∃x. x ≥ 1 ∧ x ≤ 0 → 不可滿足
  let bad : Array[LinIneq12] = [
    lin_ineq_q([1], -1, false),
    lin_ineq_q([-1], 0, false),
  ]
  assert_true(!fm_satisfiable12(bad))
  // 嚴格不等式：x > 0 ∧ x < 0 → 不可滿足
  let strict : Array[LinIneq12] = [
    lin_ineq_q([1], 0, true),
    lin_ineq_q([-1], 0, true),
  ]
  assert_true(!fm_satisfiable12(strict))
  // x ≥ 0 ∧ x > 0 可滿足
  assert_true(
    fm_satisfiable12([lin_ineq_q([1], 0, false), lin_ineq_q([1], 0, true)]),
  )
}

///|
test "Bernstein 正性憑證（精確，含反例）" {
  // p(x) = x² − x + 1/2 在 [0,1] 上恆正；Bernstein 係數應全正
  let p : Array[RQ] = [rq_half(), rq_int(-1), rq_int(1)]
  let bs = bernstein_coeffs12(p, rq_zero(), rq_one()).unwrap()
  assert_eq(bs.length(), 3)
  assert_true(bernstein_positive_cert12(p, rq_zero(), rq_one()).unwrap())
  // p(x) = x² − x − 1/2 在 [0,1] 上變號：Bernstein 係數必有非正者
  let q : Array[RQ] = [rq_int(-1), rq_int(-1), rq_int(1)]
  assert_true(!bernstein_positive_cert12(q, rq_zero(), rq_one()).unwrap())
  // 控制點多邊形上界：min b_k ≤ min p ≤ p ≤ max p ≤ max b_k（抽樣核對）
  let mut x = 0.0
  while x <= 1.0 {
    let xr = rq_of_double_exact(x).unwrap()
    let val = poly_eval_q(p, xr)
    let mut mn = bs[0]
    let mut mx = bs[0]
    for b in bs {
      if rq_lt(b, mn) {
        mn = b
      }
      if rq_lt(mx, b) {
        mx = b
      }
    }
    assert_true(rq_le(mn, val) && rq_le(val, mx))
    x = x + 0.05
  }
}
