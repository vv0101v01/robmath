///|
/// 第十五輪 U6（Clarabel SDP）驗收：有理重構、精確修復、完整管線、
/// JSON 匯出入，以及**獨立於憑證的**直接斷言。

///|
test "有理重構：連分數漸近分數" {
  let d10 = BigInt::from_int(10)
  let d1000 = BigInt::from_int(1000)
  // 0.5 -> 1/2；1/3 的浮點近似 -> 1/3（分母上限夠大時）
  assert_true(
    rq_eq(
      rq_approx_double(0.5, d10),
      rq_ratio(BigInt::from_int(1), BigInt::from_int(2)),
    ),
  )
  assert_true(
    rq_eq(
      rq_approx_double(0.3333333333333333, d1000),
      rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
    ),
  )
  // 負數
  assert_true(
    rq_eq(
      rq_approx_double(-0.25, d10),
      rq_ratio(BigInt::from_int(-1), BigInt::from_int(4)),
    ),
  )
  // 整數
  assert_true(rq_eq(rq_approx_double(2.0000000001, d10), rq_int(2)))
  // 0
  assert_true(rq_eq(rq_approx_double(0.0, d10), rq_zero()))
  // 非有限 -> 0
  assert_true(rq_eq(rq_approx_double(1.0e300 * 1.0e300, d10), rq_zero()))
}

///|
test "等式系統：係數守恆的精確線性約束" {
  let problems = sdp_problems15()
  let p1 = problems[0].1
  let (e_mat, b_vec) = sdp_equalities15(p1)
  // P1: Q00=1, 2Q01=0, Q11+2Q02=2, 2Q12=0, Q22=1 -> 5 條等式
  assert_eq(e_mat.length(), 5)
  // 真 Gram 矩陣 diag(1,2,1) 必須滿足 E q = b（向量化順序 [Q00,Q01,Q11,Q02,Q12,Q22]）
  let qvec = [rq_int(1), rq_zero(), rq_int(2), rq_zero(), rq_zero(), rq_int(1)]
  for row_i = 0; row_i < e_mat.length(); row_i = row_i + 1 {
    let mut acc = rq_zero()
    for j = 0; j < qvec.length(); j = j + 1 {
      acc = rq_add(acc, rq_mul(e_mat[row_i][j], qvec[j]))
    }
    assert_true(rq_eq(acc, b_vec[row_i]))
  }
}

///|
test "精確線性求解：高斯消去" {
  // 2x + y = 5, x - y = 1  ->  x=2, y=1
  let e = [[rq_int(2), rq_int(1)], [rq_int(1), rq_int(-1)]]
  let d = [rq_int(5), rq_int(1)]
  match rq_solve_linear15(e, d) {
    Ok(sol) => {
      assert_true(rq_eq(sol[0], rq_int(2)))
      assert_true(rq_eq(sol[1], rq_int(1)))
    }
    Err(_) => assert_true(false)
  }
  // 不一致系統：x + y = 1, x + y = 2
  let e2 = [[rq_int(1), rq_int(1)], [rq_int(1), rq_int(1)]]
  let d2 = [rq_int(1), rq_int(2)]
  match rq_solve_linear15(e2, d2) {
    Ok(_) => assert_true(false)
    Err(_) => assert_true(true)
  }
}

///|
test "完整管線：五題 Clarabel 候選全部精確驗證通過" {
  let problems = sdp_problems15()
  assert_eq(problems.length(), 5)
  for item in problems {
    let (_name, problem, q_double) = item
    let sol = SdpSolution15::{
      status: "Solved",
      q: q_double,
      t: 1.0,
      r_prim: 1.0e-9,
      r_dual: 1.0e-9,
      iterations: 5,
    }
    let (q, verified) = sdp_round_and_verify15(problem, sol)
    assert_true(verified)
    // 驗證通過的矩陣必須真的通過 sos_verify12（獨立複驗）
    assert_true(sdp_verify15(problem, q))
  }
}

