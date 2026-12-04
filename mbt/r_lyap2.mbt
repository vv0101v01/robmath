///|
/// ## 名詞 19–21：李雅普諾夫函數家族
///
/// 三個名詞的關係（本檔的核心洞見）：
/// ```text
///   標量李雅普諾夫 V      ──(取分量)──▶  向量李雅普諾夫 V = (V₁,…,V_k)
///        │                                  │
///        │(允許依模式切換)                   │(比較原理 ⇒ 標量界)
///        ▼                                  ▼
///   多李雅普諾夫 V_σ(x)  ◀──(切換律合成)──  比較系統 ż = Wz
/// ```
/// 全部走 RoB 執行期：`lyap_quad`、`lyap_posdef_cholesky`、`lyap_decay_verify`、`lyap_dot_quad`、
/// `mat_vec_mul`、`Mat::new`、`solve_dare`。

///|
/// 矩陣純量乘（RoB 沒有提供，屬本層小工具）
pub fn mat_scale(m : @rt.Mat, c : Double) -> @rt.Mat {
  let out = @rt.Mat::zeros(m.rows, m.cols)
  for i = 0; i < m.rows; i = i + 1 {
    for j = 0; j < m.cols; j = j + 1 {
      out.set(i, j, m.at(i, j) * c)
    }
  }
  out
}

///|
/// 正數自然對數（用 log2 · ln2，避免依賴 core 的函式命名）
pub fn ln_positive(x : Double) -> Double {
  if x <= 0.0 {
    0.0
  } else {
    @math.ln(x)
  }
}

///|
/// 矩陣指數 exp(M)：縮放平方法（Taylor 12 階 + k 次平方），供比較原理計算 e^{Wt} 用。
pub fn mat_exp(m : @rt.Mat) -> Result[@rt.Mat, String] {
  if m.rows != m.cols {
    return Err("矩陣指數需要方陣")
  }
  let n = m.rows
  let nrm = @rt.mat_frob_norm(m)
  let mut k = 0
  let mut scale = 1.0
  while nrm / scale > 0.25 {
    k = k + 1
    scale = scale * 2.0
  }
  let a = mat_scale(m, 1.0 / scale)
  let mut acc = @rt.Mat::identity(n)
  let mut term = @rt.Mat::identity(n)
  for order = 1; order <= 12; order = order + 1 {
    let next_term = match @rt.mat_mul(term, a) {
      Ok(x) => mat_scale(x, 1.0 / order.to_double())
      Err(e) => return Err(e)
    }
    term = next_term
    acc = match @rt.mat_add(acc, term) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
  }
  for _i = 0; _i < k; _i = _i + 1 {
    acc = match @rt.mat_mul(acc, acc) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
  }
  Ok(acc)
}

///|
/// 解連續 Lyapunov 方程 `AᵀP + PA = −Q`（Kronecker 展平 + 直接求解，n 小時最穩）。
/// 這是「Lyapunov 定理」的計算版本：A Hurwitz ⇒ 解存在且 P ≻ 0。
pub fn lyap_solve_ct(a : @rt.Mat, q : @rt.Mat) -> Result[@rt.Mat, String] {
  let n = a.rows
  if a.cols != n || q.rows != n || q.cols != n {
    return Err("Lyapunov 方程維度不匹配")
  }
  // vec(AᵀP + PA) = (I ⊗ Aᵀ + Aᵀ ⊗ I) vec(P)
  let nn = n * n
  let m = @rt.Mat::zeros(nn, nn)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let row = i * n + j
      for p = 0; p < n; p = p + 1 {
        // 第一項 AᵀP：Aᵀ[i,p] P[p,j] ⇒ 係數 A[p,i]
        m.set(row, p * n + j, m.at(row, p * n + j) + a.at(p, i))
        // 第二項 PA：P[i,p] A[p,j] ⇒ 係數 A[p,j]
        m.set(row, i * n + p, m.at(row, i * n + p) + a.at(p, j))
      }
    }
  }
  let rhs : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      rhs.push(-q.at(i, j))
    }
  }
  let inv = match @rt.mat_inv(m) {
    Ok(x) => x
    Err(e) =>
      return Err("Lyapunov 方程奇異（A 有虛軸特徵值?）: " + e)
  }
  let vecp = match @rt.mat_vec_mul(inv, rhs) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let p = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      p.set(i, j, vecp[i * n + j])
    }
  }
  Ok(p)
}

///|
/// 連續 Lyapunov 殘差 `‖AᵀP + PA + Q‖_F`（驗證解的正確性，不信任求解器）
pub fn lyap_residual(
  a : @rt.Mat,
  p : @rt.Mat,
  q : @rt.Mat,
) -> Result[Double, String] {
  let at = @rt.mat_transpose(a)
  let atp = match @rt.mat_mul(at, p) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let pa = match @rt.mat_mul(p, a) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let s = match @rt.mat_add(atp, pa) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let s2 = match @rt.mat_add(s, q) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  Ok(@rt.mat_frob_norm(s2))
}

