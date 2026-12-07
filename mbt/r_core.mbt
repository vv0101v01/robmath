///|
/// 直接別名匯入 RoB 執行期的量詞與三值型別（MoonBit `using` 語法，1.0 起取代 traitalias/fnalias）
using @rt {
  type QuantKind,
  type RegFile16,
  type BitGraph,
  type Polytope,
  type JointDist,
}

///|
/// RoB-Math (robmath) — 核心層：安全標量運算、確定性 RNG、子集熵向量代數。
///
/// 本層只放「所有其他層都會用到」的最小公共設施，避免技術債與重複碼：
/// - 安全浮點運算（NaN/±inf 防護、eps 比較、定點格式化）
/// - splitmix64 確定性 RNG（測試可重現，不依賴 @random 版本）
/// - `SumEv`：n 個離散變數之子集聯合熵向量（mask → H(X_mask)），
///   由它可直接導出 H(X|Y)、I(X;Y)、I(X;Y|Z)、Ingleton 差、Zhang–Yeung 裕度。
///
/// 設計原則：純函式 + 明確的 `Result`/`Cert` 回傳；可變狀態僅出現在 `RegFile16`
/// （與 RoB 執行期一致）與 `Rng`。

///|
pub let eps : Double = 1.0e-12

///|
pub let eps_abs : Double = 1.0e-9

///|
/// 是否為有限浮點（以 `x - x == 0` 判斷，避免依賴特定 core 版本 API）
pub fn is_finite(x : Double) -> Bool {
  x - x == 0.0
}

///|
/// 安全 log2：p <= 0 一律回 0（熵的 0 log 0 = 0 慣例），非有限值回 0
pub fn safe_log2(p : Double) -> Double {
  if p <= 0.0 {
    0.0
  } else if !is_finite(p) {
    0.0
  } else {
    @math.log2(p)
  }
}

///|

///|
pub fn is_nan(x : Double) -> Bool {
  x != x
}

///|
pub fn clamp(x : Double, lo : Double, hi : Double) -> Double {
  if x < lo {
    lo
  } else if x > hi {
    hi
  } else {
    x
  }
}

///|
/// 近似相等（絕對 + 相對混合容差）
pub fn near(a : Double, b : Double, tol : Double) -> Bool {
  if a == b {
    return true
  }
  if !is_finite(a) || !is_finite(b) {
    return false
  }
  let diff = (a - b).abs()
  diff <= tol || diff <= tol * (a.abs() + b.abs())
}

///|
/// 固定小數位格式化（不依賴 printf；四捨五入，支援負數與 digits = 0）
/// 用於報告表格對齊輸出。
pub fn fmt_fixed(x : Double, digits : Int32) -> String {
  if !is_finite(x) {
    return if x != x { "nan" } else if x > 0.0 { "inf" } else { "-inf" }
  }
  let scale = @math.pow(10.0, digits.to_double())
  let scaled = x * scale
  // 對極大值避免 to_int 溢位
  if !is_finite(scaled) || scaled.abs() > 4.0e8 {
    return x.to_string()
  }
  let rounded = if scaled >= 0.0 {
    (scaled + 0.5).to_int()
  } else {
    (scaled - 0.5).to_int()
  }
  let neg = rounded < 0
  let a = if neg { -rounded } else { rounded }
  let denom = if digits <= 0 { 1 } else { scale.to_int() }
  let ip = a / denom
  let mut frac = a % denom
  let sb = StringBuilder()
  if neg {
    sb.write_char('-')
  }
  sb.write_string(ip.to_string())
  if digits > 0 {
    sb.write_char('.')
    let mut pow = denom / 10
    while pow > 0 {
      sb.write_string((frac / pow).to_string())
      frac = frac % pow
      pow = pow / 10
    }
  }
  sb.to_string()
}

///|
/// 寬度固定的字串補白（表格排版用）
pub fn pad(s : String, width : Int32) -> String {
  let mut out = s
  let mut n = s.length()
  while n < width {
    out = out + " "
    n = n + 1
  }
  out
}

///|
/// 左補白（數值欄位右對齊）
pub fn pad_left(s : String, width : Int32) -> String {
  let mut out = s
  let mut n = s.length()
  while n < width {
    out = " " + out
    n = n + 1
  }
  out
}

///|
/// 語意化憑證：任何「驗證」函式統一回傳它，讓上層可一致地做 `&&` 組合與報表輸出。
/// - `holds`：結論是否成立
/// - `slack`：裕度（>0 代表有餘裕；負值代表違反量）
/// - `note`：人類可讀的一句話（含見證或反例）
/// - `witness`：可選的見證資料（反例座標、週期、分布 …）
#derive(Debug)
pub(all) struct Cert {
  holds : Bool
  slack : Double
  note : String
  witness : Array[Double]
}

