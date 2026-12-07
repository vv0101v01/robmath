///|
/// 第十六輪（A）：權重空間動力學五名詞（138–142）
/// - 138 權重空間擴散—平流—反應方程：顯式 Euler + 迎風平流 + 中心擴散 + 線性反應，
///       定理：CFL=1 純平流精確平移、離散極大原理、純擴散高斯變異數增長 σ²(t)=σ₀²+2Dt
/// - 139 瓦瑟斯坦權重測度流：一維離散 W₂（分位耦合）、McCann 位移插值，
///       定理：W₂=0 ⟺ 同點、三角不等式、McCann 插值為定速測地線
/// - 140 時間卷積權重核與記憶濾波：因果捲積、指數記憶 IIR、半衰期，
///       定理：IIR ≡ 指數核捲積（截尾界）、核質量守恆、線性捲積 = 零填充循環捲積（復用 circular_conv10）
/// - 141 動力層與演化膠合：仿射演化層之膠合（合成）、精確仿射流 φ_t（04 之連續流），
///       定理：膠合結合律（cocycle）、時間分割么半群、接縫連續性（與 RK4 軌跡一致）
/// - 142 鞅與因果最佳傳輸計畫：離散耦合矩陣之鞅缺陷、凸序（Strassen）、因果（序貫）計畫合成，
///       定理：鞅缺陷=0 ⟺ E[Y|X]=X、Jensen 沿鞅傳輸、離散 Strassen 等價

///|
/// 16 輔助：兩數取大（不依賴 core 方法面）。
fn max16(a : Double, b : Double) -> Double {
  if a > b {
    a
  } else {
    b
  }
}

///|
/// 16 輔助：兩數取小。
fn min16(a : Double, b : Double) -> Double {
  if a < b {
    a
  } else {
    b
  }
}

// ============================================================
// 138 權重空間擴散—平流—反應方程
// ============================================================

///|
/// 138 計算機定義：權重向量場一步顯式 Euler（週期邊界）。
/// ∂w/∂t = D·∂²w/∂x² − v·∂w/∂x + ρ·w；
/// 擴散用二階中心差分，平流用迎風差分（v≥0 後向、v<0 前向），反應為線性 ρw。
pub fn dar_step16(
  w : Array[Double],
  d : Double,
  v : Double,
  rho : Double,
  dt : Double,
  dx : Double,
) -> Result[Array[Double], String] {
  let n = w.length()
  if n < 3 {
    return Err("dar_step16: 長度至少 3")
  }
  if dx <= 0.0 {
    return Err("dar_step16: dx 必須為正")
  }
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let im1 = if i == 0 { n - 1 } else { i - 1 }
    let ip1 = if i == n - 1 { 0 } else { i + 1 }
    let diff = d * (w[ip1] - 2.0 * w[i] + w[im1]) / (dx * dx)
    let adv = if v >= 0.0 {
      v * (w[i] - w[im1]) / dx
    } else {
      v * (w[ip1] - w[i]) / dx
    }
    out[i] = w[i] + dt * (diff - adv + rho * w[i])
  }
  Ok(out)
}

///|
/// 138 演算法：迭代 n_steps 步 DAR 演化（權重場時間積分）。
pub fn dar_solve16(
  w0 : Array[Double],
  d : Double,
  v : Double,
  rho : Double,
  dt : Double,
  dx : Double,
  n_steps : Int32,
) -> Result[Array[Double], String] {
  let mut w = w0.copy()
  for _k = 0; _k < n_steps; _k = _k + 1 {
    w = dar_step16(w, d, v, rho, dt, dx).unwrap()
  }
  Ok(w)
}

///|
/// 138 輔助：權重場總質量 ∫w dx（週期網格矩形和）。
pub fn dar_mass16(w : Array[Double], dx : Double) -> Double {
  let mut s = 0.0
  for i = 0; i < w.length(); i = i + 1 {
    s = s + w[i]
  }
  s * dx
}

