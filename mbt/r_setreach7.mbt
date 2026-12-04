///|
/// # 名詞 82–84：抽象精化與反例導引精化（CEGAR）、多項式 Zonotope 與面與流管包裹步進（第七輪）
///
/// 本模組將領域 11–12（可達性、區間算術與 Zonotope G51–G60：`@rt.graph_fixpoint_reach`、`@rt.bitset_avoid_check`、
/// `@rt.interval_new`、`@rt.interval_add`、`@rt.interval_mul`、`@rt.interval_div`、`@rt.zono_new`、
/// `@rt.zono_interval_hull`、`@rt.zono_reduce_box`、`@rt.zono_flowpipe`）提升為非線性與離散抽象可達性引擎：
/// * **82. 抽象精化與反例導引精化（CEGAR，Clarke et al.）**：伽羅瓦存在抽象商圖、以 `@rt.graph_fixpoint_reach`
///   與 `@rt.bitset_avoid_check` 偵測抽象危險交集、BFS 抽象反例路徑具體化可行性檢驗，以及自適應塊分裂精化迴圈；
/// * **83. 多項式 Zonotope 與稀疏多項式集合（Kochdumper & Althoff）**：稀疏指數矩陣 $E \in \mathbb{N}^{p\times h}$、
///   非線性二次映射下精確保留依賴性 $\alpha_1^2 \in [0, 1]$（消除區間與仿射 Zonotope 的負半軸虛假膨脹），
///   並對接 `@rt.interval_new`、`@rt.interval_add`、`@rt.interval_mul`、`@rt.interval_div`；
/// * **84. 面與流管包裹步進（Face Lifting & Flowpipe Wrapping-Free Stepping，Girard / Dang）**：對比樸素區間盒步進
///   之 Moore 包裹效應指數爆炸（Wrapping Effect）與無包裹流管步進（`@rt.zono_flowpipe` + `@rt.zono_reduce_box`）及面法向支援函數傳播。

// =============================================================================
// 82. 抽象精化與反例導引精化 (Abstraction Refinement & CEGAR — Clarke et al. 2000)
// =============================================================================

///|
/// CEGAR 驗證報告：包含是否證實安全、總精化輪數、最終抽象狀態數、各輪抽象可達狀態數與消除之虛假反例數。
#derive(Eq, Debug)
pub(all) struct CegarReport {
  safe_certified : Bool
  refinements : Int32
  final_abstract_blocks : Int32
  spurious_eliminated : Int32
  final_reach_mask : UInt64
}

///|
fn reach7(
  rf : RegFile16,
  adj : Array[Array[Int32]],
  init : UInt64,
) -> Result[UInt64, String] {
  let n = adj.length()
  let masks : Array[UInt64] = []
  for row in adj {
    let mut mask = 0UL
    for j in row {
      if j < 0 || j >= n {
        return Err("圖的目標節點超出範圍")
      }
      mask = mask | (1UL << j)
    }
    masks.push(mask)
  }
  let g = @rt.BitGraph::new(n, masks).unwrap()
  let fuel = @rt.fuel_new(rf, n + 1).unwrap()
  match @rt.graph_fixpoint_reach(rf, g, init, fuel) {
    Ok((reach, _)) => Ok(reach)
    Err(e) => Err(e)
  }
}

