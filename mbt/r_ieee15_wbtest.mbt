///|
/// 第十五輪 U3（IEEE-754 精確驗證）驗收。

///|
test "鄰接性：next/prev 互逆且嚴格單調" {
  assert_true(ieee_adjacent15())
}

///|
test "對外包絡：DIv12 包住精確結果" {
  assert_true(ieee_outward15())
}

///|
test "誤差定理：相對誤差 ≤ 2^-53" {
  assert_true(ieee_error_bound15())
}

///|
test "U3 憑證成立" {
  assert_true(ieee_cert15().holds)
}
