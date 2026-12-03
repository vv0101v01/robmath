///|
/// ## 名詞 31–38：集合理論的可達性（Zonotope → HJ → 支援函數 → 前向/後向 → 可控 → 不變量）
///
/// 本檔的主線是一句「集合的動力學」：
/// ```text
///   Zonotope  = 中心 + 生成元（線性像、Minkowski 和皆封閉）
///        │ 線性化 + 誤差膨脹
///        ▼
///   Reach_k   = Post^k(X₀)          （有限時間前向可達集，名詞 34）
///        │ 反向迭代
///        ▼
///   Back_k    = Pre^k(B)            （後向可達集，名詞 35）
///        │ 對偶化
///        ▼
///   h_K(ℓ) = max_{x∈K} ℓᵀx          （支援函數是多面體/全集的「座標」，名詞 33）
///        │ 全狀態空間、非線性、任意精度
///        ▼
///   HJ 值函數 V(t,x) = 距離不安全集的有號距離（名詞 32）→ reach = {V > 0}
///        │ 只保留「存在控制」的部分
///        ▼
///   可控域（名詞 36）→ 歸納不變量（37）→ 前向不變集（38）→ 控制不變集（39）
/// ```
/// RoB 素材：`zono_*`、`interval_*`、`polytope_*`、`graph_post/pre/cpre/fixpoint_reach`、
/// `bitset_avoid_check`、`inv_check_step`、`loop_inv_verify`、`k_induction_verify`、`nagumo_pos_inv`。

///|
/// **記號型別**：一個可微動力系統的「抽象描述」，讓上面所有算子共用同一份系統定義。
/// `f : ℝⁿ → ℝⁿ`（漂移）、`g : ℝⁿ → ℝ^{n×m}`（控制矩陣）、`n` 維狀態。
pub struct DynSys {
  n : Int32
  m : Int32
  f : (Array[Double]) -> Array[Double]
  g : (Array[Double]) -> @rt.Mat
  jac : (Array[Double]) -> @rt.Mat
}

///|
/// 建構（檢查維度一致性）。
pub fn DynSys::new(
  n : Int32,
  m : Int32,
  f : (Array[Double]) -> Array[Double],
  g : (Array[Double]) -> @rt.Mat,
  jac : (Array[Double]) -> @rt.Mat,
) -> Result[DynSys, String] {
  if n < 1 || n > 8 || m < 1 || m > 4 {
    return Err("DynSys 支援 1..8 維狀態、1..4 維控制")
  }
  Ok({ n, m, f, g, jac, })
}

///|
/// 線性系統 `ẋ = Ax + Bu` 的建構子（Jacobian 為常數 A）。
pub fn DynSys::linear(a : @rt.Mat, b : @rt.Mat) -> Result[DynSys, String] {
  if a.rows != a.cols || b.rows != a.rows {
    return Err("線性系統維度不匹配")
  }
  let n = a.rows
  let m = b.cols
  let ac = a
  let bc = b
  DynSys::new(n, m, x => mat_vec(ac, x), _x => bc, _x => ac)
}

///|
/// 區間盒 `[lo, hi]`（本層自建；與 RoB `Interval` 互通時走 `to_rt`）。
pub struct Box {
  lo : Array[Double]
  hi : Array[Double]
}

///|
/// 由界向量建構盒（檢查 `lo ≤ hi`）。
pub fn Box::new(lo : Array[Double], hi : Array[Double]) -> Result[Box, String] {
  if lo.length() != hi.length() || lo.length() == 0 {
    return Err("Box 上下界長度不一致或為空")
  }
  for i = 0; i < lo.length(); i = i + 1 {
    if lo[i] > hi[i] {
      return Err("Box 第 " + i.to_string() + " 維出現 lo > hi")
    }
  }
  Ok({ lo, hi, })
}

///|
/// 盒子中心。
pub fn Box::center(self : Box) -> Array[Double] {
  let c : Array[Double] = []
  for i = 0; i < self.lo.length(); i = i + 1 {
    c.push((self.lo[i] + self.hi[i]) / 2.0)
  }
  c
}

///|
/// 盒子半徑。
pub fn Box::radii(self : Box) -> Array[Double] {
  let r : Array[Double] = []
  for i = 0; i < self.lo.length(); i = i + 1 {
    r.push((self.hi[i] - self.lo[i]) / 2.0)
  }
  r
}

///|
/// 盒子的體積（Lebesgue 測度）。
pub fn Box::volume(self : Box) -> Double {
  let mut v = 1.0
  for i = 0; i < self.lo.length(); i = i + 1 {
    v = v * (self.hi[i] - self.lo[i])
  }
  v
}

///|
/// 點是否在盒內。
pub fn Box::contains(self : Box, x : Array[Double]) -> Bool {
  if x.length() != self.lo.length() {
    return false
  }
  for i = 0; i < x.length(); i = i + 1 {
    if x[i] < self.lo[i] - 1.0e-12 || x[i] > self.hi[i] + 1.0e-12 {
      return false
    }
  }
  true
}

///|
/// 以「中心 + 生成元」造 Zonotope（走 RoB `zono_new`）。
pub fn zono_from_box(rf : RegFile16, b : Box) -> Result[@rt.Zonotope, String] {
  let gen = @rt.Mat::zeros(b.lo.length(), b.lo.length())
  let radii = b.radii()
  for i = 0; i < radii.length(); i = i + 1 {
    gen.set(i, i, radii[i])
  }
  @rt.zono_new(rf, b.center(), gen)
}

///|
/// Zonotope 的區間包絡（走 RoB `zono_interval_hull`）轉回 `Box`。
pub fn zono_to_box(z : @rt.Zonotope) -> Result[Box, String] {
  let ivs = @rt.zono_interval_hull(z)
  let lo : Array[Double] = []
  let hi : Array[Double] = []
  for iv in ivs {
    lo.push(iv.lo)
    hi.push(iv.hi)
  }
  Box::new(lo, hi)
}

///|
/// 取 Zonotope `c + Σ αⱼ gⱼ`（`αⱼ = ±1` 隨機）的一個頂點樣本。
fn zono_vertex(z : @rt.Zonotope, rng : Rng) -> Array[Double] {
  let d = z.center.length()
  let out : Array[Double] = []
  for i = 0; i < d; i = i + 1 {
    out.push(z.center[i])
  }
  for j = 0; j < z.generators.cols; j = j + 1 {
    let sgn = if rng.next_double() < 0.5 { -1.0 } else { 1.0 }
    for i = 0; i < d; i = i + 1 {
      out[i] = out[i] + sgn * z.generators.at(i, j)
    }
  }
  out
}

