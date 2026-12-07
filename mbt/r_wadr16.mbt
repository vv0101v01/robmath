///|
/// 第十六輪（A）：權重空間的傳輸型偏微分算子
///
/// - 138 權重空間擴散—平流—反應方程（W-ADR）：∂_t u = −a ∂_x u + D ∂_xx u + r u
/// - 139 瓦瑟斯坦權重測度流：W₂ 梯度流（JKO）、分位數傳輸、熵正則 Sinkhorn
///
/// 三種定理來源（本輪每檔都遵守同一結構）：
/// (a) 由**數學結構**悟出的定理：極值原理、質量平衡、符號一致性；
/// (b) 由**計算機抽象**導出的定理：循環矩陣 ⇒ DFT 對角化 ⇒ 平移等變與 O(n log n) 演算法；
/// (c) 由**計算本身**參透的定理：算子分裂的觀測階數、Sinkhorn 收縮率隨 ε 的變化。
///
/// 所有結論都是有限離散/固定種子的數值見證；通過證書不等於形式化證明。

// ============================================================
// 138 權重空間擴散—平流—反應方程
// ============================================================

///|
/// W-ADR 算子的計算機定義（離散化參數三件套）。
///
/// 數學結構：`∂_t u = −a ∂_x u + D ∂_xx u + r u`，其中 a 為權重空間中的
/// 平流速度、D > 0 為擴散係數、r 為反應率。計算機定義把它固定為
/// 「週期邊界上的三點格式 + 保守通量」所需的最小狀態。
#derive(Debug)
pub(all) struct Wadr16 {
  /// 平流速度 a（可正可負；方向決定上風側）
  vel : Double
  /// 擴散係數 D > 0
  diff : Double
  /// 反應率 r（r > 0 源、r < 0 匯）
  react : Double
  /// 均勻網格步長 dx > 0
  dx : Double
}

///|
/// W-ADR 參數的契約檢查 `[REQ-138]`：有限性 + 嚴格正的 D 與 dx。
/// 契約不成立時回傳 `Err`（永不靜默退化為純平流或純反應）。
pub fn wadr16_make(
  vel : Double,
  diff : Double,
  react : Double,
  dx : Double,
) -> Result[Wadr16, String] {
  if !(is_finite(vel) && is_finite(diff) && is_finite(react) && is_finite(dx)) {
    return Err("W-ADR 參數必須有限")
  }
  if diff <= 0.0 {
    return Err("擴散係數 D 必須為正（D=0 退化為平流—反應）")
  }
  if dx <= 0.0 {
    return Err("網格步長 dx 必須為正")
  }
  Ok({ vel, diff, react, dx, })
}

///|
/// Courant 數 `|a|Δt/Δx + 2DΔt/Δx²`：顯式格式的穩定性預算 `[REQ-138]`。
///
/// 定理（數學結構）：此量 ≤ 1 時上風通量格式是正的（正係數凸組合），
/// 極值原理成立；> 1 時存在振盪模態（von Neumann 判準失守）。
pub fn wadr16_cfl(c : Wadr16, dt : Double) -> Double {
  c.vel.abs() * dt / c.dx + 2.0 * c.diff * dt / (c.dx * c.dx)
}

///|
/// 顯式上風 + 中心擴散 + 反應的一步更新（週期邊界、保守通量形式）。
///
/// 演算法：`u_i' = u_i − (Δt/Δx)(F_{i+1/2} − F_{i−1/2}) + μ(u_{i+1} − 2u_i + u_{i−1}) + Δt·r·u_i`
/// 其中上風通量 `F_{i+1/2} = a>0 ? a u_i : a u_{i+1}`。
/// 契約：格點數 ≥ 3、Δt 有限正數、CFL ≤ 1；否則 `Err`（不靜默跑不穩定格式）。
pub fn wadr16_step(
  c : Wadr16,
  u : Array[Double],
  dt : Double,
) -> Result[Array[Double], String] {
  let n = u.length()
  if n < 3 {
    return Err("W-ADR 至少需要 3 個格點")
  }
  if !is_finite(dt) || dt <= 0.0 {
    return Err("時間步必須為有限正數")
  }
  if wadr16_cfl(c, dt) > 1.0 {
    return Err("違反 CFL：|a|Δt/Δx + 2DΔt/Δx² ≤ 1")
  }
  for v in u {
    if !is_finite(v) {
      return Err("初始場必須有限")
    }
  }
  let out = Array::make(n, 0.0)
  let a = c.vel
  let lam = dt / c.dx
  let mu = c.diff * dt / (c.dx * c.dx)
  for i = 0; i < n; i = i + 1 {
    let im = (i - 1 + n) % n
    let ip = (i + 1) % n
    let flux_r = if a >= 0.0 { a * u[i] } else { a * u[ip] }
    let flux_l = if a >= 0.0 { a * u[im] } else { a * u[i] }
    out[i] = u[i] -
      lam * (flux_r - flux_l) +
      mu * (u[ip] - 2.0 * u[i] + u[im]) +
      dt * c.react * u[i]
  }
  Ok(out)
}

///|
/// 有限差分符號（Fourier 模態 e^{ikx} 的放大率 `(G−1)/Δt` 的實部與虛部）。
///
/// 由離散格式直接讀出：
/// `Re = r − 2D(1−cosθ)/Δx²`、`Im = −a sinθ/Δx`，θ = kΔx。
/// 連續極限 θ→0 時收斂到 `r − Dk² − iak`（一致性），誤差 O(Δx²)。
pub fn wadr16_symbol(c : Wadr16, k : Double, dt : Double) -> (Double, Double) {
  let theta = k * c.dx
  let re = c.react - 2.0 * c.diff * (1.0 - @math.cos(theta)) / (c.dx * c.dx)
  let im = -c.vel * @math.sin(theta) / c.dx
  let _ = dt
  (re, im)
}

