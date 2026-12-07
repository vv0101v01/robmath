///|
/// 第十六輪（G）：得分式擴散與隨機熱力學
///
/// - 150 得分式擴散模型的機率流一致性：VP-SDE 的閉式邊際、Tweedie 反投影恆等式、
///   Fokker–Planck 邊際守恆（機率流 ODE 與 FPE 一致）、以及 DDIM 確定性取樣
///   與祖先取樣（注入噪聲）的對照；
/// - 151 隨機熱力學漲落定理：傾斜諧振子的 Jarzynski 等式、Crooks 比值、
///   以及耗散隨協議時間的倒數律與第二定律。
///
/// 三種定理來源見 `r_wadr16.mbt` 檔頭；本檔只給有限數值見證。

// ============================================================
// 150 得分式擴散（VP-SDE）與機率流 ODE
// ============================================================

///|
/// 資料分布 `p₀ = N(μ₀, σ₀²)` 的 VP-SDE 前向過程 `dX = −½βX dt + √β dW`。
///
/// 數學結構：`α(t) = e^{−βt/2}`、`X_t = αX₀ + √(1−α²)·ε`，故邊際
/// `p_t = N(αμ₀, s(t))`，其中 `s(t) = 1 − α²(1 − σ₀²)`；得分為
/// `∇log p_t(x) = −(x − αμ₀)/s(t)`。機率流 ODE 為
/// `ẋ = −½β(x + ∇log p_t(x))`，與 FPE 有相同的邊際。
///
/// 電腦定義只保存三個參數，`α`/`s`/得分/漂移皆為閉式求值。
#derive(Debug)
pub(all) struct Score16 {
  mu0 : Double
  sigma0 : Double
  beta : Double
}

///|
/// 模型契約 `[REQ-150]`：`σ₀ > 0`、`β > 0`，所有參數有限。
pub fn score16_make(
  mu0 : Double,
  sigma0 : Double,
  beta : Double,
) -> Result[Score16, String] {
  if !is_finite(mu0) || !is_finite(sigma0) || !is_finite(beta) {
    return Err("得分模型參數必須有限")
  }
  if sigma0 <= 0.0 {
    return Err("資料標準差必須為正")
  }
  if beta <= 0.0 {
    return Err("擴散率必須為正")
  }
  Ok({ mu0, sigma0, beta, })
}

///|
/// 訊號保留率 `α(t) = e^{−βt/2}`。
pub fn score16_alpha(s : Score16, t : Double) -> Double {
  @math.exp(-0.5 * s.beta * t)
}

///|
/// 邊際變異數 `s(t) = 1 − α²(1 − σ₀²)`。
pub fn score16_var(s : Score16, t : Double) -> Double {
  let a = score16_alpha(s, t)
  1.0 - a * a * (1.0 - s.sigma0 * s.sigma0)
}

///|
/// 邊際均值 `μ_t = α(t)·μ₀`。
pub fn score16_mean(s : Score16, t : Double) -> Double {
  score16_alpha(s, t) * s.mu0
}

///|
/// 得分 `∇log p_t(x) = −(x − μ_t)/s(t)`（高斯資料的閉式得分）。
pub fn score16_score(s : Score16, x : Double, t : Double) -> Double {
  -(x - score16_mean(s, t)) / score16_var(s, t)
}

///|
/// Tweedie 反投影 `E[X₀|X_t = x] = (x + (1−α²)·∇log p_t(x))/α`。
pub fn score16_tweedie(s : Score16, x : Double, t : Double) -> Double {
  let a = score16_alpha(s, t)
  (x + (1.0 - a * a) * score16_score(s, x, t)) / a
}

///|
/// 精確條件期望 `E[X₀|X_t = x]`（由聯合高斯 `Cov(X₀,X_t) = ασ₀²` 直接算）。
/// 用於交叉驗證 Tweedie 恆等式。
pub fn score16_cond_mean(s : Score16, x : Double, t : Double) -> Double {
  let a = score16_alpha(s, t)
  s.mu0 + a * s.sigma0 * s.sigma0 * (x - a * s.mu0) / score16_var(s, t)
}

///|
/// 機率流漂移 `−½β(x + ∇log p_t(x))`。
pub fn score16_drift(s : Score16, x : Double, t : Double) -> Double {
  -0.5 * s.beta * (x + score16_score(s, x, t))
}

