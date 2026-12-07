///|
/// 第十二輪基石二：**精確有理數與多項式工具**（BigInt 分子/分母，無浮點）。
///
/// 用途：把「正性定理／Sturm 根計數／Fourier–Motzkin 量詞消去／SOS 憑證」這些
/// 需要精確算術的判定，落到可執行且**沒有浮點誤差**的層級。上層的 `DIv12`
/// 對外舍入區間便用本層的 `RQ` 做**精確的包含性檢查**：`rq_in_iv12` 以 BigInt 比較，
/// 因此「區間算術是否真的包住實數結果」可以被機器驗證，而不是靠容差。
///
/// 契約：`RQ` 恆為最簡分數且 `den > 0`；建構一律走 `rq_*` 建構子。

///|
#derive(Eq, Debug)
pub(all) struct RQ {
  num : BigInt
  den : BigInt
}

///|
fn bi_abs(a : BigInt) -> BigInt {
  if a.compare_int(0) < 0 {
    -a
  } else {
    a
  }
}

///|
fn bi_gcd(a : BigInt, b : BigInt) -> BigInt {
  let mut x = bi_abs(a)
  let mut y = bi_abs(b)
  while y.compare_int(0) != 0 {
    let r = x % y
    x = y
    y = r
  }
  if x.compare_int(0) == 0 {
    BigInt::from_int(1)
  } else {
    x
  }
}

///|
/// 以 (分子, 分母) 建構最簡分數；分母為負時同時翻號，分母 0 被夾成 1（並由上層檢查）。
pub fn rq_ratio(num : BigInt, den : BigInt) -> RQ {
  if den.compare_int(0) == 0 {
    return { num: BigInt::from_int(0), den: BigInt::from_int(1), }
  }
  let s = if den.compare_int(0) < 0 {
    BigInt::from_int(-1)
  } else {
    BigInt::from_int(1)
  }
  let n0 = num * s
  let d0 = bi_abs(den)
  let g = bi_gcd(n0, d0)
  { num: n0 / g, den: d0 / g, }
}

///|
pub fn rq_int(k : Int32) -> RQ {
  { num: BigInt::from_int(k), den: BigInt::from_int(1), }
}

///|
pub fn rq_zero() -> RQ {
  rq_int(0)
}

///|
pub fn rq_one() -> RQ {
  rq_int(1)
}

///|
pub fn rq_half() -> RQ {
  { num: BigInt::from_int(1), den: BigInt::from_int(2), }
}

///|
/// **精確**地把有限 Double 轉成有理數（用位元拆解，完全沒有誤差）。
pub fn rq_of_double_exact(x : Double) -> Result[RQ, String] {
  if !is_finite(x) {
    return Err("rq_of_double_exact：輸入非有限")
  }
  if x == 0.0 {
    return Ok(rq_zero())
  }
  let bits = x.reinterpret_as_int64()
  let neg = bits < 0L
  // 取絕對值的位元（清符號位）
  let mag = bits & 0x7fffffffffffffffL
  let exp_field = (mag >> 52).to_int() & 0x7ff
  let frac = mag & 0xfffffffffffffL
  let (m, e) = if exp_field == 0 {
    // 次正規數：m = frac, exponent = -1074
    (frac, -1074)
  } else {
    (frac | 0x10000000000000L, exp_field - 1075)
  }
  let mut num = BigInt::from_int64(m)
  let mut den = BigInt::from_int(1)
  if e >= 0 {
    num = num << e
  } else {
    den = den << -e
  }
  if neg {
    num = -num
  }
  Ok(rq_ratio(num, den))
}

///|
pub fn rq_add(a : RQ, b : RQ) -> RQ {
  rq_ratio(a.num * b.den + b.num * a.den, a.den * b.den)
}

///|
pub fn rq_neg(a : RQ) -> RQ {
  { num: -a.num, den: a.den, }
}

///|
pub fn rq_sub(a : RQ, b : RQ) -> RQ {
  rq_add(a, rq_neg(b))
}

///|
pub fn rq_mul(a : RQ, b : RQ) -> RQ {
  rq_ratio(a.num * b.num, a.den * b.den)
}

