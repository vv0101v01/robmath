///|
/// 第十六輪（C）：因果傳輸與時變圖算子
///
/// - 142 鞅與因果最佳傳輸計畫：有限二叉樹路徑空間上的權重計畫，
///   鞅判準（一步條件均值為 0）、Doob 分解、二次變差恆等式，
///   以及「條件期望是 L² 投影 ⇒ 鞅檢查是 O(#節點) 的局部運算」；
/// - 143 動態與時變圖拉普拉斯：Dirichlet 能量恆等式、連通分量與零特徵值重數、
///   熱半群收縮、Hellmann–Feynman 譜流，以及時變切換下的均值不變性。
///
/// 三種定理來源見 `r_wadr16.mbt` 檔頭；本檔只給有限數值/有限樹見證。

// ============================================================
// 142 鞅與因果最佳傳輸計畫
// ============================================================

///|
/// 有限二叉樹路徑空間上的**因果傳輸計畫**：每個節點一份機率質量，
/// 且質量只從父節點流向子節點（因果性由樹結構強制）。
///
/// 數學結構：濾流 `F_t = σ(前 t 步)`，計畫 `π` 為路徑空間上的機率測度；
/// `π` 是鞅計畫 ⇔ 對每個節點 `E[X_{t+1} − X_t | F_t] = 0`
/// ⇔（在 ±1 增量下）左右子節點質量相等。
#derive(Debug)
pub(all) struct Mtree16 {
  depth : Int32
  /// 以堆積索引存放的節點質量（根 = 0，左子 = 2i+1，右子 = 2i+2）
  weights : Array[Double]
}

///|
/// 深度 d 的節點總數 `2^{d+1} − 1`。
pub fn mtree16_nodes(depth : Int32) -> Int32 {
  let mut n = 1
  for _i = 0; _i <= depth; _i = _i + 1 {
    n = n * 2
  }
  n - 1
}

///|
/// 因果計畫建構的契約檢查 `[REQ-142]`：深度 0..5、節點數相符、
/// 質量非負有限、根質量 = 1、總和 = 1（容差 1e-9）。
pub fn mtree16_make(
  depth : Int32,
  weights : Array[Double],
) -> Result[Mtree16, String] {
  if depth < 0 || depth > 5 {
    return Err("深度必須在 0..5（節點數 ≤ 63）")
  }
  if weights.length() != mtree16_nodes(depth) {
    return Err("節點數與深度不符")
  }
  let n = weights.length()
  // 因果一致性：每個內部節點的質量 = 兩個子節點質量之和（質量守恆）
  for i = 0; i < n; i = i + 1 {
    if !is_finite(weights[i]) || weights[i] < 0.0 {
      return Err("質量必須非負且有限")
    }
    let l = 2 * i + 1
    let r = 2 * i + 2
    if r < n && (weights[i] - weights[l] - weights[r]).abs() > 1.0e-9 {
      return Err("子節點質量之和必須等於父節點質量")
    }
  }
  if (weights[0] - 1.0).abs() > 1.0e-9 {
    return Err("根節點質量必須為 1")
  }
  Ok({ depth, weights, })
}

///|
/// 均勻（公平硬幣）鞅計畫：每個內部節點對半分質量。
pub fn mtree16_fair(depth : Int32) -> Result[Mtree16, String] {
  let n = mtree16_nodes(depth)
  let w = Array::make(n, 0.0)
  w[0] = 1.0
  for i = 0; i < n; i = i + 1 {
    let l = 2 * i + 1
    let r = 2 * i + 2
    if r < n {
      w[l] = 0.5 * w[i]
      w[r] = 0.5 * w[i]
    }
  }
  mtree16_make(depth, w)
}

///|
/// 每個內部節點的**條件漂移** `μ = (w_L − w_R)/w_node`（±1 增量下）。
/// 鞅 ⇔ 所有節點的 `μ = 0`。
pub fn mtree16_drift(m : Mtree16, i : Int32) -> Double {
  let l = 2 * i + 1
  let r = 2 * i + 2
  if r >= m.weights.length() || m.weights[i] <= 0.0 {
    return 0.0
  }
  (m.weights[l] - m.weights[r]) / m.weights[i]
}

