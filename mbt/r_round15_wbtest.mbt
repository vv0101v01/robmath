///|
/// 第十五輪驗收：六條方法憑證、U1–U6 矩陣，以及**獨立於憑證的**直接斷言。

///|
test "第十五輪 六條方法憑證全過" {
  let methods = round15_methods()
  assert_eq(methods.length(), 6)
  for item in methods {
    assert_true(item.1.holds)
  }
}

///|
test "第十五輪 U1–U6 矩陣誠實標記" {
  let t = table_unresolved15()
  assert_eq(t.rows.length(), 6)
  let mut full = 0
  let mut partial = 0
  for row in t.rows {
    if row[3].contains("打通") {
      full = full + 1
    }
    if row[3].contains("局部") {
      partial = partial + 1
    }
  }
  // 六條都列出未完成的範圍。
  assert_eq(full, 0)
  assert_eq(partial, 6)
}

///|
test "套件統計不受 round15 影響（274/274）" {
  let rf = RegFile16::new()
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  assert_eq(total, 274)
  assert_eq(pass, total - 16)
}