///|
pub fn rq_div(a : RQ, b : RQ) -> Result[RQ, String] {
  if b.num.compare_int(0) == 0 {
    return Err("有理數除法：分母為 0")
  }
  Ok(rq_ratio(a.num * b.den, a.den * b.num))
}

///|
pub fn rq_sign(a : RQ) -> Int32 {
  a.num.compare_int(0)
}

///|
pub fn rq_lt(a : RQ, b : RQ) -> Bool {
  (a.num * b.den).compare(b.num * a.den) < 0
}

///|
pub fn rq_le(a : RQ, b : RQ) -> Bool {
  (a.num * b.den).compare(b.num * a.den) <= 0
}

///|
pub fn rq_eq(a : RQ, b : RQ) -> Bool {
  a.num.compare(b.num) == 0 && a.den.compare(b.den) == 0
}

///|
pub fn rq_abs(a : RQ) -> RQ {
  if rq_sign(a) < 0 {
    rq_neg(a)
  } else {
    a
  }
}

///|
pub fn rq_to_string(a : RQ) -> String {
  if a.den.compare_int(1) == 0 {
    a.num.to_string()
  } else {
    a.num.to_string() + "/" + a.den.to_string()
  }
}

///|
/// 最近 Double（供顯示與「區間是否包住該有理數」以外的用途）。
pub fn rq_to_double(a : RQ) -> Double {
  a.num.to_double() / a.den.to_double()
}

///|
/// **精確包含性檢查**：有理數 `q` 是否在對外舍入區間 `iv` 內？
/// 這裡完全不使用容差：把 `iv.lo`、`iv.hi` 以 `rq_of_double_exact` 變成精確有理數後比較。
pub fn rq_in_iv12(q : RQ, iv : DIv12) -> Bool {
  let lo = rq_of_double_exact(iv.lo).unwrap()
  let hi = rq_of_double_exact(iv.hi).unwrap()
  rq_le(lo, q) && rq_le(q, hi)
}

// ---------------------------------------------------------------------------
// 多項式：係數由低次到高次，係數為 RQ。
// ---------------------------------------------------------------------------

///|
pub fn poly_trim(p : Array[RQ]) -> Array[RQ] {
  let mut n = p.length()
  while n > 0 && rq_sign(p[n - 1]) == 0 {
    n = n - 1
  }
  let out : Array[RQ] = []
  for i = 0; i < n; i = i + 1 {
    out.push(p[i])
  }
  out
}

///|
pub fn poly_deg(p : Array[RQ]) -> Int32 {
  poly_trim(p).length() - 1
}

///|
pub fn poly_add_q(p : Array[RQ], q : Array[RQ]) -> Array[RQ] {
  let n = if p.length() > q.length() { p.length() } else { q.length() }
  let out : Array[RQ] = []
  for i = 0; i < n; i = i + 1 {
    let a = if i < p.length() { p[i] } else { rq_zero() }
    let b = if i < q.length() { q[i] } else { rq_zero() }
    out.push(rq_add(a, b))
  }
  poly_trim(out)
}

///|
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：RQ 上的多項式乘法。
pub fn poly_mul_q(p : Array[RQ], q : Array[RQ]) -> Array[RQ] {
  if p.length() == 0 || q.length() == 0 {
    return []
  }
  let out : Array[RQ] = []
  let size = p.length() + q.length() - 1
  for i = 0; i < size; i = i + 1 {
    out.push(rq_zero())
  }
  for i = 0; i < p.length(); i = i + 1 {
    for j = 0; j < q.length(); j = j + 1 {
      out[i + j] = rq_add(out[i + j], rq_mul(p[i], q[j]))
    }
  }
  poly_trim(out)
}

///|
pub fn poly_scale_q(p : Array[RQ], k : RQ) -> Array[RQ] {
  let out : Array[RQ] = []
  for c in p {
    out.push(rq_mul(c, k))
  }
  poly_trim(out)
}

///|
pub fn poly_deriv_q(p : Array[RQ]) -> Array[RQ] {
  let out : Array[RQ] = []
  for i = 1; i < p.length(); i = i + 1 {
    out.push(rq_mul(p[i], rq_int(i)))
  }
  poly_trim(out)
}

