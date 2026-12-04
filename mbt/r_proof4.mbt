///|
/// # 第四輪證明工具箱：區間、SOS／Positivstellensatz、有限樣本、比較原理
///
/// 本檔只放「可被其他名詞重用」的通用工具；各已知限制的具體消解放在
/// `r_limits4.mbt`。所有憑證都是資料，可檢查、可重跑，而不是註解中的宣稱。

// =============================================================================
// 1. 區間算術（inclusion isotonicity）
// =============================================================================

///|
/// 閉區間 `[lo,hi]`。所有運算都以外向取整的實數語義為目標；
/// 本實作使用 IEEE Double，因此報告會把 `1e-12` 數值容差與數學零分開。
pub(all) struct Iv {
  lo : Double
  hi : Double
}

///|
/// 建立合法區間；`lo>hi` 回傳 Err。
pub fn Iv::new(lo : Double, hi : Double) -> Result[Iv, String] {
  if lo > hi || lo != lo || hi != hi {
    Err("非法區間")
  } else {
    Ok({ lo, hi, })
  }
}

///|
/// 點區間。
pub fn Iv::exact(x : Double) -> Iv {
  { lo: x, hi: x, }
}

///|
pub fn Iv::width(self : Iv) -> Double {
  self.hi - self.lo
}

///|
/// 區間中點 `(lo + hi) / 2`。
pub fn Iv::mid(self : Iv) -> Double {
  0.5 * (self.lo + self.hi)
}

///|
pub fn Iv::contains(self : Iv, x : Double) -> Bool {
  self.lo <= x && x <= self.hi
}

///|
pub fn Iv::add(self : Iv, other : Iv) -> Iv {
  { lo: self.lo + other.lo, hi: self.hi + other.hi, }
}

///|
pub fn Iv::sub(self : Iv, other : Iv) -> Iv {
  { lo: self.lo - other.hi, hi: self.hi - other.lo, }
}

///|
pub fn Iv::mul(self : Iv, other : Iv) -> Iv {
  let a = self.lo * other.lo
  let b = self.lo * other.hi
  let c = self.hi * other.lo
  let d = self.hi * other.hi
  let mut lo = a
  let mut hi = a
  for v in [b, c, d] {
    if v < lo {
      lo = v
    }
    if v > hi {
      hi = v
    }
  }
  { lo, hi, }
}

///|
/// 區間除法；除數區間跨零時回 Err（不回傳假無限區間）。
pub fn Iv::div(self : Iv, other : Iv) -> Result[Iv, String] {
  if other.lo <= 0.0 && other.hi >= 0.0 {
    return Err("區間除法跨零")
  }
  let inv : Iv = { lo: 1.0 / other.hi, hi: 1.0 / other.lo, }
  Ok(self.mul(inv))
}

///|
/// 區間交集；空交回 Err。
pub fn Iv::intersect(self : Iv, other : Iv) -> Result[Iv, String] {
  let lo = if self.lo > other.lo { self.lo } else { other.lo }
  let hi = if self.hi < other.hi { self.hi } else { other.hi }
  Iv::new(lo, hi)
}

///|
/// 區間 hull。
pub fn Iv::hull(self : Iv, other : Iv) -> Iv {
  {
    lo: if self.lo < other.lo {
      self.lo
    } else {
      other.lo
    },
    hi: if self.hi > other.hi {
      self.hi
    } else {
      other.hi
    },
  }
}

///|
/// 區間平方（非負端點可精確收緊）。
pub fn Iv::square(self : Iv) -> Iv {
  if self.lo >= 0.0 {
    { lo: self.lo * self.lo, hi: self.hi * self.hi, }
  } else if self.hi <= 0.0 {
    { lo: self.hi * self.hi, hi: self.lo * self.lo, }
  } else {
    {
      lo: 0.0,
      hi: if self.lo.abs() > self.hi.abs() {
        self.lo * self.lo
      } else {
        self.hi * self.hi
      },
    }
  }
}

///|
/// 區間向量內積。
pub fn iv_dot(a : Array[Iv], b : Array[Iv]) -> Result[Iv, String] {
  if a.length() != b.length() || a.length() == 0 {
    return Err("區間內積維度不一致")
  }
  let mut acc = Iv::exact(0.0)
  for i = 0; i < a.length(); i = i + 1 {
    acc = acc.add(a[i].mul(b[i]))
  }
  Ok(acc)
}

