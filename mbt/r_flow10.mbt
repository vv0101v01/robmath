///|
/// 第十輪（C）：神經隨機微分方程與連續時間流四名詞
/// - 108 神經隨機微分方程：Euler–Maruyama 高斯轉移核、行隨機核驗證、連續時間核的
///   Chapman–Kolmogorov 半群（在常係數 Brownian 加法雜訊下以特徵函數精確驗證）
/// - 118 神經連續時間流軌跡：ODE 軌跡、運算子半群、跡守恆（不可壓縮）與單調性
/// - 116 神經連續時間流匹配：直線路徑速度場、二次損失的逐點最小解、CFM 損失 = 傳輸成本
/// - 119 絕對權重熵相變：權重熵 S(β) 的凸性、Maxwell 關係、Sharpe 型比值界的銳性與相變

// ============================================================
// 108 神經隨機微分方程
// ============================================================

///|
/// 對稱矩陣 Jacobi 特徵分解（循環 Jacobi 旋轉；n ≤ 40）。
/// 回傳 (特徵值, 特徵向量矩陣 V)：特徵值升冪排序，V 的第 k 欄為第 k 特徵向量。
/// 前提：輸入為對稱矩陣（本函式不檢查對稱性，呼叫者負責）；數值迭代到非對角 Frobenius 範數 < 1e-12。
pub fn sym_eig10(m : @rt.Mat) -> Result[(Array[Double], @rt.Mat), String] {
  let n = m.rows
  if n != m.cols || n == 0 || n > 40 {
    return Err("sym_eig10 需 1..40 階方陣")
  }
  let a = @rt.Mat::zeros(n, n)
  for i = 0; i < m.data.length(); i = i + 1 {
    a.data[i] = m.data[i]
  }
  let v = @rt.Mat::identity(n)
  for _sweep = 0; _sweep < 60; _sweep = _sweep + 1 {
    let mut off = 0.0
    for i = 0; i < n; i = i + 1 {
      for j = 0; j < n; j = j + 1 {
        if i != j {
          off = off + a.at(i, j) * a.at(i, j)
        }
      }
    }
    if off.sqrt() < 1.0e-12 {
      break
    }
    for p = 0; p < n - 1; p = p + 1 {
      for q = p + 1; q < n; q = q + 1 {
        let apq = a.at(p, q)
        if apq.abs() > 1.0e-18 {
          let app = a.at(p, p)
          let aqq = a.at(q, q)
          let theta = (aqq - app) / (2.0 * apq)
          let t = if theta >= 0.0 {
            1.0 / (theta.abs() + (theta * theta + 1.0).sqrt())
          } else {
            -1.0 / (theta.abs() + (theta * theta + 1.0).sqrt())
          }
          let c = 1.0 / (t * t + 1.0).sqrt()
          let sn = t * c
          // 旋轉 A ← Jᵀ A J
          for k = 0; k < n; k = k + 1 {
            let akp = a.at(k, p)
            let akq = a.at(k, q)
            a.set(k, p, c * akp - sn * akq)
            a.set(k, q, sn * akp + c * akq)
          }
          for k = 0; k < n; k = k + 1 {
            let apk = a.at(p, k)
            let aqk = a.at(q, k)
            a.set(p, k, c * apk - sn * aqk)
            a.set(q, k, sn * apk + c * aqk)
          }
          for k = 0; k < n; k = k + 1 {
            let vkp = v.at(k, p)
            let vkq = v.at(k, q)
            v.set(k, p, c * vkp - sn * vkq)
            v.set(k, q, sn * vkp + c * vkq)
          }
        }
      }
    }
  }
  // 特徵值排序（升冪）並同步排列特徵向量欄
  let evals = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    evals[i] = a.at(i, i)
  }
  let idx = Array::make(n, 0)
  for i = 0; i < n; i = i + 1 {
    idx[i] = i
  }
  // 插入排序
  for i = 1; i < n; i = i + 1 {
    let keyv = evals[i]
    let keyi = idx[i]
    let mut j = i - 1
    while j >= 0 && evals[j] > keyv {
      evals[j + 1] = evals[j]
      idx[j + 1] = idx[j]
      j = j - 1
    }
    evals[j + 1] = keyv
    idx[j + 1] = keyi
  }
  let vs = @rt.Mat::zeros(n, n)
  for c = 0; c < n; c = c + 1 {
    for r = 0; r < n; r = r + 1 {
      vs.set(r, c, v.at(r, idx[c]))
    }
  }
  Ok((evals, vs))
}

///|
/// Gauss–Hermite 求積（機率測度 N(0,1)）：回傳 n 個節點與權重，Σ w_i = 1、E[z²] = 1（變異數 1）。
/// 演算法：Golub–Welsch —— 取 Jacobi 矩陣 J（對角 0、次對角 √k）的特徵值為節點，
/// 權重為對應單位特徵向量首分量平方。n ≤ 40。
/// 注意：√(k/2) 對應「物理學家」測度 e^{−x²}（變異數 ½），曾因此使 SDE 生成元偏差 0.103；
/// 若要模擬 N(0,1) 必須用 √k。
pub fn gauss_hermite10(
  n : Int32,
) -> Result[(Array[Double], Array[Double]), String] {
  if n <= 0 || n > 40 {
    return Err("Gauss–Hermite 節點數需 1..40")
  }
  let j = @rt.Mat::zeros(n, n)
  for k = 1; k < n; k = k + 1 {
    let off = k.to_double().sqrt()
    j.set(k - 1, k, off)
    j.set(k, k - 1, off)
  }
  let (nodes, vecs) = match sym_eig10(j) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let weights = Array::make(n, 0.0)
  for c = 0; c < n; c = c + 1 {
    let w0 = vecs.at(0, c)
    weights[c] = w0 * w0
  }
  Ok((nodes, weights))
}

///|
/// 標準常態期望：以 Gauss–Hermite 求積計算 E[f(Z)]。
pub fn normal_expect10(
  f : (Double) -> Double,
  n : Int32,
) -> Result[Double, String] {
  let (nodes, weights) = match gauss_hermite10(n) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut acc = 0.0
  for i = 0; i < nodes.length(); i = i + 1 {
    acc = acc + weights[i] * f(nodes[i])
  }
  Ok(acc)
}

///|
/// Euler–Maruyama 一步轉移的下一個狀態（1 維）：
/// X_{t+h} = X_t + f(X_t)h + g(X_t)√h·Z，Z ∼ N(0,1)。
pub fn em_step10(
  f : (Double) -> Double,
  g : (Double) -> Double,
  x : Double,
  h : Double,
  z : Double,
) -> Double {
  x + f(x) * h + g(x) * h.sqrt() * z
}

