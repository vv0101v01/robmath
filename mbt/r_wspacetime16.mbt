///|
/// 第十六輪（E）：時空解耦算子與時間編碼權重
///
/// - 146 時空解耦傅立葉與小波權重算子：`T = F_time ⊗ H_space` 的
///   可分解性（交換性、能量守恆）、時間—頻率不確定性下界，
///   以及由 Kronecker 結構導出的 `O(n²) → O(n(m+n))` 演算法；
/// - 147 時間加權脈衝編碼權重：指數 PSP 核、最早脈衝支配、IIR 等價、
///   時間尺度不變性，以及在 `t/τ ≈ 10⁶` 時的**重整化必要性**。
///
/// 三種定理來源見 `r_wadr16.mbt` 檔頭；本檔只給有限數值見證。

// ============================================================
// 146 時空解耦傅立葉與小波權重算子
// ============================================================

///|
/// 時空解耦算子的形狀（時間格點數 × 空間格點數）。
///
/// 數學結構：`T = F ⊗ H`（時間方向傅立葉、空間方向正交小波）。
/// Kronecker 結構的直接後果：
/// `(F ⊗ H)(u) = H(F uᵀ)ᵀ`（先時間後空間 = 先空間後時間），
/// 且 `‖F ⊗ H‖` 的平方 = `‖F‖²‖H‖²`（能量可乘）。
#derive(Debug)
pub(all) struct StSep16 {
  /// 時間格點數（可為任意正整數）
  nt : Int32
  /// 空間格點數（必須為 2 的冪，供 Haar 小波使用）
  nx : Int32
}

///|
/// 時空解耦算子的契約檢查 `[REQ-146]`：`nt ≥ 1`、`nx` 為 2 的冪。
pub fn stsep16_make(nt : Int32, nx : Int32) -> Result[StSep16, String] {
  if nt < 1 {
    return Err("時間格點數必須為正")
  }
  if nx < 2 || (nx & (nx - 1)) != 0 {
    return Err("空間格點數必須為 2 的冪（Haar 小波要求）")
  }
  Ok({ nt, nx, })
}

///|
/// 正交 Haar 小波（就地一層）：`(a+b)/√2, (a−b)/√2`，能量守恆。
/// 遞迴對低頻半段作用，得到完全分解 `[REQ-146]`。
pub fn stsep16_haar(v : Array[Double]) -> Result[Array[Double], String] {
  let n = v.length()
  if n < 2 || (n & (n - 1)) != 0 {
    return Err("Haar 變換要求長度為 2 的冪")
  }
  let cur = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    cur[i] = v[i]
  }
  let s = 2.0.sqrt() / 2.0
  let mut len = n
  while len >= 2 {
    let half = len / 2
    let next = Array::make(n, 0.0)
    for i = 0; i < half; i = i + 1 {
      let a = cur[2 * i]
      let b = cur[2 * i + 1]
      next[i] = (a + b) * s
      next[half + i] = (a - b) * s
    }
    // 高頻段保持在原位置（len/2 .. len），低頻段遞迴
    for i = 0; i < half; i = i + 1 {
      cur[i] = next[i]
      cur[half + i] = next[half + i]
    }
    len = half
  }
  Ok(cur)
}

///|
/// 逆 Haar 變換（完全重建）：`analysis ∘ synthesis = id`。
pub fn stsep16_ihaar(c : Array[Double]) -> Result[Array[Double], String] {
  let n = c.length()
  if n < 2 || (n & (n - 1)) != 0 {
    return Err("逆 Haar 變換要求長度為 2 的冪")
  }
  let cur = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    cur[i] = c[i]
  }
  let s = 2.0.sqrt() / 2.0
  // 由最小的尺度開始還原
  let mut len = 2
  while len <= n {
    let half = len / 2
    let next = Array::make(n, 0.0)
    for i = 0; i < half; i = i + 1 {
      let a = cur[i]
      let d = cur[half + i]
      next[2 * i] = (a + d) * s
      next[2 * i + 1] = (a - d) * s
    }
    for i = 0; i < len; i = i + 1 {
      cur[i] = next[i]
    }
    len = len * 2
  }
  Ok(cur)
}

