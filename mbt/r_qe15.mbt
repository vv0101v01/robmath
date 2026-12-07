///|
/// 第十五輪 · **U1：二次虛代換量詞消去（virtual substitution QE）**。
///
/// 表格 U1 的方法：Tarski 定理（實閉域可判定），演算法為 CAD（Collins）或
/// 虛代換（Weispfenning）。本模組實作單變數的根分割與精確符號檢查：當量詞自由公式的每個
/// 原子多項式次數 `≤ 2` 時，`∃x. Φ(x)` 在根分離預算內判定。
///
/// 演算法（單變數根分割）：
/// 1. 每個原子多項式（次數 ≤ 2）的實根把實線切成有限個區間；
/// 2. 在每個區間內，所有原子的符號恆定，故 `Φ` 的真值恆定；
/// 3. 只需檢查：每個根本身（以 `ℚ(√D)` 精確算術求值），以及每個區間內
///    一個有理樣本點（以有理數界逼近根與根之間的點）。
/// 任一處 `Φ` 為真 ⇒ `∃x.Φ` 為真；全部為假 ⇒ 為假。
///
/// **誠實邊界**：這是單變數次數 ≤ 2 的根分割判定。根分離有預算；超出預算回 Err，次數 > 2 的
/// 原子不在此片段內（`qe_fragment_ok15` 會拒絕）；一般 CAD（任意次數、多變數）
/// 仍未實作，見 `report15.md`。

// ---------------------------------------------------------------------------
// 1. 公式語法
// ---------------------------------------------------------------------------

///|
/// 原子：`p(x) ⋈ 0`，`p` 以係數低→高次的 `Array[RQ]` 表示（次數 ≤ 2）。
#derive(Debug)
pub(all) enum Atom15 {
  Lt(Array[RQ])
  Le(Array[RQ])
  Eq(Array[RQ])
  Ge(Array[RQ])
  Gt(Array[RQ])
}

///|
/// 量詞自由公式（單變數 `x`）。
#derive(Debug)
pub(all) enum Formula15 {
  Atom(Atom15)
  And(Array[Formula15])
  Or(Array[Formula15])
  Not(Formula15)
  Const(Bool)
}

///|
/// 取原子的多項式。
pub fn atom_poly15(a : Atom15) -> Array[RQ] {
  match a {
    Lt(p) => p
    Le(p) => p
    Eq(p) => p
    Ge(p) => p
    Gt(p) => p
  }
}

///|
/// 收集公式中的全部原子。
pub fn formula_atoms15(f : Formula15) -> Array[Atom15] {
  match f {
    Atom(a) => [a]
    And(fs) => {
      let out : Array[Atom15] = []
      for sub in fs {
        for a in formula_atoms15(sub) {
          out.push(a)
        }
      }
      out
    }
    Or(fs) => {
      let out : Array[Atom15] = []
      for sub in fs {
        for a in formula_atoms15(sub) {
          out.push(a)
        }
      }
      out
    }
    Not(sub) => formula_atoms15(sub)
    Const(_) => []
  }
}

