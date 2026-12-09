///|
/// 第十二輪整體驗收：13 條方法憑證全部成立、與 `suite_stats` 對帳、
/// 且三張報告表（限制對照／未打通清單／API）皆可由程式產生。
test "第十二輪 13 條方法憑證全過" {
  let methods = round12_methods()
  assert_eq(methods.length(), 13)
  for item in methods {
    assert_true(item.1.holds)
  }
}

///|
test "第十二輪報告表格可產生且不含空列" {
  let lim = table_limitations12()
  assert_eq(lim.headers.length(), 5)
  assert_eq(lim.rows.length(), 11) // 第 2–11 回合共 11 列
  let un = table_unresolved12()
  assert_eq(un.rows.length(), 6)
  let api = table_api12()
  assert_true(api.rows.length() >= 20)
  let rep = render_report12(UnverifiedCache)
  assert_true(rep.has_prefix("# 第十二輪報告"))
  // render_report12 內部已執行一次 suite_stats，直接對帳 344/360（不重複重跑第二次）
  assert_true(rep.contains("344/360"))
  // 報告必須明說「未打通」而非宣稱全部解除
  assert_true(rep.contains("仍未打通的事項"))
  assert_true(rep.contains("U1"))
}

///|
test "第十二輪：未打通項必須誠實列出（不可漂移）" {
  let un = table_unresolved12()
  let mut found_sturm = false
  let mut found_float = false
  for row in un.rows {
    if row[1].contains("量詞消去") {
      found_sturm = true
    }
    if row[1].contains("形式化") {
      found_float = true
    }
  }
  assert_true(found_sturm)
  assert_true(found_float)
}