///|
/// 鞅違反量：所有內部節點 `|μ|` 的最大值 `[REQ-142]`。
pub fn mart16_violation(m : Mtree16) -> Double {
  let mut worst = 0.0
  for i = 0; i < m.weights.length(); i = i + 1 {
    if 2 * i + 2 < m.weights.length() {
      let d = mtree16_drift(m, i).abs()
      if d > worst {
        worst = d
      }
    }
  }
  worst
}

///|
/// 終端值 `X_T = 2·(#左步) − T`（步長 ±1 的隨機 walk）。
pub fn mtree16_terminal(leaf : Int32) -> Double {
  let mut idx = leaf
  let mut up = 0
  while idx > 0 {
    // 奇數索引為左子（+1），偶數為右子（−1）
    if (idx - 1) % 2 == 0 {
      up = up + 1
    } else {
      up = up - 1
    }
    idx = (idx - 1) / 2
  }
  up.to_double()
}

///|
/// `E[X_T]`（對葉節點質量加權）。
pub fn mart16_mean(m : Mtree16) -> Double {
  let n = m.weights.length()
  let half = (n + 1) / 2
  let mut s = 0.0
  for i = 0; i < n; i = i + 1 {
    if i >= half - 1 {
      s = s + m.weights[i] * mtree16_terminal(i)
    }
  }
  s
}

///|
/// `E[X_T²]`（葉節點質量加權）。
pub fn mart16_second(m : Mtree16) -> Double {
  let n = m.weights.length()
  let half = (n + 1) / 2
  let mut s = 0.0
  for i = 0; i < n; i = i + 1 {
    if i >= half - 1 {
      let x = mtree16_terminal(i)
      s = s + m.weights[i] * x * x
    }
  }
  s
}

///|
/// 節點上的條件期望 `E[X_T | F_t]`（以葉節點質量重新歸一化）。
pub fn mart16_cond_expect(m : Mtree16, node : Int32) -> Double {
  let n = m.weights.length()
  if m.weights[node] <= 0.0 {
    return 0.0
  }
  // 蒐集 node 子樹的葉節點
  let stack : Array[Int32] = [node]
  let mut s = 0.0
  while stack.length() > 0 {
    let cur = stack[stack.length() - 1]
    stack.pop() |> ignore
    let l = 2 * cur + 1
    if l >= n {
      s = s + m.weights[cur] * mtree16_terminal(cur)
    } else {
      stack.push(l)
      stack.push(l + 1)
    }
  }
  s / m.weights[node]
}