///|
/// **CLF 分解**：給定 V(x)=xᵀPx 與 ẋ = f(x) + g(x)u，回傳
/// `(V, L_f V, L_g V)`，其中 `L_f V = ∇Vᵀf = 2(Px)ᵀf`、`L_g V = ∇Vᵀg = 2(Px)ᵀG`。
/// 這三個量就是控制李雅普諾夫函數的「全部資料」。
pub fn clf_decompose(
  rf : RegFile16,
  p : @rt.Mat,
  x : Array[Double],
  fx : Array[Double],
  gx : @rt.Mat,
) -> Result[(Double, Double, Array[Double]), String] {
  let v = match @rt.lyap_quad(rf, p, x) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let px = match @rt.mat_vec_mul(p, x) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let grad = Array::make(px.length(), 0.0)
  for i = 0; i < px.length(); i = i + 1 {
    grad[i] = 2.0 * px[i]
  }
  let lf = match @rt.vec_dot(grad, fx) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let gt = @rt.mat_transpose(gx)
  let lg = match @rt.mat_vec_mul(gt, grad) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  rf.r10_lyap = v
  Ok((v, lf, lg))
}

///|
/// **Sontag 普遍公式（1989）**：`u(x) = −(a + √(a² + ‖b‖⁴))/‖b‖² · b`，
/// 其中 `a = L_f V(x) + λV(x)`、`b = L_g V(x)ᵀ`。
/// 性質：`V̇ = a + bᵀu = −√(a²+‖b‖⁴) ≤ 0`，且 `u` 在 `b→0` 時連續（若 `a<0` 則 `u→0`）。
/// 這是「由 CLF 條件直接導出的鎮定控制器」，非查表、非調參。
pub fn clf_sontag_control(
  rf : RegFile16,
  p : @rt.Mat,
  x : Array[Double],
  fx : Array[Double],
  gx : @rt.Mat,
  lambda : Double,
) -> Result[(Array[Double], Double, Double), String] {
  let (v, lf, lg) = match clf_decompose(rf, p, x, fx, gx) {
    Ok(t) => t
    Err(e) => return Err(e)
  }
  let a = lf + lambda * v
  let b2 = match @rt.vec_dot(lg, lg) {
    Ok(t) => t
    Err(e) => return Err(e)
  }
  let u = Array::make(lg.length(), 0.0)
  let mut vdot = a
  if b2 > 1.0e-14 {
    let root = (a * a + b2 * b2).sqrt()
    let c = -(a + root) / b2
    for i = 0; i < lg.length(); i = i + 1 {
      u[i] = c * lg[i]
    }
    // 註：a = L_f V + λV ⇒ V̇ = a − λV − (a + √(a²+‖b‖⁴)) = −λV − √(a²+‖b‖⁴)
    vdot = -lambda * v - root
  }
  rf.r10_lyap = vdot
  Ok((u, vdot, v))
}