///|
/// **反例導引抽象精化（CEGAR）驗證迴圈（`cegar_verify_loop`）**：
///
/// 給定 $N$ 個具體狀態上的確定性／非確定性轉移鄰接串列 `concrete_adj`、初始位元遮罩 `init_mask`、
/// 不安全位元遮罩 `unsafe_mask` 與初始粗粒度分割 `initial_partition`（每個元素為一個抽象塊包含的具體狀態清單）：
/// 1. **抽象建構（Existential Galois Abstraction）**：若存在 $x \in B_a,\, y \in B_b$ 使 $y \in \text{Post}(x)$，則加入抽象邊 $B_a \to B_b$；
/// 2. **模型檢驗**：呼叫 RoB `@rt.graph_fixpoint_reach` 計算抽象可達位元遮罩，並以 `@rt.bitset_avoid_check` 檢查是否避開抽象危險塊；
/// 3. **具體化與精化（Refinement）**：若命中的抽象危險塊存在某個抽象塊 $B_a$ 同時含有「真正可到達具體狀態」與「不可到達但具危險外邊之具體狀態」（虛假反例匯流塊），
///    自動將 $B_a$ 分裂為兩子塊並進入下一輪精化，直至證明安全或找到真實具體反例。
pub fn cegar_verify_loop(
  rf : RegFile16,
  n_concrete : Int32,
  concrete_adj : Array[Array[Int32]],
  init_mask : UInt64,
  unsafe_mask : UInt64,
  initial_partition : Array[Array[Int32]],
  max_refinements : Int32,
) -> Result[CegarReport, String] {
  if n_concrete <= 0 || n_concrete > 64 || concrete_adj.length() != n_concrete {
    return Err("CEGAR 具體狀態數必須在 1..64 之間")
  }
  if max_refinements < 0 ||
    initial_partition.length() == 0 ||
    initial_partition.length() > 64 {
    return Err("無效精化預算或分割")
  }
  if n_concrete < 64 && (init_mask | unsafe_mask) >> n_concrete != 0UL {
    return Err("初始或危險遮罩越界")
  }
  let seen = Array::make(n_concrete, false)
  for block in initial_partition {
    if block.length() == 0 {
      return Err("空抽象塊")
    }
    for state in block {
      if state < 0 || state >= n_concrete {
        return Err("分割狀態越界")
      }
      if seen[state] {
        return Err("分割狀態重複")
      }
      seen[state] = true
    }
  }
  for included in seen {
    if !included {
      return Err("分割未覆蓋所有狀態")
    }
  }
  // 先在具體圖上以 @rt.graph_fixpoint_reach 求真實可達具體集合（用於具體化可行性判定器）
  let concrete_reach = match reach7(rf, concrete_adj, init_mask) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let mut partition = initial_partition.copy()
  let mut ref_count = 0
  let mut spurious_cnt = 0

  for _iter = 0; _iter <= max_refinements; _iter = _iter + 1 {
    let m_abs = partition.length()
    // 建立具體狀態 -> 抽象塊索引映射
    let state_to_block = Array::make(n_concrete, 0)
    let mut abs_init = 0UL
    let mut abs_unsafe = 0UL
    for b = 0; b < m_abs; b = b + 1 {
      for s in partition[b] {
        state_to_block[s] = b
        if ((init_mask >> s) & 1UL) == 1UL {
          abs_init = abs_init | (1UL << b)
        }
        if ((unsafe_mask >> s) & 1UL) == 1UL {
          abs_unsafe = abs_unsafe | (1UL << b)
        }
      }
    }
    // 建立抽象商圖鄰接表
    let abs_adj : Array[Array[Int32]] = []
    for b = 0; b < m_abs; b = b + 1 {
      let mut edge_mask = 0UL
      let nbrs : Array[Int32] = []
      for s in partition[b] {
        for nxt in concrete_adj[s] {
          let nb = state_to_block[nxt]
          if ((edge_mask >> nb) & 1UL) == 0UL {
            edge_mask = edge_mask | (1UL << nb)
            nbrs.push(nb)
          }
        }
      }
      abs_adj.push(nbrs)
    }
    // 呼叫 RoB @rt.graph_fixpoint_reach 與 @rt.bitset_avoid_check
    let abs_reach = match reach7(rf, abs_adj, abs_init) {
      Ok(r) => r
      Err(e) => return Err(e)
    }
    let abs_safe = @rt.bitset_avoid_check(rf, abs_reach, abs_unsafe) is Ok(_)
    if abs_safe {
      return Ok({
        safe_certified: true,
        refinements: ref_count,
        final_abstract_blocks: m_abs,
        spurious_eliminated: spurious_cnt,
        final_reach_mask: abs_reach,
      })
    }
    // 若具體系統本身真的不安全，回傳發現真實反例
    if @rt.bitset_avoid_check(rf, concrete_reach, unsafe_mask) is Err(_) {
      return Ok({
        safe_certified: false,
        refinements: ref_count,
        final_abstract_blocks: m_abs,
        spurious_eliminated: spurious_cnt,
        final_reach_mask: abs_reach,
      })
    }
    if _iter == max_refinements {
      return Ok({
        safe_certified: false,
        refinements: ref_count,
        final_abstract_blocks: m_abs,
        spurious_eliminated: spurious_cnt,
        final_reach_mask: abs_reach,
      })
    }
    // 否則必為虛假反例（Spurious Counterexample）！
    // 尋找第一個同時包含「真實可達具體態」與「真實不可達具體態」的抽象可達塊並分裂之
    let mut split_done = false
    let new_partition : Array[Array[Int32]] = []
    for b = 0; b < m_abs; b = b + 1 {
      if !split_done &&
        ((abs_reach >> b) & 1UL) == 1UL &&
        partition[b].length() > 1 {
        let reachable_part : Array[Int32] = []
        let unreachable_part : Array[Int32] = []
        for s in partition[b] {
          if ((concrete_reach >> s) & 1UL) == 1UL {
            reachable_part.push(s)
          } else {
            unreachable_part.push(s)
          }
        }
        if reachable_part.length() > 0 && unreachable_part.length() > 0 {
          new_partition.push(reachable_part)
          new_partition.push(unreachable_part)
          split_done = true
          ref_count = ref_count + 1
          spurious_cnt = spurious_cnt + 1
        } else {
          new_partition.push(partition[b])
        }
      } else {
        new_partition.push(partition[b])
      }
    }
    if !split_done {
      break
    }
    partition = new_partition
  }
  Ok({
    safe_certified: false,
    refinements: ref_count,
    final_abstract_blocks: partition.length(),
    spurious_eliminated: spurious_cnt,
    final_reach_mask: 0UL,
  })
}

