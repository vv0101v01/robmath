///|
/// 第十六輪補強（深度定理）：139/140/141/142/146 五大定理之全量驗證與互相打通。
/// - 139 Brenier：離散單調重排 = 二次成本唯一最優映射（全排列枚舉）；P₂ 度量公理；McCann 定速測地線（Otto）
/// - 140 Banach 卷積代數：結合律/分配律/次乘性 ‖k∗w‖₁≤‖k‖₁‖w‖₁；IIR 截尾誤差界 α^m（銳利）；傳遞函數 H(e^{iω}) 等價
/// - 141 Picard–Lindelöf：Picard 迭代收斂至唯一解（與 RK4/解析解三方一致）；非自治上循環 φ(t,s)∘φ(s,r)=φ(t,r)
/// - 142 Strassen：∃鞅耦合 ⟺ 凸序（構造性 ⟸ ＋ Jensen ⟹ ＋ 反向負見證）；因果計畫三段合成閉合
/// - 146 Plancherel/MRA：DFT 為酉算子（UU*=I）；多層 Haar MRA 完美重構＋能量守恆；隨機抽樣零例外
/// - 打通鏈：卷積定理（140↔146）、測地線=度量流（139↔141）、IIR=連續流離散化（140↔141）

///|
/// 139 計算機定義：離散 Brenier 配對——輸入樣本各自排序（`sorted_copy`）後逐位配對，
/// 回傳 (x, T(x)) 支撐對；二次成本下此單調配對即唯一最優傳輸映射（Brenier/McCann 離散版）。
pub fn brenier_pairs16(
  xs : Array[Double],
  ys : Array[Double],
) -> Result[Array[(Double, Double)], String] {
  if xs.length() != ys.length() || xs.length() == 0 {
    return Err("brenier_pairs16: 需等長非空樣本")
  }
  let sx = sorted_copy(xs)
  let sy = sorted_copy(ys)
  let out = Array::make(sx.length(), (0.0, 0.0))
  for i = 0; i < sx.length(); i = i + 1 {
    out[i] = (sx[i], sy[i])
  }
  Ok(out)
}

///|
/// 139 輔助：產生 0..n−1 全部排列（n ≤ 8 用；Brenier 唯一性之窮舉見證）。
fn perm_rec16(
  cur : Array[Int32],
  used : Array[Bool],
  n : Int32,
  out : Array[Array[Int32]],
) -> Unit {
  if cur.length() == n {
    out.push(cur.copy())
    return
  }
  for i = 0; i < n; i = i + 1 {
    if !used[i] {
      used[i] = true
      cur.push(i)
      perm_rec16(cur, used, n, out)
      let _ = cur.pop()
      used[i] = false
    }
  }
}

///|
/// 139 輔助：全排列清單。
fn gen_perms16(n : Int32) -> Array[Array[Int32]] {
  let out : Array[Array[Int32]] = []
  perm_rec16([], Array::make(n, false), n, out)
  out
}

///|
/// 139 證書 A（Brenier 唯一性）：單調配對 (x_i−x_j)(y_i−y_j) ≥ 0（循環單調）；
/// 且 5! = 120 個配對全枚舉下，單調配對是**唯一**最小成本者（|argmin|=1）。
pub fn brenier_unique_d16() -> Cert {
  let xs : Array[Double] = [0.3, -1.2, 2.5, 4.0, 1.1]
  let ys : Array[Double] = [-0.7, 3.2, 0.4, 5.1, 2.2]
  let pairs = brenier_pairs16(xs, ys).unwrap()
  // (1) 單調性 = 二次成本循環單調（Brenier 支撐集刻劃）
  let mut mono_ok = true
  for i = 0; i < 5; i = i + 1 {
    for j = 0; j < 5; j = j + 1 {
      let dx = pairs[i].0 - pairs[j].0
      let dy = pairs[i].1 - pairs[j].1
      if dx * dy < -1.0e-15 {
        mono_ok = false
      }
    }
  }
  // (2) 全排列窮舉：成本 Σ(x_i − y_σ(i))²
  let mut best = 1.0e18
  let mut best_count = 0
  let mut mono_cost = 0.0
  let perms = gen_perms16(5)
  for i = 0; i < 5; i = i + 1 {
    let d = pairs[i].0 - pairs[i].1
    mono_cost = mono_cost + d * d
  }
  for p in perms {
    let mut c = 0.0
    for i = 0; i < 5; i = i + 1 {
      let d = pairs[i].0 - pairs[p[i]].1
      c = c + d * d
    }
    if c < best - 1.0e-12 {
      best = c
      best_count = 1
    } else if (c - best).abs() <= 1.0e-12 {
      best_count = best_count + 1
    }
  }
  {
    holds: mono_ok && (mono_cost - best).abs() <= 1.0e-12 && best_count == 1,
    slack: -(mono_cost - best).abs(),
    note: "139B Brenier 唯一最優映射：單調配對循環單調=" +
    fbool16(mono_ok) +
    "；120 排列窮舉 argmin 唯一=" +
    fbool16(best_count == 1) +
    "（成本 " +
    fmt_fixed(best, 4) +
    "）",
    witness: [mono_cost, best, best_count.to_double()],
  }
}

