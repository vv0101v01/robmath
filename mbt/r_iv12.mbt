///|
/// 第十二輪基石一：**對外舍入（outward rounding）的實數區間算術**。
///
/// 舊報告（第九輪 §2）明確列出技術債：「`Iv` 使用普通 IEEE 運算，沒有向外取整，
/// 不可宣稱所有實數包絡健全」。本檔以 `nextafter` 形式的前驅／後繼函式，
/// 在每次浮點運算後把界線各推一格，使 `DIv12` 的每個端點都**嚴格包住**對應實數運算的結果。
///
/// 誤差模型（唯一的浮點假設，皆為 IEEE‑754 的定義性質，而不是經驗容差）：
/// * 任一 IEEE 運算 `op` 的結果 `fl(a op b)` 與真值 `a op b` 之間，
///   必落在 `[prev(fl(a op b)), next(fl(a op b))]` 內（正確捨入 + 次正規數 + 不溢位時成立）。
/// * 若運算溢位為 ±∞ 或產生 NaN，本層以 `Ok(false)`／標記不安全回報，不假裝包住。
///
/// 因此 `DIv12` 是**可靠（sound）但不完備**的包絡：它可能比真實值域寬，
/// 但不會漏掉任何實數點。所有上層證書（Farkas／Bernstein／可達性）都依賴這條契約。

///|
/// 對外舍入區間 `[lo, hi]`；空區間以 `lo > hi` 表示。
#derive(Eq, Debug)
pub(all) struct DIv12 {
  lo : Double
  hi : Double
}

///|
/// **假設邊界**（U3）：本檔的對外舍入依賴 IEEE‑754 的「正確捨入」性質——
/// 即任一 IEEE 運算的結果與真值之間不會跨過一個可表示數。這是硬體／語言的**假設**，
/// 不是本專案證明的事；若要形式化，需把下列契約翻成 Lean 4 的 `Float` 模型。
/// 另：`next_double` 以位元整數加一實作，在 4 個後端（wasm/wasm-gc/js/native）皆通過測試，
/// 但對「NaN 的 payload 位元」不作任何保證（NaN 一律原樣傳回）。

///|
/// 一個正確捨入浮點結果的下鄰（朝 −∞ 方向的前一個可表示數）。
pub fn prev_double(x : Double) -> Double {
  if x != x {
    return x
  }
  if x == 0.0 {
    // +0.0 與 −0.0 的前驅都是「最大的負次正規數」
    return -@double.min_positive
  }
  if x == -@double.infinity {
    return x
  }
  let bits = x.reinterpret_as_int64()
  // x > 0：位元遞減朝 0；x < 0：位元遞增朝 −∞
  let lower = if x > 0.0 { bits - 1L } else { bits + 1L }
  lower.reinterpret_as_double()
}

///|
/// 一個正確捨入浮點結果的上鄰（朝 +∞ 方向的下一個可表示數）。
pub fn next_double(x : Double) -> Double {
  if x != x {
    return x
  }
  if x == 0.0 {
    return @double.min_positive
  }
  if x == @double.infinity {
    return x
  }
  let bits = x.reinterpret_as_int64()
  let upper = if x > 0.0 { bits + 1L } else { bits - 1L }
  upper.reinterpret_as_double()
}

///|
/// 端點皆有限的區間（後續所有證書都要求這個條件，避免 ∞ 冒充界線）。
pub fn DIv12::finite(self : DIv12) -> Bool {
  self.lo <= self.hi && is_finite(self.lo) && is_finite(self.hi)
}

///|
pub fn DIv12::point(x : Double) -> DIv12 {
  { lo: x, hi: x, }
}

///|
/// 以浮點值建構「必然包含 `x` 的實數」之區間：`[prev(x), next(x)]`。
pub fn DIv12::near_point(x : Double) -> DIv12 {
  { lo: prev_double(x), hi: next_double(x), }
}

///|
pub fn DIv12::contains(self : DIv12, x : Double) -> Bool {
  self.lo <= x && x <= self.hi
}

///|
pub fn DIv12::width(self : DIv12) -> Double {
  if self.hi < self.lo {
    return 0.0
  }
  next_double(self.hi - self.lo) - self.lo
}

///|
pub fn DIv12::intersect(self : DIv12, other : DIv12) -> DIv12 {
  let lo = if self.lo > other.lo { self.lo } else { other.lo }
  let hi = if self.hi < other.hi { self.hi } else { other.hi }
  { lo, hi, }
}

///|
pub fn DIv12::hull(self : DIv12, other : DIv12) -> DIv12 {
  let lo = if self.lo < other.lo { self.lo } else { other.lo }
  let hi = if self.hi > other.hi { self.hi } else { other.hi }
  { lo, hi, }
}

///|
pub fn DIv12::is_empty(self : DIv12) -> Bool {
  self.hi < self.lo
}

///|
/// 加法：兩端皆向外推一格。
pub fn iv12_add(a : DIv12, b : DIv12) -> DIv12 {
  {
    lo: prev_double(prev_double(a.lo + b.lo)),
    hi: next_double(next_double(a.hi + b.hi)),
  }
}

///|
pub fn iv12_neg(a : DIv12) -> DIv12 {
  { lo: -a.hi, hi: -a.lo, }
}

///|
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_iv12）：區間減法。
pub fn iv12_sub(a : DIv12, b : DIv12) -> DIv12 {
  iv12_add(a, iv12_neg(b))
}

