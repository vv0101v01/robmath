///|
/// 純 MoonBit SHA-256（FIPS 180-4）獨立套件。
///
/// 供主套件（`mbt/`）與工具鏈（`tools/`）共用同一份實作：
/// 主套件用它做第十三輪證明報告的**雜湊綁定**
/// （Phase 0 §1.4 缺陷 D 的修正）與知識圖／權重快照的來源摘要使用。
///
/// 為什麼自己寫而不引外部依賴：專案紀律要求 `mbt/`、`proof/`、`cli/`、
/// `tools/` 零 Python／外部套件；SHA-256 只有 64 輪常數與位元運算，
/// 以純 MoonBit 實作可同時供四後端（wasm / wasm-gc / js / native）使用。
/// 放在獨立 `sha256` 套件而非 `mbt/` 內部，是為了讓 `tools/` 無需匯入
/// 整個數學內核即可重用（避免 executable 依賴 80 支數學模組的建置成本）。

///
/// 正確性以 NIST 標準測試向量（空字串、"abc"、448-bit/896-bit 訊息）
/// 白箱釘死；另與系統 `sha256sum` 對照長文件摘要。

///|
/// 32 位元循環右移
fn sha256_rotr(x : UInt32, n : Int32) -> UInt32 {
  (x >> n) | (x << (32 - n))
}

///|
/// SHA-256 輪常數 K（前 64 個質數立方根小數部分）
let sha256_k : Array[UInt32] = [
  0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5, 0x3956C25B, 0x59F111F1, 0x923F82A4,
  0xAB1C5ED5, 0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3, 0x72BE5D74, 0x80DEB1FE,
  0x9BDC06A7, 0xC19BF174, 0xE49B69C1, 0xEFBE4786, 0x0FC19DC6, 0x240CA1CC, 0x2DE92C6F,
  0x4A7484AA, 0x5CB0A9DC, 0x76F988DA, 0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7,
  0xC6E00BF3, 0xD5A79147, 0x06CA6351, 0x14292967, 0x27B70A85, 0x2E1B2138, 0x4D2C6DFC,
  0x53380D13, 0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85, 0xA2BFE8A1, 0xA81A664B,
  0xC24B8B70, 0xC76C51A3, 0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070, 0x19A4C116,
  0x1E376C08, 0x2748774C, 0x34B0BCB5, 0x391C0CB3, 0x4ED8AA4A, 0x5B9CCA4F, 0x682E6FF3,
  0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208, 0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7,
  0xC67178F2,
]

///|
/// SHA-256 初始雜湊值（前 8 個質數平方根小數部分）
let sha256_iv : Array[UInt32] = [
  0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A, 0x510E527F, 0x9B05688C, 0x1F83D9AB,
  0x5BE0CD19,
]

///|
/// 處理單一 64-byte 區塊（就地更新 h）
fn sha256_block(h : Array[UInt32], block : Array[Byte], offset : Int32) -> Unit {
  let w : Array[UInt32] = Array::make(64, (0 : UInt32))
  for i = 0; i < 16; i = i + 1 {
    let b0 = block[offset + i * 4].to_int().reinterpret_as_uint()
    let b1 = block[offset + i * 4 + 1].to_int().reinterpret_as_uint()
    let b2 = block[offset + i * 4 + 2].to_int().reinterpret_as_uint()
    let b3 = block[offset + i * 4 + 3].to_int().reinterpret_as_uint()
    w[i] = (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
  }
  for i = 16; i < 64; i = i + 1 {
    let s0 = sha256_rotr(w[i - 15], 7) ^
      sha256_rotr(w[i - 15], 18) ^
      (w[i - 15] >> 3)
    let s1 = sha256_rotr(w[i - 2], 17) ^
      sha256_rotr(w[i - 2], 19) ^
      (w[i - 2] >> 10)
    w[i] = w[i - 16] + s0 + w[i - 7] + s1
  }
  let mut a = h[0]
  let mut b = h[1]
  let mut c = h[2]
  let mut d = h[3]
  let mut e = h[4]
  let mut f = h[5]
  let mut g = h[6]
  let mut hh = h[7]
  for i = 0; i < 64; i = i + 1 {
    let s1 = sha256_rotr(e, 6) ^ sha256_rotr(e, 11) ^ sha256_rotr(e, 25)
    let ch = (e & f) ^ ((e ^ (0xFFFFFFFF : UInt32)) & g)
    let t1 = hh + s1 + ch + sha256_k[i] + w[i]
    let s0 = sha256_rotr(a, 2) ^ sha256_rotr(a, 13) ^ sha256_rotr(a, 22)
    let maj = (a & b) ^ (a & c) ^ (b & c)
    let t2 = s0 + maj
    hh = g
    g = f
    f = e
    e = d + t1
    d = c
    c = b
    b = a
    a = t1 + t2
  }
  h[0] = h[0] + a
  h[1] = h[1] + b
  h[2] = h[2] + c
  h[3] = h[3] + d
  h[4] = h[4] + e
  h[5] = h[5] + f
  h[6] = h[6] + g
  h[7] = h[7] + hh
}

///|
/// 計算位元組序列的 SHA-256 摘要（原始 32 bytes）
pub fn sha256_bytes(data : Bytes) -> Bytes {
  let len = data.length()
  // 填充：0x80 + 0x00… 使長度 ≡ 56 (mod 64)，再接 64-bit 位元長度（大端）
  let pad_len = if len % 64 < 56 { 56 - len % 64 } else { 120 - len % 64 }
  let total = len + pad_len + 8
  let msg = Array::make(total, (0 : Byte))
  for i = 0; i < len; i = i + 1 {
    msg[i] = data[i]
  }
  msg[len] = (0x80 : Byte)
  let bit_len = len.to_uint64() * 8
  let hi32 = (bit_len >> 32).to_int()
  let mask32 : UInt64 = 0xFFFFFFFF
  let lo32 = (bit_len & mask32).to_int()
  for i = 0; i < 4; i = i + 1 {
    msg[total - 8 + i] = ((hi32 >> (24 - i * 8)) & 0xFF).to_byte()
    msg[total - 4 + i] = ((lo32 >> (24 - i * 8)) & 0xFF).to_byte()
  }
  let h = sha256_iv.copy()
  let blocks = total / 64
  for blk = 0; blk < blocks; blk = blk + 1 {
    sha256_block(h, msg, blk * 64)
  }
  let out : Array[Byte] = Array::make(32, (0 : Byte))
  for i = 0; i < 8; i = i + 1 {
    out[i * 4] = ((h[i] >> 24) & 0xFF).to_byte()
    out[i * 4 + 1] = ((h[i] >> 16) & 0xFF).to_byte()
    out[i * 4 + 2] = ((h[i] >> 8) & 0xFF).to_byte()
    out[i * 4 + 3] = (h[i] & 0xFF).to_byte()
  }
  Bytes::from_array(out)
}

///|
/// 十六進位小寫字元表
let sha256_hex_chars : Array[Char] = [
  '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f',
]

///|
/// 位元組序列 → 小寫十六進位字串
pub fn bytes_to_hex(b : Bytes) -> String {
  let sb = StringBuilder()
  for i = 0; i < b.length(); i = i + 1 {
    let v = b[i].to_int()
    sb.write_char(sha256_hex_chars[(v >> 4) & 0xF])
    sb.write_char(sha256_hex_chars[v & 0xF])
  }
  sb.to_string()
}

///|
/// 字串（UTF-8）→ SHA-256 十六進位摘要
pub fn sha256_hex(text : String) -> String {
  bytes_to_hex(sha256_bytes(@utf8.encode(text)))
}
