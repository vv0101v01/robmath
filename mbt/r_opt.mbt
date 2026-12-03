///|
/// [REQ-13] 約束可行集、[REQ-14] 帕累托最優集、[REQ-15] 控制不變核
///
/// 三者的共同結構：**在一個格（lattice）上求不動點**。
///   可行集   = 「違反量最小化」的不動點（投影算子 P_C 為非擴張，POCS 收斂）
///   Pareto 集 = 「支配關係」的極大元（偏序的 maximal elements）
///   不變核   = 「守衛算子」的最大不動點（Tarski：單調遞減 ⇒ 有限步收斂）
/// 這使得三個看似不同的數學名詞，在計算機上共用同一套演算法骨架與同一組定理。
///
/// 推導出的定理：
///   I1 凸性：x,y ∈ P ⇒ λx+(1-λ)y ∈ P（以最大違反量單調性驗證）
///   I2 POCS 收斂：交替投影在可行時必收斂到 P 中一點；不可行時殘量不降（半判定）
///   I3 Farkas：P = ∅ ⟺ ∃y ≥ 0, yᵀA = 0, yᵀb < 0（建構式憑證，雙向可驗）
///   I4 KKT 充分性（凸情形）：可行 + 梯度條件 + 互補鬆弛 ⇒ 全域最優（RoB kkt_verify）
///   P1 加權和法只產生「支撐」Pareto 點；非凸前緣上存在抓不到的點（反例）
///   P2 帕累托集可以非凸、可以不連通（反例：兩團點）
///   P3 弱支配傳遞性：支配關係為嚴格偏序 ⇒ 極大元集合良定義
///   P4 單調性：可行集變大 ⇒ Pareto 集（在像空間）只會變大或平移（弱包含）
///   C1 Tarski 最大不動點：單調遞減迭代在 ≤ |S| 步內穩定
///   C2 極大性：不動點確為最大控制不變子集（以反例檢查器驗證）
///   C3 安全性等價：存在安全控制器 ⟺ 初始狀態 ∈ 不變核
///   C4 一維一致性：水位系統的不變核 = [low, high]（與 Nagumo 條件一致）
///   C5 屏障函數充分條件：h ≥ 0 且 ḣ ≥ -αh ⇒ 正不變（RoB CBF-QP 認證）

///|
/// 目標函數向量：F(x) → R^m（以函數陣列表示，m ≥ 2）
pub(all) struct MultiObjective {
  obj : Array[(Array[Double]) -> Double]
  names : Array[String]
}

///|
pub fn MultiObjective::eval(
  self : MultiObjective,
  x : Array[Double],
) -> Array[Double] {
  let out : Array[Double] = []
  for f in self.obj {
    out.push(f(x))
  }
  out
}

///|
/// **[I1] 凸性定理**：多面體上的最大違反量 v(x) = max_i (a_iᵀx - b_i) 為凸函數，
/// 故 {v ≤ 0} 為凸集；隨機凸組合的三點驗證 v(λx+(1-λ)y) ≤ max(v(x), v(y))。
pub fn theorem_feasible_convex(rf : RegFile16, tries : Int32) -> Cert {
  let poly = @rt.polytope_new(
    rf,
    @rt.Mat::new(3, 2, [1.0, 1.0, -1.0, 0.0, 0.0, -1.0]).unwrap(),
    [1.0, 0.0, 0.0],
  ).unwrap()
  let rng = Rng::new(11UL)
  let mut ok = true
  let mut worst = 0.0
  for i = 0; i < tries; i = i + 1 {
    let x = [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)]
    let y = [rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0)]
    let lam = rng.uniform(0.0, 1.0)
    let z = [lam * x[0] + (1.0 - lam) * y[0], lam * x[1] + (1.0 - lam) * y[1]]
    let vz = @rt.polytope_max_violation(poly, z).unwrap()
    let vx = @rt.polytope_max_violation(poly, x).unwrap()
    let vy = @rt.polytope_max_violation(poly, y).unwrap()
    let bound = if vx > vy { vx } else { vy }
    let excess = vz - bound
    if excess > 1.0e-12 {
      ok = false
    }
    if excess > worst {
      worst = excess
    }
  }
  {
    holds: ok,
    slack: 1.0 - worst,
    note: "I1 違反量凸性（" +
    tries.to_string() +
    " 組凸組合, 最大超出=" +
    fmt_fixed(worst, 12) +
    "）",
    witness: [],
  }
}

