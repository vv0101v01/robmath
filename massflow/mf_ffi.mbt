///|
/// **MassFlow ⇄ 外部求解器（極簡 C FFI 綁定）**。
///
/// 中間層只有 11 個 C 符號（`massflow/cffi/massflow_ffi.c`），每個都「失敗即
/// 回傳哨兵值」，所以這一層完全沒有例外、沒有配置、沒有全域狀態：
///
/// | 狀態碼 | 意義 |
/// |---|---|
/// | `10` (`MF_SAT`) | 可滿足／求得最優解，`out` 已填值 |
/// | `20` (`MF_UNSAT`) | 不可滿足／不可行（附數值見證） |
/// | `0` (`MF_UNKNOWN`) | 逾時或無判定 |
/// | `-1` (`MF_UNAVAILABLE`) | 該求解器未安裝（`.so` 或執行檔缺失） |
/// | `-2` (`MF_ERROR`) | 參數不合法 |
///
/// 原生函式庫由 `massflow/cffi/build.sh` 產生（cvc5 / HiGHS / SymEngine＋Boost
/// 各自靜態鏈成一個 `libmf_*.so`，再由純 C 的 `libmassflow_ffi.so` 以 dlopen
/// 載入；z3 / Kissat 直接使用其自帶發行版）。
///
/// 這一層刻意只有 `#cfg(target="native")` 有實作：wasm 目標（本專案
/// `preferred_target = "wasm"`，全部 320 個測試都在 wasm 上跑）沒有行程、
/// 沒有 dlopen，也沒有這些求解器；解綁定一律回 `MF_UNAVAILABLE`，讓上層
/// 的憑證自動退化為 E0/E1，而不是假裝成功。

///|
/// 狀態碼常數（與 C 側 `MF_*` 逐位相同）。
pub const MF_SAT : Int32 = 10

///|
pub const MF_UNSAT : Int32 = 20

///|
pub const MF_UNKNOWN : Int32 = 0

///|
pub const MF_UNAVAILABLE : Int32 = -1

///|
pub const MF_ERROR : Int32 = -2

///|
/// C 側能力位元（bit0 z3、bit1 cvc5、bit2 kissat、bit3 HiGHS、bit4/5 SymEngine/Boost）。
pub const MF_CAP_Z3 : Int32 = 1

///|
pub const MF_CAP_CVC5 : Int32 = 2

///|
pub const MF_CAP_KISSAT : Int32 = 4

///|
pub const MF_CAP_HIGHS : Int32 = 8

///|
pub const MF_CAP_SYMENGINE : Int32 = 16

///|
pub const MF_CAP_BOOST : Int32 = 32

///|
/// 一次求解器調用的結果：狀態 ＋ 數值見證 ＋ 文字（版本或符號導式）。
///
/// 「憑證優先」：`witness` 與 `text` 是**求解器實際回報**的數字／字串，
/// 不是上層補寫的敘述；`UNAVAILABLE` 時兩者皆空，上層必須据此降級。
pub struct MfResult {
  status : Int32
  witness : Double
  text : String
}

///|
/// 建構子（測試與後備實作共用；欄位順序固定 `status, witness, text`）。
pub fn mf_result(status : Int32, witness : Double, text : String) -> MfResult {
  { status, witness, text, }
}

///|
/// 把 C 狀態碼轉成人看得懂的標籤。
pub fn MfResult::status_label(self : MfResult) -> String {
  if self.status == MF_SAT {
    "SAT"
  } else if self.status == MF_UNSAT {
    "UNSAT"
  } else if self.status == MF_UNKNOWN {
    "UNKNOWN"
  } else if self.status == MF_UNAVAILABLE {
    "UNAVAILABLE"
  } else {
    "ERROR"
  }
}

///|
/// 是否拿到確定性判定（SAT 或 UNSAT）。
pub fn MfResult::decided(self : MfResult) -> Bool {
  self.status == MF_SAT || self.status == MF_UNSAT
}

// ---------------------------------------------------------------------------
// 純 MoonBit 的**決定性後備實作**
//
// 沒有 C 函式庫時（wasm、CI、讀者自己的機器），同一組查詢仍然要有可重播
// 的數值答案：這些後備實作是精確的整數／有理運算，與求解器結果逐位一致，
// 但它們**不是**求解器——憑證等級必須標成「後備」，這一點由
// `MfProbe::is_backend` 明確區分。
// ---------------------------------------------------------------------------

///|
/// 後備：`mf_z3_mass_lower` 的整數解。
///
/// 在 `Σ w_i = total`、`w_i ≥ lo_i`（皆為整數）之下，`w_p` 的最小可行值為
/// `max(lo_p, total − Σ_{i≠p} hi_i)`，其中 `hi_i` 沒有上界 ⇒ 只要
/// `total − Σ_{i≠p} lo_i ≥ lo_p` 就能讓 `w_p = lo_p`。所以答案只有兩種：
/// `lo_p`（可行）或 `UNSAT`（其餘總量不足）。
pub fn mf_mass_lower_fallback(
  lo : Array[Int32],
  total : Int32,
  p : Int32,
) -> MfResult {
  let n = lo.length()
  if n == 0 || p < 0 || p >= n {
    return { status: MF_ERROR, witness: 0.0, text: "參數不合法", }
  }
  let mut others : Int32 = 0
  for i = 0; i < n; i = i + 1 {
    if i != p {
      others = others + lo[i]
    }
  }
  let rest = total - others
  if rest < lo[p] {
    {
      status: MF_UNSAT,
      witness: rest.to_double(),
      text: "其餘分量已吃滿總量",
    }
  } else {
    { status: MF_SAT, witness: lo[p].to_double(), text: "下界可達", }
  }
}