///|
pub fn Cert::ok(note : String) -> Cert {
  { holds: true, slack: 0.0, note, witness: [], }
}

///|
pub fn Cert::with_slack(slack : Double, note : String) -> Cert {
  { holds: slack >= 0.0, slack, note, witness: [], }
}

///|
pub fn Cert::fail(note : String, witness : Array[Double]) -> Cert {
  { holds: false, slack: -1.0, note, witness, }
}

///|
/// 憑證串接：全部成立才算成立；slack 取最小（最緊的瓶頸）
pub fn cert_and(a : Cert, b : Cert) -> Cert {
  {
    holds: a.holds && b.holds,
    slack: if a.slack < b.slack {
      a.slack
    } else {
      b.slack
    },
    note: a.note + " ∧ " + b.note,
    witness: if a.witness.length() > 0 {
      a.witness
    } else {
      b.witness
    },
  }
}

///|
/// 憑證轉單行報表（表格用）
pub fn Cert::line(self : Cert) -> String {
  (if self.holds { "PASS" } else { "FAIL" }) +
  "|slack=" +
  fmt_fixed(self.slack, 6) +
  "|" +
  self.note
}

///|
/// splitmix64 確定性隨機源：同一 seed 必得同一序列，使所有「數值實驗」可重現
/// （避免快照測試因 RNG 實作變動而抖動）
#derive(Debug)
pub(all) struct Rng {
  mut state : UInt64
}

///|
pub fn Rng::new(seed : UInt64) -> Rng {
  { state: seed, }
}

///|
pub fn Rng::next_u64(self : Rng) -> UInt64 {
  self.state = self.state + 0x9E3779B97F4A7C15UL
  let mut z = self.state
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL
  z ^ (z >> 31)
}

///|
/// [0,1) 均勻分布
pub fn Rng::next_double(self : Rng) -> Double {
  let v = self.next_u64() >> 11
  v.to_double() / 9007199254740992.0
}

///|
/// [lo, hi) 均勻分布
pub fn Rng::uniform(self : Rng, lo : Double, hi : Double) -> Double {
  lo + (hi - lo) * self.next_double()
}

///|
/// 標準常態（Box–Muller，一階結果即可；測試僅需統計性質）
pub fn Rng::normal(self : Rng) -> Double {
  let u1 = if self.next_double() <= 0.0 { 1.0e-12 } else { self.next_double() }
  let u2 = self.next_double()
  @math.ln(u1).abs().sqrt() *
  @math.cos(2.0 * 3.141592653589793 * u2) *
  1.4142135623730951
}

///|
/// 從整數 [0, n) 抽樣
pub fn Rng::rand_int(self : Rng, n : Int32) -> Int32 {
  if n <= 1 {
    0
  } else {
    (self.next_u64() % n.to_uint64()).to_int()
  }
}

///|
/// 位元計數（UInt64）：`popcount`。放在核心層是因為名詞 37（k-歸納）與
/// 名詞 39（控制不變核）都以位元遮罩表示狀態集合，需要同一個計數實作。
pub fn popcount(x : UInt64) -> Int32 {
  let mut v = x
  let mut c = 0
  while v != 0UL {
    v = v & (v - 1UL)
    c = c + 1
  }
  c
}

///|
/// 子集熵向量：`h[mask] = H(X_mask)`，mask ∈ [0, 2^n)，`h[0] = 0`。
/// 以位元遮罩索引的好處：所有資訊測度都變成「整數索引 + 加減」，
/// 使 H(X|Y)、I(X;Y|Z)、Ingleton 差等定理可被「算出來」而非「推出來」。
#derive(Debug)
pub(all) struct SumEv {
  n : Int32
  h : Array[Double]
}

///|
/// 由 n 個離散變數的原子權重建構子集熵向量。
/// `atoms[i]` 是第 i 個原子的編碼（第 j 位 = 第 j 個變數的取值），
/// `weights[i]` 為其（未正規化）機率。O(2^n · 原子數)。
pub fn SumEv::from_atoms(
  n : Int32,
  atoms : Array[Int32],
  weights : Array[Double],
) -> Result[SumEv, String] {
  if n <= 0 || n > 8 {
    return Err("SumEv 僅支援 1..8 個變數（2^n 子集表）")
  }
  if atoms.length() != weights.length() || atoms.length() == 0 {
    return Err("原子編碼與權重長度不一致或為空")
  }
  let size = 1 << n
  let mut total = 0.0
  for w in weights {
    if w < 0.0 {
      return Err("原子權重不可為負")
    }
    total = total + w
  }
  if total <= 0.0 {
    return Err("原子權重總和必須為正")
  }
  // 每個 mask 的邊際分布
  let h = Array::make(size, 0.0)
  for mask = 1; mask < size; mask = mask + 1 {
    let cells = Array::make(size, 0.0)
    for i = 0; i < atoms.length(); i = i + 1 {
      let key = atoms[i] & mask
      cells[key] = cells[key] + weights[i] / total
    }
    let mut ent = 0.0
    for c in cells {
      if c > 0.0 {
        ent = ent - c * safe_log2(c)
      }
    }
    h[mask] = ent
  }
  Ok({ n, h, })
}