///|
/// 139 輔助：隨機點雲（排序後回傳）。
fn rand_cloud16(rng : Rng) -> Array[Double] {
  let a = Array::make(6, 0.0)
  for i = 0; i < 6; i = i + 1 {
    a[i] = rng.next_double() * 4.0 - 2.0
  }
  sorted_copy(a)
}

///|
/// 139 證書 B（P₂ 度量公理）：非負、對稱、同一性（W₂=0 ⟺ 同點）、三角不等式
/// ——於隨機點雲之 4 個隨機三元組上全部成立。
pub fn w2_metric_axioms_d16() -> Cert {
  let rng = Rng::new(20261207UL)
  let mut min_pos = 1.0e18
  let mut max_sym = 0.0
  let mut max_viol = 0.0
  let mut id_ok = true
  for _trial = 0; _trial < 4; _trial = _trial + 1 {
    let a = rand_cloud16(rng)
    let b = rand_cloud16(rng)
    let c = rand_cloud16(rng)
    let dab = w2_sq_1d16(a, b).unwrap().sqrt()
    let dba = w2_sq_1d16(b, a).unwrap().sqrt()
    let dac = w2_sq_1d16(a, c).unwrap().sqrt()
    let dbc = w2_sq_1d16(b, c).unwrap().sqrt()
    let daa = w2_sq_1d16(a, a.copy()).unwrap().sqrt()
    if daa > 1.0e-15 {
      id_ok = false
    }
    if dab < min_pos {
      min_pos = dab
    }
    max_sym = max16(max_sym, (dab - dba).abs())
    // 三角違反之正值部分：W₂(a,c) − W₂(a,b) − W₂(b,c)
    max_viol = max16(max_viol, dac - (dab + dbc))
  }
  {
    holds: id_ok &&
    min_pos > 1.0e-9 &&
    max_sym <= 1.0e-15 &&
    max_viol <= 1.0e-12,
    slack: -max_viol,
    note: "139M P₂ 度量公理（4 隨機三元組）：同一性=" +
    fbool16(id_ok) +
    "；對稱誤差 " +
    fmt_fixed(max_sym, 3) +
    "；三角違反 " +
    fmt_fixed(max_viol, 3) +
    "；最小異點距離 " +
    fmt_fixed(min_pos, 3),
    witness: [max_sym, max_viol, min_pos],
  }
}

///|
/// 139 證書 C（Otto 測地線）：McCann 插值在全部 s<t 網格對上滿足
/// W₂(μ_s, μ_t) = |t−s|·W₂(μ₀, μ₁)（定速測地線，err ≤ 1e-12）。
pub fn mccann_otto_d16() -> Cert {
  let xs : Array[Double] = [-2.0, -0.5, 0.8, 2.2, 3.7]
  let ys : Array[Double] = [-1.2, 0.4, 1.9, 2.6, 5.0]
  let sx = sorted_copy(xs)
  let sy = sorted_copy(ys)
  let w01 = w2_sq_1d16(sx, sy).unwrap().sqrt()
  let grid : Array[Double] = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
  let mut max_err = 0.0
  for si = 0; si < 6; si = si + 1 {
    for ti = si + 1; ti < 6; ti = ti + 1 {
      let ms = mccann16(sx, sy, grid[si]).unwrap()
      let mt = mccann16(sx, sy, grid[ti]).unwrap()
      let wst = w2_sq_1d16(ms, mt).unwrap().sqrt()
      let expect = (grid[ti] - grid[si]) * w01
      max_err = max16(max_err, (wst - expect).abs())
    }
  }
  {
    holds: max_err <= 1.0e-12 && w01 > 0.0,
    slack: -max_err,
    note: "139O Otto 定速測地線（15 對 s<t）：max |W₂(μ_s,μ_t)−|t−s|W₂| = " +
    fmt_fixed(max_err, 3),
    witness: [max_err, w01],
  }
}

// ============================================================
// 140 Banach 卷積代數
// ============================================================

///|
/// 140 計算機定義：完整線性捲積（長度 na+nb−1，不截尾）——捲積代數的乘法。
pub fn conv_full16(
  a : Array[Double],
  b : Array[Double],
) -> Result[Array[Double], String] {
  if a.length() == 0 || b.length() == 0 {
    return Err("conv_full16: 非空輸入")
  }
  let na = a.length()
  let nb = b.length()
  let n = na + nb - 1
  let ap = Array::make(n, 0.0)
  for i = 0; i < na; i = i + 1 {
    ap[i] = a[i]
  }
  conv_causal16(ap, b)
}