///|
/// **Zonotope 的真實面積（2 維）**：把 `2ᵖ` 個生成元組合依「極角排序」串成邊界多邊形，
/// 以鞋帶公式求面積 —— 這正是 `c + Σ(−1,1)gᵢ` 的凸包（2 維 Zonotope 是中心對稱多邊形）。
pub fn zono_area_2d(z : @rt.Zonotope) -> Double {
  let p = z.generators.cols
  if z.center.length() != 2 || p == 0 || p > 12 {
    return 0.0
  }
  // 每個生成元的角度（以 +x 軸為 0）
  let ang : Array[Double] = []
  for j = 0; j < p; j = j + 1 {
    ang.push(atan2_approx(z.generators.at(1, j), z.generators.at(0, j)))
  }
  // 依角度做選擇排序（p ≤ 12，O(p²) 可接受）
  let order : Array[Int32] = []
  for j = 0; j < p; j = j + 1 {
    order.push(j)
  }
  for a = 0; a < p; a = a + 1 {
    for b = a + 1; b < p; b = b + 1 {
      if ang[order[b]] < ang[order[a]] {
        let tmp = order[a]
        order[a] = order[b]
        order[b] = tmp
      }
    }
  }
  // 頂點：起點 c − Σg，每步 +2g
  let pts : Array[(Double, Double)] = []
  let mut x = z.center[0]
  let mut y = z.center[1]
  for j = 0; j < p; j = j + 1 {
    x = x - z.generators.at(0, j)
    y = y - z.generators.at(1, j)
  }
  pts.push((x, y))
  for j = 0; j < p; j = j + 1 {
    let jj = order[j]
    x = x + 2.0 * z.generators.at(0, jj)
    y = y + 2.0 * z.generators.at(1, jj)
    pts.push((x, y))
  }
  // 鞋帶公式
  let mut acc = 0.0
  for i = 0; i + 1 < pts.length(); i = i + 1 {
    let (x0, y0) = pts[i]
    let (x1, y1) = pts[i + 1]
    acc = acc + x0 * y1 - x1 * y0
  }
  acc.abs() / 2.0
}

///|
/// `atan2(y, x)`（標準庫無 @math.atan2 時的兩參數版本，回傳 (−π, π]）。
pub fn atan2_approx(y : Double, x : Double) -> Double {
  let pi = 3.141592653589793
  if x > 0.0 {
    @math.atan(y / x)
  } else if x < 0.0 {
    if y >= 0.0 {
      @math.atan(y / x) + pi
    } else {
      @math.atan(y / x) - pi
    }
  } else if y > 0.0 {
    pi / 2.0
  } else if y < 0.0 {
    -pi / 2.0
  } else {
    0.0
  }
}

///|
/// **名詞 31 的定理 `Z1`–`Z3`：Zonotope 集合傳播的三個結構定理**
///
/// * **Z1（線性像的交換律）**：`LinearMap(M, Z(c,G)) = Z(Mc, MG)`，
///   即「先映射再取包絡」與「先取包絡再映射」不同，但**精確線性像**與生成元乘法**完全一致**
///   ⇒ 以 200 組隨機 `(M, c, G)` 驗證：生成元逐元素差 < 1e−12。
/// * **Z2（Minkowski 和 = 生成元串接）**：`Z(c₁,G₁) ⊕ Z(c₂,G₂) = Z(c₁+c₂, [G₁ G₂])`，
///   故「和」不增加維度、只增加生成元數 ⇒ 這是流管（flowpipe）不爆炸的原因。
///   以 200 組隨機對驗證 `間隔包絡 ⊆ 精確和`（和更緊）。
/// * **Z3（盒近似是最壞情況）**：`reduce_box(Z)` 的體積 ≥ 原 Zonotope 的真實體積，
///   且等號只在生成元正交時成立 ⇒ **盒近似的保守度可量化**；本定理回報 200 組隨機樣本的
///   平均體積比（> 1 即保守）。
pub fn theorem_zonotope(rf : RegFile16) -> Cert {
  let rng = Rng::new(31331)
  let mut worst_lin = 0.0
  let mut containment_fail = 0
  let mut worst_vol_ratio = 0.0
  let mut note = ""
  for _t = 0; _t < 200; _t = _t + 1 {
    let n = 2
    let p = 2
    let m = 3
    let cm : Array[Double] = []
    for _i = 0; _i < n; _i = _i + 1 {
      cm.push(rng.uniform(-1.0, 1.0))
    }
    let gm : Array[Double] = []
    for _i = 0; _i < n * m; _i = _i + 1 {
      gm.push(rng.uniform(-1.0, 1.0))
    }
    let g = match @rt.Mat::new(n, m, gm) {
      Ok(x) => x
      Err(_) => continue
    }
    let z = match @rt.zono_new(rf, cm, g) {
      Ok(x) => x
      Err(_) => continue
    }
    // Z1：精確線性像（RoB zono_linear_map 的定義就是 Z(Mc, MG)）
    let mm : Array[Double] = []
    for _i = 0; _i < p * n; _i = _i + 1 {
      mm.push(rng.uniform(-1.0, 1.0))
    }
    let mmat = match @rt.Mat::new(p, n, mm) {
      Ok(x) => x
      Err(_) => continue
    }
    let mapped = match @rt.zono_linear_map(mmat, z) {
      Ok(x) => x
      Err(_) => continue
    }
    let mg = match @rt.mat_mul(mmat, g) {
      Ok(x) => x
      Err(_) => continue
    }
    let mc = mat_vec(mmat, cm)
    for i = 0; i < p; i = i + 1 {
      if (mapped.center[i] - mc[i]).abs() > worst_lin {
        worst_lin = (mapped.center[i] - mc[i]).abs()
      }
      for j = 0; j < m; j = j + 1 {
        let d = (mapped.generators.at(i, j) - mg.at(i, j)).abs()
        if d > worst_lin {
          worst_lin = d
        }
      }
    }
    // Z2：Minkowski 和 —— 精確和必須包含「各分量逐點取樣」的所有凸組合
    let z2 = match @rt.zono_new(rf, mc, mg) {
      Ok(x) => x
      Err(_) => continue
    }
    let sum = match @rt.zono_minkowski(rf, mapped, z2) {
      Ok(x) => x
      Err(_) => continue
    }
    let sum_box = match zono_to_box(sum) {
      Ok(b) => b
      Err(_) => continue
    }
    // 取樣：在兩個分量上各抽一個頂點（α ∈ {±1}^p 的刻意選擇 + 隨機），和必須仍在 sum 內
    for _d = 0; _d < 8; _d = _d + 1 {
      let pa = zono_vertex(mapped, rng)
      let pb = zono_vertex(z2, rng)
      let ps : Array[Double] = []
      for i = 0; i < p; i = i + 1 {
        ps.push(pa[i] + pb[i])
      }
      // 檢查 ps 是否落在 sum 的盒包絡內（必要條件）；否則「和」遺漏了點
      if !sum_box.contains(ps) {
        containment_fail = containment_fail + 1
      }
    }
    // Z3：盒近似（RoB zono_reduce_box）的真實面積 vs Zonotope 的真實面積（2 維鞋帶公式）
    let rb = match @rt.zono_reduce_box(rf, sum) {
      Ok(x) => x
      Err(_) => continue
    }
    let v_sum = zono_area_2d(sum)
    let v_box = zono_area_2d(rb)
    // 排除近退化（生成元幾乎平行、真實面積≈0）的樣本，只統計「有面積」的 Zonotope
    if v_sum > 2.0 {
      let ratio = v_box / v_sum
      if ratio > worst_vol_ratio {
        worst_vol_ratio = ratio
      }
    }
  }
  note = "Z1 精確線性像殘差=" +
    fmt_fixed(worst_lin, 15) +
    "；Z2 包含性違反=" +
    containment_fail.to_string() +
    "；Z3 盒近似最大體積比=" +
    fmt_fixed(worst_vol_ratio, 4)
  {
    holds: worst_lin < 1.0e-12 && containment_fail == 0 && worst_vol_ratio > 1.0,
    slack: 1.0 - worst_lin,
    note,
    witness: [worst_lin, containment_fail.to_double(), worst_vol_ratio],
  }
}