///|
/// 區間矩陣–向量乘積（每一列獨立做區間內積）。
pub fn iv_mat_vec(
  a : Array[Array[Iv]],
  x : Array[Iv],
) -> Result[Array[Iv], String] {
  let out : Array[Iv] = []
  for row in a {
    match iv_dot(row, x) {
      Ok(v) => out.push(v)
      Err(e) => return Err(e)
    }
  }
  Ok(out)
}

///|
/// 以 Frobenius 上界包住譜範數：‖A‖₂ ≤ ‖A‖_F。
/// 對 Jacobian 的區間包絡逐項套用，即得全域／局部 Lipschitz 的確定性上界。
pub fn iv_frob_bound(a : Array[Array[Iv]]) -> Double {
  let mut s = 0.0
  for row in a {
    for v in row {
      let m = if v.lo.abs() > v.hi.abs() { v.lo.abs() } else { v.hi.abs() }
      s = s + m * m
    }
  }
  s.sqrt()
}

///|
/// 正弦的健全區間包絡：`|sin x − sin(mid)| ≤ |x−mid|`，再與 [−1,1] 相交。
pub fn iv_sin_bound(x : Iv) -> Iv {
  let mid = (x.lo + x.hi) / 2.0
  let r = (x.hi - x.lo) / 2.0
  let c = @math.sin(mid)
  let cand = Iv::new(c - r, c + r).unwrap()
  match cand.intersect(Iv::new(-1.0, 1.0).unwrap()) {
    Ok(v) => v
    Err(_) => Iv::new(-1.0, 1.0).unwrap()
  }
}

///|
/// 餘弦的健全區間包絡：`|cos x − cos(mid)| ≤ |x−mid|`，再與 [−1,1] 相交。
pub fn iv_cos_bound(x : Iv) -> Iv {
  let mid = (x.lo + x.hi) / 2.0
  let r = (x.hi - x.lo) / 2.0
  let c = @math.cos(mid)
  let cand = Iv::new(c - r, c + r).unwrap()
  match cand.intersect(Iv::new(-1.0, 1.0).unwrap()) {
    Ok(v) => v
    Err(_) => Iv::new(-1.0, 1.0).unwrap()
  }
}

///|
/// 針對 `f(x,y)=(sin x+0.3y, cos y−0.2x)` 的 Jacobian 區間包絡。
/// 這個例子同時消解「局部 Lipschitz 只能隨機取樣」：任何半徑都可給上界。
pub fn iv_sin_cos_jacobian(x : Iv, y : Iv) -> Array[Array[Iv]] {
  [[iv_cos_bound(x), Iv::exact(0.3)], [Iv::exact(-0.2), iv_sin_bound(y)]]
}

///|
/// 盒子的最大寬度。
pub fn iv_box_width(box : Array[Iv]) -> Double {
  let mut w = 0.0
  for v in box {
    if v.width() > w {
      w = v.width()
    }
  }
  w
}

///|
/// 沿最寬維度二分。
pub fn iv_split_box(box : Array[Iv]) -> (Array[Iv], Array[Iv]) {
  let mut idx = 0
  for i = 1; i < box.length(); i = i + 1 {
    if box[i].width() > box[idx].width() {
      idx = i
    }
  }
  let mid = (box[idx].lo + box[idx].hi) / 2.0
  let left = box.copy()
  let right = box.copy()
  left[idx] = { lo: box[idx].lo, hi: mid, }
  right[idx] = { lo: mid, hi: box[idx].hi, }
  (left, right)
}

///|
/// 區間 CEGAR 葉節點判別。
pub(all) enum IvVerdict {
  IvSafe
  IvUnsafe
  IvUnknown
}

///|
/// 區間 CEGAR 葉節點。
pub(all) struct IvLeaf {
  box : Array[Iv]
  verdict : IvVerdict
}

///|
/// 多維盒 CEGAR：用區間包絡把葉節點分成安全／不安全／未知；
/// 只有跨邊界的盒子才二分，且每次細分都保留原集合的覆蓋。
pub fn iv_cegar(
  f : (Array[Iv]) -> Iv,
  root : Array[Iv],
  min_width : Double,
  max_depth : Int32,
) -> Array[IvLeaf] {
  let leaves : Array[IvLeaf] = []
  let stack_boxes : Array[Array[Iv]] = [root]
  let stack_depth : Array[Int32] = [0]
  while stack_boxes.length() > 0 {
    let box = stack_boxes.pop().unwrap()
    let depth = stack_depth.pop().unwrap()
    let v = f(box)
    if v.hi <= 0.0 {
      leaves.push({ box, verdict: IvSafe, })
    } else if v.lo > 0.0 {
      leaves.push({ box, verdict: IvUnsafe, })
    } else if depth >= max_depth || iv_box_width(box) <= min_width {
      leaves.push({ box, verdict: IvUnknown, })
    } else {
      let (l, r) = iv_split_box(box)
      stack_boxes.push(l)
      stack_boxes.push(r)
      stack_depth.push(depth + 1)
      stack_depth.push(depth + 1)
    }
  }
  leaves
}

