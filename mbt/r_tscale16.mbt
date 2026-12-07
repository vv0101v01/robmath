///|
/// 第十六輪（B）：時間—圖—多尺度八名詞（143–150）
/// - 143 動態與時變圖拉普拉斯：L=D−A、二次型恆等式、熱流能量衰減
/// - 144 時間解析度不變權重算子：週期線性插值細化/抽樣限制、匹配尺度平滑之交換性、金字塔
/// - 145 連續時間圖與腦網權重流：共識梯度流、Kuramoto 相位鎖定、邊權重 OU 收縮流
/// - 146 時空解耦傅立葉與小波權重算子：Haar 完美重構+Parseval、可分離 2D 譜（復用 dft10）、時空交換性
/// - 147 時間加權脈衝編碼權重：衰減脈衝編碼/解碼、幅度重構、平移協變
/// - 148 流匹配與整流流迭代採樣：直線流精確 Euler（復用 flow_trajectory10）、
///       CFM 損失歸零（復用 cfm_loss10）、整流直化保持邊際
/// - 149 多尺度均質化與慢快迭代分離：快週期平均=均質化係數、O(ε) 漸近界（對解析解）、慢快分離迭代
/// - 150 隨機近似與多時間尺度雙迴圈迭代：Robbins–Monro 誤差精確解 1/(n+1)、步長條件、快慢分離

///|
/// 143 計算機定義：圖拉普拉斯 L = D − A（對稱加權鄰接矩陣）。
pub fn graph_laplacian16(
  adj : Array[Array[Double]],
) -> Result[Array[Array[Double]], String] {
  let n = adj.length()
  if n == 0 {
    return Err("graph_laplacian16: 非空圖")
  }
  let l : Array[Array[Double]] = Array::make(n, [])
  for i = 0; i < n; i = i + 1 {
    if adj[i].length() != n {
      return Err("graph_laplacian16: 須為方陣")
    }
    let row = Array::make(n, 0.0)
    let mut deg = 0.0
    for j = 0; j < n; j = j + 1 {
      if (adj[i][j] - adj[j][i]).abs() > 1.0e-15 {
        return Err("graph_laplacian16: 鄰接須對稱")
      }
      if adj[i][j] < -1.0e-15 {
        return Err("graph_laplacian16: 權重須非負")
      }
      deg = deg + adj[i][j]
      row[j] = -adj[i][j]
    }
    row[i] = deg
    l[i] = row
  }
  Ok(l)
}

///|
/// 143 計算機定義：二次型 xᵀLx。
pub fn lap_quad16(
  l : Array[Array[Double]],
  x : Array[Double],
) -> Result[Double, String] {
  if l.length() != x.length() {
    return Err("lap_quad16: 維度不符")
  }
  let mut s = 0.0
  for i = 0; i < l.length(); i = i + 1 {
    let mut lx = 0.0
    for j = 0; j < l.length(); j = j + 1 {
      lx = lx + l[i][j] * x[j]
    }
    s = s + x[i] * lx
  }
  Ok(s)
}

///|
/// 143 計算機定義：圖熱流一步 x' = x − dt·Lx（顯式 Euler）。
pub fn heat_step16(
  x : Array[Double],
  adj : Array[Array[Double]],
  dt : Double,
) -> Result[Array[Double], String] {
  let l = graph_laplacian16(adj).unwrap()
  if l.length() != x.length() {
    return Err("heat_step16: 維度不符")
  }
  let out = Array::make(x.length(), 0.0)
  for i = 0; i < x.length(); i = i + 1 {
    let mut lx = 0.0
    for j = 0; j < x.length(); j = j + 1 {
      lx = lx + l[i][j] * x[j]
    }
    out[i] = x[i] - dt * lx
  }
  Ok(out)
}

///|
/// 143 證書 A（143.1）：二次型恆等式 xᵀLx = ½Σᵢⱼ wᵢⱼ(xᵢ−xⱼ)²（err=0）。
/// 路徑圖 P₃、x=[1,2,3]：兩邊各 (1−2)²、(2−3)²，計雙向共 4 項/2 = 2。
pub fn lap_quadratic_cert16() -> Cert {
  let adj : Array[Array[Double]] = [
    [0.0, 1.0, 0.0],
    [1.0, 0.0, 1.0],
    [0.0, 1.0, 0.0],
  ]
  let l = graph_laplacian16(adj).unwrap()
  let x : Array[Double] = [1.0, 2.0, 3.0]
  let q = lap_quad16(l, x).unwrap()
  let mut half = 0.0
  for i = 0; i < 3; i = i + 1 {
    for j = 0; j < 3; j = j + 1 {
      half = half + adj[i][j] * (x[i] - x[j]) * (x[i] - x[j])
    }
  }
  half = half / 2.0
  {
    holds: (q - half).abs() <= 1.0e-12 && (q - 2.0).abs() <= 1.0e-12,
    slack: -(q - half).abs(),
    note: "143.1 二次型恆等式：xᵀLx=" +
    fmt_fixed(q, 3) +
    " = ½Σw(xᵢ−xⱼ)²=" +
    fmt_fixed(half, 3),
    witness: [q, half],
  }
}