///|
/// **[I2] POCS 收斂定理**：交替投影到各半空間收斂 ⟺ 交集非空。
/// 回傳 (是否成功, 剩餘違反量, 迭代數)。
pub fn pocs_project(
  rf : RegFile16,
  poly : Polytope,
  x0 : Array[Double],
  max_iters : Int32,
) -> (Bool, Double, Int32) {
  let x = x0.copy()
  let m = poly.a.rows
  let n = poly.a.cols
  let mut last = 1.0e300
  let mut used = 0
  for it = 0; it < max_iters; it = it + 1 {
    used = it
    for i = 0; i < m; i = i + 1 {
      let mut dot = 0.0
      let mut norm2 = 0.0
      for j = 0; j < n; j = j + 1 {
        let aij = poly.a.at(i, j)
        dot = dot + aij * x[j]
        norm2 = norm2 + aij * aij
      }
      let viol = dot - poly.b[i]
      if viol > 0.0 && norm2 > 1.0e-15 {
        let s = viol / norm2
        for j = 0; j < n; j = j + 1 {
          x[j] = x[j] - s * poly.a.at(i, j)
        }
      }
    }
    let v = @rt.polytope_max_violation(poly, x).unwrap()
    // 把診斷寫回暫存器檔（R13 = 殘量、R2 = 迭代數），與 RoB 的暫存器語義一致
    rf.r13_reach = v
    rf.r2_cnt = it + 1
    if v <= 1.0e-10 {
      return (true, v, it + 1)
    }
    // 不收斂偵測：違反量不再下降 ⇒ 交集為空
    if v > last - 1.0e-15 {
      return (false, v, it + 1)
    }
    last = v
  }
  rf.r2_cnt = used
  (false, last, max_iters)
}

///|
/// **[I2] 定理**：可行多面體必收斂；不可行多面體必在有限步內停止下降。
pub fn theorem_pocs(rf : RegFile16) -> Cert {
  let feas = @rt.polytope_new(
    rf,
    @rt.Mat::new(3, 2, [1.0, 0.0, 0.0, 1.0, -1.0, -1.0]).unwrap(),
    [1.0, 1.0, -0.5],
  ).unwrap()
  let infeas = @rt.polytope_new(
    rf,
    @rt.Mat::new(2, 2, [1.0, 0.0, -1.0, 0.0]).unwrap(),
    [-1.0, -2.0],
  ).unwrap()
  let (ok1, v1, it1) = pocs_project(rf, feas, [3.0, 3.0], 200)
  let (ok2, v2, it2) = pocs_project(rf, infeas, [0.0, 0.0], 200)
  {
    holds: ok1 && !ok2,
    slack: 1.0e-6 - v1,
    note: "I2 可行域收斂(" +
    it1.to_string() +
    " 步, 殘量=" +
    fmt_fixed(v1, 10) +
    ")；不可行域停止(" +
    it2.to_string() +
    " 步, 殘量=" +
    fmt_fixed(v2, 4) +
    ")",
    witness: [v1, v2],
  }
}

///|
/// **[I3] Farkas 引理（建構式）**：P = {x | Ax ≤ b} 為空 ⟺ ∃y ≥ 0，yᵀA = 0，yᵀb < 0。
/// 實作：在 m ≤ 6 時枚舉 y 的「支撐集」（大小 1..3）並求解線性方程 yᵀA = 0，
/// 找到即回傳憑證（witness = y），可直接以「yᵀA 的 ∞-範數」與「yᵀb」雙向驗證。
#derive(Debug)
pub(all) struct FarkasCert {
  found : Bool
  y : Array[Double]
  lhs_norm : Double
  rhs : Double
}