///|
/// 由葉節點計算安全／不安全盒體積（未知盒不偷算成任何一邊）。
pub fn iv_leaf_volume(leaves : Array[IvLeaf], want : IvVerdict) -> Double {
  let mut vol = 0.0
  for leaf in leaves {
    let same = match (leaf.verdict, want) {
      (IvSafe, IvSafe) => true
      (IvUnsafe, IvUnsafe) => true
      (IvUnknown, IvUnknown) => true
      _ => false
    }
    if same {
      let mut v = 1.0
      for d in leaf.box {
        v = v * d.width()
      }
      vol = vol + v
    }
  }
  vol
}

// =============================================================================
// 2. 多項式、SOS 與 Positivstellensatz 憑證
// =============================================================================

///|
/// 單項式 `coeff · x₀^p₀ x₁^p₁ …`。
pub(all) struct MTerm {
  coeff : Double
  powers : Array[Int32]
}

///|
/// 稀疏多項式。
pub(all) struct MPoly {
  nvars : Int32
  terms : Array[MTerm]
}

///|
/// 多項式建構；不要求呼叫者先正規化。
pub fn MPoly::new(nvars : Int32, terms : Array[MTerm]) -> MPoly {
  { nvars, terms, }
}

///|
pub fn MPoly::constant(nvars : Int32, c : Double) -> MPoly {
  { nvars, terms: [{ coeff: c, powers: Array::make(nvars, 0), }], }
}

///|
pub fn MPoly::variable(nvars : Int32, idx : Int32) -> MPoly {
  let p = Array::make(nvars, 0)
  p[idx] = 1
  { nvars, terms: [{ coeff: 1.0, powers: p, }], }
}

///|
/// 純量乘。
pub fn MPoly::scale(self : MPoly, c : Double) -> MPoly {
  let out : Array[MTerm] = []
  for t in self.terms {
    out.push({ coeff: t.coeff * c, powers: t.powers.copy(), })
  }
  { nvars: self.nvars, terms: out, }
}

///|
/// 加法（不立即化簡）。
pub fn MPoly::add(self : MPoly, other : MPoly) -> MPoly {
  let out : Array[MTerm] = []
  for t in self.terms {
    out.push(t)
  }
  for t in other.terms {
    out.push(t)
  }
  { nvars: self.nvars, terms: out, }
}

///|
/// 減法 `self − other`。
pub fn MPoly::sub(self : MPoly, other : MPoly) -> MPoly {
  self.add(other.scale(-1.0))
}

///|
/// 乘法。
pub fn MPoly::mul(self : MPoly, other : MPoly) -> MPoly {
  let out : Array[MTerm] = []
  for a in self.terms {
    for b in other.terms {
      let pw : Array[Int32] = []
      for i = 0; i < self.nvars; i = i + 1 {
        pw.push(a.powers[i] + b.powers[i])
      }
      out.push({ coeff: a.coeff * b.coeff, powers: pw, })
    }
  }
  { nvars: self.nvars, terms: out, }
}