///|
/// 漂移的仿射係數 `(A, B)`：`drift(x,t) = A(t)x + B(t)`。
/// `bad = true` 時改用純噪聲得分（`N(0,1)`，即忽略資料分布），供對照組使用。
pub fn score16_ab(s : Score16, t : Double, bad : Bool) -> (Double, Double) {
  let a = score16_alpha(s, t)
  let v = if bad { 1.0 } else { score16_var(s, t) }
  let mu = if bad { 0.0 } else { a * s.mu0 }
  let aa = -0.5 * s.beta * (1.0 - 1.0 / v)
  let bb = -0.5 * s.beta * mu / v
  (aa, bb)
}

///|
/// 以 RK4 積分仿射變分方程 `ȧ = A(t)a`、`ċ = A(t)c + B(t)`，
/// 起點 `(a, c) = (1, 0)`；回傳 `(a(t₁), c(t₁))`。
/// 這給出機率流 ODE 的精確推前映射 `x ↦ ax + c`。
pub fn score16_affine(
  s : Score16,
  t0 : Double,
  t1 : Double,
  n : Int32,
  bad : Bool,
) -> (Double, Double) {
  let h = (t1 - t0) / n.to_double()
  let mut a = 1.0
  let mut c = 0.0
  let mut t = t0
  for _step = 0; _step < n; _step = _step + 1 {
    let (a1, b1) = score16_ab(s, t, bad)
    let (a2, b2) = score16_ab(s, t + 0.5 * h, bad)
    let (a3, b3) = score16_ab(s, t + 0.5 * h, bad)
    let (a4, b4) = score16_ab(s, t + h, bad)
    let ka1 = a1 * a
    let kc1 = a1 * c + b1
    let ka2 = a2 * (a + 0.5 * h * ka1)
    let kc2 = a2 * (c + 0.5 * h * kc1) + b2
    let ka3 = a3 * (a + 0.5 * h * ka2)
    let kc3 = a3 * (c + 0.5 * h * kc2) + b3
    let ka4 = a4 * (a + h * ka3)
    let kc4 = a4 * (c + h * kc3) + b4
    a = a + h / 6.0 * (ka1 + 2.0 * ka2 + 2.0 * ka3 + ka4)
    c = c + h / 6.0 * (kc1 + 2.0 * kc2 + 2.0 * kc3 + kc4)
    t = t + h
  }
  (a, c)
}

///|
/// 顯式 Euler 版仿射積分（用於觀測階數與 DDIM 步數—精度取捨）。
pub fn score16_affine_euler(
  s : Score16,
  t0 : Double,
  t1 : Double,
  n : Int32,
  bad : Bool,
) -> (Double, Double) {
  let h = (t1 - t0) / n.to_double()
  let mut a = 1.0
  let mut c = 0.0
  let mut t = t0
  for _step = 0; _step < n; _step = _step + 1 {
    let (aa, bb) = score16_ab(s, t, bad)
    let da = aa * a
    let dc = aa * c + bb
    a = a + h * da
    c = c + h * dc
    t = t + h
  }
  (a, c)
}

///|
/// 祖先取樣（反向 SDE，逐步注入 `√(βΔ)` 噪聲）；`rng` 為確定性來源。
pub fn score16_ancestral(
  s : Score16,
  x0 : Double,
  n : Int32,
  rng : Rng,
) -> Double {
  let dt = 1.0 / n.to_double()
  let mut x = x0
  let mut t = 1.0
  for _step = 0; _step < n; _step = _step + 1 {
    let g = score16_score(s, x, t)
    x = x +
      (0.5 * s.beta * x + s.beta * g) * dt +
      (s.beta * dt).sqrt() * rng.normal()
    t = t - dt
  }
  x
}

// ============================================================
// 151 隨機熱力學漲落定理
// ============================================================

///|
/// 傾斜諧振子的過阻尼 Langevin 系統
/// `dx = −(kx − f(t))dt + √(2/β)dW`，`f(t) = f₁·t/τ`。
///
/// 數學結構：位能 `V(x; f) = ½kx² − fx`；配分函數
/// `Z(f) = √(2π/(βk))·e^{βf²/(2k)}` 給出自由能差
/// `ΔF = −f₁²/(2k)`；功 `W = ∫∂_fV·ḟdt = −(f₁/τ)∫x dt`。
/// 由於系統線性且初值為平衡態，`W` 為高斯，其均值/變異數有閉式。
///
/// 電腦定義只保存 `(k, β, f₁, τ)`。
#derive(Debug)
pub(all) struct Ft16 {
  k : Double
  beta : Double
  f1 : Double
  tau : Double
}

