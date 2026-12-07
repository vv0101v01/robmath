///|
/// 第十五輪 U2（微分不變量 SOS 驗證）驗收。

///|
test "李導數 → SDP 問題轉換" {
  let x = QPoly14::variable(2, 0)
  let y = QPoly14::variable(2, 1)
  let v = x.mul(x).add(y.mul(y))
  let f1 = x.scale(rq_int(-1))
  let f2 = x.sub(y)
  match lie_neg_sdp15(v, [f1, f2]) {
    Some(problem) => {
      // 基應為 [x, y]（次數恰 1）
      assert_eq(problem.basis.length(), 2)
      // p = 2x^2 - 2xy + 2y^2
      assert_eq(problem.p.length(), 3)
    }
    None => assert_true(false)
  }
}

///|
test "微分不變量：Clarabel 管線驗證" {
  assert_true(lie_cert15().holds)
}

///|
test "非二維系統回 None" {
  let x = QPoly14::variable(3, 0)
  let v = x.mul(x)
  let f = [x, x, x]
  match lie_neg_sdp15(v, f) {
    Some(_) => assert_true(false)
    None => assert_true(true)
  }
}