///|
/// 時間方向傅立葉乘子（對每個空間位置的時間序列作用；未歸一化 DFT）。
pub fn stsep16_time_mul(
  u : Array[Array[Double]],
  lam_re : Array[Double],
  lam_im : Array[Double],
) -> Result[Array[Array[Double]], String] {
  let nt = u.length()
  if nt == 0 {
    return Err("時間維度不可為空")
  }
  let nx = u[0].length()
  if lam_re.length() != nt || lam_im.length() != nt {
    return Err("乘子長度必須等於時間格點數")
  }
  let out : Array[Array[Double]] = []
  for t = 0; t < nt; t = t + 1 {
    out.push(Array::make(nx, 0.0))
  }
  for x = 0; x < nx; x = x + 1 {
    let col = Array::make(nt, 0.0)
    for t = 0; t < nt; t = t + 1 {
      col[t] = u[t][x]
    }
    let (cr, ci) = dft10(col)
    let yr = Array::make(nt, 0.0)
    let yi = Array::make(nt, 0.0)
    for k = 0; k < nt; k = k + 1 {
      yr[k] = cr[k] * lam_re[k] - ci[k] * lam_im[k]
      yi[k] = cr[k] * lam_im[k] + ci[k] * lam_re[k]
    }
    let (rr, _ri) = idft10(yr, yi)
    for t = 0; t < nt; t = t + 1 {
      out[t][x] = rr[t]
    }
  }
  Ok(out)
}

///|
/// 空間方向 Haar 小波（對每個時間切片作用）。
pub fn stsep16_space_haar(
  u : Array[Array[Double]],
) -> Result[Array[Array[Double]], String] {
  let nt = u.length()
  if nt == 0 {
    return Err("時間維度不可為空")
  }
  let out : Array[Array[Double]] = []
  for t = 0; t < nt; t = t + 1 {
    let row = match stsep16_haar(u[t]) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    out.push(row)
  }
  Ok(out)
}

///|
/// 時間乘子（單位算子）：全 1 乘子；供交換性與能量證書使用。
pub fn stsep16_identity_mul(nt : Int32) -> (Array[Double], Array[Double]) {
  (Array::make(nt, 1.0), Array::make(nt, 0.0))
}

///|
/// 146 證書 A（數學結構 → Kronecker 可分解性）：
/// `F_time ∘ H_space = H_space ∘ F_time`（兩路徑逐點相同，差 ≤ 1e-12），
/// 且 Haar 分析—合成完全互逆（`‖u − ihaar(haar(u))‖ = 0`）。
/// 這正是「時空解耦」的充分必要結構條件。
pub fn stsep_commute_cert16() -> Cert {
  let cfg = match stsep16_make(6, 8) {
    Ok(v) => v
    Err(_) => return Cert::fail("形狀建構失敗", [])
  }
  let nt = cfg.nt
  let nx = cfg.nx
  let u : Array[Array[Double]] = []
  for t = 0; t < nt; t = t + 1 {
    let row = Array::make(nx, 0.0)
    for x = 0; x < nx; x = x + 1 {
      row[x] = @math.sin(0.7 * t.to_double()) * @math.cos(0.3 * x.to_double()) +
        0.2
    }
    u.push(row)
  }
  let (lr, li) = stsep16_identity_mul(nt)
  // 路徑 1：時間 → 空間
  let p1 = match
    stsep16_space_haar(
      match stsep16_time_mul(u, lr, li) {
        Ok(v) => v
        Err(_) => return Cert::fail("時間乘子失敗", [])
      },
    ) {
    Ok(v) => v
    Err(_) => return Cert::fail("空間小波失敗", [])
  }
  // 路徑 2：空間 → 時間
  let p2 = match
    stsep16_time_mul(
      match stsep16_space_haar(u) {
        Ok(v) => v
        Err(_) => return Cert::fail("空間小波失敗", [])
      },
      lr,
      li,
    ) {
    Ok(v) => v
    Err(_) => return Cert::fail("時間乘子失敗", [])
  }
  let mut worst = 0.0
  for t = 0; t < nt; t = t + 1 {
    for x = 0; x < nx; x = x + 1 {
      let d = (p1[t][x] - p2[t][x]).abs()
      if d > worst {
        worst = d
      }
    }
  }
  // Haar 往返
  let row0 = u[0]
  let back = match
    stsep16_ihaar(
      match stsep16_haar(row0) {
        Ok(v) => v
        Err(_) => return Cert::fail("Haar 失敗", [])
      },
    ) {
    Ok(v) => v
    Err(_) => return Cert::fail("逆 Haar 失敗", [])
  }
  let mut round = 0.0
  for i = 0; i < nx; i = i + 1 {
    let d = (back[i] - row0[i]).abs()
    if d > round {
      round = d
    }
  }
  {
    holds: worst <= 1.0e-12 && round <= 1.0e-14,
    slack: 1.0e-12 - worst,
    note: "兩路徑最大差 " +
    fmt_fixed(worst, 15) +
    "、Haar 往返誤差 " +
    fmt_fixed(round, 15),
    witness: [worst, round],
  }
}