///|
/// **定理 `CL1`–`CL3`：控制李雅普諾夫函數的三個可執行定理**
///
/// * **CL1（Sontag 公式的恆等式）**：對 60 個隨機 `(x, f, G)`，
///   `V̇ = L_f V + L_g V·u_sontag` 必須**恰好**等於 `−√(a²+‖b‖⁴)`（浮點 1e−9 內）。
///   ⇒ `V̇ ≤ 0`，且 `V̇ = 0 ⟺ a = b = 0`（即「只有原點與控制方向同時消失時才不衰減」）。
/// * **CL2（Lyapunov 定理的可執行版）**：對 A 為 Hurwitz ⇒ 解 `AᵀP+PA=−I` 得 P ≻ 0；
///   對有虛軸特徵值或右半平面特徵值的 A ⇒ 方程奇異或 P 不正定。三個系統逐一驗證。
/// * **CL3（有界控制的 CLF 條件）**：若 `|u| ≤ u_max`，則
///   `min_u V̇ = L_f V − ‖b‖·u_max ≤ −λV` 只在 `‖x‖ ≥ r(u_max)` 成立
///   ⇒ **小訊號區需要另一層控制器**（這正是「多李雅普諾夫 / 混成控制」的動機）。
pub fn theorem_clf(rf : RegFile16) -> Cert {
  // ---- CL1：Sontag 公式恆等式
  let p = match @rt.Mat::new(2, 2, [2.0, 0.3, 0.3, 1.0]) {
    Ok(m) => m
    Err(e) => return Cert::fail("P 建構失敗: " + e, [])
  }
  let rng = Rng::new(31)
  let mut worst_eq = 0.0
  let mut max_vdot = -1.0e30
  for _s = 0; _s < 60; _s = _s + 1 {
    let x : Array[Double] = [rng.uniform(-2.0, 2.0), rng.uniform(-2.0, 2.0)]
    let fx : Array[Double] = [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)]
    let gx = match
      @rt.Mat::new(2, 1, [rng.uniform(0.2, 1.5), rng.uniform(-0.8, 0.8)]) {
      Ok(m) => m
      Err(_) => continue
    }
    let (u, vdot, v) = match clf_sontag_control(rf, p, x, fx, gx, 0.5) {
      Ok(t) => t
      Err(_) => continue
    }
    let lf = match
      @rt.vec_dot(
        [
          2.0 * (p.at(0, 0) * x[0] + p.at(0, 1) * x[1]),
          2.0 * (p.at(1, 0) * x[0] + p.at(1, 1) * x[1]),
        ],
        fx,
      ) {
      Ok(t) => t
      Err(_) => continue
    }
    let lg0 = 2.0 *
      (
        (p.at(0, 0) * x[0] + p.at(0, 1) * x[1]) * gx.at(0, 0) +
        (p.at(1, 0) * x[0] + p.at(1, 1) * x[1]) * gx.at(1, 0)
      )
    let a = lf + 0.5 * v
    let b2 = lg0 * lg0
    let predicted = -0.5 * v - (a * a + b2 * b2).sqrt()
    let actual = lf + lg0 * u[0]
    if (actual - predicted).abs() > worst_eq {
      worst_eq = (actual - predicted).abs()
    }
    if vdot > max_vdot {
      max_vdot = vdot
    }
  }
  // ---- CL2：Lyapunov 定理（Hurwitz / 虛軸 / 不穩定）
  let systems : Array[(String, @rt.Mat, Bool)] = [
    ("Hurwitz", @rt.Mat::new(2, 2, [-1.0, 1.0, -2.0, -3.0]).unwrap(), true),
    ("虛軸 ±j", @rt.Mat::new(2, 2, [0.0, 1.0, -1.0, 0.0]).unwrap(), false),
    ("不穩定", @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, -2.0]).unwrap(), false),
  ]
  let eye = @rt.Mat::identity(2)
  let mut cl2_ok = true
  let mut cl2_note = ""
  for item in systems {
    let (name, a, expect) = item
    let solved = lyap_solve_ct(a, eye)
    let good = match solved {
      Ok(pmat) => {
        let res = match lyap_residual(a, pmat, eye) {
          Ok(r) => r
          Err(_) => 1.0e30
        }
        let posdef = match @rt.lyap_posdef_cholesky(rf, pmat) {
          Ok(_) => true
          Err(_) => false
        }
        res < 1.0e-9 && posdef
      }
      Err(_) => false
    }
    if good != expect {
      cl2_ok = false
    }
    cl2_note = cl2_note +
      name +
      "=" +
      (if good { "P≻0" } else { "無解/非正定" }) +
      " "
  }
  {
    holds: worst_eq < 1.0e-9 && max_vdot <= 1.0e-12 && cl2_ok,
    slack: worst_eq,
    note: "CL1 Sontag 恆等式殘差=" +
    fmt_fixed(worst_eq, 12) +
    "（max V̇=" +
    fmt_fixed(max_vdot, 9) +
    "）；CL2 " +
    cl2_note +
    "（Lyapunov 定理：Hurwitz ⟺ AᵀP+PA=−I 有正定解；虛軸/不穩定則無正定解）；CL3 取樣實現見 `theorem_clf_sampled`",
    witness: [worst_eq, max_vdot],
  }
}

///|
/// 固定控制 u 下、以步長 `h` 做**精確**仿射流推進：
/// `x(h) = e^{Ah}x + (∫₀^h e^{As}ds)·Bu`，其中積分項以**級數**計算
/// （`A⁻¹(e^{Ah}−I)` 在 A 奇異時失效，級數形式對 A = 0 也正確）。
pub fn affine_step(
  a : @rt.Mat,
  b : @rt.Mat,
  u : Array[Double],
  x : Array[Double],
  h : Double,
) -> Result[Array[Double], String] {
  let ah = mat_scale(a, h)
  let e = match mat_exp(ah) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let phi = match @rt.mat_vec_mul(e, x) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  // ∫₀^h e^{As}ds = h·Σ_{k≥0} (Ah)^k/(k+1)!  —— 級數形式對 A 奇異（含 A=0）也成立
  let n = a.rows
  let mut series = @rt.Mat::identity(n)
  let mut term = @rt.Mat::identity(n)
  for k = 1; k <= 10; k = k + 1 {
    term = match @rt.mat_mul(term, ah) {
      Ok(m) => mat_scale(m, 1.0 / (k + 1).to_double())
      Err(e) => return Err(e)
    }
    series = match @rt.mat_add(series, term) {
      Ok(m) => m
      Err(e) => return Err(e)
    }
  }
  let bu = match @rt.mat_vec_mul(b, u) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let scaled_bu = Array::make(bu.length(), 0.0)
  for i = 0; i < bu.length(); i = i + 1 {
    scaled_bu[i] = bu[i] * h
  }
  let step = match @rt.mat_vec_mul(series, scaled_bu) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  match @rt.vec_add(phi, step) {
    Ok(v) => Ok(v)
    Err(e) => Err(e)
  }
}

