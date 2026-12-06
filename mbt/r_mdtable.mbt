///|
/// L2 共用工具：Markdown 表格渲染器（Phase 0 自 `r_report.mbt` 拆出，
/// 解 SCC-2 七檔報告環）。
///
/// `MdTable` 是純排版工具，卻原本住在「總報告渲染器」`r_report.mbt` 裡，
/// 使得 `r_requirements`（L8a）與 `r_report{4,5,6,7,14}` 都必須反向引用
/// 總報告模組。搬進獨立的 `r_mdtable.mbt` 後，「排版 → 聚合 → 渲染」
/// 的單向依賴得以成立：`r_mdtable`(L2) ← `r_suite`(L8a) ← `r_report`(L8b)。

///|
/// 表格渲染器（Markdown）
pub(all) struct MdTable {
  headers : Array[String]
  rows : Array[Array[String]]
}

///|
pub fn MdTable::new(headers : Array[String]) -> MdTable {
  { headers, rows: [], }
}

///|
pub fn MdTable::add(self : MdTable, row : Array[String]) -> Unit {
  self.rows.push(row)
}

///|
pub fn MdTable::render(self : MdTable) -> String {
  let sb = StringBuilder()
  sb.write_string("|")
  for h in self.headers {
    sb.write_string(" " + h + " |")
  }
  sb.write_string("\n|")
  for _h in self.headers {
    sb.write_string("---|")
  }
  sb.write_string("\n")
  for r in self.rows {
    sb.write_string("|")
    for c in r {
      sb.write_string(" " + c.replace_all(old="|", new="&#124;") + " |")
    }
    sb.write_string("\n")
  }
  sb.to_string()
}

///|
/// 單條憑證 → 表格列（Phase 0 自 `r_report.mbt` 下沉：只依賴 `Cert` 與
/// 字串格式化，屬純 L2 工具；`r_report{4,5,6}` 的渲染器需要它）。
pub fn cert_row(tag : String, cert : Cert) -> Array[String] {
  [
    tag,
    cert.note,
    fmt_fixed(cert.slack, 6),
    if cert.holds {
      "✓"
    } else {
      "✗"
    },
  ]
}

///|
/// 把 `(標籤, 憑證)` 清單攤成表格（第 5/6/7 輪報告共用，避免重複碼）。
/// 與 `cert_row` 一併下沉後，`r_report{4,5,6,7}` 不再反向依賴 `r_report`。
pub fn table_extension_fn(items : Array[(String, Cert)]) -> MdTable {
  let t = MdTable::new(["領域", "定理／性質", "裕度", "狀態"])
  for item in items {
    t.add(cert_row(item.0, item.1))
  }
  t
}