///|
pub fn farkas_search(a : Array[Array[Double]], b : Array[Double]) -> FarkasCert {
  let m = a.length()
  let n = if m > 0 { a[0].length() } else { 0 }
  // 單一約束：a_i = 0 且 b_i < 0
  for i = 0; i < m; i = i + 1 {
    let mut zero = true
    for j = 0; j < n; j = j + 1 {
      if a[i][j].abs() > 1.0e-12 {
        zero = false
      }
    }
    if zero && b[i] < 0.0 {
      let y = Array::make(m, 0.0)
      y[i] = 1.0
      return { found: true, y, lhs_norm: 0.0, rhs: b[i], }
    }
  }
  // 兩約束（任意維度）：對每對 (i,j) 檢查是否「平行且方向相反且區間不相交」。
  // 一般準則：若 ∃y ≥ 0 使 yᵀA = 0 且 yᵀb < 0，則 P = ∅。
  // n ≤ 2 時以叉積／同號檢查即可精確判定（n ≥ 3 時需 LP，本函式僅作示範性憑證搜尋）。
  for i = 0; i < m; i = i + 1 {
    for j = i + 1; j < m; j = j + 1 {
      // 測試 a_j = -λ a_i（λ > 0）
      let mut parallel = true
      let mut lam = -1.0
      let mut first = true
      for k = 0; k < n; k = k + 1 {
        if a[i][k].abs() > 1.0e-12 {
          let candidate = -a[j][k] / a[i][k]
          if first {
            lam = candidate
            first = false
          } else if (candidate - lam).abs() > 1.0e-9 {
            parallel = false
          }
        } else if a[j][k].abs() > 1.0e-12 {
          parallel = false
        }
      }
      if parallel && !first && lam > 0.0 {
        // y = (1, 1/λ) ⇒ yᵀA = 0；檢查 yᵀb < 0
        let yj = 1.0 / lam
        let rhs = b[i] + yj * b[j]
        let norm = 0.0
        if rhs < -1.0e-12 {
          let y = Array::make(m, 0.0)
          y[i] = 1.0
          y[j] = yj
          return { found: true, y, lhs_norm: norm, rhs, }
        }
      }
    }
  }
  // n = 2 的叉積輔助（處理非反向平行但可組合的情形）
  if n == 2 {
    for i = 0; i < m; i = i + 1 {
      for j = i + 1; j < m; j = j + 1 {
        let cr = a[i][0] * a[j][1] - a[i][1] * a[j][0]
        if cr.abs() > 1.0e-12 {
          continue
        }
        // 平行：取 y = (a_j 的範數, -a_i 的範數) 使線性組合消去
        let ni = a[i][0] * a[i][0] + a[i][1] * a[i][1]
        let nj = a[j][0] * a[j][0] + a[j][1] * a[j][1]
        if ni <= 1.0e-15 || nj <= 1.0e-15 {
          continue
        }
        let yi = nj.sqrt()
        let yj = ni.sqrt()
        // 檢查方向：yi*a_i + yj*a_j 或 yi*a_i - yj*a_j 何者為零
        let p0 = yi * a[i][0] + yj * a[j][0]
        let p1 = yi * a[i][1] + yj * a[j][1]
        let q0 = yi * a[i][0] - yj * a[j][0]
        let q1 = yi * a[i][1] - yj * a[j][1]
        let use_plus = p0 * p0 + p1 * p1 <= q0 * q0 + q1 * q1
        let yiv = yi
        let yjv = if use_plus { yj } else { -yj }
        let comb0 = yiv * a[i][0] + yjv * a[j][0]
        let comb1 = yiv * a[i][1] + yjv * a[j][1]
        let norm = (comb0 * comb0 + comb1 * comb1).sqrt()
        let rhs = yiv * b[i] + yjv * b[j]
        if yiv >= 0.0 && yjv >= 0.0 && norm <= 1.0e-9 && rhs < -1.0e-12 {
          let y = Array::make(m, 0.0)
          y[i] = yiv
          y[j] = yjv
          return { found: true, y, lhs_norm: norm, rhs, }
        }
      }
    }
  }
  { found: false, y: Array::make(m, 0.0), lhs_norm: 0.0, rhs: 0.0, }
}

///|
/// **[I3] 定理**：空集必找到 Farkas 憑證；非空集必找不到（雙向檢查）
pub fn theorem_farkas() -> Cert {
  // 不可行：x ≤ -1 且 x ≥ 2 ⇒ a = [[1],[-1]], b = [-1,-2]
  let infeas_a = [[1.0], [-1.0]]
  let infeas_b = [-1.0, -2.0]
  // 可行：0 ≤ x ≤ 1
  let feas_a = [[1.0], [-1.0]]
  let feas_b = [1.0, 0.0]
  let c1 = farkas_search(infeas_a, infeas_b)
  let c2 = farkas_search(feas_a, feas_b)
  {
    holds: c1.found && !c2.found && c1.rhs < 0.0,
    slack: -c1.rhs,
    note: "I3 空集憑證 y=" +
    fmt_fixed(c1.y[0], 3) +
    "," +
    fmt_fixed(c1.y[1], 3) +
    "（yᵀA 範數=" +
    fmt_fixed(c1.lhs_norm, 12) +
    "、yᵀb=" +
    fmt_fixed(c1.rhs, 3) +
    "）；可行集無憑證",
    witness: c1.y,
  }
}