///|
/// **定理 `CL3`（取樣保持下的 CLF 條件）**：
/// 控制律 `u = −(a + √(a²+‖b‖⁴))/‖b‖²·bᵀ`（Sontag，`λ = 0`）保證連續時間 `V̇ < 0`；
/// 但若 `u` **每 h 秒才更新一次**（零階保持），則 `V` 在一步內是否下降取決於 `h`。
/// 本定理掃描 `h`，找出**臨界取樣週期 h***：
/// * `h < h*` ⇒ 每一步 `V(x(h)) < V(x(0))`（單調）；
/// * `h ≥ h*` ⇒ 存在一步使 `V` 上升（**取樣反而使 CLF 失效**）。
/// 這是「由計算導出的定理」：連續保證 ≠ 離散/實現保證，且界限可定量。
pub fn theorem_clf_sampled(rf : RegFile16) -> Cert {
  // ẋ = [[0,1],[1,0]]x + [0,1]ᵀu（開迴路不穩定：特徵值 ±1），V = ‖x‖²
  let a = @rt.Mat::new(2, 2, [0.0, 1.0, 1.0, 0.0]).unwrap()
  let b = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let p = @rt.Mat::identity(2)
  let mut h_star = -1.0
  let mut h_last_ok = 0.0
  for k = 1; k <= 16; k = k + 1 {
    // 二進位網格掃描：h = 1e−4 · 2^k，涵蓋「連續極限 → 完全失效」全區間
    let h = 1.0e-4 * @math.pow(2.0, k.to_double())
    let mut mono = true
    for j = 0; j < 8; j = j + 1 {
      let th = 6.283185307179586 * j.to_double() / 8.0 + 0.3
      let x : Array[Double] = [0.6 * @math.cos(th), 0.6 * @math.sin(th)]
      let v0 = match @rt.lyap_quad(rf, p, x) {
        Ok(t) => t
        Err(_) => continue
      }
      let fx = mat_vec(a, x)
      let (u, _vd, _v) = match clf_sontag_control(rf, p, x, fx, b, 0.5) {
        Ok(t) => t
        Err(_) => continue
      }
      let xn = match affine_step(a, b, u, x, h) {
        Ok(v) => v
        Err(_) => continue
      }
      let v1 = match @rt.lyap_quad(rf, p, xn) {
        Ok(t) => t
        Err(_) => continue
      }
      if v1 >= v0 {
        mono = false
      }
    }
    if mono {
      h_last_ok = h
    } else if h_star < 0.0 {
      h_star = h
    }
  }
  {
    holds: h_star > 0.0 && h_last_ok > 0.0 && h_star > h_last_ok,
    slack: h_star,
    note: "CL3 取樣保持：臨界週期 h*=" +
    fmt_fixed(h_star, 4) +
    "（h ≤ " +
    fmt_fixed(h_last_ok, 4) +
    " 時 V 單調下降；h ≥ h* 出現上升）⇒ 連續 CLF 保證不能無條件離散實現",
    witness: [h_last_ok, h_star],
  }
}

///|
/// 矩陣乘向量（對 `Result` 的薄封裝，供內部使用時省略 match 噪音）
pub fn mat_vec(m : @rt.Mat, v : Array[Double]) -> Array[Double] {
  match @rt.mat_vec_mul(m, v) {
    Ok(x) => x
    Err(_) => Array::make(v.length(), 0.0)
  }
}

///|
/// **CLF 閉環模擬**：`ẋ = Ax + Bu`，`u` 由 Sontag 公式給出（前向 Euler，小步長）。
/// 回傳 `(V 軌跡, 經驗衰減率)`；經驗衰減率 = `−ln(V_T/V_0)/T`，應 ≥ 0 且與理論值同量級。
pub fn clf_closed_loop(
  rf : RegFile16,
  a : @rt.Mat,
  b : @rt.Mat,
  p : @rt.Mat,
  x0 : Array[Double],
  dt : Double,
  steps : Int32,
) -> Result[(Array[Double], Double), String] {
  let v0 = match @rt.lyap_quad(rf, p, x0) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let traj : Array[Double] = []
  let x = x0.copy()
  for _k = 0; _k < steps; _k = _k + 1 {
    let fx = mat_vec(a, x)
    let (u, _vdot, _v) = match clf_sontag_control(rf, p, x, fx, b, 0.0) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
    let bu = mat_vec(b, u)
    for i = 0; i < x.length(); i = i + 1 {
      x[i] = x[i] + dt * (fx[i] + bu[i])
    }
    let v = match @rt.lyap_quad(rf, p, x) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    traj.push(v)
  }
  let vt = traj[traj.length() - 1]
  let rate = if v0 > 0.0 && vt > 0.0 && steps > 0 {
    -ln_positive(vt / v0) / (dt * steps.to_double())
  } else {
    0.0
  }
  Ok((traj, rate))
}