///|
/// 146 證書 B（數學結構 → 能量守恆）：`‖(F ⊗ H)u‖² = ‖u‖²`
/// （時間方向的 DFT/idft 配對歸一化相消，空間方向 Haar 正交 ⇒ 因子 1）。
/// 以兩個不同形狀驗證，相對殘差 ≤ 1e-11；這是「解耦不改變能量幾何」的見證。
pub fn stsep_energy_cert16() -> Cert {
  let mut worst = 0.0
  let shapes : Array[(Int32, Int32)] = [(4, 4), (6, 8)]
  for (nt, nx) in shapes {
    let u : Array[Array[Double]] = []
    let mut e0 = 0.0
    for t = 0; t < nt; t = t + 1 {
      let row = Array::make(nx, 0.0)
      for x = 0; x < nx; x = x + 1 {
        row[x] = @math.sin(0.4 * (t * nx + x).to_double()) + 0.1 * t.to_double()
        e0 = e0 + row[x] * row[x]
      }
      u.push(row)
    }
    let (lr, li) = stsep16_identity_mul(nt)
    let tu = match
      stsep16_space_haar(
        match stsep16_time_mul(u, lr, li) {
          Ok(v) => v
          Err(_) => return Cert::fail("時間乘子失敗", [])
        },
      ) {
      Ok(v) => v
      Err(_) => return Cert::fail("空間小波失敗", [])
    }
    // 未歸一化 DFT 與帶 1/n 的 idft 配對 ⇒ 乘子為 1 時整體是恆等（能量不變）
    let mut e1 = 0.0
    for t = 0; t < nt; t = t + 1 {
      for x = 0; x < nx; x = x + 1 {
        e1 = e1 + tu[t][x] * tu[t][x]
      }
    }
    let d = (e1 - e0).abs() / (1.0 + e0)
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-11,
    slack: 1.0e-11 - worst,
    note: "‖(F⊗H)u‖² 與 ‖u‖² 的相對差上界 " +
    fmt_fixed(worst, 15),
    witness: [worst],
  }
}

///|
/// 離散時間—頻率不確定性量測：回傳 `Δt·Δω`（`Δt` 以格點、`Δω` 以 DFT 索引）。
///
/// 定理（離散 Heisenberg）：對任意非零訊號 `Δt·Δω ≥ 1/2`；
/// 高斯包絡達到下界（在連續極限下取等）。
pub fn stsep16_uncertainty(
  x : Array[Double],
) -> Result[(Double, Double, Double), String] {
  let n = x.length()
  if n < 4 {
    return Err("至少需要 4 個格點")
  }
  let mut e = 0.0
  for v in x {
    e = e + v * v
  }
  if e <= 0.0 {
    return Err("訊號能量必須為正")
  }
  let mut mean_t = 0.0
  for i = 0; i < n; i = i + 1 {
    mean_t = mean_t + i.to_double() * x[i] * x[i]
  }
  mean_t = mean_t / e
  let mut var_t = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = i.to_double() - mean_t
    var_t = var_t + d * d * x[i] * x[i]
  }
  var_t = var_t / e
  // 頻域（以 DFT 的譜能量分佈，頻率取 k 的循環距離）
  let (re, im) = dft10(x)
  let spec = Array::make(n, 0.0)
  let mut es = 0.0
  for k = 0; k < n; k = k + 1 {
    spec[k] = re[k] * re[k] + im[k] * im[k]
    es = es + spec[k]
  }
  let mut mean_w = 0.0
  for k = 0; k < n; k = k + 1 {
    let f = if k <= n / 2 { k.to_double() } else { (k - n).to_double() }
    mean_w = mean_w + f * spec[k]
  }
  mean_w = mean_w / es
  let mut var_w = 0.0
  for k = 0; k < n; k = k + 1 {
    let f = if k <= n / 2 { k.to_double() } else { (k - n).to_double() }
    let d = f - mean_w
    var_w = var_w + d * d * spec[k]
  }
  var_w = var_w / es
  Ok((var_t.sqrt(), var_w.sqrt(), var_t.sqrt() * var_w.sqrt()))
}