///|
/// 143 證書 B（143.2）：L·𝟙 = 0；二次型=0 ⟺ x 為常數（連通圖）；非零常數向量外皆正。
pub fn lap_kernel_cert16() -> Cert {
  let adj : Array[Array[Double]] = [
    [0.0, 1.0, 0.0],
    [1.0, 0.0, 1.0],
    [0.0, 1.0, 0.0],
  ]
  let l = graph_laplacian16(adj).unwrap()
  let one : Array[Double] = [1.0, 1.0, 1.0]
  let mut err1 = 0.0
  for i = 0; i < 3; i = i + 1 {
    let mut s = 0.0
    for j = 0; j < 3; j = j + 1 {
      s = s + l[i][j] * one[j]
    }
    err1 = max16(err1, s.abs())
  }
  let q_const = lap_quad16(l, one).unwrap()
  let x : Array[Double] = [1.0, 2.0, 1.5]
  let q_var = lap_quad16(l, x).unwrap()
  {
    holds: err1 <= 1.0e-15 && q_const.abs() <= 1.0e-15 && q_var > 0.1,
    slack: q_var - err1,
    note: "143.2 L𝟙=0 誤差 " +
    fmt_fixed(err1, 3) +
    "；常數 xᵀLx=" +
    fmt_fixed(q_const, 3) +
    "；非常數 xᵀLx=" +
    fmt_fixed(q_var, 3) +
    " > 0",
    witness: [err1, q_const, q_var],
  }
}

///|
/// 143 證書 C（143.3）：熱流能量 E=xᵀLx 單調衰減（dt=0.1、50 步、P₃），且 E_final ≤ 1e-3·E₀。
pub fn heat_energy_cert16() -> Cert {
  let adj : Array[Array[Double]] = [
    [0.0, 1.0, 0.0],
    [1.0, 0.0, 1.0],
    [0.0, 1.0, 0.0],
  ]
  let l = graph_laplacian16(adj).unwrap()
  let mut x : Array[Double] = [1.0, 2.0, 3.0]
  let mut e0 = lap_quad16(l, x).unwrap()
  let mut prev = e0
  let mut monotone = true
  for _k = 0; _k < 50; _k = _k + 1 {
    x = heat_step16(x, adj, 0.1).unwrap()
    let e = lap_quad16(l, x).unwrap()
    if e > prev + 1.0e-12 {
      monotone = false
    }
    prev = e
  }
  if e0 <= 0.0 {
    e0 = 1.0
  }
  {
    holds: monotone && prev <= 1.0e-3 * e0,
    slack: 1.0e-3 * e0 - prev,
    note: "143.3 熱流能量單調=" +
    fbool16(monotone) +
    "；E: " +
    fmt_fixed(e0, 4) +
    "→" +
    fmt_fixed(prev, 4),
    witness: [prev, e0],
  }
}

// ============================================================
// 144 時間解析度不變權重算子
// ============================================================

///|
/// 144 計算機定義：週期線性插值細化（解析度加倍，長度 2n）：y[2i]=x[i]，y[2i+1]=(x[i]+x[i+1])/2。
pub fn refine_lin16(x : Array[Double]) -> Result[Array[Double], String] {
  let n = x.length()
  if n < 2 {
    return Err("refine_lin16: 長度至少 2")
  }
  let out = Array::make(2 * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    out[2 * i] = x[i]
    out[2 * i + 1] = (x[i] + x[(i + 1) % n]) / 2.0
  }
  Ok(out)
}

///|
/// 144 計算機定義：抽樣限制（偶數點取樣，解析度減半）：z[i]=y[2i]。
pub fn restrict_sample16(y : Array[Double]) -> Result[Array[Double], String] {
  if y.length() % 2 != 0 {
    return Err("restrict_sample16: 長度須為偶數")
  }
  let n = y.length() / 2
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    out[i] = y[2 * i]
  }
  Ok(out)
}

///|
/// 144 計算機定義：粗網格平滑 T_c(x)_i = (x_i + x_{i+1})/2（週期）。
pub fn shift_avg16(x : Array[Double]) -> Result[Array[Double], String] {
  let n = x.length()
  if n < 2 {
    return Err("shift_avg16: 長度至少 2")
  }
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    out[i] = (x[i] + x[(i + 1) % n]) / 2.0
  }
  Ok(out)
}

///|
/// 144 計算機定義：細網格平滑 T_f(y)_i = (y_i + y_{i+2})/2（週期、半徑 2 = 粗網格之匹配物理尺度）。
pub fn shift_avg_fine16(y : Array[Double]) -> Result[Array[Double], String] {
  let n = y.length()
  if n < 3 {
    return Err("shift_avg_fine16: 長度至少 3")
  }
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    out[i] = (y[i] + y[(i + 2) % n]) / 2.0
  }
  Ok(out)
}

///|
/// 144 演算法：多解析度金字塔——逐級限制（下採樣）鏈。
pub fn pyramid16(
  x : Array[Double],
  levels : Int32,
) -> Result[Array[Array[Double]], String] {
  let out : Array[Array[Double]] = [x.copy()]
  let mut cur = x.copy()
  for _k = 0; _k < levels; _k = _k + 1 {
    if cur.length() % 2 != 0 || cur.length() < 2 {
      return Err("pyramid16: 層級超出可分長度")
    }
    cur = restrict_sample16(cur).unwrap()
    out.push(cur.copy())
  }
  Ok(out)
}