///|
/// 由「位元字串列表 + 權重」建構（方便寫測試與教學）
pub fn SumEv::from_bits(
  weights_by_atom : Array[(Array[Bool], Double)],
) -> Result[SumEv, String] {
  if weights_by_atom.length() == 0 {
    return Err("不可為空")
  }
  let n = weights_by_atom[0].0.length()
  let atoms : Array[Int32] = []
  let ws : Array[Double] = []
  for pair in weights_by_atom {
    let (bits, w) = pair
    if bits.length() != n {
      return Err("所有原子的變數個數必須一致")
    }
    let mut code = 0
    for j = 0; j < n; j = j + 1 {
      if bits[j] {
        code = code | (1 << j)
      }
    }
    atoms.push(code)
    ws.push(w)
  }
  SumEv::from_atoms(n, atoms, ws)
}

///|
/// H(X_mask)
pub fn SumEv::entropy(self : SumEv, mask : Int32) -> Double {
  let m = mask & ((1 << self.n) - 1)
  self.h[m]
}

///|
/// [REQ-07] H(X_A | X_B) = H(A ∪ B) - H(B)（Shannon 條件熵，Shannon 單位）
pub fn SumEv::cond_entropy(self : SumEv, a : Int32, b : Int32) -> Double {
  let u = a | b
  let v = self.entropy(u) - self.entropy(b)
  if v < 0.0 && v > -1.0e-12 {
    0.0
  } else {
    v
  }
}

///|
/// [REQ-08] 鏈式法則殘差：H(X_A, X_B) - [H(X_A) + H(X_B | X_A)]，應恆為 0
pub fn SumEv::chain_residual(self : SumEv, a : Int32, b : Int32) -> Double {
  let lhs = self.entropy(a | b)
  let rhs = self.entropy(a) + self.cond_entropy(b, a)
  (lhs - rhs).abs()
}

///|
/// [REQ-08] 三元鏈式分解殘差：H(A,B,C) = H(A) + H(B|A) + H(C|A,B)
pub fn SumEv::chain_residual3(
  self : SumEv,
  a : Int32,
  b : Int32,
  c : Int32,
) -> Double {
  let lhs = self.entropy(a | b | c)
  let rhs = self.entropy(a) +
    self.cond_entropy(b, a) +
    self.cond_entropy(c, a | b)
  (lhs - rhs).abs()
}

///|
/// 互資訊 I(X_A; X_B) = H(A) + H(B) - H(A ∪ B)（可能因浮點略負，夾回 0）
pub fn SumEv::mutual_info(self : SumEv, a : Int32, b : Int32) -> Double {
  let v = self.entropy(a) + self.entropy(b) - self.entropy(a | b)
  if v < 0.0 && v > -1.0e-10 {
    0.0
  } else {
    v
  }
}

///|
/// 條件互資訊 I(X_A; X_B | X_C)
pub fn SumEv::cond_mutual_info(
  self : SumEv,
  a : Int32,
  b : Int32,
  c : Int32,
) -> Double {
  let v = self.cond_entropy(a, c) - self.cond_entropy(a, b | c)
  if v < 0.0 && v > -1.0e-10 {
    0.0
  } else {
    v
  }
}

///|
/// 三元互動資訊 I(A;B;C) = H(A)+H(B)+H(C)-H(AB)-H(AC)-H(BC)+H(ABC)
/// 可為負 —— 「算出來」才看得到的反直覺事實。
pub fn SumEv::triple_mi(
  self : SumEv,
  a : Int32,
  b : Int32,
  c : Int32,
) -> Double {
  self.entropy(a) +
  self.entropy(b) +
  self.entropy(c) -
  self.entropy(a | b) -
  self.entropy(a | c) -
  self.entropy(b | c) +
  self.entropy(a | b | c)
}