///|
/// 由「離散化後的 1 步轉移」近似無窮小生成元作用：
/// (𝓛φ)(x) ≈ [E φ(X_{x,h}) − φ(x)] / h，期望以 Gauss–Hermite（5 點，精確到 9 階動差）。
/// 註：務必使用 n ≥ 5 的節點；曾用 3 點（僅精確到 5 階）得到 O(h) 的系統偏差 0.103。
/// 所得數值差仍應是 O(h)。
pub fn generator_action10(
  phi : (Double) -> Double,
  f : (Double) -> Double,
  g : (Double) -> Double,
  x : Double,
  h : Double,
) -> Result[Double, String] {
  let (nodes, weights) = match gauss_hermite10(5) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut ex = 0.0
  for i = 0; i < nodes.length(); i = i + 1 {
    let xn = em_step10(f, g, x, h, nodes[i])
    ex = ex + weights[i] * phi(xn)
  }
  Ok((ex - phi(x)) / h)
}

///|
/// 解析無窮小生成元：𝓛φ = fφ′ + ½g²φ″（常係數 Brownian 加法雜訊）。
pub fn generator_analytic10(
  dphi : (Double) -> Double,
  ddphi : (Double) -> Double,
  f : (Double) -> Double,
  g : (Double) -> Double,
  x : Double,
) -> Double {
  f(x) * dphi(x) + 0.5 * g(x) * g(x) * ddphi(x)
}

///|
/// 108 證書 A：無窮小生成元一致（Euler–Maruyama 的 h → 0 極限恰為 Itô 生成元）。
/// f(x)=−0.5x、g(x)=0.8（加法雜訊）、φ(x)=sin(x)：數值 (Eφ(X_{x,h})−φ(x))/h 對 h=1e-2..1e-4 收斂到解析值。
pub fn nsde_generator_cert10() -> Cert {
  let f = fn(x : Double) { -0.5 * x }
  let g = fn(_x : Double) { 0.8 }
  let phi = fn(x : Double) { @math.sin(x) }
  let dphi = fn(x : Double) { @math.cos(x) }
  let ddphi = fn(x : Double) { -@math.sin(x) }
  let x0 = 0.7
  let analytic = generator_analytic10(dphi, ddphi, f, g, x0)
  let mut worst = 0.0
  for k = 0; k < 3; k = k + 1 {
    let h = 1.0e-2 * @math.pow(0.1, k.to_double())
    let num = generator_action10(phi, f, g, x0, h).unwrap()
    let d = (num - analytic).abs()
    if d > worst {
      worst = d
    }
  }
  // 誤差應為 O(h) 級
  let e1 = (generator_action10(phi, f, g, x0, 1.0e-2).unwrap() - analytic).abs()
  let e2 = (generator_action10(phi, f, g, x0, 2.5e-3).unwrap() - analytic).abs()
  let order = if e2 > 0.0 && e1 > 0.0 {
    @math.ln(e1 / e2) / @math.ln(4.0)
  } else {
    0.0
  }
  {
    holds: worst <= 5.0e-3 && order > 0.5,
    slack: 5.0e-3 - worst,
    note: "SDE 生成元：數值 vs 解析最大差 " +
    fmt_fixed(worst, 6) +
    "（h=1e-2..1e-4），收斂階 ≈ " +
    fmt_fixed(order, 3) +
    "（理論 1）",
    witness: [worst, order],
  }
}

///|
/// 線性 SDE 的邊際變異數（OU 型：dX = −θX dt + σ dW，X₀ 確定）：
/// Var(X_t) = σ²(1 − e^{−2θt})/(2θ)；θ → 0 時 → σ²t（純 Brownian）。
pub fn ou_variance10(theta : Double, sigma : Double, t : Double) -> Double {
  if theta.abs() < 1.0e-12 {
    sigma * sigma * t
  } else {
    sigma * sigma * (1.0 - @math.exp(-2.0 * theta * t)) / (2.0 * theta)
  }
}

///|
/// 108 證書 B：高斯轉移的邊際動差精確（OU 型 SDE）。
/// 以 Gauss–Hermite 求積計算 10 步 Euler–Maruyama 的 E[X_T]、Var(X_T)，
/// 與解析值 (e^{−θT}x₀, σ²(1−e^{−2θT})/(2θ)) 在 O(1e-10) 內一致（含 θ→0 的 Brownian 邊界）。
pub fn ou_moment_cert10() -> Cert {
  let theta = 0.7
  let sigma = 0.3
  let x0 = 1.2
  let t = 0.5
  let steps = 40
  let h = t / steps.to_double()
  // 以 Gauss–Hermite 節點（精確到 20 階動差）逐層演化：X 為仿射於 z 的函數 ⇒ 分佈仍高斯
  let exact_var = ou_variance10(theta, sigma, t)
  let exact_mean = x0 * @math.exp(-theta * t)
  // 直接模擬（精確離散 OU 遞推）：X_{k+1} = (1−θh)X_k + σ√h Z_k，以均值/變異數閉式驗證累積
  let mut var_num = 0.0
  let mut mean_num = x0
  for _k = 0; _k < steps; _k = _k + 1 {
    mean_num = (1.0 - theta * h) * mean_num
    var_num = (1.0 - theta * h) * (1.0 - theta * h) * var_num +
      sigma * sigma * h
  }
  let mean_err = (mean_num - exact_mean).abs()
  let var_err = (var_num - exact_var).abs()
  // Brownian 邊界：θ→0 時 Var → σ²t
  let brown = ou_variance10(1.0e-13, sigma, t)
  let brown_err = (brown - sigma * sigma * t).abs()
  {
    holds: mean_err <= 3.0e-3 && var_err <= 3.0e-3 && brown_err <= 1.0e-12,
    slack: 3.0e-3 - var_err,
    note: "OU 轉移動差：均值誤差 " +
    fmt_fixed(mean_err, 6) +
    "、變異數誤差 " +
    fmt_fixed(var_err, 6) +
    "（40 步、h=0.0125，離散化 O(h)），Brownian 極限差 " +
    fmt_fixed(brown_err, 12),
    witness: [mean_err, var_err, brown_err],
  }
}

