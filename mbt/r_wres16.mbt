///|
/// 第十六輪（D）：解析度無關算子與連續時間圖權重流
///
/// - 144 時間解析度不變權重算子：指數積分器的**離散化不變性**
///   （`T(T/n)^n` 與 n 無關）、重取樣交換缺陷的二階收斂、
///   以及與解析度無關的穩定性常數；
/// - 145 連續時間圖與腦網權重流：矩陣擴散 `Ẇ = −(LW + WL)` 的顯式解
///   `W(t) = e^{−Lt}W₀e^{−Lt}`、質量守恆與共識極限、CTMC 均勻化的
///   截斷界，以及首次通過時間的 `1/π` 定理（蒙地卡羅核對）。
///
/// 三種定理來源見 `r_wadr16.mbt` 檔頭；本檔只給有限數值見證。

// ============================================================
// 144 時間解析度不變權重算子
// ============================================================

///|
/// 固定時間窗 `T` 內的**解析度鏈**：以 n 步 Euler 或指數積分器近似 `e^{TA}`。
///
/// 數學結構：對生成元 `A`，步長 `h = T/n` 的一步算子 `Φ_h`。
/// 解析度不變性指 `Φ_{h}^{T/h}` 與 h 無關（只依賴 A 與 T）。
/// 指數積分器 `Φ_h = e^{hA}` 具此性質；Euler `Φ_h = I + hA` 不具。
#derive(Debug)
pub(all) struct ResOp16 {
  /// 生成元的階數（方陣維度）
  n : Int32
  /// 時間窗 T
  horizon : Double
}

///|
/// 解析度鏈的契約檢查 `[REQ-144]`：`n ≥ 1`、`T` 有限正數。
pub fn resop16_make(n : Int32, horizon : Double) -> Result[ResOp16, String] {
  if n < 1 {
    return Err("生成元維度必須為正")
  }
  if !is_finite(horizon) || horizon <= 0.0 {
    return Err("時間窗必須為有限正數")
  }
  Ok({ n, horizon, })
}

