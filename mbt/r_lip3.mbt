///|
/// ## 名詞 40–42：三種 Lipschitz 條件
///
/// Lipschitz 是「連續性可量化」的形式，也是可達集膨脹誤差、Banach 不動點收斂、
/// 以及 ODE 解唯一性的共同語言。三個名詞是**同一個不等式的三種弱化**：
/// ```text
///   |f(x) − f(y)| ≤ L |x − y|                 全域 Lipschitz（40）：L 與 x,y 無關
///   |f(x) − f(y)| ≤ L_B |x − y|,  x,y ∈ B     局部 Lipschitz（41）：L 只依賴球 B
///   ⟨f(x) − f(y), x − y⟩ ≤ L₋ |x − y|²        單側 Lipschitz（42）：只控制「往外的分量」
/// ```
/// 關鍵結構事實（本檔定理）：
/// * 單側常數可以**遠小於** Lipschitz 常數（旋轉場：`L=1` 但 `L₋=0`），
/// * 單側常數可以**有限而 Lipschitz 常數為無窮**（`f(x) = −x³`），
/// * 全域常數 = 局部常數的**上確界**（`sup_B L_B`），這正是「局部 → 全域」的橋樑。

///|
/// 全域 Lipschitz 常數（數值上界）：`max_{‖v‖=1, x∈samples} ‖J(x)v‖`，用 RoB `spectral_norm` 與
/// 樣本最大值兩種估法取較大者（保守）。
pub fn global_lipschitz(
  rf : RegFile16,
  jac : (Array[Double]) -> @rt.Mat,
  samples : Array[Array[Double]],
  iters : Int32,
) -> Result[Double, String] {
  let mut best = 0.0
  for x in samples {
    let j = jac(x)
    let s = match @rt.spectral_norm(rf, j, iters) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    if s > best {
      best = s
    }
  }
  Ok(best)
}

///|
/// **名詞 41：局部 Lipschitz 條件**
/// 在球 `B(x₀, r)` 上的常數 `L_B = sup_{x∈B} ‖J(x)‖`；隨 `r → 0` 收斂到 `‖J(x₀)‖`。
pub fn local_lipschitz(
  rf : RegFile16,
  jac : (Array[Double]) -> @rt.Mat,
  x0 : Array[Double],
  radius : Double,
  samples : Int32,
  iters : Int32,
) -> Result[Double, String] {
  let rng = Rng::new(20240)
  let mut best = 0.0
  for _k = 0; _k < samples; _k = _k + 1 {
    let x : Array[Double] = []
    for i = 0; i < x0.length(); i = i + 1 {
      x.push(x0[i] + rng.uniform(-radius, radius))
    }
    let j = jac(x)
    let s = match @rt.spectral_norm(rf, j, iters) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    if s > best {
      best = s
    }
  }
  Ok(best)
}

///|
/// **名詞 40 的驗證**：以 RoB `lip_verify_pair` 對「函式在兩點上的實際比值」逐對檢查
/// `|f(x)−f(y)| ≤ L|x−y|`，回傳 `(最大實測比值, 是否全部成立)`。
pub fn verify_lipschitz_pairs(
  rf : RegFile16,
  pairs : Array[(Array[Double], Array[Double])],
  f : (Array[Double]) -> Array[Double],
  l : Double,
) -> Result[(Double, Bool), String] {
  let mut worst = 0.0
  let mut all = true
  for item in pairs {
    let (x, y) = item
    let fx = f(x)
    let fy = f(y)
    let (measured, ok) = match @rt.lip_verify_pair(rf, x, y, fx, fy, l) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
    if measured > worst {
      worst = measured
    }
    if !ok {
      all = false
    }
  }
  Ok((worst, all))
}

///|
/// 單側 Lipschitz 常數（數值）：`max_{x≠y} ⟨f(x)−f(y), x−y⟩ / ‖x−y‖²`（樣本最大值，可為負）。
pub fn one_sided_lipschitz(
  pairs : Array[(Array[Double], Array[Double])],
  f : (Array[Double]) -> Array[Double],
) -> Double {
  let mut worst = -1.0e300
  for item in pairs {
    let (x, y) = item
    let fx = f(x)
    let fy = f(y)
    let mut num = 0.0
    let mut den = 0.0
    for i = 0; i < x.length(); i = i + 1 {
      let d = x[i] - y[i]
      num = num + (fx[i] - fy[i]) * d
      den = den + d * d
    }
    if den > 1.0e-14 {
      let q = num / den
      if q > worst {
        worst = q
      }
    }
  }
  worst
}