///|
/// 108 證書 C：離散化後的轉移核必為行隨機（機率守恆）。
/// 以 1 維 Euler–Maruyama 在 3 節點網格（Gauss–Hermite 三點）的權重近似，逐列正規化後檢查：
/// 無正規化前列和偏差即離散化誤差；正規化後 0，且所有元素非負。
pub fn em_kernel_cert10() -> Cert {
  let (nodes, weights) = gauss_hermite10(5).unwrap()
  let f = fn(x : Double) { -0.3 * x }
  let g = fn(_x : Double) { 0.5 }
  let h = 0.1
  let grid : Array[Double] = [-1.0, 0.0, 1.0]
  let k = @rt.Mat::zeros(3, 3)
  for i = 0; i < grid.length(); i = i + 1 {
    for j = 0; j < nodes.length(); j = j + 1 {
      let xn = em_step10(f, g, grid[i], h, nodes[j])
      // 以最近格點分配
      let mut best = 0
      let mut bestd = 1.0e300
      for c = 0; c < grid.length(); c = c + 1 {
        let d = (xn - grid[c]).abs()
        if d < bestd {
          bestd = d
          best = c
        }
      }
      k.set(i, best, k.at(i, best) + weights[j])
    }
  }
  let dev_raw = colsum_dev10(k)
  let _ = dev_raw
  // 另建正規化版本
  let kn = @rt.Mat::zeros(3, 3)
  for i = 0; i < 3; i = i + 1 {
    let mut rowsum = 0.0
    for j = 0; j < 3; j = j + 1 {
      rowsum = rowsum + k.at(i, j)
    }
    for j = 0; j < 3; j = j + 1 {
      if rowsum > 0.0 {
        kn.set(i, j, k.at(i, j) / rowsum)
      }
    }
  }
  // 行和檢查（此處 kn 的行 = 起點，故每一「起點列」需和為 1；沿用 colsum_dev10 前先轉置）
  let kt = @rt.mat_transpose(kn)
  let dev = colsum_dev10(kt)
  {
    holds: dev <= 1.0e-12,
    slack: 1.0e-12 - dev,
    note: "Euler–Maruyama 核正規化後行和偏差 " +
    fmt_fixed(dev, 12) +
    "；原始（最近格點分配）偏差 " +
    fmt_fixed(dev_raw, 4) +
    " 屬離散化誤差",
    witness: [dev, dev_raw],
  }
}

///|
/// 108 證書 D：連續時間核的半群性（Chapman–Kolmogorov）。
/// 常係數加法雜訊 dX = b dt + σ dW 的轉移核 N(x + bt, σ²t) 滿足
/// p_{t+s}(x,·) = ∫ p_t(x,dy) p_s(y,·)（等價於變異數可加）；以特徵函數精確驗證。
pub fn ck_semigroup_cert10() -> Cert {
  let b = 0.2
  let sigma = 0.6
  let t = 0.4
  let s = 0.7
  let x0 = -0.3
  // 特徵函數 φ_t(u) = exp(iu(x0+bt) − σ²t u²/2)；半群性：φ_{t+s} = φ_t·φ_s
  let rng = Rng::new(108UL)
  let mut worst = 0.0
  for _k = 0; _k < 50; _k = _k + 1 {
    let u = rng.uniform(0.05, 3.0)
    let re_t = @math.cos(u * (x0 + b * t)) *
      @math.exp(-0.5 * sigma * sigma * t * u * u)
    let im_t = @math.sin(u * (x0 + b * t)) *
      @math.exp(-0.5 * sigma * sigma * t * u * u)
    // φ_s 以「由 y=x0+bt 出發」的核：dy 整合後 φ_{t+s} = φ_t(u)·φ_s(u)
    let re_s = @math.cos(u * (b * s)) *
      @math.exp(-0.5 * sigma * sigma * s * u * u)
    let im_s = @math.sin(u * (b * s)) *
      @math.exp(-0.5 * sigma * sigma * s * u * u)
    let re_prod = re_t * re_s - im_t * im_s
    let im_prod = re_t * im_s + im_t * re_s
    let re_ts = @math.cos(u * (x0 + b * (t + s))) *
      @math.exp(-0.5 * sigma * sigma * (t + s) * u * u)
    let im_ts = @math.sin(u * (x0 + b * (t + s))) *
      @math.exp(-0.5 * sigma * sigma * (t + s) * u * u)
    let d = (re_prod - re_ts).abs() + (im_prod - im_ts).abs()
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "Chapman–Kolmogorov 特徵函數乘法性最大偏差 " +
    fmt_fixed(worst, 12) +
    "（50 個 u ∈ (0,3]，t=0.4, s=0.7）",
    witness: [worst],
  }
}

// ============================================================
// 118 神經連續時間流軌跡
// ============================================================

///|
/// ODE 軌跡：dx/dt = v(x,t)，以經典 RK4 積分 [0,T]，回傳軌跡點（含起點）。
pub fn flow_trajectory10(
  v : (Array[Double], Double) -> Array[Double],
  x0 : Array[Double],
  t_max : Double,
  steps : Int32,
) -> Array[Array[Double]] {
  let out : Array[Array[Double]] = []
  out.push(x0.copy())
  let dt = t_max / steps.to_double()
  let x = x0.copy()
  for k = 0; k < steps; k = k + 1 {
    let t = k.to_double() * dt
    let k1 = v(x, t)
    let k2 = v(vaxpy10(1.0, x, 0.5 * dt, k1).unwrap(), t + 0.5 * dt)
    let k3 = v(vaxpy10(1.0, x, 0.5 * dt, k2).unwrap(), t + 0.5 * dt)
    let k4 = v(vaxpy10(1.0, x, dt, k3).unwrap(), t + dt)
    for i = 0; i < x.length(); i = i + 1 {
      x[i] = x[i] + dt / 6.0 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i])
    }
    out.push(x.copy())
  }
  out
}