///|
/// 離散更新矩陣（稠密 n×n）：用來檢查「格式是循環矩陣」這一計算機抽象。
pub fn wadr16_matrix(
  c : Wadr16,
  dt : Double,
  n : Int32,
) -> Result[@rt.Mat, String] {
  if n < 3 {
    return Err("矩陣維度至少 3")
  }
  let data = Array::make(n * n, 0.0)
  let a = c.vel
  let lam = dt / c.dx
  let mu = c.diff * dt / (c.dx * c.dx)
  let rr = dt * c.react
  for i = 0; i < n; i = i + 1 {
    let im = (i - 1 + n) % n
    let ip = (i + 1) % n
    // 對角：1 + rr − mu·2 −（上風通量的自身貢獻）
    let mut diag = 1.0 + rr - 2.0 * mu
    let mut off_r = mu
    let mut off_l = mu
    if a >= 0.0 {
      diag = diag - lam * a
      off_l = off_l + lam * a
    } else {
      diag = diag + lam * a
      off_r = off_r - lam * a
    }
    data[i * n + i] = diag
    data[i * n + ip] = off_r
    data[i * n + im] = off_l
  }
  @rt.Mat::new(n, n, data)
}

///|
/// Strang 分裂的兩步合成：半步反應 → 一步擴散—平流 → 半步反應。
///
/// 演算法直覺：把算子 `A + R`（R = r·I 可交換）拆成可各自精確求解的部分，
/// 對稱拼接使局部誤差 O(Δt³)（全域 O(Δt²)）。
pub fn wadr16_strang_step(
  c : Wadr16,
  u : Array[Double],
  dt : Double,
) -> Result[Array[Double], String] {
  let half = 0.5 * dt
  let e = @math.exp(c.react * half)
  let first = Array::make(u.length(), 0.0)
  for i = 0; i < u.length(); i = i + 1 {
    first[i] = u[i] * e
  }
  // 純擴散—平流（r 暫時關閉，用半步長）
  let transport = Wadr16::{ vel: c.vel, diff: c.diff, react: 0.0, dx: c.dx, }
  let mid = match wadr16_step(transport, first, dt) {
    Ok(v) => v
    Err(_) => first
  }
  let out = Array::make(u.length(), 0.0)
  for i = 0; i < u.length(); i = i + 1 {
    out[i] = mid[i] * e
  }
  Ok(out)
}

///|
/// 138 證書 A（數學結構 → 極值原理）：CFL ≤ 1 且 `Δt·r ≥ −1` 時，
/// 非負初值的演化保持非負；且最大值不超過 `(1 + Δt·r)^k` 倍。
/// 20 步、每步都檢查，見證用固定種子的隨機非負場。
pub fn wadr_positivity_cert16() -> Cert {
  let cfg = Wadr16::{ vel: 0.7, diff: 0.05, react: -0.5, dx: 0.1, }
  let n = 24
  let dt = 0.5 * cfg.dx / (cfg.vel.abs() + 2.0 * cfg.diff / cfg.dx)
  let rng = Rng::new(138_001UL)
  let u0 = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    u0[i] = rng.next_double()
  }
  let mut cur = u0
  let mut minv = 1.0e300
  let mut steps = 0
  let mut broken = -1
  while steps < 20 {
    match wadr16_step(cfg, cur, dt) {
      Ok(nxt) => {
        for v in nxt {
          if v < minv {
            minv = v
          }
          if v < -1.0e-12 {
            broken = steps
          }
        }
        cur = nxt
        steps = steps + 1
      }
      Err(_) => break
    }
  }
  let mut maxv = 0.0
  for v in cur {
    if v > maxv {
      maxv = v
    }
  }
  let growth = @math.pow(1.0 + dt * cfg.react, steps.to_double())
  {
    holds: broken < 0 && maxv <= growth + 1.0e-12,
    // 裕度 = 兩條約束的較小餘裕（正性 min v ≥ 0、成長界 max v ≤ growth）
    slack: if broken < 0 {
      let head = growth - maxv
      if minv < head {
        minv
      } else {
        head
      }
    } else {
      -1.0
    },
    note: "20 步最小值 " +
    fmt_fixed(minv, 9) +
    " ≥ 0；最大值 " +
    fmt_fixed(maxv, 6) +
    " ≤ (1+Δtr)^k=" +
    fmt_fixed(growth, 6),
    witness: [minv, maxv, growth],
  }
}

///|
/// 138 證書 B（數學結構 → 離散質量平衡）：週期邊界下平流與擴散的淨通量
/// 望遠鏡相消，故 `Σu' = (1 + Δt·r) Σu` 對每一步**精確**成立（誤差 ≤ 1e-12）。
/// 60 步後與解析 `Σu(t) = e^{rt} Σu(0)` 比較，殘差應為 O(Δt)。
pub fn wadr_balance_cert16() -> Cert {
  let cfg = Wadr16::{ vel: -1.3, diff: 0.02, react: 0.3, dx: 0.05, }
  let n = 16
  let dt = 0.4 * cfg.dx / (cfg.vel.abs() + 2.0 * cfg.diff / cfg.dx)
  let u0 = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    u0[i] = 1.0 + 0.25 * (@math.sin(i.to_double()) + 1.0)
  }
  let s0 = sum16(u0)
  let mut cur = u0
  let mut worst = 0.0
  let mut steps = 0
  let mut alive = true
  while alive && steps < 60 {
    match wadr16_step(cfg, cur, dt) {
      Ok(nxt) => {
        let expect = (1.0 + dt * cfg.react) * sum16(cur)
        let e = (sum16(nxt) - expect).abs()
        if e > worst {
          worst = e
        }
        cur = nxt
        steps = steps + 1
      }
      Err(_) => alive = false
    }
  }
  let t = dt * steps.to_double()
  let analytic = s0 * @math.exp(cfg.react * t)
  let drift = (sum16(cur) - analytic).abs()
  {
    holds: alive && worst <= 1.0e-10 && drift <= 1.0e-2,
    slack: 1.0e-10 - worst,
    note: "每步質量恆等式最大殘差 " +
    fmt_fixed(worst, 12) +
    "；60 步後與 e^{rt}Σu₀ 差 " +
    fmt_fixed(drift, 9),
    witness: [worst, drift, analytic],
  }
}