///|
/// 片段檢查：全部原子多項式次數 ≤ 2（虛代換片段）。
pub fn qe_fragment_ok15(f : Formula15) -> Bool {
  for a in formula_atoms15(f) {
    if poly_deg(poly_trim(atom_poly15(a))) > 2 {
      return false
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 2. ℚ(√d) 上的精確符號
// ---------------------------------------------------------------------------

///|
/// `a + b√d` 的符號（`a, b ∈ ℚ`，`d ≥ 0`）。回傳 −1/0/1。
pub fn sign_surd15(a : RQ, b : RQ, d : RQ) -> Int32 {
  if rq_sign(b) == 0 || rq_sign(d) == 0 {
    return rq_sign(a)
  }
  if rq_sign(a) == 0 {
    return rq_sign(b)
  }
  if rq_sign(a) == rq_sign(b) {
    return rq_sign(a)
  }
  // a, b 異號：比較 a² 與 b²d
  let a2 = rq_mul(a, a)
  let b2d = rq_mul(rq_mul(b, b), d)
  let cmp = rq_sign(rq_sub(a2, b2d))
  if cmp == 0 {
    0
  } else if cmp > 0 {
    rq_sign(a)
  } else {
    rq_sign(b)
  }
}

///|
/// `A + B√d₁ + C√d₂` 的符號（`d₁, d₂ > 0`）。回傳 −1/0/1。
pub fn sign_two_surd15(a : RQ, b : RQ, d1 : RQ, c : RQ, d2 : RQ) -> Int32 {
  if rq_sign(d1) == 0 && rq_sign(d2) == 0 {
    return rq_sign(a)
  }
  if rq_sign(d1) == 0 {
    return sign_surd15(a, c, d2)
  }
  if rq_sign(d2) == 0 {
    return sign_surd15(a, b, d1)
  }
  // P = A + B√d1
  let sp = sign_surd15(a, b, d1)
  if rq_sign(c) == 0 {
    return sp
  }
  if sp == 0 {
    return rq_sign(c)
  }
  // 比較 |P| 與 |C|√d2：|P|² - C²d2 = (A² + B²d1 - C²d2) + 2AB√d1
  let lhs = rq_sub(
    rq_add(rq_mul(a, a), rq_mul(rq_mul(b, b), d1)),
    rq_mul(rq_mul(c, c), d2),
  )
  let cmp = sign_surd15(lhs, rq_mul(rq_int(2), rq_mul(a, b)), d1)
  if sp == rq_sign(c) {
    return sp
  }
  if cmp > 0 {
    sp
  } else if cmp < 0 {
    rq_sign(c)
  } else {
    0
  }
}

// ---------------------------------------------------------------------------
// 3. 二次多項式的實根（精確表示）
// ---------------------------------------------------------------------------

///|
/// 二次多項式的實根：值 = `(u + s√d) / v`，其中 `d ≥ 0`、`v > 0`、`s ∈ {+1, −1}`
/// （`d = 0` 時為有理根 `u/v`）。
#derive(Debug)
pub(all) struct QuadRoot15 {
  u : RQ
  s : Int32
  d : RQ
  v : RQ
}

///|
/// 正規化根表示（保證 `v > 0`）。
fn quad_root_norm15(u : RQ, s : Int32, d : RQ, v : RQ) -> QuadRoot15 {
  if rq_sign(v) < 0 {
    QuadRoot15::{ u: rq_neg(u), s: -s, d, v: rq_neg(v), }
  } else {
    QuadRoot15::{ u, s, d, v, }
  }
}

///|
/// 二次多項式 `p`（次數 ≤ 2，係數低→高）的全部實根。
/// 零多項式與常數多項式無根（回傳空陣列）。
pub fn quad_roots15(p : Array[RQ]) -> Array[QuadRoot15] {
  let t = poly_trim(p)
  let deg = poly_deg(t)
  if deg < 1 {
    return []
  }
  if deg == 1 {
    // b x + c = 0 -> x = -c/b
    let b = t[1]
    let c = t[0]
    let root = rq_div(rq_neg(c), b).unwrap_or(rq_zero())
    return [QuadRoot15::{ u: root, s: 1, d: rq_zero(), v: rq_one(), }]
  }
  // a x^2 + b x + c
  let a = t[2]
  let b = t[1]
  let c = t[0]
  let disc = rq_sub(rq_mul(b, b), rq_mul(rq_int(4), rq_mul(a, c)))
  let ds = rq_sign(disc)
  if ds < 0 {
    return []
  }
  let two_a = rq_mul(rq_int(2), a)
  if ds == 0 {
    let root = rq_div(rq_neg(b), two_a).unwrap_or(rq_zero())
    return [QuadRoot15::{ u: root, s: 1, d: rq_zero(), v: rq_one(), }]
  }
  let neg_b = rq_neg(b)
  [
    quad_root_norm15(neg_b, 1, disc, two_a),
    quad_root_norm15(neg_b, -1, disc, two_a),
  ]
}

///|
/// 兩根的精確比較：回傳 −1（r1<r2）、0（相等）、1（r1>r2）。
pub fn root_cmp15(r1 : QuadRoot15, r2 : QuadRoot15) -> Int32 {
  // r1 - r2 = A + B√d1 + C√d2
  let a = rq_sub(
    rq_div(r1.u, r1.v).unwrap_or(rq_zero()),
    rq_div(r2.u, r2.v).unwrap_or(rq_zero()),
  )
  let b = rq_div(rq_int(r1.s), r1.v).unwrap_or(rq_zero())
  let c = rq_div(rq_int(-r2.s), r2.v).unwrap_or(rq_zero())
  sign_two_surd15(a, b, r1.d, c, r2.d)
}

///|
/// 多項式 `p`（次數 ≤ 2）在根 `r` 處的值的符號（精確）。
pub fn root_eval_sign15(p : Array[RQ], r : QuadRoot15) -> Int32 {
  let t = poly_trim(p)
  let deg = poly_deg(t)
  if deg < 0 {
    return 0
  }
  // p(r) = A + B√d，其中 r = (u + s√d)/v
  // r^2 = (u^2 + d + 2us√d) / v^2
  let alpha = if deg >= 2 { t[2] } else { rq_zero() }
  let beta = if deg >= 1 { t[1] } else { rq_zero() }
  let gamma = t[0]
  let v2 = rq_mul(r.v, r.v)
  let u2pd = rq_add(rq_mul(r.u, r.u), r.d)
  let a_part = rq_add(
    rq_add(
      rq_div(rq_mul(alpha, u2pd), v2).unwrap_or(rq_zero()),
      rq_div(rq_mul(beta, r.u), r.v).unwrap_or(rq_zero()),
    ),
    gamma,
  )
  let b_part = rq_add(
    rq_div(rq_mul(rq_int(2), rq_mul(alpha, rq_mul(r.u, rq_int(r.s)))), v2).unwrap_or(
      rq_zero(),
    ),
    rq_div(rq_mul(beta, rq_int(r.s)), r.v).unwrap_or(rq_zero()),
  )
  sign_surd15(a_part, b_part, r.d)
}

// ---------------------------------------------------------------------------
// 4. 根的有理界（用於區間樣本點）
// ---------------------------------------------------------------------------

///|
/// BigInt 整數平方根（牛頓法，精確 floor）。
fn bi_isqrt15(a : BigInt) -> BigInt {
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
/// `√d` 的有理界 `(lo, hi)`：`lo ≤ √d < hi`，且 `hi - lo = 1/N`。
/// `d = p/q`，取 `m = isqrt(⌊dN²⌋)`，則 `m/N ≤ √d < (m+1)/N`。
fn sqrt_bounds15(d : RQ, n : BigInt) -> (RQ, RQ) {
  // d >= 0
  let p = d.num
  let q = d.den
  let n2 = n * n
  let floored = p * n2 / q
  let m = bi_isqrt15(floored)
  let lo = rq_ratio(m, n)
  let hi = rq_ratio(m + BigInt::from_int(1), n)
  (lo, hi)
}

///|
/// 根 `r` 的有理界 `(lo, hi)`：`lo ≤ r ≤ hi`，精度隨 `n` 提高。
fn root_bounds15(r : QuadRoot15, n : BigInt) -> (RQ, RQ) {
  if rq_sign(r.d) == 0 {
    let val = rq_div(r.u, r.v).unwrap_or(rq_zero())
    return (val, val)
  }
  let (slo, shi) = sqrt_bounds15(r.d, n)
  if r.s > 0 {
    // r = (u + √d)/v, v > 0
    (
      rq_div(rq_add(r.u, slo), r.v).unwrap_or(rq_zero()),
      rq_div(rq_add(r.u, shi), r.v).unwrap_or(rq_zero()),
    )
  } else {
    // r = (u - √d)/v
    (
      rq_div(rq_sub(r.u, shi), r.v).unwrap_or(rq_zero()),
      rq_div(rq_sub(r.u, slo), r.v).unwrap_or(rq_zero()),
    )
  }
}

///|
/// 找嚴格介於 `r1 < r2` 之間的有理數（`r1, r2` 為相異根）。
/// 以精度 10, 10², … 逼近，直到下界與上界分開；找不到回 `None`。
fn gap_point15(r1 : QuadRoot15, r2 : QuadRoot15) -> RQ? {
  let mut n = BigInt::from_int(10)
  let mut iter = 0
  while iter < 14 {
    let (_lo1, hi1) = root_bounds15(r1, n)
    let (lo2, _hi2) = root_bounds15(r2, n)
    if rq_lt(hi1, lo2) {
      // 中點嚴格介於兩根之間
      return Some(rq_div(rq_add(hi1, lo2), rq_int(2)).unwrap_or(hi1))
    }
    n = n * BigInt::from_int(10)
    iter = iter + 1
  }
  None
}

// ---------------------------------------------------------------------------
// 5. 公式求值（在根處與在有理點處）
// ---------------------------------------------------------------------------

///|
/// 原子在根 `r` 處是否成立（精確）。
pub fn atom_holds_at_root15(a : Atom15, r : QuadRoot15) -> Bool {
  let s = root_eval_sign15(atom_poly15(a), r)
  match a {
    Lt(_) => s < 0
    Le(_) => s <= 0
    Eq(_) => s == 0
    Ge(_) => s >= 0
    Gt(_) => s > 0
  }
}

///|
/// 原子在有理點 `x` 處是否成立（精確）。
pub fn atom_holds_at_rat15(a : Atom15, x : RQ) -> Bool {
  let s = poly_sign_at(atom_poly15(a), x)
  match a {
    Lt(_) => s < 0
    Le(_) => s <= 0
    Eq(_) => s == 0
    Ge(_) => s >= 0
    Gt(_) => s > 0
  }
}

///|
/// 公式在根 `r` 處是否成立。
pub fn formula_holds_at_root15(f : Formula15, r : QuadRoot15) -> Bool {
  match f {
    Atom(a) => atom_holds_at_root15(a, r)
    And(fs) => {
      for sub in fs {
        if !formula_holds_at_root15(sub, r) {
          return false
        }
      }
      true
    }
    Or(fs) => {
      for sub in fs {
        if formula_holds_at_root15(sub, r) {
          return true
        }
      }
      false
    }
    Not(sub) => !formula_holds_at_root15(sub, r)
    Const(b) => b
  }
}

///|
/// 公式在有理點 `x` 處是否成立。
pub fn formula_holds_at_rat15(f : Formula15, x : RQ) -> Bool {
  match f {
    Atom(a) => atom_holds_at_rat15(a, x)
    And(fs) => {
      for sub in fs {
        if !formula_holds_at_rat15(sub, x) {
          return false
        }
      }
      true
    }
    Or(fs) => {
      for sub in fs {
        if formula_holds_at_rat15(sub, x) {
          return true
        }
      }
      false
    }
    Not(sub) => !formula_holds_at_rat15(sub, x)
    Const(b) => b
  }
}

// ---------------------------------------------------------------------------
// 6. 虛代換主演算法
// ---------------------------------------------------------------------------

///|
/// 插入排序（以 `root_cmp15` 為序）。
fn sort_roots15(roots : Array[QuadRoot15]) -> Array[QuadRoot15] {
  let mut out : Array[QuadRoot15] = []
  for r in roots {
    // 找插入位置：第一個比 r 大的元素
    let mut idx = out.length()
    let mut i = 0
    while i < out.length() {
      if root_cmp15(r, out[i]) < 0 {
        idx = i
        break
      }
      i = i + 1
    }
    // 重建：[0..idx) + [r] + [idx..)
    let rebuilt : Array[QuadRoot15] = []
    for k = 0; k < idx; k = k + 1 {
      rebuilt.push(out[k])
    }
    rebuilt.push(r)
    for k = idx; k < out.length(); k = k + 1 {
      rebuilt.push(out[k])
    }
    out = rebuilt
  }
  out
}

///|
/// **虛代換 QE**：判定 `∃x. f(x)`（`f` 的原子次數 ≤ 2）。
///
/// 檢查每個根本身與每個區間的一個有理樣本點；任一處為真即回 `true`。
/// 片段外或根分離預算耗盡回 `Err`，不能當成無解。
pub fn qe_exists15(f : Formula15) -> Result[Bool, String] {
  if !qe_fragment_ok15(f) {
    return Err("QE：超出單變數二次片段")
  }
  // 收集全部根並排序去重
  let raw : Array[QuadRoot15] = []
  for a in formula_atoms15(f) {
    for r in quad_roots15(atom_poly15(a)) {
      raw.push(r)
    }
  }
  let sorted = sort_roots15(raw)
  let roots : Array[QuadRoot15] = []
  for r in sorted {
    let mut dup = false
    for e in roots {
      if root_cmp15(r, e) == 0 {
        dup = true
      }
    }
    if !dup {
      roots.push(r)
    }
  }
  // 1. 根本身
  for r in roots {
    if formula_holds_at_root15(f, r) {
      return Ok(true)
    }
  }
  // 2. 區間樣本點
  if roots.length() == 0 {
    // 無根：真值恆定，取 x = 0
    return Ok(formula_holds_at_rat15(f, rq_zero()))
  }
  // (-∞, r_1)
  let (lo_first, _hi_first) = root_bounds15(roots[0], BigInt::from_int(10))
  if formula_holds_at_rat15(f, rq_sub(lo_first, rq_one())) {
    return Ok(true)
  }
  // (r_k, ∞)
  let (_lo_last, hi_last) = root_bounds15(
    roots[roots.length() - 1],
    BigInt::from_int(10),
  )
  if formula_holds_at_rat15(f, rq_add(hi_last, rq_one())) {
    return Ok(true)
  }
  // (r_i, r_{i+1})
  let mut unresolved = false
  for i = 0; i + 1 < roots.length(); i = i + 1 {
    match gap_point15(roots[i], roots[i + 1]) {
      Some(q) => if formula_holds_at_rat15(f, q) { return Ok(true) }
      None => unresolved = true
    }
  }
  if unresolved {
    Err("QE：根分離預算耗盡")
  } else {
    Ok(false)
  }
}

// ---------------------------------------------------------------------------
// 7. U1 憑證
// ---------------------------------------------------------------------------

///|
/// **U1 憑證**：二次虛代換 QE 在經典例子上給出正確判定，
/// 包括「只在無理根處成立」的情形（有理樣本點會漏掉，必須查根）。
pub fn qe_cert15() -> Cert {
  // (a) x^2 - 2 = 0 只在 ±√2 成立：有理點永遠漏掉，必須查根
  let f_a = Formula15::Atom(Atom15::Eq([rq_int(-2), rq_zero(), rq_int(1)]))
  let a_ok = qe_exists15(f_a).unwrap_or(false)
  // (b) x^2 + 1 < 0 無實解
  let f_b = Formula15::Atom(Atom15::Lt([rq_int(1), rq_zero(), rq_int(1)]))
  let b_ok = !qe_exists15(f_b).unwrap_or(true)
  // (c) (x^2 - 2 > 0) ∧ (x^2 - 3 < 0) ∧ (x > 0)：真值區間 (√2, √3)
  let f_c = Formula15::And([
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Lt([rq_int(-3), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Gt([rq_zero(), rq_one()])),
  ])
  let c_ok = qe_exists15(f_c).unwrap_or(false)
  // (d) (x^2 - 2 > 0) ∧ (x^2 - 3 < 0) ∧ (x < 0)：真值區間 (-√3, -√2)
  let f_d = Formula15::And([
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Lt([rq_int(-3), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Lt([rq_zero(), rq_one()])),
  ])
  let d_ok = qe_exists15(f_d).unwrap_or(false)
  // (e) (x^2 - 2 > 0) ∧ (x^2 - 3 < 0) ∧ (x > 2)：空（x>2 與 x<√3 矛盾）
  let f_e = Formula15::And([
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Lt([rq_int(-3), rq_zero(), rq_int(1)])),
    Formula15::Atom(Atom15::Gt([rq_int(-2), rq_one()])),
  ])
  let e_ok = !qe_exists15(f_e).unwrap_or(true)
  // (f) 片段外（次數 3）被拒絕
  let f_f = Formula15::Atom(
    Atom15::Eq([rq_zero(), rq_zero(), rq_zero(), rq_int(1)]),
  )
  let f_ok = !qe_fragment_ok15(f_f)
  let ok = a_ok && b_ok && c_ok && d_ok && e_ok && f_ok
  Cert::{
    holds: ok,
    slack: if ok {
      1.0
    } else {
      -1.0
    },
    note: "單變數二次判定：x^2=2 有解=" +
    a_ok.to_string() +
    "；x^2+1<0 無解=" +
    b_ok.to_string() +
    "；(√2,√3)=" +
    c_ok.to_string() +
    "；(-√3,-√2)=" +
    d_ok.to_string() +
    "；空交集=" +
    e_ok.to_string() +
    "；片段外拒絕=" +
    f_ok.to_string(),
    witness: [],
  }
}