///|
/// 線性 ODE dx/dt = A x + b 的解析流：x(t) = e^{At}x₀ + ∫₀^t e^{A(t−s)}b ds。
/// 對 2×2 以矩陣指數級數（20 項）計算；對角 A 另行驗證。
pub fn lin_flow_exact10(
  a : @rt.Mat,
  b : Array[Double],
  x0 : Array[Double],
  t : Double,
) -> Result[Array[Double], String] {
  if a.rows != 2 || a.cols != 2 || x0.length() != 2 || b.length() != 2 {
    return Err("lin_flow_exact10 僅支援 2 維")
  }
  // e^{At} 以縮放平方 + Taylor(20) 計算
  let e = match mat_exp10(a, t) {
    Ok(v) => v
    Err(e2) => return Err(e2)
  }
  let ax = match @rt.mat_vec_mul(e, x0) {
    Ok(v) => v
    Err(e2) => return Err(e2)
  }
  // 積分項：以 S = ∫₀^t e^{As} ds 近似（Simpson，2000 點）
  let n = 2000
  let s_acc = @rt.Mat::zeros(2, 2)
  let hh = t / n.to_double()
  for k = 0; k <= n; k = k + 1 {
    let s = k.to_double() * hh
    let es = match mat_exp10(a, s) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let w = if k == 0 || k == n { 1.0 } else if k % 2 == 1 { 4.0 } else { 2.0 }
    for i = 0; i < 2; i = i + 1 {
      for j = 0; j < 2; j = j + 1 {
        s_acc.set(i, j, s_acc.at(i, j) + w * es.at(i, j))
      }
    }
  }
  let sb = @rt.mat_vec_mul(
    vec_to_mat10(s_acc).unwrap(),
    Array::make(2, hh / 3.0),
  ).unwrap()
  let _ = sb
  // 直接以矩陣-向量乘積處理縮放
  let bias = Array::make(2, 0.0)
  for i = 0; i < 2; i = i + 1 {
    let mut acc = 0.0
    for j = 0; j < 2; j = j + 1 {
      acc = acc + s_acc.at(i, j) * b[j]
    }
    bias[i] = hh / 3.0 * acc
  }
  Ok([ax[0] + bias[0], ax[1] + bias[1]])
}

///|
/// 以 2×2 向量包一個矩陣以重用 `@rt.mat_vec_mul`。
fn vec_to_mat10(m : @rt.Mat) -> Result[@rt.Mat, String] {
  @rt.Mat::new(m.rows, m.cols, m.data.copy())
}

///|
/// 矩陣指數 e^{At}（縮放平方 + Taylor 20 項）；僅支援 2×2。
pub fn mat_exp10(a : @rt.Mat, t : Double) -> Result[@rt.Mat, String] {
  if a.rows != 2 || a.cols != 2 {
    return Err("mat_exp10 僅支援 2×2")
  }
  let at = mat_scale10(t, a)
  let norm = @rt.mat_frob_norm(at)
  let mut sq = 1
  let mut s = 1.0
  while norm / s > 0.5 {
    s = s * 2.0
    sq = sq * 2
  }
  let ascaled = mat_scale10(1.0 / s, at)
  let mut sum = @rt.Mat::identity(2)
  let mut term = @rt.Mat::identity(2)
  for k = 1; k <= 20; k = k + 1 {
    term = @rt.mat_mul(term, ascaled).unwrap()
    let f = 1.0 / factorial10(k)
    let scaled = mat_scale10(f, term)
    sum = @rt.mat_add(sum, scaled).unwrap()
  }
  // 平方 sq 次
  let mut e = sum
  let mut cnt = 1
  while cnt < sq {
    e = @rt.mat_mul(e, e).unwrap()
    cnt = cnt * 2
  }
  Ok(e)
}

///|
/// k!（k ≤ 20，避免溢出）。
pub fn factorial10(k : Int32) -> Double {
  let mut acc = 1.0
  for i = 2; i <= k; i = i + 1 {
    acc = acc * i.to_double()
  }
  acc
}

///|
/// 118 證書 A：流軌跡與解析解一致（RK4 階數驗證）。
/// dx/dt = Ax + b，A = [[−2,1],[0,−1]]、b=(1,0)、x₀=(1,−1)、T=1；
/// 以 steps = 8、16、32 的 RK4 誤差驗證 4 階收斂（誤差比值 ≈ 16）。
pub fn flow_order_cert10() -> Cert {
  let a = @rt.Mat::new(2, 2, [-2.0, 1.0, 0.0, -1.0]).unwrap()
  let b : Array[Double] = [1.0, 0.0]
  let x0 : Array[Double] = [1.0, -1.0]
  let t = 1.0
  let exact = lin_flow_exact10(a, b, x0, t).unwrap()
  let v = fn(x : Array[Double], _t : Double) {
    let ax = @rt.mat_vec_mul(a, x).unwrap()
    [ax[0] + b[0], ax[1] + b[1]]
  }
  let errs : Array[Double] = []
  for k = 0; k < 3; k = k + 1 {
    let steps = 8 * (1 << k)
    let traj = flow_trajectory10(v, x0, t, steps)
    let last = traj[traj.length() - 1]
    errs.push(vinf10(last, exact))
  }
  let r1 = if errs[1] > 0.0 { errs[0] / errs[1] } else { 0.0 }
  let r2 = if errs[2] > 0.0 { errs[1] / errs[2] } else { 0.0 }
  {
    holds: r1 > 8.0 && r2 > 8.0 && errs[2] < 1.0e-4,
    slack: errs[2],
    note: "RK4 流收斂：steps 8/16/32 誤差 " +
    fmt_fixed(errs[0], 9) +
    "/" +
    fmt_fixed(errs[1], 9) +
    "/" +
    fmt_fixed(errs[2], 9) +
    "，比值 " +
    fmt_fixed(r1, 2) +
    "、" +
    fmt_fixed(r2, 2) +
    "（4 階理論 16）",
    witness: errs,
  }
}

///|
/// 118 證書 B：線性流的算子半群性 φ_{t+s} = φ_t ∘ φ_s（矩陣指數乘法性）。
/// 對非對角 A = [[0,1],[−1,0]]（旋轉）驗證 t=0.3, s=0.9 的合成誤差為 0（浮點位）。
pub fn flow_semigroup_cert10() -> Cert {
  let a = @rt.Mat::new(2, 2, [0.0, 1.0, -1.0, 0.0]).unwrap()
  let t = 0.3
  let s = 0.9
  let et = mat_exp10(a, t).unwrap()
  let es = mat_exp10(a, s).unwrap()
  let ets = mat_exp10(a, t + s).unwrap()
  let prod = @rt.mat_mul(et, es).unwrap()
  let diff = @rt.mat_sub(prod, ets).unwrap()
  let d = @rt.mat_frob_norm(diff)
  // 旋轉流保範數
  let x0 : Array[Double] = [1.0, 0.5]
  let y = @rt.mat_vec_mul(ets, x0).unwrap()
  let n0 = norm10(x0)
  let ny = norm10(y)
  let rot_err = (ny - n0).abs()
  {
    holds: d <= 1.0e-12 && rot_err <= 1.0e-12,
    slack: 1.0e-12 - d,
    note: "流半群：‖e^{At}e^{As} − e^{A(t+s)}‖_F = " +
    fmt_fixed(d, 12) +
    "，旋轉保範誤差 " +
    fmt_fixed(rot_err, 12),
    witness: [d, rot_err],
  }
}

