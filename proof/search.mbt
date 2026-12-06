///|
/// 第 13 輪：已驗證搜尋（binary search）與陣列最大值。
///
/// 兩者都是「真實可跑」的函式：`moon test` 會執行、`moon prove` 會對
/// `proof_require` / `proof_ensure` / `proof_invariant` 出題。

///|
/// 二分查找（前置條件 `sorted`）：回傳命中的索引，否則 `-1`。
///
/// 不變量 `window_ok(xs, key, i, j)` 說明「答案若存在必仍落在 `[i, j)`」，
/// 這是 `sorted` 唯一被用到的地方。
pub fn binary_search(
  xs : FixedArray[Int32],
  key : Int32,
) -> Int32 where {
  proof_require: sorted(xs),
  proof_ensure: result => binary_search_ok(xs, key, result),
} {
  for i = 0, j = xs.length(); i < j; {
    let h = i + (j - i) / 2
    if xs[h] < key {
      continue h + 1, j
    } else {
      continue i, h
    }
  } nobreak {
    if i < xs.length() && xs[i] == key {
      i
    } else {
      -1
    }
  } where {
    proof_invariant: 0 <= i,
    proof_invariant: i <= j,
    proof_invariant: j <= xs.length(),
  }
}

///|
/// 陣列最大值（`n = xs.length()`，`n ≥ 1`）。
///
/// 除了最大值 `m`，迴圈還追蹤**取到最大值的索引 `k`**：這是給 Z3 的
/// 「見證項（witness）」。若後置條件寫成 `∃ j. …` 而手上沒有具體 `j`，
/// Z3 往往直接逾時（第一版就逾時了）；帶著 `k` 之後同一題反而秒證。
///
/// 不變量對 `m' = max(m, xs[i])`、`k' = i`（更新時）平凡封閉。
pub fn array_max(
  xs : FixedArray[Int32],
) -> Int32 where {
  proof_require: 1 <= xs.length(),
  proof_ensure: result => max_ok(xs, xs.length(), result),
} {
  let n = xs.length()
  for i = 1, m = xs[0], k = 0; i < n; {
    if xs[i] > m {
      continue i + 1, xs[i], i
    } else {
      continue i + 1, m, k
    }
  } nobreak {
    m
  } where {
    proof_invariant: 1 <= i,
    proof_invariant: i <= n,
    proof_invariant: 0 <= k,
    proof_invariant: k < i,
    proof_invariant: xs[k] == m,
    proof_invariant: ∀ j : Int32, 0 <= j && j < i → xs[j] <= m,
  }
}