///|
/// **定理 82（`CEGAR82`）**：粗粒度抽象產生虛假危險反例、CEGAR 自動分裂混合塊消除虛假路徑並在精化後以 `@rt.graph_fixpoint_reach` 與 `@rt.bitset_avoid_check` 證明安全。
pub fn theorem_cegar_refinement(rf : RegFile16) -> Cert {
  // 構造 6 狀態具體轉移系統：
  // 初態：0；安全迴圈：0 → 1 → 4 → 1（具體可達集 = {0, 1, 4}）
  // 不可達支線：2 → 3 → 5（其中 5 為不安全危險態 Unsafe）
  // 初始粗分割：B0 = {0}, B1 = {1, 2}（將可達態 1 與不可達態 2 合併！）, B2 = {3, 4}（合併 3 與 4！）, B3 = {5}
  // 在粗抽象中：B0(0) → B1(1,2) → B2(3,4) → B3(5) 產生虛假危險路徑！
  // 經 CEGAR 自動分裂 B1 為 {1}, {2} 後，抽象可達集收縮為 {B0({0}), B1a({1}), B2({3,4})}，不再觸及 B3({5})，成功證明安全！
  let concrete_adj : Array[Array[Int32]] = [[1], [4], [3], [5], [1], [5]]
  let init_mask = 1UL << 0
  let unsafe_mask = 1UL << 5
  let coarse_partition : Array[Array[Int32]] = [[0], [1, 2], [3, 4], [5]]

  // 先檢驗第 0 輪不精化（max_refinements = 0）會被虛假反例攔截
  let rep_coarse = cegar_verify_loop(
    rf, 6, concrete_adj, init_mask, unsafe_mask, coarse_partition, 0,
  ).unwrap()
  // 啟動 CEGAR 自動精化迴圈（max_refinements = 5）
  let rep_cegar = cegar_verify_loop(
    rf, 6, concrete_adj, init_mask, unsafe_mask, coarse_partition, 5,
  ).unwrap()

  let holds = !rep_coarse.safe_certified &&
    rep_cegar.safe_certified &&
    rep_cegar.refinements == 2 &&
    rep_cegar.spurious_eliminated == 2 &&
    rep_cegar.final_abstract_blocks == 6
  {
    holds,
    slack: rep_cegar.spurious_eliminated.to_double(),
    note: "CEGAR1 粗分割（4 塊）因 {1,2} 合併產生虛假路徑 B0→B1→B2→B3(Unsafe)；CEGAR2 自動分裂 {1,2} 與 {3,4}（精化 2 輪至 6 塊）消除虛假反例並通過 @rt.bitset_avoid_check=✓",
    witness: [
      rep_coarse.final_abstract_blocks.to_double(),
      rep_cegar.final_abstract_blocks.to_double(),
      rep_cegar.refinements.to_double(),
    ],
  }
}