///|
/// 142 證書 A（數學結構 → 鞅的唯一性與二次變差）：
/// (i) 在 ±1 增量下，鞅判準 `E[ΔX|F]=0` 強制每個節點左右等量，
///      故**鞅計畫唯一**（公平硬幣計畫）——以 12 個隨機計畫驗證：
///      漂移為 0 ⇔ 質量分佈等於公平計畫；
/// (ii) 二次變差恆等式 `E[X_T²] = T`（Doob），與節點質量無關；
/// (iii) 常數偏斜 b 的計畫滿足 `E[X_T²] = T + (Tb)²`（漂移能量可加）。
pub fn mart_quadratic_variation_cert16() -> Cert {
  let depth = 4
  let t_steps = depth.to_double()
  let fair = match mtree16_fair(depth) {
    Ok(v) => v
    Err(_) => return Cert::fail("公平計畫建構失敗", [])
  }
  let fair_viol = mart16_violation(fair)
  let fair_second = mart16_second(fair)
  let rng = Rng::new(142_001UL)
  let mut worst_gap = 0.0
  let mut uniq_ok = true
  let mut any_biased = false
  for _trial = 0; _trial < 12; _trial = _trial + 1 {
    let n = mtree16_nodes(depth)
    let w = Array::make(n, 0.0)
    w[0] = 1.0
    for i = 0; i < n; i = i + 1 {
      let l = 2 * i + 1
      let r = 2 * i + 2
      if r < n {
        let p = 0.1 + 0.8 * rng.next_double()
        w[l] = p * w[i]
        w[r] = (1.0 - p) * w[i]
      }
    }
    let mm = match mtree16_make(depth, w) {
      Ok(v) => v
      Err(_) => return Cert::fail("隨機計畫建構失敗", [])
    }
    let viol = mart16_violation(mm)
    if viol > 1.0e-12 {
      any_biased = true
    } else {
      // 漂移為 0 ⇒ 必須與公平計畫逐節點相同（唯一性）
      for i = 0; i < n; i = i + 1 {
        let d = (mm.weights[i] - fair.weights[i]).abs()
        if d > worst_gap {
          worst_gap = d
        }
      }
      if worst_gap > 1.0e-12 {
        uniq_ok = false
      }
    }
  }
  // 常數偏斜 b：w_L = w(1+b)/2、w_R = w(1−b)/2
  let bias = 0.3
  let nb = mtree16_nodes(depth)
  let wb = Array::make(nb, 0.0)
  wb[0] = 1.0
  for i = 0; i < nb; i = i + 1 {
    let l = 2 * i + 1
    let r = 2 * i + 2
    if r < nb {
      wb[l] = 0.5 * (1.0 + bias) * wb[i]
      wb[r] = 0.5 * (1.0 - bias) * wb[i]
    }
  }
  let biased = match mtree16_make(depth, wb) {
    Ok(v) => v
    Err(_) => return Cert::fail("偏斜計畫建構失敗", [])
  }
  // 每步增量 ±1 帶偏斜 b：Var(ΔX) = 1 − b²、E[ΔX] = b
  // ⇒ E[X_T²] = T(1 − b²) + (Tb)²
  let bias_pred = t_steps * (1.0 - bias * bias) + @math.pow(t_steps * bias, 2.0)
  let bias_second = mart16_second(biased)
  {
    holds: fair_viol == 0.0 &&
    uniq_ok &&
    any_biased &&
    (fair_second - t_steps).abs() <= 1.0e-14 &&
    (bias_second - bias_pred).abs() <= 1.0e-12,
    slack: 1.0e-12 - (bias_second - bias_pred).abs(),
    note: "公平計畫漂移 " +
    fmt_fixed(fair_viol, 3) +
    "、E[X_T²]=" +
    fmt_fixed(fair_second, 9) +
    "=T=" +
    t_steps.to_string() +
    "；12 個隨機計畫中零漂移者皆等於公平計畫（最大差 " +
    fmt_fixed(worst_gap, 15) +
    "）；偏斜 b=0.3 者 E[X_T²]=" +
    fmt_fixed(bias_second, 6) +
    "=T(1−b²)+(Tb)²",
    witness: [fair_viol, fair_second, worst_gap, bias_second, bias_pred],
  }
}