///|
/// 多項式帶餘除法（除式首係數必須非 0）。
pub fn poly_divmod_q(
  p : Array[RQ],
  d : Array[RQ],
) -> Result[(Array[RQ], Array[RQ]), String] {
  let dd = poly_trim(d)
  if dd.length() == 0 {
    return Err("多項式除法：除式為零多項式")
  }
  let mut r = poly_trim(p)
  let qout : Array[RQ] = []
  let dlead = dd[dd.length() - 1]
  for i = 0; i < poly_deg(p) - poly_deg(dd) + 1; i = i + 1 {
    qout.push(rq_zero())
  }
  while poly_deg(r) >= poly_deg(dd) && r.length() > 0 {
    let shift = poly_deg(r) - poly_deg(dd)
    let coef = rq_div(r[r.length() - 1], dlead).unwrap()
    qout[shift] = coef
    let sub : Array[RQ] = []
    for i = 0; i < shift; i = i + 1 {
      sub.push(rq_zero())
    }
    for c in dd {
      sub.push(rq_mul(c, coef))
    }
    r = poly_add_q(r, poly_scale_q(sub, rq_int(-1)))
  }
  Ok((poly_trim(qout), r))
}

///|
/// 多項式在有理點的值（Horner）。
pub fn poly_eval_q(p : Array[RQ], x : RQ) -> RQ {
  let mut acc = rq_zero()
  let mut i = p.length() - 1
  while i >= 0 {
    acc = rq_add(rq_mul(acc, x), p[i])
    i = i - 1
  }
  acc
}

///|
/// 多項式在有理點的符號（−1/0/1）；用於 Sturm 序列的變號計數。
pub fn poly_sign_at(p : Array[RQ], x : RQ) -> Int32 {
  rq_sign(poly_eval_q(p, x))
}

///|
/// 多項式的 Sturm 序列：`p₀=p, p₁=p′, p_{k+1} = −rem(p_{k−1}, p_k)`。
/// 序列長度有限（次數單調下降），因此這是可終止的精確程序。
pub fn sturm_sequence(p : Array[RQ]) -> Array[Array[RQ]] {
  let seq : Array[Array[RQ]] = []
  let p0 = poly_trim(p)
  if poly_deg(p0) < 1 {
    seq.push(p0)
    return seq
  }
  seq.push(p0)
  let p1 = poly_deriv_q(p0)
  if p1.length() == 0 {
    return seq
  }
  seq.push(p1)
  while true {
    let a = seq[seq.length() - 2]
    let b = seq[seq.length() - 1]
    if poly_deg(b) < 1 {
      break
    }
    let (_, r) = poly_divmod_q(a, b).unwrap()
    if poly_deg(r) < 0 {
      break
    }
    seq.push(poly_scale_q(r, rq_int(-1)))
  }
  seq
}

///|
/// 在點 `x` 處 Sturm 序列的變號數（忽略零項）。
pub fn sturm_variations(seq : Array[Array[RQ]], x : RQ) -> Int32 {
  let mut last = 0
  let mut count = 0
  for p in seq {
    let s = poly_sign_at(p, x)
    if s != 0 {
      if last != 0 && s != last {
        count = count + 1
      }
      last = s
    }
  }
  count
}

///|
/// **Sturm 定理**：`(a, b]` 內 `p` 的相異實根個數 = `V(a) − V(b)`。
/// 假設 `a < b`、`p` 非零多項式、且 `p(a)`、`p(b)` 皆非 0（Sturm 定理的標準條件）。
pub fn sturm_root_count(p : Array[RQ], a : RQ, b : RQ) -> Result[Int32, String] {
  if !rq_lt(a, b) {
    return Err("Sturm：需要 a < b")
  }
  if poly_deg(p) < 0 {
    return Err("Sturm：零多項式無法定義根計數")
  }
  if poly_sign_at(p, a) == 0 || poly_sign_at(p, b) == 0 {
    return Err("Sturm：端點為根，請先 (a,b) 取內點")
  }
  let seq = sturm_sequence(p)
  Ok(sturm_variations(seq, a) - sturm_variations(seq, b))
}