///|
/// 144 證書 A（144.1）：完美重構 R∘M = id（err=0）。
pub fn refine_restrict_cert16() -> Cert {
  let x : Array[Double] = [1.0, -2.0, 0.5, 3.0, 0.0, 2.5]
  let y = refine_lin16(x).unwrap()
  let z = restrict_sample16(y).unwrap()
  let mut err = 0.0
  for i = 0; i < x.length(); i = i + 1 {
    err = max16(err, (z[i] - x[i]).abs())
  }
  {
    holds: err <= 1.0e-15,
    slack: -err,
    note: "144.1 完美重構 restrict∘refine=id：誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 144 證書 B（144.2）：解析度不變（匹配物理尺度之平滑交換性）T_f∘M = M∘T_c（err=0）。
pub fn resolution_invariant_cert16() -> Cert {
  let x : Array[Double] = [1.0, -2.0, 0.5, 3.0, 0.0, 2.5]
  let lhs = shift_avg_fine16(refine_lin16(x).unwrap()).unwrap()
  let rhs = refine_lin16(shift_avg16(x).unwrap()).unwrap()
  let mut err = 0.0
  for i = 0; i < lhs.length(); i = i + 1 {
    err = max16(err, (lhs[i] - rhs[i]).abs())
  }
  {
    holds: err <= 1.0e-15,
    slack: -err,
    note: "144.2 解析度不變 T_f∘refine = refine∘T_c：誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 144 證書 C（144.3）：金字塔逐級限制之尺度鏈正確（每級長度減半、粗級=抽樣序列）。
pub fn pyramid_cert16() -> Cert {
  let x : Array[Double] = [8.0, 4.0, 2.0, 1.0, 1.0, 2.0, 4.0, 8.0]
  let p = pyramid16(x, 3).unwrap()
  let ok_lens = p.length() == 4 &&
    p[1].length() == 4 &&
    p[2].length() == 2 &&
    p[3].length() == 1
  let ok_vals = (p[1][0] - 8.0).abs() <= 1.0e-15 &&
    (p[2][0] - 8.0).abs() <= 1.0e-15 &&
    (p[3][0] - 8.0).abs() <= 1.0e-15
  {
    holds: ok_lens && ok_vals,
    slack: if ok_lens && ok_vals {
      1.0
    } else {
      -1.0
    },
    note: "144.3 金字塔 8→4→2→1 長度鏈=" +
    fbool16(ok_lens) +
    "；首點抽樣=" +
    fbool16(ok_vals),
    witness: [p[1].length().to_double(), p[2].length().to_double(), p[3][0]],
  }
}

// ============================================================
// 145 連續時間圖與腦網權重流
// ============================================================

///|
/// 145 計算機定義：共識梯度流一步 θ' = θ − dt·Lθ（連續時間圖上節點狀態之權重流）。
pub fn consensus_step16(
  theta : Array[Double],
  adj : Array[Array[Double]],
  dt : Double,
) -> Result[Array[Double], String] {
  heat_step16(theta, adj, dt)
}

///|
/// 145 計算機定義：Kuramoto 加權耦合一步 θ'ᵢ = θᵢ + dt·(ωᵢ + K·Σⱼ wᵢⱼ sin(θⱼ−θᵢ))。
pub fn kuramoto_step16(
  theta : Array[Double],
  omega : Array[Double],
  adj : Array[Array[Double]],
  k : Double,
  dt : Double,
) -> Result[Array[Double], String] {
  let n = theta.length()
  if omega.length() != n {
    return Err("kuramoto_step16: ω 維度不符")
  }
  if adj.length() != n {
    return Err("kuramoto_step16: 圖維度不符")
  }
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    if adj[i].length() != n {
      return Err("kuramoto_step16: 鄰接須方陣")
    }
    let mut coupling = 0.0
    for j = 0; j < n; j = j + 1 {
      coupling = coupling + adj[i][j] * @math.sin(theta[j] - theta[i])
    }
    out[i] = theta[i] + dt * (omega[i] + k * coupling)
  }
  Ok(out)
}

///|
/// 145 計算機定義：相位同步序參量 r = |Σⱼ e^{iθⱼ}|/n（腦網功能連通之同步度量）。
pub fn sync_order16(theta : Array[Double]) -> Result[Double, String] {
  let n = theta.length()
  if n == 0 {
    return Err("sync_order16: 非空")
  }
  let mut re = 0.0
  let mut im = 0.0
  for i = 0; i < n; i = i + 1 {
    re = re + @math.cos(theta[i])
    im = im + @math.sin(theta[i])
  }
  Ok((re * re + im * im).sqrt() / n.to_double())
}

///|
/// 145 計算機定義：邊權重 OU 平均回歸流 w' = w − λ·dt·(w − w̄)（連通權重之連續時間收縮）。
pub fn conn_flow16(
  w : Array[Double],
  w_bar : Array[Double],
  lam : Double,
  dt : Double,
) -> Result[Array[Double], String] {
  if w.length() != w_bar.length() {
    return Err("conn_flow16: 維度不符")
  }
  let out = Array::make(w.length(), 0.0)
  for i = 0; i < w.length(); i = i + 1 {
    out[i] = w[i] - lam * dt * (w[i] - w_bar[i])
  }
  Ok(out)
}

///|
/// 145 證書 A（145.1）：共識梯度流之方差單調衰減且 → 0（P₃、dt=0.1、200 步）。
pub fn consensus_var_cert16() -> Cert {
  let adj : Array[Array[Double]] = [
    [0.0, 1.0, 0.0],
    [1.0, 0.0, 1.0],
    [0.0, 1.0, 0.0],
  ]
  let mut x : Array[Double] = [1.0, 2.0, 3.0]
  let var_of = fn(a : Array[Double]) {
    let n = a.length()
    let mut m = 0.0
    for i = 0; i < n; i = i + 1 {
      m = m + a[i]
    }
    m = m / n.to_double()
    let mut v = 0.0
    for i = 0; i < n; i = i + 1 {
      v = v + (a[i] - m) * (a[i] - m)
    }
    v
  }
  let v0 = var_of(x)
  let mut prev = v0
  let mut monotone = true
  for _k = 0; _k < 200; _k = _k + 1 {
    x = consensus_step16(x, adj, 0.1).unwrap()
    let v = var_of(x)
    if v > prev + 1.0e-12 {
      monotone = false
    }
    prev = v
  }
  {
    holds: monotone && prev <= 1.0e-6 * v0,
    slack: 1.0e-6 * v0 - prev,
    note: "145.1 共識方差單調=" +
    fbool16(monotone) +
    "；Var " +
    fmt_fixed(v0, 4) +
    "→" +
    fmt_fixed(prev, 4),
    witness: [prev, v0],
  }
}

///|
/// 145 證書 B（145.2）：Kuramoto 兩節點相位鎖定——ω=0、K=1、Δθ₀=0.8 時 Δθ→0、r→1。
pub fn kuramoto_sync_cert16() -> Cert {
  let adj : Array[Array[Double]] = [[0.0, 1.0], [1.0, 0.0]]
  let mut th : Array[Double] = [0.0, 0.8]
  let omega : Array[Double] = [0.0, 0.0]
  for _k = 0; _k < 400; _k = _k + 1 {
    th = kuramoto_step16(th, omega, adj, 1.0, 0.05).unwrap()
  }
  let delta = (th[1] - th[0]).abs()
  let r = sync_order16(th).unwrap()
  {
    holds: delta <= 1.0e-8 && r >= 1.0 - 1.0e-8,
    slack: -delta,
    note: "145.2 Kuramoto 鎖定：|Δθ|=" +
    fmt_fixed(delta, 3) +
    "；同步序 r=" +
    fmt_fixed(r, 6),
    witness: [delta, r],
  }
}

///|
/// 145 證書 C（145.3）：邊權重 OU 流收縮——數值=(1−λdt)^n·err₀（逐點誤差≤1e-12），
/// 且與連續極限 e^{−λt} 相差 ≤ 2e-3。
pub fn conn_contraction_cert16() -> Cert {
  let lam = 0.5
  let dt = 0.01
  let mut w : Array[Double] = [3.0, -1.0]
  let w_bar : Array[Double] = [1.0, 1.0]
  let n_steps = 100
  for _k = 0; _k < n_steps; _k = _k + 1 {
    w = conn_flow16(w, w_bar, lam, dt).unwrap()
  }
  let err_num = (w[0] - w_bar[0]).abs()
  let err0 = 2.0
  let discrete = err0 * @math.pow(1.0 - lam * dt, n_steps.to_double())
  let continuous = err0 * @math.exp(-lam * dt * n_steps.to_double())
  {
    holds: (err_num - discrete).abs() <= 1.0e-12 &&
    (discrete - continuous).abs() <= 2.0e-3,
    slack: -(err_num - discrete).abs(),
    note: "145.3 OU 收縮：數值 " +
    fmt_fixed(err_num, 4) +
    " = (1−λdt)^n·err₀=" +
    fmt_fixed(discrete, 4) +
    "；連續極限 " +
    fmt_fixed(continuous, 4),
    witness: [err_num, discrete, continuous],
  }
}

// ============================================================
// 146 時空解耦傅立葉與小波權重算子
// ============================================================

///|
/// 146 計算機定義：一維 Haar 分析（正交）aᵢ=(x₂ᵢ+x₂ᵢ₊₁)/√2、dᵢ=(x₂ᵢ−x₂ᵢ₊₁)/√2。
pub fn haar16(
  x : Array[Double],
) -> Result[(Array[Double], Array[Double]), String] {
  if x.length() % 2 != 0 || x.length() == 0 {
    return Err("haar16: 長度須為正偶數")
  }
  let n = x.length() / 2
  let a = Array::make(n, 0.0)
  let d = Array::make(n, 0.0)
  let s = 2.0.sqrt()
  for i = 0; i < n; i = i + 1 {
    a[i] = (x[2 * i] + x[2 * i + 1]) / s
    d[i] = (x[2 * i] - x[2 * i + 1]) / s
  }
  Ok((a, d))
}

///|
/// 146 計算機定義：一維 Haar 綜合（逆變換）。
pub fn ihaar16(
  a : Array[Double],
  d : Array[Double],
) -> Result[Array[Double], String] {
  if a.length() != d.length() {
    return Err("ihaar16: 近似/細節須等長")
  }
  let n = a.length()
  let out = Array::make(2 * n, 0.0)
  let s = 2.0.sqrt()
  for i = 0; i < n; i = i + 1 {
    out[2 * i] = (a[i] + d[i]) / s
    out[2 * i + 1] = (a[i] - d[i]) / s
  }
  Ok(out)
}

///|
/// 146 計算機定義：可分離 2D 譜變換（先列後行，各以 `dft10` 作用；複數 DFT 線性分解為實/虛部）。
/// 輸出 (Re, Im) 兩個矩陣。
pub fn sep_dft16(
  m : Array[Array[Double]],
) -> Result[(Array[Array[Double]], Array[Array[Double]]), String] {
  let rows = m.length()
  if rows == 0 {
    return Err("sep_dft16: 非空")
  }
  let cols = m[0].length()
  // 列變換
  let re = Array::make(rows, [])
  let im = Array::make(rows, [])
  for i = 0; i < rows; i = i + 1 {
    if m[i].length() != cols {
      return Err("sep_dft16: 須為矩形")
    }
    let (r, c) = dft10(m[i])
    re[i] = r
    im[i] = c
  }
  // 行變換（複數線性：DFT(re)+i·DFT(im)）
  let re2 = Array::make(rows, [])
  let im2 = Array::make(rows, [])
  for i = 0; i < rows; i = i + 1 {
    re2[i] = Array::make(cols, 0.0)
    im2[i] = Array::make(cols, 0.0)
  }
  for j = 0; j < cols; j = j + 1 {
    let col_re = Array::make(rows, 0.0)
    let col_im = Array::make(rows, 0.0)
    for i = 0; i < rows; i = i + 1 {
      col_re[i] = re[i][j]
      col_im[i] = im[i][j]
    }
    let (a, b) = dft10(col_re)
    let (c, d) = dft10(col_im)
    for i = 0; i < rows; i = i + 1 {
      re2[i][j] = a[i] - d[i]
      im2[i][j] = b[i] + c[i]
    }
  }
  Ok((re2, im2))
}

///|
/// 146 證書 A（146.1）：Haar 完美重構 + 能量守恆（Parseval）‖x‖²=‖a‖²+‖d‖²。
pub fn haar_energy_cert16() -> Cert {
  let x : Array[Double] = [1.0, -2.0, 0.5, 3.0, 0.0, 2.5, -1.5, 4.0]
  let (a, d) = haar16(x).unwrap()
  let rec = ihaar16(a, d).unwrap()
  let mut err = 0.0
  let mut e_x = 0.0
  let mut e_ad = 0.0
  for i = 0; i < x.length(); i = i + 1 {
    err = max16(err, (rec[i] - x[i]).abs())
    e_x = e_x + x[i] * x[i]
  }
  for i = 0; i < a.length(); i = i + 1 {
    e_ad = e_ad + a[i] * a[i] + d[i] * d[i]
  }
  {
    holds: err <= 1.0e-12 && (e_x - e_ad).abs() <= 1.0e-12,
    slack: -(err + (e_x - e_ad).abs()),
    note: "146.1 Haar 重構誤差 " +
    fmt_fixed(err, 3) +
    "；Parseval ‖x‖²=" +
    fmt_fixed(e_x, 3) +
    " = ‖a‖²+‖d‖²=" +
    fmt_fixed(e_ad, 3),
    witness: [err, e_x, e_ad],
  }
}

///|
/// 146 證書 B（146.2）：可分離 2D 譜 Parseval（復用 `dft10`）Σ|m|² = Σ|M|²/(rows·cols)。
pub fn sep_parseval_cert16() -> Cert {
  let m : Array[Array[Double]] = [
    [1.0, 2.0, 3.0, 4.0],
    [5.0, 6.0, 7.0, 8.0],
    [9.0, 10.0, 11.0, 12.0],
    [13.0, 14.0, 15.0, 16.0],
  ]
  let (re, im) = sep_dft16(m).unwrap()
  let mut e_t = 0.0
  let mut e_f = 0.0
  for i = 0; i < 4; i = i + 1 {
    for j = 0; j < 4; j = j + 1 {
      e_t = e_t + m[i][j] * m[i][j]
      e_f = e_f + re[i][j] * re[i][j] + im[i][j] * im[i][j]
    }
  }
  let lhs = e_t
  let rhs = e_f / 16.0
  {
    holds: (lhs - rhs).abs() <= 1.0e-8,
    slack: -(lhs - rhs).abs(),
    note: "146.2 可分離 Parseval：Σ|m|²=" +
    fmt_fixed(lhs, 3) +
    " = Σ|M|²/16=" +
    fmt_fixed(rhs, 3),
    witness: [lhs, rhs],
  }
}

///|
/// 146 證書 C（146.3）：時空解耦交換性——先列後行 = 先行後列（err≤1e-10）。
pub fn decouple_commute_cert16() -> Cert {
  let m : Array[Array[Double]] = [
    [1.0, -2.0, 0.5],
    [3.0, 0.0, 2.5],
    [-1.5, 4.0, 1.0],
  ]
  let (re, im) = sep_dft16(m).unwrap()
  // 先行後列：轉置→列變換→轉置
  let mt : Array[Array[Double]] = [
    [0.0, 0.0, 0.0],
    [0.0, 0.0, 0.0],
    [0.0, 0.0, 0.0],
  ]
  for i = 0; i < 3; i = i + 1 {
    for j = 0; j < 3; j = j + 1 {
      mt[i][j] = m[j][i]
    }
  }
  let (re_t, im_t) = sep_dft16(mt).unwrap()
  let mut err = 0.0
  for i = 0; i < 3; i = i + 1 {
    for j = 0; j < 3; j = j + 1 {
      err = max16(err, (re[i][j] - re_t[j][i]).abs())
      err = max16(err, (im[i][j] - im_t[j][i]).abs())
    }
  }
  {
    holds: err <= 1.0e-10,
    slack: -err,
    note: "146.3 時空解耦交換性（先列後行=先行後列）：誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

// ============================================================
// 147 時間加權脈衝編碼權重
// ============================================================

///|
/// 147 計算機定義：衰減脈衝編碼 trace[b] = Σᵢ aᵢ·exp(−(b·dt − tᵢ)/τ)·1_{b·dt ≥ tᵢ}（因果指數核）。
pub fn impulse_encode16(
  events : Array[(Double, Double)],
  tau : Double,
  n : Int32,
  dt : Double,
) -> Result[Array[Double], String] {
  if tau <= 0.0 || dt <= 0.0 || n <= 0 {
    return Err("impulse_encode16: τ, dt, n 須為正")
  }
  let trace = Array::make(n, 0.0)
  for b = 0; b < n; b = b + 1 {
    let t = b.to_double() * dt
    let mut s = 0.0
    for ev in events {
      let (ti, ai) = ev
      if t >= ti {
        s = s + ai * @math.exp(-(t - ti) / tau)
      }
    }
    trace[b] = s
  }
  Ok(trace)
}

///|
/// 147 計算機定義：脈衝編碼能量 E = Σᵢ aᵢ²。
pub fn impulse_energy16(events : Array[(Double, Double)]) -> Double {
  let mut s = 0.0
  for ev in events {
    let (_ti, ai) = ev
    s = s + ai * ai
  }
  s
}

///|
/// 147 演算法：閾值+峰值解碼——局部極大且超閾值者輸出（時間, 幅度）。
pub fn spike_decode16(
  trace : Array[Double],
  threshold : Double,
) -> Array[(Double, Double)] {
  let n = trace.length()
  let out : Array[(Double, Double)] = []
  for b = 0; b < n; b = b + 1 {
    let left_ok = if b == 0 { true } else { trace[b] > trace[b - 1] }
    let right_ok = if b == n - 1 { true } else { trace[b] >= trace[b + 1] }
    if left_ok && right_ok && trace[b] > threshold {
      out.push((b.to_double(), trace[b]))
    }
  }
  out
}

///|
/// 147 證書 A（147.1+147.3）：分離脈衝（間距 15τ）幅度精確重構 |trace[tᵢ] − aᵢ| ≤ 1e-5；
/// 解碼（閾值 0.3）找回全部三脈衝；能量 = Σa²。
pub fn decay_recon_cert16() -> Cert {
  let events : Array[(Double, Double)] = [(0.0, 1.0), (30.0, 0.5), (60.0, 0.8)]
  let trace = impulse_encode16(events, 2.0, 80, 1.0).unwrap()
  let mut err = 0.0
  err = max16(err, (trace[0] - 1.0).abs())
  err = max16(err, (trace[30] - 0.5).abs())
  err = max16(err, (trace[60] - 0.8).abs())
  let decoded = spike_decode16(trace, 0.3)
  let ok_decode = decoded.length() == 3 &&
    (decoded[0].1 - trace[0]).abs() <= 1.0e-12 &&
    (decoded[1].1 - trace[30]).abs() <= 1.0e-12 &&
    (decoded[2].1 - trace[60]).abs() <= 1.0e-12
  let energy = impulse_energy16(events)
  {
    holds: err <= 1.0e-5 && ok_decode && (energy - 1.89).abs() <= 1.0e-12,
    slack: 1.0e-5 - err,
    note: "147.1 幅度重構誤差 " +
    fmt_fixed(err, 3) +
    "；147.3 解碼 3/3=" +
    fbool16(ok_decode) +
    "；能量 Σa²=" +
    fmt_fixed(energy, 3),
    witness: [err, energy],
  }
}

///|
/// 147 證書 B（147.2）：時間加權編碼之平移協變——事件全體平移 k·dt 後 trace 平移 k 格（err≤1e-12）。
pub fn shift_covariant_cert16() -> Cert {
  let events : Array[(Double, Double)] = [(2.0, 1.0), (25.0, -0.5), (55.0, 0.7)]
  let shifted : Array[(Double, Double)] = [
    (12.0, 1.0),
    (35.0, -0.5),
    (65.0, 0.7),
  ]
  let t1 = impulse_encode16(events, 3.0, 80, 1.0).unwrap()
  let t2 = impulse_encode16(shifted, 3.0, 80, 1.0).unwrap()
  let k = 10
  let mut err = 0.0
  for b = 0; b < 80 - k; b = b + 1 {
    err = max16(err, (t2[b + k] - t1[b]).abs())
  }
  {
    holds: err <= 1.0e-12,
    slack: -err,
    note: "147.2 平移協變（+10 格）：誤差 " + fmt_fixed(err, 3),
    witness: [err],
  }
}

// ============================================================
// 148 流匹配與整流流迭代採樣
// ============================================================

///|
/// 148 計算機定義：離散路徑的弦（直化）——保持端點的線性插值。
pub fn chord16(path : Array[Double]) -> Result[Array[Double], String] {
  let n = path.length()
  if n < 2 {
    return Err("chord16: 至少兩點")
  }
  let out = Array::make(n, 0.0)
  for k = 0; k < n; k = k + 1 {
    let t = k.to_double() / (n - 1).to_double()
    out[k] = (1.0 - t) * path[0] + t * path[n - 1]
  }
  Ok(out)
}

///|
/// 148 計算機定義：路徑彎曲度 = 路徑對其弦的最大偏離。
pub fn path_curvature16(path : Array[Double]) -> Result[Double, String] {
  let ch = chord16(path).unwrap()
  let mut err = 0.0
  for k = 0; k < path.length(); k = k + 1 {
    err = max16(err, (path[k] - ch[k]).abs())
  }
  Ok(err)
}

///|
/// 148 計算機定義：弓形路徑（初版彎曲耦合）z_t = (1−t)x₀ + t·x₁ + h·sin(πt)。
pub fn arch_path16(
  x0 : Double,
  x1 : Double,
  h : Double,
  n : Int32,
) -> Array[Double] {
  let out = Array::make(n, 0.0)
  for k = 0; k < n; k = k + 1 {
    let t = k.to_double() / (n - 1).to_double()
    out[k] = (1.0 - t) * x0 + t * x1 + h * @math.sin(3.14159265358979 * t)
  }
  out
}

///|
/// 148 證書 A（148.1）：直線流（常速度 v=x₁−x₀）之 Euler/RK4 採樣精確到端點（任何步數，err≤1e-12）。
pub fn rf_euler_exact_cert16() -> Cert {
  let x0 : Array[Double] = [0.3]
  let x1 : Array[Double] = [1.7]
  let v = fn(_x : Array[Double], _t : Double) { [x1[0] - x0[0]] }
  let mut err = 0.0
  for steps in [2, 3, 7, 16] {
    let traj = flow_trajectory10(v, x0, 1.0, steps)
    err = max16(err, (traj[traj.length() - 1][0] - x1[0]).abs())
  }
  {
    holds: err <= 1.0e-12,
    slack: -err,
    note: "148.1 直線流 RK4 採樣精確到端點（步數 2/3/7/16）：誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 148 證書 B（148.2）：CFM 損失在真實直線速度場為 0（復用 `cfm_loss10`/116 流匹配）。
pub fn cfm_straight_zero_cert16() -> Cert {
  let x0 : Array[Double] = [0.0, -1.0]
  let x1 : Array[Double] = [2.0, 1.0]
  let v = fn(_x : Array[Double], _t : Double) { [x1[0] - x0[0], x1[1] - x0[1]] }
  let mut loss = 0.0
  for tt in [0.1, 0.5, 0.9] {
    loss = max16(loss, cfm_loss10(v, x0, x1, tt))
  }
  {
    holds: loss <= 1.0e-12,
    slack: -loss,
    note: "148.2 CFM 損失於精確直線速度場 = " +
    fmt_fixed(loss, 3) +
    "（復用 cfm_loss10）",
    witness: [loss],
  }
}

///|
/// 148 證書 C（148.3）：整流迭代（弦直化）保持端點（邊際不變）且彎曲度單調歸零。
pub fn reflow_straightness_cert16() -> Cert {
  let path = arch_path16(0.0, 1.0, 0.3, 101)
  let curv0 = path_curvature16(path).unwrap()
  let straight = chord16(path).unwrap()
  let curv1 = path_curvature16(straight).unwrap()
  let mut end_err = 0.0
  end_err = max16(end_err, (straight[0] - path[0]).abs())
  end_err = max16(end_err, (straight[100] - path[100]).abs())
  {
    holds: (curv0 - 0.3).abs() <= 1.0e-12 &&
    curv1 <= 1.0e-15 &&
    end_err <= 1.0e-15,
    slack: curv0 - curv1,
    note: "148.3 整流直化：彎曲度 " +
    fmt_fixed(curv0, 3) +
    "→" +
    fmt_fixed(curv1, 3) +
    "；端點偏移 " +
    fmt_fixed(end_err, 3),
    witness: [curv0, curv1, end_err],
  }
}

// ============================================================
// 149 多尺度均質化與慢快迭代分離
// ============================================================

///|
/// 149 計算機定義：慢快系統一步（指數中點）：快相位 y += sub/ε、慢 x 乘 exp(Σa(y_mid)·sub)。
/// a(y)=2+sin(y)；sub = dt/k。
pub fn slow_fast_step16(
  x : Double,
  y : Double,
  eps : Double,
  dt : Double,
  k : Int32,
) -> Result[(Double, Double), String] {
  if eps <= 0.0 || k <= 0 {
    return Err("slow_fast_step16: ε>0, k>0")
  }
  let sub = dt / k.to_double()
  let mut xx = x
  let mut yy = y
  for _j = 0; _j < k; _j = _j + 1 {
    let y_mid = yy + sub / (2.0 * eps)
    xx = xx * @math.exp((2.0 + @math.sin(y_mid)) * sub)
    yy = yy + sub / eps
  }
  Ok((xx, yy))
}

///|
/// 149 計算機定義：均質化係數 ā = 週期平均 of a(y)=2+sin(y)（N 點梯形/均勻網格）。
pub fn avg_coeff16(n : Int32) -> Double {
  let mut s = 0.0
  for j = 0; j < n; j = j + 1 {
    let y = 6.28318530717958 * j.to_double() / n.to_double()
    s = s + 2.0 + @math.sin(y)
  }
  s / n.to_double()
}

///|
/// 149 證書 A（149.1）：快週期平均 = 均質化係數 2（sin 均值 0，err≤1e-12）。
pub fn fast_average_cert16() -> Cert {
  let a_bar = avg_coeff16(360)
  {
    holds: (a_bar - 2.0).abs() <= 1.0e-12,
    slack: -(a_bar - 2.0).abs(),
    note: "149.1 快變量均質化係數 ā=" +
    fmt_fixed(a_bar, 6) +
    " = 2（sin 週期均值 0）",
    witness: [a_bar],
  }
}

///|
/// 149 證書 B（149.2）：均質化漸近——全系統 x(T)=exp(2T+ε(1−cos(T/ε))) 與均質化 X(T)=exp(2T) 之比
/// 對解析式 ≤ 1e-4，且 |x−X| ≤ X·(e^{2ε}−1)（O(ε) 界）。
pub fn averaging_asymptotic_cert16() -> Cert {
  let eps = 0.05
  let t_max = 1.0
  let x0 = 1.0
  // 全系統：flow_trajectory10 RK4（復用）於 x'=(2+sin(t/ε))x
  let e = eps
  let v = fn(x : Array[Double], t : Double) {
    [(2.0 + @math.sin(t / e)) * x[0]]
  }
  let traj = flow_trajectory10(v, [x0], t_max, 2000)
  let x_full = traj[traj.length() - 1][0]
  let x_avg = @math.exp(2.0 * t_max)
  let ratio_exact = @math.exp(eps * (1.0 - @math.cos(t_max / eps)))
  let ratio_num = x_full / x_avg
  let bound = x_avg * (@math.exp(2.0 * eps) - 1.0)
  let err = x_full - x_avg
  {
    holds: (ratio_num - ratio_exact).abs() <= 1.0e-4 &&
    err.abs() <= bound + 1.0e-9,
    slack: bound - err.abs(),
    note: "149.2 均質化漸近：x/X=" +
    fmt_fixed(ratio_num, 6) +
    " vs exp(ε(1−cos))=" +
    fmt_fixed(ratio_exact, 6) +
    "；|x−X|=" +
    fmt_fixed(err, 4) +
    " ≤ Cε 界 " +
    fmt_fixed(bound, 4),
    witness: [ratio_num, ratio_exact, err, bound],
  }
}

///|
/// 149 證書 C（149.3）：慢快分離迭代（k=2000 子步、單段 dt=1）與解析解一致（相對誤差 ≤ 1e-4）。
pub fn slow_fast_split_cert16() -> Cert {
  let eps = 0.05
  let (x_end, _y_end) = slow_fast_step16(1.0, 0.0, eps, 1.0, 2000).unwrap()
  let exact = @math.exp(2.0 + eps * (1.0 - @math.cos(1.0 / eps)))
  let rel = (x_end - exact).abs() / exact
  {
    holds: rel <= 1.0e-4,
    slack: 1.0e-4 - rel,
    note: "149.3 慢快分離迭代 vs 解析：x=" +
    fmt_fixed(x_end, 6) +
    "、解析 " +
    fmt_fixed(exact, 6) +
    "、相對誤差 " +
    fmt_fixed(rel, 3),
    witness: [x_end, exact, rel],
  }
}

// ============================================================
// 150 隨機近似與多時間尺度雙迴圈迭代
// ============================================================

///|
/// 150 計算機定義：Robbins–Monro 步長 aₙ = a₀/(n+2)^expo。
pub fn rm_step_size16(n : Int32, a0 : Double, expo : Double) -> Double {
  a0 / @math.pow(n.to_double() + 2.0, expo)
}

///|
/// 150 計算機定義：二次型 RM 軌跡 θ_{k+1} = θ_k − a_k(θ_k − θ*)（噪聲 M=0 之可重現核心）。
pub fn rm_quadratic16(
  theta0 : Double,
  target : Double,
  steps : Int32,
) -> Array[Double] {
  let out = [theta0]
  let mut th = theta0
  for k = 0; k < steps; k = k + 1 {
    let a = rm_step_size16(k, 1.0, 1.0)
    th = th - a * (th - target)
    out.push(th)
  }
  out
}

///|
/// 150 計算機定義：步長部分和 (Σaₙ, Σaₙ²)（步長條件的可計算驗證）。
pub fn sa_partial_sums16(
  n : Int32,
  a0 : Double,
  expo : Double,
) -> (Double, Double) {
  let mut s1 = 0.0
  let mut s2 = 0.0
  for k = 0; k < n; k = k + 1 {
    let a = rm_step_size16(k, a0, expo)
    s1 = s1 + a
    s2 = s2 + a * a
  }
  (s1, s2)
}

///|
/// 150 計算機定義：雙時間尺度雙迴圈——內圈 b 快跟蹤 w→θ，外圈 a 慢更新 θ→θ*。
pub fn two_timescale16(
  theta0 : Double,
  w0 : Double,
  target : Double,
  outer : Int32,
  inner : Int32,
  b : Double,
) -> (Double, Double) {
  let mut th = theta0
  let mut w = w0
  for n = 0; n < outer; n = n + 1 {
    for _m = 0; _m < inner; _m = _m + 1 {
      w = w - b * (w - th)
    }
    let a = rm_step_size16(n, 1.0, 1.0)
    th = th - a * (th - target)
  }
  (th, w)
}

///|
/// 150 證書 A（150.1）：RM 二次型精確解——aₙ=1/(n+2) 時 |θₙ−θ*| = |θ₀−θ*|/(n+1)（err≤1e-12）。
pub fn rm_convergence_cert16() -> Cert {
  let traj = rm_quadratic16(3.0, 0.0, 100)
  let err_pred = 3.0 / 101.0
  let err_num = (traj[100] - 0.0).abs()
  {
    holds: (err_num - err_pred).abs() <= 1.0e-12,
    slack: -(err_num - err_pred).abs(),
    note: "150.1 RM 精確收斂：|θ₁₀₀|=" +
    fmt_fixed(err_num, 6) +
    " = |θ₀|/101=" +
    fmt_fixed(err_pred, 6),
    witness: [err_num, err_pred],
  }
}

///|
/// 150 證書 B（150.2）：步長條件 Σaₙ=∞（部分和 ≥ 8.5）且 Σaₙ²<∞（≤ 0.65 < π²/6−1）。
pub fn sa_step_size_cert16() -> Cert {
  let (s1, s2) = sa_partial_sums16(10000, 1.0, 1.0)
  {
    holds: s1 >= 8.5 && s2 <= 0.65,
    slack: min16(s1 - 8.5, 0.65 - s2),
    note: "150.2 步長條件：Σa=" +
    fmt_fixed(s1, 4) +
    " ≥ 8.5（發散）；Σa²=" +
    fmt_fixed(s2, 4) +
    " ≤ 0.65（收斂）",
    witness: [s1, s2],
  }
}

///|
/// 150 證書 C（150.3）：雙時間尺度分離——快內圈（b=0.5、20 子步）跟蹤誤差 ≤ 1e-3；
/// 無分離（b=0.001、1 子步）之跟蹤誤差 ≥ 1（負控制）；
/// 慢變量精確落在 RM 解 |θ₂₀₀|=3/201（與 150.1 同一 telescoping）。
pub fn timescale_separation_cert16() -> Cert {
  let (th_f, w_f) = two_timescale16(3.0, -2.0, 0.0, 200, 20, 0.5)
  let fast_err = (w_f - th_f).abs()
  let (th_s, w_s) = two_timescale16(3.0, -2.0, 0.0, 200, 1, 0.001)
  let slow_err = (w_s - th_s).abs()
  let th_pred = 3.0 / 201.0
  {
    holds: fast_err <= 1.0e-3 &&
    slow_err >= 1.0 &&
    (th_f - th_pred).abs() <= 1.0e-12,
    slack: 1.0e-3 - fast_err,
    note: "150.3 雙時間尺度：快跟蹤誤差 " +
    fmt_fixed(fast_err, 3) +
    " ≤ 1e-3；無分離對照 " +
    fmt_fixed(slow_err, 3) +
    " ≥ 1；慢變量 θ=" +
    fmt_fixed(th_f, 6) +
    " = 3/201（RM 精確率）",
    witness: [fast_err, slow_err, th_f],
  }
}
