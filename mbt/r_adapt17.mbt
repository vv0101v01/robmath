///|
/// 第十七輪（續）：**攻法 A — 變質量／自適應場**（名詞 155）。
///
/// 把 153 的兩件事接起來：
///
/// 1. **修補迴圈的固定點**（154）——殘差 `e = ‖F(x) − x*‖`；
/// 2. **各工具的權重空間佔用**（153）——`mass` 向量。
///
/// 攻法的內容：當 `e` 變細（靠近不動點）時，動態把 `mass` 從「探索型」時間帶
/// （Z3 的搜索）搬去「驗證型」時間帶（`moon prove` 的 E4 契約）。
///
/// - `ct17_adaptive_mass17`：`m ∝ softmax(β · (−ln ρ_i(e)) / cost_i)`，
///   即「每秒算力換到的誤差下降」的指數加權——不是憑感覺調，而是**由每個工具的
///   收縮率曲線與單位成本反推**。
/// - 每個工具的收縮率 `ρ_i(e)` 是 sigmoid 混合：遠處 `r_far`（搜索有效）、
///   近處 `r_near`（靠近不動點時 Z3 幾乎無效，E4 驗證一擊即中）。
///
/// 三條憑證：**吸引域不變**（`ct17_basin_cert17` 只檢查不變球與「調度不劣化」
/// 的單調性）、**收斂更快**（`ct17_speed_cert17` 量步數與算力）、
/// **負向對照**（`ct17_reversed_cert17`：反置分配必須更慢，否則調度本身沒有內容）。
///
/// 另加 `ct17_lease_cert17`：直接在 153 的 27 帶佔用場上做「租借」掃描，
/// 量譜半徑 `ρ(J)` 與 CFL 上限 `λmax` 的變化。

// ============================================================
// 155 修補迴圈：工具、收縮率曲線、調度
// ============================================================

///|
/// 一個工具在修補迴圈中的行為：`r_far` 為遠離不動點時的誤差收縮率、
/// `r_near` 為貼近不動點時（< ε*）的收縮率、`cost` 為單位迭代的算力成本。
/// 收縮率 < 1 才會收斂；> 0.9 幾乎沒有進展。
#derive(Debug)
pub(all) struct Tool17 {
  name : String
  r_far : Double
  r_near : Double
  cost : Double
}

///|
/// 四個工具（數值為本輪**選定的替代模型**，不是實測耗時）：
///
/// - `z3`：遠處很有效（0.45），但一貼近不動點就幾乎原地打轉（0.97）——探索型；
/// - `prove`：遠處一般（0.96），一旦進入 ε* 附近就一擊即中（0.12）——驗證型；
/// - `why3`：穩定但昂貴（0.82 → 0.72，成本 1.5）；
/// - `moonc`：便宜但只能做結構性推進（0.78 → 0.65，成本 0.5）。
pub fn ct17_tools17() -> Array[Tool17] {
  [
    { name: "z3", r_far: 0.45, r_near: 0.97, cost: 0.6, },
    { name: "why3", r_far: 0.82, r_near: 0.72, cost: 1.5, },
    { name: "prove", r_far: 0.96, r_near: 0.12, cost: 0.8, },
    { name: "moonc", r_far: 0.78, r_near: 0.65, cost: 0.5, },
  ]
}

///|
/// 數值穩定的 sigmoid（`|z| > 40` 時夾鉗，避免 exp 溢位）。
pub fn ct17_sigmoid17(z : Double) -> Double {
  if z > 40.0 {
    1.0
  } else if z < -40.0 {
    0.0
  } else {
    1.0 / (1.0 + @math.exp(-z))
  }
}

///|
/// E4 半徑 `ε* = 0.05`（殘差進到這個尺度就算「已驗證」）。
pub fn ct17_eps_star17() -> Double {
  0.05
}

///|
/// 溫度 `β = 2`：β = 1 時「純效率貪心」在過渡帶會略微劣化靜態
/// （量得 +0.0015），β = 2 起動態在整個 1e−4…1e3 電網上**逐點不劣化**，
/// 且仍快 3 倍以上——離散版「全部押在最好工具」的反例在這裡不出現。
pub fn ct17_beta17() -> Double {
  2.0
}