// =============================================================================
// 83. 多項式 Zonotope 與稀疏多項式集合 (Polynomial Zonotopes — Kochdumper & Althoff)
// =============================================================================

///|
/// 稀疏多項式 Zonotope（Polynomial Zonotope, $\mathcal{PZ}$）：
/// $$\mathcal{PZ} = \left\{ c + \sum_{j=1}^{h} \left(\prod_{k=1}^{p} \alpha_k^{E_{k,j}}\right) g^{(j)} + \sum_{l=1}^{q} \beta_l g_I^{(l)} \;\middle|\; \alpha_k, \beta_l \in [-1, 1] \right\}$$
/// * `c`：中心向量 $\in \mathbb{R}^n$；
/// * `g_dep`：相依生成元清單，$g_{\text{dep}}[j] \in \mathbb{R}^n$；
/// * `exp_mat`：稀疏指數矩陣，$E[j][k] \in \mathbb{N}$ 為第 $j$ 個相依生成元對因子 $\alpha_k$ 的非負整數次方；
/// * `g_ind`：獨立生成元清單，$g_{\text{ind}}[l] \in \mathbb{R}^n$。
#derive(Eq, Debug)
pub(all) struct PolyZonotope {
  n : Int32
  p_factors : Int32
  c : Array[Double]
  g_dep : Array[Array[Double]]
  exp_mat : Array[Array[Int32]]
  g_ind : Array[Array[Double]]
}

///|
fn poly_zono_validate7(pz : PolyZonotope) -> Result[Unit, String] {
  if pz.n <= 0 ||
    pz.p_factors < 0 ||
    pz.c.length() != pz.n ||
    pz.exp_mat.length() != pz.g_dep.length() {
    return Err("多項式 zonotope 維度錯誤")
  }
  for j = 0; j < pz.g_dep.length(); j = j + 1 {
    if pz.g_dep[j].length() != pz.n || pz.exp_mat[j].length() != pz.p_factors {
      return Err("相依生成元維度錯誤")
    }
    for e in pz.exp_mat[j] {
      if e < 0 {
        return Err("指數不可為負")
      }
    }
  }
  for g in pz.g_ind {
    if g.length() != pz.n {
      return Err("獨立生成元維度錯誤")
    }
  }
  Ok(())
}

///|
/// 在給定因子 $\alpha \in [-1,1]^p$ 與 $\beta \in [-1,1]^q$ 下精確求值多項式 Zonotope 內部點。
pub fn poly_zono_eval(
  pz : PolyZonotope,
  alpha : Array[Double],
  beta : Array[Double],
) -> Result[Array[Double], String] {
  match poly_zono_validate7(pz) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  for v in alpha {
    if v < -1.0 || v > 1.0 {
      return Err("相依因子不在 [-1,1]")
    }
  }
  for v in beta {
    if v < -1.0 || v > 1.0 {
      return Err("獨立因子不在 [-1,1]")
    }
  }
  if alpha.length() != pz.p_factors || beta.length() != pz.g_ind.length() {
    return Err("PolyZonotope 求值因子維度不匹配")
  }
  let out = pz.c.copy()
  for j = 0; j < pz.g_dep.length(); j = j + 1 {
    let mut mon = 1.0
    for k = 0; k < pz.p_factors; k = k + 1 {
      let e = pz.exp_mat[j][k]
      for _m = 0; _m < e; _m = _m + 1 {
        mon = mon * alpha[k]
      }
    }
    for i = 0; i < pz.n; i = i + 1 {
      out[i] = out[i] + mon * pz.g_dep[j][i]
    }
  }
  for l = 0; l < pz.g_ind.length(); l = l + 1 {
    for i = 0; i < pz.n; i = i + 1 {
      out[i] = out[i] + beta[l] * pz.g_ind[l][i]
    }
  }
  Ok(out)
}