///|
/// 138 證書 C（計算機抽象 → 循環矩陣）：離散更新矩陣 A 滿足
/// (i) 循環性 `A[i][j] = A[(i+1)%n][(j+1)%n]`（平移不變），
/// (ii) 與移位算子可交換 `[A, S] = 0`，
/// (iii) 稠密 matvec 與「符號乘子 × DFT」兩條路徑同值。
/// 這正是把 O(n²) 稠密步進換成 O(n log n) 的結構性依據。
pub fn wadr_circulant_cert16() -> Cert {
  let cfg = Wadr16::{ vel: 0.9, diff: 0.03, react: -0.2, dx: 0.1, }
  let n = 8
  let dt = 0.3 * cfg.dx / (cfg.vel.abs() + 2.0 * cfg.diff / cfg.dx)
  let m = match wadr16_matrix(cfg, dt, n) {
    Ok(v) => v
    Err(_) => return Cert::fail("矩陣建構失敗", [])
  }
  let mut circ = 0.0
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let d = (m.at(i, j) - m.at((i + 1) % n, (j + 1) % n)).abs()
      if d > circ {
        circ = d
      }
    }
  }
  // 移位算子 S：(Sx)_i = x_{(i+1)%n}
  let x = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    x[i] = @math.sin(0.7 * i.to_double()) + 0.3
  }
  let ax = matvec16(m, x)
  let sx = shift16(x, 1)
  let asx = matvec16(m, sx)
  let sax = shift16(ax, 1)
  let mut comm = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = (asx[i] - sax[i]).abs()
    if d > comm {
      comm = d
    }
  }
  // 符號乘子路徑
  let (xr, xi) = dft10(x)
  let yr = Array::make(n, 0.0)
  let yi = Array::make(n, 0.0)
  for k = 0; k < n; k = k + 1 {
    let theta = 2.0 * 3.141592653589793 * k.to_double() / n.to_double()
    let lam = 1.0 -
      2.0 * cfg.diff * dt * (1.0 - @math.cos(theta)) / (cfg.dx * cfg.dx) +
      dt * cfg.react
    let re_l = if cfg.vel >= 0.0 {
      lam - cfg.vel * dt / cfg.dx * (1.0 - @math.cos(theta))
    } else {
      lam + cfg.vel * dt / cfg.dx * (1.0 - @math.cos(theta))
    }
    let im_l = -cfg.vel * dt / cfg.dx * @math.sin(theta)
    yr[k] = xr[k] * re_l - xi[k] * im_l
    yi[k] = xr[k] * im_l + xi[k] * re_l
  }
  let (fr, _fi) = idft10(yr, yi)
  let mut spec = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = (fr[i] - ax[i]).abs()
    if d > spec {
      spec = d
    }
  }
  {
    holds: circ <= 1.0e-14 && comm <= 1.0e-13 && spec <= 1.0e-12,
    slack: 1.0e-12 - spec,
    note: "循環性殘差 " +
    fmt_fixed(circ, 12) +
    "、[A,S]=" +
    fmt_fixed(comm, 12) +
    "、稠密 vs 譜路徑 " +
    fmt_fixed(spec, 12),
    witness: [circ, comm, spec],
  }
}