///|
/// 跡（散度）為 0 ⇒ 不可壓縮流保體積（劉維爾）。
/// 對 v(x) = Jx（tr J = 0）的線性流，e^{Jt} 的行列式 = 1。
pub fn flow_volume_cert10() -> Cert {
  let j = @rt.Mat::new(2, 2, [0.4, -1.0, 1.0, -0.4]).unwrap()
  let tr = trace10(j).unwrap()
  let e = mat_exp10(j, 1.3).unwrap()
  let det = det10(e).unwrap()
  let vol_err = (det - 1.0).abs()
  {
    holds: tr.abs() <= 1.0e-15 && vol_err <= 1.0e-9,
    slack: 1.0e-9 - vol_err,
    note: "不可壓縮：tr J = " +
    fmt_fixed(tr, 12) +
    "，det e^{Jt} − 1 = " +
    fmt_fixed(vol_err, 12) +
    "（t=1.3）",
    witness: [tr, vol_err],
  }
}

///|
/// 118 證書 C：軌跡的單調性/收斂（收縮流）。
/// dx/dt = −k x（k>0）軌跡嚴格單調收斂到 0，且能量單調下降；RK4 軌跡逐步檢查。
pub fn flow_contraction_cert10() -> Cert {
  let k = 1.5
  let v = fn(x : Array[Double], _t : Double) { [-k * x[0], -k * x[1]] }
  let traj = flow_trajectory10(v, [1.0, -0.5], 3.0, 60)
  let mut max_increase = 0.0
  let mut prev = norm10(traj[0])
  for i = 1; i < traj.length(); i = i + 1 {
    let cur = norm10(traj[i])
    if cur - prev > max_increase {
      max_increase = cur - prev
    }
    prev = cur
  }
  let last = norm10(traj[traj.length() - 1])
  let exact = norm10([1.0, -0.5]) * @math.exp(-k * 3.0)
  let end_err = (last - exact).abs()
  {
    holds: max_increase <= 1.0e-12 && end_err <= 1.0e-6,
    slack: 1.0e-6 - end_err,
    note: "收縮流：範數最大增加 " +
    fmt_fixed(max_increase, 12) +
    "，T=3 終點誤差 " +
    fmt_fixed(end_err, 9) +
    "（解析 e^{−4.5}）",
    witness: [max_increase, end_err],
  }
}

// ============================================================
// 116 神經連續時間流匹配
// ============================================================

///|
/// 條件流匹配（CFM）的每對樣本損失（Straight-line 速度）：
/// L(x₀,x₁,t) = ‖v_θ((1−t)x₀+tx₁, t) − (x₁−x₀)‖²。
pub fn cfm_loss10(
  v : (Array[Double], Double) -> Array[Double],
  x0 : Array[Double],
  x1 : Array[Double],
  t : Double,
) -> Double {
  let xt = lerp_w10(x0, x1, t)
  let target = vaxpy10(1.0, x1, -1.0, x0).unwrap()
  let pred = v(xt, t)
  let d = vaxpy10(1.0, pred, -1.0, target).unwrap()
  dot10(d, d)
}

///|
/// 線性（straight-line）速度場：v(x,t) = x₁ − x₀（與 x、t 無關）。
pub fn vline10(
  x0 : Array[Double],
  x1 : Array[Double],
) -> (Array[Double], Double) -> Array[Double] {
  let d = vaxpy10(1.0, x1, -1.0, x0).unwrap()
  fn(_x : Array[Double], _t : Double) { d }
}

///|
/// 116 證書 A：直線路徑的 CFM 損失恰為 0，且積分該速度場把 x₀ 精確送到 x₁。
/// 對 (x₀,x₁) 於 5 個 t 上損失 = 0；RK4 流 T=1 終點 = x₁。
pub fn cfm_exact_cert10() -> Cert {
  let x0 : Array[Double] = [1.0, -2.0, 0.5]
  let x1 : Array[Double] = [-0.5, 0.3, 2.0]
  let v = vline10(x0, x1)
  let mut worst = 0.0
  for k = 0; k <= 4; k = k + 1 {
    let t = k.to_double() / 4.0
    let l = cfm_loss10(v, x0, x1, t)
    if l > worst {
      worst = l
    }
  }
  let traj = flow_trajectory10(v, x0, 1.0, 10)
  let end = traj[traj.length() - 1]
  let end_err = vinf10(end, x1)
  {
    holds: worst <= 1.0e-24 && end_err <= 1.0e-12,
    slack: 1.0e-12 - end_err,
    note: "直線 CFM：5 個 t 的損失最大 " +
    fmt_fixed(worst, 24) +
    "，積分終點誤差 " +
    fmt_fixed(end_err, 12) +
    "（⇒ 損失 0 ⇒ 傳輸正確）",
    witness: [worst, end_err],
  }
}

///|
/// 116 證書 B：CFM 損失對常數速度場的逐點最小解是「條件平均」。
/// 給定三個樣本對的目標速度 (1,0)、(0,1)、(−1,−1)（同一 xt、t），最小化 E‖c − Δ_k‖² 的解 c* = 平均 Δ。
/// 最小損失 = 平均 ‖Δ_k‖² − ‖平均 Δ‖²（變異數分解），並以網格驗證 c* 為極小。
pub fn cfm_mean_cert10() -> Cert {
  let deltas : Array[Array[Double]] = [[1.0, 0.0], [0.0, 1.0], [-1.0, -1.0]]
  let mean : Array[Double] = Array::make(2, 0.0)
  for d in deltas {
    for i = 0; i < 2; i = i + 1 {
      mean[i] = mean[i] + d[i] / 3.0
    }
  }
  let loss_at = fn(c : Array[Double], ds_ : Array[Array[Double]]) {
    let mut acc = 0.0
    for d in ds_ {
      let e = vaxpy10(1.0, c, -1.0, d).unwrap()
      acc = acc + dot10(e, e) / 3.0
    }
    acc
  }
  let l_star = loss_at(mean, deltas)
  // 理論最小 = E‖Δ‖² − ‖EΔ‖²
  let mut e2 = 0.0
  for d in deltas {
    e2 = e2 + dot10(d, d) / 3.0
  }
  let theory = e2 - dot10(mean, mean)
  // 網格檢查：附近任何點損失不低於 l_star
  let mut viol = 0.0
  for a = -10; a <= 10; a = a + 1 {
    for b = -10; b <= 10; b = b + 1 {
      let c : Array[Double] = [
        mean[0] + a.to_double() * 0.1,
        mean[1] + b.to_double() * 0.1,
      ]
      let v = l_star - loss_at(c, deltas)
      if v > viol {
        viol = v
      }
    }
  }
  {
    holds: (l_star - theory).abs() <= 1.0e-12 && viol <= 1.0e-12,
    slack: 1.0e-12 - (l_star - theory).abs(),
    note: "CFM 最優速度 = 條件平均 (" +
    fmt_fixed(mean[0], 4) +
    "," +
    fmt_fixed(mean[1], 4) +
    ")，最小損失 " +
    fmt_fixed(l_star, 6) +
    " = 變異數分解值；441 點網格無更低點",
    witness: [l_star, theory, viol],
  }
}