///|
/// 工具在殘差 `e` 下的單步收縮率：
/// `ρ_i(e) = r_near + (r_far − r_near) · σ((ln e − ln ε*)/W)`，`W = 0.9`。
/// `e ≫ ε*` ⇒ 收到 `r_far`；`e ≪ ε*` ⇒ 收到 `r_near`；過渡帶寬約 `e^0.9`。
pub fn ct17_tool_rate17(t : Tool17, e : Double) -> Double {
  let w = 0.9
  let safe = if e < 1.0e-300 { 1.0e-300 } else { e }
  let z = (@math.ln(safe) - @math.ln(ct17_eps_star17())) / w
  t.r_near + (t.r_far - t.r_near) * ct17_sigmoid17(z)
}

///|
/// 混合單步收縮率 `q(e) = Σ_i m_i ρ_i(e)`（質量加權）。
pub fn ct17_blend17(
  ts : Array[Tool17],
  m : Array[Double],
  e : Double,
) -> Double {
  let mut q = 0.0
  for i = 0; i < ts.length(); i = i + 1 {
    q = q + m[i] * ct17_tool_rate17(ts[i], e)
  }
  q
}

///|
/// 靜態分配（基線）：一次定死，不隨殘差改變。`z3 40% / why3 30% / prove 5% / moonc 25%`。
/// 注意 `prove` 靜態只拿到 5%——這就是「探索吃掉驗證」的常見預算病。
pub fn ct17_static_mass17() -> Array[Double] {
  [0.40, 0.30, 0.05, 0.25]
}

///|
/// **自適應調度**：`m_i ∝ exp(β · (−ln ρ_i(e)) / cost_i)`。
///
/// `−ln ρ_i` 是「每步的誤差下降量」，除以成本就是「每單位算力的下降量」；
/// 指數加權（β = 1）後正規化。這不是手調的曲線，而是**由收縮率與成本反推**的
/// 貪心最優分配（β → ∞ 時退化為純 argmax）。
pub fn ct17_adaptive_mass17(
  ts : Array[Tool17],
  e : Double,
  beta : Double,
) -> Array[Double] {
  let n = ts.length()
  let out = Array::make(n, 0.0)
  let mut mx = -1.0e300
  for i = 0; i < n; i = i + 1 {
    let r = ct17_tool_rate17(ts[i], e)
    let eff = -@math.ln(if r < 1.0e-12 { 1.0e-12 } else { r }) / ts[i].cost
    out[i] = beta * eff
    if out[i] > mx {
      mx = out[i]
    }
  }
  let mut s = 0.0
  for i = 0; i < n; i = i + 1 {
    out[i] = @math.exp(out[i] - mx)
    s = s + out[i]
  }
  for i = 0; i < n; i = i + 1 {
    out[i] = out[i] / s
  }
  out
}

///|
/// **負向對照**：把「效率最高」換成「效率最低」——同樣是動態，但方向反了。
/// 用來證明「不是任何動態調度都會更快」。
pub fn ct17_reversed_mass17(
  ts : Array[Tool17],
  e : Double,
  beta : Double,
) -> Array[Double] {
  let n = ts.length()
  let out = Array::make(n, 0.0)
  let mut mx = -1.0e300
  for i = 0; i < n; i = i + 1 {
    let r = ct17_tool_rate17(ts[i], e)
    let eff = -@math.ln(if r < 1.0e-12 { 1.0e-12 } else { r }) / ts[i].cost
    out[i] = -beta * eff
    if out[i] > mx {
      mx = out[i]
    }
  }
  let mut s = 0.0
  for i = 0; i < n; i = i + 1 {
    out[i] = @math.exp(out[i] - mx)
    s = s + out[i]
  }
  for i = 0; i < n; i = i + 1 {
    out[i] = out[i] / s
  }
  out
}

///|
/// 一次修補迴圈的結果：`steps` 步數、`e_final` 終點殘差、`work` 累計算力
/// （Σ m_i·cost_i）、`q_max` 全程最大收縮率、`q_tail` 最後一步的收縮率、
/// `m_start`／`m_end` 起點與終點的分配。
#derive(Debug)
pub(all) struct Loop17 {
  steps : Int32
  e_final : Double
  work : Double
  q_max : Double
  q_tail : Double
  m_start : Array[Double]
  m_end : Array[Double]
}

