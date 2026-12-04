///|
/// 100–101：值參數化規格與運行時證書；公開結構可被建構，故消費前必須重新檢查。
pub(all) struct BoundedValueCert8 {
  value : Double
  limit : Double
}

///|
/// 使用值參數 limit 建立規格 0≤value≤limit；非靜態依賴型別。
pub fn certify_bounded8(
  value : Double,
  limit : Double,
) -> Result[BoundedValueCert8, String] {
  if !is_finite(value) ||
    !is_finite(limit) ||
    limit < 0.0 ||
    value < 0.0 ||
    value > limit {
    return Err("值不滿足參數化界限")
  }
  Ok({ value, limit, })
}

///|
/// 重新驗證後提取值；模擬型別擦除的語義，不宣稱零執行期成本。
pub fn extract_bounded8(cert : BoundedValueCert8) -> Result[Double, String] {
  match certify_bounded8(cert.value, cert.limit) {
    Ok(c) => Ok(c.value)
    Err(e) => Err(e)
  }
}

///|
/// 100：提取可執行的、由參數決定的規格判定器。
pub fn bounded_spec8(limit : Double, value : Double) -> Bool {
  certify_bounded8(value, limit) is Ok(_)
}

///|
/// 99：擦除只回傳資料，必須先驗證證書；不保證編譯器消除檢查或配置。
pub fn erase_certificate8(cert : BoundedValueCert8) -> Result[Double, String] {
  extract_bounded8(cert)
}