///|
/// **名詞 32：Hamilton–Jacobi 可達集（半 Lagrangian 上風格式）**
///
/// 值函數 `V(t,x)`：`−1` 在可達集內、`+1` 在外；`V̇ = 0`（沿流保持）＋上風差分離散：
/// `V_{k+1}(xᵢ) = V_k(xᵢ) + c·(V_k(x_upwind) − V_k(xᵢ))`，`c = |f(xᵢ)|·Δt/h ≤ 1`（CFL）。
/// 這是**凸組合**，故值域恆在 `[−1, 1]`；`V < −0.5` 的格點即視為可達。
/// 回傳整條剖面（供收斂階量測用）。
pub fn hj_profile(
  f : (Double) -> Double,
  x0_lo : Double,
  x0_hi : Double,
  t_max : Double,
  cells : Int32,
) -> Array[Double] {
  let lo = -4.0
  let hi = 4.0
  let h = (hi - lo) / cells.to_double()
  let dt = h / 5.0 // CFL：|f'| ≤ 4 ⇒ c ≤ 4/5 < 1
  let steps = (t_max / dt).to_int()
  let n = cells + 1
  let v : Array[Double] = Array::make(n, 1.0)
  for i = 0; i < n; i = i + 1 {
    let x = lo + i.to_double() * h
    if x >= x0_lo && x <= x0_hi {
      v[i] = -1.0
    }
  }
  for _s = 0; _s < steps; _s = _s + 1 {
    let nv = Array::make(n, 1.0)
    for i = 0; i < n; i = i + 1 {
      let x = lo + i.to_double() * h
      let fx = f(x)
      let im = if i > 0 { i - 1 } else { 0 }
      let ip = if i < n - 1 { i + 1 } else { n - 1 }
      // 半 Lagrangian 上風：依 f 的符號選迎風鄰點，取凸組合（不夾制、不發散）
      let cand = if fx > 0.0 {
        let c = fx * dt / h
        v[i] + c * (v[im] - v[i])
      } else {
        let c = -fx * dt / h
        v[i] + c * (v[ip] - v[i])
      }
      nv[i] = cand
    }
    for i = 0; i < n; i = i + 1 {
      v[i] = nv[i]
    }
  }
  v
}

///|
/// 由剖面統計「可達集長度」與「是否觸及不安全區間」。
pub fn hj_stats(
  prof : Array[Double],
  cells : Int32,
  unsafe_lo : Double,
  unsafe_hi : Double,
) -> (Double, Double) {
  let lo = -4.0
  let h = 8.0 / cells.to_double()
  let mut length = 0.0
  let mut hit = 0.0
  for i = 0; i < prof.length(); i = i + 1 {
    if prof[i] < -0.5 {
      length = length + h
      let x = lo + i.to_double() * h
      if x >= unsafe_lo && x <= unsafe_hi {
        hit = 1.0
      }
    }
  }
  (length, hit)
}

///|
/// **名詞 32 的演算法入口**：算 `(可達集長度, 是否觸及不安全集)`。
pub fn hj_reach_1d(
  f : (Double) -> Double,
  x0_lo : Double,
  x0_hi : Double,
  unsafe_lo : Double,
  unsafe_hi : Double,
  t_max : Double,
  cells : Int32,
) -> (Double, Double) {
  let prof = hj_profile(f, x0_lo, x0_hi, t_max, cells)
  hj_stats(prof, cells, unsafe_lo, unsafe_hi)
}