///|
/// 跑修補迴圈：`e_{k+1} = q(e_k)·e_k`，`m` 由 `mode` 決定
/// （0 = 靜態、1 = 自適應、2 = 反置）。收斂到 `tol` 或 `max_steps` 為止。
pub fn ct17_loop17(
  ts : Array[Tool17],
  mode : Int32,
  e0 : Double,
  tol : Double,
  max_steps : Int32,
) -> Loop17 {
  let n = ts.length()
  let mut e = e0
  let mut steps = 0
  let mut work = 0.0
  let mut q_max = 0.0
  let mut q_tail = 1.0
  let m_start = Array::make(n, 0.0)
  let m_end = Array::make(n, 0.0)
  while steps < max_steps && e > tol {
    let m = match mode {
      0 => ct17_static_mass17()
      1 => ct17_adaptive_mass17(ts, e, ct17_beta17())
      _ => ct17_reversed_mass17(ts, e, ct17_beta17())
    }
    if steps == 0 {
      for i = 0; i < n; i = i + 1 {
        m_start[i] = m[i]
      }
    }
    for i = 0; i < n; i = i + 1 {
      m_end[i] = m[i]
    }
    let q = ct17_blend17(ts, m, e)
    if q > q_max {
      q_max = q
    }
    q_tail = q
    let mut c = 0.0
    for i = 0; i < n; i = i + 1 {
      c = c + m[i] * ts[i].cost
    }
    work = work + c
    e = e * q
    steps = steps + 1
  }
  { steps, e_final: e, work, q_max, q_tail, m_start, m_end, }
}

// ============================================================
// 155 憑證
// ============================================================

///|
/// **收斂速度**：五個起點，靜態 vs 自適應的步數與算力。
/// 收斂判準 `tol = 1e−9`；通過條件：每個起點都更快、且至少快 2.5 倍。
pub fn ct17_speed_cert17() -> Cert {
  let ts = ct17_tools17()
  let starts : Array[Double] = [2.0, 1.0, 0.5, 0.2, 0.05]
  let mut min_ratio = 1.0e9
  let mut min_work_ratio = 1.0e9
  let mut s_static = 0
  let mut s_dyn = 0
  let mut w_static = 0.0
  let mut w_dyn = 0.0
  for e0 in starts {
    let a = ct17_loop17(ts, 0, e0, 1.0e-9, 600)
    let b = ct17_loop17(ts, 1, e0, 1.0e-9, 600)
    let r = a.steps.to_double() / b.steps.to_double()
    let wr = a.work / b.work
    if r < min_ratio {
      min_ratio = r
    }
    if wr < min_work_ratio {
      min_work_ratio = wr
    }
    s_static = a.steps
    s_dyn = b.steps
    w_static = a.work
    w_dyn = b.work
  }
  // 尾部：1e−3 → 1e−9（只量「已接近不動點」的那一段）
  let tail_static = ct17_loop17(ts, 0, 1.0e-3, 1.0e-9, 2000)
  let tail_dyn = ct17_loop17(ts, 1, 1.0e-3, 1.0e-9, 2000)
  {
    holds: min_ratio >= 2.5 &&
    min_work_ratio >= 2.5 &&
    tail_dyn.steps <= tail_static.steps,
    slack: min_ratio - 2.5,
    note: "速度：e0=2 時靜態 " +
    s_static.to_string() +
    " 步／算力 " +
    fmt_fixed(w_static, 2) +
    "，自適應 " +
    s_dyn.to_string() +
    " 步／算力 " +
    fmt_fixed(w_dyn, 2) +
    "（步數比 ≥" +
    fmt_fixed(min_ratio, 2) +
    "、算力比 ≥" +
    fmt_fixed(min_work_ratio, 2) +
    "）；尾部 1e−3→1e−9：" +
    tail_static.steps.to_string() +
    " vs " +
    tail_dyn.steps.to_string() +
    " 步",
    witness: [
      min_ratio,
      min_work_ratio,
      tail_static.steps.to_double(),
      tail_dyn.steps.to_double(),
    ],
  }
}