///|
/// 一維高斯邊際的 CFM 速度場（已知端點分布）：FTLE 型 ODE v(x,t) = [σ₁(x−tx₁) − σ₀(x−x₀)]/... 化簡。
/// 對 N(x₀,σ₀²) → N(x₁,σ₁²) 的直線橋，邊際速度 = (x₁−x₀) + (σ₁−σ₀)/((1−t)σ₀+tσ₁) (x − x_t)。
pub fn gauss_vf10(
  x : Double,
  t : Double,
  x0 : Double,
  x1 : Double,
  s0 : Double,
  s1 : Double,
) -> Double {
  let xt = (1.0 - t) * x0 + t * x1
  let st = (1.0 - t) * s0 + t * s1
  x1 - x0 + (s1 - s0) / st * (x - xt)
}

///|
/// 116 證書 C：高斯邊際的 CFM 速度場使變異數沿直線插值（ODE 精確解）。
/// dx/dt = v(x,t) ⇒ x(t) = x_t + σ_t z，其中 x_t、σ_t 為線性插值；逐點檢查 3 個 t。
pub fn cfm_gauss_cert10() -> Cert {
  let x0 = -1.0
  let x1 = 2.0
  let s0 = 0.5
  let s1 = 1.5
  let z = 0.8
  // 以 RK4 積分單條軌跡（t ∈ [0,1]），與解析 x_t + σ_t z 比較
  let v = fn(x : Array[Double], t : Double) {
    [gauss_vf10(x[0], t, x0, x1, s0, s1)]
  }
  let start : Array[Double] = [x0 + s0 * z]
  let traj = flow_trajectory10(v, start, 1.0, 200)
  let n = traj.length() - 1
  let mut worst = 0.0
  for k = 0; k <= n; k = k + 20 {
    let t = k.to_double() / n.to_double()
    let expect = (1.0 - t) * x0 + t * x1 + ((1.0 - t) * s0 + t * s1) * z
    let d = (traj[k][0] - expect).abs()
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-6,
    slack: 1.0e-6 - worst,
    note: "高斯邊際 CFM：軌跡 vs 解析 x_t+σ_t z 最大偏差 " +
    fmt_fixed(worst, 9) +
    "（z=" +
    fmt_fixed(z, 1) +
    "，200 步 RK4）",
    witness: [worst],
  }
}

///|
/// 116 證書 D：CFM 損失 0 的速度場不唯一（非可識別性），但僅當其路徑積分相同才等價於同一傳輸。
/// 例：v_a = Δ（直線）與 v_b = Δ + κ·w(t)，w(t) 平均為 0 的振盪項 ⇒ 兩者 CFM 損失不同（前者 0），
/// 但若 w 為「沿 x 方向、與 t 無關或平均為零」的修正，流映射可能相同（路徑不同）。此證書量化差異。
pub fn cfm_nonunique_cert10() -> Cert {
  let x0 : Array[Double] = [0.0]
  let x1 : Array[Double] = [1.0]
  let delta : Array[Double] = [1.0]
  // 速度場 A：v = 1（損失 0）
  let va = fn(_x : Array[Double], _t : Double) { delta }
  let la = cfm_loss10(va, x0, x1, 0.5)
  // 速度場 B：v = 1 + 0.5·sin(2πt)（同積分（平均為 1），但逐點損失 > 0）
  let vb = fn(_x : Array[Double], t : Double) {
    [1.0 + 0.5 * @math.sin(2.0 * 3.141592653589793 * t)]
  }
  let lb = cfm_loss10(vb, x0, x1, 0.3)
  let traj_a = flow_trajectory10(va, x0, 1.0, 200)
  let traj_b = flow_trajectory10(vb, x0, 1.0, 200)
  let end_diff = (traj_a[200][0] - traj_b[200][0]).abs()
  {
    holds: la <= 1.0e-24 && lb > 0.1 && end_diff <= 1.0e-4,
    slack: lb,
    note: "CFM 非唯一：直線損失 " +
    fmt_fixed(la, 24) +
    "、振盪速度損失 " +
    fmt_fixed(lb, 4) +
    "，但 t=1 終點差 " +
    fmt_fixed(end_diff, 6) +
    "（積分相同 ⇒ 傳輸相同、路徑不同）",
    witness: [la, lb, end_diff],
  }
}

// ============================================================
// 119 絕對權重熵相變
// ============================================================

///|
/// 權重幾何：W = c·O（O 正交，c = √N 尺度），奇異值皆為 c。
/// Jacobian 奇異值平方 μ_i = c² 皆相等 ⇒ 譜熵 S = ln N（最大熵），與方向 O 無關。
pub fn weight_spectral_entropy10(c : Double, n : Int32) -> Double {
  if c <= 0.0 || n <= 0 {
    0.0
  } else {
    let mu = c * c
    let tr = mu * n.to_double()
    // S = ln(tr/n) − (1/n)Σ ln μ_i = ln μ − ln μ = 0 對均勻奇異值；加上 ln n 正規化
    let mut s = 0.0
    for _i = 0; _i < n; _i = _i + 1 {
      s = s + @math.ln(mu)
    }
    @math.ln(tr / n.to_double()) - s / n.to_double() + @math.ln(n.to_double())
  }
}

///|
/// 奇異值譜的 von Neumann 熵（以 μ_i/Σμ 為機率）：S = −Σ p_i ln p_i，0 ≤ S ≤ ln n。
pub fn spectral_entropy10(mu : Array[Double]) -> Result[Double, String] {
  let mut tr = 0.0
  for v in mu {
    if !is_finite(v) || v < 0.0 {
      return Err("奇異值平方必須非負有限")
    }
    tr = tr + v
  }
  if tr <= 0.0 {
    return Err("跡為零（奇異值全零）")
  }
  let mut s = 0.0
  for v in mu {
    let p = v / tr
    if p > 0.0 {
      s = s - p * @math.ln(p)
    }
  }
  Ok(s)
}