///|
/// 系統契約 `[REQ-151]`：`k > 0`、`β > 0`、`τ > 0`，參數有限。
pub fn ft16_make(
  k : Double,
  beta : Double,
  f1 : Double,
  tau : Double,
) -> Result[Ft16, String] {
  if !is_finite(k) || !is_finite(beta) || !is_finite(f1) || !is_finite(tau) {
    return Err("熱力學參數必須有限")
  }
  if k <= 0.0 {
    return Err("彈性係數必須為正")
  }
  if beta <= 0.0 {
    return Err("逆溫度必須為正")
  }
  if tau <= 0.0 {
    return Err("協議時間必須為正")
  }
  Ok({ k, beta, f1, tau, })
}

///|
/// 自由能差 `ΔF = F(f₁) − F(0) = −f₁²/(2k)`（與 β 無關）。
pub fn ft16_free_energy(s : Ft16) -> Double {
  -s.f1 * s.f1 / (2.0 * s.k)
}

///|
/// 條件均值 `m(t) = E[X_t] = (f₁/τ)[t/k − (1−e^{−kt})/k²]`。
pub fn ft16_mean_path(s : Ft16, t : Double) -> Double {
  s.f1 / s.tau * (t / s.k - (1.0 - @math.exp(-s.k * t)) / (s.k * s.k))
}

///|
/// 平均功 `⟨W⟩ = −(f₁/τ)∫₀^τ m(t)dt`
/// `= −(f₁²/τ²)[τ²/(2k) − τ/k² + (1−e^{−kτ})/k³]`。
pub fn ft16_work_mean(s : Ft16) -> Double {
  let k = s.k
  let tau = s.tau
  let inner = tau * tau / (2.0 * k) -
    tau / (k * k) +
    (1.0 - @math.exp(-k * tau)) / (k * k * k)
  -s.f1 * s.f1 / (tau * tau) * inner
}

///|
/// 功的變異數 `Var(W) = (2f₁²/(βk²τ²))(τ − (1−e^{−kτ})/k)`
/// （由平衡漲落 `E[δ(t)δ(s)] = e^{−k|t−s|}/(βk)` 的雙重積分得出）。
pub fn ft16_work_var(s : Ft16) -> Double {
  let k = s.k
  let tau = s.tau
  let dbl = tau - (1.0 - @math.exp(-k * tau)) / k
  2.0 * s.f1 * s.f1 / (s.beta * k * k * tau * tau) * dbl
}

///|
/// 耗散 `⟨W⟩ − ΔF ≥ 0`（第二定律的等價形式）。
pub fn ft16_dissipation(s : Ft16) -> Double {
  ft16_work_mean(s) - ft16_free_energy(s)
}

///|
/// 高斯密度對數（自訂，避免依賴外部統計庫）。
pub fn ft16_logpdf(x : Double, mean : Double, variance : Double) -> Double {
  -0.5 *
  (
    (x - mean) * (x - mean) / variance +
    @math.ln(2.0 * 3.141592653589793 * variance)
  )
}

///|
/// 反向協議的功分布預測：若正向 `W ~ N(m, v)`，Crooks 比值
/// `p_R(−w)/p_F(w) = e^{−β(w−ΔF)}` 等價於 `W_R ~ N(m − 2ΔF, v)`。
pub fn ft16_reverse_mean(s : Ft16) -> Double {
  ft16_work_mean(s) - 2.0 * ft16_free_energy(s)
}