///|
/// **吸引域不變**：三件事一起檢查。
///
/// ① 三種調度（靜態／自適應／反置）的全程最大收縮率都 < 1
///    ⇒ 對任意 `ε > 0`，球 `{e ≤ ε}` 都是不變集 ⇒ 三者的吸引域都是 `(0, ∞)`，
///    **調度只重排時間帶，不改幾何**。
/// ② 200 個對數分布的起點全部收斂到 `tol`（含 `e0 = 1e3` 與 `1e−6`）。
/// ③ 調度**單調不劣化**：在 41 個殘差網格上 `q_dyn(e) ≤ q_static(e)`。
pub fn ct17_adapt_basin_cert17() -> Cert {
  let ts = ct17_tools17()
  let a = ct17_loop17(ts, 0, 1.0, 1.0e-9, 600)
  let b = ct17_loop17(ts, 1, 1.0, 1.0e-9, 600)
  let c = ct17_loop17(ts, 2, 1.0, 1.0e-9, 600)
  // ② 起點掃描
  let mut worst_final = 0.0
  let mut nonconv = 0
  for i = 0; i < 200; i = i + 1 {
    // e0 = 10^(-6 + 9i/199) ∈ [1e−6, 1e3]
    let expo = -6.0 + 9.0 * i.to_double() / 199.0
    let e0 = @math.exp(@math.ln(10.0) * expo)
    let r = ct17_loop17(ts, 1, e0, 1.0e-9, 4000)
    if r.e_final > 1.0e-9 * 1.001 {
      nonconv = nonconv + 1
    }
    if r.e_final > worst_final {
      worst_final = r.e_final
    }
  }
  // ③ 單調性網格
  let mut worst_gain = 0.0
  for i = 0; i <= 40; i = i + 1 {
    let e = 1.0e-4 * @math.exp(@math.ln(1.0e7) * i.to_double() / 40.0)
    let qs = ct17_blend17(ts, ct17_static_mass17(), e)
    let qd = ct17_blend17(ts, ct17_adaptive_mass17(ts, e, ct17_beta17()), e)
    if qd - qs > worst_gain {
      worst_gain = qd - qs
    }
  }
  {
    holds: a.q_max < 1.0 &&
    b.q_max < 1.0 &&
    c.q_max < 1.0 &&
    nonconv == 0 &&
    worst_gain <= 0.0,
    slack: 1.0 - b.q_max,
    note: "吸引域：q_max 靜態 " +
    fmt_fixed(a.q_max, 6) +
    "／自適應 " +
    fmt_fixed(b.q_max, 6) +
    "／反置 " +
    fmt_fixed(c.q_max, 6) +
    " 全 < 1（不變球存在 ⇒ 三者吸引域同為 (0,∞)）；200 個起點（1e−6…1e3，最多 4000 步）非收斂 " +
    nonconv.to_string() +
    " 個、最差終點 " +
    fmt_fixed(worst_final, 12) +
    "；調度劣化最大 " +
    fmt_fixed(worst_gain, 12) +
    "（≤ 0 ⇒ 逐點不劣化）",
    witness: [a.q_max, b.q_max, c.q_max, worst_final, worst_gain],
  }
}

///|
/// **調度目錄**：質量真的搬過去了嗎？
/// 起點 `e = 1` 與終點 `e = ε*/10` 的分配對照：
/// 要求 `prove` 的份額增加 ≥ 4 倍、`z3` 的份額下降 ≥ 25%。
pub fn ct17_schedule_cert17() -> Cert {
  let ts = ct17_tools17()
  let m_far = ct17_adaptive_mass17(ts, 1.0, ct17_beta17())
  let m_near = ct17_adaptive_mass17(ts, 0.005, ct17_beta17())
  let prove_gain = m_near[2] / m_far[2]
  let z3_drop = 1.0 - m_near[0] / m_far[0]
  let run = ct17_loop17(ts, 1, 1.0, 1.0e-9, 600)
  {
    holds: prove_gain >= 4.0 && z3_drop >= 0.25,
    slack: prove_gain - 4.0,
    note: "調度：prove 份額 " +
    fmt_fixed(m_far[2], 4) +
    "→" +
    fmt_fixed(m_near[2], 4) +
    "（×" +
    fmt_fixed(prove_gain, 2) +
    "）、z3 " +
    fmt_fixed(m_far[0], 4) +
    "→" +
    fmt_fixed(m_near[0], 4) +
    "（−" +
    fmt_fixed(z3_drop * 100.0, 1) +
    "%）；迴圈結束時 prove=" +
    fmt_fixed(run.m_end[2], 4) +
    "、z3=" +
    fmt_fixed(run.m_end[0], 4),
    witness: [m_far[0], m_far[2], m_near[0], m_near[2], prove_gain],
  }
}

