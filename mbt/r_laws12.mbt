///|
/// 第十二輪主體三：**比較原理**、**屬性測試（含收縮）**、**狀態機模型測試（一致性）**、
/// **非標準分析風格的轉移原理（可執行片段）**、以及**機率方法**的有限版本。
///
/// 這四個方法對應舊報告的下列殘留：
/// * 「流管／Euler 流不是連續時間 dL 證明」→ `comparison_ode12` 給出**離散精確**的比較定理
///   （以歸納法逐格驗證），並明確標示它不是 dL；
/// * 「有限樣本不自動給出分佈外保證」→ 屬性測試只宣稱**收縮後的最小反例**與其所屬代數律；
/// * 「模型測試」先前完全缺失 → `conformance12` 以乘積自動機計算區分深度，屬可判定的一致性測試；
/// * 「非標準分析」先前只被列為方法 → 這裡給出**轉移原理的可執行片段**：
///   多項式的差分商在無窮小族上的標準部分恰為導數，且誤差項可精確展開。

// ---------------------------------------------------------------------------
// 比較原理
// ---------------------------------------------------------------------------

///|
/// **比較原理（離散、精確）**：`x_{k+1} = x_k + h·f(x_k, k)`、`y_{k+1} = y_k + h·g(y_k, k)`，
/// 若 `f(x,k) ≤ g(y,k)` 對所有出現在軌跡上的 `(x,y)` 成立，且 `x₀ ≤ y₀`，
/// 則 `x_k ≤ y_k` 對所有 `k ≤ N` 成立（對 k 作歸納）。
///
/// 本函式逐步以精確有理數檢查兩個條件並回傳 `(成立, 首次失敗的步數)`。
/// `f`、`g` 以 `(x, k) → RQ` 的閉包傳入；`h`、`x0`、`y0` 為有理數。
pub fn comparison_ode12(
  f : (RQ, Int32) -> RQ,
  g : (RQ, Int32) -> RQ,
  h : RQ,
  x0 : RQ,
  y0 : RQ,
  steps : Int32,
) -> (Bool, Int32) {
  if !rq_le(x0, y0) {
    return (false, 0)
  }
  let mut x = x0
  let mut y = y0
  let mut k = 0
  while k < steps {
    let fx = f(x, k)
    let gy = g(y, k)
    if !rq_le(fx, gy) {
      return (false, k)
    }
    let nx = rq_add(x, rq_mul(h, fx))
    let ny = rq_add(y, rq_mul(h, gy))
    if !rq_le(nx, ny) {
      return (false, k + 1)
    }
    x = nx
    y = ny
    k = k + 1
  }
  (true, steps)
}

///|
/// **Differential inequality 的離散版**：若 `h·f` 對 `x` 單調遞增（Lipschitz 型的比較條件），
/// 則比較原理可由「單調 Euler 算子」得到。此處以取樣檢查 `h·f` 的單調性，
/// 並回傳 `(單調, 最大斜率上界)`。
pub fn euler_map_monotone12(
  f : (RQ) -> RQ,
  h : RQ,
  lo : RQ,
  hi : RQ,
  samples : Int32,
) -> (Bool, RQ) {
  let steps = if samples < 2 { 2 } else { samples }
  let mut mono = true
  let mut max_slope = rq_zero()
  let mut i = 0
  let mut prev_x = lo
  let mut prev_v = rq_add(lo, rq_mul(h, f(lo)))
  while i < steps {
    let t = rq_div(rq_mul(rq_sub(hi, lo), rq_int(i + 1)), rq_int(steps)).unwrap()
    let x = rq_add(lo, t)
    let v = rq_add(x, rq_mul(h, f(x)))
    if rq_lt(v, prev_v) {
      mono = false
    }
    let dx = rq_sub(x, prev_x)
    if rq_sign(dx) != 0 {
      let slope = rq_div(rq_sub(v, prev_v), dx).unwrap()
      if rq_lt(max_slope, slope) {
        max_slope = slope
      }
    }
    prev_x = x
    prev_v = v
    i = i + 1
  }
  (mono, max_slope)
}

// ---------------------------------------------------------------------------
// 狀態機模型測試（一致性 / conformance）
// ---------------------------------------------------------------------------