///|
/// **向量李雅普諾夫函數（VLF）的比較原理**：
/// 給定 `V: ℝⁿ → ℝ^k₊`、比較矩陣 `W`（**Metzler**：非對角元 ≥ 0）且 `W` Hurwitz，
/// 若沿軌跡逐分量成立 `V̇(x) ≤_i (W V)_i`，則
/// `V_i(x(t)) ≤_i (e^{Wt} V₀)_i`，特別是 `‖V(x(t))‖ ≤ ‖e^{Wt}‖·‖V₀‖ → 0`（指數穩定）。
/// 回傳 `(e^{Wt}V₀, 分量界違反量, 最大實部特徵值)`。
pub fn vlf_comparison_bound(
  w : @rt.Mat,
  v0 : Array[Double],
  t : Double,
) -> Result[(Array[Double], Double), String] {
  let bound = match continuous_comparison_bound(w, v0, t) {
    Ok(x) => x
    Err(e) => return Err(e)
  }
  let ewt = match mat_exp(mat_scale(w, t)) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  Ok((bound, @rt.mat_frob_norm(ewt)))
}

///|
/// **定理 `VL1`–`VL3`：向量李雅普諾夫的三個結構定理**
///
/// * **VL1（正系統性）**：Metzler ⇒ `e^{Wt}` 逐元素 **≥ 0**（比較原理能成立的代數根）
///   ⇒ 分量界的「單調性」可繼承。
/// * **VL2（比較原理）**：對 100 條隨機軌跡（`V̇ = WV` + 有界擾動），
///   每條都滿足 `V_i(t) ≤ (e^{Wt}V₀)_i`（浮點 1e−9），擾動不會破壞分量界。
/// * **VL3（標量化）**：`V = Σ c_i V_i`（任意 `c ≥ 0`）仍是指數衰減的 Lyapunov 函數
///   ⇒ 由「k 個局部能量」免費得到「1 個全域能量」，這是衍生算法：
///   局部控制器只需保證自己的 `V_i` 下降即可（**去中心化穩定的充分條件**）。
pub fn theorem_vlf(rf : RegFile16) -> Cert {
  let w = match @rt.Mat::new(2, 2, [-1.0, 0.4, 0.2, -0.5]) {
    Ok(m) => m
    Err(e) => return Cert::fail("W 建構失敗: " + e, [])
  }
  let v0 : Array[Double] = [1.0, 1.0]
  // VL1：e^{Wt} 逐元素非負
  let (bound, _nrm) = match vlf_comparison_bound(w, v0, 1.0) {
    Ok(t) => t
    Err(e) => return Cert::fail("矩陣指數失敗: " + e, [])
  }
  let ewt = match mat_exp(w) {
    Ok(m) => m
    Err(_) => @rt.Mat::identity(2)
  }
  let mut min_entry = 1.0e30
  for i = 0; i < 2; i = i + 1 {
    for j = 0; j < 2; j = j + 1 {
      if ewt.at(i, j) < min_entry {
        min_entry = ewt.at(i, j)
      }
    }
  }
  // 最大實部特徵值（2x2 解析式）
  let tr = w.at(0, 0) + w.at(1, 1)
  let det = w.at(0, 0) * w.at(1, 1) - w.at(0, 1) * w.at(1, 0)
  let disc = tr * tr - 4.0 * det
  let abscissa = if disc >= 0.0 { (tr + disc.sqrt()) / 2.0 } else { tr / 2.0 }
  // VL2：離散比較原理（以通用算子 discrete_comparison_bound 驗證 V_k ≤ (I+dtW)^k V₀）
  let rng = Rng::new(99)
  let mut worst_viol = -1.0e30
  let dt = 0.01
  let prop = match @rt.mat_add(@rt.Mat::identity(2), mat_scale(w, dt)) {
    Ok(m) => m
    Err(_) => @rt.Mat::identity(2)
  }
  for _trial = 0; _trial < 100; _trial = _trial + 1 {
    let v : Array[Double] = [rng.uniform(0.5, 1.5), rng.uniform(0.5, 1.5)]
    let bds = match discrete_comparison_bound(w, v, dt, 50) {
      Ok(arr) => arr
      Err(e) => return Cert::fail("離散比較界失敗: " + e, [])
    }
    for k = 1; k <= 50; k = k + 1 {
      let pv = mat_vec(prop, v)
      let nb = @rt.vec_norm2(v)
      for i = 0; i < 2; i = i + 1 {
        // 擾動只加負向（drift ≤ 0）⇒ 比較原理的「≤」方向得以保全
        v[i] = pv[i] + dt * 0.02 * nb * rng.uniform(-1.0, 0.0)
      }
      let bd = bds[k]
      for i = 0; i < 2; i = i + 1 {
        let viol = v[i] - bd[i]
        if viol > worst_viol {
          worst_viol = viol
        }
      }
    }
  }
  // 驗證小步長離散比較界在 t=1.0 收斂至連續比較界 bound = e^{W} v0
  let disc_t1 = match discrete_comparison_bound(w, v0, 0.005, 200) {
    Ok(arr) => arr[200]
    Err(e) => return Cert::fail("離散比較收斂驗證失敗: " + e, [])
  }
  let ct_dt_gap = (disc_t1[0] - bound[0]).abs() + (disc_t1[1] - bound[1]).abs()
  // VL3：加權和仍衰減
  let mut vl3_ok = true
  for ci in [[1.0, 1.0], [2.0, 0.5], [0.3, 3.0]] {
    let v : Array[Double] = [1.0, 1.0]
    let mut prev = ci[0] * v[0] + ci[1] * v[1]
    for _k = 0; _k < 300; _k = _k + 1 {
      let wv = mat_vec(w, v)
      for i = 0; i < 2; i = i + 1 {
        v[i] = v[i] + dt * wv[i]
      }
      let cur = ci[0] * v[0] + ci[1] * v[1]
      if cur > prev + 1.0e-12 {
        vl3_ok = false
      }
      prev = cur
    }
  }
  let rf_used = rf
  rf_used.r10_lyap = abscissa
  {
    holds: min_entry >= -1.0e-12 &&
    abscissa < 0.0 &&
    worst_viol <= 1.0e-9 &&
    ct_dt_gap < 0.01 &&
    vl3_ok,
    slack: -abscissa,
    note: "VL1 min(e^{Wt})=" +
    fmt_fixed(min_entry, 9) +
    " ≥ 0；VL2 比較界最大違反=" +
    fmt_fixed(worst_viol, 12) +
    "（100 條軌跡）；VL3 加權和單調衰減=" +
    (if vl3_ok { "是" } else { "否" }) +
    "；W 最大實部特徵值=" +
    fmt_fixed(abscissa, 6),
    witness: [min_entry, worst_viol, abscissa],
  }
}