///|
/// 138 證書 A（138.1）：CFL=1 純平流（D=0, ρ=0, v·dt=dx）為**精確整格平移**。
/// w=[1,2,3,4]，一步後=[4,1,2,3]（週期），四步回到原點；迎風格式在 CFL=1 時零誤差。
pub fn dar_shift_cert16() -> Cert {
  let w : Array[Double] = [1.0, 2.0, 3.0, 4.0]
  let w1 = dar_step16(w, 0.0, 1.0, 0.0, 1.0, 1.0).unwrap()
  let expect1 : Array[Double] = [4.0, 1.0, 2.0, 3.0]
  let mut err1 = 0.0
  for i = 0; i < 4; i = i + 1 {
    err1 = max16(err1, (w1[i] - expect1[i]).abs())
  }
  let w4 = dar_solve16(w, 0.0, 1.0, 0.0, 1.0, 1.0, 4).unwrap()
  let mut err4 = 0.0
  for i = 0; i < 4; i = i + 1 {
    err4 = max16(err4, (w4[i] - w[i]).abs())
  }
  {
    holds: err1 <= 1.0e-12 && err4 <= 1.0e-12,
    slack: -max16(err1, err4),
    note: "138.1 CFL=1 純平流精確平移：一步誤差 " +
    fmt_fixed(err1, 3) +
    "；四步回原誤差 " +
    fmt_fixed(err4, 3),
    witness: [err1, err4],
  }
}

///|
/// 138 證書 B（138.2）：離散極大原理——純擴散+衰減反應（D>0, ρ≤0, v=0）
/// 在穩定步長下 max(w) 不增、min(w) 不減（非負資料保持非負）。
pub fn dar_max_principle_cert16() -> Cert {
  let w0 : Array[Double] = [0.2, 1.0, 3.0, 2.5, 0.7, 0.1, 1.8, 0.4]
  let n = w0.length()
  let mut max0 = 0.0
  let mut min0 = 1.0e18
  for i = 0; i < n; i = i + 1 {
    max0 = max16(w0[i], max0)
    min0 = min16(w0[i], min0)
  }
  let w = dar_solve16(w0, 0.5, 0.0, -0.3, 0.1, 1.0, 50).unwrap()
  let mut max1 = 0.0
  let mut min1 = 1.0e18
  for i = 0; i < n; i = i + 1 {
    max1 = max16(w[i], max1)
    min1 = min16(w[i], min1)
  }
  {
    holds: max1 <= max0 + 1.0e-12 && min1 >= min0 - 1.0e-12 && min1 >= -1.0e-12,
    slack: max0 - max1 + (min1 - min0),
    note: "138.2 極大原理：max " +
    fmt_fixed(max0, 3) +
    "→" +
    fmt_fixed(max1, 3) +
    "；min " +
    fmt_fixed(min0, 3) +
    "→" +
    fmt_fixed(min1, 3),
    witness: [max0, max1, min0, min1],
  }
}

///|
/// 138 證書 C（138.3）：純擴散高斯變異數增長 σ²(t)=σ₀²+2Dt（離散化誤差 ≤ 5%）。
/// n=256、dx=1、σ₀=2、D=0.5、T=1（500 步 dt=0.002，穩定）；σ² 理論值 5。
pub fn dar_gaussian_cert16() -> Cert {
  let n = 256
  let dx = 1.0
  let sigma0 = 2.0
  let d = 0.5
  let dt = 0.002
  let steps = 500
  let w0 = Array::make(n, 0.0)
  let center = 128.0
  for i = 0; i < n; i = i + 1 {
    let x = i.to_double() - center
    w0[i] = @math.exp(-(x * x) / (2.0 * sigma0 * sigma0))
  }
  let w = dar_solve16(w0, d, 0.0, 0.0, dt, dx, steps).unwrap()
  // 離散變異數（正規化權重當機率質量）
  let mut m = dar_mass16(w, dx)
  if m <= 0.0 {
    m = 1.0
  }
  let mut mean = 0.0
  for i = 0; i < n; i = i + 1 {
    mean = mean + (i.to_double() - center) * w[i] * dx / m
  }
  let mut vari = 0.0
  for i = 0; i < n; i = i + 1 {
    let x = i.to_double() - center - mean
    vari = vari + x * x * w[i] * dx / m
  }
  let target = sigma0 * sigma0 + 2.0 * d * dt * steps.to_double()
  {
    holds: (vari - target).abs() <= 0.05 * target,
    slack: 0.05 * target - (vari - target).abs(),
    note: "138.3 純擴散高斯變異數：σ²(1)=" +
    fmt_fixed(vari, 4) +
    " vs 理論 " +
    fmt_fixed(target, 4) +
    "（σ₀²+2Dt）",
    witness: [vari, target],
  }
}