///|
/// **一致性測試（Wp 方法風格的有限版）**：給定規格 FSM 與實作 FSM（同輸入字母），
/// 若兩者的乘積自動機在深度 `d` 內**無區分序列**，則在該深度內可觀測等價。
/// 回傳 `(等價, 最短區分長度)`；`Some(d)` 表示存在長度 ≤ d 的區分序列。
/// 這是可判定的（有限乘積狀態空間 BFS），並且對「模型測試能揭露什麼」給出精確界。
pub fn conformance12(
  spec_next : Array[Array[Int32]],
  impl_next : Array[Array[Int32]],
  labels_spec : Array[Int32],
  labels_impl : Array[Int32],
  spec_init : Int32,
  impl_init : Int32,
) -> Result[Int32?, String] {
  let n = spec_next.length()
  let m = impl_next.length()
  if labels_spec.length() != n || labels_impl.length() != m {
    return Err("一致性測試：標籤維度錯誤")
  }
  for row in spec_next {
    for t in row {
      if t < 0 || t >= n {
        return Err("一致性測試：規格轉移越界")
      }
    }
  }
  for row in impl_next {
    for t in row {
      if t < 0 || t >= m {
        return Err("一致性測試：實作轉移越界")
      }
    }
  }
  if spec_init < 0 || spec_init >= n || impl_init < 0 || impl_init >= m {
    return Err("一致性測試：初態越界")
  }
  // 由指定初態對作 BFS；輸出標籤不同即區分，回報最短區分長度。
  let seen : Array[Bool] = Array::make(n * m, false)
  let depth : Array[Int32] = Array::make(n * m, -1)
  let queue : Array[Int32] = []
  if labels_spec[spec_init] != labels_impl[impl_init] {
    return Ok(Some(0))
  }
  let start = spec_init * m + impl_init
  seen[start] = true
  depth[start] = 0
  queue.push(start)
  let mut head = 0
  while head < queue.length() {
    let key = queue[head]
    head = head + 1
    let s = key / m
    let i = key % m
    let alen = if spec_next[s].length() < impl_next[i].length() {
      spec_next[s].length()
    } else {
      impl_next[i].length()
    }
    if spec_next[s].length() != impl_next[i].length() {
      return Err("一致性測試：輸入字母大小不一致")
    }
    let mut a = 0
    while a < alen {
      let s2 = spec_next[s][a]
      let i2 = impl_next[i][a]
      let k2 = s2 * m + i2
      if labels_spec[s2] != labels_impl[i2] {
        return Ok(Some(depth[key] + 1))
      }
      if !seen[k2] {
        seen[k2] = true
        depth[k2] = depth[key] + 1
        queue.push(k2)
      }
      a = a + 1
    }
  }
  Ok(None)
}

// ---------------------------------------------------------------------------
// 屬性測試 + 收縮（shrink）
// ---------------------------------------------------------------------------

///|
/// 以確定性 RNG 產生 `Int32` 向量（每個分量在 `[lo, hi)`）。
pub fn gen_int_vec12(
  rng : Rng,
  n : Int32,
  lo : Int32,
  hi : Int32,
) -> Array[Int32] {
  let out : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    out.push(lo + rng.rand_int(hi - lo))
  }
  out
}

///|
/// **收縮**：把反例向量逐分量往 0 收。
///
/// 以**二分**找最小可行值（`lo` 仍失敗、`hi` 仍失敗並嘗試再降），
/// 因此呼叫次數從 O(|v|) 降為 O(log |v|)（舊版線性遞減是效能缺陷）。
/// 只使用確定性整數運算，故收縮結果與 RNG 無關、可重現。
pub fn shrink12(
  v : Array[Int32],
  fails : (Array[Int32]) -> Bool,
) -> Array[Int32] {
  let cur = v.copy()
  for i = 0; i < cur.length(); i = i + 1 {
    if cur[i] == 0 {
      continue
    }
    // 先試 0（最強收縮）
    let zeroed = cur.copy()
    zeroed[i] = 0
    if fails(zeroed) {
      cur[i] = 0
      continue
    }
    // 二分：保持 fails 成立的最小非零值
    let mut lo = 0 // 已知 fails 在 0 不成立
    let mut hi = cur[i] // 已知 fails 在 hi 成立
    while hi - lo > 1 {
      let mid = lo + (hi - lo) / 2
      let cand = cur.copy()
      cand[i] = mid
      if fails(cand) {
        hi = mid
      } else {
        lo = mid
      }
    }
    cur[i] = hi
  }
  cur
}

///|
/// **屬性測試**：在 `trials` 個確定性樣本上檢查性質；失敗時回傳收縮後的最小反例。
/// 回傳 `(通過次數, 失敗數, 收縮反例)`。
pub fn property_test12(
  rng : Rng,
  n : Int32,
  lo : Int32,
  hi : Int32,
  trials : Int32,
  prop : (Array[Int32]) -> Bool,
) -> (Int32, Int32, Array[Int32]) {
  let mut pass = 0
  let mut fail = 0
  let mut minimal : Array[Int32] = []
  let mut i = 0
  while i < trials {
    let v = gen_int_vec12(rng, n, lo, hi)
    if prop(v) {
      pass = pass + 1
    } else {
      fail = fail + 1
      if minimal.length() == 0 {
        // 注意：`shrink12` 要的是「仍失敗」的謂詞，這裡傳入 prop 的否定
        minimal = shrink12(v, w => !prop(w))
      }
    }
    i = i + 1
  }
  (pass, fail, minimal)
}

// ---------------------------------------------------------------------------
// 非標準分析轉移原理（可執行片段）
// ---------------------------------------------------------------------------