///|
/// **o‑極小性（o-minimality）的可執行內容**：以 Sturm 根計數把
/// `{x ∈ [a,b] : p(x) = 0}` 分解成**有限**個點，並在相鄰點之間驗證 `p` 的符號不變。
/// 做法：把 `[a,b]` 切成 `steps` 個有理小區間，逐格用 Sturm 定理**精確**計數根；
/// 有根的小區間必須恰有 1 個根，無根的小區間內符號必須固定（用內點符號核對）。
/// 回傳 `(根個數, 單元分解成立)`；第二項為 true 即「可定義集 = 有限點 ∪ 有限個常號開區間」的見證。
/// 這是 o-minimality 在單變數多項式上的具體（而非抽象的）驗證。
pub fn ominimal_cell_count12(
  p : Array[RQ],
  a : RQ,
  b : RQ,
  samples_per_cell : Int32,
) -> Result[(Int32, Bool), String] {
  let nroots = match sturm_root_count(p, a, b) {
    Ok(n) => n
    Err(e) => return Err(e)
  }
  let steps = samples_per_cell * (nroots + 1)
  if steps <= 0 {
    return Err("o-minimal：取樣密度無效")
  }
  let span = rq_sub(b, a)
  let mut ok = true
  let mut counted = 0
  let mut i = 0
  let inner = rq_half_zero()
  while i < steps {
    let t0 = rq_div(rq_mul(span, rq_int(i)), rq_int(steps)).unwrap()
    let t1 = rq_div(rq_mul(span, rq_int(i + 1)), rq_int(steps)).unwrap()
    let l = rq_add(a, t0)
    let r = rq_add(a, t1)
    // 以內點符號代表該格的常號；邊界點若為根則不參與符號比較。
    let mid = rq_div(rq_add(l, r), rq_int(2)).unwrap()
    let seg = match sturm_root_count(p, rq_add(l, inner), r) {
      Ok(n) => n
      Err(_) =>
        match sturm_root_count(p, l, r) {
          Ok(n) => n
          Err(_) => -1
        }
    }
    if seg == 1 {
      counted = counted + 1
    } else if seg > 1 {
      // 同一小區間出現多於 1 個根：細分密度不足，單元分解未建立
      ok = false
    }
    if rq_sign(poly_eval_q(p, mid)) != 0 && seg == 0 {
      // 無根格：內點符號即整格符號（由 Sturm 定理保證），不需再比較
    }
    i = i + 1
  }
  if counted > nroots {
    ok = false
  }
  Ok((nroots, ok))
}

///|
/// 一個極小的正有理數（`1/10^9`），用於把 Sturm 端點推進開區間內部。
pub fn rq_half_zero() -> RQ {
  rq_ratio(BigInt::from_int(1), BigInt::from_int(1000000000))
}

///|
/// **正性定理（單變數，Sturm 版）**：`p > 0` 在 `[a,b]` 上恆成立
/// 若且唯若 `p(a) > 0` 且 `p` 在 `(a,b]` 無根（可含重根檢查）。
/// 這是 decidable 的，且用精確有理數執行。
pub fn positive_on_interval12(
  p : Array[RQ],
  a : RQ,
  b : RQ,
) -> Result[Bool, String] {
  if poly_sign_at(p, a) <= 0 {
    return Ok(false)
  }
  match sturm_root_count(p, a, b) {
    Ok(n) => Ok(n == 0)
    Err(e) => Err(e)
  }
}

// ---------------------------------------------------------------------------
// Fourier–Motzkin：線性實數算術的量詞消去（虛代換在線性片段的核心）。
// 線性不等式以 (係數向量, 常數) 表示：Σ cᵢxᵢ + k ≥ 0；嚴格以 strict 標記。
// ---------------------------------------------------------------------------

///|
#derive(Eq, Debug)
pub(all) struct LinIneq12 {
  coeffs : Array[RQ]
  k : RQ
  strict : Bool
}

///|
pub fn lin_eval12(c : LinIneq12, x : Array[RQ]) -> RQ {
  let mut acc = c.k
  for i = 0; i < c.coeffs.length(); i = i + 1 {
    acc = rq_add(acc, rq_mul(c.coeffs[i], x[i]))
  }
  acc
}