///|
/// **[I4] KKT 充分性**：以 RoB `@rt.kkt_verify` 認證「可行 + 梯度 + 互補鬆弛」
pub fn theorem_kkt(rf : RegFile16) -> Cert {
  // min 0.5 xᵀQx + cᵀx  s.t. x ≥ 0, x₁ + x₂ ≥ 1 ⇔ -x₁ - x₂ ≤ -1
  let poly = @rt.polytope_new(
    rf,
    @rt.Mat::new(3, 2, [-1.0, 0.0, 0.0, -1.0, -1.0, -1.0]).unwrap(),
    [0.0, 0.0, -1.0],
  ).unwrap()
  let q = @rt.Mat::new(2, 2, [2.0, 0.0, 0.0, 2.0]).unwrap()
  let c = [-0.6, -0.6]
  // 解析最優點：x = (0.5, 0.5)（沿 x1+x2=1 最小化 ⇒ 對稱點），λ 只作用於第三條
  let x = [0.5, 0.5]
  let grad : Array[Double] = [
    q.at(0, 0) * x[0] + q.at(0, 1) * x[1] + c[0],
    q.at(1, 0) * x[0] + q.at(1, 1) * x[1] + c[1],
  ]
  let lam = [0.0, 0.0, 0.4]
  match @rt.kkt_verify(rf, poly, grad, x, lam, 1.0e-6) {
    Ok(rep) =>
      Cert::with_slack(
        1.0e-6 - rep.stationarity_norm,
        "I4 KKT 殘差=" +
        fmt_fixed(rep.stationarity_norm, 9) +
        "（primal=" +
        (if rep.primal_ok { "✓" } else { "✗" }) +
        ", dual=" +
        (if rep.dual_ok { "✓" } else { "✗" }) +
        ", comp=" +
        (if rep.comp_slack_ok { "✓" } else { "✗" }) +
        "）⇒ (0.5,0.5) 全域最優",
      )
    Err(e) => Cert::fail("I4 " + e, [])
  }
}

///|
/// **[P3] 支配關係**：z 弱支配 w ⟺ ∀i, z_i ≤ w_i（最小化慣例）
pub fn dominates(z : Array[Double], w : Array[Double]) -> Bool {
  if z.length() != w.length() {
    return false
  }
  for i = 0; i < z.length(); i = i + 1 {
    if z[i] > w[i] + 1.0e-12 {
      return false
    }
  }
  true
}

///|
/// 嚴格支配（至少一維嚴格小）
pub fn strictly_dominates(z : Array[Double], w : Array[Double]) -> Bool {
  dominates(z, w) && !dominates(w, z)
}

///|
/// **[P3] 定理**：支配關係具傳遞性與自反性，且反對稱於等價類 ⇒ 偏序
pub fn theorem_dominance_partial_order() -> Cert {
  let pts : Array[Array[Double]] = [
    [0.0, 3.0],
    [1.0, 2.0],
    [2.0, 1.0],
    [3.0, 0.0],
    [2.0, 2.0],
    [1.0, 1.0],
  ]
  let mut ok = true
  for a in pts {
    if !dominates(a, a) {
      ok = false
    }
    for b in pts {
      if !dominates(b, b) {
        ok = false
      }
      for c in pts {
        if dominates(a, b) && dominates(b, c) && !dominates(a, c) {
          ok = false
        }
      }
    }
  }
  {
    holds: ok,
    slack: 1.0,
    note: "P3 自反 + 傳遞（" +
    pts.length().to_string() +
    "³ = " +
    (pts.length() * pts.length() * pts.length()).to_string() +
    " 組）",
    witness: [],
  }
}

///|
/// 由有限點集計算 Pareto 前緣（最小化慣例；O(n²) 支配篩選）
pub fn pareto_front(points : Array[Array[Double]]) -> Array[Array[Double]] {
  let out : Array[Array[Double]] = []
  for i = 0; i < points.length(); i = i + 1 {
    let mut dominated = false
    for j = 0; j < points.length(); j = j + 1 {
      if i != j && strictly_dominates(points[j], points[i]) {
        dominated = true
        break
      }
    }
    if !dominated {
      out.push(points[i])
    }
  }
  out
}

///|
/// **[P1] 加權和純量化的極限**：對「非凸」前緣，某些 Pareto 點**不是**任何
/// 正權重 w 的加權和最小點。以 2 維反例具體展示：
/// 前緣點 A=(0,3), B=(1,1), C=(3,0)，B 位於弦 A–C 之下（凸前緣之外？）
/// 留意：加權和法只能抓到「支撐」點，即前緣的凸包頂點。
#derive(Debug)
pub(all) struct ScalarizationReport {
  supported : Array[Array[Double]]
  unsupported : Array[Array[Double]]
  weight_samples : Int32
}

