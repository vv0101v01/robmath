///|
/// 第十五輪 U4（格 LLL）驗收：歸約、憑證驗證、拒絕未歸約基。

///|
test "LLL 歸約 + 四項驗證" {
  let basis : RQMat14 = [[rq_int(6), rq_zero()], [rq_int(3), rq_int(4)]]
  match lll_reduce15(basis) {
    Ok((reduced, u)) => {
      assert_true(lll_verify15(basis, reduced, u))
      // 輸入基不可被 mutate（深拷貝）
      assert_true(rq_eq(basis[0][0], rq_int(6)))
      assert_true(rq_eq(basis[1][0], rq_int(3)))
    }
    Err(_) => assert_true(false)
  }
}

///|
test "未歸約基被拒絕" {
  let bad : RQMat14 = [[rq_int(10), rq_zero()], [rq_int(9), rq_int(1)]]
  assert_true(!lll_verify15(bad, bad, rq_eye15(2)))
}

///|
test "錯誤的 U 被拒絕" {
  let basis : RQMat14 = [[rq_int(6), rq_zero()], [rq_int(3), rq_int(4)]]
  match lll_reduce15(basis) {
    Ok((reduced, _u)) =>
      // 用單位矩陣冒充（B' != U·B）
      assert_true(!lll_verify15(basis, reduced, rq_eye15(2)))
    Err(_) => assert_true(false)
  }
}

///|
test "U4 憑證成立" {
  assert_true(lll_cert15().holds)
}

///|
test "LLL 拒絕有理但非整數的變換與錯誤維度" {
  let half = rq_half()
  let basis : RQMat14 = [[half, rq_zero()], [rq_zero(), rq_int(2)]]
  let reduced = rq_eye15(2)
  let u : RQMat14 = [[rq_int(2), rq_zero()], [rq_zero(), half]]
  assert_true(!lll_verify15(basis, reduced, u))
  assert_true(!lll_verify15(basis, [[], []], u))
  match lll_reduce15([[rq_zero()]]) {
    Err(_) => ignore(())
    Ok(_) => assert_true(false)
  }
}

///|
test "LLL 多維重計 μ" {
  let b : RQMat14 = [
    [rq_int(1), rq_int(0), rq_int(0)],
    [rq_int(1), rq_int(2), rq_int(0)],
    [rq_int(2), rq_int(5), rq_int(1)],
  ]
  match lll_reduce15(b) {
    Ok((r, u)) => assert_true(lll_verify15(b, r, u))
    Err(_) => assert_true(false)
  }
}