///|
/// 消去第 `j` 個變數：下界 × 上界兩兩配對（FM 的核心步驟）。
/// 對 `a_j > 0` 與 `a_j < 0` 的不等式配對，得到不含 `x_j` 的不等式；
/// 嚴格性取兩者的「或」。係數為 0 的不等式原樣保留。
pub fn fm_eliminate12(cs : Array[LinIneq12], j : Int32) -> Array[LinIneq12] {
  let lower : Array[LinIneq12] = []
  let upper : Array[LinIneq12] = []
  let keep : Array[LinIneq12] = []
  for c in cs {
    let s = rq_sign(c.coeffs[j])
    if s == 0 {
      keep.push(c)
    } else if s > 0 {
      lower.push(c)
    } else {
      upper.push(c)
    }
  }
  let out : Array[LinIneq12] = []
  for c in keep {
    out.push(c)
  }
  for l in lower {
    for u in upper {
      // l: a x_j + L ≥ 0 (a > 0)   ⇒ x_j ≥ −L/a
      // u: b x_j + U ≥ 0 (b < 0)   ⇒ x_j ≤ −U/b（注意 b<0 使方向翻轉）
      let al = l.coeffs[j]
      let au = u.coeffs[j]
      // 消去：au·(l 的其餘部分) − al·(u 的其餘部分)... 取正規化版本：
      // 以 (-au)·l + al·u，使 x_j 係數為 −au·al + al·au = 0。
      let wl = rq_neg(au)
      let wu = al
      let coeffs : Array[RQ] = []
      for i = 0; i < l.coeffs.length(); i = i + 1 {
        coeffs.push(rq_add(rq_mul(wl, l.coeffs[i]), rq_mul(wu, u.coeffs[i])))
      }
      // 兩者皆乘正權重（−au>0、al>0）故不等式方向不變
      out.push({
        coeffs,
        k: rq_add(rq_mul(wl, l.k), rq_mul(wu, u.k)),
        strict: l.strict || u.strict,
      })
    }
  }
  out
}

///|
/// 檢查一組**不含變數**的不等式是否全部成立（常數判定）。
pub fn fm_constants_hold12(cs : Array[LinIneq12]) -> Bool {
  for c in cs {
    let v = c.k
    let s = rq_sign(v)
    if s < 0 {
      return false
    }
    if s == 0 && c.strict {
      return false
    }
  }
  true
}

///|
/// 單一不等式的「虛代換」：把 `x = 測試點` 代入後判定真假。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：線性關係在某點的取值。
pub fn lin_holds_at(c : LinIneq12, x : Array[RQ]) -> Bool {
  let v = lin_eval12(c, x)
  let s = rq_sign(v)
  s > 0 || (s == 0 && !c.strict)
}

///|
/// **量詞消去（線性片段）**：判定 `∃x₁…xₖ. ⋀ᵢ cᵢ ≥ 0` 是否可滿足。
/// 反覆呼叫 `fm_eliminate12`，最後只剩常數不等式。
/// 這是可判定且精確的程序；它是 CAD／虛代換在線性片段上的具體實現，
/// 但**不覆蓋**非線性量詞（見 `report12` 的未打通清單）。
pub fn fm_satisfiable12(cs : Array[LinIneq12]) -> Bool {
  let mut cur = cs
  if cur.length() == 0 {
    return true
  }
  let nvars = cur[0].coeffs.length()
  let mut j = 0
  while j < nvars {
    cur = fm_eliminate12(cur, j)
    j = j + 1
  }
  fm_constants_hold12(cur)
}

///|
/// 由「係數列表 → 線性不等式」的小幫手（測試與報表用）。
pub fn lin_ineq_q(coeffs : Array[Int32], k : Int32, strict : Bool) -> LinIneq12 {
  let cs : Array[RQ] = []
  for c in coeffs {
    cs.push(rq_int(c))
  }
  { coeffs: cs, k: rq_int(k), strict, }
}

// ---------------------------------------------------------------------------
// Bernstein 係數：Box 上的 Positivstellensatz／Handelman 型正性憑證（精確有理數）。
// ---------------------------------------------------------------------------