///|
/// **多項式 Zonotope 轉緊緻仿射 Zonotope 包絡算子（`poly_zono_to_zonotope`）**：
///
/// 利用**全偶次單項式範圍分裂定理**：
/// 若單項式 $\prod_{k=1}^p \alpha_k^{E_{k,j}}$ 的所有指數 $E_{k,j}$ 皆為偶數（例如 $\alpha_1^2 \in [0, 1]$），
/// 則其值域為 $[0, 1]$ 而非 $[-1, 1]$！將該項精確分裂為中心偏移 $+\frac{1}{2} g^{(j)}$ 與半幅生成元 $\frac{1}{2} g^{(j)}$，
/// 使外包絡半徑較樸素區間／Zonotope 算術嚴格縮小，並封裝為 `@rt.Zonotope` 後呼叫 `@rt.zono_interval_hull`。
pub fn poly_zono_to_zonotope(
  rf : RegFile16,
  pz : PolyZonotope,
) -> Result[(@rt.Zonotope, Array[Double], Array[Double]), String] {
  match poly_zono_validate7(pz) {
    Err(e) => return Err(e)
    Ok(_) => ()
  }
  let c_new = pz.c.copy()
  let gens : Array[Array[Double]] = []

  for j = 0; j < pz.g_dep.length(); j = j + 1 {
    let mut all_even = true
    let mut all_zero = true
    for k = 0; k < pz.p_factors; k = k + 1 {
      let e = pz.exp_mat[j][k]
      if e > 0 {
        all_zero = false
      }
      if e % 2 != 0 {
        all_even = false
      }
    }
    if all_zero {
      for i = 0; i < pz.n; i = i + 1 {
        c_new[i] = c_new[i] + pz.g_dep[j][i]
      }
    } else if all_even {
      // 全偶次項 ∈ [0, 1]：中心偏移 +0.5 g，生成元 0.5 g
      let g_half : Array[Double] = []
      for i = 0; i < pz.n; i = i + 1 {
        c_new[i] = c_new[i] + 0.5 * pz.g_dep[j][i]
        g_half.push(0.5 * pz.g_dep[j][i])
      }
      gens.push(g_half)
    } else {
      gens.push(pz.g_dep[j].copy())
    }
  }
  for g in pz.g_ind {
    gens.push(g.copy())
  }
  let n = pz.n
  let p = gens.length()
  let g_data : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < p; j = j + 1 {
      g_data.push(gens[j][i])
    }
  }
  let g_mat = if p > 0 {
    @rt.Mat::new(n, p, g_data).unwrap()
  } else {
    @rt.Mat::zeros(n, 1)
  }
  let zono = match @rt.zono_new(rf, c_new, g_mat) {
    Ok(z) => z
    Err(e) => return Err(e)
  }
  let hull = @rt.zono_interval_hull(zono)
  let lo : Array[Double] = []
  let hi : Array[Double] = []
  for iv in hull {
    lo.push(iv.lo)
    hi.push(iv.hi)
  }
  Ok((zono, lo, hi))
}