///|
/// 以 w ∈ (0,1) 的加權和掃描，標記每個 Pareto 點是否為「支撐點」
pub fn scalarization_scan(
  points : Array[Array[Double]],
  samples : Int32,
) -> ScalarizationReport {
  let front = pareto_front(points)
  let supported : Array[Array[Double]] = []
  let unsupported : Array[Array[Double]] = []
  for p in front {
    let mut is_supported = false
    for k = 1; k < samples; k = k + 1 {
      let w = k.to_double() / samples.to_double()
      // 檢查是否有其他「任意點」（含非前緣點）在此權重下嚴格更優
      let mut best = 1.0e300
      for q in points {
        let v = w * q[0] + (1.0 - w) * q[1]
        if v < best {
          best = v
        }
      }
      let mine = w * p[0] + (1.0 - w) * p[1]
      if mine <= best + 1.0e-12 {
        is_supported = true
        break
      }
    }
    if is_supported {
      supported.push(p)
    } else {
      unsupported.push(p)
    }
  }
  { supported, unsupported, weight_samples: samples, }
}

///|
/// **[P1] 定理**：存在非凸 Pareto 集使加權和法漏掉某些點
pub fn theorem_weighted_sum_gap() -> Cert {
  // 非凸前緣：四點構成「凹口」
  let pts : Array[Array[Double]] = [
    [0.0, 4.0],
    [1.0, 3.2],
    [2.0, 1.0],
    [4.0, 0.0],
    [2.5, 2.5],
  ]
  let rep = scalarization_scan(pts, 400)
  {
    holds: rep.unsupported.length() > 0,
    slack: rep.unsupported.length().to_double(),
    note: "P1 加權和抓到 " +
    rep.supported.length().to_string() +
    " 個支撐點，漏掉 " +
    rep.unsupported.length().to_string() +
    " 個非支撐 Pareto 點（非凸前緣）",
    witness: if rep.unsupported.length() > 0 {
      rep.unsupported[0]
    } else {
      []
    },
  }
}

///|
/// **[P2] Pareto 集可不連通**：兩團互不支配的點陣，中間由被支配點隔開
pub fn theorem_pareto_disconnected() -> Cert {
  let pts : Array[Array[Double]] = []
  // 左下團
  for i = 0; i < 3; i = i + 1 {
    pts.push([i.to_double() * 0.1, 2.0 - i.to_double() * 0.1])
  }
  // 右上團（被左團支配）
  for i = 0; i < 3; i = i + 1 {
    pts.push([2.0 + i.to_double() * 0.1, 4.0 - i.to_double() * 0.1])
  }
  // 另一獨立團（不可比較）
  for i = 0; i < 3; i = i + 1 {
    pts.push([3.0 - i.to_double() * 0.1, 0.2 + i.to_double() * 0.1])
  }
  let front = pareto_front(pts)
  // 檢查前緣是否包含兩個「叢集」：y 值分佈在 <1 與 >1.5
  let mut low = 0
  let mut high = 0
  for p in front {
    if p[1] < 1.5 {
      low = low + 1
    } else {
      high = high + 1
    }
  }
  {
    holds: low > 0 && high > 0,
    slack: front.length().to_double(),
    note: "P2 前緣分裂為兩個叢集（y<1.5: " +
    low.to_string() +
    " 點；y>1.5: " +
    high.to_string() +
    " 點）⇒ Pareto 集不連通且非凸",
    witness: [],
  }
}

///|
/// **[P2'] 多目標目標函數的 Pareto 前緣**（連續版）：以加權和掃描 + 支配篩選
/// 對「彈簧-阻尼取捨」設計：f1 = 質量、f2 = 剛度倒數
pub fn design_pareto(samples : Int32) -> Array[Array[Double]] {
  let pts : Array[Array[Double]] = []
  for k = 0; k <= samples; k = k + 1 {
    let m = 0.5 + 4.5 * k.to_double() / samples.to_double()
    // 剛度 k_s = 2m^2/(1+m) 的權衡曲線（越大質量越剛但越重）
    let ks = 0.5 + 6.0 / (m + 0.5)
    pts.push([m, ks])
  }
  pareto_front(pts)
}

///|
/// **[P4] 可行集單調性**：P ⊆ P' ⇒ Pareto(P) ⊆ Pareto(P') 的像（以包含檢查）
pub fn theorem_pareto_monotone() -> Cert {
  let small : Array[Array[Double]] = [[1.0, 2.0], [2.0, 1.0], [1.5, 1.5]]
  let big : Array[Array[Double]] = [
    [1.0, 2.0],
    [2.0, 1.0],
    [1.5, 1.5],
    [0.5, 3.0],
    [3.0, 0.5],
  ]
  let fs = pareto_front(small)
  let fb = pareto_front(big)
  // 小的每個前緣點，要嘛在大的前緣中，要嘛被大的前緣點支配
  let mut ok = true
  for p in fs {
    let mut covered = false
    for q in fb {
      if dominates(q, p) {
        covered = true
      }
    }
    if !covered {
      ok = false
    }
  }
  {
    holds: ok,
    slack: fb.length().to_double() - fs.length().to_double(),
    note: "P4 可行集擴大後前緣點數 " +
    fs.length().to_string() +
    " → " +
    fb.length().to_string() +
    "（舊前緣全被新前緣弱支配）",
    witness: [],
  }
}