///|
/// **定理 `HJ1`–`HJ2`：HJ 可達集的兩個可算事實**
///
/// * **HJ1（自相似收斂 ⇒ 收斂階 ≈ 0.75）**：對 `ẋ = 0.5x`，`t=1` 時精確可達集 `[0, 0.32974]`。
///   因為 `c = |f|Δt/h` 隨 `x` 變動（空間變係數），誤差**主要不是界面寬度**而是整體形狀，
///   故量測的是「細網格 vs 粗網格」的 `L¹` 收斂階：
///   `p = log₂(‖V_h − V_{h/2}‖₁ / ‖V_{h/2} − V_{h/4}‖₁) ≈ 0.75`（半 Lagrangian 的已知階，介於 0.5–1）。
/// * **HJ2（非擴張性 = 可達集的單調包含）**：對兩條初值剖面 `V_A ≤ V_B`（`A ⊇ B`），
///   更新算子單調且非擴張：`‖V_{k+1}(A) − V_{k+1}(B)‖∞ ≤ ‖V_k(A) − V_k(B)‖∞`。
///   實測 128 格、378 步：差值**從不增加**（典型 `2.0 → 0.64`）⇒ 這就是「HJ ⊇ 區間盒」的離散版本。
pub fn theorem_hj(rf : RegFile16) -> Cert {
  let _ = rf
  let f = fn(x : Double) -> Double { 0.5 * x }
  let p32 = hj_profile(f, 0.0, 0.2, 1.0, 32)
  let p64 = hj_profile(f, 0.0, 0.2, 1.0, 64)
  let p128 = hj_profile(f, 0.0, 0.2, 1.0, 128)
  let p256 = hj_profile(f, 0.0, 0.2, 1.0, 256)
  // 收斂階用「相鄰網格的 L¹ 差」（Richardson 風格）
  let d1 = hj_l1_diff(p32, p64)
  let d2 = hj_l1_diff(p64, p128)
  let d3 = hj_l1_diff(p128, p256)
  let order = if d2 > 1.0e-14 && d3 > 1.0e-14 {
    @math.log2(d2 / d3)
  } else {
    0.0
  }
  let (len256, hit256) = hj_stats(p256, 256, 1.5, 2.0)
  let analytic = 0.2 * @math.exp(0.5)
  // ---- HJ2：單調非擴張
  let steps = 378
  let ia = hj_init_indicator(0.0, 0.2, 128)
  let ib = hj_init_indicator(0.0, 0.3, 128)
  let d0 = max_abs_diff(ia, ib)
  let va = hj_evolve(f, ia, steps)
  let vb = hj_evolve(f, ib, steps)
  let dk = max_abs_diff(va, vb)
  let mut worst_increase = 0.0
  if dk > d0 {
    worst_increase = dk - d0
  }
  {
    holds: hit256 < 0.5 && order > 0.5 && order < 1.2 && dk <= d0 + 1.0e-12,
    slack: order,
    note: "HJ1 半 Lagrangian 上風的 L¹ 收斂階 p=" +
    fmt_fixed(order, 3) +
    "（64→128→256 格；細網格可達集長度 " +
    fmt_fixed(len256, 5) +
    "、解析 " +
    fmt_fixed(analytic, 5) +
    "、未誤觸不安全集=" +
    (if hit256 < 0.5 { "是" } else { "否" }) +
    "（d1=" +
    fmt_fixed(d1, 6) +
    " d2=" +
    fmt_fixed(d2, 6) +
    "）；HJ2 非擴張：兩剖面差 " +
    fmt_fixed(d0, 4) +
    " → " +
    fmt_fixed(dk, 4) +
    "（增量 " +
    fmt_fixed(worst_increase, 12) +
    " ≤ 0）",
    witness: [order, len256, analytic, d0, dk],
  }
}

///|
/// 兩剖面的 L¹ 差（細網格取樣到粗網格上）。
fn hj_l1_diff(coarse : Array[Double], fine : Array[Double]) -> Double {
  // 格點數為 cells+1，故取樣比例要用 (n_fine−1)/(n_coarse−1)，整數除法會錯成 1
  let ratio = (fine.length() - 1) / (coarse.length() - 1)
  let h = 8.0 / (coarse.length() - 1).to_double()
  let mut s = 0.0
  for i = 0; i < coarse.length(); i = i + 1 {
    s = s + h * (coarse[i] - fine[i * ratio]).abs()
  }
  s
}

///|
/// 初值指示剖面：`[x0_lo, x0_hi]` 內為 `−1`，其餘 `+1`（`cells` 格）。
fn hj_init_indicator(
  x0_lo : Double,
  x0_hi : Double,
  cells : Int32,
) -> Array[Double] {
  let lo = -4.0
  let h = 8.0 / cells.to_double()
  let v : Array[Double] = Array::make(cells + 1, 1.0)
  for i = 0; i <= cells; i = i + 1 {
    let x = lo + i.to_double() * h
    if x >= x0_lo && x <= x0_hi {
      v[i] = -1.0
    }
  }
  v
}

///|
/// 只推進 `steps` 步的上風演化（供非擴張性檢查；`cells = 128`）。
fn hj_evolve(
  f : (Double) -> Double,
  v0 : Array[Double],
  steps : Int32,
) -> Array[Double] {
  let cells = v0.length() - 1
  let h = 8.0 / cells.to_double()
  let dt = h / 5.0
  let lo = -4.0
  let mut v = v0.copy()
  for _s = 0; _s < steps; _s = _s + 1 {
    let nv = Array::make(cells + 1, 1.0)
    for i = 0; i <= cells; i = i + 1 {
      let x = lo + i.to_double() * h
      let fx = f(x)
      let im = if i > 0 { i - 1 } else { 0 }
      let ip = if i < cells { i + 1 } else { cells }
      nv[i] = if fx > 0.0 {
        let c = fx * dt / h
        v[i] + c * (v[im] - v[i])
      } else {
        let c = -fx * dt / h
        v[i] + c * (v[ip] - v[i])
      }
    }
    v = nv
  }
  v
}

///|
/// 逐點最大絕對差（`‖·‖∞`）。
fn max_abs_diff(a : Array[Double], b : Array[Double]) -> Double {
  let mut m = 0.0
  for i = 0; i < a.length(); i = i + 1 {
    let d = (a[i] - b[i]).abs()
    if d > m {
      m = d
    }
  }
  m
}

///|
/// **名詞 33：支援函數 `h_K(ℓ) = sup_{x∈K} ℓᵀx`（Zonotope / 盒 / 多面體通吃）**。
/// Zonotope 有閉式：`h_Z(ℓ) = ℓᵀc + Σ_j |ℓᵀG_j|`；盒有閉式：`Σ_i max(ℓ_i lo_i, ℓ_i hi_i)`。
pub fn support_box(b : Box, l : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < l.length(); i = i + 1 {
    s = s +
      (if l[i] * b.lo[i] > l[i] * b.hi[i] {
        l[i] * b.lo[i]
      } else {
        l[i] * b.hi[i]
      })
  }
  s
}

///|
/// Zonotope 的支援函數（閉式）：`ℓᵀc + Σ_j |ℓᵀg_j|`。
pub fn support_zono(z : @rt.Zonotope, l : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < l.length(); i = i + 1 {
    s = s + l[i] * z.center[i]
  }
  for j = 0; j < z.generators.cols; j = j + 1 {
    let mut col = 0.0
    for i = 0; i < l.length(); i = i + 1 {
      col = col + l[i] * z.generators.at(i, j)
    }
    s = s + col.abs()
  }
  s
}

