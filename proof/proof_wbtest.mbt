///|
/// 第十三輪：**執行期交叉驗證** `moon prove` 所證的同一批恆等式。
///
/// 形式證明（Why3 + Z3/CVC5）與隨機/邊界執行測試是兩條獨立證據鏈；
/// 兩者都必須通過才算「已驗證」。

///|
test "proof13：等差求和 2·(1+…+n) = n(n+1)" {
  for n in [0, 1, 2, 3, 7, 10, 50, 100] {
    let s = arith_sum(n)
    assert_eq(2 * s, n * (n + 1))
  }
}

///|
test "proof13：三次封閉式 3·Σi(i+1) = n(n-1)(n+1)" {
  for n in [0, 1, 2, 4, 9, 20] {
    let s = sum_products(n)
    assert_eq(3 * s, n * (n - 1) * (n + 1))
  }
}

///|
test "proof13：等比部分和非負、Bernoulli 下界" {
  for r in [1, 2, 3] {
    for n in [0, 1, 5, 10] {
      assert_true(geom_partial_sum(r, n) >= 0)
    }
  }
  for x in [-1, 0, 1, 2, 5] {
    for n in [0, 1, 3, 6] {
      let q = bernoulli(x, n)
      assert_true(q >= 1 + n * x)
    }
  }
}

///|
test "proof13：二分查找與線性搜尋結果一致" {
  let xs : FixedArray[Int32] = [1, 3, 5, 7, 9, 11]
  for idx in [0, 1, 2, 3, 4, 5] {
    let key = xs[idx]
    assert_eq(binary_search(xs, key), idx)
    assert_eq(linear_search(xs, key), idx)
  }
  let miss : FixedArray[Int32] = [1, 3, 5]
  assert_eq(binary_search(miss, 4), -1)
  assert_eq(linear_search(miss, 4), -1)
}

///|
test "proof13：陣列最大值、中點與誤差界" {
  let xs : FixedArray[Int32] = [-5, 12, 7, 12, 0]
  assert_eq(array_max(xs), 12)
  for (lo, hi) in [(0, 10), (-7, 3), (5, 5), (0, 1)] {
    let mid = midpoint(lo, hi)
    assert_true(mid >= lo && mid <= hi)
    for x in [lo, hi, (lo + hi) / 2] {
      assert_true(midpoint_error(lo, hi, x))
    }
  }
}

///|
test "proof13：AM-GM／Cauchy／三角不等式／除法重組" {
  for a in [-4, -1, 0, 1, 3, 9] {
    for b in [-7, -2, 0, 5, 8] {
      assert_true(amgm(a, b))
      assert_true(tri(a, b))
    }
  }
  for (a, b, c, d) in [(1, 2, 3, 4), (-1, 5, 2, -3), (0, 0, 0, 0)] {
    assert_true(cauchy2(a, b, c, d))
  }
  for a in [0, 1, 7, 100, 12345] {
    for b in [1, 2, 3, 7, 11] {
      assert_true(div_mod_recompose(a, b))
    }
  }
  assert_eq(mult_pow(3, 4), 81)
  assert_eq(mult_pow(5, 0), 1)
}

///|
test "proof13：二分步數非負且不超過初始跨度的對數量級" {
  for (lo, hi) in [(0, 1), (0, 8), (0, 1000), (-50, 50)] {
    let c = bisect_steps(lo, hi)
    assert_true(c >= 0)
    let mut span = hi - lo
    let mut bound = 0
    while span > 0 {
      span = span / 2
      bound = bound + 1
    }
    assert_true(c <= bound)
  }
}