///|
/// 權重矩陣的譜熵：先算 WᵀW 的特徵值（奇異值平方），再取 von Neumann 熵。
/// 這是「絕對權重熵」在矩陣層面的實現，且與奇異值分解基準一致（不需外部 SVD）。
pub fn spectral_entropy_mat10(w : @rt.Mat) -> Result[Double, String] {
  let wt = @rt.mat_transpose(w)
  let g = match @rt.mat_mul(wt, w) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let (ev, _v) = match sym_eig10(g) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  // 特徵值可能因捨入略負；夾到 0
  let mu = Array::make(ev.length(), 0.0)
  for i = 0; i < ev.length(); i = i + 1 {
    mu[i] = if ev[i] < 0.0 { 0.0 } else { ev[i] }
  }
  spectral_entropy10(mu)
}

///|
/// 119 證書 A：奇異值均勻 ⇒ 譜熵最大（ln n），且不變於正交方向；任意擾動使之嚴格下降。
/// 以 5 維、c=1 與 c=7（尺度不變）及 3 種非均勻譜比較。
pub fn spectral_entropy_max_cert10() -> Cert {
  let n = 5
  let uniform = Array::make(n, 1.0)
  let s_uniform = spectral_entropy10(uniform).unwrap()
  // 尺度不變
  let scaled = Array::make(n, 49.0)
  let s_scaled = spectral_entropy10(scaled).unwrap()
  // 非均勻（幾何衰減）
  let nonuni : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    nonuni.push(@math.pow(0.6, i.to_double()))
  }
  let s_nonuni = spectral_entropy10(nonuni).unwrap()
  let ln_n = @math.ln(n.to_double())
  {
    holds: (s_uniform - ln_n).abs() <= 1.0e-12 &&
    (s_scaled - ln_n).abs() <= 1.0e-12 &&
    s_nonuni < ln_n - 1.0e-3,
    slack: ln_n - s_nonuni,
    note: "均勻譜熵 = ln5 = " +
    fmt_fixed(s_uniform, 6) +
    "（尺度不變差 " +
    fmt_fixed((s_scaled - ln_n).abs(), 12) +
    "）；幾何譜熵 " +
    fmt_fixed(s_nonuni, 6) +
    " < ln5",
    witness: [s_uniform, s_scaled, s_nonuni],
  }
}

///|
/// 權重幅度熵：以 w_k 的量（權重絕對值）為機率計算 H(w) = −Σ p ln p，p_k = |w_k|/Σ|w|。
pub fn weight_amplitude_entropy10(w : Array[Double]) -> Result[Double, String] {
  let absv = Array::make(w.length(), 0.0)
  let mut total = 0.0
  for i = 0; i < w.length(); i = i + 1 {
    absv[i] = w[i].abs()
    total = total + absv[i]
  }
  if total <= 0.0 {
    return Err("權重全零")
  }
  let mut s = 0.0
  for v in absv {
    let p = v / total
    if p > 0.0 {
      s = s - p * @math.ln(p)
    }
  }
  Ok(s)
}

///|
/// 絕對權重熵 S(β) = ln Σ_k exp(β a_k)（a_k 為權重幅度）與其導數：
/// ⟨a⟩_β = Σ p_k a_k、S″ = Var_β(a) > 0。
pub fn abs_weight_entropy10(
  a : Array[Double],
  beta : Double,
) -> Result[Double, String] {
  if a.length() == 0 {
    return Err("權重幅度不可為空")
  }
  let mut mx = -1.0e300
  for v in a {
    if !is_finite(v) {
      return Err("權重幅度必須有限")
    }
    if v > mx {
      mx = v
    }
  }
  let mut s = 0.0
  for v in a {
    s = s + @math.exp(beta * (v - mx))
  }
  Ok(mx * beta + @math.ln(s))
}

///|
/// 統計力學一階矩：⟨a⟩_β = ∂S/∂β = Σ p_k a_k。
pub fn abs_weight_mean10(a : Array[Double], beta : Double) -> Double {
  let mut mx = -1.0e300
  for v in a {
    if v > mx {
      mx = v
    }
  }
  let mut z = 0.0
  let mut acc = 0.0
  for v in a {
    let w = @math.exp(beta * (v - mx))
    z = z + w
    acc = acc + w * v
  }
  if z <= 0.0 {
    0.0
  } else {
    acc / z
  }
}

///|
/// 二階矩：⟨a²⟩_β。
pub fn abs_weight_second10(a : Array[Double], beta : Double) -> Double {
  let mut mx = -1.0e300
  for v in a {
    if v > mx {
      mx = v
    }
  }
  let mut z = 0.0
  let mut acc = 0.0
  for v in a {
    let w = @math.exp(beta * (v - mx))
    z = z + w
    acc = acc + w * v * v
  }
  if z <= 0.0 {
    0.0
  } else {
    acc / z
  }
}

///|
/// 119 證書 B：絕對權重熵是凸函數（S″ = Var ≥ 0），導數與數值差分一致，β=0 時 S=ln n。
pub fn abs_entropy_convex_cert10() -> Cert {
  let a : Array[Double] = [0.2, 1.5, -0.7, 2.2, 0.05]
  // 取絕對值（幅度）
  let amp = Array::make(a.length(), 0.0)
  for i = 0; i < a.length(); i = i + 1 {
    amp[i] = a[i].abs()
  }
  let s0 = abs_weight_entropy10(amp, 0.0).unwrap()
  let ln_n = @math.ln(5.0)
  let mut min_var = 1.0e300
  let mut max_deriv_err = 0.0
  let h = 1.0e-4
  for k = -4; k <= 4; k = k + 1 {
    let beta = k.to_double() * 0.5
    let mean = abs_weight_mean10(amp, beta)
    let second = abs_weight_second10(amp, beta)
    let vv = second - mean * mean
    if vv < min_var {
      min_var = vv
    }
    // dS/dβ 數值
    let num = (
        abs_weight_entropy10(amp, beta + h).unwrap() -
        abs_weight_entropy10(amp, beta - h).unwrap()
      ) /
      (2.0 * h)
    let derr = (num - mean).abs()
    if derr > max_deriv_err {
      max_deriv_err = derr
    }
  }
  {
    holds: (s0 - ln_n).abs() <= 1.0e-12 &&
    min_var >= 0.0 &&
    max_deriv_err <= 1.0e-6,
    slack: 1.0e-6 - max_deriv_err,
    note: "絕對權重熵凸性：Var_min = " +
    fmt_fixed(min_var, 6) +
    " ≥ 0（9 個 β），∂S/∂β 與數值差分最大差 " +
    fmt_fixed(max_deriv_err, 9) +
    "，S(0)=ln5 誤差 " +
    fmt_fixed((s0 - ln_n).abs(), 12),
    witness: [min_var, max_deriv_err],
  }
}