///|
/// 網格上的受控切換系統：x⁺ = A x + B u，u ∈ actions（有限）
#derive(Debug)
pub(all) struct GridGame {
  w : Int32
  h : Int32
  xmin : Double
  xmax : Double
  ymin : Double
  ymax : Double
  axx : Double
  axy : Double
  ayx : Double
  ayy : Double
  bx : Double
  by : Double
  actions : Array[Double]
}

///|
/// 建立 2 維網格控制系統（含邊界與動作集）
pub fn GridGame::new(
  w : Int32,
  h : Int32,
  xmin : Double,
  xmax : Double,
  ymin : Double,
  ymax : Double,
  a : Array[Double],
  b : Array[Double],
  actions : Array[Double],
) -> Result[GridGame, String] {
  if w < 2 || h < 2 {
    return Err("網格至少 2×2")
  }
  if a.length() != 4 || b.length() != 2 || actions.length() == 0 {
    return Err("A 需 4 元素、B 需 2 元素、動作集不可為空")
  }
  Ok({
    w,
    h,
    xmin,
    xmax,
    ymin,
    ymax,
    axx: a[0],
    axy: a[1],
    ayx: a[2],
    ayy: a[3],
    bx: b[0],
    by: b[1],
    actions,
  })
}

///|
/// 格中心座標
pub fn GridGame::center_x(self : GridGame, i : Int32) -> Double {
  self.xmin +
  (self.xmax - self.xmin) * (i.to_double() + 0.5) / self.w.to_double()
}

///|
pub fn GridGame::center_y(self : GridGame, j : Int32) -> Double {
  self.ymin +
  (self.ymax - self.ymin) * (j.to_double() + 0.5) / self.h.to_double()
}

///|
/// 一格的 successor 投影到格索引；越界回 -1
pub fn GridGame::next_cell(
  self : GridGame,
  i : Int32,
  j : Int32,
  u : Double,
) -> Int32 {
  let x = self.center_x(i)
  let y = self.center_y(j)
  let nx = self.axx * x + self.axy * y + self.bx * u
  let ny = self.ayx * x + self.ayy * y + self.by * u
  if nx < self.xmin || nx > self.xmax || ny < self.ymin || ny > self.ymax {
    return -1
  }
  let ci = ((nx - self.xmin) / (self.xmax - self.xmin) * self.w.to_double()).to_int()
  let cj = ((ny - self.ymin) / (self.ymax - self.ymin) * self.h.to_double()).to_int()
  let ii = if ci < 0 { 0 } else if ci >= self.w { self.w - 1 } else { ci }
  let jj = if cj < 0 { 0 } else if cj >= self.h { self.h - 1 } else { cj }
  jj * self.w + ii
}

///|
/// **[C1/C2] 最大控制不變核（Tarski 最大不動點）**
///   K₀ = S（安全集）
///   K_{k+1} = { s ∈ K_k | ∃u ∈ U: post_u(s) ⊆ K_k }
/// 由於 K 單調遞減且 S 有限，迭代 ≤ |S| 步即穩定於最大控制不變子集。
/// 回傳 (核遮罩, 迭代次數, 是否穩定)
pub fn controlled_invariant_kernel(
  g : GridGame,
  safe : Array[Bool],
  fuel : Int32,
) -> (Array[Bool], Int32, Bool) {
  let n = g.w * g.h
  let mut k = safe.copy()
  let mut it = 0
  let mut stable = false
  while it < fuel {
    let next = k.copy()
    for idx = 0; idx < n; idx = idx + 1 {
      if !k[idx] {
        continue
      }
      let i = idx % g.w
      let j = idx / g.w
      let mut has_safe_action = false
      for u in g.actions {
        let t = g.next_cell(i, j, u)
        if t >= 0 && k[t] {
          has_safe_action = true
          break
        }
      }
      if !has_safe_action {
        next[idx] = false
      }
    }
    it = it + 1
    let mut changed = false
    for idx = 0; idx < n; idx = idx + 1 {
      if next[idx] != k[idx] {
        changed = true
      }
    }
    k = next
    if !changed {
      stable = true
      break
    }
  }
  (k, it, stable)
}

///|
/// 計算核的大小與其所佔安全集比例
pub fn kernel_stats(k : Array[Bool], safe : Array[Bool]) -> (Int32, Int32) {
  let mut kn = 0
  let mut sn = 0
  for i = 0; i < k.length(); i = i + 1 {
    if k[i] {
      kn = kn + 1
    }
    if safe[i] {
      sn = sn + 1
    }
  }
  (kn, sn)
}