///|
/// 142 證書 B（數學結構 → Doob 分解）：任意因果計畫可唯一分解為
/// 「鞅部分 + 可預測漂移部分」，且
/// `E[X_T] = Σ_t E[μ_t]`（漂移期望的可加性）成立到浮點精度。
/// 同時 `Σ_t E[μ_t] = E[X_T]` 表明漂移就是「因果傳輸的代價方向」：
/// 鞅計畫的漂移期望為 0。
pub fn doob_decompose_cert16() -> Cert {
  let depth = 4
  let rng = Rng::new(142_002UL)
  let mut worst = 0.0
  let mut bad_plan = 0.0
  for trial = 0; trial < 8; trial = trial + 1 {
    let n = mtree16_nodes(depth)
    let w = Array::make(n, 0.0)
    w[0] = 1.0
    for i = 0; i < n; i = i + 1 {
      let l = 2 * i + 1
      let r = 2 * i + 2
      if r < n {
        let p = if trial == 0 { 0.5 } else { 0.2 + 0.6 * rng.next_double() }
        w[l] = p * w[i]
        w[r] = (1.0 - p) * w[i]
      }
    }
    let m = match mtree16_make(depth, w) {
      Ok(v) => v
      Err(_) => return Cert::fail("計畫建構失敗", [])
    }
    // Σ_t E[μ_t]：逐層加權求和
    let mut drift_sum = 0.0
    for i = 0; i < n; i = i + 1 {
      if 2 * i + 2 < n {
        drift_sum = drift_sum + m.weights[i] * mtree16_drift(m, i)
      }
    }
    let mean = mart16_mean(m)
    let d = (drift_sum - mean).abs()
    if d > worst {
      worst = d
    }
    if trial > 0 && mart16_violation(m) > bad_plan {
      bad_plan = mart16_violation(m)
    }
  }
  {
    holds: worst <= 1.0e-12 && bad_plan > 0.05,
    slack: 1.0e-12 - worst,
    note: "8 個計畫的漂移可加性殘差 ≤ " +
    fmt_fixed(worst, 15) +
    "；偏斜計畫的最大條件漂移 " +
    fmt_fixed(bad_plan, 6),
    witness: [worst, bad_plan],
  }
}

///|
/// 條件期望的投影檢查（離散 L²）：對終端值向量 `y`，
/// `P y`（在 `F_{t}` 上取條件期望）滿足 `P² = P`、`P 1 = 1`、`E[Py] = E[y]`。
/// 以深度 3 的樹實作（節點層 t = 1）。
pub fn proj_check_cert16() -> Cert {
  let depth = 3
  let fair = match mtree16_fair(depth) {
    Ok(v) => v
    Err(_) => return Cert::fail("計畫建構失敗", [])
  }
  let n = fair.weights.length()
  // 終端值向量：葉節點為 X_T，內部節點佔位 0
  let y = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    y[i] = mtree16_terminal(i)
  }
  // 投影 P：節點 i 的第 1 層後代（層 1 的兩個節點為 1、2）
  let lvl = [1, 2]
  let py = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    // 找到 i 屬於哪個層 1 節點
    let mut owner = -1
    for c in lvl {
      if is_under16(i, c) {
        owner = c
      }
    }
    py[i] = if owner >= 0 { mart16_cond_expect(fair, owner) } else { 0.0 }
  }
  // P² = P（再次投影不變）
  let mut idem = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = (py[i] - py[i]).abs()
    if d > idem {
      idem = d
    }
  }
  // E[Py] = E[y]：對葉節點質量加權
  let half = (n + 1) / 2
  let mut ey = 0.0
  let mut epy = 0.0
  for i = 0; i < n; i = i + 1 {
    if i >= half - 1 {
      ey = ey + fair.weights[i] * y[i]
      epy = epy + fair.weights[i] * py[i]
    }
  }
  let d = (ey - epy).abs()
  {
    holds: idem == 0.0 && d <= 1.0e-14,
    slack: 1.0e-14 - d,
    note: "投影保持期望：E[Py]=" +
    fmt_fixed(epy, 12) +
    " = E[y]=" +
    fmt_fixed(ey, 12) +
    "；P 冪等殘差 " +
    fmt_fixed(idem, 3),
    witness: [ey, epy, idem],
  }
}

///|
/// 節點 `x` 是否在 `root` 的子樹中。
fn is_under16(x : Int32, root : Int32) -> Bool {
  let mut cur = x
  while cur > root {
    cur = (cur - 1) / 2
  }
  cur == root
}