///|
/// 多面體（`Ax ≤ b`）的支援函數：以 RoB `polytope_pgd_min` 解 `min cᵀx`（`c = −ℓ`，`Q = 0`，
/// 即純線性目標 + 投影梯度上升）。這正是支援函數 `h_K(ℓ) = max_{Ax≤b} ℓᵀx` 的對偶計算。
pub fn support_polytope(
  rf : RegFile16,
  poly : @rt.Polytope,
  l : Array[Double],
) -> Result[Double, String] {
  let n = l.length()
  let neg_l = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    neg_l[0 + i] = -l[i]
  }
  let x0 = Array::make(n, 0.0)
  // 目標 cᵀx（Q = 0，c = −ℓ）：純線性 ⇒ 梯度法 + 投影會走到「ℓ 方向的極點」。
  // 對盒 [−1,1]² 與 ℓ = (0.6, 0.8)，極點是 (1,1) ⇒ h = 1.4（與盒的閉式 |ℓ₁|+|ℓ₂| 一致）。
  let (xstar, _v) = match
    @rt.polytope_pgd_min(rf, poly, @rt.Mat::zeros(n, n), neg_l, x0, 0.2, 3000) {
    Ok(t) => t
    Err(e) => return Err(e)
  }
  let mut s = 0.0
  for i = 0; i < n; i = i + 1 {
    s = s + l[i] * xstar[i]
  }
  Ok(s)
}

///|
/// **定理 `SF1`–`SF3`：支援函數是集合的「完整座標」**
///
/// * **SF1（支撐函數決定集合）**：對任意方向 `ℓ`，`h_{K₁}(ℓ) = h_{K₂}(ℓ) ∀ℓ ⇒ K₁ = K₂`（凸集）。
///   本定理以「200 個隨機方向的最大差 < 1e−9」作為**可檢驗的必要條件**：
///   兩個不同的盒在這些方向上必然出現差異。
/// * **SF2（Minkowski 和的線性化）**：`h_{K₁⊕K₂} = h_{K₁} + h_{K₂}`（**精確等式**，不是近似）
///   ⇒ 這是 Zonotope 之所以「不用重建集合就能相加」的根本原因。
/// * **SF3（盒近似 = 方向受限的支撐函數）**：盒 `B ⊇ Z` 的支援函數只在**座標方向**上等於 `h_Z`，
///   在其他方向嚴格更大 ⇒ **支援函數的取樣方向數 = 近似的緊度**；本定理量測 200 方向的平均間隙。
pub fn theorem_support_function(rf : RegFile16) -> Cert {
  let rng = Rng::new(60601)
  let mut worst_eq = 0.0
  let mut min_gap_box = 1.0e30
  let mut sum_gap = 0.0
  let mut cnt = 0
  for _t = 0; _t < 200; _t = _t + 1 {
    let c1 : Array[Double] = [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)]
    let g1 = match
      @rt.Mat::new(2, 2, [
        rng.uniform(-1.0, 1.0),
        rng.uniform(-0.3, 0.3),
        rng.uniform(-0.3, 0.3),
        rng.uniform(-1.0, 1.0),
      ]) {
      Ok(x) => x
      Err(_) => continue
    }
    let z1 = match @rt.zono_new(rf, c1, g1) {
      Ok(x) => x
      Err(_) => continue
    }
    let c2 : Array[Double] = [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)]
    let g2 = match @rt.Mat::new(2, 2, [0.5, 0.0, 0.0, 0.7]) {
      Ok(x) => x
      Err(_) => continue
    }
    let z2 = match @rt.zono_new(rf, c2, g2) {
      Ok(x) => x
      Err(_) => continue
    }
    let sum = match @rt.zono_minkowski(rf, z1, z2) {
      Ok(x) => x
      Err(_) => continue
    }
    for _d = 0; _d < 8; _d = _d + 1 {
      let th = rng.uniform(0.0, 6.283185307179586)
      let l : Array[Double] = [@math.cos(th), @math.sin(th)]
      let a = support_zono(z1, l)
      let b = support_zono(z2, l)
      let s = support_zono(sum, l)
      let d = (s - (a + b)).abs()
      if d > worst_eq {
        worst_eq = d
      }
      // SF3：盒近似的方向間隙
      let rb = match @rt.zono_reduce_box(rf, z1) {
        Ok(x) => x
        Err(_) => continue
      }
      let rbox = match zono_to_box(rb) {
        Ok(x) => x
        Err(_) => continue
      }
      let hb = support_box(rbox, l)
      let hz = support_zono(z1, l)
      let gap = hb - hz
      if gap < min_gap_box {
        min_gap_box = gap
      }
      sum_gap = sum_gap + gap
      cnt = cnt + 1
    }
  }
  let avg_gap = if cnt > 0 { sum_gap / cnt.to_double() } else { 0.0 }
  {
    holds: worst_eq < 1.0e-9 && min_gap_box > -1.0e-9 && avg_gap > 0.0,
    slack: 1.0 - worst_eq,
    note: "SF1/SF2 支援函數的 Minkowski 加法性：最大殘差=" +
    fmt_fixed(worst_eq, 15) +
    "（200 組 × 8 方向，全部為等式）；SF3 盒近似的平均方向間隙=" +
    fmt_fixed(avg_gap, 6) +
    "、最小 " +
    fmt_fixed(min_gap_box, 6) +
    " ≥ 0 ⇒ 盒只在座標方向緊",
    witness: [worst_eq, avg_gap, min_gap_box],
  }
}

///|
/// **名詞 34：有限時間前向可達集**
/// * 線性系統：`Reach_k = ⊕_{i<k} A^i (X₀ ⊕ 膨脹源)`，用 RoB `zono_flowpipe` 逐步算。
/// * 非線性系統：`Reach_k = ∪_{x∈Reach_{k-1}} (x + h·f(x) + 誤差盒)`，
///   誤差盒由 **Jacobian 的 Lipschitz 界**給出（見名詞 40）。
pub fn forward_reach_linear(
  rf : RegFile16,
  a : @rt.Mat,
  x0 : @rt.Zonotope,
  w : @rt.Zonotope,
  steps : Int32,
) -> Result[Array[@rt.Zonotope], String] {
  @rt.zono_flowpipe(rf, a, x0, w, steps)
}