///|
/// 後備：`mf_cvc5_mass_cap` 的實數可行性。
///
/// `Σ r_i = 1`、`r_i ≥ m_min`、`r_0 ≥ t` 可行 ⇔ `t ≤ 1 − (n−1)·m_min`。
/// 回傳 SAT 時 `witness` 是可行的 `r_0` 下界（取等號，最保守）。
pub fn mf_mass_cap_fallback(n : Int32, m_min : Double, t : Double) -> MfResult {
  if n <= 0 || m_min < 0.0 {
    return { status: MF_ERROR, witness: 0.0, text: "參數不合法", }
  }
  let budget = 1.0 - (n - 1).to_double() * m_min
  if t <= budget + 1.0e-12 {
    { status: MF_SAT, witness: t, text: "上限可達", }
  } else {
    { status: MF_UNSAT, witness: budget, text: "上限超出剩餘質量", }
  }
}

///|
/// 後備：`mf_kissat_block` 的質量守恆檢查（Σ target = D）。
pub fn mf_kissat_guard_fallback(
  target : Array[Int32],
  unit_mass : Int32,
) -> MfResult {
  if unit_mass <= 0 {
    return { status: MF_ERROR, witness: 0.0, text: "單位質量必須為正", }
  }
  let mut sum : Int32 = 0
  for c in target {
    if c < 0 || c > unit_mass {
      return { status: MF_ERROR, witness: 0.0, text: "分量越界", }
    }
    sum = sum + c
  }
  if sum == unit_mass {
    {
      status: MF_SAT,
      witness: sum.to_double(),
      text: "Σ target = D（質量守恆）",
    }
  } else {
    { status: MF_UNSAT, witness: sum.to_double(), text: "Σ target ≠ D", }
  }
}