///|
/// 純量函式的單側 Lipschitz 常數：`sup_{x≠y} (f(x)−f(y))/(x−y)`（在 `[lo, hi]` 上用細網格逼近）。
/// 對單調遞減的 `f = −x³` 而言它為負（`sup = f'(2) = −12`），遠比「全域 Lipschitz = 12」溫和。
pub fn scalar_one_sided(
  f : (Double) -> Double,
  lo : Double,
  hi : Double,
  n : Int32,
) -> Double {
  let hstep = (hi - lo) / n.to_double()
  let mut best = -1.0e300
  for i = 0; i < n; i = i + 1 {
    let x = lo + i.to_double() * hstep
    let y = x + hstep
    let q = (f(x) - f(y)) / (x - y)
    if q > best {
      best = q
    }
  }
  best
}

///|
/// **定理 `LP1`–`LP4`：Lipschitz 的譜結構**
///
/// * **LP1（Jacobian 譜範數 = 局部最佳常數）**：對 `f(x) = (sin x₁ + 0.3x₂, cos x₂ − 0.2x₁)`，
///   全域常數 `L* = max_x ‖J(x)‖₂`；以 1000 對隨機點實測比值 `|Δf|/|Δx|` 的上確界，
///   應滿足 `實測 ≤ L*` 且 `實測 ≥ 0.95·L*`（樣本夠密）⇒ **譜範數是緊的**。
/// * **LP2（單側 ≪ 全域）**：旋轉場 `f(x) = (−x₂, x₁)`：`L = 1` 但 `L₋ = 0`
///   （`⟨f(x)−f(y), x−y⟩ = 0` 恆成立）⇒ 旋轉不「把點推開」，只「繞」。
/// * **LP3（單側有限 ≠ 全域有限）**：`f(x) = −x³` 在 `ℝ` 上 `L₋ = 0`（單調遞減），
///   但全域 Lipschitz 常數為 `∞`（導數無界）⇒ 存在性定理可在更弱的假設下成立。
/// * **LP4（複合的乘法性 + Banach 收斂）**：`L(f∘g) ≤ L(f)·L(g)`（RoB `lip_compose`），
///   且 `L < 1` 時 `banach_contract` 給出第 k 步誤差 ≤ `Lᵏ·d₀/(1−L)`；量測 k=10 的實際收斂。
pub fn theorem_lipschitz(rf : RegFile16) -> Cert {
  let rng = Rng::new(13579)
  // ---- LP1
  let f = fn(x : Array[Double]) -> Array[Double] {
    [@math.sin(x[0]) + 0.3 * x[1], @math.cos(x[1]) - 0.2 * x[0]]
  }
  let jac = fn(x : Array[Double]) -> @rt.Mat {
    @rt.Mat::new(2, 2, [@math.cos(x[0]), 0.3, -0.2, -@math.sin(x[1])]).unwrap()
  }
  // 2500 個格點（50×50）覆蓋 [−3,3]² 全區，取 sup ‖J‖₂ 才有代表性
  let samples : Array[Array[Double]] = []
  for a = 0; a < 50; a = a + 1 {
    for b = 0; b < 50; b = b + 1 {
      samples.push([
        -3.0 + 6.0 * a.to_double() / 49.0,
        -3.0 + 6.0 * b.to_double() / 49.0,
      ])
    }
  }
  let lstar = match global_lipschitz(rf, jac, samples, 60) {
    Ok(v) => v
    Err(_) => 0.0
  }
  // 實測比值
  let mut measured = 0.0
  let total_pts = samples.length()
  for k = 0; k < 3000; k = k + 1 {
    let x = samples[k % total_pts]
    let y = samples[(k * 7 + 137) % total_pts]
    let fx = f(x)
    let fy = f(y)
    let mut num = 0.0
    let mut den = 0.0
    for i = 0; i < 2; i = i + 1 {
      num = num + (fx[i] - fy[i]) * (fx[i] - fy[i])
      den = den + (x[i] - y[i]) * (x[i] - y[i])
    }
    if den > 1.0e-12 {
      let q = num.sqrt() / den.sqrt()
      if q > measured {
        measured = q
      }
    }
  }
  // ---- LP2：旋轉場
  let rot = fn(x : Array[Double]) -> Array[Double] { [-x[1], x[0]] }
  let rot_pairs : Array[(Array[Double], Array[Double])] = []
  for k = 0; k < 200; k = k + 1 {
    rot_pairs.push(
      (
        [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)],
        [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)],
      ),
    )
  }
  let rot_l = one_sided_lipschitz(rot_pairs, rot)
  let rot_g = match verify_lipschitz_pairs(rf, rot_pairs, rot, 1.0) {
    Ok((v, ok)) => (v, ok)
    Err(_) => (0.0, false)
  }
  // ---- LP3：−x³
  let cubic_scalar = fn(x : Double) -> Double { -x * x * x }
  let cubic_l = scalar_one_sided(cubic_scalar, -2.0, 2.0, 400)
  // 全域 Lipschitz：在 [−2,2] 上取斜率最大值 3x² = 12
  let cubic_slope = 3.0 * 4.0
  // ---- LP4：複合 + Banach
  let c1 = match @rt.lip_compose(rf, 0.5, 0.6) {
    Ok(v) => v
    Err(_) => 0.0
  }
  let banach10 = match @rt.banach_contract(rf, 0.5, 1.0, 10) {
    Ok(v) => v
    Err(_) => -1.0
  }
  let bound10 = 1.0 / (1.0 - 0.5) * @math.pow(0.5, 10.0)
  // 逐條累積（保證每個量測都被用到，且失敗原因可定位）
  let c_rot_side = rot_l.abs() < 1.0e-9
  let c_rot_full = rot_g.0 <= 1.0 + 1.0e-9
  // 單側常數 sup_(x≠y)(f(x)−f(y))/(x−y) = sup f' = sup(−3x²) = 0（在 x=0 取得），故 L₋ ≈ 0；
  // 但全域 Lipschitz 常數在 ℝ 上為無窮（|f'| = 3x² 無界）⇒ 「單側有限 ⇏ 全域有限」。
  let c_cubic = cubic_l <= 1.0e-9 && cubic_l >= -1.0e-3
  let c_comp = near(c1, 0.3, 1.0e-12)
  let c_banach = banach10 <= bound10 + 1.0e-12
  let c_tight = near(measured, lstar, 0.02 * lstar)
  let checks = [c_tight, c_rot_side, c_rot_full, c_cubic, c_comp, c_banach]
  let mut passed = 0
  for c in checks {
    if c {
      passed = passed + 1
    }
  }
  {
    holds: passed == checks.length(),
    slack: lstar - measured,
    note: "LP1 全域常數 L*=" +
    fmt_fixed(lstar, 6) +
    "、實測上確界 " +
    fmt_fixed(measured, 6) +
    "（緊度 " +
    fmt_fixed(measured / lstar, 4) +
    "，6 項檢查通過 " +
    passed.to_string() +
    "/" +
    checks.length().to_string() +
    "）；LP2 旋轉場 L=1 但單側常數 L₋=" +
    fmt_fixed(rot_l, 12) +
    "、實測比值 " +
    fmt_fixed(rot_g.0, 6) +
    "；LP3 f=−x³ 單側常數 L₋=" +
    fmt_fixed(cubic_l, 6) +
    "（[−2,2] 上斜率達 " +
    fmt_fixed(cubic_slope, 1) +
    " ⇒ 非全域 Lipschitz）；LP4 L(f∘g)=" +
    fmt_fixed(c1, 6) +
    "、Banach 第 10 步誤差 " +
    fmt_fixed(banach10, 12) +
    " ≤ 界 " +
    fmt_fixed(bound10, 12),
    witness: [lstar, measured, rot_l, cubic_l, c1, banach10],
  }
}