///|
/// [REQ-12] Ingleton 差 d(A,B,C,D) = I(A;B|C) + I(A;B|D) + I(C;D) - I(A;B)。
/// d < 0 即「違反 Ingleton 不等式」，是 Shannon 不等式錐之外的鐵證。
pub fn SumEv::ingleton_diff(
  self : SumEv,
  a : Int32,
  b : Int32,
  c : Int32,
  d : Int32,
) -> Double {
  self.cond_mutual_info(a, b, c) +
  self.cond_mutual_info(a, b, d) +
  self.mutual_info(c, d) -
  self.mutual_info(a, b)
}

///|
/// Ingleton 分數（Dougherty 等定義）：d / H(ABCD)，用於比較不同分布的「違反強度」
pub fn SumEv::ingleton_score(
  self : SumEv,
  a : Int32,
  b : Int32,
  c : Int32,
  d : Int32,
) -> Double {
  let denom = self.entropy(a | b | c | d)
  if denom <= 0.0 {
    0.0
  } else {
    self.ingleton_diff(a, b, c, d) / denom
  }
}

///|
/// [REQ-12] Zhang–Yeung 非 Shannon 型不等式裕度：
/// 2I(C;D) ≤ I(A;B) + I(A;C,D) + 3I(C;D|A) + I(C;D|B)
/// 回傳 slack = 右式 - 左式（應恆 >= 0，且非 Shannon 型）。
pub fn SumEv::zhang_yeung_slack(
  self : SumEv,
  a : Int32,
  b : Int32,
  c : Int32,
  d : Int32,
) -> Double {
  let lhs = 2.0 * self.mutual_info(c, d)
  // I(A; C,D) = H(A) + H(C,D) - H(A,C,D)
  let i_a_cd = self.entropy(a) + self.entropy(c | d) - self.entropy(a | c | d)
  let i_cd_a = self.cond_mutual_info(c, d, a)
  let i_cd_b = self.cond_mutual_info(c, d, b)
  let rhs = self.mutual_info(a, b) + i_a_cd + 3.0 * i_cd_a + i_cd_b
  rhs - lhs
}

///|
/// 時間共享（time-sharing）凸組合：熵域是凸錐，故 h_λ = λh₁ + (1−λ)h₂ 亦為（幾乎）熵向量。
/// 用於展示「熵域凸性」與「Ingleton 差在凸組合下仍可取負」。
pub fn SumEv::convex_mix(self : SumEv, other : SumEv, lambda : Double) -> SumEv {
  let h = Array::make(self.h.length(), 0.0)
  for i = 0; i < h.length(); i = i + 1 {
    h[i] = lambda * self.h[i] + (1.0 - lambda) * other.h[i]
  }
  { n: self.n, h, }
}

///|
/// 熵向量的 L1 距離（用於「凸組合 / 時間共享」等定理的數值驗證）
pub fn SumEv::dist_l1(self : SumEv, other : SumEv) -> Double {
  let mut s = 0.0
  let size = if self.h.length() < other.h.length() {
    self.h.length()
  } else {
    other.h.length()
  }
  for i = 0; i < size; i = i + 1 {
    s = s + (self.h[i] - other.h[i]).abs()
  }
  s
}

///|
/// 以線性權重向量內積熵向量：sum_mask alpha[mask] * h[mask]
/// （所有線性資訊不等式都是這個形式的符號判定）
pub fn SumEv::lin_form(self : SumEv, alpha : Array[Double]) -> Double {
  let mut s = 0.0
  let size = if alpha.length() < self.h.length() {
    alpha.length()
  } else {
    self.h.length()
  }
  for i = 0; i < size; i = i + 1 {
    s = s + alpha[i] * self.h[i]
  }
  s
}

///|
/// BigInt 整數平方根（牛頓迭代，向下取整）。
///
/// 第十六輪去重：`r_loop14.mbt` 的 `bi_int_sqrt14` 與 `r_qe15.mbt` 的
/// `bi_isqrt15` 曾是逐字相同的兩份實作，現在都改呼叫本函式。
pub fn bigint_isqrt(a : BigInt) -> BigInt {
  if a.compare_int(0) <= 0 {
    return BigInt::from_int(0)
  }
  let mut x = a
  let mut y = (x + BigInt::from_int(1)) / BigInt::from_int(2)
  while y.compare(x) < 0 {
    x = y
    y = (x + a / x) / BigInt::from_int(2)
  }
  x
}

///|
/// 回傳「附加 `x` 之後的新陣列」，不改動輸入。
///
/// 第十六輪去重：`r_agent_s2.mbt` 曾對 `B4`／`String`／`Int64` 各寫一份
/// 逐字相同的複製，現在統一為這個泛型版本。
pub fn[T] array_push_new(a : Array[T], x : T) -> Array[T] {
  let out : Array[T] = []
  for y in a {
    out.push(y)
  }
  out.push(x)
  out
}