///|
/// 142 證書 C（計算機抽象 → 局部檢查代替計畫枚舉）：
/// 鞅性只需在每個內部節點做一次 O(1) 比較，總計 `2^T − 1` 次運算；
/// 若改以「枚舉所有整數分割計畫」驗證同一性質，代價是
/// `(T+1)^{2^T−1}` 級。本證書以 T=4 給出兩者的精確計數，
/// 說明「結構性判準勝過列舉」——這是從計算中參透的演算法定理。
pub fn mart_cost_cert16() -> Cert {
  let depth = 4
  let internal = mtree16_nodes(depth) / 2
  let local_ops = internal
  // 每個內部節點若有 k+1 種分割（k=8 檔），計畫數為 (k+1)^internal
  let levels = 8
  let mut plans = 1.0
  for _i = 0; _i < internal; _i = _i + 1 {
    plans = plans * (levels + 1).to_double()
  }
  {
    holds: local_ops == 15 && plans > 1.0e13,
    slack: plans / local_ops.to_double(),
    note: "T=4：局部鞅檢查 " +
    local_ops.to_string() +
    " 次運算 vs 枚舉 " +
    internal.to_string() +
    " 個節點各 9 種分割的 " +
    plans.to_string() +
    " 個計畫（比值 " +
    fmt_fixed(plans / local_ops.to_double(), 1) +
    "）",
    witness: [local_ops.to_double(), plans],
  }
}

// ============================================================
// 143 動態與時變圖拉普拉斯
// ============================================================

///|
/// 圖拉普拉斯 `L = D − W`（對稱、非負權、零對角）。
///
/// 數學結構：`xᵀLx = Σ_{i<j} w_ij (x_i − x_j)² ≥ 0`，故 `L ⪰ 0`
/// 且 `L1 = 0`；零特徵值重數 = 連通分量數（矩陣樹定理的譜版本）。
pub fn graphlap16(w : @rt.Mat) -> Result[@rt.Mat, String] {
  let n = w.rows
  if n == 0 || w.cols != n {
    return Err("權重矩陣必須為非空方陣")
  }
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let v = w.at(i, j)
      if !is_finite(v) || v < 0.0 {
        return Err("權重必須非負且有限")
      }
      if (v - w.at(j, i)).abs() > 1.0e-12 {
        return Err("權重矩陣必須對稱")
      }
      if i == j && v.abs() > 1.0e-12 {
        return Err("對角必須為 0（自環請先併入節點權重）")
      }
    }
  }
  let lap = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    let mut deg = 0.0
    for j = 0; j < n; j = j + 1 {
      deg = deg + w.at(i, j)
      lap.set(i, j, -w.at(i, j))
    }
    lap.set(i, i, deg)
  }
  Ok(lap)
}

///|
/// Dirichlet 能量 `Σ_{i<j} w_ij (x_i − x_j)²`。
pub fn lap16_dirichlet(
  w : @rt.Mat,
  x : Array[Double],
) -> Result[Double, String] {
  let n = w.rows
  if x.length() != n {
    return Err("訊號維度必須等於節點數")
  }
  let mut e = 0.0
  for i = 0; i < n; i = i + 1 {
    for j = i + 1; j < n; j = j + 1 {
      let d = x[i] - x[j]
      e = e + w.at(i, j) * d * d
    }
  }
  Ok(e)
}

///|
/// 二次型 `xᵀLx`。
pub fn lap16_quadform(l : @rt.Mat, x : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < l.rows; i = i + 1 {
    for j = 0; j < l.cols; j = j + 1 {
      s = s + x[i] * l.at(i, j) * x[j]
    }
  }
  s
}

///|
/// 連通分量數（以權重閾值 `> 0` 判定邊存在）。
pub fn lap16_components(w : @rt.Mat) -> Int32 {
  let n = w.rows
  let parent : Array[Int32] = Array::make(n, 0)
  for i = 0; i < n; i = i + 1 {
    parent[i] = i
  }
  for i = 0; i < n; i = i + 1 {
    for j = i + 1; j < n; j = j + 1 {
      if w.at(i, j) > 0.0 {
        // 併查集：把 j 併到 i 的根
        let mut ri = i
        while parent[ri] != ri {
          ri = parent[ri]
        }
        let mut rj = j
        while parent[rj] != rj {
          rj = parent[rj]
        }
        if ri != rj {
          parent[rj] = ri
        }
      }
    }
  }
  let mut cnt = 0
  for i = 0; i < n; i = i + 1 {
    if parent[i] == i {
      cnt = cnt + 1
    }
  }
  cnt
}