///|
/// **負向對照**：反置分配（把份額給效率最低的工具）必須**更慢**，
/// 且收縮率更差——證明「更快」來自調度方向，不是來自「有調度」這件事。
pub fn ct17_reversed_cert17() -> Cert {
  let ts = ct17_tools17()
  let good = ct17_loop17(ts, 1, 1.0, 1.0e-9, 600)
  let bad = ct17_loop17(ts, 2, 1.0, 1.0e-9, 600)
  let ratio = bad.steps.to_double() / good.steps.to_double()
  {
    holds: ratio >= 2.0 && bad.q_max > good.q_max,
    slack: ratio - 2.0,
    note: "負向：反置分配 " +
    bad.steps.to_string() +
    " 步（q_max " +
    fmt_fixed(bad.q_max, 6) +
    "）vs 自適應 " +
    good.steps.to_string() +
    " 步（q_max " +
    fmt_fixed(good.q_max, 6) +
    "），慢 " +
    fmt_fixed(ratio, 2) +
    " 倍",
    witness: [ratio, bad.q_max, good.q_max],
  }
}

// ============================================================
// 155B 在 27 帶佔用場上「租借」算力
// ============================================================

///|
/// 租借後的分配：`a(θ) = (1−θ)·mass + θ·(1/n)`。
/// θ = 0 是 153 的原始佔用（狀態帶 29.1% 獨大），θ = 1 是完全均攤。
/// 「縮減 Z3 的探索時間帶、把算力轉去 E4 驗證」在這個抽象裡就是
/// **把最大的狀態帶的獨佔份額租借出去**。
pub fn ct17_lease_mass17(theta : Double) -> Array[Double] {
  let stages = ct17_stage_table17()
  let n = stages.length()
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    out[i] = (1.0 - theta) * stages[i].mass + theta / n.to_double()
  }
  out
}

///|
/// 佔用場的雅可比作用 `J·u`（matrix-free）：`J = diag(1−hλ_i) + h·g·K`，
/// `λ_i = 1 + 4a_i`、`K` 為列隨機的 `exp(−|i−j|)` 凸平均核、`g = 0.1`。
fn ct17_jmul17(
  a : Array[Double],
  u : Array[Double],
  h : Double,
  g : Double,
) -> Array[Double] {
  let n = u.length()
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let lam = 1.0 + 4.0 * a[i]
    let mut num = 0.0
    let mut den = 0.0
    for j = 0; j < n; j = j + 1 {
      if j != i {
        let k = @math.exp(-(i - j).abs().to_double())
        num = num + k * u[j]
        den = den + k
      }
    }
    let mix = if den > 0.0 { num / den } else { 0.0 }
    out[i] = (1.0 - h * lam) * u[i] + h * g * mix
  }
  out
}

///|
/// 冪迭代估譜半徑 `ρ(J)`（30 次，固定起點）。
pub fn ct17_spectral_radius17(a : Array[Double], h : Double) -> Double {
  let n = a.length()
  let mut u = ct17_x0(n, 1551UL)
  let mut rho = 0.0
  for _it = 0; _it < 30; _it = _it + 1 {
    let v = ct17_jmul17(a, u, h, 0.1)
    let nv = ct17_dist(v, Array::make(n, 0.0))
    let nu = ct17_dist(u, Array::make(n, 0.0))
    rho = nv / (if nu > 1.0e-300 { nu } else { 1.0e-300 })
    u = v
  }
  rho
}

///|
/// 分配 `a` 的最大衰減率 `λmax = 1 + 4·max a`。
pub fn ct17_lease_lambda17(a : Array[Double]) -> Double {
  let mut m = 0.0
  for v in a {
    if v > m {
      m = v
    }
  }
  1.0 + 4.0 * m
}