///|
/// 兩個次方向量是否相同。
fn c4_same_powers(a : Array[Int32], b : Array[Int32]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i = 0; i < a.length(); i = i + 1 {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

///|
/// 合併同類項、刪零；多項式等式判定只比較正規形。
pub fn MPoly::normalize(self : MPoly) -> MPoly {
  let out : Array[MTerm] = []
  for t in self.terms {
    let mut found = -1
    for j = 0; j < out.length(); j = j + 1 {
      if c4_same_powers(out[j].powers, t.powers) {
        found = j
        break
      }
    }
    if found >= 0 {
      out[found] = {
        coeff: out[found].coeff + t.coeff,
        powers: out[found].powers,
      }
    } else {
      out.push({ coeff: t.coeff, powers: t.powers.copy(), })
    }
  }
  let keep : Array[MTerm] = []
  for t in out {
    if t.coeff.abs() > 1.0e-12 {
      keep.push(t)
    }
  }
  { nvars: self.nvars, terms: keep, }
}

///|
/// 多項式在容差下相等。
pub fn MPoly::near_equal(self : MPoly, other : MPoly, tol : Double) -> Bool {
  if self.nvars != other.nvars {
    return false
  }
  let a = self.normalize()
  let b = other.normalize()
  if a.terms.length() != b.terms.length() {
    return false
  }
  for ta in a.terms {
    let mut found = false
    for tb in b.terms {
      if c4_same_powers(ta.powers, tb.powers) &&
        (ta.coeff - tb.coeff).abs() <= tol {
        found = true
      }
    }
    if !found {
      return false
    }
  }
  true
}

///|
/// 多項式求值。
pub fn MPoly::eval(self : MPoly, x : Array[Double]) -> Double {
  let mut s = 0.0
  for t in self.terms {
    let mut v = t.coeff
    for i = 0; i < self.nvars; i = i + 1 {
      for _k = 0; _k < t.powers[i]; _k = _k + 1 {
        v = v * x[i]
      }
    }
    s = s + v
  }
  s
}

///|
/// 多項式形式偏微分 `∂p/∂x_{var_idx}`。
pub fn MPoly::partial(self : MPoly, var_idx : Int32) -> MPoly {
  if var_idx < 0 || var_idx >= self.nvars {
    return MPoly::constant(self.nvars, 0.0)
  }
  let out : Array[MTerm] = []
  for t in self.terms {
    let deg = t.powers[var_idx]
    if deg > 0 {
      let np = t.powers.copy()
      np[var_idx] = deg - 1
      out.push({ coeff: t.coeff * deg.to_double(), powers: np, })
    }
  }
  { nvars: self.nvars, terms: out, }.normalize()
}

///|
/// 多項式形式梯度向量 `∇p = (∂₀p, …, ∂_{n−1}p)`。
pub fn mpoly_grad(p : MPoly) -> Array[MPoly] {
  let out : Array[MPoly] = []
  for i = 0; i < p.nvars; i = i + 1 {
    out.push(p.partial(i))
  }
  out
}

///|
/// 多項式向量場 `f(x)` 下之形式李導數 `L_f V(x) = Σ_i (∂V/∂x_i) · f_i(x)`。
pub fn mpoly_lie_derivative(
  v : MPoly,
  field : Array[MPoly],
) -> Result[MPoly, String] {
  if field.length() != v.nvars {
    return Err(
      "李導數維度不一致：向量場分量數必須等於變數數",
    )
  }
  let grad = mpoly_grad(v)
  let mut acc = MPoly::constant(v.nvars, 0.0)
  for i = 0; i < v.nvars; i = i + 1 {
    if field[i].nvars != v.nvars {
      return Err("向量場第 " + i.to_string() + " 分量變數數不一致")
    }
    acc = acc.add(grad[i].mul(field[i]))
  }
  Ok(acc.normalize())
}

///|
/// SOS 驗證：`target = Σ squares_i²`。
pub fn sos_verify(target : MPoly, squares : Array[MPoly]) -> Bool {
  let mut sum = MPoly::constant(target.nvars, 0.0)
  for q in squares {
    sum = sum.add(q.mul(q))
  }
  sum.near_equal(target, 1.0e-9)
}

///|
/// Positivstellensatz 憑證：
///
/// ```text
/// target = Σ sos_i² + Σ sos_j·g_j + Σ t_k·h_k
/// ```
///
/// 其中 `g_j ≥ 0` 是不等式約束，`h_k = 0` 是等式約束。
///
/// 兩種用法：
/// * **蘊含**：target=p，在 `{g≥0,h=0}` 上證明 `p≥0`；
/// * **空集反證**：target=−1，且 SOS/乘子使右式等於 −1；若所有約束可同時滿足，
///   則左側非負、右側 −1，矛盾。
pub(all) struct PsatzCert {
  target : MPoly
  squares : Array[MPoly]
  constraints : Array[MPoly]
  constraint_sos : Array[MPoly]
  equalities : Array[MPoly]
  eq_multipliers : Array[MPoly]
}

///|
/// 檢查 Positivstellensatz 多項式恆等式。
pub fn psatz_verify(cert : PsatzCert) -> Bool {
  if cert.constraints.length() != cert.constraint_sos.length() ||
    cert.equalities.length() != cert.eq_multipliers.length() {
    return false
  }
  let mut rhs = MPoly::constant(cert.target.nvars, 0.0)
  for q in cert.squares {
    rhs = rhs.add(q.mul(q))
  }
  for i = 0; i < cert.constraints.length(); i = i + 1 {
    let s = cert.constraint_sos[i]
    // 乘子本身必須是 SOS（用呼叫者給的平方表示，這裡約定 constraint_sos 已是平方）。
    rhs = rhs.add(s.mul(s).mul(cert.constraints[i]))
  }
  for i = 0; i < cert.equalities.length(); i = i + 1 {
    rhs = rhs.add(cert.eq_multipliers[i].mul(cert.equalities[i]))
  }
  cert.target.near_equal(rhs, 1.0e-8)
}

// =============================================================================
// 3. 有限樣本與不等式
// =============================================================================

///|
/// Hoeffding 半徑：`P(|p̂−p|≥ε) ≤ 2exp(−2nε²)` 的反解。
pub fn hoeffding_radius(n : Int32, delta : Double) -> Double {
  if n <= 0 || delta <= 0.0 || delta >= 1.0 {
    return 1.0e300
  }
  (@math.ln(2.0 / delta) / (2.0 * n.to_double())).sqrt()
}

///|
/// Bonferroni 同時化：m 個檢定各用 δ/m。
pub fn bonferroni_radius(n : Int32, m : Int32, delta : Double) -> Double {
  if m <= 0 {
    return 1.0e300
  }
  hoeffding_radius(n, delta / m.to_double())
}

///|
/// Empirical Bernstein 半徑（單邊、截斷到 [0,1] 損失）。
pub fn empirical_bernstein_radius(
  n : Int32,
  sample_var : Double,
  delta : Double,
) -> Double {
  if n <= 1 || delta <= 0.0 || delta >= 1.0 {
    return 1.0e300
  }
  let nf = n.to_double()
  let log = @math.ln(3.0 / delta)
  (2.0 * sample_var * log / nf).sqrt() + 3.0 * log / (nf - 1.0)
}

///|
/// DKW 不等式：經驗 CDF 的一致上界。
pub fn dkw_radius(n : Int32, delta : Double) -> Double {
  if n <= 0 || delta <= 0.0 || delta >= 1.0 {
    return 1.0e300
  }
  (@math.ln(2.0 / delta) / (2.0 * n.to_double())).sqrt()
}

///|
/// 對 τ 掃描做同時風險上界（Bonferroni 修正），回傳 `(τ, n_accept, risk, ucb)`。
pub fn simultaneous_tau_risk(
  conf : Array[Double],
  losses : Array[Double],
  taus : Array[Double],
  delta : Double,
) -> Result[Array[(Double, Int32, Double, Double)], String] {
  if conf.length() != losses.length() || conf.length() == 0 {
    return Err("同時風險界資料維度不一致")
  }
  let out : Array[(Double, Int32, Double, Double)] = []
  for tau in taus {
    let accepted : Array[Double] = []
    for i = 0; i < conf.length(); i = i + 1 {
      if conf[i] >= tau {
        if losses[i] < 0.0 || losses[i] > 1.0 {
          return Err("Hoeffding 風險界要求損失 ∈ [0,1]")
        }
        accepted.push(losses[i])
      }
    }
    if accepted.length() == 0 {
      out.push((tau, 0, 0.0, 1.0))
    } else {
      let mut mean = 0.0
      for v in accepted {
        mean = mean + v
      }
      mean = mean / accepted.length().to_double()
      let radius = bonferroni_radius(accepted.length(), taus.length(), delta)
      let ucb = if mean + radius > 1.0 { 1.0 } else { mean + radius }
      out.push((tau, accepted.length(), mean, ucb))
    }
  }
  Ok(out)
}

// =============================================================================
// 4. 比較原理
// =============================================================================

///|
/// Metzler 矩陣判定：非對角元全部非負。
pub fn is_metzler(a : @rt.Mat, tol : Double) -> Bool {
  if a.rows != a.cols {
    return false
  }
  for i = 0; i < a.rows; i = i + 1 {
    for j = 0; j < a.cols; j = j + 1 {
      if i != j && a.at(i, j) < -tol {
        return false
      }
    }
  }
  true
}

///|
/// 矩陣是否全部非負。
pub fn mat_nonneg(a : @rt.Mat, tol : Double) -> Bool {
  for v in a.data {
    if v < -tol {
      return false
    }
  }
  true
}

///|
/// 離散比較原理：若 `W` Metzler 且 `I+dt W ≥ 0`，
/// 則 `V_k ≤ (I+dtW)^k V_0`（逐分量）。
pub fn discrete_comparison_bound(
  w : @rt.Mat,
  v0 : Array[Double],
  dt : Double,
  steps : Int32,
) -> Result[Array[Array[Double]], String] {
  let n = w.rows
  if n != w.cols || v0.length() != n {
    return Err("比較系統維度不一致")
  }
  let m = @rt.Mat::identity(n)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      m.set(i, j, m.at(i, j) + dt * w.at(i, j))
    }
  }
  if !mat_nonneg(m, 1.0e-12) {
    return Err("I+dtW 有負元素，不能做單調比較")
  }
  let out : Array[Array[Double]] = [v0.copy()]
  let mut v = v0.copy()
  for k = 0; k < steps; k = k + 1 {
    v = match @rt.mat_vec_mul(m, v) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    out.push(v.copy())
  }
  Ok(out)
}