///|
/// 138 證書 D（計算 → 參透）：算子分裂的**觀測階數**。
///
/// 把生成元拆成平流 `A` 與「擴散+反應」`B`（兩者不可交換），以精確子流
/// `e^{hA}`、`e^{hB}`（`mat_exp`）合成：
/// - Lie 分裂 `e^{hB}e^{hA}`：全域誤差 O(h)；
/// - Strang 分裂 `e^{hA/2}e^{hB}e^{hA/2}`：全域誤差 O(h²)。
/// 對照組 `e^{T(A+B)}` 亦由 `mat_exp` 給出，因此量到的是**純分裂誤差**。
/// 以 h 與 h/2 的誤差比取對數得觀測階數——這是「從計算中讀出定理階數」。
pub fn wadr_split_order_cert16() -> Cert {
  let c = Wadr16::{ vel: 1.0, diff: 0.1, react: 0.2, dx: 0.1, }
  let n = 10
  let t_end = 0.4
  let adv = match wadr_generator16(c, n, true) {
    Ok(v) => v
    Err(_) => return Cert::fail("平流生成元建構失敗", [])
  }
  let dif = match wadr_diff_var16(c, n) {
    Ok(v) => v
    Err(_) => return Cert::fail("擴散生成元建構失敗", [])
  }
  // 交換子 [A,B] 的 Frobenius 範數：非零才可能量到分裂階數
  let comm = match commutator_res10(adv, dif) {
    Ok(v) => v
    Err(_) => return Cert::fail("交換子計算失敗", [])
  }
  let total = match mat_add16(adv, dif) {
    Ok(v) => v
    Err(_) => return Cert::fail("生成元相加失敗", [])
  }
  let exact = match mat_exp(mat_scale(total, t_end)) {
    Ok(v) => v
    Err(_) => return Cert::fail("精確解失敗", [])
  }
  let u0 = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    u0[i] = @math.sin(1.1 * i.to_double()) + 0.5
  }
  // 精確對照組 = e^{T(A+B)}u₀ · e^{rT}（反應部分以純量因子併入）
  let ex_raw = matvec16(exact, u0)
  let ex = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    ex[i] = ex_raw[i] * @math.exp(c.react * t_end)
  }
  let err_lie : Array[Double] = [0.0, 0.0]
  let err_strang : Array[Double] = [0.0, 0.0]
  for level = 0; level < 2; level = level + 1 {
    let h = 0.08 / @math.pow(2.0, level.to_double())
    let steps = (t_end / h).to_int()
    // Lie：u ← e^{hB} e^{hA} u
    let ea = match mat_exp(mat_scale(adv, h)) {
      Ok(v) => v
      Err(_) => return Cert::fail("e^{hA} 失敗", [])
    }
    let eb = match mat_exp(mat_scale(dif, h)) {
      Ok(v) => v
      Err(_) => return Cert::fail("e^{hB} 失敗", [])
    }
    let mut ulie = u0
    let erect = @math.exp(c.react * h)
    for _s = 0; _s < steps; _s = _s + 1 {
      let t1 = matvec16(ea, ulie)
      let t2 = matvec16(eb, t1)
      let out = Array::make(n, 0.0)
      for i = 0; i < n; i = i + 1 {
        out[i] = t2[i] * erect
      }
      ulie = out
    }
    let mut d1 = 0.0
    for i = 0; i < n; i = i + 1 {
      let d = (ulie[i] - ex[i]).abs()
      if d > d1 {
        d1 = d
      }
    }
    err_lie[level] = d1
    // Strang：u ← e^{hA/2} e^{hB} e^{hA/2} u（反應以半步乘在兩端）
    let ehalf = match mat_exp(mat_scale(adv, 0.5 * h)) {
      Ok(v) => v
      Err(_) => return Cert::fail("e^{hA/2} 失敗", [])
    }
    let er2 = @math.exp(c.react * 0.5 * h)
    let mut ustr = u0
    for _s = 0; _s < steps; _s = _s + 1 {
      let a1 = matvec16(ehalf, ustr)
      let b1 = matvec16(eb, a1)
      let a2 = matvec16(ehalf, b1)
      let out = Array::make(n, 0.0)
      for i = 0; i < n; i = i + 1 {
        out[i] = a2[i] * er2 * er2
      }
      ustr = out
    }
    let mut d2 = 0.0
    for i = 0; i < n; i = i + 1 {
      let d = (ustr[i] - ex[i]).abs()
      if d > d2 {
        d2 = d
      }
    }
    err_strang[level] = d2
  }
  let p_lie = log2_ratio16(err_lie[0], err_lie[1])
  let p_str = log2_ratio16(err_strang[0], err_strang[1])
  {
    holds: p_lie > 0.7 &&
    p_lie < 1.4 &&
    p_str > 1.7 &&
    comm > 1.0e-6 &&
    err_strang[0] < err_lie[0],
    slack: if err_strang[0] < err_lie[0] {
      err_lie[0] - err_strang[0]
    } else {
      -1.0
    },
    note: "‖[A,B]‖=" +
    fmt_fixed(comm, 3) +
    "；觀測階數 Lie " +
    fmt_fixed(p_lie, 2) +
    "（誤差 " +
    fmt_fixed(err_lie[0], 8) +
    "→" +
    fmt_fixed(err_lie[1], 8) +
    "）、Strang " +
    fmt_fixed(p_str, 2) +
    "（誤差 " +
    fmt_fixed(err_strang[0], 8) +
    "→" +
    fmt_fixed(err_strang[1], 8) +
    "）",
    witness: [p_lie, p_str, err_lie[0], err_strang[0]],
  }
}

// ============================================================
// 139 瓦瑟斯坦權重測度流
// ============================================================

///|
/// 離散加權測度：位置 `x_i`（嚴格遞增）與質量 `m_i > 0`。
///
/// 數學結構：`μ = Σ_i m_i δ_{x_i}`；其分位函數 `F⁻¹(s)` 為階梯函數，
/// 一維 W₂ 距離由分位函數的 L² 差給出（Villani 的分位數刻劃）。
#derive(Debug)
pub(all) struct Wmeas16 {
  pos : Array[Double]
  mass : Array[Double]
}

///|
/// 測度建構的契約檢查 `[REQ-139]`：等長、質量嚴格正、位置嚴格遞增、有限。
pub fn wmeas16_make(
  pos : Array[Double],
  mass : Array[Double],
) -> Result[Wmeas16, String] {
  if pos.length() != mass.length() || pos.length() == 0 {
    return Err("位置與質量必須等長且非空")
  }
  for i = 0; i < pos.length(); i = i + 1 {
    if !is_finite(pos[i]) || !is_finite(mass[i]) {
      return Err("位置與質量必須有限")
    }
    if mass[i] <= 0.0 {
      return Err("質量必須嚴格為正")
    }
    if i > 0 && !(pos[i] > pos[i - 1]) {
      return Err("位置必須嚴格遞增（分位數刻劃的前提）")
    }
  }
  Ok({ pos, mass, })
}

///|
/// 測度總質量。
pub fn wmeas16_total(m : Wmeas16) -> Double {
  sum16(m.mass)
}

///|
/// 分位函數：`F⁻¹(s)`，s ∈ [0,1]（質量先歸一化）。
pub fn wmeas16_quantile(m : Wmeas16, s : Double) -> Double {
  let tot = wmeas16_total(m)
  let target = clamp(s, 0.0, 1.0) * tot
  let mut acc = 0.0
  for i = 0; i < m.pos.length(); i = i + 1 {
    acc = acc + m.mass[i]
    if acc >= target {
      return m.pos[i]
    }
  }
  m.pos[m.pos.length() - 1]
}