///|
test "完整管線：非 Solved 狀態直接拒絕" {
  let problems = sdp_problems15()
  let (_name, problem, q_double) = problems[0]
  let sol = SdpSolution15::{
    status: "PrimalInfeasible",
    q: q_double,
    t: 0.0,
    r_prim: 0.0,
    r_dual: 0.0,
    iterations: 0,
  }
  let (_q, verified) = sdp_round_and_verify15(problem, sol)
  assert_true(!verified)
}

///|
test "JSON 匯出入往返" {
  let problems = sdp_problems15()
  let p1 = problems[0].1
  let text = sdp_export15(p1)
  // 匯出格式：basis 與 p 係數（[i,j,num,den]）
  assert_true(text.contains("\"basis\""))
  assert_true(text.contains("\"p\""))
  assert_true(text.contains("[4,0,1,1]"))
  // 匯入：用橋接器實際輸出的 JSON 形狀
  let sol_text = "{\"status\": \"Solved\", \"Q\": [[1.0, 0.0], [0.0, 2.0]], " +
    "\"t\": 1.0, \"r_prim\": 1e-9, \"r_dual\": 1e-9, \"iterations\": 5}"
  match sdp_import15(sol_text) {
    Ok(sol) => {
      assert_eq(sol.status, "Solved")
      assert_eq(sol.q.length(), 2)
      assert_true(sol.q[1][1] == 2.0)
      assert_eq(sol.iterations, 5)
    }
    Err(_) => assert_true(false)
  }
  // 壞 JSON 必須被拒絕
  match sdp_import15("not json") {
    Ok(_) => assert_true(false)
    Err(_) => assert_true(true)
  }
}

///|
test "Motzkin（非 SOS）：任何候選都必須被拒" {
  // Motzkin 多項式 x^4 y^2 + x^2 y^4 + 1 - 3x^2 y^2 是 PSD 但非 SOS。
  // 驗證器必須拒絕任何候選（不存在精確 PSD Gram 矩陣）。
  let motzkin = SdpProblem15::{
    basis: [
      (0, 0),
      (1, 0),
      (0, 1),
      (2, 0),
      (1, 1),
      (0, 2),
      (3, 0),
      (2, 1),
      (1, 2),
      (0, 3),
    ],
    p: [
      (4, 2, rq_int(1)),
      (2, 4, rq_int(1)),
      (0, 0, rq_int(1)),
      (2, 2, rq_int(-3)),
    ],
  }
  // 假候選：單位矩陣（滿足常數項但不滿足其餘係數）
  let fake = SdpSolution15::{
    status: "Solved",
    q: [
      [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      [0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      [0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      [0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      [0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0],
      [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0],
      [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0],
      [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0],
      [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
    ],
    t: 0.0,
    r_prim: 0.0,
    r_dual: 0.0,
    iterations: 0,
  }
  let (_q, verified) = sdp_round_and_verify15(motzkin, fake)
  assert_true(!verified)
}

///|
test "U6 憑證成立" {
  let c = sdp_cert15()
  assert_true(c.holds)
}

///|
test "PSD 拒絕非對稱及非方陣" {
  assert_true(!rq_psd12([[rq_one(), rq_int(2)], [rq_zero(), rq_one()]]))
  assert_true(!rq_psd12([[rq_one()], [rq_zero(), rq_one()]]))
}

///|
test "SDP 問題匯入保留超過 2^53 的整數並拒絕非整數" {
  let text = "{\"basis\":[[1,0]],\"p\":[[2,0,9007199254740993,7]]}"
  match sdp_problem_import15(text) {
    Ok(p) => {
      let expected = BigInt::from_int64(9007199254740993L)
      assert_true(rq_eq(p.p[0].2, rq_ratio(expected, BigInt::from_int(7))))
    }
    Err(_) => assert_true(false)
  }
  match sdp_problem_import15("{\"basis\":[[1.5,0]],\"p\":[]}") {
    Err(_) => ignore(())
    Ok(_) => assert_true(false)
  }
  match sdp_problem_import15("{\"basis\":[[1,0]],\"p\":[[2,0,1,0]]}") {
    Err(_) => ignore(())
    Ok(_) => assert_true(false)
  }
}