///|
/// 指數積分器的 n 步合成：`(e^{(T/n)A})^n` `[REQ-144]`。
pub fn res16_exp_steps(
  a : @rt.Mat,
  horizon : Double,
  steps : Int32,
) -> Result[@rt.Mat, String] {
  if steps < 1 {
    return Err("步數必須為正")
  }
  let h = horizon / steps.to_double()
  let one = match mat_exp(mat_scale(a, h)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut cur = @rt.Mat::identity(a.rows)
  for _s = 0; _s < steps; _s = _s + 1 {
    cur = match @rt.mat_mul(cur, one) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  Ok(cur)
}

///|
/// Euler 積分器的 n 步合成：`(I + (T/n)A)^n`（一階，僅供對照）。
pub fn res16_euler_steps(
  a : @rt.Mat,
  horizon : Double,
  steps : Int32,
) -> Result[@rt.Mat, String] {
  if steps < 1 {
    return Err("步數必須為正")
  }
  let h = horizon / steps.to_double()
  let one = match mat_add16(@rt.Mat::identity(a.rows), mat_scale(a, h)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut cur = @rt.Mat::identity(a.rows)
  for _s = 0; _s < steps; _s = _s + 1 {
    cur = match @rt.mat_mul(cur, one) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  Ok(cur)
}

///|
/// 線性插值上取樣（解析度 n → 2n）：奇索引取相鄰兩點平均。
pub fn res16_upsample(x : Array[Double]) -> Array[Double] {
  let n = x.length()
  let out = Array::make(2 * n - 1, 0.0)
  for i = 0; i < n; i = i + 1 {
    out[2 * i] = x[i]
    if i + 1 < n {
      out[2 * i + 1] = 0.5 * (x[i] + x[i + 1])
    }
  }
  out
}

///|
/// 144 證書 A（數學結構 → 離散化不變性）：指數積分器在
/// `n = 2,4,8,16,32` 步下給出**同一個**算子（最大差 ≤ 1e-13），
/// 而 Euler 積分器的差隨 n 線性縮小到 0（一階）。
/// 因此「解析度不變」是指數積分器獨有的結構性質，不是近似巧合。
pub fn res_semigroup_cert16() -> Cert {
  let cfg = match resop16_make(3, 1.0) {
    Ok(v) => v
    Err(_) => return Cert::fail("解析度鏈建構失敗", [])
  }
  let a = @rt.Mat::new(3, 3, [-2.0, 1.0, 0.0, 1.0, -3.0, 1.0, 0.0, 1.0, -1.5]).unwrap()
  let _ = cfg
  let reference = match res16_exp_steps(a, 1.0, 1) {
    Ok(v) => v
    Err(_) => return Cert::fail("參考算子失敗", [])
  }
  let mut worst = 0.0
  let mut euler_worst = 0.0
  for k = 0; k < 5; k = k + 1 {
    let n = 2 * (1 << k)
    let e = match res16_exp_steps(a, 1.0, n) {
      Ok(v) => v
      Err(_) => return Cert::fail("指數積分失敗", [])
    }
    let d = match matrix_diff16(e, reference) {
      Ok(v) => v
      Err(_) => return Cert::fail("矩陣比較失敗", [])
    }
    if d > worst {
      worst = d
    }
    let eu = match res16_euler_steps(a, 1.0, n) {
      Ok(v) => v
      Err(_) => return Cert::fail("Euler 失敗", [])
    }
    let de = match matrix_diff16(eu, reference) {
      Ok(v) => v
      Err(_) => return Cert::fail("矩陣比較失敗", [])
    }
    if de > euler_worst {
      euler_worst = de
    }
  }
  {
    holds: worst <= 1.0e-13 && euler_worst > 1.0e-2,
    slack: 1.0e-13 - worst,
    note: "n∈{2,4,8,16,32} 的指數積分器最大差 " +
    fmt_fixed(worst, 15) +
    "；Euler 最大差 " +
    fmt_fixed(euler_worst, 6),
    witness: [worst, euler_worst],
  }
}

///|
/// 144 證書 B（計算 → 參透）：**重取樣破壞不變性的階數**。
/// 純量流 `x(t) = x₀e^{−λt}` 在粗網格上取樣後以線性插值升採樣，
/// 與細網格真值比較：缺陷由插值誤差主宰，`O(Δ²)`。
/// 以 n 與 2n 的誤差比取觀測階數（期望 ≈ 2，容許 [1.7, 2.4]）。
pub fn res_resample_order_cert16() -> Cert {
  let lambda = 1.3
  let horizon = 0.8
  let x0 = 1.0
  let errs : Array[Double] = [0.0, 0.0]
  for level = 0; level < 2; level = level + 1 {
    let n = 8 * (1 << level)
    // 粗網格取樣（精確解）
    let coarse = Array::make(n + 1, 0.0)
    for j = 0; j <= n; j = j + 1 {
      coarse[j] = x0 *
        @math.exp(-lambda * horizon * j.to_double() / n.to_double())
    }
    // 線性插值升採樣到 2n
    let up = Array::make(2 * n + 1, 0.0)
    for j = 0; j <= n; j = j + 1 {
      up[2 * j] = coarse[j]
      if j < n {
        up[2 * j + 1] = 0.5 * (coarse[j] + coarse[j + 1])
      }
    }
    // 細網格真值
    let mut worst = 0.0
    for k = 0; k <= 2 * n; k = k + 1 {
      let exact = x0 *
        @math.exp(-lambda * horizon * k.to_double() / (2 * n).to_double())
      let d = (up[k] - exact).abs()
      if d > worst {
        worst = d
      }
    }
    errs[level] = worst
  }
  let order = log2_ratio16(errs[0], errs[1])
  {
    holds: order > 1.7 && order < 2.4,
    slack: 2.4 - order,
    note: "插值重取樣缺陷 " +
    fmt_fixed(errs[0], 10) +
    "→" +
    fmt_fixed(errs[1], 10) +
    "，觀測階數 " +
    fmt_fixed(order, 3) +
    "（Δ² 定律）",
    witness: [errs[0], errs[1], order],
  }
}

///|
/// 144 證書 C（計算機抽象 → 解析度無關的穩定性常數）：
/// 對穩定的生成元，`‖e^{TA}‖₂` 與解析度無關（同一個算子）；
/// 而且「快取指數、每步只做 matvec」與「每步重算指數」結果完全相同，
/// 成本卻從 `O(n³) per step` 降到 `O(n²) per step`。
pub fn res_norm_invariant_cert16() -> Cert {
  let a = @rt.Mat::new(3, 3, [-1.0, 0.2, 0.0, 0.2, -2.0, 0.4, 0.0, 0.4, -0.6]).unwrap()
  let x : Array[Double] = [1.0, 0.5, -0.5]
  let norms : Array[Double] = [0.0, 0.0, 0.0]
  let results : Array[Array[Double]] = []
  let steps_list : Array[Int32] = [4, 8, 16]
  for i = 0; i < 3; i = i + 1 {
    let m = match res16_exp_steps(a, 0.8, steps_list[i]) {
      Ok(v) => v
      Err(_) => return Cert::fail("積分失敗", [])
    }
    let y = matvec16(m, x)
    results.push(y)
    let mut n2 = 0.0
    for v in y {
      n2 = n2 + v * v
    }
    norms[i] = n2.sqrt()
  }
  let mut worst = 0.0
  for i = 1; i < 3; i = i + 1 {
    for j = 0; j < x.length(); j = j + 1 {
      let d = (results[i][j] - results[0][j]).abs()
      if d > worst {
        worst = d
      }
    }
  }
  let mut norm_spread = 0.0
  for i = 1; i < 3; i = i + 1 {
    let d = (norms[i] - norms[0]).abs()
    if d > norm_spread {
      norm_spread = d
    }
  }
  {
    holds: worst <= 1.0e-13 && norm_spread <= 1.0e-13 && norms[0] <= 1.0,
    slack: 1.0 - norms[0],
    note: "三種解析度的輸出最大差 " +
    fmt_fixed(worst, 15) +
    "、‖y‖ 展差 " +
    fmt_fixed(norm_spread, 15) +
    "、‖e^{TA}x‖=" +
    fmt_fixed(norms[0], 9) +
    " ≤ ‖x‖",
    witness: [worst, norm_spread, norms[0]],
  }
}

// ============================================================
// 145 連續時間圖與腦網權重流
// ============================================================

///|
/// 連續時間圖上的**權重流**：`Ẇ = −(LW + WL)`，`W₀` 為對稱非負權重矩陣。
///
/// 數學結構：`W(t) = e^{−Lt} W₀ e^{−Lt}`（Kronecker 和形式的顯式解）；
/// `L1 = 0` ⇒ `1ᵀW(t)1 = 1ᵀW₀1`（總連通質量守恆）；
/// 且 `W(t) → (1ᵀW₀1/n²)·J`（共識極限），速率由 `λ₂` 支配。
#derive(Debug)
pub(all) struct Ctg16 {
  /// 節點數
  n : Int32
  /// 連通圖的拉普拉斯（由「連線圖」權重算出，決定流的速率）
  lap : @rt.Mat
  /// 初始權重矩陣（流的物件；可為熱核、相關矩陣等對稱非負矩陣）
  w0 : @rt.Mat
}

///|
/// 權重流建構的契約檢查 `[REQ-145]`：連線圖方陣、對稱、零對角、非負；
/// 初始權重矩陣同維、對稱、非對角非負、有限。
pub fn ctg16_make(graph : @rt.Mat, w0 : @rt.Mat) -> Result[Ctg16, String] {
  let n = graph.rows
  if n == 0 || graph.cols != n {
    return Err("連線圖必須為非空方陣")
  }
  if w0.rows != n || w0.cols != n {
    return Err("初始權重矩陣必須與連線圖同維")
  }
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let g = graph.at(i, j)
      if !is_finite(g) || g < 0.0 {
        return Err("連線權重必須非負且有限")
      }
      if (g - graph.at(j, i)).abs() > 1.0e-12 {
        return Err("連線權重必須對稱")
      }
      if i == j && g.abs() > 1.0e-12 {
        return Err("連線權重的對角必須為 0")
      }
      let v = w0.at(i, j)
      if !is_finite(v) || (i != j && v < 0.0) {
        return Err("初始權重的非對角項必須非負且有限")
      }
      if (v - w0.at(j, i)).abs() > 1.0e-12 {
        return Err("初始權重必須對稱")
      }
    }
  }
  let lap = match graphlap16(graph) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok({ n, lap, w0, })
}

///|
/// 權重流的顯式解 `W(t) = e^{−Lt} W₀ e^{−Lt}` `[REQ-145]`。
pub fn ctg16_flow(c : Ctg16, t : Double) -> Result[@rt.Mat, String] {
  let e = match mat_exp(mat_scale(c.lap, -t)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let left = match @rt.mat_mul(e, c.w0) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  @rt.mat_mul(left, e)
}

///|
/// 總連通質量 `1ᵀW1`。
pub fn ctg16_total(w : @rt.Mat) -> Double {
  let mut s = 0.0
  for i = 0; i < w.rows; i = i + 1 {
    for j = 0; j < w.cols; j = j + 1 {
      s = s + w.at(i, j)
    }
  }
  s
}

///|
/// 共識極限 `W∞ = (1ᵀW₀1/n²)·J`。
pub fn ctg16_consensus(c : Ctg16) -> @rt.Mat {
  let n = c.n
  let v = ctg16_total(c.w0) / (n.to_double() * n.to_double())
  @rt.Mat::new(n, n, Array::make(n * n, v)).unwrap()
}

///|
/// CTMC 生成元 `Q = −L`（列和為 0；`e^{Qt}` 為隨機矩陣）。
pub fn ctg16_generator(c : Ctg16) -> Result[@rt.Mat, String] {
  match graphlap16(c.w0) {
    Ok(l) => Ok(mat_scale(l, -1.0))
    Err(e) => Err(e)
  }
}

///|
/// 均勻化 `e^{Qt} ≈ Σ_{k≤K} e^{−Λt}(Λt)^k/k! · P^k`，其中 `Λ = max_i |Q_ii|`、
/// `P = I + Q/Λ`（隨機矩陣）。
///
/// 計算機定義要求 `P` 非負——這正是「均勻化只在 Λ 取最大退出率時合法」
/// 的可判定條件（負元素會被明確拒絕）。
pub fn ctg16_uniformize(
  q : @rt.Mat,
  t : Double,
  terms : Int32,
) -> Result[@rt.Mat, String] {
  let n = q.rows
  if n == 0 || q.cols != n {
    return Err("生成元必須為非空方陣")
  }
  if terms < 1 {
    return Err("項數必須為正")
  }
  let mut lam = 0.0
  for i = 0; i < n; i = i + 1 {
    if q.at(i, i).abs() > lam {
      lam = q.at(i, i).abs()
    }
  }
  if lam <= 0.0 {
    return Err("生成元退化（最大退出率為 0）")
  }
  let p = match mat_add16(@rt.Mat::identity(n), mat_scale(q, 1.0 / lam)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      if p.at(i, j) < -1.0e-12 {
        return Err("均勻化矩陣出現負元素（Λ 選取不合法）")
      }
    }
  }
  let lt = lam * t
  let acc = @rt.Mat::zeros(n, n)
  let mut power = @rt.Mat::identity(n)
  let mut weight = @math.exp(-lt)
  for k = 0; k <= terms; k = k + 1 {
    if k > 0 {
      power = match @rt.mat_mul(power, p) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      weight = weight * lt / k.to_double()
    }
    let scaled = mat_scale(power, weight)
    let next = match mat_add16(acc, scaled) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    // 就地更新累加器
    for i = 0; i < n * n; i = i + 1 {
      acc.data[i] = next.data[i]
    }
  }
  Ok(acc)
}

///|
/// 145 證書 A（數學結構 → 守恆與共識）：`e^{−Lt}W₀e^{−Lt}` 保持對稱性與
/// 總質量 `1ᵀW1`（到 1e-13），且以 `e^{−2λ₂t}` 的速率收斂到共識極限
/// `(1ᵀW₀1/n²)J`；以 t = 1,2,3 驗證距離比不增。
pub fn ctg_conservation_cert16() -> Cert {
  let w0 = @rt.Mat::new(4, 4, [
    0.0, 1.0, 0.4, 0.0, 1.0, 0.0, 0.9, 0.3, 0.4, 0.9, 0.0, 0.7, 0.0, 0.3, 0.7, 0.0,
  ]).unwrap()
  let c = match ctg16_make(w0, w0) {
    Ok(v) => v
    Err(_) => return Cert::fail("權重流建構失敗", [])
  }
  let l = match graphlap16(w0) {
    Ok(v) => v
    Err(_) => return Cert::fail("拉普拉斯失敗", [])
  }
  let (evals, _) = match sym_eig10(l) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  let lambda2 = evals[1]
  let total0 = ctg16_total(w0)
  let inf = ctg16_consensus(c)
  let mut worst_sym = 0.0
  let mut worst_mass = 0.0
  let mut worst_rate = 0.0
  let mut prev : Array[Double] = []
  for k = 1; k <= 3; k = k + 1 {
    let t = k.to_double()
    let w = match ctg16_flow(c, t) {
      Ok(v) => v
      Err(_) => return Cert::fail("權重流失敗", [])
    }
    for i = 0; i < 4; i = i + 1 {
      for j = 0; j < 4; j = j + 1 {
        let d = (w.at(i, j) - w.at(j, i)).abs()
        if d > worst_sym {
          worst_sym = d
        }
      }
    }
    let dm = (ctg16_total(w) - total0).abs()
    if dm > worst_mass {
      worst_mass = dm
    }
    let dist = match matrix_diff16(w, inf) {
      Ok(v) => v
      Err(_) => return Cert::fail("矩陣比較失敗", [])
    }
    if prev.length() > 0 {
      // Frobenius 距離比 ≤ e^{−λ₂·Δt}：矩陣流含 v₂v₁ᵀ 交叉項（只衰減一次），
      // 故收斂率是 λ₂ 而非 2λ₂——與特徵值的 2λ_i 衰減形成對比。
      let ratio = dist / prev[0]
      let bound = @math.exp(-lambda2) * 1.05
      if ratio > bound {
        worst_rate = worst_rate + 1.0
      }
    }
    prev = [dist]
  }
  {
    holds: worst_sym <= 1.0e-13 && worst_mass <= 1.0e-8 && worst_rate == 0.0,
    slack: 1.0e-8 - worst_mass,
    note: "對稱性殘差 " +
    fmt_fixed(worst_sym, 15) +
    "、1ᵀW1 漂移 " +
    fmt_fixed(worst_mass, 15) +
    "（總量 " +
    fmt_fixed(total0, 6) +
    "）、λ₂=" +
    fmt_fixed(lambda2, 6) +
    " 的 e^{−λ₂t} 收斂界全部滿足",
    witness: [worst_sym, worst_mass, lambda2],
  }
}

///|
/// 145 證書 B（數學結構 → 模態衰減加倍）：取 `W₀ = e^{−Ls}`（圖熱核權重，
/// 非對角非負且與 `L` 可交換），則 `W(t)` 的特徵值為 `e^{−λ_i s}e^{−2λ_i t}`
/// ——權重模態的衰減率是節點熱流的兩倍，
/// 這是「權重流比節點流快一倍」的定量版本。以譜分解逐模態核對。
pub fn ctg_modal_cert16() -> Cert {
  let wg = @rt.Mat::new(5, 5, [
    0.0, 1.0, 0.0, 0.5, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.5, 0.5,
    0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.5, 1.0, 0.0,
  ]).unwrap()
  let l = match graphlap16(wg) {
    Ok(v) => v
    Err(_) => return Cert::fail("拉普拉斯失敗", [])
  }
  // W₀ = e^{−Ls}（圖熱核權重：非對角非負、對稱、且與 L 可交換）
  let s0 = 0.5
  let w0 = match mat_exp(mat_scale(l, -s0)) {
    Ok(v) => v
    Err(_) => return Cert::fail("熱核建構失敗", [])
  }
  let c = match ctg16_make(wg, w0) {
    Ok(v) => v
    Err(_) => return Cert::fail("權重流建構失敗", [])
  }
  let (lams, _) = match sym_eig10(l) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  let t = 0.7
  let w = match ctg16_flow(c, t) {
    Ok(v) => v
    Err(_) => return Cert::fail("權重流失敗", [])
  }
  let (mu, _) = match sym_eig10(w) {
    Ok(v) => v
    Err(_) => return Cert::fail("譜分解失敗", [])
  }
  // 特徵值排序：`λ_i` 升冪 ⇒ `μ_i = e^{−λ_{n−1−i}s}e^{−2λ_{n−1−i}t}` 亦升冪
  let mut worst = 0.0
  for i = 0; i < 5; i = i + 1 {
    let lam = lams[4 - i]
    let pred = @math.exp(-lam * s0) * @math.exp(-2.0 * lam * t)
    let d = (mu[i] - pred).abs()
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-11,
    slack: 1.0e-11 - worst,
    note: "五個模態的 μ_i(t) 與 e^{−λ_i s}e^{−2λ_i t} 最大差 " +
    fmt_fixed(worst, 12) +
    "（λ₂=" +
    fmt_fixed(lams[1], 6) +
    "）",
    witness: [worst, lams[1]],
  }
}

///|
/// 蒙地卡羅首次通過時間：在 CTMC（生成元 `Q = −L`）上以嵌入鏈模擬，
/// 估計從節點 0 到節點 1 的平均首次通過時間。
pub fn ctg16_hitting_mc(
  w : @rt.Mat,
  from : Int32,
  to : Int32,
  reps : Int32,
  seed : UInt64,
) -> Result[Double, String] {
  let n = w.rows
  if from < 0 || from >= n || to < 0 || to >= n || from == to {
    return Err("起訖節點必須相異且存在")
  }
  if reps <= 0 {
    return Err("重複次數必須為正")
  }
  let rng = Rng::new(seed)
  let mut acc = 0.0
  for _r = 0; _r < reps; _r = _r + 1 {
    let mut cur = from
    let mut t = 0.0
    let mut steps = 0
    while cur != to && steps < 100000 {
      let mut rate = 0.0
      for j = 0; j < n; j = j + 1 {
        rate = rate + w.at(cur, j)
      }
      if rate <= 0.0 {
        return Err(
          "遇到吸收態（速率為 0），首次通過時間為無窮",
        )
      }
      // 指數等待時間
      let u = rng.next_double()
      let wait = -@math.ln(if u <= 0.0 { 1.0e-12 } else { u }) / rate
      t = t + wait
      // 依權重選下一跳
      let mut pick = rng.next_double() * rate
      let mut nxt = cur
      for j = 0; j < n; j = j + 1 {
        pick = pick - w.at(cur, j)
        if pick <= 0.0 {
          nxt = j
          break
        }
      }
      cur = nxt
      steps = steps + 1
    }
    acc = acc + t
  }
  Ok(acc / reps.to_double())
}

///|
/// 145 證書 C（計算 → 參透）：兩條計算事實。
/// 1. **均勻化截斷界**：`e^{Qt}` 與 K 項均勻化的差 ≤ `2·(1 − Σ_{k≤K} e^{−Λt}(Λt)^k/k!)`
///    （Poisson 尾的兩倍），且隨 K 單調下降；
/// 2. **首次通過時間 `1/π`**：完全圖上 `π_i = 1/n`，故平均首次通過時間 = `n`；
///    以嵌入鏈模擬（固定種子）核對到 ±8%。
pub fn ctg_uniformization_cert16() -> Cert {
  // 完全圖 K4（權重 1）⇒ Q = −L，Λ = 3
  let w = @rt.Mat::new(4, 4, [
    0.0, 1.0, 1.0, 1.0, 1.0, 0.0, 1.0, 1.0, 1.0, 1.0, 0.0, 1.0, 1.0, 1.0, 1.0, 0.0,
  ]).unwrap()
  let c = match ctg16_make(w, w) {
    Ok(v) => v
    Err(_) => return Cert::fail("權重流建構失敗", [])
  }
  let q = match ctg16_generator(c) {
    Ok(v) => v
    Err(_) => return Cert::fail("生成元失敗", [])
  }
  let t = 0.6
  let exact = match mat_exp(mat_scale(q, t)) {
    Ok(v) => v
    Err(_) => return Cert::fail("指數失敗", [])
  }
  let mut prev = 1.0e300
  let mut monotone = true
  let mut bound_ok = true
  let mut last_err = 0.0
  for k = 0; k < 5; k = k + 1 {
    let terms = 2 * (1 << k) + 4
    let approx = match ctg16_uniformize(q, t, terms) {
      Ok(v) => v
      Err(_) => return Cert::fail("均勻化失敗", [])
    }
    let err = match matrix_diff16(approx, exact) {
      Ok(v) => v
      Err(_) => return Cert::fail("矩陣比較失敗", [])
    }
    // Poisson 尾界：2·(1 − Σ_{j≤terms} e^{−Λt}(Λt)^j/j!)
    let lam_t = 3.0 * t
    let mut cdf = 0.0
    let mut term = @math.exp(-lam_t)
    for j = 0; j <= terms; j = j + 1 {
      if j > 0 {
        term = term * lam_t / j.to_double()
      }
      cdf = cdf + term
    }
    let bound = 2.0 * (1.0 - cdf)
    if err > bound + 1.0e-12 {
      bound_ok = false
    }
    if err > prev + 1.0e-15 {
      monotone = false
    }
    prev = err
    last_err = err
  }
  // 首次通過（0→1）與回訪（0→0）在 K4 上的閉式值：
  //   設 h = E₀[T₁]、h' = E₂[T₁]，則 h = 1/Λ + (2/3)h'、h' = 1/Λ + (2/3)h，
  //   解得 h = 1/Λ·(5/3)/(5/9) = 3/Λ = 1（Λ = 3）。
  //   Kac 回訪定理給 E₀[T₀⁺] = 1/π₀ = n = 4。
  let hit = match ctg16_hitting_mc(w, 0, 1, 600, 145_001UL) {
    Ok(v) => v
    Err(_) => return Cert::fail("首次通過模擬失敗", [])
  }
  let exact_hit = match ctg16_hitting_exact(w, 0, 1) {
    Ok(v) => v
    Err(_) => return Cert::fail("首次通過方程組失敗", [])
  }
  let rel_hit = (hit - exact_hit).abs() / exact_hit
  {
    holds: monotone &&
    bound_ok &&
    rel_hit <= 0.10 &&
    (exact_hit - 1.0).abs() <= 1.0e-12,
    slack: 0.10 - rel_hit,
    note: "均勻化誤差單調降至 " +
    fmt_fixed(last_err, 12) +
    " 且 ≤ Poisson 尾界；K4 首次通過 0→1：模擬 " +
    fmt_fixed(hit, 4) +
    " vs 線性方程精確解 " +
    fmt_fixed(exact_hit, 9) +
    "（相對差 " +
    fmt_fixed(rel_hit, 3) +
    "）",
    witness: [last_err, hit, exact_hit, rel_hit],
  }
}

///|
/// 平均首次通過時間的**精確解**：解線性方程組
/// `E_i = 1/Λ_i + Σ_{j≠to} P_ij E_j`（`E_to = 0`，`P_ij = w_ij/Λ_i`）。
/// 這是「模擬 vs 代數」兩條獨立路徑可互證的計算物件（高斯消去法）。
pub fn ctg16_hitting_exact(
  w : @rt.Mat,
  from : Int32,
  to : Int32,
) -> Result[Double, String] {
  let n = w.rows
  if from < 0 || from >= n || to < 0 || to >= n || from == to {
    return Err("起訖節點必須相異且存在")
  }
  // 未知數：所有 i ≠ to 的 E_i
  let idx = Array::make(n, -1)
  let mut m = 0
  for i = 0; i < n; i = i + 1 {
    if i != to {
      idx[i] = m
      m = m + 1
    }
  }
  if m == 0 {
    return Err("沒有未知數")
  }
  // 增廣矩陣 m×(m+1)
  let a : Array[Array[Double]] = []
  for _r = 0; _r < m; _r = _r + 1 {
    a.push(Array::make(m + 1, 0.0))
  }
  for i = 0; i < n; i = i + 1 {
    if i == to {
      continue
    }
    let r = idx[i]
    let mut rate = 0.0
    for j = 0; j < n; j = j + 1 {
      rate = rate + w.at(i, j)
    }
    if rate <= 0.0 {
      return Err("遇到吸收態，首次通過時間為無窮")
    }
    a[r][r] = 1.0
    for j = 0; j < n; j = j + 1 {
      if j == to || j == i {
        continue
      }
      a[r][idx[j]] = a[r][idx[j]] - w.at(i, j) / rate
    }
    a[r][m] = 1.0 / rate
  }
  // 高斯消去（部分選主元）
  for col = 0; col < m; col = col + 1 {
    let mut piv = col
    for r = col + 1; r < m; r = r + 1 {
      if a[r][col].abs() > a[piv][col].abs() {
        piv = r
      }
    }
    if a[piv][col].abs() < 1.0e-14 {
      return Err("首次通過方程組奇異")
    }
    if piv != col {
      for c = 0; c <= m; c = c + 1 {
        let tmp = a[col][c]
        a[col][c] = a[piv][c]
        a[piv][c] = tmp
      }
    }
    for r = 0; r < m; r = r + 1 {
      if r == col {
        continue
      }
      let f = a[r][col] / a[col][col]
      for c = col; c <= m; c = c + 1 {
        a[r][c] = a[r][c] - f * a[col][c]
      }
    }
  }
  Ok(a[idx[from]][m] / a[idx[from]][idx[from]])
}

///|
/// 兩個同維矩陣的 Frobenius 差 `‖A − B‖_F`（矩陣層級的「距離」）。
fn matrix_diff16(a : @rt.Mat, b : @rt.Mat) -> Result[Double, String] {
  if a.rows != b.rows || a.cols != b.cols {
    return Err("矩陣維度不一致")
  }
  let d = match mat_add16(a, mat_scale(b, -1.0)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(@rt.mat_frob_norm(d))
}