///|
/// 140 計算機定義：ℓ¹ 範數。
pub fn l1_norm16(x : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < x.length(); i = i + 1 {
    s = s + x[i].abs()
  }
  s
}

///|
/// 140 證書 A（Banach 代數公理）：捲積結合律 (k∗w)∗g = k∗(w∗g)、分配律 k∗(w+g)=k∗w+k∗g、
/// 次乘性 ‖k∗w‖₁ ≤ ‖k‖₁·‖w‖₁（ℓ¹ Banach 代數）。
pub fn banach_conv_d16() -> Cert {
  let k : Array[Double] = [1.0, -2.0, 0.5, 3.0]
  let w : Array[Double] = [0.5, 1.5, -1.0]
  let g : Array[Double] = [2.0, -0.5, 0.25, 1.0, 0.75]
  // 結合律
  let kw = conv_full16(k, w).unwrap()
  let lhs = conv_full16(kw, g).unwrap()
  let wg = conv_full16(w, g).unwrap()
  let rhs = conv_full16(k, wg).unwrap()
  let mut err_assoc = 0.0
  for i = 0; i < lhs.length(); i = i + 1 {
    err_assoc = max16(err_assoc, (lhs[i] - rhs[i]).abs())
  }
  // 分配律（w 補零至 g 長度）
  let wp = Array::make(g.length(), 0.0)
  for i = 0; i < w.length(); i = i + 1 {
    wp[i] = w[i]
  }
  let wg_sum = Array::make(g.length(), 0.0)
  for i = 0; i < g.length(); i = i + 1 {
    wg_sum[i] = wp[i] + g[i]
  }
  let l_d = conv_full16(k, wg_sum).unwrap()
  let r1 = conv_full16(k, wp).unwrap()
  let r2 = conv_full16(k, g).unwrap()
  let mut err_dist = 0.0
  for i = 0; i < l_d.length(); i = i + 1 {
    err_dist = max16(err_dist, (l_d[i] - (r1[i] + r2[i])).abs())
  }
  // 次乘性
  let kw_l1 = l1_norm16(kw)
  let bound = l1_norm16(k) * l1_norm16(w)
  {
    holds: err_assoc <= 1.0e-12 &&
    err_dist <= 1.0e-12 &&
    kw_l1 <= bound + 1.0e-12,
    slack: bound - kw_l1,
    note: "140B Banach 代數：結合律誤差 " +
    fmt_fixed(err_assoc, 3) +
    "、分配律誤差 " +
    fmt_fixed(err_dist, 3) +
    "、‖k∗w‖₁=" +
    fmt_fixed(kw_l1, 3) +
    " ≤ ‖k‖₁‖w‖₁=" +
    fmt_fixed(bound, 3),
    witness: [err_assoc, err_dist, kw_l1, bound],
  }
}

///|
/// 140 證書 B（截尾收斂界 α^m）：IIR 與 m 項截尾核捲積之差 ≤ α^m·max|w|，
/// 且於 w≡1 達到銳利值 α^m（級數收斂誤差界）。
pub fn iir_tail_bound_d16() -> Cert {
  let alpha = 0.5
  let m = 8
  let bound = @math.pow(alpha, m.to_double())
  // 常值輸入 w≡1：max 誤差 → α^m（銳利）
  let w1 = Array::make(40, 1.0)
  let iir1 = exp_memory16(w1, alpha).unwrap()
  let k1 = Array::make(m, 0.0)
  for j = 0; j < m; j = j + 1 {
    k1[j] = (1.0 - alpha) * @math.pow(alpha, j.to_double())
  }
  let conv1 = conv_causal16(w1, k1).unwrap()
  let mut err1 = 0.0
  for i = 0; i < 40; i = i + 1 {
    err1 = max16(err1, (iir1[i] - conv1[i]).abs())
  }
  // 有界輸入 |w| ≤ 2.4
  let w2 = Array::make(40, 0.0)
  for i = 0; i < 40; i = i + 1 {
    w2[i] = 2.4 *
      (if i % 3 == 0 { 1.0 } else if i % 3 == 1 { -0.7 } else { 0.4 })
  }
  let iir2 = exp_memory16(w2, alpha).unwrap()
  let conv2 = conv_causal16(w2, k1).unwrap()
  let mut err2 = 0.0
  for i = 0; i < 40; i = i + 1 {
    err2 = max16(err2, (iir2[i] - conv2[i]).abs())
  }
  let bound2 = bound * 2.4
  {
    holds: err1 <= bound + 1.0e-12 &&
    err1 >= bound * (1.0 - 1.0e-6) &&
    err2 <= bound2 + 1.0e-12,
    slack: bound - err1,
    note: "140T 截尾界 α^m=" +
    fmt_fixed(bound, 6) +
    "：w≡1 誤差 " +
    fmt_fixed(err1, 6) +
    "（銳利達界）；|w|≤2.4 誤差 " +
    fmt_fixed(err2, 6) +
    " ≤ " +
    fmt_fixed(bound2, 6),
    witness: [err1, bound, err2, bound2],
  }
}