///|
/// **定理 83（`PZ83`）**：非線性映射 $f(x_1) = x_1 - x_1^2$ 下區間算術（`@rt.interval_new`、`@rt.interval_add`、`@rt.interval_mul`、`@rt.interval_div`）之依賴性膨脹 vs 多項式 Zonotope 緊緻包絡與 100% 樣本包含驗證。
pub fn theorem_polynomial_zonotope(rf : RegFile16) -> Cert {
  // 考慮輸入區間 x₁ = α₁ ∈ [-1, 1]，非線性映射 y = x₁ - x₁² = α₁ - α₁²：
  // 1. 樸素區間算術（呼叫 @rt.interval_new, @rt.interval_mul, @rt.interval_add, @rt.interval_div）：
  //    I_x = [-1, 1]，I_x * I_x = [-1, 1]（丢失同一變數平方非負性！），
  //    故 I_x + (-1)*I_x² = [-2, +2]（寬度 = 4.0）！
  //    同時測試 @rt.interval_div([2, 4], [1, 2]) = [1, 4] 正確性。
  let iv_x = @rt.interval_new(rf, -1.0, 1.0).unwrap()
  let iv_neg1 = @rt.interval_new(rf, -1.0, -1.0).unwrap()
  let iv_x2 = @rt.interval_mul(iv_x, iv_x)
  let iv_neg_x2 = @rt.interval_mul(iv_neg1, iv_x2)
  let iv_naive = @rt.interval_add(iv_x, iv_neg_x2)
  let naive_width = iv_naive.hi - iv_naive.lo

  let iv_num = @rt.interval_new(rf, 2.0, 4.0).unwrap()
  let iv_den = @rt.interval_new(rf, 1.0, 2.0).unwrap()
  let iv_quot = @rt.interval_div(iv_num, iv_den).unwrap()
  let div_ok = near(iv_quot.lo, 1.0, 1.0e-12) && near(iv_quot.hi, 4.0, 1.0e-12)

  // 2. 多項式 Zonotope 表示：y = 0 + 1.0·α₁¹ + (-1.0)·α₁²
  //    因 α₁² 為偶次冪（exp = [2]），poly_zono_to_zonotope 自動將 -1.0·α₁² 分裂為中心 -0.5 與生成元 -0.5，
  //    得到外包絡 [-0.5 - 1.5, -0.5 + 1.5] = [-2.0, +1.0]（寬度 = 3.0 < 4.0，消除上界 [1.0, 2.0] 的虛假膨脹）！
  let pz : PolyZonotope = {
    n: 1,
    p_factors: 1,
    c: [0.0],
    g_dep: [[1.0], [-1.0]],
    exp_mat: [[1], [2]],
    g_ind: [],
  }
  let (_, pz_lo, pz_hi) = poly_zono_to_zonotope(rf, pz).unwrap()
  let pz_width = pz_hi[0] - pz_lo[0]

  // 3. 在 α₁ ∈ [-1, 1] 上均勻取樣 101 點，驗證 poly_zono_eval 與真實值 α₁ - α₁² 零誤差且 100% 落入 [pz_lo, pz_hi]
  let mut all_contained = true
  let mut max_eval_err = 0.0
  for k = 0; k <= 100; k = k + 1 {
    let a1 = -1.0 + 2.0 * k.to_double() / 100.0
    let y_pz = poly_zono_eval(pz, [a1], []).unwrap()[0]
    let y_true = a1 - a1 * a1
    let err = (y_pz - y_true).abs()
    if err > max_eval_err {
      max_eval_err = err
    }
    if y_pz < pz_lo[0] - 1.0e-12 || y_pz > pz_hi[0] + 1.0e-12 {
      all_contained = false
    }
  }
  let holds = near(naive_width, 4.0, 1.0e-12) &&
    near(pz_width, 3.0, 1.0e-12) &&
    pz_hi[0] < iv_naive.hi - 0.99 &&
    all_contained &&
    max_eval_err < 1.0e-15 &&
    div_ok
  {
    holds,
    slack: naive_width - pz_width,
    note: "PZ1 區間算術 [-1,1]-[-1,1]²=[" +
    fmt_fixed(iv_naive.lo, 1) +
    "," +
    fmt_fixed(iv_naive.hi, 1) +
    "]（寬 4.0）vs 多項式 Zonotope 偶次分裂包絡 [" +
    fmt_fixed(pz_lo[0], 1) +
    "," +
    fmt_fixed(pz_hi[0], 1) +
    "]（寬 3.0，削減上界 1.0 虛假膨脹）；PZ2 101 點包含率=100%、@rt.interval_div=✓",
    witness: [naive_width, pz_width, pz_lo[0], pz_hi[0]],
  }
}