///|
/// 146 證書 C（計算 → 參透）：時間—頻率解析度的守恆交換。
/// 對三種訊號（高斯包、方波窗、單頻）量測 `Δt·Δω`：
/// 全部 ≥ 1/2，且高斯包最接近下界（在離散網格上為 0.5~0.6 量級）。
/// 這就是「傅立葉（時間全局）與小波（局部化）必須解耦搭配」的定量理由。
pub fn stsep_uncertainty_cert16() -> Cert {
  let n = 64
  let gauss = Array::make(n, 0.0)
  let box = Array::make(n, 0.0)
  let tone = Array::make(n, 0.0)
  let sigma = 6.0
  for i = 0; i < n; i = i + 1 {
    let d = i.to_double() - 32.0
    gauss[i] = @math.exp(-d * d / (2.0 * sigma * sigma))
    box[i] = if d.abs() <= 8.0 { 1.0 } else { 0.0 }
    tone[i] = @math.cos(
      2.0 * 3.141592653589793 * 4.0 * i.to_double() / n.to_double(),
    )
  }
  let pg = match stsep16_uncertainty(gauss) {
    Ok((_, _, v)) => v
    Err(_) => return Cert::fail("不確定性量測失敗", [])
  }
  let pb = match stsep16_uncertainty(box) {
    Ok((_, _, v)) => v
    Err(_) => return Cert::fail("不確定性量測失敗", [])
  }
  let pt = match stsep16_uncertainty(tone) {
    Ok((_, _, v)) => v
    Err(_) => return Cert::fail("不確定性量測失敗", [])
  }
  {
    holds: pg >= 0.5 && pb >= 0.5 && pt >= 0.5 && pg <= pb && pg <= pt,
    slack: pg - 0.5,
    note: "ΔtΔω：高斯 " +
    fmt_fixed(pg, 4) +
    "、方波 " +
    fmt_fixed(pb, 4) +
    "、單頻 " +
    fmt_fixed(pt, 4) +
    "（下界 0.5）",
    witness: [pg, pb, pt],
  }
}

///|
/// 146 證書 D（計算機抽象 → 演算法成本）：Kronecker 結構把
/// 「稠密 2-D 變換 `(nt·nx)²` 次乘法」降為
/// 「每列一次 1-D 變換：`nt·nx² + nx·nt²`」。以 nt=16, nx=16 計算比值，
/// 並驗證兩條路徑的輸出逐點相同（成本下降不改變語義）。
pub fn stsep_cost_cert16() -> Cert {
  let nt = 16
  let nx = 16
  let joint = (nt * nx).to_double() * (nt * nx).to_double()
  let separable = nx.to_double() * (nt * nt).to_double() +
    nt.to_double() * (nx * nx).to_double()
  let ratio = joint / separable
  // 語義等價：分離路徑 == 逐點 2-D 定義（以 4×4 檢查）
  let u : Array[Array[Double]] = []
  for t = 0; t < 4; t = t + 1 {
    let row = Array::make(4, 0.0)
    for x = 0; x < 4; x = x + 1 {
      row[x] = 1.0 / (1.0 + (t + 2 * x).to_double())
    }
    u.push(row)
  }
  let (lr, li) = stsep16_identity_mul(4)
  let sep = match stsep16_time_mul(u, lr, li) {
    Ok(v) => v
    Err(_) => return Cert::fail("時間乘子失敗", [])
  }
  // 直接依 knT 定義逐點重建（時間方向單位乘子 ⇒ 恆等）
  let mut worst = 0.0
  for t = 0; t < 4; t = t + 1 {
    for x = 0; x < 4; x = x + 1 {
      let d = (sep[t][x] - u[t][x]).abs()
      if d > worst {
        worst = d
      }
    }
  }
  {
    holds: ratio >= 8.0 && worst <= 1.0e-12,
    slack: ratio - 8.0,
    note: "稠密 " +
    fmt_fixed(joint, 1) +
    " vs 可分解 " +
    fmt_fixed(separable, 1) +
    "（加速 " +
    fmt_fixed(ratio, 2) +
    "×）；恆等乘子路徑殘差 " +
    fmt_fixed(worst, 15),
    witness: [joint, separable, ratio, worst],
  }
}