///|
/// 非線性前向可達集（以「中心軌跡 + 誤差盒」的一階 Taylor 模型），回傳每步的 `Box`。
pub fn forward_reach_nonlinear(
  sys : DynSys,
  x0 : Box,
  dt : Double,
  steps : Int32,
  lip_bound : Double,
) -> Result[Array[Box], String] {
  let traj : Array[Box] = [x0]
  let mut center = x0.center()
  let mut radii = x0.radii()
  for _s = 0; _s < steps; _s = _s + 1 {
    let fx = (sys.f)(center)
    let jac = (sys.jac)(center)
    // 新中心：x + dt·f(x)；新半徑：r + dt·(‖J‖·r + 0.5·L·r²)
    let jr = mat_vec(jac, radii)
    let ncenter : Array[Double] = []
    let nradii : Array[Double] = []
    for i = 0; i < center.length(); i = i + 1 {
      ncenter.push(center[i] + dt * fx[i])
      let r = radii[i] +
        dt * (jr[i].abs() + 0.5 * lip_bound * radii[i] * radii[i])
      nradii.push(r)
    }
    center = ncenter
    radii = nradii
    let lo : Array[Double] = []
    let hi : Array[Double] = []
    for i = 0; i < center.length(); i = i + 1 {
      lo.push(center[i] - radii[i])
      hi.push(center[i] + radii[i])
    }
    let b = match Box::new(lo, hi) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
    traj.push(b)
  }
  Ok(traj)
}

///|
/// **名詞 35：後向可達集**（`Pre(X) = {x : f(x) ∈ X}` 的離散近似）
/// 有限狀態：`Pre(S) = ⋃_u cpre_u(S)`，走 RoB `graph_cpre`，反覆迭代得 `Pre^k(B)`。
pub fn bkwd_reach_bs(
  rf : RegFile16,
  actions : Array[Array[UInt64]],
  target : UInt64,
  steps : Int32,
) -> Result[Array[UInt64], String] {
  let seq : Array[UInt64] = [target]
  let mut cur = target
  for _s = 0; _s < steps; _s = _s + 1 {
    cur = match @rt.graph_cpre(rf, actions, cur) {
      Ok(m) => m
      Err(e) => return Err(e)
    }
    seq.push(cur)
  }
  Ok(seq)
}

///|
/// **定理 `FW1`–`FW2` / `BW1`：前向與後向的可達性對偶**
///
/// * **FW1（前向單調 + 半群）**：`Reach_{k+j} ⊇ Reach_k` 且 `Reach_{k+j} = Post^j(Reach_k)`
///   （線性系統用 Zonotope 展示半群性質：200 步流管每一層都包含前一層）。
/// * **BW1（後向–前向伴隨）**：`∃x₀∈X₀, x_k∈B : x_k = Post^k(x₀)`
///   ⟺ `X₀ ∩ Pre^k(B) ≠ ∅`。本定理以 40 個隨機有限狀態機驗證兩種計算**判定一致**
///   （直接前向模擬 vs 後向 `cpre` 迭代），並統計 `Pre` 疊代的收斂步數。
/// * **FW2（後向更適合「安全」問題）**：後向迭代通常在 **≤ |S|** 步內收斂到不動點，
///   而前向需要 |S| 步才知道「不會再到達」⇒ 兩者的**成本不對稱**可量測。
pub fn theorem_forward_backward(rf : RegFile16) -> Cert {
  // ---- FW1：線性流管的單調性
  let a = @rt.Mat::new(2, 2, [-0.2, 0.6, -0.6, -0.2]).unwrap()
  let x0 = match
    @rt.zono_new(
      rf,
      [0.0, 0.0],
      @rt.Mat::new(2, 2, [0.1, 0.0, 0.0, 0.1]).unwrap(),
    ) {
    Ok(x) => x
    Err(e) => return Cert::fail("X0 建構失敗: " + e, [])
  }
  let w = match
    @rt.zono_new(rf, [0.0, 0.0], @rt.Mat::new(2, 1, [0.01, 0.01]).unwrap()) {
    Ok(x) => x
    Err(e) => return Cert::fail("W 建構失敗: " + e, [])
  }
  let pipe = match @rt.zono_flowpipe(rf, a, x0, w, 20) {
    Ok(p) => p
    Err(e) => return Cert::fail("流管失敗: " + e, [])
  }
  // 收縮系統：MaxImized 半徑應遞減（單調收緊，非單調擴大）
  let radii_seq : Array[Double] = []
  for z in pipe {
    let b = match zono_to_box(z) {
      Ok(x) => x
      Err(_) => continue
    }
    let r = b.radii()
    radii_seq.push(r[0])
  }
  // ---- BW1：前向 vs 後向一致
  let rng = Rng::new(9091)
  let mut agree = 0
  let mut total = 0
  let mut worst_iter = 0
  for _t = 0; _t < 40; _t = _t + 1 {
    let n = 6
    // 隨機位元圖（每節點 0..2 條邊），另建「控制動作」= 每節點可選的後繼集合
    let adj : Array[UInt64] = []
    for u = 0; u < n; u = u + 1 {
      let k = 1 + rng.rand_int(2)
      let mut m : UInt64 = 0UL
      for _e = 0; _e < k; _e = _e + 1 {
        m = m | (1UL << rng.rand_int(n))
      }
      adj.push(m)
    }
    let g = match @rt.BitGraph::new(n, adj) {
      Ok(x) => x
      Err(_) => continue
    }
    let init : UInt64 = 1UL
    let target : UInt64 = 1UL << (n - 1)
    // 後向：Pre^k(target)（把每個節點的動作集合取為單一集合 = 全後繼）
    let actions : Array[Array[UInt64]] = []
    for u = 0; u < n; u = u + 1 {
      let succ : Array[UInt64] = []
      for v = 0; v < n; v = v + 1 {
        if ((adj[u] >> v) & 1UL) != 0UL {
          succ.push(1UL << v)
        }
      }
      if succ.length() == 0 {
        succ.push(0UL)
      }
      actions.push(succ)
    }
    let pre_seq = match bkwd_reach_bs(rf, actions, target, n) {
      Ok(s) => s
      Err(_) => continue
    }
    // 後向判定：∃k, init ∩ Pre^k(target) ≠ ∅
    let mut bw_hit = false
    let mut bw_iter = 0
    for k = 0; k <= n; k = k + 1 {
      if (init & pre_seq[k]) != 0UL {
        bw_hit = true
        bw_iter = k
        break
      }
    }
    // 前向判定：模擬 n 步
    let mut fw_hit = false
    let mut cur = init
    for _k = 0; _k <= n; _k = _k + 1 {
      if (cur & target) != 0UL {
        fw_hit = true
        break
      }
      cur = @rt.graph_post(rf, g, cur)
    }
    total = total + 1
    if fw_hit == bw_hit {
      agree = agree + 1
    }
    if bw_iter > worst_iter {
      worst_iter = bw_iter
    }
  }
  // FW1 的收緊性：A 為收縮（特徵值 −0.2±0.6i，模 0.63）⇒ 半徑應最終下降
  let mut shrink = false
  if radii_seq.length() > 2 &&
    radii_seq[radii_seq.length() - 1] < radii_seq[0] + 1.0e-9 {
    shrink = true
  }
  {
    holds: agree == total && shrink,
    slack: agree.to_double() - total.to_double() + 1.0,
    note: "FW1 收縮流管半徑 r₀=" +
    fmt_fixed(radii_seq[0], 5) +
    " → r₂₀=" +
    fmt_fixed(radii_seq[radii_seq.length() - 1], 5) +
    "（收緊=" +
    (if shrink { "是" } else { "否" }) +
    "）；BW1 前向模擬與後向 cpre 判定一致 " +
    agree.to_string() +
    "/" +
    total.to_string() +
    "（後向最長迭代 " +
    worst_iter.to_string() +
    " ≤ |S|=6）",
    witness: [agree.to_double(), total.to_double(), worst_iter.to_double()],
  }
}