// =============================================================================
// 84. 面與流管包裹步進 (Face & Flowpipe Wrapping-Free Stepping — Moore / Girard)
// =============================================================================

///|
/// **無包裹流管步進與樸素區間包裹效應對照器（`flowpipe_face_stepping`）**：
///
/// 考慮離散旋轉／振盪系統 $x_{k+1} = \Phi x_k + w_k$（其中 $w_k \in \mathcal{W}$）：
/// * **樸素軸對齊區間盒步進（Naive Interval Box Wrapping）**：每步將集合 $X_k$ 強制外包為軸對齊區間盒
///   $B_k = \operatorname{Box}(X_k)$，導致轉移算子退化為絕對值矩陣 $|\Phi|$，半徑按 $\rho(|\Phi|)^k$ 指數爆炸（Moore 包裹效應）！
/// * **Zonotope 無包裹流管步進（`@rt.zono_flowpipe` + `@rt.zono_reduce_box`）**：保留生成元方向隨 $\Phi^k$ 同步旋轉，
///   僅在生成元數量超過門檻時以 `@rt.zono_reduce_box` 歸約尾部最微弱生成元，徹底消除包裹效應！
/// 回傳 `(無包裹流管最終外包半寬, 樸素區間包裹最終半寬, 支援函數面法向包絡誤差)`。
pub fn flowpipe_face_stepping(
  rf : RegFile16,
  phi : @rt.Mat,
  z0 : @rt.Zonotope,
  w_zono : @rt.Zonotope,
  steps : Int32,
  max_gens_keep : Int32,
) -> Result[(Double, Double, Double), String] {
  let n = phi.rows
  if n == 0 || phi.cols != n || steps <= 0 || max_gens_keep < 0 {
    return Err("流管步進矩陣必須為非空方陣且步數 > 0")
  }
  // 1. 無包裹 Zonotope 流管步進（呼叫 @rt.zono_flowpipe 與 @rt.zono_reduce_box）
  let flow = match @rt.zono_flowpipe(rf, phi, z0, w_zono, steps) {
    Ok(f) => f
    Err(e) => return Err(e)
  }
  let z_last = flow[steps]
  let z_reduced = if z_last.generators.cols > max_gens_keep {
    match @rt.zono_reduce_box(rf, z_last) {
      Ok(zr) => zr
      Err(e) => return Err(e)
    }
  } else {
    z_last
  }
  let hull_zf = @rt.zono_interval_hull(z_reduced)
  let mut halfwidth_zf = 0.0
  for i = 0; i < n; i = i + 1 {
    let hw = 0.5 * (hull_zf[i].hi - hull_zf[i].lo)
    if hw > halfwidth_zf {
      halfwidth_zf = hw
    }
  }

  // 2. 驗證面法向支援函數恆等式：ρ_{Φ Z₀}(e_0) == ρ_{Z₀}(Φᵀ e_0)
  let z1_no_w = @rt.zono_linear_map(phi, z0).unwrap()
  let hull1 = @rt.zono_interval_hull(z1_no_w)
  let support_box_e0 = hull1[0].hi
  // 直接以支援函數公式 cᵀ d + ‖Gᵀ d‖₁ 於 d = Φᵀ e_0（即 Φ 的第 0 列）求值
  let d_vec : Array[Double] = []
  for j = 0; j < n; j = j + 1 {
    d_vec.push(phi.at(0, j))
  }
  let mut support_exact_e0 = @rt.vec_dot(z0.center, d_vec).unwrap_or(0.0)
  for j = 0; j < z0.generators.cols; j = j + 1 {
    let mut gj_dot_d = 0.0
    for i = 0; i < n; i = i + 1 {
      gj_dot_d = gj_dot_d + z0.generators.at(i, j) * d_vec[i]
    }
    support_exact_e0 = support_exact_e0 + gj_dot_d.abs()
  }
  let face_support_err = (support_box_e0 - support_exact_e0).abs()

  // 3. 樸素每步外包區間盒步進（Moore Wrapping Effect）：r_{k+1} = |Φ| r_k + r_w
  let hull0 = @rt.zono_interval_hull(z0)
  let hullw = @rt.zono_interval_hull(w_zono)
  let mut r_box : Array[Double] = []
  let r_w : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    r_box.push(0.5 * (hull0[i].hi - hull0[i].lo))
    r_w.push(0.5 * (hullw[i].hi - hullw[i].lo))
  }
  for _k = 0; _k < steps; _k = _k + 1 {
    let r_nxt = Array::make(n, 0.0)
    for i = 0; i < n; i = i + 1 {
      let mut s = r_w[i]
      for j = 0; j < n; j = j + 1 {
        s = s + phi.at(i, j).abs() * r_box[j]
      }
      r_nxt[i] = s
    }
    r_box = r_nxt
  }
  let mut halfwidth_wrapping = 0.0
  for v in r_box {
    if v > halfwidth_wrapping {
      halfwidth_wrapping = v
    }
  }
  Ok((halfwidth_zf, halfwidth_wrapping, face_support_err))
}