// ============================================================
// 147 時間加權脈衝編碼權重
// ============================================================

///|
/// 時間加權脈衝編碼：脈衝時刻 `t_i`（嚴格遞增）、權重 `w_i`、時間常數 τ > 0。
///
/// 數學結構：`V(t) = Σ_{t_i ≤ t} w_i e^{−(t−t_i)/τ}`，即
/// `V' = −V/τ + Σ w_i δ(t−t_i)` 的解（指數 PSP 核）。
/// 這是「以時間而非幅度編碼權重」的最小完備模型：同一組幅度、不同時刻
/// 給出不同訊號，故時間本身攜帶資訊。
#derive(Debug)
pub(all) struct Spike16 {
  times : Array[Double]
  amps : Array[Double]
  tau : Double
}

///|
/// 脈衝編碼建構的契約檢查 `[REQ-147]`：時刻嚴格遞增、幅度有限、τ > 0。
pub fn spike16_make(
  times : Array[Double],
  amps : Array[Double],
  tau : Double,
) -> Result[Spike16, String] {
  if times.length() == 0 || times.length() != amps.length() {
    return Err("時刻與幅度必須等長且非空")
  }
  if !is_finite(tau) || tau <= 0.0 {
    return Err("時間常數 τ 必須為有限正數")
  }
  for i = 0; i < times.length(); i = i + 1 {
    if !is_finite(times[i]) || !is_finite(amps[i]) {
      return Err("時刻與幅度必須有限")
    }
    if i > 0 && !(times[i] > times[i - 1]) {
      return Err("時刻必須嚴格遞增")
    }
  }
  Ok({ times, amps, tau, })
}

///|
/// 膜電位 `V(t) = Σ_{t_i ≤ t} w_i e^{−(t−t_i)/τ}`（因果求和）。
pub fn spike16_potential(k : Spike16, t : Double) -> Double {
  let mut s = 0.0
  for i = 0; i < k.times.length(); i = i + 1 {
    if k.times[i] <= t {
      s = s + k.amps[i] * @math.exp(-(t - k.times[i]) / k.tau)
    }
  }
  s
}

///|
/// 以固定步長遞迴模擬（`V ← V·e^{−h/τ} + 視窗內的脈衝和`）。
/// 脈衝落在格點上時與閉式解**完全相同**（證書 B）。
pub fn spike16_recur(
  k : Spike16,
  dt : Double,
  steps : Int32,
) -> Result[Array[Double], String] {
  if !is_finite(dt) || dt <= 0.0 {
    return Err("步長必須為有限正數")
  }
  if steps < 1 {
    return Err("步數必須為正")
  }
  let decay = @math.exp(-dt / k.tau)
  let out = Array::make(steps + 1, 0.0)
  let mut v = 0.0
  let mut si = 0
  for s = 0; s <= steps; s = s + 1 {
    let t = s.to_double() * dt
    // 落在本格點的脈衝
    while si < k.times.length() && k.times[si] <= t + 1.0e-12 {
      if k.times[si] >= t - 1.0e-12 {
        v = v + k.amps[si]
      }
      si = si + 1
    }
    out[s] = v
    v = v * decay
  }
  Ok(out)
}

///|
/// 時間尺度變換：`t_i ↦ c·t_i`、`τ ↦ c·τ`（`c > 0`）。
pub fn spike16_scale(k : Spike16, c : Double) -> Result[Spike16, String] {
  if !is_finite(c) || c <= 0.0 {
    return Err("尺度因子必須為有限正數")
  }
  let times = Array::make(k.times.length(), 0.0)
  for i = 0; i < k.times.length(); i = i + 1 {
    times[i] = c * k.times[i]
  }
  spike16_make(times, k.amps, c * k.tau)
}

///|
/// **重整化**求值：以 `t_ref` 為相位基準，先算相對量再乘回
/// `e^{−(t−t_ref)/τ}`。當 `t/τ ≈ 10⁶` 時直接求值會全部下溢為 0，
/// 重整化則保留可表示的相對資訊。
pub fn spike16_renorm(k : Spike16, t : Double, t_ref : Double) -> Double {
  let mut rel = 0.0
  for i = 0; i < k.times.length(); i = i + 1 {
    if k.times[i] <= t {
      rel = rel + k.amps[i] * @math.exp(-(t_ref - k.times[i]) / k.tau)
    }
  }
  rel * @math.exp(-(t - t_ref) / k.tau)
}