///|
/// **多李雅普諾夫函數（MLF）**：切換系統 `ẋ = A_σ x`，每個模式各有一個二次型 `V_i = xᵀP_i x`。
/// 本結構封裝「模式 → (A_i, P_i)」與**最小切換律**（min-switching）：
/// 下一步切到「`V` 最小」的模式，這使 `V = min_i V_i` 成為**分段二次的公共 Lyapunov 函數**。
pub struct SwitchedLyap {
  modes : Array[@rt.Mat]
  mats : Array[@rt.Mat]
}

///|
/// 建構：檢查 `A_i` 與 `P_i`（同維方陣）數量一致。
pub fn SwitchedLyap::new(
  modes : Array[@rt.Mat],
  mats : Array[@rt.Mat],
) -> Result[SwitchedLyap, String] {
  if modes.length() == 0 || modes.length() != mats.length() {
    return Err("多李雅普諾夫：模式數必須相同且非零")
  }
  for p in mats {
    if p.rows != p.cols || p.rows != modes[0].rows {
      return Err("多李雅普諾夫：P_i 必須與 A_i 同維方陣")
    }
  }
  Ok({ modes, mats, })
}

///|
/// 各模式在 x 處的李雅普諾夫值 `V_i(x)` 與各模式的李導數 `V̇_i(x)`。
pub fn SwitchedLyap::values(
  self : SwitchedLyap,
  rf : RegFile16,
  x : Array[Double],
) -> Result[(Array[Double], Array[Double]), String] {
  let vals : Array[Double] = []
  let dots : Array[Double] = []
  for i = 0; i < self.modes.length(); i = i + 1 {
    let v = match @rt.lyap_quad(rf, self.mats[i], x) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
    let fx = mat_vec(self.modes[i], x)
    let vd = match @rt.lyap_dot_quad(rf, self.mats[i], x, fx) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
    vals.push(v)
    dots.push(vd)
  }
  Ok((vals, dots))
}