///|
/// **轉移原理的可執行片段**：對多項式 `p`，差分商
/// `Δ_h p(x) = (p(x+h) − p(x))/h` 是 `h` 的多項式，其常數項恰為 `p′(x)`。
///
/// 我們在 `RQ` 上精確計算 `Δ_h p(x)` 的係數（作為 `h` 的多項式，係數為 `x` 的多項式），
/// 並回傳 `(常數項是否 = p′(x), 一階誤差係數)`。這正是「在無窮小 h 上取標準部分得到導數」
/// 的有限、可驗證版本：轉移（standard part）被實作為「取 h 的零次係數」。
/// 必須誠實標註：這**不是**完整超實數域或 Łoś 轉移定理的實作。
pub fn transfer_derivative12(
  p : Array[RQ],
) -> Result[(Bool, Array[RQ]), String] {
  let d = poly_deriv_q(p)
  if poly_deg(p) < 1 {
    return Err("轉移原理：零次或零多項式無差分商階數可談")
  }
  // Δ_h p(x) = Σ_i p_i · ((x+h)^i − x^i)/h = Σ_i p_i Σ_{j=1..i} C(i,j) x^{i−j} h^{j−1}
  // 以 h 的次數分組：coef[j−1] 是 x 的多項式。
  let deg = p.length() - 1
  let by_h : Array[Array[RQ]] = []
  for i = 0; i <= deg; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j <= deg; j = j + 1 {
      row.push(rq_zero())
    }
    by_h.push(row)
  }
  for i = 0; i <= deg; i = i + 1 {
    for j = 1; j <= i; j = j + 1 {
      let c = rq_mul(p[i], rq_int(binomial12(i, j)))
      // x 的 (i−j) 次項，h 的 (j−1) 次
      by_h[j - 1][i - j] = rq_add(by_h[j - 1][i - j], c)
    }
  }
  let constant = poly_trim(by_h[0])
  let same = poly_eq_q(constant, poly_trim(d))
  // 一階誤差係數：p″(x)/2
  let second = poly_trim(by_h[1])
  let half_dd = poly_scale_q(poly_deriv_q(poly_deriv_q(p)), rq_half())
  let err_ok = poly_eq_q(second, poly_trim(half_dd))
  if !err_ok {
    return Err(
      "轉移原理：一階誤差項不等於 p″/2（內部錯誤）",
    )
  }
  Ok((same, second))
}

///|
pub fn poly_eq_q(a : Array[RQ], b : Array[RQ]) -> Bool {
  let x = poly_trim(a)
  let y = poly_trim(b)
  if x.length() != y.length() {
    return false
  }
  for i = 0; i < x.length(); i = i + 1 {
    if !rq_eq(x[i], y[i]) {
      return false
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 機率方法（有限版本）：第二動差法與期望計數
// ---------------------------------------------------------------------------

///|
/// **第二動差法（有限圖版）**：以精確有理數計算 `Δ = Σ Var(Xᵢ) − Σ_{i~j} Cov(Xᵢ,Xⱼ)` 的離散類比：
/// 對「隨機點集中某性質的計數」X，若 `E[X] > 0` 且 `Var[X] < E[X]²`，則 `P(X > 0) > 0`。
/// 這裡把分佈以精確有理數給入，回傳 `(E[X], Var[X], P(X>0) 下界)`；
/// 下界用 `P(X>0) ≥ 1 − Var/E²`（單邊 Chebyshev 的第二動差推論）。
pub fn second_moment12(dist : Array[RQ]) -> Result[(RQ, RQ, RQ), String] {
  if dist.length() == 0 {
    return Err("第二動差：空分佈")
  }
  let mut total = rq_zero()
  for p in dist {
    if rq_sign(p) < 0 {
      return Err("第二動差：機率為負")
    }
    total = rq_add(total, p)
  }
  if !rq_eq(total, rq_one()) {
    return Err("第二動差：分佈未歸一")
  }
  let mut mean = rq_zero()
  for k = 0; k < dist.length(); k = k + 1 {
    mean = rq_add(mean, rq_mul(rq_int(k), dist[k]))
  }
  let mut second = rq_zero()
  for k = 0; k < dist.length(); k = k + 1 {
    second = rq_add(second, rq_mul(rq_int(k * k), dist[k]))
  }
  let variance = rq_sub(second, rq_mul(mean, mean))
  let mut p_pos = rq_zero()
  for k = 1; k < dist.length(); k = k + 1 {
    p_pos = rq_add(p_pos, dist[k])
  }
  if rq_sign(mean) <= 0 {
    // E[X] = 0 且 X ≥ 0 ⇒ P(X>0) = 0，下界平凡
    return Ok((mean, variance, rq_zero()))
  }
  let bound_ratio = rq_div(variance, rq_mul(mean, mean)).unwrap()
  let bound = if rq_lt(bound_ratio, rq_one()) {
    rq_sub(rq_one(), bound_ratio)
  } else {
    rq_zero()
  }
  if rq_lt(p_pos, bound) {
    return Err("第二動差：下界與實際機率矛盾（內部錯誤）")
  }
  Ok((mean, variance, bound))
}