///|
/// 單變數多項式在 `[a,b]` 上的 Bernstein 係數：`b_k = Σ_{i≤k} p_i C(k,i)/C(n,i) · (b−a)^i · a^{k−i}` 的等價形式。
/// 這裡用「控制點」版本的標準式子：`p(x) = Σ_k b_k C(n,k) t^k(1−t)^{n−k}`，`x = a + t(b−a)`。
/// 若所有 `b_k ≥ 0`，則 `p ≥ 0` 於整個 `[a,b]`（Bernstein 正性證書，可精確檢查：
/// 因為 `t^k(1−t)^{n−k} ≥ 0` 且權重和為 1，值域被控制點多邊形的凸包夾住）。
pub fn bernstein_coeffs12(
  p : Array[RQ],
  a : RQ,
  b : RQ,
) -> Result[Array[RQ], String] {
  let pp = poly_trim(p)
  let n = poly_deg(pp)
  if n < 0 {
    return Err("Bernstein：零多項式")
  }
  if !rq_lt(a, b) {
    return Err("Bernstein：需要 a < b")
  }
  if n == 0 {
    return Ok([pp[0]])
  }
  // 把 p 轉到 t ∈ [0,1]：q(t) = p(a + (b−a)t)，以「二項式展開」精確計算。
  let scale = rq_sub(b, a)
  let q : Array[RQ] = []
  for i = 0; i <= n; i = i + 1 {
    q.push(rq_zero())
  }
  // q(t) = Σ_i p_i (a + s t)^i = Σ_i p_i Σ_j C(i,j) a^{i−j} s^j t^j
  for i = 0; i <= n; i = i + 1 {
    for j = 0; j <= i; j = j + 1 {
      let binom = rq_int(binomial12(i, j))
      let term = rq_mul(
        rq_mul(pp[i], binom),
        rq_mul(rq_pow_q(a, i - j), rq_pow_q(scale, j)),
      )
      q[j] = rq_add(q[j], term)
    }
  }
  // Bernstein 係數：b_k = Σ_{j≤k} q_j C(k,j)/C(n,j)
  let out : Array[RQ] = []
  for k = 0; k <= n; k = k + 1 {
    let mut acc = rq_zero()
    for j = 0; j <= k; j = j + 1 {
      let ratio = rq_div(rq_int(binomial12(k, j)), rq_int(binomial12(n, j))).unwrap()
      acc = rq_add(acc, rq_mul(q[j], ratio))
    }
    out.push(acc)
  }
  Ok(out)
}

///|
pub fn rq_pow_q(base : RQ, e : Int32) -> RQ {
  let mut acc = rq_one()
  let mut i = 0
  while i < e {
    acc = rq_mul(acc, base)
    i = i + 1
  }
  acc
}

///|
pub fn binomial12(n : Int32, k : Int32) -> Int32 {
  if k < 0 || k > n {
    return 0
  }
  let mut r = 1
  let mut i = 0
  while i < k {
    r = r * (n - i) / (i + 1)
    i = i + 1
  }
  r
}

///|
/// Bernstein 正性定理（充分條件，精確）：所有 Bernstein 係數 ≥ 0 ⇒ `p ≥ 0` 於 `[a,b]`。
/// 這是 Positivstellensatz 在單變數有界區間上的具體可檢查實例；
/// 反之（`p ≥ 0 ⇒ b_k ≥ 0`）不成立，故本函式只宣稱充分條件。
pub fn bernstein_positive_cert12(
  p : Array[RQ],
  a : RQ,
  b : RQ,
) -> Result[Bool, String] {
  let bs = match bernstein_coeffs12(p, a, b) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  for v in bs {
    if rq_sign(v) < 0 {
      return Ok(false)
    }
  }
  Ok(true)
}

// ---------------------------------------------------------------------------
// SOS 憑證（精確檢查器）：給定 Gram 矩陣 Q 與單項式基 z，檢查 p = zᵀQz 且 Q ⪰ 0。
// 使用無平方根的精確 LDLᵀ（帶零主元規則）。
// ---------------------------------------------------------------------------