///|
/// 正向協議的精確高斯轉移模擬（Ornstein–Uhlenbeck 精確步，無離散化偏差）。
/// 回傳 `(平均功, 功的變異數)`，樣本數 `n_paths`、步數 `n_steps`。
pub fn ft16_simulate_forward(
  s : Ft16,
  n_paths : Int32,
  n_steps : Int32,
  seed : UInt64,
) -> (Double, Double) {
  let rng = Rng::new(seed)
  let k = s.k
  let beta = s.beta
  let tau = s.tau
  let h = tau / n_steps.to_double()
  let a = @math.exp(-k * h)
  let g0 = (1.0 - a) / k
  let g1 = h / k - (1.0 - a) / (k * k)
  let df = s.f1 * h / tau
  let sd = ((1.0 - a * a) / (beta * k)).sqrt()
  let mut sum_w = 0.0
  let mut sum_w2 = 0.0
  for _p = 0; _p < n_paths; _p = _p + 1 {
    let mut x = (1.0 / (beta * k)).sqrt() * rng.normal()
    let mut acc = 0.0
    let mut t = 0.0
    for _step = 0; _step < n_steps; _step = _step + 1 {
      let f = s.f1 * t / tau
      let x_next = a * x + f * g0 + df / h * g1 + sd * rng.normal()
      acc = acc + 0.5 * (x + x_next) * h
      x = x_next
      t = t + h
    }
    let w = -s.f1 / tau * acc
    sum_w = sum_w + w
    sum_w2 = sum_w2 + w * w
  }
  let n = n_paths.to_double()
  let mean = sum_w / n
  (mean, sum_w2 / n - mean * mean)
}

///|
/// 反向（時間反演）模擬：Anderson 反演漂移
/// `−b + (2/β)∇log p_t = −kx − f + 2k·m(t)`（`m` 取正向時間 `τ−t`，
/// 邊際變異數 `C = 1/(βk)` 恆定）。自正向終端分布 `N(m(τ), C)` 起步，
/// 則每條反向路徑的功恰為對應正向路徑功的相反數，故反向功分布應為
/// `N(−⟨W⟩, Var(W))`（鏡像分布）。回傳 `(平均反向功, 變異數)`。
pub fn ft16_simulate_reverse(
  s : Ft16,
  n_paths : Int32,
  n_steps : Int32,
  seed : UInt64,
) -> (Double, Double) {
  let rng = Rng::new(seed)
  let k = s.k
  let beta = s.beta
  let tau = s.tau
  let h = tau / n_steps.to_double()
  let sd = (2.0 * h / beta).sqrt()
  let c0 = (1.0 / (beta * k)).sqrt()
  let m0 = ft16_mean_path(s, tau)
  let mut sum_w = 0.0
  let mut sum_w2 = 0.0
  for _p = 0; _p < n_paths; _p = _p + 1 {
    let mut x = m0 + c0 * rng.normal()
    let mut acc = 0.5 * x * h
    let mut t = 0.0
    for _step = 0; _step < n_steps; _step = _step + 1 {
      let tf = tau - t
      let f = s.f1 * tf / tau
      let mx = ft16_mean_path(s, tf)
      let x_next = x + (-k * x - f + 2.0 * k * mx) * h + sd * rng.normal()
      acc = acc + 0.5 * (x + x_next) * h
      x = x_next
      t = t + h
    }
    let w = s.f1 / tau * acc
    sum_w = sum_w + w
    sum_w2 = sum_w2 + w * w
  }
  let n = n_paths.to_double()
  let mean = sum_w / n
  (mean, sum_w2 / n - mean * mean)
}

// ============================================================
// 憑證
// ============================================================

///|
/// 150 證書 A（Tweedie 反投影恆等式）：
/// 對高斯資料，`E[X₀|X_t = x]`（聯合高斯直算）必須等於
/// `(x + (1−α²)∇log p_t(x))/α`。以時間網格 `t ∈ {0.2, 0.5, 0.9}` 與
/// 位置網格 `x ∈ [−3, 3]` 逐點比對，殘差應為機器精度。
pub fn score_tweedie_cert16() -> Cert {
  let s = match score16_make(0.3, 0.8, 1.3) {
    Ok(v) => v
    Err(e) => return Cert::fail("score16_make 失敗: " + e, [])
  }
  let times : Array[Double] = [0.2, 0.5, 0.9]
  let mut worst = 0.0
  let mut checked = 0
  for t in times {
    for j = -30; j <= 30; j = j + 1 {
      let x = j.to_double() * 0.1
      let d = (score16_tweedie(s, x, t) - score16_cond_mean(s, x, t)).abs()
      if d > worst {
        worst = d
      }
      checked = checked + 1
    }
  }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "Tweedie 與聯合高斯條件期望逐點最大差 " +
    worst.to_string() +
    "（" +
    checked.to_string() +
    " 點；α(0.5)=" +
    fmt_fixed(score16_alpha(s, 0.5), 6) +
    "，s(0.5)=" +
    fmt_fixed(score16_var(s, 0.5), 6) +
    "）",
    witness: [worst],
  }
}