// ============================================================
// 139 瓦瑟斯坦權重測度流
// ============================================================

///|
/// 139 計算機定義：一維離散測度 W₂²（等權、等點數、已排序——分位耦合即最優）。
/// W₂²(μ,ν) = (1/n)·Σᵢ (xᵢ − yᵢ)²（1D 下分位耦合給出最優傳輸）。
pub fn w2_sq_1d16(
  xs : Array[Double],
  ys : Array[Double],
) -> Result[Double, String] {
  if xs.length() != ys.length() || xs.length() == 0 {
    return Err("w2_sq_1d16: 需等長非空樣本")
  }
  // 分位耦合：雙方各自排序（sorted_copy 複本，不動輸入）後逐點配對
  let sx = sorted_copy(xs)
  let sy = sorted_copy(ys)
  let mut s = 0.0
  for i = 0; i < sx.length(); i = i + 1 {
    let d = sx[i] - sy[i]
    s = s + d * d
  }
  Ok(s / sx.length().to_double())
}

///|
/// 139 計算機定義：McCann 位移插值 μ_t = (1−t)·x ⊕ t·y（分位線性軌跡）。
pub fn mccann16(
  xs : Array[Double],
  ys : Array[Double],
  t : Double,
) -> Result[Array[Double], String] {
  if xs.length() != ys.length() {
    return Err("mccann16: 需等長")
  }
  let out = Array::make(xs.length(), 0.0)
  for i = 0; i < xs.length(); i = i + 1 {
    out[i] = (1.0 - t) * xs[i] + t * ys[i]
  }
  Ok(out)
}

///|
/// 139 證書 A（139.1）：W₂=0 ⟺ 同點集；非同點為正。
pub fn w2_identity_cert16() -> Cert {
  let x : Array[Double] = [-1.0, 0.5, 2.0, 3.5]
  let y : Array[Double] = [-0.5, 0.5, 2.5, 3.0]
  let dxx = w2_sq_1d16(x, x).unwrap()
  let dxy = w2_sq_1d16(x, y).unwrap()
  {
    holds: dxx.abs() <= 1.0e-15 && dxy > 0.0,
    slack: dxy,
    note: "139.1 W₂²(x,x)=" +
    fmt_fixed(dxx, 3) +
    "；W₂²(x,y)=" +
    fmt_fixed(dxy, 3) +
    " > 0",
    witness: [dxx, dxy],
  }
}

///|
/// 139 證書 B（139.2）：三角不等式 W₂(a,c) ≤ W₂(a,b)+W₂(b,c)（1D 分位耦合）。
pub fn w2_triangle_cert16() -> Cert {
  let a : Array[Double] = [0.0, 1.0, 4.0, 9.0]
  let b : Array[Double] = [0.5, 1.5, 3.0, 7.0]
  let c : Array[Double] = [1.0, 2.0, 5.0, 6.0]
  let ac = w2_sq_1d16(a, c).unwrap().sqrt()
  let ab = w2_sq_1d16(a, b).unwrap().sqrt()
  let bc = w2_sq_1d16(b, c).unwrap().sqrt()
  {
    holds: ac <= ab + bc + 1.0e-12,
    slack: ab + bc - ac,
    note: "139.2 三角不等式：W₂(a,c)=" +
    fmt_fixed(ac, 4) +
    " ≤ W₂(a,b)+W₂(b,c)=" +
    fmt_fixed(ab + bc, 4),
    witness: [ac, ab, bc],
  }
}