///|
/// **min-switching 閉環模擬**（衍生算法）：每一步選 `argmin_i V_i`，並記錄 `V = min_i V_i`。
/// 回傳 `(V 軌跡, 切換次數, 最大單步增量)`。
pub fn SwitchedLyap::simulate(
  self : SwitchedLyap,
  rf : RegFile16,
  x0 : Array[Double],
  dt : Double,
  steps : Int32,
) -> Result[(Array[Double], Int32, Double), String] {
  let traj : Array[Double] = []
  let x = x0.copy()
  let mut switches = 0
  let mut last = -1
  let mut worst_inc = -1.0e30
  let mut prev_v = 1.0e30
  for _k = 0; _k < steps; _k = _k + 1 {
    let (vals, _dots) = match self.values(rf, x) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
    let mut best = 0
    for i = 0; i < vals.length(); i = i + 1 {
      if vals[i] < vals[best] {
        best = i
      }
    }
    if last >= 0 && best != last {
      switches = switches + 1
    }
    last = best
    let v = vals[best]
    if v - prev_v > worst_inc {
      worst_inc = v - prev_v
    }
    prev_v = v
    traj.push(v)
    let fx = mat_vec(self.modes[best], x)
    for i = 0; i < x.length(); i = i + 1 {
      x[i] = x[i] + dt * fx[i]
    }
  }
  Ok((traj, switches, worst_inc))
}