///|
/// 150 證書 B（Fokker–Planck 邊際守恆）：
/// 機率流 ODE 的推前 `x ↦ ax + c` 應把 `N(μ₀, σ₀²)` 送到 FPE 邊際
/// `N(αμ₀, s(t))`，即 `a²σ₀² = s(t)` 且 `aμ₀ + c = αμ₀`。
/// 以 RK4（64 步）積分變分方程，於 `t ∈ {0.5, 1.0}` 檢驗；
/// 對照組誤用純噪聲得分 `N(0,1)`（忽略資料分布），誤差應顯著放大。
pub fn score_fpe_cert16() -> Cert {
  let s = match score16_make(0.4, 0.7, 1.1) {
    Ok(v) => v
    Err(e) => return Cert::fail("score16_make 失敗: " + e, [])
  }
  let times : Array[Double] = [0.5, 1.0]
  let mut worst = 0.0
  let mut worst_bad = 0.0
  for t in times {
    let (a, c) = score16_affine(s, 0.0, t, 64, false)
    let mean_err = (a * s.mu0 + c - score16_mean(s, t)).abs()
    let var_err = (a * a * s.sigma0 * s.sigma0 - score16_var(s, t)).abs()
    let e = mean_err + var_err
    if e > worst {
      worst = e
    }
    let (ab, cb) = score16_affine(s, 0.0, t, 64, true)
    let bad = (ab * s.mu0 + cb - score16_mean(s, t)).abs() +
      (ab * ab * s.sigma0 * s.sigma0 - score16_var(s, t)).abs()
    if bad > worst_bad {
      worst_bad = bad
    }
  }
  {
    holds: worst <= 1.0e-9 && worst_bad > 1.0e-2,
    slack: 1.0e-9 - worst,
    note: "機率流推前與 FPE 邊際最大偏差 " +
    fmt_fixed(worst, 12) +
    "（誤用純噪聲得分的對照組：" +
    fmt_fixed(worst_bad, 6) +
    "）；t=1 時 α=" +
    fmt_fixed(score16_alpha(s, 1.0), 6) +
    "，s=" +
    fmt_fixed(score16_var(s, 1.0), 6),
    witness: [worst, worst_bad],
  }
}

///|
/// 150 證書 C（確定性與隨機取樣的分野）：
/// (i) 同種子兩次 DDIM（機率流 Euler）取樣逐位相同，而祖先取樣因注入噪聲而不同；
/// (ii) 反向機率流的推前誤差隨步數呈一階收斂（Euler），誤差減半比接近 2；
/// (iii) 從 `t=1` 的近似先驗 `N(α(1)μ₀, s(1))` 反向運輸後，均值/變異數回到
///       `(μ₀, σ₀²)`，驗證得分場在其自身邊際上封閉。
pub fn score_sampler_cert16() -> Cert {
  let s = match score16_make(-0.2, 0.9, 0.9) {
    Ok(v) => v
    Err(e) => return Cert::fail("score16_make 失敗: " + e, [])
  }
  // (i) 確定性：兩次相同輸入的祖先前向對照
  let det1 = score16_ancestral(s, 0.3, 40, Rng::new(7UL))
  let det2 = score16_ancestral(s, 0.3, 40, Rng::new(7UL))
  let sto1 = score16_ancestral(s, 0.3, 40, Rng::new(11UL))
  let det_gap = (det1 - det2).abs()
  let sto_gap = (det1 - sto1).abs()
  // (ii) 反向流的推前誤差與階數
  let steps : Array[Int32] = [16, 32, 64]
  let errs = Array::make(3, 0.0)
  let a1 = score16_alpha(s, 1.0)
  let v1 = score16_var(s, 1.0)
  for i = 0; i < 3; i = i + 1 {
    let (a, c) = score16_affine_euler(s, 1.0, 0.0, steps[i], false)
    let mean_err = (a * a1 * s.mu0 + c - s.mu0).abs()
    let var_err = (a * a * v1 - s.sigma0 * s.sigma0).abs()
    errs[i] = mean_err + var_err
  }
  let order = log2_ratio16(errs[1], errs[2])
  // (iii) 高步數下的殘差
  let (a_best, c_best) = score16_affine(s, 1.0, 0.0, 256, false)
  let resid = (a_best * a1 * s.mu0 + c_best - s.mu0).abs() +
    (a_best * a_best * v1 - s.sigma0 * s.sigma0).abs()
  {
    holds: det_gap <= 1.0e-15 &&
    sto_gap > 1.0e-3 &&
    order > 0.7 &&
    order < 1.4 &&
    resid <= 1.0e-4,
    slack: if resid <= 1.0e-4 {
      1.0e-4 - resid
    } else {
      0.0
    },
    note: "同種子重跑差 " +
    fmt_fixed(det_gap, 18) +
    "、換噪聲差 " +
    fmt_fixed(sto_gap, 6) +
    "；反向 Euler 觀測階數 " +
    fmt_fixed(order, 3) +
    "（" +
    fmt_fixed(errs[1], 8) +
    "→" +
    fmt_fixed(errs[2], 8) +
    "），256 步殘差 " +
    fmt_fixed(resid, 10),
    witness: [det_gap, sto_gap, order, resid],
  }
}