///|
/// 139 證書 C（139.3）：McCann 插值為定速測地線——W₂(μ_s, μ_t)=|t−s|·W₂(μ₀,μ₁)。
pub fn mccann_metric_cert16() -> Cert {
  let x : Array[Double] = [-2.0, 0.0, 1.0, 5.0]
  let y : Array[Double] = [-1.0, 2.0, 3.0, 6.0]
  let w01 = w2_sq_1d16(x, y).unwrap().sqrt()
  let ms = mccann16(x, y, 0.25).unwrap()
  let mt = mccann16(x, y, 0.75).unwrap()
  let wst = w2_sq_1d16(ms, mt).unwrap().sqrt()
  let expect = 0.5 * w01
  {
    holds: (wst - expect).abs() <= 1.0e-12 && w01 > 0.0,
    slack: 1.0e-12 - (wst - expect).abs(),
    note: "139.3 定速測地線：W₂(μ_{.25},μ_{.75})=" +
    fmt_fixed(wst, 4) +
    " = 0.5·W₂(μ₀,μ₁)=" +
    fmt_fixed(expect, 4),
    witness: [wst, expect, w01],
  }
}

// ============================================================
// 140 時間卷積權重核與記憶濾波
// ============================================================

///|
/// 140 計算機定義：因果離散捲積（記憶核濾波）(k∗w)_t = Σ_{j≤min(t,|k|−1)} k_j·w_{t−j}。
pub fn conv_causal16(
  w : Array[Double],
  k : Array[Double],
) -> Result[Array[Double], String] {
  if w.length() == 0 || k.length() == 0 {
    return Err("conv_causal16: 非空輸入")
  }
  let n = w.length()
  let m = k.length()
  let out = Array::make(n, 0.0)
  for t = 0; t < n; t = t + 1 {
    let mut s = 0.0
    let jmax = if t < m - 1 { t } else { m - 1 }
    for j = 0; j <= jmax; j = j + 1 {
      s = s + k[j] * w[t - j]
    }
    out[t] = s
  }
  Ok(out)
}

///|
/// 140 計算機定義：指數記憶 IIR 遞歸 m_t = α·m_{t−1} + (1−α)·w_t（m₋₁=0）。
pub fn exp_memory16(
  w : Array[Double],
  alpha : Double,
) -> Result[Array[Double], String] {
  if alpha <= 0.0 || alpha >= 1.0 {
    return Err("exp_memory16: α ∈ (0,1)")
  }
  let out = Array::make(w.length(), 0.0)
  let mut m = 0.0
  for t = 0; t < w.length(); t = t + 1 {
    m = alpha * m + (1.0 - alpha) * w[t]
    out[t] = m
  }
  Ok(out)
}

///|
/// 140 計算機定義：指數核半衰期（記憶時間尺度）t½ = ln(1/2)/ln(α)。
pub fn memory_half_life16(alpha : Double) -> Result[Double, String] {
  if alpha <= 0.0 || alpha >= 1.0 {
    return Err("memory_half_life16: α ∈ (0,1)")
  }
  Ok(@math.ln(0.5) / @math.ln(alpha))
}

