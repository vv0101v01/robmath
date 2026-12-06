///|
/// 第十三輪驗收（主模組側）：可證項清單、trusted surface、套件對帳。

///|
test "第十三輪 16 條可證項全部標記已證且納入套件統計" {
  assert_eq(proof_item_count13(), 16)
  assert_true(all_proved13())
  let (proved, total, missing) = proof_coverage13()
  assert_eq(proved, 16)
  assert_eq(total, 16)
  assert_eq(missing.length(), 0)
  let rf = RegFile16::new()
  let (pass, t) = suite_stats(rf)
  assert_eq(pass, t)
  assert_eq(t, 260)
}

///|
test "第十三輪 trusted surface 必須誠實列出溢位與浮點缺口" {
  let ts = trusted_surface13()
  assert_eq(ts.length(), 5)
  let mut mentions_overflow = false
  let mut mentions_float = false
  for pair in ts {
    if pair.1.contains("溢位") {
      mentions_overflow = true
    }
    if pair.1.contains("IEEE-754") {
      mentions_float = true
    }
  }
  assert_true(mentions_overflow)
  assert_true(mentions_float)
}
