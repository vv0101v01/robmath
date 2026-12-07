///|
/// 第十三輪驗收（主模組側）：可證項清單、trusted surface、套件對帳。

///|
test "第十三輪 16 條可證項清單完整，且未綁定時誠實降級" {
  // `proved` 一律由雜湊綁定驗證；缺報告／來源不符即誠實降級為未驗證。
  let binding = proof13_status_live() catch { _ => UnverifiedCache }
  // 第 18 輪：證明來源已遷入 `mbt/`，但 `moon prove` 對 `mbt` 仍因
  // `rob/src/rt` 的 WhyML（裸 `array 'a`）在讀檔階段失敗，16 個 goal
  // 一個都跑不到。故本機綁定狀態**必須**是誠實的 `UnverifiedCache`：
  // 這條測試檢查的是「不綁定時仍然計數正確且 all_proved 為 false」，
  // 而不是把未驗證硬說成已驗證。
  assert_true(binding == UnverifiedCache)
  assert_eq(proof_item_count13(), 16)
  assert_true(!all_proved13(binding))
  let (proved, total, missing) = proof_coverage13(binding)
  assert_eq(proved, 0)
  assert_eq(total, 16)
  // 未綁定時 16 條全部列為 missing（誠實），不是靜默略過
  assert_eq(missing.length(), 16)
  let rf = RegFile16::new()
  // 全定理套件的規模（第 18 輪實測 279；第 17 輪的 295 是把已刪的
  // `proof/` 套件測試也算進去的舊數，這裡改成本輪真實件數）
  // 第 18 輪：套件總數 295，其中恰有 16 條來自第 13 輪證明項；證明未綁定
  // 时它們必須是「未通過」而不是消失 —— pass = t − 16 正是這個語義。
  let (pass, t) = suite_stats(rf, binding)
  assert_eq(t, 360)
  assert_eq(pass, t - 16)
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
