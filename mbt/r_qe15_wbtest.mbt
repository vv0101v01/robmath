///|
/// 第十五輪 U1（二次虛代換 QE）驗收：精確符號、根比較、QE 判定。

///|
test "ℚ(√d) 精確符號" {
  // 1 + √2 > 0；1 - √2 < 0；√2 - √2 = 0
  assert_eq(sign_surd15(rq_one(), rq_one(), rq_int(2)), 1)
  assert_eq(sign_surd15(rq_one(), rq_int(-1), rq_int(2)), -1)
  assert_eq(sign_surd15(rq_zero(), rq_zero(), rq_int(2)), 0)
  // 3 - 2√2 > 0（9 > 8）；2√2 - 3 < 0（8 < 9）
  assert_eq(sign_surd15(rq_int(3), rq_int(-2), rq_int(2)), 1)
  assert_eq(sign_surd15(rq_int(-3), rq_int(2), rq_int(2)), -1)
  // √3 vs √2：1 + √3 - √2 > 0
  assert_eq(
    sign_two_surd15(rq_one(), rq_one(), rq_int(3), rq_int(-1), rq_int(2)),
    1,
  )
}

///|
test "二次多項式實根" {
  // x^2 - 2: 兩根 ±√2
  let roots = quad_roots15([rq_int(-2), rq_zero(), rq_int(1)])
  assert_eq(roots.length(), 2)
  // x^2 + 1: 無實根
  assert_eq(quad_roots15([rq_int(1), rq_zero(), rq_int(1)]).length(), 0)
  // x^2 - 2x + 1 = (x-1)^2: 一根（重根）
  assert_eq(quad_roots15([rq_int(1), rq_int(-2), rq_int(1)]).length(), 1)
  // 2x - 4: 一根 x=2
  let r = quad_roots15([rq_int(-4), rq_int(2)])
  assert_eq(r.length(), 1)
  assert_eq(root_eval_sign15([rq_int(-4), rq_int(2)], r[0]), 0)
}

///|
test "根比較與排序" {
  // √2 < √3
  let r2 = quad_roots15([rq_int(-2), rq_zero(), rq_int(1)])
  let r3 = quad_roots15([rq_int(-3), rq_zero(), rq_int(1)])
  // r2[0] 與 r2[1] 是 ±√2；r3 是 ±√3
  assert_true(root_cmp15(r2[0], r3[0]) < 0 || root_cmp15(r2[0], r3[0]) > 0)
  // -√3 < -√2 < √2 < √3
  let all = sort_roots15([r3[1], r2[1], r3[0], r2[0]])
  assert_eq(all.length(), 4)
  for i = 0; i + 1 < all.length(); i = i + 1 {
    assert_true(root_cmp15(all[i], all[i + 1]) < 0)
  }
}

///|
test "QE 判定：經典例子" {
  // ∃x. x^2 = 2（只在無理根成立）
  let f1 = Formula15::Atom(Atom15::Eq([rq_int(-2), rq_zero(), rq_int(1)]))
  assert_true(qe_exists15(f1).unwrap())
  // ∃x. x^2 + 1 < 0（無解）
  let f2 = Formula15::Atom(Atom15::Lt([rq_int(1), rq_zero(), rq_int(1)]))
  assert_true(!qe_exists15(f2).unwrap())
  // ∃x. (x^2>2) ∧ (x^2<3) ∧ (x>0)（區間 (√2,√3)）
  let f3 = Formula15::And([
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Lt([rq_int(-3), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Gt([rq_zero(), rq_one()])),
  ])
  assert_true(qe_exists15(f3).unwrap())
  // ∃x. (x^2>2) ∧ (x^2<3) ∧ (x>2)（空）
  let f4 = Formula15::And([
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Lt([rq_int(-3), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_one()])),
  ])
  assert_true(!qe_exists15(f4).unwrap())
  // 片段外（次數 3）被拒絕
  let f5 = Formula15::Atom(
    Atom15::Eq([rq_zero(), rq_zero(), rq_zero(), rq_int(1)]),
  )
  assert_true(!qe_fragment_ok15(f5))
  match qe_exists15(f5) {
    Err(_) => ignore(())
    Ok(_) => assert_true(false)
  }
  // 析取：x^2=2 ∨ x^2=3（在 √2 或 √3 成立）
  let f6 = Formula15::Or([
    Formula15::Atom(Atom15::Eq([rq_int(-2), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Eq([rq_int(-3), rq_zero(), rq_int(1)])),
  ])
  assert_true(qe_exists15(f6).unwrap())
  // 否定：¬(x^2+1<0) 恆真（x^2+1>=0 處處成立）
  let f7 = Formula15::Not(
    Formula15::Atom(Atom15::Lt([rq_int(1), rq_zero(), rq_int(1)])),
  )
  assert_true(qe_exists15(f7).unwrap())
  // Le/Ge：x^2-2<=0 在 [-√2,√2] 成立；x^2-2>=0 在 |x|>=√2 成立
  let f8 = Formula15::Atom(Atom15::Le([rq_int(-2), rq_zero(), rq_int(1)]))
  assert_true(qe_exists15(f8).unwrap())
  let f9 = Formula15::Atom(Atom15::Ge([rq_int(-2), rq_zero(), rq_int(1)]))
  assert_true(qe_exists15(f9).unwrap())
  // 常數公式
  assert_true(qe_exists15(Formula15::Const(true)).unwrap())
  assert_true(!qe_exists15(Formula15::Const(false)).unwrap())
}

///|
test "U1 憑證成立" {
  assert_true(qe_cert15().holds)
}

///|
test "QE 根分離預算耗盡不當作無解" {
  let huge = BigInt::from_int64(10000000000000000L)
  let delta = rq_ratio(BigInt::from_int(1), huge)
  let f = Formula15::And([
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_zero(), rq_one()])),
    Formula15::Atom(
      Atom15::Lt([rq_neg(rq_add(rq_int(2), delta)), rq_zero(), rq_one()]),
    ),
    Formula15::Atom(Atom15::Gt([rq_zero(), rq_one()])),
  ])
  match qe_exists15(f) {
    Err(_) => ignore(())
    Ok(_) => assert_true(false)
  }
}