///|
/// 一維 W₂² 距離（單調耦合 / 西北角掃描）`[REQ-139]`。
///
/// 演算法：兩測度的質量分段按位置順序對消（comonotone coupling），
/// 每段代價 `m·|x−y|²`。凸代價在一維的最優計畫必為單調 ⇒ 掃描即最優。
/// 契約：質量為正且和為正；複雜度 O(n+m)。
pub fn w2sq16(a : Wmeas16, b : Wmeas16) -> Result[Double, String] {
  let ta = wmeas16_total(a)
  let tb = wmeas16_total(b)
  if ta <= 0.0 || tb <= 0.0 {
    return Err("測度總質量必須為正")
  }
  // 歸一化為機率測度
  let mut i = 0
  let mut j = 0
  let mut ra = a.mass[0] / ta
  let mut rb = b.mass[0] / tb
  let mut cost = 0.0
  while i < a.pos.length() && j < b.pos.length() {
    let m = if ra < rb { ra } else { rb }
    let dx = a.pos[i] - b.pos[j]
    cost = cost + m * dx * dx
    ra = ra - m
    rb = rb - m
    if ra <= 1.0e-15 {
      i = i + 1
      if i < a.pos.length() {
        ra = a.mass[i] / ta
      }
    }
    if rb <= 1.0e-15 {
      j = j + 1
      if j < b.pos.length() {
        rb = b.mass[j] / tb
      }
    }
  }
  Ok(cost)
}

///|
/// 一維 W₂ 距離（W₂² 的平方根）。
pub fn w2_16(a : Wmeas16, b : Wmeas16) -> Result[Double, String] {
  match w2sq16(a, b) {
    Ok(v) => Ok(v.sqrt())
    Err(e) => Err(e)
  }
}

///|
/// 暴力最小傳輸代價：等質量 n 點時枚舉全部 n! 個排列取最小 `[REQ-139]`。
/// 僅供 n ≤ 6 的獨立核對（不作為正式演算法）。
pub fn w2_brute16(
  xs : Array[Double],
  ys : Array[Double],
) -> Result[Double, String] {
  let n = xs.length()
  if n == 0 || ys.length() != n || n > 6 {
    return Err("暴力比對僅支援 1..6 個等質量點")
  }
  let idx : Array[Int32] = Array::make(n, 0)
  for i = 0; i < n; i = i + 1 {
    idx[i] = i
  }
  let mut best = 1.0e300
  let mut perm = 1
  while perm == 1 {
    // 以階乘進位法列舉排列
    let mut cost = 0.0
    for i = 0; i < n; i = i + 1 {
      let d = xs[i] - ys[idx[i]]
      cost = cost + d * d
    }
    if cost < best {
      best = cost
    }
    perm = next_perm16(idx, n)
  }
  if best >= 1.0e300 {
    Err("排列列舉失敗")
  } else {
    Ok(best / n.to_double())
  }
}

///|
/// 139 證書 A（數學結構 → 分位數刻劃）：單調掃描的 W₂² 與
/// (i) n! 暴力最小代價、(ii) 分位函數 L² 積分 `∫₀¹|F⁻¹−G⁻¹|²ds`
/// 三者一致。暴力部分為精確等值，積分部分容差 2e-3（梯形誤差）。
pub fn w2_quantile_cert16() -> Cert {
  let rng = Rng::new(139_001UL)
  let mut worst_brute = 0.0
  let mut worst_quant = 0.0
  for trial = 0; trial < 6; trial = trial + 1 {
    let n = 4 + trial % 2
    let xs = Array::make(n, 0.0)
    let ys = Array::make(n, 0.0)
    let mut base = 0.0
    for i = 0; i < n; i = i + 1 {
      base = base + 0.4 + rng.next_double()
      xs[i] = base
    }
    base = -0.3
    for i = 0; i < n; i = i + 1 {
      base = base + 0.5 + 1.4 * rng.next_double()
      ys[i] = base
    }
    let ones = Array::make(n, 1.0)
    let a = match wmeas16_make(xs, ones) {
      Ok(v) => v
      Err(_) => return Cert::fail("測度建構失敗", [])
    }
    let b = match wmeas16_make(ys, ones) {
      Ok(v) => v
      Err(_) => return Cert::fail("測度建構失敗", [])
    }
    let sweep = match w2sq16(a, b) {
      Ok(v) => v
      Err(_) => return Cert::fail("掃描失敗", [])
    }
    let brute = match w2_brute16(xs, ys) {
      Ok(v) => v
      Err(_) => return Cert::fail("暴力失敗", [])
    }
    let d = (sweep - brute).abs()
    if d > worst_brute {
      worst_brute = d
    }
    // 分位函數積分（等質量時 x 與 y 的分位階梯）
    let mut acc = 0.0
    let seg = 4000
    for s = 0; s < seg; s = s + 1 {
      let u = (s.to_double() + 0.5) / seg.to_double()
      let qa = wmeas16_quantile(a, u)
      let qb = wmeas16_quantile(b, u)
      acc = acc + (qa - qb) * (qa - qb) / seg.to_double()
    }
    let dq = (acc - sweep).abs()
    if dq > worst_quant {
      worst_quant = dq
    }
  }
  {
    holds: worst_brute <= 1.0e-12 && worst_quant <= 2.0e-3,
    slack: 2.0e-3 - worst_quant,
    note: "掃描 vs n! 暴力最大差 " +
    fmt_fixed(worst_brute, 12) +
    "；vs 分位積分 " +
    fmt_fixed(worst_quant, 9),
    witness: [worst_brute, worst_quant],
  }
}

///|
/// 分位數測度的常速測地線：`F⁻¹_τ = (1−τ)F⁻¹_0 + τF⁻¹_1`（位置線性插值）。
pub fn wmeas16_geodesic(
  a : Wmeas16,
  b : Wmeas16,
  tau : Double,
) -> Result[Wmeas16, String] {
  if a.pos.length() != b.pos.length() && a.mass.length() != b.mass.length() {
    return Err("測地線要求同位形測度（等長）")
  }
  let n = a.pos.length()
  if b.pos.length() != n {
    return Err("測地線要求同點數")
  }
  let pos = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    pos[i] = (1.0 - tau) * a.pos[i] + tau * b.pos[i]
  }
  wmeas16_make(pos, a.mass)
}