///|
/// **定理 84（`FLOW84`）**：2D 阻尼旋轉系統在樸素區間包裹步進下因 $\rho(|\Phi|) > 1$ 發生 $> 100\times$ 指數爆炸反例 vs 無包裹流管步進（`@rt.zono_flowpipe`）收斂有界，以及面法向支援函數零誤差對偶。
pub fn theorem_face_flowpipe_stepping(rf : RegFile16) -> Cert {
  // 構造微阻尼旋轉矩陣 Φ = r · [[cos θ, -sin θ], [sin θ, cos θ]]，其中 r = 0.98 < 1（漸近穩定！），θ = π/4：
  // cos(π/4) = sin(π/4) ≈ 0.70710678，故 r·cos θ ≈ 0.6929646；
  // 但絕對值矩陣 |Φ| 的行和 = 2 × 0.6929646 = 1.385929 > 1！
  // 因此樸素區間盒每步放大 1.3859 倍，20 步後放大 (1.3859)^20 ≈ 681 倍（嚴重包裹效應爆炸）！
  // 而 Zonotope 流管步進保留旋轉生成元，20 步後半寬穩定在 < 0.25！
  let r = 0.98
  let theta = 0.7853981633974483
  let c = r * @math.cos(theta)
  let s = r * @math.sin(theta)
  let phi = @rt.Mat::new(2, 2, [c, -s, s, c]).unwrap()
  let z0 = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 2, [0.1, 0.0, 0.0, 0.1]).unwrap(),
  ).unwrap()
  let w_zono = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 2, [0.005, 0.0, 0.0, 0.005]).unwrap(),
  ).unwrap()

  let (hw_zf, hw_wrap, face_err) = flowpipe_face_stepping(
    rf, phi, z0, w_zono, 20, 10,
  ).unwrap()
  let explosion_ratio = hw_wrap / hw_zf

  let holds = hw_zf < 0.25 &&
    hw_wrap > 50.0 &&
    explosion_ratio > 200.0 &&
    face_err < 1.0e-15
  {
    holds,
    slack: explosion_ratio,
    note: "FLOW1 20 步阻尼旋轉流管半寬：無包裹 @rt.zono_flowpipe=" +
    fmt_fixed(hw_zf, 4) +
    " vs 樸素區間盒包裹爆炸=" +
    fmt_fixed(hw_wrap, 2) +
    "（膨脹比=" +
    fmt_fixed(explosion_ratio, 1) +
    "×）；FLOW2 面法向支援函數 ρ_{ΦZ₀}(e₀)=ρ_{Z₀}(Φᵀe₀) 誤差=" +
    fmt_fixed(face_err, 12),
    witness: [hw_zf, hw_wrap, explosion_ratio, face_err],
  }
}