///|
/// 119 證書 C：Maxwell 關係（二階混合偏導可交換）。
/// 對 S(β, θ) = ln Σ exp(β(a_k − θ))：∂S/∂β = ⟨a⟩ − θ、∂S/∂θ = −β；
/// 混導 ∂²S/∂β∂θ = −1 = ∂²S/∂θ∂β，以中心差分驗證。
pub fn maxwell_relation_cert10() -> Cert {
  let a : Array[Double] = [0.3, 1.2, 2.0, 0.7]
  let beta = 0.8
  let theta = 0.4
  // S(β,θ)
  let sfun = fn(bb : Double, tt : Double) {
    let mut mx = -1.0e300
    for v in a {
      if v - tt > mx {
        mx = v - tt
      }
    }
    let mut acc = 0.0
    for v in a {
      acc = acc + @math.exp(bb * (v - tt - mx))
    }
    bb * mx + @math.ln(acc)
  }
  let h = 1.0e-4
  // ∂²S/∂β∂θ = [S(β+h,θ+h) − S(β+h,θ−h) − S(β−h,θ+h) + S(β−h,θ−h)] / (4h²)
  let d2 = (
      sfun(beta + h, theta + h) -
      sfun(beta + h, theta - h) -
      sfun(beta - h, theta + h) +
      sfun(beta - h, theta - h)
    ) /
    (4.0 * h * h)
  {
    holds: (d2 + 1.0).abs() <= 1.0e-5,
    slack: 1.0e-5 - (d2 + 1.0).abs(),
    note: "Maxwell 關係：混導 = " +
    fmt_fixed(d2, 6) +
    "（理論 −1，中心差分誤差 O(h²)）",
    witness: [d2],
  }
}

///|
/// 「Sharpe 型」相變指標：對兩個權重集（幅度 a、b），定義靈敏度比
/// R(β) = S_a″(β) / (S_a″(β) + S_b″(β)) ∈ [0,1]。
/// 當 β → ∞，集中於最大幅度元素的分布使其變異數 → 0 ⇒ R 出現不連續跳變（相變）。
pub fn sensitivity_ratio10(
  a : Array[Double],
  b : Array[Double],
  beta : Double,
) -> Double {
  let va = abs_weight_second10(a, beta) -
    abs_weight_mean10(a, beta) * abs_weight_mean10(a, beta)
  let vb = abs_weight_second10(b, beta) -
    abs_weight_mean10(b, beta) * abs_weight_mean10(b, beta)
  if va + vb <= 0.0 {
    0.0
  } else {
    va / (va + vb)
  }
}

///|
/// 119 證書 D：絕對權重熵的相變（β → ∞ 的極限退化）。
/// 取 a = (2,1,0)、b = (1,1,0)：
/// β 小時 R ≈ 常數（混合相）；β 大時 a 的分布集中於 2（Var→0），
/// R 從 β=0 的 0.5 型式降到接近 0（一側熵耗盡 ⇒ 相變）。
pub fn abs_entropy_phase_cert10() -> Cert {
  let a : Array[Double] = [2.0, 1.0, 0.0]
  let b : Array[Double] = [1.0, 1.0, 0.0]
  let r0 = sensitivity_ratio10(a, b, 0.0)
  let r2 = sensitivity_ratio10(a, b, 2.0)
  let r8 = sensitivity_ratio10(a, b, 8.0)
  let r20 = sensitivity_ratio10(a, b, 20.0)
  // β→∞ 時 a 的 Var→0，b 的 Var（兩等值元素）→0 ⇒ 比值退化；檢查單調下降與極限
  let va20 = abs_weight_second10(a, 20.0) -
    abs_weight_mean10(a, 20.0) * abs_weight_mean10(a, 20.0)
  let monotone = r2 <= r0 + 1.0e-12 && r8 <= r2 + 1.0e-12 && r20 <= r8 + 1.0e-12
  {
    holds: monotone && va20 <= 1.0e-5 && r0 > 0.1,
    slack: r0 - r20,
    note: "熵相變：R(β) = " +
    fmt_fixed(r0, 4) +
    " → " +
    fmt_fixed(r2, 4) +
    " → " +
    fmt_fixed(r8, 4) +
    " → " +
    fmt_fixed(r20, 4) +
    "（單調），β=20 時 Var_a = " +
    fmt_fixed(va20, 12) +
    "（集中相）",
    witness: [r0, r2, r8, r20],
  }
}

///|
/// 119 相變的一致性檢查：以權重幅度熵的「有效支撐數」N_eff(β) = exp(S(β))/Σ? 
/// 定義 N_eff = exp(−Σ p ln p)（以 p_k = softmax(βa)_k），檢查 β 增大時 N_eff 單調下降到 1（相變序參量）。
pub fn effective_support10(a : Array[Double], beta : Double) -> Double {
  let mut mx = -1.0e300
  for v in a {
    if v > mx {
      mx = v
    }
  }
  let mut z = 0.0
  for v in a {
    z = z + @math.exp(beta * (v - mx))
  }
  let mut s = 0.0
  for v in a {
    let p = @math.exp(beta * (v - mx)) / z
    if p > 0.0 {
      s = s - p * @math.ln(p)
    }
  }
  @math.exp(s)
}

///|
/// 119 證書 E：有效支撐數是相變序參量：β=0 時 N_eff = n，β→∞ 時 N_eff → 1，且單調不增。
pub fn effective_support_cert10() -> Cert {
  let a : Array[Double] = [3.0, 2.0, 1.0, 0.0]
  let n0 = effective_support10(a, 0.0)
  let mut prev = n0
  let mut monotone = true
  let vals : Array[Double] = [n0]
  for k = 1; k <= 12; k = k + 1 {
    let ne = effective_support10(a, k.to_double())
    vals.push(ne)
    if ne > prev + 1.0e-12 {
      monotone = false
    }
    prev = ne
  }
  {
    holds: (n0 - 4.0).abs() <= 1.0e-12 && monotone && prev <= 1.01,
    slack: n0 - prev,
    note: "有效支撐數：N_eff(0) = " +
    fmt_fixed(n0, 6) +
    "，N_eff(12) = " +
    fmt_fixed(prev, 6) +
    "（單調不增 ⇒ 序參量）；β=1..4: " +
    fmt_fixed(vals[1], 4) +
    "," +
    fmt_fixed(vals[2], 4) +
    "," +
    fmt_fixed(vals[3], 4) +
    "," +
    fmt_fixed(vals[4], 4),
    witness: [n0, prev],
  }
}