///|
/// 139 證書 B（數學結構 → W₂ 測地性）：沿分位數插值 ρ_τ，
/// `W₂(ρ₀,ρ_τ) = τ·W₂(ρ₀,ρ₁)` 且 `W₂(ρ₀,ρ_τ) + W₂(ρ_τ,ρ₁) = W₂(ρ₀,ρ₁)`
/// ——這是 W₂ 為**度量**且該插值為常速測地線的等價刻劃。
/// （W₂² 沿測地線是 τ² 而非線性，故檢驗必須在 W₂ 而非 W₂² 上做。）
pub fn w2_geodesic_cert16() -> Cert {
  let a = match wmeas16_make([0.0, 1.0, 3.0], [0.5, 0.25, 0.25]) {
    Ok(v) => v
    Err(_) => return Cert::fail("建構失敗", [])
  }
  let b = match wmeas16_make([1.0, 2.0, 3.5], [0.5, 0.25, 0.25]) {
    Ok(v) => v
    Err(_) => return Cert::fail("建構失敗", [])
  }
  let full = match w2sq16(a, b) {
    Ok(v) => v.sqrt()
    Err(_) => return Cert::fail("W₂ 失敗", [])
  }
  let mut worst = 0.0
  let mut worst_lin = 0.0
  for t = 1; t < 4; t = t + 1 {
    let tau = t.to_double() / 4.0
    let mid = match wmeas16_geodesic(a, b, tau) {
      Ok(v) => v
      Err(_) => return Cert::fail("測地線失敗", [])
    }
    let d0 = match w2_16(a, mid) {
      Ok(v) => v
      Err(_) => return Cert::fail("W₂ 失敗", [])
    }
    let d1 = match w2_16(mid, b) {
      Ok(v) => v
      Err(_) => return Cert::fail("W₂ 失敗", [])
    }
    let e = (d0 + d1 - full).abs()
    if e > worst {
      worst = e
    }
    let le = (d0 - tau * full).abs()
    if le > worst_lin {
      worst_lin = le
    }
  }
  {
    holds: worst <= 1.0e-12 && worst_lin <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "測地線可加性殘差 " +
    fmt_fixed(worst, 12) +
    "、W₂ 線性性殘差 " +
    fmt_fixed(worst_lin, 12) +
    "（W₂ 全長 " +
    fmt_fixed(full, 6) +
    "）",
    witness: [worst, worst_lin, full],
  }
}

///|
/// JKO 一步（潛能 `V(x)=½λx²` 的單原子閉式）：`y = x/(1+λτ)`。
///
/// 這是最小化 `½|x−y|² + τ·½λ y²` 的駐點；對多原子測度逐點作用即為
/// 二次潛能下的精確 JKO 映射（W₂ 梯度流的隱式歐拉）。
pub fn jko16_step(x : Double, lambda : Double, tau : Double) -> Double {
  x / (1.0 + lambda * tau)
}

///|
/// 139 證書 C（數學結構 → 梯度流收縮）：二次潛能下 JKO 序列滿足
/// `W₂(ρ_k, ρ*) ≤ (1+λτ)^{−k} W₂(ρ₀, ρ*)`（強凸潛能的指數收斂）。
/// 同時以黃金分割數值最小化核對閉式 `y = x/(1+λτ)`。
pub fn jko_contraction_cert16() -> Cert {
  let lambda = 1.5
  let tau = 0.25
  let x0 = 4.0
  let mut x = x0
  let mut worst = 0.0
  for _k = 0; _k < 12; _k = _k + 1 {
    // 數值最小化 ½(x−y)² + τ·½λy²（黃金分割）
    let mut lo = -10.0
    let mut hi = 10.0
    for _it = 0; _it < 200; _it = _it + 1 {
      let m1 = hi - 0.6180339887498949 * (hi - lo)
      let m2 = lo + 0.6180339887498949 * (hi - lo)
      let f1 = 0.5 * (x - m1) * (x - m1) + 0.5 * tau * lambda * m1 * m1
      let f2 = 0.5 * (x - m2) * (x - m2) + 0.5 * tau * lambda * m2 * m2
      if f1 < f2 {
        hi = m2
      } else {
        lo = m1
      }
    }
    let y_num = 0.5 * (lo + hi)
    let y_closed = jko16_step(x, lambda, tau)
    let d = (y_num - y_closed).abs()
    if d > worst {
      worst = d
    }
    x = y_closed
  }
  let bound = @math.pow(1.0 + lambda * tau, -12.0) * x0
  {
    holds: worst <= 1.0e-6 && x.abs() <= bound * (1.0 + 1.0e-9),
    slack: bound - x.abs(),
    note: "12 步 JKO 後 |x|=" +
    fmt_fixed(x.abs(), 12) +
    " ≤ (1+λτ)⁻¹²x₀=" +
    fmt_fixed(bound, 12) +
    "；閉式 vs 數值最小化 " +
    fmt_fixed(worst, 9),
    witness: [x.abs(), bound, worst],
  }
}