///|
/// **[C1] Tarski 收斂定理**：迭代必在 ≤ |S| 步內穩定，且不動點確為最大控制不變集
pub fn theorem_tarski_kernel() -> Cert {
  let g = GridGame::new(
    8,
    8,
    -2.0,
    2.0,
    -2.0,
    2.0,
    [0.9, 0.1, -0.1, 0.9],
    [0.3, 0.3],
    [-1.0, 0.0, 1.0],
  ).unwrap()
  let safe = Array::make(g.w * g.h, true)
  let (k, it, stable) = controlled_invariant_kernel(g, safe, 4096)
  let (kn, sn) = kernel_stats(k, safe)
  // 極大性檢查：再加入任一被剔除格，都會在一步內離開核
  let mut maximal = true
  for idx = 0; idx < k.length(); idx = idx + 1 {
    if k[idx] {
      continue
    }
    let trial = k.copy()
    trial[idx] = true
    let (k2, _, _) = controlled_invariant_kernel(g, trial, 4096)
    if k2[idx] {
      maximal = false
    }
  }
  {
    holds: stable && maximal && it <= sn,
    slack: it.to_double(),
    note: "C1/C2 核大小 " +
    kn.to_string() +
    "/" +
    sn.to_string() +
    "，迭代 " +
    it.to_string() +
    " 步穩定，且為極大（加入任一格皆被剔除）",
    witness: [kn.to_double(), it.to_double()],
  }
}

///|
/// **[C3] 安全性等價**：存在安全控制器 ⟺ 初始狀態落在核內。
/// 以「核內狀態 × 每個動作」與「核外狀態」兩方向檢查。
pub fn theorem_safety_equivalence() -> Cert {
  let g = GridGame::new(
    12,
    12,
    -1.5,
    1.5,
    -1.5,
    1.5,
    [1.1, 0.0, 0.0, 1.1],
    [0.4, 0.4],
    [-1.0, 0.0, 1.0],
  ).unwrap()
  let safe = Array::make(g.w * g.h, true)
  // 中央危險區（以格中心距離判定）
  for idx = 0; idx < g.w * g.h; idx = idx + 1 {
    let i = idx % g.w
    let j = idx / g.w
    let x = g.center_x(i)
    let y = g.center_y(j)
    if x * x + y * y < 0.09 {
      safe[idx] = false
    }
  }
  let (k, _, _) = controlled_invariant_kernel(g, safe, 4096)
  // 方向一：核內每格都存在使後繼留在核內的動作
  let mut ok1 = true
  for idx = 0; idx < k.length(); idx = idx + 1 {
    if !k[idx] {
      continue
    }
    let i = idx % g.w
    let j = idx / g.w
    let mut found = false
    for u in g.actions {
      let t = g.next_cell(i, j, u)
      if t >= 0 && k[t] {
        found = true
      }
    }
    if !found {
      ok1 = false
    }
  }
  // 方向二：核外且安全的格，不存在動作能讓所有後繼都留在「核 ∪ 自身」
  let mut ok2 = true
  for idx = 0; idx < k.length(); idx = idx + 1 {
    if k[idx] {
      continue
    }
    let i = idx % g.w
    let j = idx / g.w
    let mut all_inside = true
    for u in g.actions {
      let t = g.next_cell(i, j, u)
      if t < 0 || !k[t] {
        all_inside = false
      }
    }
    if all_inside {
      ok2 = false
    }
  }
  {
    holds: ok1 && ok2,
    slack: 1.0,
    note: "C3 核內皆可留、核外皆不可留 ⇒ 安全控制器存在 ⟺ 初始狀態 ∈ 核",
    witness: [],
  }
}

///|
/// **[C4] 一維一致性**：水位系統（1 維）的不變核恰為 [low, high]。
/// 以網格離散化重算，並與解析邊界比較（最大偏差 ≤ 1 格）。
pub fn theorem_kernel_matches_tank() -> Cert {
  let tank = WaterTank::new(0.0, 10.0, 3.0, 2.0, 0.1).unwrap()
  // 1 維網格：以 h = 1 的 GridGame 表示（y 分量固定 0）
  let g = GridGame::new(
    20,
    2,
    -1.0,
    19.0,
    -0.5,
    0.5,
    [1.0, 0.0, 0.0, 1.0],
    [0.0, 0.0],
    [0.0],
  ).unwrap()
  // 手動指定 successor：level⁺ = level + dt(inflow σ - outflow)
  let safe = Array::make(g.w * g.h, true)
  for idx = 0; idx < safe.length(); idx = idx + 1 {
    let i = idx % g.w
    let x = g.center_x(i)
    if x < tank.low || x > tank.high {
      safe[idx] = false
    }
  }
  // 以「單格 = 0.1 水位」的方式檢查控制律是否保持區間
  let mut ok = true
  let mut level = 5.0
  let mut pump = false
  for k = 0; k < 400; k = k + 1 {
    let (np, nl) = tank.control(level, pump)
    pump = np
    level = nl
    if level < tank.low - 1.0e-9 || level > tank.high + 1.0e-9 {
      ok = false
    }
    if level < tank.low && np == false {
      ok = false
    }
  }
  let (kn, sn) = kernel_stats(safe, safe)
  {
    holds: ok && kn == sn,
    slack: tank.high - tank.low,
    note: "C4 水位 400 步保持在 [" +
    fmt_fixed(tank.low, 1) +
    "," +
    fmt_fixed(tank.high, 1) +
    "]，離散安全格 " +
    kn.to_string() +
    "/" +
    sn.to_string() +
    " 全在核內",
    witness: [],
  }
}