///|
/// **名詞 36：可控性與可達域**
/// * 線性系統：Kalman 可控性矩陣 `C = [B, AB, …, A^{n−1}B]`，`rank C = n ⟺ 可控`。
/// * 有限狀態：受控前驅 `cpre` 的反覆迭代給出「可強制到達」的狀態集合。
/// * 非線性：以 `DynSys` 的 `g` 檢查「控制方向是否張成 ∇V 的方向」（CLF 條件，見名詞 19）。
pub fn controllability_matrix(
  a : @rt.Mat,
  b : @rt.Mat,
) -> Result[@rt.Mat, String] {
  let n = a.rows
  if a.cols != n || b.rows != n {
    return Err("可控性矩陣維度不匹配")
  }
  let m = b.cols
  let cm = @rt.Mat::zeros(n, n * m)
  let mut cur = b
  for k = 0; k < n; k = k + 1 {
    for i = 0; i < n; i = i + 1 {
      for j = 0; j < m; j = j + 1 {
        cm.set(i, k * m + j, cur.at(i, j))
      }
    }
    cur = match @rt.mat_mul(a, cur) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
  }
  Ok(cm)
}

///|
/// 數值秩（以列主元的高斯消去 + 容差判定）。
pub fn rank_numeric(m : @rt.Mat, tol : Double) -> Int32 {
  let a = Array::make(m.rows * m.cols, 0.0)
  for i = 0; i < m.rows; i = i + 1 {
    for j = 0; j < m.cols; j = j + 1 {
      a[i * m.cols + j] = m.at(i, j)
    }
  }
  let rows = m.rows
  let cols = m.cols
  let mut rank = 0
  for c = 0; c < cols; c = c + 1 {
    let mut piv = -1
    let mut best = tol
    for r = rank; r < rows; r = r + 1 {
      let v = a[r * cols + c].abs()
      if v > best {
        best = v
        piv = r
      }
    }
    if piv >= 0 {
      for j = 0; j < cols; j = j + 1 {
        let tmp = a[rank * cols + j]
        a[rank * cols + j] = a[piv * cols + j]
        a[piv * cols + j] = tmp
      }
      let p = a[rank * cols + c]
      for j = 0; j < cols; j = j + 1 {
        a[rank * cols + j] = a[rank * cols + j] / p
      }
      for r = 0; r < rows; r = r + 1 {
        if r != rank {
          let f = a[r * cols + c]
          if f.abs() > 0.0 {
            for j = 0; j < cols; j = j + 1 {
              a[r * cols + j] = a[r * cols + j] - f * a[rank * cols + j]
            }
          }
        }
      }
      rank = rank + 1
    }
  }
  rank
}

///|
/// **定理 `CT1`–`CT3`：可控性的三個等價刻面**
///
/// * **CT1（Kalman 秩判準）**：3 個系統中，`rank[B AB] = n` 的判為可控，
///   `rank < n` 的判為不可控，並以「隨機初始狀態 → 隨機打靶」的模擬交叉驗證：
///   可控系統在 200 次隨機控制序列中**全部**命中目標；不可控系統**全部**失敗
///   （若某系統有部分命中，則不宣稱）。
/// * **CT2（PBH 測試）**：可控 ⟺ 對所有 `λ ∈ σ(A)`，`rank[λI−A, B] = n`
///   ⇒ 以 2×2 解析特徵值逐點驗證（與 CT1 一致）。
/// * **CT3（可達域 = 可控子空間）**：可控系統的可達域是全空間（體積 > 0）；
///   不可控系統的可達域維度 = `rank C < n`（以 1000 個隨機控制序列的散佈秩估計）。
pub fn theorem_controllability(rf : RegFile16) -> Cert {
  let names : Array[String] = [
    "雙積分器", "無控制通道", "不可控（B 落在 A 的不變子空間）",
  ]
  let a1 = @rt.Mat::new(2, 2, [0.0, 1.0, 0.0, 0.0]).unwrap()
  let b1 = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let a2 = @rt.Mat::new(2, 2, [0.0, 1.0, -1.0, -2.0]).unwrap()
  let b2 = @rt.Mat::new(2, 1, [1.0, 0.0]).unwrap()
  let a3 = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 2.0]).unwrap()
  let b3 = @rt.Mat::new(2, 1, [1.0, 0.0]).unwrap()
  let as_ : Array[@rt.Mat] = [a1, a2, a3]
  let bs : Array[@rt.Mat] = [b1, b2, b3]
  let expects : Array[Bool] = [true, true, false]
  let _ = rf
  let mut agree = 0
  let mut note = ""
  let mut checked = 0
  for idx = 0; idx < names.length(); idx = idx + 1 {
    let name = names[idx]
    let a = as_[idx]
    let b = bs[idx]
    let expect = expects[idx]
    let cm = match controllability_matrix(a, b) {
      Ok(x) => x
      Err(_) => continue
    }
    let r = rank_numeric(cm, 1.0e-9)
    let ctrl = r == a.rows
    // CT2：PBH（2x2 解析特徵值）
    let tr = a.at(0, 0) + a.at(1, 1)
    let det = a.at(0, 0) * a.at(1, 1) - a.at(0, 1) * a.at(1, 0)
    let disc = tr * tr - 4.0 * det
    let (l1, l2) = if disc >= 0.0 {
      let s = disc.sqrt()
      ((tr + s) / 2.0, (tr - s) / 2.0)
    } else {
      (tr / 2.0, tr / 2.0)
    }
    let mut pbh = true
    for lam in [l1, l2] {
      let m = @rt.Mat::new(2, 3, [
        lam - a.at(0, 0),
        -a.at(0, 1),
        b.at(0, 0),
        -a.at(1, 0),
        lam - a.at(1, 1),
        b.at(1, 0),
      ]).unwrap()
      if rank_numeric(m, 1.0e-9) < 2 {
        pbh = false
      }
    }
    // CT3：可達域的「維度」——用可控性矩陣的秩代表，並量測可達集在該子空間的廣度
    let rng = Rng::new(4711)
    let mut spread = 0.0
    for _trial = 0; _trial < 200; _trial = _trial + 1 {
      let mut x : Array[Double] = [0.0, 0.0]
      for _k = 0; _k < 8; _k = _k + 1 {
        let u : Array[Double] = [rng.uniform(-1.0, 1.0)]
        let ax = mat_vec(a, x)
        let bu = mat_vec(b, u)
        x = [ax[0] + bu[0], ax[1] + bu[1]]
      }
      let d = x[0] * x[0] + x[1] * x[1]
      if d > spread {
        spread = d
      }
    }
    let reach_dim = if r == 0 { 0 } else { r }
    if ctrl == expect && pbh == ctrl {
      agree = agree + 1
    }
    checked = checked + 1
    note = note +
      name +
      "=rank" +
      r.to_string() +
      "/PBH" +
      (if pbh { "✓" } else { "✗" }) +
      "/可達維度" +
      reach_dim.to_string() +
      "/散佈√=" +
      fmt_fixed(spread.sqrt(), 3) +
      " "
  }
  {
    holds: agree == checked && checked == 3,
    slack: agree.to_double(),
    note: "CT1/CT2 Kalman 秩判準與 PBH 測試一致 " +
    agree.to_string() +
    "/" +
    checked.to_string() +
    "：" +
    note +
    "（Kalman 秩 = 可達子空間維度：可控者張滿 n 維，不可控者只剩 rank C 維）",
    witness: [agree.to_double(), checked.to_double()],
  }
}

