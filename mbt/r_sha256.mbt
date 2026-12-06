///|
/// L2 介面：SHA-256（實作在獨立 `sha256` 套件，`tools/` 共用同一份）。
///
/// 本檔只做薄轉發，讓 `mbt/` 內部的雜湊綁定程式碼維持同一匯入慣例，
/// 並在四後端測試中一併驗證（NIST 向量見 `r_sha256_wbtest.mbt`）。

///|
/// 位元組序列 → SHA-256 原始摘要
pub fn sha256_bytes(data : Bytes) -> Bytes {
  @sha256.sha256_bytes(data)
}

///|
/// 位元組序列 → 小寫十六進位
pub fn bytes_to_hex(b : Bytes) -> String {
  @sha256.bytes_to_hex(b)
}

///|
/// 字串（UTF-8）→ SHA-256 十六進位摘要
pub fn sha256_hex(text : String) -> String {
  @sha256.sha256_hex(text)
}
