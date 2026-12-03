///|
/// 核心層測試：以「四原子分布」（Dougherty–Freiling–Zeger 的最小 Ingleton 反例）
/// 驗證熵向量代數能『算出』非 Shannon 型現象，而不是把它們當公理寫死。
fn dfz4() -> SumEv {
  // atoms: 0000, 1111, 0101, 0110 with weights .35 .35 .15 .15
  // 注意：變數順序固定 A,B,C,D ↔ 位元 0,1,2,3
  let atoms : Array[Int32] = [0b0000, 0b1111, 0b1010, 0b0110]
  let ws : Array[Double] = [0.35, 0.35, 0.15, 0.15]
  SumEv::from_atoms(4, atoms, ws).unwrap()
}

///|
test "core: fmt_fixed 邊界" {
  assert_eq(fmt_fixed(3.14159, 3), "3.142")
  assert_eq(fmt_fixed(-0.5, 2), "-0.50")
  assert_eq(fmt_fixed(2.0, 0), "2")
  assert_eq(fmt_fixed(0.0, 4), "0.0000")
  assert_eq(fmt_fixed(-1.00049, 4), "-1.0005")
}

///|
test "core: SumEv 邊際熵與已知值一致" {
  let ev = dfz4()
  // H(A)=H(B)=0.934068055375491, H(C)=H(D)=1, H(AB)=1.5812908992306927
  assert_true(near(ev.entropy(0b0001), 0.934068055375491, 1.0e-9))
  assert_true(near(ev.entropy(0b0010), 0.934068055375491, 1.0e-9))
  assert_true(near(ev.entropy(0b0100), 1.0, 1.0e-12))
  assert_true(near(ev.entropy(0b0011), 1.5812908992306927, 1.0e-9))
  assert_true(near(ev.entropy(0b1111), 1.8812908992306925, 1.0e-9))
}

///|
test "core: 鏈式法則在任意分布上恆成立" {
  let ev = dfz4()
  assert_true(ev.chain_residual(0b0001, 0b0110) <= 1.0e-12)
  assert_true(ev.chain_residual3(0b0001, 0b0010, 0b1100) <= 1.0e-12)
}

///|
test "core: Ingleton 差為負（Shannon 錐外的見證）" {
  let ev = dfz4()
  let d = ev.ingleton_diff(0b0001, 0b0010, 0b0100, 0b1000)
  assert_true(d < 0.0)
  assert_true(near(d, -0.16813611075098178, 1.0e-9))
  let score = ev.ingleton_score(0b0001, 0b0010, 0b0100, 0b1000)
  assert_true(near(score, -0.08937273380726866, 1.0e-9))
}

///|
test "core: Zhang–Yeung 非 Shannon 型不等式裕度非負" {
  let ev = dfz4()
  let slack = ev.zhang_yeung_slack(0b0001, 0b0010, 0b0100, 0b1000)
  assert_true(slack >= -1.0e-9)
  assert_true(near(slack, 1.247222843855201, 1.0e-9))
}

///|
test "core: RNG 可重現且落在區間內" {
  let a = Rng::new(42UL)
  let b = Rng::new(42UL)
  for k = 0; k < 8; k = k + 1 {
    assert_eq(a.next_u64(), b.next_u64())
  }
  let c = Rng::new(7UL)
  for k = 0; k < 100; k = k + 1 {
    let u = c.next_double()
    assert_true(u >= 0.0 && u < 1.0)
  }
}

///|
test "core: Cert 串接與行輸出" {
  let c1 = Cert::with_slack(0.5, "A")
  let c2 = Cert::with_slack(-0.1, "B")
  let c = cert_and(c1, c2)
  assert_false(c.holds)
  assert_true(near(c.slack, -0.1, 1.0e-12))
  assert_true(c.line().has_prefix("FAIL|"))
}