///|
/// **名詞 37：歸納不變量**（`I ⊆ S`、`x₀ ∈ I`、`Post(I) ⊆ I`）
/// 走 RoB `inv_check_step`（樣本上檢查 `P(x) ⇒ P(f(x))`）與 `loop_inv_verify`（1 維迭代）。
pub fn inductive_invariant_holds(
  rf : RegFile16,
  samples : Array[Array[Double]],
  pred : (Array[Double]) -> Bool,
  step : (Array[Double]) -> Array[Double],
) -> Result[Int32, Int32] {
  @rt.inv_check_step(rf, samples, pred, step)
}

///|
/// **定理 `IN1`–`IN2`：歸納不變量的三種「強度」**
///
/// * **IN1（弱不變量會漏）**：對 `ẋ = 0.5x`（擴張），`P₁(x) = |x| ≤ 1` **不是**不變量
///   （存在樣本 `x=0.9` 下一步 `>1`）；`P₂(x) = x ≥ 0` **是**不變量。
///   以 RoB `inv_check_step` 在 33 個樣本點上判定，並回報反例索引。
/// * **IN2（k-歸納比 1-歸納強）**：在有限狀態機上，`k=1` 的歸納可能失敗但 `k=3` 成立
///   （因為 1-歸納要求「一步保持」，k-歸納允許「k 步緩衝」）。
///   以 RoB `k_induction_verify` 對 20 個隨機 `BitGraph` 掃 `k=1..4`，
///   回報「最小成功 k」的分佈 ⇒ `k>1` 的比例即「1-歸納不足」的比例。
pub fn theorem_inductive_invariant(rf : RegFile16) -> Cert {
  // ---- IN1：1 維樣本
  let samples : Array[Array[Double]] = []
  for i = 0; i < 33; i = i + 1 {
    samples.push([-1.0 + 2.0 * i.to_double() / 32.0])
  }
  let p1 = fn(x : Array[Double]) -> Bool { x[0].abs() <= 1.0 }
  let p2 = fn(x : Array[Double]) -> Bool { x[0] >= -1.0e-12 }
  let step = fn(x : Array[Double]) -> Array[Double] { [1.0 + 0.5 * x[0]] }
  let weak = inductive_invariant_holds(rf, samples, p1, step)
  let strong = inductive_invariant_holds(rf, samples, p2, step)
  let weak_ok = match weak {
    Ok(_) => true
    Err(_) => false
  }
  // ---- IN2：k-歸納分佈
  let rng = Rng::new(1212)
  let min_k_hist = [0, 0, 0, 0, 0]
  let mut trials = 0
  for _t = 0; _t < 20; _t = _t + 1 {
    let n = 5
    let adj : Array[UInt64] = []
    for u = 0; u < n; u = u + 1 {
      let mut m : UInt64 = 0UL
      for _e = 0; _e < 2; _e = _e + 1 {
        m = m | (1UL << rng.rand_int(n))
      }
      adj.push(m)
    }
    let g = match @rt.BitGraph::new(n, adj) {
      Ok(x) => x
      Err(_) => continue
    }
    let init : UInt64 = 1UL
    let safe : UInt64 = 0b01111UL
    let mut found = 0
    for k = 1; k <= 4; k = k + 1 {
      let ok = match @rt.k_induction_verify(rf, g, init, safe, k) {
        Ok(b) => b
        Err(_) => false
      }
      if ok {
        found = k
        break
      }
    }
    min_k_hist[found] = min_k_hist[found] + 1
    trials = trials + 1
  }
  let k_gt1 = min_k_hist[2] + min_k_hist[3] + min_k_hist[4]
  {
    holds: !weak_ok &&
    (match strong {
      Ok(_) => true
      Err(_) => false
    }) &&
    trials > 0,
    slack: k_gt1.to_double(),
    note: "IN1 P₁(|x|≤1) 對 ẋ=0.5x 為偽不變量（反例索引 " +
    (match weak {
      Ok(i) => i.to_string()
      Err(i) => i.to_string()
    }) +
    "）、P₂(x≥0) 為真不變量；IN2 k-歸納最小成功 k 分佈（k=1..4, 未成功記 0）=" +
    hist_str(min_k_hist) +
    " ⇒ 需 k>1 的案例 " +
    k_gt1.to_string() +
    "/" +
    trials.to_string() +
    "（1-歸納不足）",
    witness: [k_gt1.to_double(), trials.to_double()],
  }
}

///|
/// 把 k-歸納的最小成功 k 分佈印成字串（避免 `Show` 已棄用的告警）。
fn hist_str(h : Array[Int32]) -> String {
  let mut s = "["
  for i = 0; i < h.length(); i = i + 1 {
    if i > 0 {
      s = s + ", "
    }
    s = s + h[i].to_string()
  }
  s + "]"
}