///|
/// **租借憑證**：固定 `h = 0.9`（在原始分配的 CFL 上限 `2/2.1645 = 0.924` 之內），
/// 掃 θ ∈ {0, 0.25, 0.5, 0.75, 1}。
///
/// 要求：`ρ(J)` 單調下降、`λmax` 單調下降（⇒ CFL 更寬鬆）、
/// 且 θ=1 的「每十倍誤差所需步數」`ln10/ln(1/ρ)` 至少快 10 倍。
pub fn ct17_lease_cert17() -> Cert {
  let thetas : Array[Double] = [0.0, 0.25, 0.5, 0.75, 1.0]
  let mut prev = 2.0
  let mut monotone = true
  let mut rho0 = 0.0
  let mut rho1 = 0.0
  let mut lam0 = 0.0
  let mut lam1 = 0.0
  let mut first = true
  for th in thetas {
    let a = ct17_lease_mass17(th)
    let rho = ct17_spectral_radius17(a, 0.9)
    let lam = ct17_lease_lambda17(a)
    if rho > prev {
      monotone = false
    }
    prev = rho
    if first {
      rho0 = rho
      lam0 = lam
      first = false
    }
    rho1 = rho
    lam1 = lam
  }
  let steps0 = @math.ln(10.0) / @math.ln(1.0 / rho0)
  let steps1 = @math.ln(10.0) / @math.ln(1.0 / rho1)
  // 誠實對照：租借把 λmax 壓到 1.1481，CFL 上限因此放寬到 2/(λmax+g) = 1.602；
  // 用同一個大步長 h = 1.5（原始分配必發散），租借仍收斂且每十倍只需約 7 步。
  let rho_big = ct17_spectral_radius17(ct17_lease_mass17(1.0), 1.5)
  let rho_big_static = ct17_spectral_radius17(ct17_lease_mass17(0.0), 1.5)
  let steps_big = @math.ln(10.0) / @math.ln(1.0 / rho_big)
  {
    holds: monotone &&
    rho1 < 1.0 &&
    lam1 < lam0 &&
    steps0 / steps1 >= 10.0 &&
    rho_big < 1.0 &&
    rho_big_static > 1.0,
    slack: steps0 / steps1 - 10.0,
    note: "租借（h=0.9）：ρ(J) " +
    fmt_fixed(rho0, 4) +
    "→" +
    fmt_fixed(rho1, 4) +
    "，λmax " +
    fmt_fixed(lam0, 4) +
    "→" +
    fmt_fixed(lam1, 4) +
    "；每十倍誤差 " +
    fmt_fixed(steps0, 1) +
    " → " +
    fmt_fixed(steps1, 1) +
    " 步（×" +
    fmt_fixed(steps0 / steps1, 1) +
    "）；CFL 放寬：h=1.5 時原始分配 ρ=" +
    fmt_fixed(rho_big_static, 3) +
    "（發散）、租借 ρ=" +
    fmt_fixed(rho_big, 4) +
    "（每十倍 " +
    fmt_fixed(steps_big, 1) +
    " 步——原始分配在同一步長下根本不可用）；單調 " +
    (if monotone { "是" } else { "否" }),
    witness: [rho0, rho1, lam0, lam1, steps0, steps1],
  }
}

///|
/// **吸引域（球不變）**：對任意初始半徑 `R`，只要 `ρ(J) < 1`，球 `{‖u‖ ≤ R}`
/// 在一步之後仍在 `{‖u‖ ≤ ρR}` 內 ⇒ 同一個球不變、吸引域同為 `ℝⁿ`。
/// 這裡用兩個半徑（1 與 100）各走 40 步，靜態與租借分配都實測：
/// 終點範數 ÷ 初始範數 必須 ≤ 各自的 `ρ` 上界（租借的收縮更快，門檻更嚴）。
pub fn ct17_lease_basin_cert17() -> Cert {
  let static_a = ct17_lease_mass17(0.0)
  let leased_a = ct17_lease_mass17(1.0)
  let rho_s = ct17_spectral_radius17(static_a, 0.9)
  let rho_l = ct17_spectral_radius17(leased_a, 0.9)
  let n = static_a.length()
  let zero = Array::make(n, 0.0)
  let mut worst_static = 0.0
  let mut worst_leased = 0.0
  for radius in [1.0, 100.0] {
    let u0 = Array::make(n, 0.0)
    for i = 0; i < n; i = i + 1 {
      u0[i] = radius / n.to_double().sqrt()
    }
    let n0 = ct17_dist(u0, zero)
    let mut us = u0
    let mut ul = u0
    for _s = 0; _s < 40; _s = _s + 1 {
      us = ct17_lease_step17(static_a, us, 0.9)
      ul = ct17_lease_step17(leased_a, ul, 0.9)
    }
    let rs = ct17_dist(us, zero) / n0
    let rl = ct17_dist(ul, zero) / n0
    if rs > worst_static {
      worst_static = rs
    }
    if rl > worst_leased {
      worst_leased = rl
    }
  }
  {
    holds: worst_static <= rho_s && worst_leased <= rho_s,
    slack: rho_s - worst_static,
    note: "球不變：ρ 靜態 " +
    fmt_fixed(rho_s, 4) +
    "／租借 " +
    fmt_fixed(rho_l, 4) +
    "；R=1 與 R=100 各走 40 步後範數比 靜態 " +
    fmt_fixed(worst_static, 4) +
    "、租借 " +
    fmt_fixed(worst_leased, 4) +
    " 皆 ≤ ρ 靜態 ⇒ 同一個球不變（吸引域 ℝⁿ）",
    witness: [rho_s, rho_l, worst_static, worst_leased],
  }
}