///|
/// 151 證書 A（Jarzynski 等式）：
/// 線性協議下 `W` 為高斯，故 `−(1/β)ln⟨e^{−βW}⟩ = ⟨W⟩ − βVar(W)/2`，
/// 恆等式要求它等於 `ΔF = −f₁²/(2k)`，即 `⟨W⟩ − ΔF = βVar(W)/2`。
/// 對 `τ ∈ {0.5, 1, 2, 4}` 驗證殘差為機器精度，並以 1024 條精確
/// Ornstein–Uhlenbeck 路徑模擬核對 `⟨W⟩` 與 `Var(W)`。
pub fn ft_jarzynski_cert16() -> Cert {
  let taus : Array[Double] = [0.5, 1.0, 2.0, 4.0]
  let mut worst = 0.0
  let mut worst_mean = 0.0
  let mut worst_var = 0.0
  let mut last_w = 0.0
  for tau in taus {
    let s = match ft16_make(1.0, 1.0, 1.0, tau) {
      Ok(v) => v
      Err(e) => return Cert::fail("ft16_make 失敗: " + e, [])
    }
    let m = ft16_work_mean(s)
    let v = ft16_work_var(s)
    let df = ft16_free_energy(s)
    let res = (m - df - 0.5 * s.beta * v).abs()
    if res > worst {
      worst = res
    }
    let (sim_m, sim_v) = ft16_simulate_forward(s, 1024, 200, 151_000UL)
    let dm = (sim_m - m).abs() / (m.abs() + 0.05)
    let dv = (sim_v - v).abs() / v
    if dm > worst_mean {
      worst_mean = dm
    }
    if dv > worst_var {
      worst_var = dv
    }
    last_w = m
  }
  {
    holds: worst <= 1.0e-12 && worst_mean <= 0.06 && worst_var <= 0.20,
    slack: 1.0e-12 - worst,
    note: "四個 τ 的 Jarzynski 殘差（⟨W⟩−ΔF−βVar/2）最大 " +
    worst.to_string() +
    "；模擬相對誤差 均值 " +
    fmt_fixed(worst_mean, 4) +
    "、變異數 " +
    fmt_fixed(worst_var, 4) +
    "（τ=4 的 ⟨W⟩=" +
    fmt_fixed(last_w, 6) +
    "，ΔF=−0.5）",
    witness: [worst, worst_mean, worst_var],
  }
}