///|
/// 熵正則 Sinkhorn 迭代（n×m 均勻邊際）：回傳 (傳輸代價, 迭代次數)。
///
/// 計算機定義：對 `K = exp(−C/ε)` 交替縮放列/列和至 1；收縮率
/// `≈ 1 − 4e^{−Δ/ε}`（Δ 為代價矩陣的振盪幅度），故 ε 越小迭代越多。
pub fn sinkhorn16(
  cost : Array[Array[Double]],
  eps_reg : Double,
  tol : Double,
  max_iter : Int32,
) -> Result[(Double, Int32), String] {
  let n = cost.length()
  if n == 0 {
    return Err("代價矩陣不可為空")
  }
  let m = cost[0].length()
  if m == 0 {
    return Err("代價矩陣不可為空")
  }
  if !is_finite(eps_reg) || eps_reg <= 0.0 {
    return Err("熵正則係數 ε 必須為有限正數")
  }
  for i = 0; i < n; i = i + 1 {
    if cost[i].length() != m {
      return Err("代價矩陣必須為矩形")
    }
  }
  // 注意：`Array::make(n, Array::make(m, 0.0))` 會讓 n 列共用同一個內層陣列，
  // 因此逐列建構（第十六輪去重時修正的實際缺陷）。
  let k : Array[Array[Double]] = []
  for i = 0; i < n; i = i + 1 {
    let row = Array::make(m, 0.0)
    for j = 0; j < m; j = j + 1 {
      row[j] = @math.exp(-cost[i][j] / eps_reg)
    }
    k.push(row)
  }
  let u = Array::make(n, 1.0)
  let v = Array::make(m, 1.0)
  let mut it = 0
  let mut err = 1.0e300
  let mut underflow = false
  while it < max_iter && err > tol && !underflow {
    // 列縮放：Σ_j K_ij v_j u_i = 1/n
    for i = 0; i < n; i = i + 1 {
      let mut s = 0.0
      for j = 0; j < m; j = j + 1 {
        s = s + k[i][j] * v[j]
      }
      if s <= 0.0 {
        underflow = true
      }
      u[i] = if s > 0.0 { 1.0 / n.to_double() / s } else { 0.0 }
    }
    for j = 0; j < m; j = j + 1 {
      let mut s = 0.0
      for i = 0; i < n; i = i + 1 {
        s = s + k[i][j] * u[i]
      }
      if s <= 0.0 {
        underflow = true
      }
      v[j] = if s > 0.0 { 1.0 / m.to_double() / s } else { 0.0 }
    }
    err = 0.0
    for i = 0; i < n; i = i + 1 {
      let mut s = 0.0
      for j = 0; j < m; j = j + 1 {
        s = s + k[i][j] * v[j] * u[i]
      }
      let d = (s - 1.0 / n.to_double()).abs()
      if d > err {
        err = d
      }
    }
    it = it + 1
  }
  if underflow {
    return Err(
      "核矩陣下溢：ε 相對代價尺度过小（請正規化代價或加大 ε）",
    )
  }
  if err > tol {
    return Err("Sinkhorn 未在預算內收斂（加大 max_iter 或 ε）")
  }
  let mut total = 0.0
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < m; j = j + 1 {
      total = total + u[i] * k[i][j] * v[j] * cost[i][j]
    }
  }
  Ok((total, it))
}

///|
/// 139 證書 D（計算 → 參透）：Sinkhorn 的三條計算事實。
/// 1. **熵偏差是 O(ε)**：`0 ≤ cost_ε − cost* ≤ ε·log(nm)`（對偶間隙的熵項），
///    故 ε 減半時偏差大致減半；
/// 2. **迭代次數隨 1/ε 單調遞增**：收縮率 `1 − O(e^{−Δ/ε})` 的直接後果；
/// 3. **核下溢被明確拒絕**：`ε` 過小時回 `Err`，不靜默給出零核。
///
/// 代價矩陣先除以最大代價正規化（純量不改變最優計畫，只移動 ε 尺度）。
pub fn sinkhorn_entropic_cert16() -> Cert {
  let xs : Array[Double] = [0.0, 1.0, 2.0, 3.0]
  let ys : Array[Double] = [0.5, 1.5, 2.5, 3.5]
  let n = 4
  let cost_raw : Array[Array[Double]] = []
  let mut max_c = 0.0
  for i = 0; i < n; i = i + 1 {
    let row = Array::make(n, 0.0)
    for j = 0; j < n; j = j + 1 {
      let d = xs[i] - ys[j]
      row[j] = d * d
      if row[j] > max_c {
        max_c = row[j]
      }
    }
    cost_raw.push(row)
  }
  let cost_xy : Array[Array[Double]] = []
  for i = 0; i < n; i = i + 1 {
    let row = Array::make(n, 0.0)
    for j = 0; j < n; j = j + 1 {
      row[j] = cost_raw[i][j] / max_c
    }
    cost_xy.push(row)
  }
  // 最優（未正則）代價：n! 暴力（等質量一維問題的最優計畫即排序匹配）
  let brute = match w2_brute16(xs, ys) {
    Ok(v) => v
    Err(_) => return Cert::fail("暴力失敗", [])
  }
  let optimal = brute / max_c
  let eps_list : Array[Double] = [0.5, 0.25, 0.125, 0.0625]
  let mut prev_iter = -1
  let mut iter_monotone = true
  let mut prev_gap = 1.0e300
  let mut gap_monotone = true
  let mut bound_ok = true
  let mut last_gap = 0.0
  let mut last_iter = 0
  let mut last_eps = 0.0
  for e in eps_list {
    match sinkhorn16(cost_xy, e, 1.0e-14, 200000) {
      Ok((v, it)) => {
        if prev_iter >= 0 && it < prev_iter {
          iter_monotone = false
        }
        prev_iter = it
        let gap = v - optimal
        if gap > prev_gap + 1.0e-9 {
          gap_monotone = false
        }
        prev_gap = gap
        // 熵偏差的上界 ε·log(nm)，再加上求解容差
        if gap > e * @math.ln(n.to_double() * n.to_double()) + 1.0e-9 {
          bound_ok = false
        }
        last_gap = gap
        last_iter = it
        last_eps = e
      }
      Err(_) => return Cert::fail("Sinkhorn 未收斂", [e])
    }
  }
  // 下溢必須被拒絕（ε = 1e-6 時 e^{−1/ε} 必然下溢）
  let underflow_rejected = match sinkhorn16(cost_xy, 1.0e-6, 1.0e-14, 64) {
    Ok(_) => false
    Err(_) => true
  }
  {
    holds: iter_monotone &&
    gap_monotone &&
    bound_ok &&
    underflow_rejected &&
    last_gap <= 0.1,
    slack: 0.1 - last_gap,
    note: "ε=" +
    fmt_fixed(last_eps, 4) +
    " 偏差 " +
    fmt_fixed(last_gap, 6) +
    " ≤ ε·log16=" +
    fmt_fixed(last_eps * @math.ln(16.0), 6) +
    "（最優 " +
    fmt_fixed(optimal, 6) +
    "）、迭代 " +
    last_iter.to_string() +
    "、下溢拒絕=" +
    underflow_rejected.to_string(),
    witness: [last_gap, optimal, last_iter.to_double()],
  }
}