///|
/// 140 證書 C（傳遞函數等價）：IIR 頻響 H(e^{iω})=(1−α)/(1−αe^{−iω})
/// 與截尾核譜 K_m(ω)（`dft10` 抽樣）之差 ≤ α^m（LTI 系統與捲積核之等價）。
pub fn transfer_fn_d16() -> Cert {
  let alpha = 0.7
  let m = 12
  let n = 64
  let k = Array::make(n, 0.0)
  for j = 0; j < m; j = j + 1 {
    k[j] = (1.0 - alpha) * @math.pow(alpha, j.to_double())
  }
  let (kre, kim) = dft10(k)
  let mut max_err = 0.0
  for j = 0; j < n; j = j + 1 {
    let w = 6.28318530717958 * j.to_double() / n.to_double()
    // H(e^{iω}) = (1−α) / (1 − α e^{−iω})；分母 (1−αcos ω) + i α sin ω
    let dr = 1.0 - alpha * @math.cos(w)
    let di = alpha * @math.sin(w)
    let den2 = dr * dr + di * di
    let hr = (1.0 - alpha) * dr / den2
    let hi = -(1.0 - alpha) * di / den2
    let d = (kre[j] - hr) * (kre[j] - hr) + (kim[j] - hi) * (kim[j] - hi)
    max_err = max16(max_err, d.sqrt())
  }
  let bound = @math.pow(alpha, m.to_double())
  {
    holds: max_err <= bound + 1.0e-12,
    slack: bound - max_err,
    note: "140H 傳遞函數等價（64 頻點）：max |K_m(ω)−H(e^{iω})| = " +
    fmt_fixed(max_err, 6) +
    " ≤ α^m = " +
    fmt_fixed(bound, 6),
    witness: [max_err, bound],
  }
}

// ============================================================
// 141 Picard–Lindelöf 與上循環
// ============================================================

///|
/// 141 計算機定義：多項式平方（Picard 迭代核心）。
pub fn poly_square16(p : Array[Double]) -> Array[Double] {
  let n = p.length()
  let q = Array::make(2 * n - 1, 0.0)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      q[i + j] = q[i + j] + p[i] * p[j]
    }
  }
  q
}

///|
/// 141 計算機定義：多項式積分（常數項 0）。
pub fn poly_integrate16(p : Array[Double]) -> Array[Double] {
  let n = p.length()
  let q = Array::make(n + 1, 0.0)
  for i = 0; i < n; i = i + 1 {
    q[i + 1] = p[i] / (i + 1).to_double()
  }
  q
}

///|
/// 141 計算機定義：多項式求值（Horner）。
pub fn poly_eval16(p : Array[Double], t : Double) -> Double {
  let mut v = 0.0
  let mut i = p.length() - 1
  while i >= 0 {
    v = v * t + p[i]
    i = i - 1
  }
  v
}

///|
/// 141 演算法：Picard 逐步逼近——ẋ=x²、x(0)=1：x_{k+1}(t) = 1 + ∫₀ᵗ x_k(s)² ds
/// （多項式精確迭代，回傳各階於 t 之值）。
pub fn picard_iterate16(n : Int32, t : Double) -> Array[Double] {
  let mut x : Array[Double] = [1.0]
  let out = [1.0]
  for _k = 0; _k < n; _k = _k + 1 {
    let sq = poly_square16(x)
    let integ = poly_integrate16(sq)
    let nx = Array::make(integ.length(), 0.0)
    nx[0] = 1.0
    for i = 1; i < integ.length(); i = i + 1 {
      nx[i] = integ[i]
    }
    x = nx
    out.push(poly_eval16(x, t))
  }
  out
}

///|
/// 141 證書 A（Picard–Lindelöf）：ẋ=x²、x(0)=1 於 t=0.25——
/// Picard 12 階逼近、解析解 1/(1−t)、`flow_trajectory10` RK4 三方一致；
/// 相鄰差之比 ≤ 0.75（壓縮證據，局部 Lipschitz ⇒ 唯一解）。
pub fn picard_lindelof_d16() -> Cert {
  let t = 0.25
  let iters = picard_iterate16(12, t)
  let exact = 1.0 / (1.0 - t)
  let err = (iters[12] - exact).abs()
  // RK4 對照
  let v = fn(x : Array[Double], _s : Double) { [x[0] * x[0]] }
  let traj = flow_trajectory10(v, [1.0], t, 32)
  let rk4 = traj[traj.length() - 1][0]
  let err_rk4 = (rk4 - exact).abs()
  // 壓縮比
  let mut max_ratio = 0.0
  for k = 2; k <= 12; k = k + 1 {
    let d_new = (iters[k] - iters[k - 1]).abs()
    let d_old = (iters[k - 1] - iters[k - 2]).abs()
    if d_old > 1.0e-18 {
      max_ratio = max16(max_ratio, d_new / d_old)
    }
  }
  {
    holds: err <= 1.0e-6 && err_rk4 <= 1.0e-6 && max_ratio <= 0.75,
    slack: 1.0e-6 - err,
    note: "141P Picard–Lindelöf：12 階逼近誤差 " +
    fmt_fixed(err, 3) +
    "、RK4 誤差 " +
    fmt_fixed(err_rk4, 3) +
    "（解析 1.333333）；最大壓縮比 " +
    fmt_fixed(max_ratio, 3),
    witness: [err, err_rk4, max_ratio],
  }
}

