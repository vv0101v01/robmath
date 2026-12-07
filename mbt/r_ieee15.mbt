///|
/// 第十五輪 · **U3：IEEE‑754 捨入的誤差定理（精確驗證）**。
///
/// 表格 U3 的方法：把捨入定義成實數上的函數，一次過證誤差定理
/// （Coq Flocq 的路線：完整 IEEE‑754 含 tie-to-even、subnormal）。
/// 本模組不重造 Flocq，而是以**精確有理數算術**驗證本專案浮點層的
/// 三條可判定性質（全部在實際 `Double` 值上以 BigInt 比較，不用容差）：
///
/// 1. **鄰接性**：`next_double`／`prev_double` 互為逆且嚴格單調
///    （`prev(next(x)) = x`、`next(prev(x)) = x`、`x < next(x)`）；
/// 2. **對外包絡**：`DIv12` 的每次運算真的包住精確實數結果
///    （以 `rq_of_double_exact` 把浮點數變成精確有理數後用 `rq_in_iv12` 檢查）；
/// 3. **誤差定理**：round-to-nearest 的相對誤差 `≤ 2⁻⁵³`
///    （`|fl(x) − x| ≤ 2⁻⁵³·|x|`，結果為正常數時）。
///
/// **誠實邊界**：這驗證的是「本專案的浮點層在測試點上滿足這些性質」，
/// 不是對全部 `2⁶⁴` 個位元模式的窮舉證明（那需要 Flocq 式的形式化，
/// 見 `report15.md`）。「正確捨入」本身仍是硬體假設（`r_iv12` 已聲明）。

// ---------------------------------------------------------------------------
// 1. 鄰接性
// ---------------------------------------------------------------------------

///|
/// 測試用的有限浮點數（涵蓋正負、次正規邊界附近、冪次）。
fn ieee_test_doubles15() -> Array[Double] {
  [
    0.0, 1.0, -1.0, 0.5, -0.5, 1.0e-300, -1.0e-300, 1.0e300, -1.0e300, 3.141592653589793,
    -2.718281828459045, 4503599627370496.0, 9007199254740992.0,
  ]
}

///|
/// 鄰接性檢查：`next`／`prev` 互逆且嚴格單調（有限非零點）。
pub fn ieee_adjacent15() -> Bool {
  for x in ieee_test_doubles15() {
    if x == 0.0 {
      continue
    }
    if !(prev_double(x) < x && x < next_double(x)) {
      return false
    }
    if !(prev_double(next_double(x)) == x) {
      return false
    }
    if !(next_double(prev_double(x)) == x) {
      return false
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 2. 對外包絡（精確包含性）
// ---------------------------------------------------------------------------

///|
/// 對外包絡檢查：`DIv12` 的加／乘／除真的包住精確實數結果。
/// 以 `rq_of_double_exact` 把端點變成精確有理數後做包含性檢查（無容差）。
pub fn ieee_outward15() -> Bool {
  let vals = [1.5, -2.25, 0.1, 3.75, -0.125, 100.5, 1.0e-8, 123456.789]
  for a in vals {
    for b in vals {
      let ra = rq_of_double_exact(a).unwrap_or(rq_zero())
      let rb = rq_of_double_exact(b).unwrap_or(rq_zero())
      // 加法
      let exact_add = rq_add(ra, rb)
      if !rq_in_iv12(exact_add, iv12_add(DIv12::point(a), DIv12::point(b))) {
        return false
      }
      // 乘法
      let exact_mul = rq_mul(ra, rb)
      if !rq_in_iv12(exact_mul, iv12_mul(DIv12::point(a), DIv12::point(b))) {
        return false
      }
      // 除法（b != 0）
      if b != 0.0 {
        match rq_div(ra, rb) {
          Ok(exact_div) =>
            match iv12_div(DIv12::point(a), DIv12::point(b)) {
              Ok(iv) => if !rq_in_iv12(exact_div, iv) { return false }
              Err(_) => return false
            }
          Err(_) => return false
        }
      }
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 3. 誤差定理（round-to-nearest 相對誤差 ≤ 2⁻⁵³）
// ---------------------------------------------------------------------------

///|
/// 誤差定理檢查：對測試點，`|fl(a op b) − (a op b)_exact| ≤ 2⁻⁵³·|exact|`
/// （結果為正常數、無溢位時）。全部以精確有理數比較。
pub fn ieee_error_bound15() -> Bool {
  let u = rq_ratio(BigInt::from_int(1), BigInt::from_int64(9007199254740992L))
  let vals = [1.5, -2.25, 0.1, 3.75, -0.125, 100.5, 1.0e-8, 123456.789, 0.3]
  for a in vals {
    for b in vals {
      let ra = rq_of_double_exact(a).unwrap_or(rq_zero())
      let rb = rq_of_double_exact(b).unwrap_or(rq_zero())
      // 加法
      if !check_rel_err15(a + b, rq_add(ra, rb), u) {
        return false
      }
      // 乘法
      if !check_rel_err15(a * b, rq_mul(ra, rb), u) {
        return false
      }
    }
  }
  true
}

///|
/// 單次相對誤差檢查：`|fl − exact| ≤ u·|exact|`（`exact ≠ 0` 且 `fl` 有限）。
fn check_rel_err15(fl : Double, exact : RQ, u : RQ) -> Bool {
  if !is_finite(fl) || rq_sign(exact) == 0 {
    return true
  }
  let fl_rq = rq_of_double_exact(fl).unwrap_or(rq_zero())
  let err = rq_abs(rq_sub(fl_rq, exact))
  let bound = rq_mul(u, rq_abs(exact))
  rq_le(err, bound)
}

// ---------------------------------------------------------------------------
// 4. U3 憑證
// ---------------------------------------------------------------------------

///|
/// **U3 憑證**：鄰接性、對外包絡、誤差定理三者皆以精確算術驗證通過。
pub fn ieee_cert15() -> Cert {
  let adj = ieee_adjacent15()
  let out = ieee_outward15()
  let err = ieee_error_bound15()
  let ok = adj && out && err
  Cert::{
    holds: ok,
    slack: if ok {
      1.0
    } else {
      -1.0
    },
    note: "IEEE-754 精確驗證：鄰接性=" +
    adj.to_string() +
    "；對外包絡（含加/乘/除）=" +
    out.to_string() +
    "；相對誤差 ≤ 2^-53=" +
    err.to_string(),
    witness: [],
  }
}