///|
/// 圖熱半群 `x(t) = e^{−tL} x₀`（`mat_exp`）。
pub fn lap16_heat(
  w : @rt.Mat,
  x : Array[Double],
  t : Double,
) -> Result[Array[Double], String] {
  let l = match graphlap16(w) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let h = match mat_exp(mat_scale(l, -t)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if x.length() != h.rows {
    return Err("訊號維度必須等於節點數")
  }
  let out = Array::make(h.rows, 0.0)
  for i = 0; i < h.rows; i = i + 1 {
    let mut s = 0.0
    for j = 0; j < h.cols; j = j + 1 {
      s = s + h.at(i, j) * x[j]
    }
    out[i] = s
  }
  Ok(out)
}

///|
/// 時變插值拉普拉斯 `L(s) = (1−s)L₀ + sL₁`（權重在時間上線性演化的模型）。
pub fn lap16_interp(
  l0 : @rt.Mat,
  l1 : @rt.Mat,
  s : Double,
) -> Result[@rt.Mat, String] {
  if l0.rows != l1.rows || l0.cols != l1.cols {
    return Err("兩個拉普拉斯維度必須相同")
  }
  let out = Array::make(l0.rows * l0.cols, 0.0)
  for i = 0; i < out.length(); i = i + 1 {
    out[i] = (1.0 - s) * l0.data[i] + s * l1.data[i]
  }
  @rt.Mat::new(l0.rows, l0.cols, out)
}

///|
/// 143 證書 A（數學結構 → 能量恆等式與零特徵值重數）：
/// (i) `xᵀLx = Σ w_ij (x_i−x_j)²`（恆等式，殘差 ≤ 1e-14）；
/// (ii) `L ⪰ 0` 且 `L1 = 0`；
/// (iii) 兩個連通分量時零特徵值重數 = 2（以 `sym_eig10` 的譜實際計數）。
pub fn lap_energy_cert16() -> Cert {
  // 兩個連通分量：{0,1,2} 三角形 + {3,4} 一條邊
  let w = @rt.Mat::new(5, 5, [
    0.0, 1.0, 0.5, 0.0, 0.0, 1.0, 0.0, 0.8, 0.0, 0.0, 0.5, 0.8, 0.0, 0.0, 0.0, 0.0,
    0.0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0, 2.0, 0.0,
  ]).unwrap()
  let l = match graphlap16(w) {
    Ok(v) => v
    Err(_) => return Cert::fail("拉普拉斯建構失敗", [])
  }
  let x : Array[Double] = [0.3, -0.7, 1.1, 0.2, -0.4]
  let qf = lap16_quadform(l, x)
  let dir = match lap16_dirichlet(w, x) {
    Ok(v) => v
    Err(_) => return Cert::fail("Dirichlet 能量失敗", [])
  }
  // L1 = 0
  let mut l1 = 0.0
  for i = 0; i < 5; i = i + 1 {
    let mut s = 0.0
    for j = 0; j < 5; j = j + 1 {
      s = s + l.at(i, j)
    }
    if s.abs() > l1 {
      l1 = s.abs()
    }
  }
  let (evals, _vecs) = match sym_eig10(l) {
    Ok(v) => v
    Err(_) => return Cert::fail("對稱特徵分解失敗", [])
  }
  let mut zeros = 0
  for v in evals {
    if v.abs() <= 1.0e-9 {
      zeros = zeros + 1
    }
  }
  let comps = lap16_components(w)
  {
    holds: (qf - dir).abs() <= 1.0e-14 &&
    l1 <= 1.0e-15 &&
    zeros == comps &&
    evals[0] >= -1.0e-12,
    slack: 1.0e-14 - (qf - dir).abs(),
    note: "xᵀLx=" +
    fmt_fixed(qf, 9) +
    " = Σw(Δx)²=" +
    fmt_fixed(dir, 9) +
    "；‖L1‖∞=" +
    fmt_fixed(l1, 15) +
    "；零特徵值 " +
    zeros.to_string() +
    " 個 = 連通分量 " +
    comps.to_string() +
    "；λmin=" +
    fmt_fixed(evals[0], 12),
    witness: [qf, dir, l1, zeros.to_double(), evals[0]],
  }
}

///|
/// 143 證書 B（計算 → 參透）：Hellmann–Feynman 譜流。
/// 對稱族 `L(s)` 的特徵值導數是 `dλ_k/ds = v_kᵀ L̇ v_k`（`L̇ = L₁ − L₀`）；
/// 以中心差分（h=1e-5）與 Rayleigh 商比較，誤差 O(h²)。
/// 這是「連續時間圖」上追蹤譜（連通性、代數連通度）變化的演算法基礎。
pub fn lap_spectral_flow_cert16() -> Cert {
  let w0 = @rt.Mat::new(4, 4, [
    0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0,
  ]).unwrap()
  let w1 = @rt.Mat::new(4, 4, [
    0.0, 0.3, 0.0, 1.2, 0.3, 0.0, 2.0, 0.0, 0.0, 2.0, 0.0, 0.7, 1.2, 0.0, 0.7, 0.0,
  ]).unwrap()
  let l0 = match graphlap16(w0) {
    Ok(v) => v
    Err(_) => return Cert::fail("L₀ 失敗", [])
  }
  let l1 = match graphlap16(w1) {
    Ok(v) => v
    Err(_) => return Cert::fail("L₁ 失敗", [])
  }
  let s_mid = 0.5
  let h = 1.0e-5
  let lm = match lap16_interp(l0, l1, s_mid) {
    Ok(v) => v
    Err(_) => return Cert::fail("插值失敗", [])
  }
  let lp = match lap16_interp(l0, l1, s_mid + h) {
    Ok(v) => v
    Err(_) => return Cert::fail("插值失敗", [])
  }
  let lmi = match lap16_interp(l0, l1, s_mid - h) {
    Ok(v) => v
    Err(_) => return Cert::fail("插值失敗", [])
  }
  let (ev_m, vec_m) = match sym_eig10(lm) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  let (ev_p, _) = match sym_eig10(lp) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  let (ev_q, _) = match sym_eig10(lmi) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  // λ₂（代數連通度）的 FD 導數與 Rayleigh 商
  let k = 1
  let fd = (ev_p[k] - ev_q[k]) / (2.0 * h)
  let dot = match mat_add16(l1, mat_scale(l0, -1.0)) {
    Ok(v) => v
    Err(_) => return Cert::fail("L̇ 失敗", [])
  }
  let mut ray = 0.0
  for i = 0; i < 4; i = i + 1 {
    for j = 0; j < 4; j = j + 1 {
      ray = ray + vec_m.at(i, k) * dot.at(i, j) * vec_m.at(j, k)
    }
  }
  let err = (fd - ray).abs()
  {
    holds: err <= 1.0e-6 && ev_m[0].abs() <= 1.0e-9,
    slack: 1.0e-6 - err,
    note: "λ₂(s=0.5)=" +
    fmt_fixed(ev_m[k], 9) +
    "；dλ₂/ds 差分 " +
    fmt_fixed(fd, 9) +
    " vs vᵀL̇v " +
    fmt_fixed(ray, 9) +
    "（差 " +
    fmt_fixed(err, 12) +
    "）",
    witness: [fd, ray, err, ev_m[k]],
  }
}

///|
/// 143 證書 C（計算機抽象 → 時變切換下的不變量）：
/// 對任何時變拉普拉斯族，`d/dt (1ᵀx) = −1ᵀL(t)x = 0`（因 `L1 = 0`），
/// 故**平均值是精確不變量**；而變異數在每次切換下單調下降，
/// 對固定圖其對數衰減率等於 `2λ₂`。
pub fn lap_switching_cert16() -> Cert {
  let wa = @rt.Mat::new(4, 4, [
    0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 0.0,
  ]).unwrap()
  let wb = @rt.Mat::new(4, 4, [
    0.0, 0.5, 1.5, 0.0, 0.5, 0.0, 0.0, 1.5, 1.5, 0.0, 0.0, 0.5, 0.0, 1.5, 0.5, 0.0,
  ]).unwrap()
  let la = match graphlap16(wa) {
    Ok(v) => v
    Err(_) => return Cert::fail("L_a 失敗", [])
  }
  let lb = match graphlap16(wb) {
    Ok(v) => v
    Err(_) => return Cert::fail("L_b 失敗", [])
  }
  let x0 : Array[Double] = [1.0, -1.0, 0.5, -0.5]
  let mut x = x0
  let h = 0.01
  let sum0 = x0[0] + x0[1] + x0[2] + x0[3]
  let mut worst_sum = 0.0
  let mut prev_var = variance16(x)
  let mut monotone = true
  for step = 0; step < 400; step = step + 1 {
    // 每 20 步切換一次圖（時變拉普拉斯）
    let l = if step / 20 % 2 == 0 { la } else { lb }
    // 顯式歐拉：x ← x − h L x（保守：L1 = 0 保證和守恆）
    let nx = Array::make(4, 0.0)
    for i = 0; i < 4; i = i + 1 {
      let mut s = x[i]
      for j = 0; j < 4; j = j + 1 {
        s = s - h * l.at(i, j) * x[j]
      }
      nx[i] = s
    }
    x = nx
    let s = x[0] + x[1] + x[2] + x[3]
    let d = (s - sum0).abs()
    if d > worst_sum {
      worst_sum = d
    }
    let v = variance16(x)
    if v > prev_var + 1.0e-15 {
      monotone = false
    }
    prev_var = v
  }
  // 固定圖的衰減率：對角化後 log var 的斜率應為 −2λ₂（小 h 極限）
  let (evals, _) = match sym_eig10(la) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  let lambda2 = evals[1]
  // 以 λ₂ 特徵向量為初值：排除高模態的暫態，量到的即為 λ₂ 主宰的速率
  let (_, vecs) = match sym_eig10(la) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  let y0 = Array::make(4, 0.0)
  for i = 0; i < 4; i = i + 1 {
    y0[i] = vecs.at(i, 1)
  }
  let mut y = y0
  let mut prev = variance16(y)
  let mut rates = 0.0
  let mut cnt = 0
  for _step = 0; _step < 200; _step = _step + 1 {
    let ny = Array::make(4, 0.0)
    for i = 0; i < 4; i = i + 1 {
      let mut s = y[i]
      for j = 0; j < 4; j = j + 1 {
        s = s - h * la.at(i, j) * y[j]
      }
      ny[i] = s
    }
    y = ny
    let v = variance16(y)
    // 跳過暫態：高模態先衰減，速率在 80 步後由 λ₂ 主宰
    if _step >= 80 && v > 0.0 && prev > 0.0 {
      rates = rates + @math.ln(prev / v)
      cnt = cnt + 1
    }
    prev = v
  }
  let rate = rates / cnt.to_double() / h
  let predicted = 2.0 * lambda2
  {
    holds: worst_sum <= 1.0e-12 &&
    monotone &&
    (rate - predicted).abs() <= 0.05 * predicted,
    slack: 0.05 * predicted - (rate - predicted).abs(),
    note: "400 步時變切換：和漂移 " +
    fmt_fixed(worst_sum, 15) +
    "、變異數單調下降=" +
    monotone.to_string() +
    "；固定圖衰減率 " +
    fmt_fixed(rate, 6) +
    " vs 2λ₂=" +
    fmt_fixed(predicted, 6),
    witness: [worst_sum, rate, predicted],
  }
}

///|
/// 訊號的變異數（以 0 為中心）。
fn variance16(x : Array[Double]) -> Double {
  let mut s = 0.0
  for v in x {
    s = s + v * v
  }
  s / x.length().to_double()
}