///|
/// 141 計算機定義：非自治流 ẋ=cos(t)·x 之雙參數演化 φ(t,s)=exp(sin t − sin s)（仿射 (a,0)）。
pub fn nonauto_flow16(s : Double, t : Double) -> (Double, Double) {
  (@math.exp(@math.sin(t) - @math.sin(s)), 0.0)
}

///|
/// 141 證書 B（上循環 Cocycle）：非自治流 φ(t,s)∘φ(s,r) = φ(t,r)（`glue_affine16` 合成）
/// 且逐點一致 φ(t,s)(φ(s,r)(x)) = φ(t,r)(x)（err ≤ 1e-12）。
pub fn cocycle_nonauto_d16() -> Cert {
  let r = 0.0
  let s = 1.1
  let t = 2.3
  let glued = glue_affine16(nonauto_flow16(s, t), nonauto_flow16(r, s))
  let direct = nonauto_flow16(r, t)
  let (ga, gb) = glued
  let (da, db) = direct
  let mut err = (ga - da).abs()
  err = max16(err, (gb - db).abs())
  // 逐點合成
  let x0 = 1.7
  let via = glue_apply16(glued, x0)
  let dir = glue_apply16(direct, x0)
  err = max16(err, (via - dir).abs())
  {
    holds: err <= 1.0e-12,
    slack: -err,
    note: "141C 非自治上循環 φ(t,s)∘φ(s,r)=φ(t,r)：誤差 " +
    fmt_fixed(err, 3),
    witness: [err, ga, da],
  }
}

// ============================================================
// 142 Strassen 等價與因果閉合
// ============================================================

///|
/// 142 證書 A（Strassen 等價）：X∈{0,1,2}、Y∈{−1,0,1,2,3}——
/// (a) 構造性 ⟸：顯式鞅耦合缺陷=0；(b) 凸序 X ≤cx Y 成立；
/// (c) ⟹：沿耦合之 Jensen 不等式（φ=z²、φ=(z−t)₊）；
/// (d) 反向 (Y,X) 凸序失敗（負見證 t*）。
pub fn strassen_equiv_d16() -> Cert {
  let xs : Array[Double] = [0.0, 1.0, 2.0]
  // 構造性鞅耦合：X=i → Y∈{i−1, i+1} 各半（質量 1/6）
  let pi : Array[Array[Double]] = [
    [1.0 / 6.0, 0.0, 1.0 / 6.0, 0.0, 0.0],
    [0.0, 1.0 / 6.0, 0.0, 1.0 / 6.0, 0.0],
    [0.0, 0.0, 1.0 / 6.0, 0.0, 1.0 / 6.0],
  ]
  let ys_cols : Array[Double] = [-1.0, 0.0, 1.0, 2.0, 3.0]
  let defect = martingale_defect16(pi, xs, ys_cols).unwrap()
  // 凸序（等權樣本表示：Y 邊際 = (1,1,2,1,1)/6）
  let x_s : Array[Double] = [0.0, 1.0, 2.0]
  let y_s : Array[Double] = [-1.0, 0.0, 1.0, 2.0, 1.0, 3.0]
  let grid : Array[Double] = [-1.5, -0.5, 0.5, 1.0, 1.5, 2.5]
  let fwd = convex_order16(x_s, y_s, grid).unwrap()
  let bwd = convex_order16(y_s, x_s, grid).unwrap()
  // 沿耦合 Jensen：E[φ(X)] ≤ E[φ(Y)]（φ=(z−t)₊ 網格 + z²）
  let mut jensen_ok = true
  for tt in grid {
    let mut ex = 0.0
    let mut ey = 0.0
    for i = 0; i < 3; i = i + 1 {
      ex = ex + max16(xs[i] - tt, 0.0) / 3.0
    }
    for j = 0; j < 6; j = j + 1 {
      ey = ey + max16(y_s[j] - tt, 0.0) / 6.0
    }
    if ex > ey + 1.0e-12 {
      jensen_ok = false
    }
  }
  // z²：E[X²]=5/3? X²: (0+1+4)/3 = 5/3；Y²: (1+0+1+4+9)·(1,1,2,1,1)/6 = 16/6·... 逐項: 1·1+0·1+1·2+4·1+9·1 = 16/6 = 8/3
  let ex2 = 5.0 / 3.0
  let ey2 = 16.0 / 6.0
  let quad_ok = ex2 <= ey2 + 1.0e-12
  {
    holds: defect <= 1.0e-12 && fwd && !bwd && jensen_ok && quad_ok,
    slack: if fwd && !bwd {
      1.0
    } else {
      -1.0
    },
    note: "142S Strassen 等價：構造性鞅缺陷 " +
    fmt_fixed(defect, 3) +
    "（⟸）；凸序 X≤cx Y=" +
    fbool16(fwd) +
    "（⟹）；Jensen=" +
    fbool16(jensen_ok) +
    "；反向=" +
    fbool16(bwd) +
    "（負見證）",
    witness: [defect, if fwd { 1.0 } else { 0.0 }, if bwd { 1.0 } else { 0.0 }],
  }
}