///|
/// 140 證書 A（140.1+140.2）：IIR 遞歸 ≡ 指數核捲積 k_j=(1−α)α^j（α=0.5、核長 40、截尾 α⁴⁰<1e-12）；
/// 核質量守恆 Σk = 1−α⁴⁰；半衰期 t½ = ln(1/2)/ln(α)。
pub fn conv_iir_equiv_cert16() -> Cert {
  let alpha = 0.5
  let w : Array[Double] = [1.0, -2.0, 3.0, 0.5, -1.5, 2.0, 0.0, 1.0]
  let iir = exp_memory16(w, alpha).unwrap()
  let klen = 40
  let k = Array::make(klen, 0.0)
  for j = 0; j < klen; j = j + 1 {
    k[j] = (1.0 - alpha) * @math.pow(alpha, j.to_double())
  }
  let conv = conv_causal16(w, k).unwrap()
  let mut err = 0.0
  for i = 0; i < w.length(); i = i + 1 {
    err = max16(err, (iir[i] - conv[i]).abs())
  }
  // 核質量：截尾和 = 1 − α^{klen}（質量守恆定理的可計算形式）
  let mut mass = 0.0
  for j = 0; j < klen; j = j + 1 {
    mass = mass + k[j]
  }
  let mass_err = (mass - (1.0 - @math.pow(alpha, klen.to_double()))).abs()
  let hl = memory_half_life16(alpha).unwrap()
  {
    holds: err <= 1.0e-12 && mass_err <= 1.0e-12 && (hl - 1.0).abs() <= 1.0e-12,
    slack: -err,
    note: "140.1 IIR≡指數核捲積：誤差 " +
    fmt_fixed(err, 3) +
    "；核質量 " +
    fmt_fixed(mass, 3) +
    " = 1−α⁴⁰（守恆 140.2）；半衰期 " +
    fmt_fixed(hl, 3),
    witness: [err, mass, hl],
  }
}