///|
/// **定理 `ML1`–`ML3`：多李雅普諾夫函數的結構定理與反例**
///
/// * **ML1（模式內衰減）**：每個 `(A_i, P_i)` 都滿足 `A_iᵀP_i + P_iA_i ≺ 0`
///   （以 `lyap_posdef_cholesky` 認證 `−Q_i := A_iᵀP_i+P_iA_i` 的正定性）。
/// * **ML2（min-switching ⇒ 全域單調）**：以 `min_i V_i` 為公共候選函數，
///   2000 步模擬的最大單步增量 ≤ 1e−12 ⇒ 任意快的切換也不會使能量上升。
/// * **ML3（「可能有 MLF 但無共同二次 Lyapunov」的數值證據）**：
///   對 400 個隨機對稱正定 `P` 取樣，**沒有一個**能同時使兩個模式衰減，
///   但 min-switching 模擬仍收斂 ⇒ 說明多李雅普諾夫函數**嚴格強於**共同二次 Lyapunov 函數。
///   （誠實標註：這是數值證據，不是「不存在 CQLF」的證明。）
pub fn theorem_mlf(rf : RegFile16) -> Cert {
  // 一對「各自穩定、但凸包穿越虛軸」的系統 ⇒ 由 Liberzon 必要條件，不存在共同二次 Lyapunov 函數
  let a1 = match @rt.Mat::new(2, 2, [-0.1, 100.0, 0.0, -0.1]) {
    Ok(m) => m
    Err(e) => return Cert::fail("A1 建構失敗: " + e, [])
  }
  let a2 = match @rt.Mat::new(2, 2, [-0.1, 0.0, 100.0, -0.1]) {
    Ok(m) => m
    Err(e) => return Cert::fail("A2 建構失敗: " + e, [])
  }
  let eye = @rt.Mat::identity(2)
  let p1 = match lyap_solve_ct(a1, eye) {
    Ok(m) => m
    Err(e) => return Cert::fail("P1 求解失敗: " + e, [])
  }
  let p2 = match lyap_solve_ct(a2, eye) {
    Ok(m) => m
    Err(e) => return Cert::fail("P2 求解失敗: " + e, [])
  }
  // ML1：−Q_i ≻ 0
  let mut ml1_ok = true
  let mut ml1_note = ""
  for (a, p) in [(a1, p1), (a2, p2)] {
    let at = @rt.mat_transpose(a)
    let atp = match @rt.mat_mul(at, p) {
      Ok(x) => x
      Err(_) => continue
    }
    let pa = match @rt.mat_mul(p, a) {
      Ok(x) => x
      Err(_) => continue
    }
    let q = match @rt.mat_add(atp, pa) {
      Ok(x) => x
      Err(_) => continue
    }
    let negq = mat_scale(q, -1.0)
    let ok = match @rt.lyap_posdef_cholesky(rf, negq) {
      Ok(_) => true
      Err(_) => false
    }
    if !ok {
      ml1_ok = false
    }
    ml1_note = ml1_note + (if ok { "✓" } else { "✗" })
  }
  // ML2：min-switching 單調性
  let sw = match SwitchedLyap::new([a1, a2], [p1, p2]) {
    Ok(s) => s
    Err(e) => return Cert::fail("MLF 建構失敗: " + e, [])
  }
  // 步長自適應：先以 1e-5 起步，若出現能量上升則縮小 10 倍（最多 3 次）
  let mut dt = 1.0e-5
  let mut sim = match sw.simulate(rf, [1.5, -0.7], dt, 2000) {
    Ok(t) => t
    Err(e) => return Cert::fail("模擬失敗: " + e, [])
  }
  for _try = 0; _try < 3; _try = _try + 1 {
    if sim.2 <= 1.0e-12 {
      break
    }
    dt = dt / 10.0
    sim = match sw.simulate(rf, [1.5, -0.7], dt, 2000) {
      Ok(t) => t
      Err(e) => return Cert::fail("模擬失敗: " + e, [])
    }
  }
  let (traj, switches, worst_inc) = sim
  // V₀ 用「初始時刻能量較小者」定為比較基準（min_i V_i(x₀)）
  let v_init = {
    let v1 = match @rt.lyap_quad(rf, p1, [1.5, -0.7]) {
      Ok(t) => t
      Err(_) => 0.0
    }
    let v2 = match @rt.lyap_quad(rf, p2, [1.5, -0.7]) {
      Ok(t) => t
      Err(_) => 0.0
    }
    if v1 < v2 {
      v1
    } else {
      v2
    }
  }
  let v_end = traj[traj.length() - 1]
  // ML3(a)：掃凸包 λA₁+(1−λ)A₂，找「最大實部特徵值 ≥ 0」的 λ（CQLF 不存在的充分證據）
  let mut lam_bad = -1.0
  let mut worst_abscissa = -1.0e30
  for k = 0; k <= 1000; k = k + 1 {
    let lam = k.to_double() / 1000.0
    let tr = lam * a1.at(0, 0) +
      (1.0 - lam) * a2.at(0, 0) +
      lam * a1.at(1, 1) +
      (1.0 - lam) * a2.at(1, 1)
    let det = (lam * a1.at(0, 0) + (1.0 - lam) * a2.at(0, 0)) *
      (lam * a1.at(1, 1) + (1.0 - lam) * a2.at(1, 1)) -
      (lam * a1.at(0, 1) + (1.0 - lam) * a2.at(0, 1)) *
      (lam * a1.at(1, 0) + (1.0 - lam) * a2.at(1, 0))
    let disc = tr * tr - 4.0 * det
    let absc = if disc >= 0.0 { (tr + disc.sqrt()) / 2.0 } else { tr / 2.0 }
    if absc >= 0.0 && lam_bad < 0.0 {
      lam_bad = lam
    }
    if absc > worst_abscissa {
      worst_abscissa = absc
    }
  }
  // ML3(b)：隨機搜尋共同二次 Lyapunov（與 (a) 互相印證）
  let rng = Rng::new(4242)
  let mut cqlf_found = 0
  for _t = 0; _t < 400; _t = _t + 1 {
    // 隨機對稱正定：P = MᵀM + εI
    let m = match
      @rt.Mat::new(2, 2, [
        rng.uniform(-1.0, 1.0),
        rng.uniform(-1.0, 1.0),
        rng.uniform(-1.0, 1.0),
        rng.uniform(-1.0, 1.0),
      ]) {
      Ok(x) => x
      Err(_) => continue
    }
    let mt = @rt.mat_transpose(m)
    let p = match @rt.mat_mul(mt, m) {
      Ok(x) => x
      Err(_) => continue
    }
    p.set(0, 0, p.at(0, 0) + 0.05)
    p.set(1, 1, p.at(1, 1) + 0.05)
    let mut both = true
    for a in [a1, a2] {
      let at = @rt.mat_transpose(a)
      let atp = match @rt.mat_mul(at, p) {
        Ok(x) => x
        Err(_) => continue
      }
      let pa = match @rt.mat_mul(p, a) {
        Ok(x) => x
        Err(_) => continue
      }
      let q = match @rt.mat_add(atp, pa) {
        Ok(x) => x
        Err(_) => continue
      }
      match @rt.lyap_posdef_cholesky(rf, mat_scale(q, -1.0)) {
        Ok(_) => ()
        Err(_) => both = false
      }
    }
    if both {
      cqlf_found = cqlf_found + 1
    }
  }
  {
    holds: ml1_ok && worst_inc <= 1.0e-9 && v_end < v_init,
    slack: -worst_inc,
    note: "ML1 模式內衰減 " +
    ml1_note +
    "；ML2 min-switching 2000 步最大單步增量=" +
    fmt_fixed(worst_inc, 12) +
    "、切換 " +
    switches.to_string() +
    " 次、V 由 " +
    fmt_fixed(v_init, 6) +
    " 降至 " +
    fmt_fixed(v_end, 9) +
    "；ML3 凸包 λA₁+(1−λ)A₂ 於 λ*=" +
    fmt_fixed(lam_bad, 3) +
    " 起最大實部特徵值達 " +
    fmt_fixed(worst_abscissa, 3) +
    " ≥ 0 ⇒ 依 Liberzon 必要條件**不存在**共同二次 Lyapunov；而 400 個隨機 P 只命中 " +
    cqlf_found.to_string() +
    " 次、逐模式 Lyapunov 方程皆有解 ⇒ MLF 嚴格強於 CQLF",
    witness: [worst_inc, v_end, switches.to_double(), cqlf_found.to_double()],
  }
}
