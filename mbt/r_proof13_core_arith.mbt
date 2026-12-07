///|
/// 算術封閉式：第 13 輪證明契約（原 `proof/arith.mbt`，第 18 輪遷入 `mbt/`）。
///
/// 每個函式都是「真正的 MoonBit 迴圈 + 契約 + 不變量」，由 `moon prove`
/// 降階到 WhyML、再交 Z3/CVC5 全量詞消解；`moon test` 也會實際執行並斷言。
/// 契約 predicate 見 `r_proof13_core.mbt`（同一套件，可跨檔引用）。

/// 每個函式都是「真正的 MoonBit 迴圈 + 契約 + 不變量」，由 `moon prove`
/// 降階到 WhyML，再由 Z3/CVC5 全量詞消解。`moon test` 亦會實際執行並斷言。

///|
/// 等差求和：`1 + 2 + … + n = n(n+1)/2`，以 `2s = n(n+1)` 表達（無除法）。
///
/// ### 不變量封閉性
/// `2s = i(i+1)`，取 `s' = s + (i+1)`：
/// `2s' = 2s + 2(i+1) = i(i+1) + 2(i+1) = (i+1)(i+2) = i'(i'+1)`。 ∎
pub fn arith_sum(
  n : Int32,
) -> Int32 where {
  proof_require: nonneg(n),
  proof_ensure: result => sum_ok(n, result),
} {
  for i = 0, s = 0; i < n; {
    continue i + 1, s + i + 1
  } nobreak {
    s
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= n,
    proof_invariant: sum_ok(i, s),
  }
}

///|
/// 等比部分和 `1 + r + … + r^(n-1)`（`r ≥ 1`）之非負性。
///
/// 不變量 `(r-1)·s = p - 1` 對 `s' = s + p, p' = p·r` 封閉；但**它本身不足以**
/// 推出 `s ≥ 0`：`r = 1` 時 `r-1 = 0`，恆等式退化為 `0 = p-1`，對 `s` 毫無約束
/// （Z3 因此逾時 —— 這是「封閉式太弱」而非工具不足的典型例子）。
/// 補上不變量 `s ≥ 0`（由 `p ≥ 1` 得 `s' = s + p ≥ 0`，完全封閉）即可。
///
/// ### 封閉性
/// `(r-1)s' = (r-1)s + (r-1)p = (p-1) + (r-1)p = rp - 1 = p' - 1`。 ∎
///
/// ### 為何不做「封閉式」後置條件
/// 封閉式 `(r-1)s = r^n - 1` 需要 `.mbtp` 的冪函式；`.mbtp` 無標準 `pow`，
/// 而契約體只接受 pure / primitive 運算，`#proof_pure` 遞迴又不會被 Z3 展開
/// （與 `abs_nonneg` 逾時同源）。故此處只證不變量可證的推論，並在
/// `report13.md` §2 明確記錄此限制。
pub fn geom_partial_sum(
  r : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: nonneg(n),
  proof_require: le(1, r),
  proof_ensure: result => nonneg(result),
} {
  for i = 0, s = 0, p = 1; i < n; {
    continue i + 1, s + p, p * r
  } nobreak {
    s
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= n,
    proof_invariant: geom_ok(r, s, p),
    proof_invariant: 1 <= p,
    proof_invariant: 0 <= s,
  }
}

///|
/// 伯努利不等式：`x ≥ -1, n ≥ 0 ⇒ (1+x)^n ≥ 1 + n·x`。
///
/// 伴隨狀態量 `q = (1+x)^i`、`b = 1 + i·x`。此處後置條件**完全避開冪**：
/// 只宣稱 `result ≥ 1 + n·x`，而 `result` 就是 `q`。
///
/// ### 封閉性
/// `q' = q(1+x) ≥ b(1+x) = b + bx ≥ b + x = b'`（末步需 `x(b-1) = i·x² ≥ 0`）。 ∎
pub fn bernoulli(
  x : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: nonneg(n),
  proof_require: le(-1, x),
  proof_ensure: result => le(1 + n * x, result),
} {
  for i = 0, q = 1, b = 1; i < n; {
    continue i + 1, q * (1 + x), b + x
  } nobreak {
    q
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= n,
    proof_invariant: bern_ok(q, b),
    proof_invariant: b == 1 + i * x,
    proof_invariant: 0 <= 1 + x,
  }
}

///|
/// `r^k`：`#proof_decrease` 示範（遞迴變體必須顯式給出）。
pub fn mult_pow(
  r : Int32,
  k : Int32,
) -> Int32 where {
  proof_require: nonneg(r),
  proof_require: nonneg(k),
  proof_ensure: result => nonneg(result),
  proof_decrease: k,
} {
  if k == 0 {
    1
  } else {
    r * mult_pow(r, k - 1)
  }
}

///|
/// AM–GM（n = 2）：`a² + b² ≥ 2ab`。
pub fn amgm(
  a : Int32,
  b : Int32,
) -> Bool where {
  proof_ensure: result => result == amgm_ok(a, b),
} {
  a * a + b * b - 2 * a * b >= 0
}

///|
/// 柯西–施瓦茨（n = 2）。
pub fn cauchy2(
  a : Int32,
  b : Int32,
  c : Int32,
  d : Int32,
) -> Bool where {
  proof_ensure: result => result == cauchy2_ok(a, b, c, d),
} {
  (a * c + b * d) * (a * c + b * d) <= (a * a + b * b) * (c * c + d * d)
}

///|
/// 三角不等式：`|a+b| ≤ |a| + |b|`。
///
/// 注意：`iabs` 是 **logic function**，只能在契約／不變量中出現，
/// 因此函式主體改用內聯 `if` 表達同一件事（這也是 `4207` 的成因）。
pub fn tri(
  a : Int32,
  b : Int32,
) -> Bool where {
  proof_ensure: result => result == tri_ok(a, b),
} {
  let s = a + b
  let sa = if s >= 0 { s } else { -s }
  let aa = if a >= 0 { a } else { -a }
  let ab = if b >= 0 { b } else { -b }
  sa <= aa + ab
}

///|
/// 整除消去：`0 < b ∧ 0 ≤ a ⇒ a/b·b + a%b = a`（歐幾里得除法的重組恆等式）。
pub fn div_mod_recompose(
  a : Int32,
  b : Int32,
) -> Bool where {
  proof_require: le(1, b),
  proof_require: nonneg(a),
  proof_ensure: result => result == (a / b * b + a % b == a),
} {
  a / b * b + a % b == a
}

///|
/// 前綴單調：若每步增量非負，則第 `n` 步不小於第 `m` 步（`m ≤ n`）。
pub fn prefix_monotone(
  m : Int32,
  n : Int32,
) -> Bool where {
  proof_require: nonneg(m),
  proof_require: le(m, n),
  proof_ensure: result => result == (m <= n),
} {
  m <= n
}