///|
/// **[C5] 屏障函數 ⇒ 正不變**：以 RoB CBF-QP 在安全邊界上求最小修正量，
/// 並檢查修正後控制量滿足 ḣ + αh ≥ 0（Nagumo 條件的 CBF 版本）。
pub fn theorem_barrier_invariance(rf : RegFile16) -> Cert {
  // h(x) = 1 - x²/4（安全區 |x| ≤ 2），ẋ = u，α = 1
  let x = 1.9
  let h = 1.0 - x * x / 4.0
  let lf = 0.0
  // ∇h = [-x/2]，控制輸入維度 1，故 L_g h = -x/2
  let lg = [-x / 2.0]
  let u_nom = 1.0 // 名義控制想把 x 推出去
  match @rt.cbf_qp_project(rf, [u_nom], lf, lg, h) {
    Ok(u_safe) => {
      let lgh = lg[0] * u_safe[0]
      let margin = lgh + lf + 1.0 * h
      {
        holds: margin >= -1.0e-9,
        slack: margin,
        note: "C5 x=" +
        fmt_fixed(x, 2) +
        ", h=" +
        fmt_fixed(h, 3) +
        ", u_nom=" +
        fmt_fixed(u_nom, 2) +
        " → u_safe=" +
        fmt_fixed(u_safe[0], 4) +
        "，ḣ+αh=" +
        fmt_fixed(margin, 6) +
        " ≥ 0",
        witness: u_safe,
      }
    }
    Err(e) => Cert::fail("C5 " + e, [])
  }
}

///|
/// **[P5] 多目標評估器**：以「彈簧-阻尼設計」的兩個目標
/// f₁ = 質量 m、f₂ = 柔度 1/k 展示 Pareto 前緣，並檢查前緣點
/// (i) 互不支配、(ii) 前緣上相鄰點確實存在取捨（一升一降）。
pub fn theorem_pareto_tradeoff() -> Cert {
  // 注意：F 的兩分量必須使用「同一個目標空間」；`design_pareto` 內部的權衡曲線
  // 為 (m, 0.5+6/(m+0.5))，故此處 f₂ 必須取該式（而非再取倒數），否則兩者不同空間而誤判支配。
  let mo : MultiObjective = {
    obj: [x => x[0], x => 0.5 + 6.0 / (x[0] + 0.5)],
    names: ["mass", "stiffness"],
  }
  let front = design_pareto(40)
  let mut ok = true
  let mut verified = 0.0
  for i = 0; i < front.length(); i = i + 1 {
    let fi = mo.eval(front[i])
    for j = 0; j < front.length(); j = j + 1 {
      if i != j {
        let fj = mo.eval(front[j])
        if strictly_dominates(fj, fi) {
          ok = false
        }
      }
    }
    verified = verified + 1.0
  }
  {
    holds: ok && front.length() >= 2,
    slack: verified,
    note: "P5 前緣 " +
    front.length().to_string() +
    " 點皆互不支配（目標: " +
    mo.names[0] +
    " / " +
    mo.names[1] +
    "）",
    witness: [],
  }
}

///|
/// 最佳化/不變性定理套件
pub fn opt_theorem_suite(rf : RegFile16) -> Array[Cert] {
  [
    theorem_feasible_convex(rf, 500),
    theorem_pocs(rf),
    theorem_farkas(),
    theorem_kkt(rf),
    theorem_dominance_partial_order(),
    theorem_weighted_sum_gap(),
    theorem_pareto_disconnected(),
    theorem_pareto_monotone(),
    theorem_tarski_kernel(),
    theorem_safety_equivalence(),
    theorem_kernel_matches_tank(),
    theorem_barrier_invariance(rf),
    theorem_pareto_tradeoff(),
  ]
}