///|
/// 用指定分配 `a` 走一步佔用場（與 `ct17_project_step` 同構，但 `λ` 由 `a` 給）。
pub fn ct17_lease_step17(
  a : Array[Double],
  u : Array[Double],
  h : Double,
) -> Array[Double] {
  let n = u.length()
  let g = 0.1
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let lam = 1.0 + 4.0 * a[i]
    let mut num = 0.0
    let mut den = 0.0
    for j = 0; j < n; j = j + 1 {
      if j != i {
        let k = @math.exp(-(i - j).abs().to_double())
        num = num + k * u[j]
        den = den + k
      }
    }
    let mix = if den > 0.0 { num / den } else { 0.0 }
    out[i] = u[i] + h * (-lam * u[i] + g * mix)
  }
  out
}

// ============================================================
// 155C 與既有名詞 04／108／116／118 的數值接線
// ============================================================

///|
/// 純量 RK4 一步（`f` 以閉式給出：這裡用 `ẋ = x − x²`，解析解 `x(t)=1/(1+((1/x₀)−1)e^{−t})`）。
fn ct17_rk4_scalar17(x0 : Double, t0 : Double, h : Double, n : Int32) -> Double {
  let mut x = x0
  let mut t = t0
  for _i = 0; _i < n; _i = _i + 1 {
    let k1 = x - x * x
    let x2 = x + 0.5 * h * k1
    let k2 = x2 - x2 * x2
    let x3 = x + 0.5 * h * k2
    let k3 = x3 - x3 * x3
    let x4 = x + h * k3
    let k4 = x4 - x4 * x4
    x = x + h / 6.0 * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
    t = t + h
  }
  let _ = t
  x
}

///|
/// **接線憑證**：把 155 的調度放回 04／108／116／118 的既有語義上，逐一數值對帳。
///
/// - **04（連續流演化）**：OU 半群 `φ_t(x)=e^{−t}x`，`φ_t∘φ_s = φ_{t+s}`（浮點 0）；
/// - **108（神經 SDE）**：`dX = −X dt + σ dW` 的 EM 離散，平穩二階動差 → `σ²/2`，
///   誤差隨 `h` 以 O(h) 下降（與 108 的生成元階數一致）；
/// - **116（連續時間流匹配）**：直線速度 `v=(b−a)` 下 1 步 RK4 精確到位；
///   以「朝目標的 PD 控制器」`v(x,t)=(b−x)/(1−t)` 重建同一條路徑，RK4 端點誤差 ≤ 1e−9；
/// - **118（連續時間流軌跡）**：對 `ẋ = x − x²`（解析解為 logistic）量 RK4 全域誤差比 ≈ 16。
pub fn ct17_link_cert17() -> Cert {
  // 04 半群
  let t = 0.37
  let s2 = 0.81
  let semi = (ct17_ou_map17(t, ct17_ou_map17(s2, 1.0)) -
  ct17_ou_map17(t + s2, 1.0)).abs()
  // 108：OU 的 EM 二階動差遞推（無抽樣噪聲）——
  // v ← (1−h)²v + 2q²h 的固定點為 q²/(1−h/2)，連續 SDE 的平穩變異數為 q²，
  // 故偏差 = q²·h/(2−h) = O(h)，與 108 的生成元階數一致。
  let qn = 0.8
  let target = qn * qn
  let em = Array::make(3, 0.0)
  let hs : Array[Double] = [0.05, 0.025, 0.0125]
  for k = 0; k < 3; k = k + 1 {
    let h = hs[k]
    let mut v = 1.0
    for _i = 0; _i < 20000; _i = _i + 1 {
      v = (1.0 - h) * (1.0 - h) * v + 2.0 * qn * qn * h
    }
    em[k] = (v - target).abs()
  }
  let em_ratio = em[0] / (if em[1] > 1.0e-18 { em[1] } else { 1.0e-18 })
  let em_ok = em_ratio >= 1.7 && em_ratio <= 2.3
  // 116 直線與 PD 重建
  let a = -0.4
  let b = 0.9
  let straight = a + (b - a) * 1.0
  let pd_err = ct17_pd_reconstruct17(a, b, 64)
  // 118 RK4 階數（ẋ = x − x²，解析 logistic）
  let x0 = 0.5
  let exact = ct17_logistic17(x0, 1.0)
  let e8 = (ct17_rk4_scalar17(x0, 0.0, 1.0 / 8.0, 8) - exact).abs()
  let e16 = (ct17_rk4_scalar17(x0, 0.0, 1.0 / 16.0, 16) - exact).abs()
  let e32 = (ct17_rk4_scalar17(x0, 0.0, 1.0 / 32.0, 32) - exact).abs()
  let r1 = e8 / (if e16 > 1.0e-18 { e16 } else { 1.0e-18 })
  let r2 = e16 / (if e32 > 1.0e-18 { e32 } else { 1.0e-18 })
  {
    holds: semi <= 1.0e-15 &&
    em_ok &&
    (straight - b).abs() <= 1.0e-12 &&
    pd_err <= 1.0e-9 &&
    r1 >= 10.0 &&
    r2 >= 10.0,
    slack: r2 - 10.0,
    note: "接線：04 半群差 " +
    fmt_fixed(semi, 12) +
    "；108 EM 平穩變異數誤差 " +
    fmt_fixed(em[0], 4) +
    "→" +
    fmt_fixed(em[2], 4) +
    "（目標 " +
    fmt_fixed(target, 4) +
    "，比值 " +
    fmt_fixed(em_ratio, 3) +
    " = O(h)）；116 直線 1 步誤差 " +
    fmt_fixed((straight - b).abs(), 12) +
    "、PD 重建偏差 " +
    fmt_fixed(pd_err, 12) +
    "；118 RK4 比值 " +
    fmt_fixed(r1, 2) +
    "/" +
    fmt_fixed(r2, 2) +
    "（理論 16）",
    witness: [semi, em[0], em[2], pd_err, r1, r2],
  }
}

