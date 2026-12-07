///|
/// L8a 聚合層：定理套件統計與擴充層定理清單（Phase 0 自 `r_report.mbt`
/// 拆出，解 SCC-2）。
///
/// `suite_stats` 需要聚合 L3–L7 各層的 `(label, Cert)` 清單（含
/// `proof_items13` 的 E4 機械證明項），與「把表格畫成 Markdown」是
/// 兩件事。分離後 `r_report.mbt` 只負責敘事渲染，不再被
/// `r_report{4,5,6,7,14}` 反向引用。

///|
/// 定理套件統計：回傳 (通過數, 總數)。
///
/// `binding` 是第十三輪形式證明的**雜湊綁定狀態**（Phase 0 缺陷 D 修正）。
/// 只有 `BoundToSource` 時 16 條 `moon prove` 契約才計入通過；若證明來源
/// 已變更（`StaleHash`）或本機未重跑（`UnverifiedCache`），總數不變、
/// 通過數不計，套件統計會誠實呈現「證據未驗證」。
pub fn suite_stats(rf : RegFile16, binding : ProofBinding) -> (Int32, Int32) {
  // Phase 2 減債：原本 13 段重複迴圈收斂為 `extension_items` 單一資料源。
  // 總數 = 80 表格列 + 180 擴充項 + 16 第十三輪 E4 契約 = 276
  let mut total = 0
  let mut pass = 0
  for r in table_theorems(rf) {
    total = total + 1
    if r[3] == "✓" {
      pass = pass + 1
    }
  }
  for item in extension_items(rf, binding) {
    total = total + 1
    if item.1.holds {
      pass = pass + 1
    }
  }
  (pass, total)
}

///|
/// 所有擴充層定理（資料驅動彙總；Phase 2 減債）。
/// 每一輪新增定理時**只改這裡**，`suite_stats` 與文件生成自動跟上。
pub fn extension_items(
  rf : RegFile16,
  binding : ProofBinding,
) -> Array[(String, Cert)] {
  let out : Array[(String, Cert)] = []
  for x in extension_theorems(rf) {
    out.push(x)
  }
  for x in extension_theorems3(rf) {
    out.push(x)
  }
  for x in extension_theorems4(rf) {
    out.push(x)
  }
  for x in extension_theorems5(rf) {
    out.push(x)
  }
  for x in extension_theorems6(rf) {
    out.push(x)
  }
  for x in round12_methods() {
    out.push(x)
  }
  for x in extension_theorems7(rf) {
    out.push(x)
  }
  for x in round8_examples(rf) {
    out.push(x)
  }
  for x in round9_examples(rf) {
    out.push(x)
  }
  for x in round10_examples(rf) {
    out.push(x)
  }
  for x in round11_examples(rf) {
    out.push(x)
  }
  for x in round14_methods() {
    out.push(x)
  }
  for x in round16_examples(rf) {
    out.push(x)
  }
  // 合併（keep-both）：第 16 輪實作族 65 條憑證 + 第 17 輪三組案例。
  //（13 條方法 M25–M37＋37 條動力學＋15 條深度定理）＋ 17 輪的
  //  8 條主案例、8 條自適應、8 條排程。
  for x in round16_methods() {
    out.push(x)
  }
  for x in round16_all_certs() {
    out.push(x)
  }
  for x in round16_deep_certs() {
    out.push(x)
  }
  for x in round17_examples(rf, binding) {
    out.push(x)
  }
  for x in round17_adapt_examples(rf, binding) {
    out.push(x)
  }
  for x in round17_sched_examples(rf, binding) {
    out.push(x)
  }
  // 第十三輪：proof_items13 轉成 (name, Cert) 統一記帳；
  // 未綁定時 proved=false ⇒ Cert::fail ⇒ 不計通過（誠實計數）。
  for item in proof_items13(binding) {
    let c = if item.proved {
      Cert::ok(item.name)
    } else {
      Cert::fail(item.name, [1.0])
    }
    out.push((item.name, c))
  }
  out
}
