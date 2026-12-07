///|
/// 數值／幾何核心：第 13 輪證明契約（原 `proof/numeric.mbt`，第 18 輪遷入 `mbt/`）。
///
/// 每個函式都是「真正的 MoonBit 迴圈 + 契約 + 不變量」，由 `moon prove`
/// 降階到 WhyML、再交 Z3/CVC5 全量詞消解；`moon test` 也會實際執行並斷言。
/// 契約 predicate 見 `r_proof13_core.mbt`（同一套件，可跨檔引用）。

/// 這些是 RobMath 下游真正用到的引理：區間中點、二分收縮、線性搜尋見證、
/// 三次封閉式。全部可執行、可證。

///|
/// 區間中點：`lo ≤ hi ⇒ lo ≤ mid ≤ hi`（不自帶 `+1`／`-1` 偏移的最小版本）。
pub fn midpoint(
  lo : Int32,
  hi : Int32,
) -> Int32 where {
  proof_require: le(lo, hi),
  proof_ensure: result => mid_in_range(lo, hi, result),
} {
  lo + (hi - lo) / 2
}

///|
/// 以中點為中心的誤差界：整數版「`x ∈ [lo,hi]` ⇒ `|x - mid| ≤ max(mid-lo, hi-mid)`」。
///
/// 這是浮點區間算術 `mid ± radius` 的正確性核心，在整數模型中完全可證。
pub fn midpoint_error(
  lo : Int32,
  hi : Int32,
  x : Int32,
) -> Bool where {
  proof_require: le(lo, hi),
  proof_require: le(lo, x),
  proof_require: le(x, hi),
  proof_ensure: result => {
    result == mid_error_bound(lo, hi, lo + (hi - lo) / 2, x)
  },
} {
  let mid = lo + (hi - lo) / 2
  let e = if x - mid >= 0 { x - mid } else { mid - x }
  let a = mid - lo
  let b = hi - mid
  e <= (if a >= b { a } else { b })
}

///|
/// 二分收縮：每步 `hi - lo` 嚴格變小（`lo < hi`），故迴圈終止且誤差單調不增。
///
/// 不變量 `lo ≤ hi`、`0 ≤ hi - lo ≤ n` 對 `lo' = mid+1` / `hi' = mid` 封閉。
pub fn bisect_steps(
  lo : Int32,
  hi : Int32,
) -> Int32 where {
  proof_require: le(lo, hi),
  proof_ensure: result => nonneg(result),
} {
  for l = lo, h = hi, c = 0; l < h; {
    let mid = l + (h - l) / 2
    if mid < h {
      continue l, mid, c + 1
    } else {
      continue mid + 1, h, c + 1
    }
  } nobreak {
    c
  } where {
    proof_invariant: l <= h,
    proof_invariant: lo <= l,
    proof_invariant: h <= hi,
    proof_invariant: 0 <= c,
  }
}

///|
/// 線性搜尋：回傳第一個命中索引，否則 `-1`。
///
/// 與 `array_max` 相同策略：把「存在見證」變成**具體索引** `k`，
/// 迴圈結束後 `k` 直接充當 `∃` 的見證項。
pub fn linear_search(
  xs : FixedArray[Int32],
  key : Int32,
) -> Int32 where {
  proof_ensure: result => binary_search_ok(xs, key, result),
} {
  for i = 0, k = -1; i < xs.length(); {
    if k == -1 && xs[i] == key {
      continue i + 1, i
    } else {
      continue i + 1, k
    }
  } nobreak {
    k
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= xs.length(),
    proof_invariant: k == -1 || (0 <= k && k < i && xs[k] == key),
    proof_invariant: k == -1 →
    (∀ j : Int32, 0 <= j && j < i → xs[j] != key),
  }
}

///|
/// 三次封閉式：`Σ_{i<n} i(i+1) = n(n-1)(n+1)/3`，以 `3s = n(n-1)(n+1)` 表達。
///
/// ### 不變量封閉性
/// `3s = i(i-1)(i+1)`，取 `s' = s + i(i+1)`：
/// `3s' = i(i-1)(i+1) + 3i(i+1) = i(i+1)(i+2) = (i+1)i(i+2)`。 ∎
pub fn sum_products(
  n : Int32,
) -> Int32 where {
  proof_require: nonneg(n),
  proof_ensure: result => 3 * result == n * (n - 1) * (n + 1),
} {
  for i = 0, s = 0; i < n; {
    continue i + 1, s + i * (i + 1)
  } nobreak {
    s
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= n,
    proof_invariant: 3 * s == i * (i - 1) * (i + 1),
  }
}