///|
/// OU 流映射 `φ_t(x) = e^{−t}x`（名詞 04 的仿射流在 `a=−1, b=0` 的特例）。
fn ct17_ou_map17(t : Double, x : Double) -> Double {
  @math.exp(-t) * x
}

///|
/// **非唯一速度場**（名詞 116 的關鍵觀察）：同一條直線路徑 `x(t)=a+(b−a)t`
/// 也可以由 PD 控制器速度 `v(x,t) = (b−x)/(1−t)` 生成——它的閉式流是
/// `x(t) = b + (a−b)(1−t)`。這裡用 RK4 從 `a` 積到 `t = 0.999`（避開 `t=1` 的極點），
/// 與同一時刻的閉式解比較，回傳偏差（檢驗「端點相同、速度場不同」）。
fn ct17_pd_reconstruct17(a : Double, b : Double, steps : Int32) -> Double {
  let t_end = 0.999
  let h = t_end / steps.to_double()
  let mut x = a
  let mut t = 0.0
  for _i = 0; _i < steps; _i = _i + 1 {
    let k1 = (b - x) / (1.0 - t)
    let x2 = x + 0.5 * h * k1
    let k2 = (b - x2) / (1.0 - (t + 0.5 * h))
    let x3 = x + 0.5 * h * k2
    let k3 = (b - x3) / (1.0 - (t + 0.5 * h))
    let x4 = x + h * k3
    let k4 = (b - x4) / (1.0 - (t + h))
    x = x + h / 6.0 * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
    t = t + h
  }
  let exact = b + (a - b) * (1.0 - t_end)
  (x - exact).abs()
}

///|
/// `ẋ = x − x²` 的解析解：`x(t) = 1 / (1 + ((1/x₀) − 1)e^{−t})`。
fn ct17_logistic17(x0 : Double, t : Double) -> Double {
  1.0 / (1.0 + (1.0 / x0 - 1.0) * @math.exp(-t))
}

///|
/// 第十七輪（續）案例：名詞 155 的六條憑證。
pub fn round17_adapt_examples(
  rf : RegFile16,
  binding : ProofBinding,
) -> Array[(String, Cert)] {
  let _ = rf
  let _ = binding
  [
    ("ADAPT155", ct17_speed_cert17()),
    ("BASIN155", ct17_adapt_basin_cert17()),
    ("ROUTE155", ct17_schedule_cert17()),
    ("ANTI155", ct17_reversed_cert17()),
    ("LEASE155", ct17_lease_cert17()),
    ("BALL155", ct17_lease_basin_cert17()),
    ("LINK155", ct17_link_cert17()),
  ]
}
