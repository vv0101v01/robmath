///|
/// 第十五輪 U5（超冪序列模型）驗收。

///|
test "序列求值" {
  assert_true(rq_eq(seq_eval15(Seq15::Id, 5), rq_int(5)))
  assert_true(rq_eq(seq_eval15(Seq15::Sq, 3), rq_int(9)))
  assert_true(rq_eq(seq_eval15(Seq15::Alt, 0), rq_one()))
  assert_true(rq_eq(seq_eval15(Seq15::Alt, 1), rq_int(-1)))
  assert_true(
    rq_eq(
      seq_eval15(Seq15::Inv, 3),
      rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    ),
  )
}

///|
test "超冪環律（最終一致）" {
  let a = Seq15::Id
  let b = Seq15::Sq
  let c = Seq15::Inv
  assert_true(
    hyper_eq15(Seq15::Add(Seq15::Add(a, b), c), Seq15::Add(a, Seq15::Add(b, c))),
  )
  assert_true(
    hyper_eq15(Seq15::Mul(Seq15::Mul(a, b), c), Seq15::Mul(a, Seq15::Mul(b, c))),
  )
}

///|
test "無窮小與無窮大" {
  assert_true(
    hyper_infinitesimal15(
      Seq15::Inv,
      rq_ratio(BigInt::from_int(1), BigInt::from_int(100)),
    ),
  )
  assert_true(!hyper_eq15(Seq15::Inv, Seq15::Const(rq_zero())))
  assert_true(hyper_unlimited15(Seq15::Id, rq_int(50)))
  // [n] 不是無窮小
  assert_true(
    !hyper_infinitesimal15(
      Seq15::Id,
      rq_ratio(BigInt::from_int(1), BigInt::from_int(100)),
    ),
  )
}

///|
test "U5 憑證成立" {
  assert_true(ultra_cert15().holds)
}