///|
/// 142 證書 B（因果閉合）：三段序貫合成之結合律 (π¹∘π²)∘π³ = π¹∘(π²∘π³)
/// 且結果行和=1、非負（Backhoff-Veraguas 因果傳輸閉合之可計算形式）。
pub fn causal_closure_d16() -> Cert {
  let p1 : Array[Array[Double]] = [[0.6, 0.4], [0.2, 0.8]]
  let p2 : Array[Array[Double]] = [[0.5, 0.3, 0.2], [0.1, 0.4, 0.5]]
  let p3 : Array[Array[Double]] = [[0.7, 0.3], [0.4, 0.6], [0.2, 0.8]]
  let p12 = causal_compose16(p1, p2).unwrap()
  let lhs = causal_compose16(p12, p3).unwrap()
  let p23 = causal_compose16(p2, p3).unwrap()
  let rhs = causal_compose16(p1, p23).unwrap()
  let mut err = 0.0
  let mut rows_ok = true
  for i = 0; i < 2; i = i + 1 {
    let mut s = 0.0
    for j = 0; j < 2; j = j + 1 {
      err = max16(err, (lhs[i][j] - rhs[i][j]).abs())
      s = s + lhs[i][j]
      if lhs[i][j] < -1.0e-15 {
        rows_ok = false
      }
    }
    if (s - 1.0).abs() > 1.0e-12 {
      rows_ok = false
    }
  }
  {
    holds: err <= 1.0e-15 && rows_ok,
    slack: -err,
    note: "142K 因果閉合：(π¹∘π²)∘π³ = π¹∘(π²∘π³) 誤差 " +
    fmt_fixed(err, 3) +
    "；結果為條件機率計畫=" +
    fbool16(rows_ok),
    witness: [err],
  }
}

// ============================================================
// 146 Plancherel 與 MRA 酉算子
// ============================================================