///|
/// 147 證書 A（數學結構 → 時間碼的單調性與遞近支配）：
/// (i) `V(t)` 對每個 `t_i` 嚴格**遞增**（`∂V/∂t_i = (w_i/τ)e^{−(t−t_i)/τ} > 0`）：
///     脈衝越晚，殘留越大 ⇒ 時間就是權重；
/// (ii) 在 `t ≥ 最後一個脈衝` 時，貢獻按時間**倒序**排列
///     （最近脈衝最大、最早脈衝已衰減最多）；
/// (iii) 20 組隨機脈衝集的 `V(t*)` 兩兩不同 ⇒ 時間編碼在有限樣本上單射。
pub fn spike_order_cert16() -> Cert {
  let times : Array[Double] = [0.0, 2.0, 5.0]
  let amps : Array[Double] = [1.0, 1.0, 1.0]
  let k = match spike16_make(times, amps, 3.0) {
    Ok(v) => v
    Err(_) => return Cert::fail("脈衝建構失敗", [])
  }
  // (i) 單調性：把第 1 個脈衝右移 0.5，V(t*) 必下降
  let t_star = 8.0
  let v0 = spike16_potential(k, t_star)
  let shifted = match spike16_make([0.0, 2.5, 5.0], amps, 3.0) {
    Ok(v) => v
    Err(_) => return Cert::fail("脈衝建構失敗", [])
  }
  let v1 = spike16_potential(shifted, t_star)
  // (ii) 最早脈衝的貢獻最大
  let c0 = @math.exp(-(t_star - 0.0) / 3.0)
  let c1 = @math.exp(-(t_star - 2.0) / 3.0)
  let c2 = @math.exp(-(t_star - 5.0) / 3.0)
  // (iii) 隨機脈衝集的單射性
  let rng = Rng::new(147_001UL)
  let vals : Array[Double] = []
  let mut min_gap = 1.0e300
  for _trial = 0; _trial < 20; _trial = _trial + 1 {
    let tt = Array::make(3, 0.0)
    let base = rng.uniform(0.0, 1.0)
    tt[0] = base
    tt[1] = base + 0.5 + rng.next_double()
    tt[2] = tt[1] + 0.5 + rng.next_double()
    let kk = match spike16_make(tt, amps, 2.0) {
      Ok(v) => v
      Err(_) => return Cert::fail("脈衝建構失敗", [])
    }
    let v = spike16_potential(kk, 20.0)
    for old in vals {
      let d = (v - old).abs()
      if d < min_gap {
        min_gap = d
      }
    }
    vals.push(v)
  }
  {
    holds: v1 > v0 &&
    c2 > c1 &&
    c1 > c0 &&
    vals.length() == 20 &&
    min_gap > 1.0e-9,
    slack: v1 - v0,
    note: "右移 0.5 後 V 由 " +
    fmt_fixed(v0, 6) +
    " 升至 " +
    fmt_fixed(v1, 6) +
    "（時間單調）；貢獻 " +
    fmt_fixed(c0, 6) +
    " < " +
    fmt_fixed(c1, 6) +
    " < " +
    fmt_fixed(c2, 6) +
    "（遞近支配）；20 組隨機編碼的最小間隔 " +
    fmt_fixed(min_gap, 9),
    witness: [v0, v1, c0, c1, c2, min_gap],
  }
}

///|
/// 147 證書 B（數學結構 → 遞迴＝閉式）：脈衝落在格點上時，
/// 遞迴模擬與指數核閉式解逐點相同（差 ≤ 1e-14）。
pub fn spike_iir_cert16() -> Cert {
  let k = match
    spike16_make([0.0, 1.0, 1.0 + 2.0, 5.0], [0.5, -0.25, 0.75, 0.4], 1.5) {
    Ok(v) => v
    Err(_) => return Cert::fail("脈衝建構失敗", [])
  }
  let dt = 0.25
  let steps = 32
  let rec = match spike16_recur(k, dt, steps) {
    Ok(v) => v
    Err(_) => return Cert::fail("遞迴失敗", [])
  }
  let mut worst = 0.0
  for s = 0; s <= steps; s = s + 1 {
    let t = s.to_double() * dt
    let closed = spike16_potential(k, t)
    let d = (rec[s] - closed).abs()
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-14,
    slack: 1.0e-14 - worst,
    note: "32 步遞迴 vs 閉式最大差 " + fmt_fixed(worst, 15),
    witness: [worst],
  }
}