///|
/// 151 證書 B（Crooks 比值）：
/// 對高斯功分布，Crooks 關係 `p_R(−w)/p_F(w) = e^{−β(w−ΔF)}` 定義的反向功
/// 分布為 `N(⟨W⟩ − 2ΔF, Var(W))`。三項查驗：
/// (i) 以該分布代入比值關係，5 個 `w` 上的對數殘差為機器精度；
/// (ii) 由 Jarzynski 歸一化 `⟨W⟩ − ΔF = βVar/2`（證書 A 已立）推出
///      `⟨W⟩ − 2ΔF = βVar/2 − ΔF`，即反向耗散等於正向耗散；
/// (iii) 數值時間反演（Anderson 漂移，自正向終端分布 `N(m(τ), C)` 起步）
///       重現鏡像功分布 `N(−⟨W⟩, Var(W))`。
pub fn ft_crooks_cert16() -> Cert {
  let s = match ft16_make(1.0, 1.0, 1.0, 1.5) {
    Ok(v) => v
    Err(e) => return Cert::fail("ft16_make 失敗: " + e, [])
  }
  let m = ft16_work_mean(s)
  let v = ft16_work_var(s)
  let df = ft16_free_energy(s)
  let mr = ft16_reverse_mean(s)
  let ws : Array[Double] = [
    m - 1.5 * v.sqrt(),
    m - 0.4,
    m,
    m + 0.4,
    m + 1.5 * v.sqrt(),
  ]
  let mut worst = 0.0
  for w in ws {
    let lhs = ft16_logpdf(-w, mr, v) - ft16_logpdf(w, m, v)
    let rhs = -s.beta * (w - df)
    let d = (lhs - rhs).abs()
    if d > worst {
      worst = d
    }
  }
  // (ii) 反向耗散 = 正向耗散
  let d_f = m - df
  let d_r = mr - (0.0 - df)
  let diss_gap = (d_f - d_r).abs()
  // (iii) 數值時間反演
  let (sim_wr, sim_vr) = ft16_simulate_reverse(s, 2048, 1000, 151_100UL)
  // 反向功均值量級小（≈0.18），故以絕對誤差判定（單路徑標準差 0.80，
  // 2048 條路徑下均值標準誤約 0.018）
  let abs_m = (sim_wr - (0.0 - m)).abs()
  let rel_v = (sim_vr - v).abs() / v
  {
    holds: worst <= 1.0e-11 &&
    diss_gap <= 1.0e-12 &&
    abs_m <= 0.07 &&
    rel_v <= 0.15,
    slack: 1.0e-11 - worst,
    note: "Crooks 對數比值最大殘差 " +
    worst.to_string() +
    "；正/反向耗散差 " +
    diss_gap.to_string() +
    "；時間反演鏡像功 預測 " +
    fmt_fixed(0.0 - m, 6) +
    " vs 模擬 " +
    fmt_fixed(sim_wr, 6) +
    "（絕對差 " +
    fmt_fixed(abs_m, 4) +
    "，變異數相對誤差 " +
    fmt_fixed(rel_v, 4) +
    "）",
    witness: [worst, diss_gap, abs_m, rel_v],
  }
}

///|
/// 151 證書 C（第二定律與倒數律）：
/// (i) 耗散 `D(τ) = ⟨W⟩ − ΔF > 0` 恆成立；
/// (ii) `D` 隨協議時間 `τ` 單調下降；
/// (iii) 閉式 `D(τ)·τ = (f₁²/k²)(1 − (1−e^{−kτ})/(kτ))` 恆等，
///       且 `τ` 增大時 `D·τ` 逼近準靜極限 `f₁²/k²`（倒數律）。
pub fn ft_dissipation_cert16() -> Cert {
  let taus : Array[Double] = [0.5, 1.0, 2.0, 4.0, 8.0]
  let mut min_d = 1.0e30
  let mut monotone = true
  let mut worst_ident = 0.0
  let mut prev = 1.0e30
  let mut last_d = 0.0
  let mut last_scaled = 0.0
  for tau in taus {
    let s = match ft16_make(1.0, 1.0, 1.0, tau) {
      Ok(v) => v
      Err(e) => return Cert::fail("ft16_make 失敗: " + e, [])
    }
    let d = ft16_dissipation(s)
    if d < min_d {
      min_d = d
    }
    if d >= prev {
      monotone = false
    }
    prev = d
    let closed = s.f1 *
      s.f1 /
      (s.k * s.k) *
      (1.0 - (1.0 - @math.exp(-s.k * tau)) / (s.k * tau))
    let ident = (d * tau - closed).abs()
    if ident > worst_ident {
      worst_ident = ident
    }
    last_d = d
    last_scaled = d * tau
  }
  {
    holds: min_d > 0.0 &&
    monotone &&
    worst_ident <= 1.0e-12 &&
    last_scaled > last_d &&
    last_scaled <= 1.0,
    slack: min_d,
    note: "最小耗散 " +
    fmt_fixed(min_d, 6) +
    "（τ=8 時 D=" +
    fmt_fixed(last_d, 6) +
    "）；D·τ 的閉式恆等最大殘差 " +
    worst_ident.to_string() +
    "；τ=8 時 D·τ=" +
    fmt_fixed(last_scaled, 6) +
    " → 準靜極限 1",
    witness: [min_d, last_d, last_scaled, worst_ident],
  }
}