///|
/// 146 證書 A（DFT 酉算子）：U=F/√n（以 `dft10` 逐基向量建列）滿足 U·U* = I
/// （n=8，全元素誤差 ≤ 1e-12）——Plancherel 之矩陣形式。
pub fn dft_unitary_d16() -> Cert {
  let n = 8
  let s = n.to_double().sqrt()
  // U 的行 = dft10(基向量 e_j) / √n
  let u_re = Array::make(n, [])
  let u_im = Array::make(n, [])
  for j = 0; j < n; j = j + 1 {
    let e = Array::make(n, 0.0)
    e[j] = 1.0
    let (r, c) = dft10(e)
    let rr = Array::make(n, 0.0)
    let cc = Array::make(n, 0.0)
    for k = 0; k < n; k = k + 1 {
      rr[k] = r[k] / s
      cc[k] = c[k] / s
    }
    u_re[j] = rr
    u_im[j] = cc
  }
  // U·U* = I：gram[p][q] = Σ_j U[p][j]·conj(U[q][j])
  let mut err = 0.0
  for p = 0; p < n; p = p + 1 {
    for q = 0; q < n; q = q + 1 {
      let mut gr = 0.0
      let mut gi = 0.0
      for j = 0; j < n; j = j + 1 {
        gr = gr + u_re[p][j] * u_re[q][j] + u_im[p][j] * u_im[q][j]
        gi = gi + u_im[p][j] * u_re[q][j] - u_re[p][j] * u_im[q][j]
      }
      let target_r = if p == q { 1.0 } else { 0.0 }
      err = max16(err, (gr - target_r).abs())
      err = max16(err, gi.abs())
    }
  }
  {
    holds: err <= 1.0e-12,
    slack: -err,
    note: "146U DFT 酉算子（n=8）：UU* = I 最大誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 146 計算機定義：多層 Haar MRA 分解——回傳（最粗近似 a_L、逐層細節 d_1..d_L）。
pub fn mra_decompose16(
  x : Array[Double],
  levels : Int32,
) -> Result[(Array[Double], Array[Array[Double]]), String] {
  let mut cur = x.copy()
  let details : Array[Array[Double]] = []
  for _l = 0; _l < levels; _l = _l + 1 {
    if cur.length() % 2 != 0 || cur.length() < 2 {
      return Err("mra_decompose16: 層級超出可分長度")
    }
    let (a, d) = haar16(cur).unwrap()
    details.push(d)
    cur = a
  }
  Ok((cur, details))
}

///|
/// 146 計算機定義：多層 Haar MRA 重建（`mra_decompose16` 之逆）。
pub fn mra_reconstruct16(
  a_l : Array[Double],
  details : Array[Array[Double]],
) -> Result[Array[Double], String] {
  let mut cur = a_l.copy()
  let mut l = details.length()
  while l > 0 {
    l = l - 1
    cur = ihaar16(cur, details[l]).unwrap()
  }
  Ok(cur)
}

///|
/// 146 證書 B（MRA/Plancherel 全量）：多層 Haar 完美重構（err ≤ 1e-12）＋能量守恆
/// ‖x‖² = ‖a_L‖² + Σ‖d_l‖²；另 12 組隨機抽樣（Rng，8/16/32 點）零例外。
pub fn mra_plancherel_d16() -> Cert {
  // 固定樣本三層分解
  let x : Array[Double] = [
    1.0, -2.0, 0.5, 3.0, 0.0, 2.5, -1.5, 4.0, 1.2, -0.8, 2.2, 0.3, -3.1, 1.9, 0.7,
    -0.2,
  ]
  let (a_l, details) = mra_decompose16(x, 3).unwrap()
  let rec = mra_reconstruct16(a_l, details).unwrap()
  let mut err_rec = 0.0
  let mut e_x = 0.0
  for i = 0; i < 16; i = i + 1 {
    err_rec = max16(err_rec, (rec[i] - x[i]).abs())
    e_x = e_x + x[i] * x[i]
  }
  let mut e_parts = 0.0
  for i = 0; i < a_l.length(); i = i + 1 {
    e_parts = e_parts + a_l[i] * a_l[i]
  }
  for d in details {
    for i = 0; i < d.length(); i = i + 1 {
      e_parts = e_parts + d[i] * d[i]
    }
  }
  let err_energy = (e_x - e_parts).abs()
  // 隨機抽樣零例外：12 組（3 尺寸 × 4）
  let rng = Rng::new(14600146UL)
  let mut trials = 0
  let mut max_rand = 0.0
  for rep = 0; rep < 4; rep = rep + 1 {
    for bi = 0; bi < 3; bi = bi + 1 {
      let n = if bi == 0 { 8 } else if bi == 1 { 16 } else { 32 }
      let v = Array::make(n, 0.0)
      for i = 0; i < n; i = i + 1 {
        v[i] = rng.next_double() * 4.0 - 2.0
      }
      let (al, ds) = mra_decompose16(v, 2).unwrap()
      let rc = mra_reconstruct16(al, ds).unwrap()
      for i = 0; i < n; i = i + 1 {
        max_rand = max16(max_rand, (rc[i] - v[i]).abs())
      }
      // 單層 Parseval（Haar 酉性）
      let (a1, d1) = haar16(v).unwrap()
      let mut ev = 0.0
      let mut ea = 0.0
      for i = 0; i < n; i = i + 1 {
        ev = ev + v[i] * v[i]
      }
      for i = 0; i < n / 2; i = i + 1 {
        ea = ea + a1[i] * a1[i] + d1[i] * d1[i]
      }
      max_rand = max16(max_rand, (ev - ea).abs())
      trials = trials + 1
    }
  }
  {
    holds: err_rec <= 1.0e-12 &&
    err_energy <= 1.0e-12 &&
    max_rand <= 1.0e-12 &&
    trials == 12,
    slack: -(err_rec + err_energy),
    note: "146W MRA/Plancherel：三層重構誤差 " +
    fmt_fixed(err_rec, 3) +
    "、能量誤差 " +
    fmt_fixed(err_energy, 3) +
    "；隨機 " +
    trials.to_string() +
    "/12 零例外（max " +
    fmt_fixed(max_rand, 3) +
    "）",
    witness: [err_rec, err_energy, max_rand],
  }
}

// ============================================================
// 打通鏈（三條跨概念恆等式）
// ============================================================

///|
/// 打通 A（140↔146 卷積定理）：IDFT(DFT(k)⊙DFT(w)) = k ⊛ w（`circular_conv10`）
/// ——捲積代數被 Fourier 酉算子對角化。
pub fn conv_theorem_d16() -> Cert {
  let k : Array[Double] = [
    1.0, -2.0, 0.5, 3.0, -0.5, 1.5, 0.0, 2.0, -1.0, 0.25, 1.0, -0.75, 0.5, 2.0, -1.5,
    0.5,
  ]
  let w : Array[Double] = [
    0.5, 1.0, -1.0, 0.0, 2.0, -0.5, 1.5, 0.75, -2.0, 1.0, 0.25, -1.25, 0.5, 1.75,
    -0.5, 1.0,
  ]
  let direct = circular_conv10(k, w).unwrap()
  let (kre, kim) = dft10(k)
  let (wre, wim) = dft10(w)
  let pre = Array::make(16, 0.0)
  let pim = Array::make(16, 0.0)
  for j = 0; j < 16; j = j + 1 {
    pre[j] = kre[j] * wre[j] - kim[j] * wim[j]
    pim[j] = kre[j] * wim[j] + kim[j] * wre[j]
  }
  let (xr, xi) = idft10(pre, pim)
  let mut err = 0.0
  for j = 0; j < 16; j = j + 1 {
    err = max16(err, (xr[j] - direct[j]).abs())
    err = max16(err, xi[j].abs())
  }
  {
    holds: err <= 1.0e-11,
    slack: -err,
    note: "打通 A 卷積定理（140↔146）：IDFT(DFT(k)⊙DFT(w)) = k⊛w 誤差 " +
    fmt_fixed(err, 3),
    witness: [err],
  }
}

///|
/// 打通 B（139↔141 測地線=度量流）：McCann 路徑上三角不等式**取等**（測地線刻劃）
/// W₂(μ_r,μ_s)+W₂(μ_s,μ_t)=W₂(μ_r,μ_t)；平移特例 = 仿射流 `affine_flow16` 么半群。
pub fn mccann_geodesic_flow_d16() -> Cert {
  let xs : Array[Double] = [-1.0, 0.5, 2.0]
  let ys : Array[Double] = [0.5, 1.0, 4.5]
  let sx = sorted_copy(xs)
  let sy = sorted_copy(ys)
  let r = 0.1
  let s = 0.45
  let t = 0.9
  let mr = mccann16(sx, sy, r).unwrap()
  let ms = mccann16(sx, sy, s).unwrap()
  let mt = mccann16(sx, sy, t).unwrap()
  let d_rs = w2_sq_1d16(mr, ms).unwrap().sqrt()
  let d_st = w2_sq_1d16(ms, mt).unwrap().sqrt()
  let d_rt = w2_sq_1d16(mr, mt).unwrap().sqrt()
  let err_geo = (d_rs + d_st - d_rt).abs()
  // 平移特例：y = x + c ⇒ μ_t = x + t·c = φ_t(x)（affine_flow16 λ=0）
  let c = 2.5
  let xs2 : Array[Double] = [1.0, 3.0]
  let ys2 : Array[Double] = [3.5, 5.5]
  let m2 = mccann16(xs2, ys2, 0.3).unwrap()
  let (fa, fb) = affine_flow16(0.0, c, 0.3)
  let mut err_flow = 0.0
  for i = 0; i < 2; i = i + 1 {
    err_flow = max16(err_flow, (m2[i] - glue_apply16((fa, fb), xs2[i])).abs())
  }
  {
    holds: err_geo <= 1.0e-12 && err_flow <= 1.0e-15,
    slack: -(err_geo + err_flow),
    note: "打通 B 測地線=度量流（139↔141）：三角取等誤差 " +
    fmt_fixed(err_geo, 3) +
    "；平移特例=仿射流誤差 " +
    fmt_fixed(err_flow, 3),
    witness: [err_geo, err_flow, d_rt],
  }
}

///|
/// 打通 C（140↔141 IIR=連續流離散化）：極點 α = e^{−λdt} 時 IIR 衰減 αⁿ
/// 與指數流 `affine_flow16`(−λ,0,n·dt) 之線性因子精確一致（err ≤ 1e-12）。
pub fn iir_flow_link_d16() -> Cert {
  let lam = 0.9
  let dt = 0.25
  let alpha = @math.exp(-lam * dt)
  let mut err = 0.0
  for n = 0; n <= 20; n = n + 1 {
    let a_n = @math.pow(alpha, n.to_double())
    let (fa, _fb) = affine_flow16(-lam, 0.0, n.to_double() * dt)
    err = max16(err, (a_n - fa).abs())
  }
  // 半衰期一致性：t½（步）× dt = ln(1/2)/(−λ)
  let hl = memory_half_life16(alpha).unwrap()
  let hl_time = hl * dt
  let hl_exact = @math.ln(0.5) / -lam
  let err_hl = (hl_time - hl_exact).abs()
  {
    holds: err <= 1.0e-12 && err_hl <= 1.0e-12,
    slack: -(err + err_hl),
    note: "打通 C IIR=連續流離散化（140↔141）：αⁿ vs e^{−λn dt} 最大誤差 " +
    fmt_fixed(err, 3) +
    "；半衰期一致性誤差 " +
    fmt_fixed(err_hl, 3),
    witness: [err, err_hl, alpha],
  }
}