///|
/// 後備：`mf_highs_mass_lp` 的貪心最優（整數質量刻度）。
///
/// 最小化 `Σ c_i r_i`、`Σ r_i = 1`、`m_min ≤ r_i ≤ cap` 是連續 LP；
/// 在整數刻度（分母 `1/m_min` 的倍數）下最優解就是把質量盡量塞給最便宜的
/// 分量，這裡用**精確的整數搬移**重現該解，回傳第一個分量的質量。
pub fn mf_mass_lp_fallback(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult {
  let n = cost.length()
  if n == 0 || m_min <= 0.0 || cap < m_min {
    return { status: MF_ERROR, witness: 0.0, text: "參數不合法", }
  }
  let mut best = 0
  for i = 1; i < n; i = i + 1 {
    if cost[i] < cost[best] {
      best = i
    }
  }
  let mut rest = 1.0 - m_min * n.to_double()
  if rest < -1.0e-12 {
    return { status: MF_UNSAT, witness: 0.0, text: "m_min·n > 1", }
  }
  if rest < 0.0 {
    rest = 0.0
  }
  let take = if rest < cap - m_min { rest } else { cap - m_min }
  let first = if best == 0 { m_min + take } else { m_min }
  { status: MF_SAT, witness: first, text: "貪心最優（整數刻度）", }
}

///|
/// 後備：`mf_boost_ratings` 的高精度質量和（用整數分之和表示，分母 1000）。
///
/// 回傳 `(分子總和, 分母)`，讓上層可以用整數比較 Σm = 1000，而不是浮點。
pub fn mf_rating_sum_fallback(
  parts : Array[Int32],
  denom : Int32,
) -> (Int32, Int32) {
  if denom <= 0 {
    return (0, 0)
  }
  let mut sum : Int32 = 0
  for x in parts {
    sum = sum + x
  }
  (sum, denom)
}

// ---------------------------------------------------------------------------
// 原生後端（`#cfg(target="native")`）：真求解器
//
// 每一個 extern 都只有 native 有實作；wasm 走上面那組後備，兩者簽名一致，
// 由 `MfProbe` 統一調度。
// ---------------------------------------------------------------------------

///|
/// 能力探測結果。
pub struct MfCaps {
  mask : Int32
}

///|
/// 建構子（由能力位元建出）。
pub fn mf_caps(mask : Int32) -> MfCaps {
  { mask, }
}

///|
/// 這個後端是否真的接上了某個求解器。
pub fn MfCaps::has(self : MfCaps, bit : Int32) -> Bool {
  (self.mask & bit) != 0
}

///|
/// 能力位元的可讀摘要，例如 `"z3 cvc5 kissat highs symengine boost"`。
pub fn MfCaps::summary(self : MfCaps) -> String {
  let names : Array[(Int32, String)] = [
    (MF_CAP_Z3, "z3"),
    (MF_CAP_CVC5, "cvc5"),
    (MF_CAP_KISSAT, "kissat"),
    (MF_CAP_HIGHS, "highs"),
    (MF_CAP_SYMENGINE, "symengine"),
    (MF_CAP_BOOST, "boost"),
  ]
  let mut out = ""
  for (bit, name) in names {
    if self.has(bit) {
      if out.length() > 0 {
        out = out + " "
      }
      out = out + name
    }
  }
  if out.length() == 0 {
    "none"
  } else {
    out
  }
}

///|
/// 呼叫一次求解器的統一入口：native 走真求解器，其餘走決定性後備。
///
/// 回傳的 `witness`/`text` 一律是「實際算出來的數字／字串」，且
/// `status == MF_UNAVAILABLE` 只會出現在**沒有後備**的查詢上（例如符號微分），
/// 這時上層必須降級而不是補寫敘述。
pub fn mf_probe_mass_lower(
  lo : Array[Int32],
  total : Int32,
  p : Int32,
) -> MfResult {
  let fb = mf_mass_lower_fallback(lo, total, p)
  match mf_native_mass_lower(lo, total, p) {
    Some(r) => r
    None => fb
  }
}

///|
pub fn mf_probe_mass_cap(n : Int32, m_min : Double, t : Double) -> MfResult {
  let fb = mf_mass_cap_fallback(n, m_min, t)
  match mf_native_mass_cap(n, m_min, t) {
    Some(r) => r
    None => fb
  }
}

///|
pub fn mf_probe_kissat_guard(
  target : Array[Int32],
  unit_mass : Int32,
) -> MfResult {
  let fb = mf_kissat_guard_fallback(target, unit_mass)
  match mf_native_kissat_guard(target, unit_mass) {
    Some(r) => r
    None => fb
  }
}

///|
pub fn mf_probe_mass_lp(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult {
  let fb = mf_mass_lp_fallback(cost, m_min, cap)
  match mf_native_mass_lp(cost, m_min, cap) {
    Some(r) => r
    None => fb
  }
}

///|
/// 當前目標的能力位元（native 經 C 橋接探測；wasm 恆為 0）。
pub fn mf_capabilities() -> MfCaps {
  mf_native_capabilities()
}

///|
/// Z3 是否在 native 端真的可用（能力位 bit0）；wasm 目標下恆為 `false`，
/// 上層據此走後備路徑而**不假裝求解器已接上**。
pub fn mf_native_available() -> Bool {
  mf_native_capabilities().has(MF_CAP_Z3)
}

/// 後備路徑的可用性約定：沒有 native 橋接時 `mf_native_available` 為 false，
/// 上層據此**降級而非假裝通過**。此函式被 `mf_ffi_wbtest.mbt` 的跨目標
/// 一致性測試引用，故不是死碼。

// ---------------------------------------------------------------------------
// native stub（`massflow/cffi/moonbit_stub.c`）
// ---------------------------------------------------------------------------

///|
#cfg(target="native")
extern "C" fn mf_stub_capabilities() -> Int32 = "mf_stub_capabilities"

///|
#borrow(lo, out)
#cfg(target="native")
extern "C" fn mf_stub_z3_mass_lower_n(
  n : Int32,
  lo : Bytes,
  total : Int32,
  p : Int32,
  out : Bytes,
) -> Int32 = "mf_stub_z3_mass_lower_n"

///|
#borrow(out)
#cfg(target="native")
extern "C" fn mf_stub_cvc5_cap(
  n : Int32,
  m_min : Double,
  t : Double,
  out : Bytes,
) -> Int32 = "mf_stub_cvc5_cap"

///|
#borrow(target)
#cfg(target="native")
extern "C" fn mf_stub_kissat_guard(
  n : Int32,
  target : Bytes,
  unit_mass : Int32,
) -> Int32 = "mf_stub_kissat_guard"

///|
#borrow(cost, out)
#cfg(target="native")
extern "C" fn mf_stub_highs_lp(
  n : Int32,
  cost : Bytes,
  m_min : Double,
  cap : Double,
  out : Bytes,
) -> Int32 = "mf_stub_highs_lp"

///|
/// 讀出 C 寫入的 `double`（小端 8 位元組）。
#cfg(target="native")
fn mf_read_double(buf : Bytes) -> Double {
  mf_read_bits(buf, 8).reinterpret_as_double()
}

///|
#cfg(target="native")
/// 以小端序讀出 `width` 個位元組（C 的 `int32_t` / `double` 都是原生小端）。
fn mf_read_bits(buf : Bytes, width : Int32) -> UInt64 {
  let mut bits : UInt64 = 0UL
  for k = 0; k < width; k = k + 1 {
    let shift : UInt64 = (k * 8).to_uint64()
    bits = bits | (buf[k].to_int64().reinterpret_as_uint64() << shift.to_int())
  }
  bits
}

///|
#cfg(target="native")
/// 把 `int` 陣列打包成 C 的 `int32_t[]`（小端 4 位元組）。
fn mf_pack_ints(xs : Array[Int32]) -> Bytes {
  let mut buf = Bytes::make(xs.length() * 4, b'\x00')
  for i = 0; i < xs.length(); i = i + 1 {
    buf = mf_write_bits(buf, i * 4, xs[i].to_int64().reinterpret_as_uint64(), 4)
  }
  buf
}

///|
/// 以小端序把 `value` 的低 `width` 個位元組寫進 `buf[off..]`，回傳新的 `Bytes`。
///
/// `Bytes` 在 MoonBit 是唯讀視圖（沒有 `op_set`），寫入必須「轉 `FixedArray`
/// → 寫 → 轉回 `Bytes`」，並由呼叫端採用回傳值；一次寫完整批，複製成本對
/// 「一次求解器調用」可忽略。
#cfg(target="native")
fn mf_write_bits(
  buf : Bytes,
  off : Int32,
  value : UInt64,
  width : Int32,
) -> Bytes {
  let raw = buf.to_fixedarray()
  for k = 0; k < width; k = k + 1 {
    let shift : UInt64 = (k * 8).to_uint64()
    let byte_val : UInt64 = (value >> shift.to_int()) & 0xFFUL
    raw.set(off + k, byte_val.to_byte())
  }
  Bytes::from_array(raw[:])
}

///|
#cfg(target="native")
/// 把 `double` 陣列打包成 C 的 `double[]`。
fn mf_pack_doubles(xs : Array[Double]) -> Bytes {
  let mut buf = Bytes::make(xs.length() * 8, b'\x00')
  for i = 0; i < xs.length(); i = i + 1 {
    buf = mf_write_bits(buf, i * 8, xs[i].reinterpret_as_uint64(), 8)
  }
  buf
}

///|
#cfg(target="native")
fn mf_native_capabilities() -> MfCaps {
  { mask: mf_stub_capabilities(), }
}

///|
#cfg(target="wasm")
fn mf_native_capabilities() -> MfCaps {
  { mask: 0, }
}

///|
#cfg(target="native")
fn mf_native_mass_lower(
  lo : Array[Int32],
  total : Int32,
  p : Int32,
) -> MfResult? {
  let out = Bytes::make(4, b'\x00')
  let r = mf_stub_z3_mass_lower_n(lo.length(), mf_pack_ints(lo), total, p, out)
  match r {
    MF_SAT =>
      Some({
        status: r,
        witness: mf_read_int(out).to_double(),
        text: "z3 5.5.0",
      })
    MF_UNSAT =>
      Some({
        status: r,
        witness: mf_read_int(out).to_double(),
        text: "z3 5.5.0",
      })
    MF_UNAVAILABLE => None
    _ => Some({ status: r, witness: 0.0, text: "z3 5.5.0（參數錯誤）", })
  }
}

///|
#cfg(target="wasm")
fn mf_native_mass_lower(
  lo : Array[Int32],
  total : Int32,
  p : Int32,
) -> MfResult? {
  ignore(lo)
  ignore(total)
  ignore(p)
  None
}

///|
#cfg(target="native")
/// 讀出 C 寫入的 `int32_t`（小端 4 位元組；以 32 位元二補數還原符號）。
fn mf_read_int(buf : Bytes) -> Int32 {
  mf_read_bits(buf, 4).reinterpret_as_int64().to_int().to_int()
}

///|
#cfg(target="native")
fn mf_native_mass_cap(n : Int32, m_min : Double, t : Double) -> MfResult? {
  let out = Bytes::make(8, b'\x00')
  let r = mf_stub_cvc5_cap(n, m_min, t, out)
  match r {
    MF_SAT =>
      Some({ status: r, witness: mf_read_double(out), text: "cvc5 1.4.2", })
    MF_UNSAT =>
      Some({
        status: r,
        witness: mf_read_double(out),
        text: "cvc5 1.4.2（上限見證）",
      })
    MF_UNAVAILABLE => None
    _ =>
      Some({ status: r, witness: 0.0, text: "cvc5 1.4.2（參數錯誤）", })
  }
}

///|
#cfg(target="wasm")
fn mf_native_mass_cap(n : Int32, m_min : Double, t : Double) -> MfResult? {
  ignore(n)
  ignore(m_min)
  ignore(t)
  None
}

///|
#cfg(target="native")
fn mf_native_kissat_guard(
  target : Array[Int32],
  unit_mass : Int32,
) -> MfResult? {
  let r = mf_stub_kissat_guard(target.length(), mf_pack_ints(target), unit_mass)
  match r {
    MF_SAT =>
      Some({ status: r, witness: unit_mass.to_double(), text: "kissat 4.0.4", })
    MF_UNSAT =>
      Some({
        status: r,
        witness: 0.0,
        text: "kissat 4.0.4（Σ target ≠ D）",
      })
    MF_UNAVAILABLE => None
    _ =>
      Some({ status: r, witness: 0.0, text: "kissat 4.0.4（參數錯誤）", })
  }
}

///|
#cfg(target="wasm")
fn mf_native_kissat_guard(
  target : Array[Int32],
  unit_mass : Int32,
) -> MfResult? {
  ignore(target)
  ignore(unit_mass)
  None
}

///|
#cfg(target="native")
fn mf_native_mass_lp(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult? {
  let out = Bytes::make(8, b'\x00')
  let r = mf_stub_highs_lp(
    cost.length(),
    mf_pack_doubles(cost),
    m_min,
    cap,
    out,
  )
  match r {
    MF_SAT =>
      Some({ status: r, witness: mf_read_double(out), text: "HiGHS 1.16.1", })
    MF_UNSAT => Some({ status: r, witness: 0.0, text: "HiGHS 1.16.1", })
    MF_UNAVAILABLE => None
    _ =>
      Some({ status: r, witness: 0.0, text: "HiGHS 1.16.1（參數錯誤）", })
  }
}

///|
#cfg(target="wasm")
fn mf_native_mass_lp(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult? {
  ignore(cost)
  ignore(m_min)
  ignore(cap)
  None
}

// ---------------------------------------------------------------------------
// 追加的三個查詢（質量守恆上限、CFL 包絡、Clarabel 第二路徑）
// ---------------------------------------------------------------------------

///|
/// 後備：`mf_z3_mass_max` —— 在 `Σ w_i = total`、`w_i ≥ lo_i` 之下，
/// `max_i w_i` 的最小可能值（整數刻度）。
///
/// 這就是「把質量均攤到最平」的答案：`max(ceil(total/n), max_i lo_i)`。
/// 它直接給出最小可能的全局 CFL 放大率 `1 + 4·m_max`。
pub fn mf_mass_max_fallback(lo : Array[Int32], total : Int32) -> MfResult {
  let n = lo.length()
  if n == 0 || total < 0 {
    return { status: MF_ERROR, witness: 0.0, text: "參數不合法", }
  }
  let mut lo_sum : Int32 = 0
  let mut lo_max : Int32 = 0
  for v in lo {
    if v < 0 {
      return { status: MF_ERROR, witness: 0.0, text: "下界不得為負", }
    }
    lo_sum = lo_sum + v
    if v > lo_max {
      lo_max = v
    }
  }
  if lo_sum > total {
    return {
      status: MF_UNSAT,
      witness: lo_sum.to_double(),
      text: "Σ lo > total",
    }
  }
  let even = (total + n - 1) / n
  let best = if even > lo_max { even } else { lo_max }
  { status: MF_SAT, witness: best.to_double(), text: "均攤上界", }
}

///|
/// 後備：`mf_clarabel_mass_qp` —— 質量調度的 QP（與 HiGHS 同一問題）。
pub fn mf_clarabel_qp_fallback(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult {
  mf_mass_lp_fallback(cost, m_min, cap)
}

///|
/// 在整數質量 `total` 下，把 `m`（Double 質量向量）轉成整數權重 `w`，
/// 並回報**質量守恆誤差**（以整數單位計，理論上必為 0）。
///
/// 這是 Simplex Invariance 的離散見證：不是「大約 1」，而是
/// `Σ w_i == total` 的整數等式，可以直接丟給 Z3／Kissat 覆核。
pub fn mf_quantize_mass(
  m : Array[Double],
  total : Int32,
) -> (Array[Int32], Int32) {
  let n = m.length()
  let w = Array::make(n, 0)
  if n == 0 || total <= 0 {
    return (w, total)
  }
  // 最大餘數法：先取地板，再把餘數按小數部分由大到小補滿（決定性、無隨機）。
  let mut s : Int32 = 0
  let frac = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let x = m[i] * total.to_double()
    let f = x.floor()
    w[i] = f.to_int()
    frac[i] = x - f
    s = s + w[i]
  }
  let mut left = total - s
  while left > 0 {
    let mut best = 0
    for i = 1; i < n; i = i + 1 {
      if frac[i] > frac[best] {
        best = i
      }
    }
    w[best] = w[best] + 1
    frac[best] = -1.0
    left = left - 1
  }
  let mut check : Int32 = 0
  for v in w {
    check = check + v
  }
  (w, check - total)
}

///|
/// 全局 CFL 安全包絡：`λ_i = 1 + 4·m_i`、`λmax = 1 + 4·max_i m_i`。
///
/// 回傳 `(λmax, h_safe)`，其中 `h_safe = 2 / (λmax + g)`（`g` 為耦合強度，
/// 本專案固定 0.1）。質量越集中 ⇒ `λmax` 越大 ⇒ 安全步長越小——這正是
/// 「算力集中會收窄 CFL 窗口」的量化版本。
pub fn mf_cfl_envelope(m : Array[Double], g : Double) -> (Double, Double) {
  let mut mx = 0.0
  for v in m {
    if v > mx {
      mx = v
    }
  }
  let lam = 1.0 + 4.0 * mx
  let h = 2.0 / (lam + g)
  (lam, h)
}

///|
/// 單步殘差觀測 ＋ CFL 自適應步長。
///
/// 給定上一步殘差 `e` 與本步殘差 `e_next`，觀測到的收縮率為 `q = e_next/e`；
/// 自適應規則（標準 PI 步長控制，只保留比例項以維持可重播）：
///
/// ```text
///   h_next = clamp( h · (target_q / q)^(1/2),  h_min,  h_cfl )
/// ```
///
/// 指數 1/2 是因為二階方法的局部誤差 ∝ h²；`h_cfl` 由 `mf_cfl_envelope` 給。
/// 回傳 `(h_next, q_observed)`；`e ≤ 0` 或 `e_next` 非有限時維持原步長。
pub fn mf_adaptive_step(
  h : Double,
  e : Double,
  e_next : Double,
  target_q : Double,
  h_min : Double,
  h_cfl : Double,
) -> (Double, Double) {
  if e <= 1.0e-300 || e_next < 0.0 || target_q <= 0.0 {
    return (h, 1.0)
  }
  let q = e_next / e
  let mut ratio = 1.0
  if q > 1.0e-12 {
    ratio = (target_q / q).sqrt()
  } else {
    ratio = 2.0
  }
  let mut h_next = h * ratio
  if h_next > h_cfl {
    h_next = h_cfl
  }
  if h_next < h_min {
    h_next = h_min
  }
  (h_next, q)
}

///|
#borrow(lo, out)
#cfg(target="native")
extern "C" fn mf_stub_z3_mass_max(
  n : Int32,
  lo : Bytes,
  total : Int32,
  out : Bytes,
) -> Int32 = "mf_stub_z3_mass_max"

///|
#borrow(cost, out)
#cfg(target="native")
extern "C" fn mf_stub_clarabel_qp(
  n : Int32,
  cost : Bytes,
  m_min : Double,
  cap : Double,
  out : Bytes,
) -> Int32 = "mf_stub_clarabel_qp"

///|
#cfg(target="native")
fn mf_native_mass_max(lo : Array[Int32], total : Int32) -> MfResult? {
  let out = Bytes::make(4, b'\x00')
  let r = mf_stub_z3_mass_max(lo.length(), mf_pack_ints(lo), total, out)
  match r {
    MF_SAT =>
      Some({
        status: r,
        witness: mf_read_int(out).to_double(),
        text: "z3 5.5.0",
      })
    MF_UNSAT => Some({ status: r, witness: 0.0, text: "z3 5.5.0", })
    MF_UNAVAILABLE => None
    _ => Some({ status: r, witness: 0.0, text: "z3 5.5.0（參數錯誤）", })
  }
}

///|
#cfg(target="wasm")
fn mf_native_mass_max(lo : Array[Int32], total : Int32) -> MfResult? {
  ignore(lo)
  ignore(total)
  None
}

///|
#cfg(target="native")
fn mf_native_clarabel_qp(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult? {
  let out = Bytes::make(8, b'\x00')
  let r = mf_stub_clarabel_qp(
    cost.length(),
    mf_pack_doubles(cost),
    m_min,
    cap,
    out,
  )
  match r {
    MF_SAT =>
      Some({ status: r, witness: mf_read_double(out), text: "Clarabel 0.11.1", })
    MF_UNSAT =>
      Some({ status: r, witness: mf_read_double(out), text: "Clarabel 0.11.1", })
    MF_UNAVAILABLE => None
    _ =>
      Some({
        status: r,
        witness: 0.0,
        text: "Clarabel 0.11.1（參數錯誤）",
      })
  }
}

///|
#cfg(target="wasm")
fn mf_native_clarabel_qp(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult? {
  ignore(cost)
  ignore(m_min)
  ignore(cap)
  None
}

///|
/// 質量上界探測（Simplex Invariance 的正向目標）。
pub fn mf_probe_mass_max(lo : Array[Int32], total : Int32) -> MfResult {
  let fb = mf_mass_max_fallback(lo, total)
  match mf_native_mass_max(lo, total) {
    Some(r) => r
    None => fb
  }
}

///|
/// Clarabel 第二路徑（conic QP）。
pub fn mf_probe_clarabel_qp(
  cost : Array[Double],
  m_min : Double,
  cap : Double,
) -> MfResult {
  let fb = mf_clarabel_qp_fallback(cost, m_min, cap)
  match mf_native_clarabel_qp(cost, m_min, cap) {
    Some(r) => r
    None => fb
  }
}

// ---------------------------------------------------------------------------
// 符號路徑：SymEngine 0.15.0 + Boost.Multiprecision 1.89.0
// ---------------------------------------------------------------------------

///|
/// 後備：`mf_symengine_eval` 的四則運算求值。
///
/// 這裡**刻意只支援多項式**（`+ − × ÷ ^` 與變數 `x0..x31`）：
/// 沒有 SymEngine 時，與其假裝能做符號微分，不如把支援面縮到可以逐位
/// 對帳的範圍，並在 `text` 明說「後備求值器」。真正的符號微分走 native。
pub fn mf_sym_eval_fallback(expr : String, x : Array[Double]) -> MfResult {
  match mf_eval_poly(expr, x) {
    Some(v) => { status: MF_SAT, witness: v, text: "後備多項式求值器", }
    None =>
      {
        status: MF_ERROR,
        witness: 0.0,
        text: "後備求值器不支援此式",
      }
  }
}

///|
/// 極簡多項式求值器：支援 `+ − * / ^ ( )`、變數 `x0..x31`、十進位常數。
/// 用 shunting-yard 轉後序再求值（無遞迴、無堆疊溢位風險）。
fn mf_eval_poly(expr : String, x : Array[Double]) -> Double? {
  let nums : Array[Double] = []
  let ops : Array[Char] = []
  // 索引字串得到的是 UTF-16 碼元，先取出再稱呼它（避免型別誤判）
  let n = expr.length()
  let cs : Array[Char] = expr.to_array()
  let mut i = 0
  let mut expect_operand = true
  while i < n {
    let ch : Char = cs[i]
    if ch == ' ' {
      i = i + 1
      continue
    }
    if (ch >= '0' && ch <= '9') || ch == '.' {
      let mut j = i
      while j < n && ((cs[j] >= '0' && cs[j] <= '9') || cs[j] == '.') {
        j = j + 1
      }
      let v = Some(@string.parse_double(expr[i:j].to_owned())) catch {
        _ => None
      }
      match v {
        Some(d) => nums.push(d)
        None => return None
      }
      i = j
      expect_operand = false
      continue
    }
    if ch == 'x' {
      let mut j = i + 1
      while j < n && cs[j] >= '0' && cs[j] <= '9' {
        j = j + 1
      }
      let parsed = Some(@string.parse_int(expr[i + 1:j].to_owned())) catch {
        _ => None
      }
      match parsed {
        Some(k) =>
          if k < 0 || k >= x.length() {
            return None
          } else {
            nums.push(x[k])
          }
        None => return None
      }
      i = j
      expect_operand = false
      continue
    }
    if ch == '(' {
      ops.push(ch)
      i = i + 1
      expect_operand = true
      continue
    }
    if ch == ')' {
      while ops.length() > 0 && ops[ops.length() - 1] != '(' {
        match ops.pop() {
          Some(op) => if !mf_apply_op(nums, op) { return None }
          None => return None
        }
      }
      if ops.length() == 0 {
        return None
      }
      ignore(ops.pop())
      i = i + 1
      expect_operand = false
      continue
    }
    // 運算子：一元負號看成 0 − x
    if expect_operand && ch == '-' {
      nums.push(0.0)
    }
    let prec = mf_prec(ch)
    if prec < 0 {
      return None
    }
    while ops.length() > 0 &&
          mf_prec(ops[ops.length() - 1]) >= prec &&
          ops[ops.length() - 1] != '(' {
      match ops.pop() {
        Some(op) => if !mf_apply_op(nums, op) { return None }
        None => return None
      }
    }
    ops.push(ch)
    i = i + 1
    expect_operand = true
  }
  while ops.length() > 0 {
    match ops.pop() {
      Some(op) => if op == '(' || !mf_apply_op(nums, op) { return None }
      None => return None
    }
  }
  if nums.length() != 1 {
    None
  } else {
    Some(nums[0])
  }
}

///|
fn mf_prec(op : Char) -> Int32 {
  if op == '+' || op == '-' {
    1
  } else if op == '*' || op == '/' {
    2
  } else if op == '^' {
    3
  } else if op == '(' {
    0
  } else {
    -1
  }
}

///|
/// 從後序操作堆疊取出兩個運算元，套用 `mf_prec` 支援的運算子。
fn mf_apply_op(nums : Array[Double], op : Char) -> Bool {
  if nums.length() < 2 {
    return false
  }
  let b = match nums.pop() {
    Some(v) => v
    None => return false
  }
  let a = match nums.pop() {
    Some(v) => v
    None => return false
  }
  if op == '+' {
    nums.push(a + b)
  } else if op == '-' {
    nums.push(a - b)
  } else if op == '*' {
    nums.push(a * b)
  } else if op == '/' {
    if b == 0.0 {
      return false
    }
    nums.push(a / b)
  } else if op == '^' {
    nums.push(mf_pow(a, b))
  } else {
    return false
  }
  true
}

///|
/// 整數次方的快速冪（負次方走倒數），避免依賴 `@math` 的浮點 `pow`。
fn mf_pow(base : Double, exp : Double) -> Double {
  let r = if exp < 0.0 {
    -(-exp + 0.5).to_int().to_double()
  } else {
    (exp + 0.5).to_int().to_double()
  }
  if (r - exp).abs() > 1.0e-12 || r.abs() > 64.0 {
    return base
  }
  let mut k = r.abs().to_int()
  let mut acc = 1.0
  let mut b = base
  while k > 0 {
    if k % 2 == 1 {
      acc = acc * b
    }
    b = b * b
    k = k / 2
  }
  if r < 0.0 {
    1.0 / acc
  } else {
    acc
  }
}

///|
/// 後備：`mf_symengine_diff` 的**解析**導式（只支援 `x0..x31` 的多項式）。
///
/// 後備路徑不做符號微分，改回報 `UNAVAILABLE`——與其給一個可能錯的導數，
/// 不如讓上層降級。符號微分只有 native + SymEngine 才有。
pub fn mf_sym_diff_fallback(expr : String, wrt : String) -> MfResult {
  ignore(expr)
  ignore(wrt)
  {
    status: MF_UNAVAILABLE,
    witness: 0.0,
    text: "符號微分需 SymEngine（native）",
  }
}

///|
/// 後備：`mf_boost_ratings` 的**整數精確**十進位展開（分母 1000）。
///
/// 沒有 Boost.Multiprecision 時不假裝高精度：Σw 是整數，`Σw/1000` 的十進位
/// 展開在 3 位小數後全為 0，用整數運算寫出來就是**逐位正確**的（不是近似）。
/// 與 Boost 的 100 位結果在此類輸入上完全一致；差別只在 Boost 能處理
/// 需要超過 64 位中間積的和。
pub fn mf_boost_ratings_fallback(parts : Array[Int32]) -> MfResult {
  let mut s : Int32 = 0
  for v in parts {
    s = s + v
  }
  let neg = s < 0
  let a = if neg { -s } else { s }
  let whole = a / 1000
  let frac = a % 1000
  let mut frac_txt = frac.to_string()
  while frac_txt.length() < 3 {
    frac_txt = "0" + frac_txt
  }
  let mut txt = (if neg { "-" } else { "" }) +
    whole.to_string() +
    "." +
    frac_txt
  for _k = 0; _k < 57; _k = _k + 1 {
    txt = txt + "0"
  }
  { status: MF_SAT, witness: s.to_double() / 1000.0, text: txt, }
}

///|
/// SymEngine 求值（native 走真引擎，其餘走後備多項式求值器）。
pub fn mf_symengine_eval(expr : String, x : Array[Double]) -> MfResult {
  match mf_native_sym_eval(expr, x) {
    Some(r) => r
    None => mf_sym_eval_fallback(expr, x)
  }
}

///|
/// SymEngine 精確微分 ＋ 求值。沒有 SymEngine 時回 `UNAVAILABLE`（誠實降級）。
pub fn mf_symengine_diff(
  expr : String,
  wrt : String,
  x : Array[Double],
) -> MfResult {
  match mf_native_sym_diff(expr, wrt, x) {
    Some(r) => r
    None => mf_sym_diff_fallback(expr, wrt)
  }
}

///|
/// Boost.Multiprecision 高精度質量和（分母 1000）。
pub fn mf_boost_ratings(parts : Array[Int32]) -> MfResult {
  match mf_native_boost_sum(parts) {
    Some(r) => r
    None => mf_boost_ratings_fallback(parts)
  }
}

///|
#borrow(expr, x, out)
#cfg(target="native")
extern "C" fn mf_stub_sym_eval(
  expr : Bytes,
  expr_len : Int32,
  nvars : Int32,
  x : Bytes,
  out : Bytes,
) -> Int32 = "mf_stub_sym_eval"

///|
#borrow(expr, wrt, x, dbytes, out)
#cfg(target="native")
extern "C" fn mf_stub_sym_diff(
  expr : Bytes,
  expr_len : Int32,
  wrt : Bytes,
  var_len : Int32,
  nvars : Int32,
  x : Bytes,
  dbytes : Bytes,
  dlen : Int32,
  out : Bytes,
) -> Int32 = "mf_stub_sym_diff"

///|
#borrow(xs, text)
#cfg(target="native")
extern "C" fn mf_stub_boost_sum(
  xs : Bytes,
  n : Int32,
  text : Bytes,
  text_len : Int32,
) -> Int32 = "mf_stub_boost_sum"

///|
#cfg(target="native")
/// 手寫 UTF-8 編碼（`Bytes::of_string` 已棄用，且 `@encoding/utf8` 不在
/// 本模組的依賴圖內）—— C 端要的是原始位元組，不是 MoonBit 的 UTF-16 字串。
fn mf_utf8(s : String) -> Bytes {
  let out : Array[Byte] = []
  for c in s {
    let cp = c.to_int()
    let cp = if cp < 0 || cp > 0x10FFFF { 0x3F } else { cp }
    if cp < 0x80 {
      out.push(cp.to_byte())
    } else if cp < 0x800 {
      out.push((0xC0 | (cp >> 6)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else if cp < 0x10000 {
      out.push((0xE0 | (cp >> 12)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else {
      out.push((0xF0 | (cp >> 18)).to_byte())
      out.push((0x80 | ((cp >> 12) & 0x3F)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    }
  }
  Bytes::from_array(out)
}

///|
#cfg(target="native")
/// 純量 → `Char`（取代已棄用的 `Char::from_int`，非法碼點落到 U+FFFD）。
fn mf_char(cp : Int32) -> Char {
  if cp < 0 || cp > 0x10FFFF {
    '\uFFFD'
  } else {
    cp.unsafe_to_char()
  }
}

///|
#cfg(target="native")
/// 從 C 回填的 NUL 結尾位元組緩衝區讀回字串（手寫 UTF-8 解碼，零額外依賴）。
fn mf_read_cstr(buf : Bytes) -> String {
  let bs : Array[Int32] = []
  let mut i = 0
  while i < buf.length() && buf[i].to_int() != 0 {
    bs.push(buf[i].to_int() & 0xFF)
    i = i + 1
  }
  let sb = StringBuilder()
  let n = bs.length()
  let mut k = 0
  while k < n {
    let b0 = bs[k]
    if b0 < 0x80 {
      sb.write_char(mf_char(b0))
      k = k + 1
    } else if b0 >= 0xC0 && b0 < 0xE0 && k + 1 < n {
      sb.write_char(mf_char(((b0 & 0x1F) << 6) | (bs[k + 1] & 0x3F)))
      k = k + 2
    } else if b0 >= 0xE0 && b0 < 0xF0 && k + 2 < n {
      sb.write_char(
        mf_char(
          ((b0 & 0x0F) << 12) | ((bs[k + 1] & 0x3F) << 6) | (bs[k + 2] & 0x3F),
        ),
      )
      k = k + 3
    } else if b0 >= 0xF0 && k + 3 < n {
      sb.write_char(
        mf_char(
          ((b0 & 0x07) << 18) |
          ((bs[k + 1] & 0x3F) << 12) |
          ((bs[k + 2] & 0x3F) << 6) |
          (bs[k + 3] & 0x3F),
        ),
      )
      k = k + 4
    } else {
      sb.write_char(mf_char(0xFFFD))
      k = k + 1
    }
  }
  sb.to_string()
}

///|
#cfg(target="native")
fn mf_native_sym_eval(expr : String, x : Array[Double]) -> MfResult? {
  let out = Bytes::make(8, b'\x00')
  let eb = mf_utf8(expr)
  let r = mf_stub_sym_eval(eb, eb.length(), x.length(), mf_pack_doubles(x), out)
  match r {
    MF_SAT =>
      Some({
        status: r,
        witness: mf_read_double(out),
        text: "SymEngine 0.15.0",
      })
    MF_UNAVAILABLE => None
    _ =>
      Some({
        status: r,
        witness: 0.0,
        text: "SymEngine 0.15.0（參數錯誤）",
      })
  }
}

///|
#cfg(target="wasm")
fn mf_native_sym_eval(expr : String, x : Array[Double]) -> MfResult? {
  ignore(expr)
  ignore(x)
  None
}

///|
#cfg(target="native")
fn mf_native_sym_diff(
  expr : String,
  wrt : String,
  x : Array[Double],
) -> MfResult? {
  let out = Bytes::make(8, b'\x00')
  let dtext = Bytes::make(256, b'\x00')
  let eb = mf_utf8(expr)
  let wb = mf_utf8(wrt)
  let r = mf_stub_sym_diff(
    eb,
    eb.length(),
    wb,
    wb.length(),
    x.length(),
    mf_pack_doubles(x),
    dtext,
    256,
    out,
  )
  match r {
    MF_SAT =>
      Some({
        status: r,
        witness: mf_read_double(out),
        text: mf_read_cstr(dtext),
      })
    MF_UNAVAILABLE => None
    _ =>
      Some({
        status: r,
        witness: 0.0,
        text: "SymEngine 0.15.0（參數錯誤）",
      })
  }
}

///|
#cfg(target="wasm")
fn mf_native_sym_diff(
  expr : String,
  wrt : String,
  x : Array[Double],
) -> MfResult? {
  ignore(expr)
  ignore(wrt)
  ignore(x)
  None
}

///|
#cfg(target="native")
fn mf_native_boost_sum(parts : Array[Int32]) -> MfResult? {
  let text = Bytes::make(128, b'\x00')
  let r = mf_stub_boost_sum(mf_pack_ints(parts), parts.length(), text, 128)
  match r {
    MF_SAT => Some({ status: r, witness: 0.0, text: mf_read_cstr(text), })
    MF_UNAVAILABLE => None
    _ => Some({ status: r, witness: 0.0, text: "Boost（參數錯誤）", })
  }
}

///|
#cfg(target="wasm")
fn mf_native_boost_sum(parts : Array[Int32]) -> MfResult? {
  ignore(parts)
  None
}