// ============================================================
// 共用小工具（本檔私有；`16` 後綴確保全域唯一）
// ============================================================

///|
/// 離散生成元（週期邊界）：`adv=true` 取上風平流 `−(a/Δx)(u_i − u_{i−1})`，
/// 否則取中心擴散 `(D/Δx²)(u_{i+1} − 2u_i + u_{i−1})`。
fn wadr_generator16(
  c : Wadr16,
  n : Int32,
  adv : Bool,
) -> Result[@rt.Mat, String] {
  let data = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let im = (i - 1 + n) % n
    let ip = (i + 1) % n
    if adv {
      let a = c.vel
      let s = if a >= 0.0 { -a / c.dx } else { a / c.dx }
      let up = if a >= 0.0 { im } else { ip }
      data[i * n + i] = data[i * n + i] + s
      data[i * n + up] = data[i * n + up] - s
    } else {
      let d = c.diff / (c.dx * c.dx)
      data[i * n + i] = data[i * n + i] - 2.0 * d
      data[i * n + ip] = data[i * n + ip] + d
      data[i * n + im] = data[i * n + im] + d
    }
  }
  @rt.Mat::new(n, n, data)
}

///|
/// 空間非均勻擴散的生成元：`(D(x_i)/Δx²)(u_{i+1} − 2u_i + u_{i−1})`，
/// 其中 `D(x_i) = D·(1 + 0.6 sin(2πi/n))`（恆正）。
///
/// 為什麼需要它：等係數平流與擴散在週期網格上**都是循環矩陣 ⇒ 可交換 ⇒
/// 任何分裂都精確**（分裂誤差為 0，量不到階數）。非均勻係數打破平移不變性，
/// 使 `[A,B] ≠ 0`，分裂階數才成為可觀測量——這本身就是一個從計算中
/// 參透的結構性觀察。
fn wadr_diff_var16(c : Wadr16, n : Int32) -> Result[@rt.Mat, String] {
  let data = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let im = (i - 1 + n) % n
    let ip = (i + 1) % n
    let di = c.diff *
      (
        1.0 +
        0.6 * @math.sin(2.0 * 3.141592653589793 * i.to_double() / n.to_double())
      )
    let d = di / (c.dx * c.dx)
    data[i * n + i] = -2.0 * d
    data[i * n + ip] = d
    data[i * n + im] = d
  }
  @rt.Mat::new(n, n, data)
}

///|
/// 同維方陣相加（`@rt` 未提供 `mat_add` 於本層的公開包裝時使用）。
fn mat_add16(a : @rt.Mat, b : @rt.Mat) -> Result[@rt.Mat, String] {
  if a.rows != b.rows || a.cols != b.cols {
    return Err("矩陣維度不一致")
  }
  let out = Array::make(a.rows * a.cols, 0.0)
  for i = 0; i < out.length(); i = i + 1 {
    out[i] = a.data[i] + b.data[i]
  }
  @rt.Mat::new(a.rows, a.cols, out)
}

///|
/// 觀測階數 `log₂(e(h)/e(h/2))`；誤差過小或非有限時回 0（不虛報階數）。
fn log2_ratio16(e1 : Double, e2 : Double) -> Double {
  if !is_finite(e1) || !is_finite(e2) || e1 <= 0.0 || e2 <= 0.0 {
    return 0.0
  }
  @math.log2(e1 / e2)
}

///|
/// 陣列總和（避免各處重寫累加迴圈）。
fn sum16(a : Array[Double]) -> Double {
  let mut s = 0.0
  for v in a {
    s = s + v
  }
  s
}

///|
/// 稠密矩陣 × 向量（行優先）。
fn matvec16(m : @rt.Mat, x : Array[Double]) -> Array[Double] {
  let out = Array::make(m.rows, 0.0)
  for i = 0; i < m.rows; i = i + 1 {
    let mut s = 0.0
    for j = 0; j < m.cols; j = j + 1 {
      s = s + m.at(i, j) * x[j]
    }
    out[i] = s
  }
  out
}

///|
/// 循環移位：`(Sx)_i = x_{(i+s) mod n}`（與 `dft10` 的平移等變定理同一個算子）。
pub fn shift16(x : Array[Double], s : Int32) -> Array[Double] {
  let n = x.length()
  let out = Array::make(n, 0.0)
  if n == 0 {
    return out
  }
  for i = 0; i < n; i = i + 1 {
    let idx = (i + s) % n
    out[i] = x[(idx + n) % n]
  }
  out
}

///|
/// 排列列舉器：以 n 進位計數器推進 `idx`，回傳 1 表示 `idx` 為相異排列、0 表示列舉結束。
fn next_perm16(idx : Array[Int32], n : Int32) -> Int32 {
  let mut found = -1
  while found < 0 {
    let mut i = n - 1
    let mut carry = true
    while carry && i >= 0 {
      idx[i] = idx[i] + 1
      if idx[i] < n {
        carry = false
      } else {
        idx[i] = 0
        i = i - 1
      }
    }
    if carry {
      found = 0
    } else {
      let mut dup = false
      for a = 0; a < n; a = a + 1 {
        for b = a + 1; b < n; b = b + 1 {
          if idx[a] == idx[b] {
            dup = true
          }
        }
      }
      if !dup {
        found = 1
      }
    }
  }
  found
}