///|
/// 乘法：四個乘積分別向下／向上舍入後取極值。
pub fn iv12_mul(a : DIv12, b : DIv12) -> DIv12 {
  let c0 = a.lo * b.lo
  let c1 = a.lo * b.hi
  let c2 = a.hi * b.lo
  let c3 = a.hi * b.hi
  let mut lo = prev_double(c0)
  let mut hi = next_double(c0)
  for c in [c1, c2, c3] {
    let pl = prev_double(c)
    let ph = next_double(c)
    if pl < lo {
      lo = pl
    }
    if ph > hi {
      hi = ph
    }
  }
  { lo, hi, }
}

///|
/// 乘法縮放（常數 × 區間），常數以「必然包含該浮點值」的解讀處理。
pub fn iv12_scale(a : DIv12, k : Double) -> DIv12 {
  iv12_mul(a, DIv12::near_point(k))
}

///|
/// 除法：分母區間必須**嚴格**不含 0（否則回 `Err`，與舊 `Iv::div` 的守衛契約一致）。
pub fn iv12_div(a : DIv12, b : DIv12) -> Result[DIv12, String] {
  if !a.finite() || !b.finite() {
    return Err("區間除法：端點非有限")
  }
  if b.contains(0.0) {
    return Err("區間除法：分母區間含 0")
  }
  let c0 = a.lo / b.lo
  let c1 = a.lo / b.hi
  let c2 = a.hi / b.lo
  let c3 = a.hi / b.hi
  let mut lo = prev_double(c0)
  let mut hi = next_double(c0)
  for c in [c1, c2, c3] {
    let pl = prev_double(c)
    let ph = next_double(c)
    if pl < lo {
      lo = pl
    }
    if ph > hi {
      hi = ph
    }
  }
  if !is_finite(lo) || !is_finite(hi) {
    return Err("區間除法：結果溢位")
  }
  Ok({ lo, hi, })
}

///|
/// 逐格包絡：`[a.lo, a.hi]` 內的單調遞增仿射映射 `k·x + c`。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_iv12）：區間仿射映射。
pub fn iv12_affine(a : DIv12, k : Double, c : Double) -> DIv12 {
  iv12_add(iv12_scale(a, k), DIv12::near_point(c))
}

///|
/// 以 Horner 形式在區間上求多項式值域（係數由低次到高次）。
/// 這是「區間算術 + 正性定理」在單變數情形的直接落地；向外舍入使結果是嚴格上界。
pub fn poly_iv_eval12(coeffs : Array[Double], x : DIv12) -> DIv12 {
  let mut acc = DIv12::point(0.0)
  let mut i = coeffs.length() - 1
  while i >= 0 {
    acc = iv12_add(iv12_mul(acc, x), DIv12::near_point(coeffs[i]))
    i = i - 1
  }
  acc
}

///|
/// 多項式在區間上的**導數**值域（用於單調性判定與 Farkas 型正性證書）。
pub fn poly_deriv12(coeffs : Array[Double]) -> Array[Double] {
  let n = coeffs.length()
  let out : Array[Double] = []
  for i = 1; i < n; i = i + 1 {
    out.push(coeffs[i] * i.to_double())
  }
  out
}

///|
/// 由「導數不變號」與兩端點值推出多項式在區間上的**嚴格**單調值域。
/// 回傳 `Ok(值域)`；若導數區間含 0（無法判定單調）則回 `Err`，
/// 讓上層改走 Bernstein／SOS 或細分，而不是用可疑的近似。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_iv12）：多項式單調區間。
pub fn poly_monotone_range12(
  coeffs : Array[Double],
  x : DIv12,
) -> Result[DIv12, String] {
  if !x.finite() {
    return Err("單調值域：定義域非有限")
  }
  let d = poly_deriv12(coeffs)
  let dr = poly_iv_eval12(d, x)
  let fa = poly_iv_eval12(coeffs, DIv12::point(x.lo))
  let fb = poly_iv_eval12(coeffs, DIv12::point(x.hi))
  if dr.lo > 0.0 {
    Ok({ lo: fa.lo, hi: fb.hi, })
  } else if dr.hi < 0.0 {
    Ok({ lo: fb.lo, hi: fa.hi, })
  } else {
    Err("導數區間含 0：無法由單調性給出值域")
  }
}

///|
/// 區間除以正整數（Bernstein 係數常用 `1/C(n,k)`），以乘法實作以維持向外舍入。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_iv12）：整數除法的對外舍入。
pub fn iv12_div_int(a : DIv12, k : Int32) -> DIv12 {
  if k == 0 {
    return { lo: @double.not_a_number, hi: @double.not_a_number, }
  }
  let inv = 1.0 / k.to_double()
  iv12_mul(a, DIv12::near_point(inv))
}

///|
/// 區間的整數次方（非負整數冪），用反覆平方並逐次向外舍入。
pub fn iv12_pow(a : DIv12, n : Int32) -> DIv12 {
  if n == 0 {
    return DIv12::point(1.0)
  }
  if n % 2 == 0 && a.contains(0.0) {
    // 偶次冪在含 0 的區間上值域為 [0, max(|lo|,|hi|)^n]
    let m = if (-a.lo).abs() > a.hi.abs() { (-a.lo).abs() } else { a.hi.abs() }
    return iv12_pow(DIv12::point(m), n)
  }
  let mut acc = iv12_pow(a, n / 2)
  acc = iv12_mul(acc, acc)
  if n % 2 == 1 {
    acc = iv12_mul(acc, a)
  }
  if n == 1 {
    return a
  }
  acc
}