///|
/// 140 證書 B（140.3）：線性捲積 = 零填充循環捲積——與既有 `circular_conv10`（114 譜算子）逐點一致。
/// 兩序列零填充至 n+|k|−1 後循環捲積，前 n 點與因果捲積相等。
pub fn conv_circular_reuse_cert16() -> Cert {
  let w : Array[Double] = [1.0, 2.0, -1.0, 0.5, 3.0]
  let k : Array[Double] = [0.25, 0.5, 0.25]
  let causal = conv_causal16(w, k).unwrap()
  let n = w.length()
  let m = k.length()
  let nn = n + m - 1
  let wp = Array::make(nn, 0.0)
  let kp = Array::make(nn, 0.0)
  for i = 0; i < n; i = i + 1 {
    wp[i] = w[i]
  }
  for j = 0; j < m; j = j + 1 {
    kp[j] = k[j]
  }
  let circ = circular_conv10(wp, kp).unwrap()
  let mut err = 0.0
  for i = 0; i < n; i = i + 1 {
    err = max16(err, (causal[i] - circ[i]).abs())
  }
  {
    holds: err <= 1.0e-12,
    slack: -err,
    note: "140.3 線性捲積 = 零填充循環捲積（復用 circular_conv10）：逐點誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

// ============================================================
// 141 動力層與演化膠合
// ============================================================

///|
/// 141 計算機定義：仿射演化層（時間-1 映射）φ(x)=a·x+b 的膠合=映射合成。
/// glue(p, q) = p∘q：(a₁a₂, a₁b₂+b₁)。
pub fn glue_affine16(
  p : (Double, Double),
  q : (Double, Double),
) -> (Double, Double) {
  let (a1, b1) = p
  let (a2, b2) = q
  (a1 * a2, a1 * b2 + b1)
}

///|
/// 141 計算機定義：仿射層作用。
pub fn glue_apply16(p : (Double, Double), x : Double) -> Double {
  let (a, b) = p
  a * x + b
}

///|
/// 141 計算機定義：連續流 ẋ=λx+c 之精確演化 φ_t（04 連續流演化之仿射精確解）。
/// λ≠0：a=e^{λt}, b=(c/λ)(e^{λt}−1)；λ=0：a=1, b=c·t。
pub fn affine_flow16(lam : Double, c : Double, t : Double) -> (Double, Double) {
  if lam.abs() <= 1.0e-15 {
    (1.0, c * t)
  } else {
    let e = @math.exp(lam * t)
    (e, c / lam * (e - 1.0))
  }
}

///|
/// 141 證書 A（141.1）：膠合結合律（cocycle 條件）(p∘q)∘r = p∘(q∘r)，誤差 0。
pub fn glue_assoc_cert16() -> Cert {
  let p : (Double, Double) = (1.2, -0.5)
  let q : (Double, Double) = (0.8, 2.0)
  let r : (Double, Double) = (-0.3, 1.1)
  let lhs = glue_affine16(glue_affine16(p, q), r)
  let rhs = glue_affine16(p, glue_affine16(q, r))
  let (la, lb) = lhs
  let (ra, rb) = rhs
  let err = max16((la - ra).abs(), (lb - rb).abs())
  {
    holds: err <= 1.0e-15,
    slack: -err,
    note: "141.1 膠合結合律（cocycle）：誤差 " + fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 141 證書 B（141.2）：時間分割么半群——φ_t 膠合 φ_s = φ_{t+s}（04 H1 的膠合形式，err=0）。
pub fn glue_semigroup_cert16() -> Cert {
  let lam = -0.7
  let c = 1.3
  let t = 0.6
  let s = 0.4
  let glued = glue_affine16(affine_flow16(lam, c, t), affine_flow16(lam, c, s))
  let direct = affine_flow16(lam, c, t + s)
  let (ga, gb) = glued
  let (da, db) = direct
  let err = max16((ga - da).abs(), (gb - db).abs())
  {
    holds: err <= 1.0e-12,
    slack: -err,
    note: "141.2 么半群膠合：φ_{0.6}∘φ_{0.4} vs φ_{1.0} 誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 141 證書 C（141.3）：接縫連續性——膠合後逐步作用 = RK4 連續軌跡端點（與 `flow_trajectory10` 一致）。
/// ẋ=−0.7x+1.3 於 [0,1] 十六步 RK4 vs φ₁ 精確解；另驗證兩段膠合（兩個 0.5）同值。
pub fn glue_seam_cert16() -> Cert {
  let lam = -0.7
  let c = 1.3
  let x0 : Array[Double] = [2.0]
  let v = fn(x : Array[Double], _t : Double) { [lam * x[0] + c] }
  let traj = flow_trajectory10(v, x0, 1.0, 16)
  let xf = traj[traj.length() - 1][0]
  let exact = glue_apply16(affine_flow16(lam, c, 1.0), x0[0])
  let half = affine_flow16(lam, c, 0.5)
  let glued = glue_apply16(glue_affine16(half, half), x0[0])
  let err_rk4 = (xf - exact).abs()
  let err_glue = (glued - exact).abs()
  {
    holds: err_rk4 <= 1.0e-8 && err_glue <= 1.0e-12,
    slack: -(err_rk4 + err_glue),
    note: "141.3 接縫連續：RK4 軌跡端點誤差 " +
    fmt_fixed(err_rk4, 3) +
    "；兩段膠合誤差 " +
    fmt_fixed(err_glue, 3),
    witness: [err_rk4, err_glue, xf, exact],
  }
}

// ============================================================
// 142 鞅與因果最佳傳輸計畫
// ============================================================

///|
/// 142 計算機定義：離散耦合 π（|X|×|Y|）之**鞅缺陷** max_i |E[Y|X=xᵢ] − xᵢ|。
/// π 之行和 = μᵢ > 0；E[Y|xᵢ] = Σⱼ πᵢⱼ yⱼ / μᵢ。
pub fn martingale_defect16(
  pi : Array[Array[Double]],
  xs : Array[Double],
  ys : Array[Double],
) -> Result[Double, String] {
  if pi.length() != xs.length() {
    return Err("martingale_defect16: 行數須 = |X|")
  }
  let mut defect = 0.0
  for i = 0; i < pi.length(); i = i + 1 {
    if pi[i].length() != ys.length() {
      return Err("martingale_defect16: 列數須 = |Y|")
    }
    let mut mu = 0.0
    let mut ey = 0.0
    for j = 0; j < ys.length(); j = j + 1 {
      if pi[i][j] < -1.0e-15 {
        return Err("martingale_defect16: 耦合質量須非負")
      }
      mu = mu + pi[i][j]
      ey = ey + pi[i][j] * ys[j]
    }
    if mu <= 0.0 {
      return Err("martingale_defect16: 行質量須為正")
    }
    defect = max16(defect, (ey / mu - xs[i]).abs())
  }
  Ok(defect)
}

///|
/// 142 計算機定義：離散凸序（Strassen 條件的可計算形式）——
/// μ ≤cx ν ⟺ E[X]=E[Y] 且 ∀t: E[(X−t)₊] ≤ E[(Y−t)₊]（t 取網格）。
pub fn convex_order16(
  xs : Array[Double],
  ys : Array[Double],
  t_grid : Array[Double],
) -> Result[Bool, String] {
  if xs.length() == 0 || ys.length() == 0 {
    return Err("convex_order16: 非空樣本")
  }
  let mut ex = 0.0
  for i = 0; i < xs.length(); i = i + 1 {
    ex = ex + xs[i]
  }
  ex = ex / xs.length().to_double()
  let mut ey = 0.0
  for j = 0; j < ys.length(); j = j + 1 {
    ey = ey + ys[j]
  }
  ey = ey / ys.length().to_double()
  if (ex - ey).abs() > 1.0e-12 {
    return Ok(false)
  }
  for t in t_grid {
    let mut px = 0.0
    for i = 0; i < xs.length(); i = i + 1 {
      px = px + max16(xs[i] - t, 0.0)
    }
    px = px / xs.length().to_double()
    let mut py = 0.0
    for j = 0; j < ys.length(); j = j + 1 {
      py = py + max16(ys[j] - t, 0.0)
    }
    py = py / ys.length().to_double()
    if px > py + 1.0e-12 {
      return Ok(false)
    }
  }
  Ok(true)
}

///|
/// 142 計算機定義：兩階段因果（序貫）計畫合成——π¹(X→M) 與 π²(M→Y) 复合為 π(X→Y)。
/// π_composed[i][j] = Σₘ π¹[i][m]·π²[m][j]（π² 行為條件機率）。
pub fn causal_compose16(
  pi1 : Array[Array[Double]],
  pi2 : Array[Array[Double]],
) -> Result[Array[Array[Double]], String] {
  if pi1.length() == 0 || pi2.length() == 0 {
    return Err("causal_compose16: 非空計畫")
  }
  let n_m = pi2.length()
  let n_y = pi2[0].length()
  for m = 0; m < n_m; m = m + 1 {
    if pi2[m].length() != n_y {
      return Err("causal_compose16: π² 須為矩形")
    }
    // π² 的行須為條件機率（行和=1）
    let mut s = 0.0
    for j = 0; j < n_y; j = j + 1 {
      s = s + pi2[m][j]
    }
    if (s - 1.0).abs() > 1.0e-12 {
      return Err("causal_compose16: π² 行和須為 1（條件機率）")
    }
  }
  let out : Array[Array[Double]] = Array::make(pi1.length(), [])
  for i = 0; i < pi1.length(); i = i + 1 {
    if pi1[i].length() != n_m {
      return Err("causal_compose16: π¹ 列數須 = |M|")
    }
    let row = Array::make(n_y, 0.0)
    for j = 0; j < n_y; j = j + 1 {
      let mut s = 0.0
      for m = 0; m < n_m; m = m + 1 {
        s = s + pi1[i][m] * pi2[m][j]
      }
      row[j] = s
    }
    out[i] = row
  }
  Ok(out)
}

///|
/// 142 證書 A（142.1+142.2）：鞅缺陷=0 ⟺ E[Y|X]=X；Jensen 沿鞅傳輸：
/// 凸函數 φ(z)=z² 的條件間隙 ≥ 0（非平凡時 >0），仿射 φ(z)=z 間隙=0。
/// 經典拆分耦合：X∈{0,2}，Y∈{−1,1,3}，π=[¼,¼,0; 0,¼,¼]。
pub fn martingale_jensen_cert16() -> Cert {
  let xs : Array[Double] = [0.0, 2.0]
  let ys : Array[Double] = [-1.0, 1.0, 3.0]
  let pi : Array[Array[Double]] = [[0.25, 0.25, 0.0], [0.0, 0.25, 0.25]]
  let defect = martingale_defect16(pi, xs, ys).unwrap()
  // Jensen：E[Y²|x] − (E[Y|x])²（條件方差=凸間隙）
  let mut gap_affine = 0.0
  let mut gap_quad = 0.0
  for i = 0; i < 2; i = i + 1 {
    let mut mu = 0.0
    let mut ey = 0.0
    let mut ey2 = 0.0
    for j = 0; j < 3; j = j + 1 {
      mu = mu + pi[i][j]
      ey = ey + pi[i][j] * ys[j]
      ey2 = ey2 + pi[i][j] * ys[j] * ys[j]
    }
    let cond = ey / mu
    gap_affine = max16(gap_affine, (ey - mu * cond).abs())
    gap_quad = max16(gap_quad, ey2 / mu - cond * cond)
  }
  {
    holds: defect <= 1.0e-12 && gap_affine <= 1.0e-12 && gap_quad > 0.5,
    slack: gap_quad - defect,
    note: "142.1 鞅缺陷 " +
    fmt_fixed(defect, 3) +
    "（E[Y|X]=X）；142.2 Jensen：仿射間隙 " +
    fmt_fixed(gap_affine, 3) +
    "、凸（z²）間隙 " +
    fmt_fixed(gap_quad, 3) +
    " > 0",
    witness: [defect, gap_affine, gap_quad],
  }
}

///|
/// 142 證書 B（142.3）：離散 Strassen——上述 (X,Y) 滿足凸序 X ≤cx Y（(z−t)₊ 網格全過）；
/// 反向交換則失敗（負控制見證）。
pub fn strassen_discrete_cert16() -> Cert {
  let xs : Array[Double] = [0.0, 0.0, 2.0, 2.0]
  let ys : Array[Double] = [-1.0, 1.0, 1.0, 3.0]
  let grid : Array[Double] = [-1.5, -0.5, 0.5, 1.0, 1.5, 2.5, 3.5]
  let fwd = convex_order16(xs, ys, grid).unwrap()
  let bwd = convex_order16(ys, xs, grid).unwrap()
  {
    holds: fwd && !bwd,
    slack: if fwd && !bwd {
      1.0
    } else {
      -1.0
    },
    note: "142.3 Strassen 離散版：X ≤cx Y = " +
    fbool16(fwd) +
    "；反向（負控制）= " +
    fbool16(bwd),
    witness: [if fwd { 1.0 } else { 0.0 }, if bwd { 1.0 } else { 0.0 }],
  }
}

///|
/// 142 證書 C（142.4）：因果計畫合成——兩階段序貫 π¹·π² 等於直接計畫 π，且合成後鞅缺陷=0。
pub fn causal_plan_cert16() -> Cert {
  // X∈{0,2} → M∈{0,2}：π¹=對角（X=M，質量 ½）；
  // M=0→Y∈{−1,1}(½,½)，M=2→Y∈{1,3}(½,½)；合成=經典拆分鞅耦合 π
  let pi1 : Array[Array[Double]] = [[0.5, 0.0], [0.0, 0.5]]
  let pi2 : Array[Array[Double]] = [[0.5, 0.5, 0.0], [0.0, 0.5, 0.5]]
  let composed = causal_compose16(pi1, pi2).unwrap()
  let direct : Array[Array[Double]] = [[0.25, 0.25, 0.0], [0.0, 0.25, 0.25]]
  let mut err = 0.0
  for i = 0; i < 2; i = i + 1 {
    for j = 0; j < 3; j = j + 1 {
      err = max16(err, (composed[i][j] - direct[i][j]).abs())
    }
  }
  let xs : Array[Double] = [0.0, 2.0]
  let ys : Array[Double] = [-1.0, 1.0, 3.0]
  let defect = martingale_defect16(composed, xs, ys).unwrap()
  {
    holds: err <= 1.0e-12 && defect <= 1.0e-12,
    slack: -(err + defect),
    note: "142.4 因果合成 π¹∘π² = π 直接計畫：誤差 " +
    fmt_fixed(err, 3) +
    "；合成後鞅缺陷 " +
    fmt_fixed(defect, 3),
    witness: [err, defect],
  }
}

///|
/// 142 輔助：Bool 的報告字串。
fn fbool16(b : Bool) -> String {
  if b {
    "true"
  } else {
    "false"
  }
}