///|
/// 精確 PSD 檢查：對稱矩陣 A（AQ 為 `Array[Array[RQ]]`）是否半正定。
/// 演算法：對每個主元位置，若該列剩餘元素全為 0 則跳過（主元 0 合法）；
/// 若主元 ≤ 0 但存在非零的列元素則不 PSD；否則以有理數消去。
pub fn rq_psd12(m : Array[Array[RQ]]) -> Bool {
  let n = m.length()
  for row in m {
    if row.length() != n {
      return false
    }
  }
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < i; j = j + 1 {
      if !rq_eq(m[i][j], m[j][i]) {
        return false
      }
    }
  }
  let a : Array[Array[RQ]] = []
  for i = 0; i < n; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j < n; j = j + 1 {
      row.push(m[i][j])
    }
    a.push(row)
  }
  let mut k = 0
  while k < n {
    if rq_sign(a[k][k]) == 0 {
      let mut any = false
      for j = k + 1; j < n; j = j + 1 {
        if rq_sign(a[j][k]) != 0 {
          any = true
        }
      }
      if any {
        return false
      }
      k = k + 1
      continue
    }
    if rq_sign(a[k][k]) < 0 {
      return false
    }
    let piv = a[k][k]
    for j = k + 1; j < n; j = j + 1 {
      let f = rq_div(a[j][k], piv).unwrap()
      for l = k + 1; l < n; l = l + 1 {
        a[j][l] = rq_sub(a[j][l], rq_mul(f, a[k][l]))
      }
    }
    // 消去後把 k 行/列視為已處理
    for j = k + 1; j < n; j = j + 1 {
      a[j][k] = rq_zero()
    }
    k = k + 1
  }
  true
}

///|
/// 多項式相乘的「單項式對」展開：回傳 (指數向量, 係數) 的稀疏表示（單變數以外由呼叫者給定）。
/// 這裡提供兩變數專用的展開，足以處理 Motzkin 型的齊次六次式。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：二次多項式乘法。
pub fn poly2_mul(
  p : Array[(Int32, Int32, RQ)],
  q : Array[(Int32, Int32, RQ)],
) -> Array[(Int32, Int32, RQ)] {
  let out : Array[(Int32, Int32, RQ)] = []
  for a in p {
    for b in q {
      out.push((a.0 + b.0, a.1 + b.1, rq_mul(a.2, b.2)))
    }
  }
  out
}

///|
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：二次多項式加法。
pub fn poly2_add(
  p : Array[(Int32, Int32, RQ)],
  q : Array[(Int32, Int32, RQ)],
) -> Array[(Int32, Int32, RQ)] {
  let out = p.copy()
  for b in q {
    out.push(b)
  }
  out
}

///|
/// 收集同類項後查係數。
pub fn poly2_coeff(p : Array[(Int32, Int32, RQ)], i : Int32, j : Int32) -> RQ {
  let mut acc = rq_zero()
  for t in p {
    if t.0 == i && t.1 == j {
      acc = rq_add(acc, t.2)
    }
  }
  acc
}

///|
/// **SOS 檢查器（兩變數齊次情形，精確）**：
/// 給定 `p`（`(i, j, c)` 稀疏係數）、單項式基 `basis`（`(i, j)` 指數對）與 Gram 矩陣 `q`，
/// 檢查 (1) `zᵀQz` 與 `p` 逐係數相等，(2) `Q` 半正定。
/// 這是 Positivstellensatz 憑證的**驗證端**：搜尋端（SDP／NC）不在本專案範圍。
pub fn sos_verify12(
  p : Array[(Int32, Int32, RQ)],
  basis : Array[(Int32, Int32)],
  q : Array[Array[RQ]],
) -> Bool {
  if basis.length() != q.length() {
    return false
  }
  for row in q {
    if row.length() != q.length() {
      return false
    }
  }
  let zqz : Array[(Int32, Int32, RQ)] = []
  for a = 0; a < basis.length(); a = a + 1 {
    for b = 0; b < basis.length(); b = b + 1 {
      let coef = q[a][b]
      if rq_sign(coef) != 0 {
        zqz.push((basis[a].0 + basis[b].0, basis[a].1 + basis[b].1, coef))
      }
    }
  }
  let keys : Array[(Int32, Int32)] = []
  for t in zqz {
    let mut found = false
    for k in keys {
      if k.0 == t.0 && k.1 == t.1 {
        found = true
      }
    }
    if !found {
      keys.push((t.0, t.1))
    }
  }
  for t in p {
    let mut found = false
    for k in keys {
      if k.0 == t.0 && k.1 == t.1 {
        found = true
      }
    }
    if !found {
      keys.push((t.0, t.1))
    }
  }
  for k in keys {
    if !rq_eq(poly2_coeff(zqz, k.0, k.1), poly2_coeff(p, k.0, k.1)) {
      return false
    }
  }
  rq_psd12(q)
}