///|
/// 連續比較原理的矩陣指數路徑（Metzler ⇒ `e^{Wt} ≥ 0`）。
pub fn continuous_comparison_bound(
  w : @rt.Mat,
  v0 : Array[Double],
  t : Double,
) -> Result[Array[Double], String] {
  if !is_metzler(w, 1.0e-12) {
    return Err("W 非 Metzler，不能由比較原理保序")
  }
  let e = match mat_exp(mat_scale(w, t)) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  if !mat_nonneg(e, 1.0e-9) {
    return Err("e^{Wt} 出現負元素，違反 Metzler 理論")
  }
  @rt.mat_vec_mul(e, v0)
}

// =============================================================================
// 5. 有限布林格與 Knaster–Tarski 單調不動點組合子
// =============================================================================

///|
/// 檢查兩個布林狀態集是否逐點相等。
pub fn boolset_eq(a : Array[Bool], b : Array[Bool]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i = 0; i < a.length(); i = i + 1 {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

///|
/// 有限布林格上之最小不動點組合子 `lfp(step)`：由 `init`（通常為 `⊥` 或種子集）單調聯集展開至穩定。
/// 回傳 `(不動點集合, 迭代步數, 是否在 max_iter 內收斂)`。
pub fn boolset_lfp(
  init : Array[Bool],
  step : (Array[Bool]) -> Array[Bool],
  max_iter : Int32,
) -> (Array[Bool], Int32, Bool) {
  let n = init.length()
  let mut cur = init.copy()
  let mut it = 0
  while it < max_iter {
    let nxt = step(cur)
    let merged = Array::make(n, false)
    for i = 0; i < n; i = i + 1 {
      merged[i] = cur[i] || nxt[i]
    }
    it = it + 1
    if boolset_eq(merged, cur) {
      return (merged, it, true)
    }
    cur = merged
  }
  (cur, it, false)
}

///|
/// 有限布林格上之最大不動點組合子 `gfp(step)`：由 `init`（通常為 `⊤` 或安全集）單調交集收縮至穩定。
/// 回傳 `(不動點集合, 迭代步數, 是否在 max_iter 內收斂)`。
pub fn boolset_gfp(
  init : Array[Bool],
  step : (Array[Bool]) -> Array[Bool],
  max_iter : Int32,
) -> (Array[Bool], Int32, Bool) {
  let n = init.length()
  let mut cur = init.copy()
  let mut it = 0
  while it < max_iter {
    let nxt = step(cur)
    let shrunk = Array::make(n, false)
    for i = 0; i < n; i = i + 1 {
      shrunk[i] = cur[i] && nxt[i]
    }
    it = it + 1
    if boolset_eq(shrunk, cur) {
      return (shrunk, it, true)
    }
    cur = shrunk
  }
  (cur, it, false)
}

///|
/// 將長度 `≤ 64` 的 `Array[Bool]` 轉為 `UInt64` 位元遮罩（格同構映射）。
pub fn boolset_to_mask(s : Array[Bool]) -> UInt64 {
  let limit = if s.length() < 64 { s.length() } else { 64 }
  let mut mask : UInt64 = 0UL
  for i = 0; i < limit; i = i + 1 {
    if s[i] {
      mask = mask | (1UL << i)
    }
  }
  mask
}

///|
/// 將 `UInt64` 位元遮罩轉為長度 `n` 的 `Array[Bool]`（格同構逆映射）。
pub fn mask_to_boolset(mask : UInt64, n : Int32) -> Array[Bool] {
  let out = Array::make(n, false)
  let limit = if n < 64 { n } else { 64 }
  for i = 0; i < limit; i = i + 1 {
    if ((mask >> i) & 1UL) != 0UL {
      out[i] = true
    }
  }
  out
}