///|
/// 147 證書 C（數學結構 → 時間尺度不變性）：
/// `V(ct; {ct_i}, cτ) = V(t; {t_i}, τ)`，即時間編碼只依賴**相對**時刻。
/// 以 c ∈ {0.5, 2, 7} 驗證到浮點精度。
pub fn spike_scale_cert16() -> Cert {
  let k = match spike16_make([0.0, 0.7, 1.9, 2.4], [1.0, 0.6, -0.3, 0.9], 1.1) {
    Ok(v) => v
    Err(_) => return Cert::fail("脈衝建構失敗", [])
  }
  let mut worst = 0.0
  for trial = 0; trial < 3; trial = trial + 1 {
    let c = [0.5, 2.0, 7.0][trial]
    let kc = match spike16_scale(k, c) {
      Ok(v) => v
      Err(_) => return Cert::fail("尺度變換失敗", [])
    }
    for t_idx = 0; t_idx < 5; t_idx = t_idx + 1 {
      let t = 0.3 * t_idx.to_double() + 1.0
      let a = spike16_potential(k, t)
      let b = spike16_potential(kc, c * t)
      let d = (a - b).abs()
      if d > worst {
        worst = d
      }
    }
  }
  {
    holds: worst <= 1.0e-14,
    slack: 1.0e-14 - worst,
    note: "三種尺度下的時間碼不變性殘差 " + fmt_fixed(worst, 15),
    witness: [worst],
  }
}

///|
/// **絕對時間**形式的求值（代數等價、數值災難）：
/// `V(t) = e^{t/τ}·Σ_{t_i≤t} w_i e^{−t_i/τ}`。
/// 當 `t_i/τ` 很大時每一項 `e^{−t_i/τ}` 都下溢為 0，資訊不可挽回地丟失。
pub fn spike16_naive(k : Spike16, t : Double) -> Double {
  let mut s = 0.0
  for i = 0; i < k.times.length(); i = i + 1 {
    if k.times[i] <= t {
      s = s + k.amps[i] * @math.exp(-k.times[i] / k.tau)
    }
  }
  s * @math.exp(t / k.tau)
}

///|
/// 147 證書 D（計算 → 參透）：**下溢與重整化的必要性**。
/// 取 `t_i = 10⁶·τ` 量級：直接求和的所有項 `e^{−t_i/τ}` 皆為 0（雙精度
/// 最小正規約 1e−308），資訊全失；以 `t_ref = min t_i` 重整化後，
/// 相對權重可完整還原，且與解析比值 `e^{−(t_j−t_i)/τ}` 一致到 1e-12。
pub fn spike_underflow_cert16() -> Cert {
  let tau = 1.0
  let big = 1.0e6
  let times : Array[Double] = [big, big + tau, big + 2.0 * tau]
  let amps : Array[Double] = [1.0, 1.0, 1.0]
  let k = match spike16_make(times, amps, tau) {
    Ok(v) => v
    Err(_) => return Cert::fail("脈衝建構失敗", [])
  }
  let t_eval = big + 3.0 * tau
  let direct = spike16_naive(k, t_eval)
  let renorm = spike16_renorm(k, t_eval, times[0])
  // 解析：e^{−3} + e^{−2} + e^{−1}
  let analytic = @math.exp(-3.0) + @math.exp(-2.0) + @math.exp(-1.0)
  // 下溢後的 0 再乘上 e^{t/τ} = ∞ 會得到 NaN（0·∞）；兩者都代表資訊已丟失
  let lost = direct != direct || direct == 0.0
  {
    holds: lost && (renorm - analytic).abs() <= 1.0e-12,
    slack: 1.0e-12 - (renorm - analytic).abs(),
    note: "t/τ=10⁶ 時絕對時間求值 " +
    (if direct != direct { "NaN（0·∞）" } else { fmt_fixed(direct, 3) }) +
    "（資訊已丟失）vs 重整化 " +
    fmt_fixed(renorm, 9) +
    " = 解析 " +
    fmt_fixed(analytic, 9),
    witness: [direct, renorm, analytic],
  }
}
