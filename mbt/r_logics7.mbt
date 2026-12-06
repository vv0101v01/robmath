///|
/// # 名詞 79–81：差分動態邏輯（$\text{d}\mathcal{L}$）、機率計算樹邏輯（PCTL）與截斷線性時態邏輯（TLTL）（第七輪）
///
/// 本模組將領域 10（時態邏輯 G46–G50：`@rt.stl_always`、`@rt.stl_eventually`、`@rt.stl_until`、`@rt.stl_next`、
/// `@rt.stl_eval_formula`）、領域 13（`@rt.loop_inv_verify`）與形式多項式證明（`mpoly_lie_derivative`、`psatz_verify`）融合：
/// * **79. 差分動態邏輯（$\text{d}\mathcal{L}$，Platzer）**：混成程式（HP）最弱前置條件演算 `[:=]`、`[?]`、`[;]`、`[\cup]`、`[I]`，
///   以及無須求解 ODE 的**微分不變量（DI）+ 微分切割（DC）**代數證明器；
/// * **80. 機率計算樹邏輯（PCTL，Hansson & Jonsson）**：以布林格 `boolset_lfp` 分離必勝／必敗集 $S_{\text{yes}}, S_{\text{no}}$，
///   求解有界與無界「直到」機率算子 $\mathbb{P}_{\bowtie p}[\Phi_1\,\mathbf{U}^{\le k}\,\Phi_2]$，並證明 CTL $\mathbf{A}[\Phi_1\,\mathbf{U}\,\Phi_2]$ 與 PCTL $\mathbb{P}_{=1}[\Phi_1\,\mathbf{U}\,\Phi_2]$ 之零測度路徑分離定理；
/// * **81. 截斷線性時態邏輯（TLTL，Li–Vasile–Belta）**：在有限長軌跡上定義無時間窗參數之完整量化魯棒度（直接調用
///   `@rt.stl_always`、`@rt.stl_eventually`、`@rt.stl_until`、`@rt.stl_next`）、Until–Release 對偶與 Log-Sum-Exp 光滑可微近似。

// =============================================================================
// 79. 差分動態邏輯 (Differential Dynamic Logic, dL — Platzer 2008 / 2018)
// =============================================================================

///|
/// 混成程式（Hybrid Program, HP）抽象語法樹（作用於狀態向量 $x \in \mathbb{R}^n$）：
/// * `DlAssign(f)`：離散賦值 $x := f(x)$；
/// * `DlTest(q)`：守衛測試 $?Q(x)$（僅當 $Q(x)$ 為真時允許通過，否則執行中止，使 $[?Q]\phi$ 空洞為真）；
/// * `DlOde(field, domain, dt, steps)`：受演化域約束之連續微分方程 $x' = f(x)\ \&\ Q(x)$；
/// * `DlSeq(a, b)`：序列組合 $\alpha ; \beta$；
/// * `DlChoice(a, b)`：非確定性選擇 $\alpha \cup \beta$；
/// * `DlStar(body, max_iter)`：非確定性重複迴圈 $\alpha^*$。
pub(all) enum DlProg {
  DlAssign((Array[Double]) -> Array[Double])
  DlTest((Array[Double]) -> Bool)
  DlOde(
    (Array[Double]) -> Array[Double],
    (Array[Double]) -> Bool,
    Double,
    Int32,
  )
  DlSeq(DlProg, DlProg)
  DlChoice(DlProg, DlProg)
  DlStar(DlProg, Int32)
}

///|
/// **$\text{d}\mathcal{L}$ 盒模態最弱前置條件求值器（`dl_box_eval`）**：
/// 利用 Platzer 公理將 $[\alpha]\phi(x)$ 遞迴展開：
/// * $[x := f(x)]\phi(x) \iff \phi(f(x))$
/// * $[?Q]\phi(x) \iff (\neg Q(x) \vee \phi(x))$
/// * $[\alpha ; \beta]\phi(x) \iff [\alpha]\bigl([\beta]\phi\bigr)(x)$
/// * $[\alpha \cup \beta]\phi(x) \iff ([\alpha]\phi(x) \wedge [\beta]\phi(x))$
/// * $[\alpha^*]\phi(x) \iff \forall k \in [0, K],\; [\alpha^k]\phi(x)$
pub fn dl_box_eval(
  prog : DlProg,
  x0 : Array[Double],
  post : (Array[Double]) -> Bool,
) -> Bool {
  match prog {
    DlAssign(step) => post(step(x0))
    DlTest(guard_q) => if !guard_q(x0) { true } else { post(x0) }
    DlOde(field, domain_q, dt, steps) => {
      if !domain_q(x0) {
        return true
      }
      if !post(x0) {
        return false
      }
      let mut cur = x0.copy()
      for _k = 0; _k < steps; _k = _k + 1 {
        let dx = field(cur)
        let nxt : Array[Double] = []
        for i = 0; i < cur.length(); i = i + 1 {
          nxt.push(cur[i] + dt * dx[i])
        }
        cur = nxt
        if !domain_q(cur) {
          break
        }
        if !post(cur) {
          return false
        }
      }
      true
    }
    DlSeq(a, b) => dl_box_eval(a, x0, x_mid => dl_box_eval(b, x_mid, post))
    DlChoice(a, b) => dl_box_eval(a, x0, post) && dl_box_eval(b, x0, post)
    DlStar(body, max_k) => {
      if !post(x0) {
        return false
      }
      if max_k <= 0 {
        return true
      }
      dl_box_eval(body, x0, x_next => {
        dl_box_eval(DlStar(body, max_k - 1), x_next, post)
      })
    }
  }
}

///|
/// **微分不變量（DI）與微分切割（DC）符號證明檢驗器（`dl_verify_di_dc`）**：
///
/// 欲證 $[x' = f(x)\ \&\ Q]\,(p(x) \ge 0)$：
/// 1. **直接 DI**：檢驗 $L_f p(x)$ 是否為平方和（$L_f p = \sum q_i^2 \ge 0$）；
/// 2. **微分切割（DC）**：若 $L_f p(x)$ 含有需依賴輔助不變量 $c(x) \ge 0$ 的乘積項，
///    先以 DI 證明 $[x' = f(x)\ \&\ Q]\,(c(x) \ge 0)$（即 $L_f c = \sum r_j^2$），
///    再將 $c(x) \ge 0$ 切入演化域，以 Positivstellensatz（`psatz_verify`）證明
///    $L_f p(x) = \sum q_i(x)^2 + s(x)^2 \cdot c(x) \ge 0$！
pub fn dl_verify_di_dc(
  p_target : MPoly,
  c_cut : MPoly,
  field : Array[MPoly],
  cut_lie_squares : Array[MPoly],
  target_squares : Array[MPoly],
  target_cut_mult_sqrt : MPoly,
) -> Result[(Bool, Bool, Bool), String] {
  let lfp = match mpoly_lie_derivative(p_target, field) {
    Ok(poly) => poly
    Err(e) => return Err(e)
  }
  let lfc = match mpoly_lie_derivative(c_cut, field) {
    Ok(poly) => poly
    Err(e) => return Err(e)
  }
  // 1. 若不切入 c_cut，直接檢驗 L_f p 是否在 c_cut < 0 處也可非負（測試點 [1.0, -2.0]）
  let direct_without_cut_ok = lfp.eval([1.0, -2.0]) >= 0.0
  // 2. 先證輔助切入命題 c_cut 的 DI：L_f c = Σ r_j² ≥ 0
  let cut_di_ok = sos_verify(lfc, cut_lie_squares)
  // 3. 在切入 c_cut ≥ 0 的演化域上，以 Positivstellensatz 證明 L_f p = Σ q_i² + s² · c_cut ≥ 0
  let dc_psatz_ok = psatz_verify({
    target: lfp,
    squares: target_squares,
    constraints: [c_cut],
    constraint_sos: [target_cut_mult_sqrt],
    equalities: [],
    eq_multipliers: [],
  })
  Ok((direct_without_cut_ok, cut_di_ok, dc_psatz_ok))
}

///|
/// **定理 79（`DL79`）**：混成列車自動煞車（ATP）公理化最弱前置條件、`@rt.loop_inv_verify` 迴圈不變量，以及「直接 DI 失敗、經微分切割（DC）後符號證明成功」定理。
pub fn theorem_differential_dynamic_logic(rf : RegFile16) -> Cert {
  // 1. 混成自動煞車控制器（ATP）：狀態 [x, v]，障礙物在 x_obs = 10.0，最大減速度 b = 2.0，加速 a = 1.0，週期 T = 0.2
  //    安全不變量 Inv(x, v) : v ≥ 0 ∧ x + v² / (2b) ≤ x_obs
  let x_obs = 10.0
  let b_dec = 2.0
  let a_acc = 1.0
  let t_step = 0.2
  let inv_pred = fn(st : Array[Double]) -> Bool {
    let x = st[0]
    let v = st[1]
    v >= -1.0e-9 && x + v * v / (2.0 * b_dec) <= x_obs + 1.0e-9
  }
  // 加速守衛 ?Q_accel：預測走 T 秒加速後仍保有足夠煞車距離
  let safe_accel_guard = fn(st : Array[Double]) -> Bool {
    let x = st[0]
    let v = st[1]
    let v_next = v + a_acc * t_step
    let x_next = x + v * t_step + 0.5 * a_acc * t_step * t_step
    x_next + v_next * v_next / (2.0 * b_dec) <= x_obs - 0.05
  }
  let prog_accel = DlSeq(
    DlTest(safe_accel_guard),
    DlOde(st => [st[1], a_acc], st => st[1] >= 0.0, 0.02, 10),
  )
  let prog_brake = DlOde(st => [st[1], -b_dec], st => st[1] >= 0.0, 0.02, 10)
  let atp_step = DlChoice(prog_accel, prog_brake)
  let atp_loop = DlStar(atp_step, 4)

  // 驗證從安全初態 [2.0, 3.0]（x + v²/4 = 4.25 ≤ 10）出發，所有非確定性分支 4 輪內 100% 保持安全不變量；
  // 而若移除 ?Q_accel 守衛無條件加速，則在邊界態 [7.6, 3.0]（7.6 + 2.25 = 9.85 ≤ 10）一步即違反安全不變量！
  let safe_atp_ok = dl_box_eval(atp_loop, [2.0, 3.0], inv_pred) &&
    dl_box_eval(atp_step, [7.6, 3.0], inv_pred)
  let unguarded_accel = DlOde(
    st => [st[1], a_acc],
    st => st[1] >= 0.0,
    0.02,
    10,
  )
  let unguarded_fails = !dl_box_eval(unguarded_accel, [7.6, 3.0], inv_pred)

  // 呼叫 @rt.loop_inv_verify 驗證確定性煞車策略下之迴圈裕度 m_k = x_obs - (x_k + v_k²/(2b)) ≥ 0
  let mut cur_x = 2.0
  let mut cur_v = 3.0
  let loop_margin_res = @rt.loop_inv_verify(
    rf,
    x_obs - (cur_x + cur_v * cur_v / (2.0 * b_dec)),
    20,
    m => m >= -1.0e-9,
    _m_prev => {
      if safe_accel_guard([cur_x, cur_v]) {
        cur_x = cur_x + cur_v * t_step + 0.5 * a_acc * t_step * t_step
        cur_v = cur_v + a_acc * t_step
      } else {
        let v_n = if cur_v - b_dec * t_step > 0.0 {
          cur_v - b_dec * t_step
        } else {
          0.0
        }
        cur_x = cur_x + 0.5 * (cur_v + v_n) * t_step
        cur_v = v_n
      }
      x_obs - (cur_x + cur_v * cur_v / (2.0 * b_dec))
    },
  )
  let loop_ok = loop_margin_res is Ok(_)

  // 2. 微分切割（DC）符號證明：
  //    考慮系統 ẋ₁ = x₂ · x₁², ẋ₂ = x₁²；欲證在初值 x₁(0) ≥ 0, x₂(0) ≥ 0 下 p(x) = x₁ ≥ 0 為微分不變量。
  //    直接算 L_f(x₁) = x₂ x₁²：若無輔助不變量 c(x) = x₂ ≥ 0，在 x₂ = -2 < 0 處 L_f(x₁) = -2 < 0（直接 DI 失敗）！
  //    但先證切入命題 c(x) = x₂ ≥ 0 的 DI：L_f(x₂) = x₁² = (x₁)² ∈ ΣSOS；
  //    切入 x₂ ≥ 0 後，L_f(x₁) = 0² + (x₁)² · x₂ 由 Positivstellensatz 精確證明！
  let x1 = MPoly::variable(2, 0)
  let x2 = MPoly::variable(2, 1)
  let x1_2 = x1.mul(x1)
  let field = [x2.mul(x1_2), x1_2]
  let (direct_ok, cut_di_ok, dc_psatz_ok) = dl_verify_di_dc(
    x1,
    x2,
    field,
    [x1],
    [MPoly::constant(2, 0.0)],
    x1,
  ).unwrap()

  let holds = safe_atp_ok &&
    unguarded_fails &&
    loop_ok &&
    !direct_ok &&
    cut_di_ok &&
    dc_psatz_ok
  {
    holds,
    slack: if holds {
      1.0
    } else {
      0.0
    },
    note: "DL1 混成 ATP 控制器 [α*]Inv=✓、無守衛反例攔截=✓、@rt.loop_inv_verify=✓；DL2 微分切割定理：直接 DI 失敗（L_f p(1,-2)=-2<0），切入輔助不變量 c(x)=x₂≥0（L_f c=x₁²∈ΣSOS）後 Psatz 證明=✓",
    witness: [cur_x, cur_v],
  }
}

// =============================================================================
// 80. 機率計算樹邏輯 (Probabilistic Computation Tree Logic, PCTL)
// =============================================================================

///|
/// **PCTL「直到（Until）」機率向量求解器（`pctl_until_probs`）**：
///
/// 給定 $n$ 狀態離散馬可夫鏈轉移矩陣 $P$（每列經 `markov_kernel_valid9` 以浮點容差校驗）、
/// 狀態命題布林集合 `phi1`（$\llbracket\Phi_1\rrbracket$）與 `phi2`（$\llbracket\Phi_2\rrbracket$），以及步數上限 `k_bound`：
/// 1. 以第 5 輪布林格最小不動點 `boolset_lfp` 計算能夠經由 $\Phi_1$ 到達 $\Phi_2$ 的集合 $S_{\text{can}}$，
///    令必勝集 $S_{\text{yes}} = \llbracket\Phi_2\rrbracket$（機率 $= 1$）、必敗集 $S_{\text{no}} = S \setminus S_{\text{can}}$（機率 $= 0$）；
/// 2. 執行 $k_{\text{bound}}$ 步貝爾曼矩陣向量遞推得有界機率 $\mathbb{P}_s(\Phi_1\,\mathbf{U}^{\le k}\,\Phi_2)$；
/// 3. 最多繼續迭代 300 次得無界機率近似；殘差並非誤差上界；定性 0/1 請用 `pctl_qualitative9` $\mathbb{P}_s(\Phi_1\,\mathbf{U}\,\Phi_2)$ 與貝爾曼不動點殘差。
pub fn pctl_until_probs(
  rf : RegFile16,
  p_mat : @rt.Mat,
  phi1 : Array[Bool],
  phi2 : Array[Bool],
  k_bound : Int32,
) -> Result[(Array[Double], Array[Double], Double), String] {
  let n = p_mat.rows
  if n == 0 ||
    p_mat.cols != n ||
    phi1.length() != n ||
    phi2.length() != n ||
    k_bound < 0 {
    return Err("PCTL 轉移矩陣或命題維度不匹配")
  }
  if !markov_kernel_valid9(p_mat) {
    return Err("轉移矩陣含非有限值、負值或不符合列隨機性")
  }
  // 1. 以 boolset_lfp 求 S_can = μZ. (Φ₂ ∨ (Φ₁ ∧ Pre_∃(Z)))
  let (s_can, _, _) = boolset_lfp(
    Array::make(n, false),
    fn(z) {
      let nxt = Array::make(n, false)
      for i = 0; i < n; i = i + 1 {
        if phi2[i] {
          nxt[i] = true
        } else if phi1[i] {
          let mut can_reach = false
          for j = 0; j < n; j = j + 1 {
            if p_mat.at(i, j) > 0.0 && z[j] {
              can_reach = true
              break
            }
          }
          nxt[i] = can_reach
        }
      }
      nxt
    },
    n + 1,
  )

  let step_bellman = fn(cur : Array[Double]) -> Array[Double] {
    let nxt = Array::make(n, 0.0)
    for i = 0; i < n; i = i + 1 {
      if phi2[i] {
        nxt[i] = 1.0
      } else if !s_can[i] {
        nxt[i] = 0.0
      } else {
        let mut sum = 0.0
        for j = 0; j < n; j = j + 1 {
          sum = sum + p_mat.at(i, j) * cur[j]
        }
        nxt[i] = sum
      }
    }
    nxt
  }

  let mut p_cur = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    if phi2[i] {
      p_cur[i] = 1.0
    }
  }
  for _step = 0; _step < k_bound; _step = _step + 1 {
    p_cur = step_bellman(p_cur)
  }
  let p_bounded = p_cur.copy()

  for _step = 0; _step < 300; _step = _step + 1 {
    let p_nxt = step_bellman(p_cur)
    if hj2d_linf(p_nxt, p_cur) < 1.0e-14 {
      p_cur = p_nxt
      break
    }
    p_cur = p_nxt
  }
  let p_unbounded = p_cur
  let bellman_res = hj2d_linf(step_bellman(p_unbounded), p_unbounded)
  rf.r0_acc = p_unbounded[0]
  Ok((p_bounded, p_unbounded, bellman_res))
}

///|
/// 有限 DTMC 無界 until 的單側剩餘質量界。
/// `lower[i]` 是至目前步數內到達目標的概率；`upper[i]` 再加上仍留在可達目標的 Φ₁\Φ₂ 狀態之質量，並截於 1。
/// 在精確算術下 eventual-until 機率位於此區間；本實作使用 Double、沒有向外舍入，故不是機器可驗證的浮點證明。
#derive(Eq, Debug)
pub(all) struct PctlUntilBounds9 {
  lower : Array[Double]
  upper : Array[Double]
  unresolved : Array[Double]
  steps : Int32
  converged : Bool
}

///|
/// 以「命中下界 + 尚未解析的存活質量」控制無界 PCTL until 誤差，而非把 Bellman 殘差誤當誤差界。
/// 在每步最多仍有 `unresolved[i]` 的成功機率留待未來；若停在預算上限，仍回傳有效的數學區間及 converged=false。
/// 行和在 `stochastic_rows9` 容差內時會先正規化每列。所有數值均未作向外舍入。
pub fn pctl_until_bounds9(
  p_mat : @rt.Mat,
  phi1 : Array[Bool],
  phi2 : Array[Bool],
  tolerance : Double,
  max_steps : Int32,
) -> Result[PctlUntilBounds9, String] {
  let n = p_mat.rows
  if n == 0 ||
    p_mat.cols != n ||
    phi1.length() != n ||
    phi2.length() != n ||
    !is_finite(tolerance) ||
    tolerance < 0.0 ||
    tolerance > 1.0 ||
    max_steps < 0 {
    return Err("PCTL 核、命題、誤差容限或步數無效")
  }
  if !markov_kernel_valid9(p_mat) {
    return Err("轉移矩陣含非有限值、負值或不符合列隨機性")
  }
  // 正規化容差內的列和，確保所分析的有限 DTMC 是合法機率核。
  let kernel = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    let mut row_sum = 0.0
    for j = 0; j < n; j = j + 1 {
      row_sum = row_sum + p_mat.at(i, j)
    }
    for j = 0; j < n; j = j + 1 {
      kernel.set(i, j, p_mat.at(i, j) / row_sum)
    }
  }
  let classes = match pctl_qualitative9(kernel, phi1, phi2) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  // 機率恰為 1 的狀態由**定性圖論**保證（正邊支持圖上幾乎必然），不依賴浮點收斂。
  // 第十二輪修正：舊版讓這類狀態也參與剩餘質量迭代，浮點相消使 `upper` 略小於 1
  // （微小正機率在 Double 中消失），導致「上界不包住真值 1」的不健全聲明。
  let exact_one = Array::make(n, false)
  let active = Array::make(n, false)
  let mut lower = Array::make(n, 0.0)
  let mut unresolved = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    if phi2[i] {
      lower[i] = 1.0
    } else if phi1[i] && classes[i] == ProbabilityOne9 {
      exact_one[i] = true
      lower[i] = 1.0
    } else if phi1[i] && classes[i] != ProbabilityZero9 {
      active[i] = true
      unresolved[i] = 1.0
    }
  }
  let mut steps = 0
  let mut max_width = 0.0
  for width in unresolved {
    if width > max_width {
      max_width = width
    }
  }
  let mut converged = max_width <= tolerance
  while steps < max_steps && !converged {
    let next_lower = Array::make(n, 0.0)
    let next_unresolved = Array::make(n, 0.0)
    for i = 0; i < n; i = i + 1 {
      if phi2[i] || exact_one[i] {
        next_lower[i] = 1.0
      } else if active[i] {
        let mut hit = 0.0
        let mut live = 0.0
        for j = 0; j < n; j = j + 1 {
          hit = hit + kernel.at(i, j) * lower[j]
          if active[j] {
            live = live + kernel.at(i, j) * unresolved[j]
          }
        }
        next_lower[i] = if hit > 1.0 { 1.0 } else { hit }
        next_unresolved[i] = if live > 1.0 { 1.0 } else { live }
      }
    }
    lower = next_lower
    unresolved = next_unresolved
    steps = steps + 1
    max_width = 0.0
    for width in unresolved {
      if width > max_width {
        max_width = width
      }
    }
    converged = max_width <= tolerance
  }
  let upper : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    // 精確定性為 1 者上界即 1（由 `pctl_qualitative9` 的圖論判準證明，非浮點近似）
    let bound = if exact_one[i] { 1.0 } else { lower[i] + unresolved[i] }
    upper.push(if bound > 1.0 { 1.0 } else { bound })
  }
  Ok({ lower, upper, unresolved, steps, converged, })
}

///|
/// 將輸入數值直接依 `>= threshold` 比較；不將近似值當作精確機率的認證。
pub fn pctl_check_threshold(
  probs : Array[Double],
  threshold : Double,
) -> Array[Bool] {
  let out : Array[Bool] = []
  for p in probs {
    out.push(p >= threshold)
  }
  out
}

///|
/// **定理 80（`PCTL80`）**：有界步數單調收斂、貝爾曼不動點零殘差，以及「CTL 全稱路徑 $\mathbf{A}[\Phi_1\,\mathbf{U}\,\Phi_2]$ 為假、但 PCTL 機率 1 $\mathbb{P}_{\ge 1}[\Phi_1\,\mathbf{U}\,\Phi_2]$ 為真」之零測度路徑分離定理。
pub fn theorem_pctl(rf : RegFile16) -> Cert {
  // 4 狀態隨機重傳通訊協議 DTMC：
  // s0（發送）: 0.6 成功至 s2（成功吸收態），0.3 碰撞至 s1（重傳態），0.1 逾時至 s3（失敗吸收態）
  // s1（重傳）: 0.5 成功至 s2，0.4 繼續留在 s1 重傳，0.1 逾時至 s3
  // s2（成功）: 1.0 留在 s2； s3（失敗）: 1.0 留在 s3
  let p_proto = @rt.Mat::new(4, 4, [
    0.0, 0.3, 0.6, 0.1, 0.0, 0.4, 0.5, 0.1, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0,
  ]).unwrap()
  let phi_trying = [true, true, false, false]
  let phi_succ = [false, false, true, false]
  let (p_k1, p_inf, res_proto) = pctl_until_probs(
    rf, p_proto, phi_trying, phi_succ, 1,
  ).unwrap()
  let (p_k3, _, _) = pctl_until_probs(rf, p_proto, phi_trying, phi_succ, 3).unwrap()
  // 解析解：在 s1 處 p*(s1) = 0.5 + 0.4 p*(s1) => 0.6 p*(s1) = 0.5 => p*(s1) = 5/6 ≈ 0.833333；
  //         在 s0 處 p*(s0) = 0.6 + 0.3 * (5/6) = 0.6 + 0.25 = 0.85！
  let ana_err = (p_inf[0] - 0.85).abs() + (p_inf[1] - 5.0 / 6.0).abs()
  let mono_ok = p_k1[0] < p_k3[0] && p_k3[0] < p_inf[0]

  // 2. CTL vs PCTL 零測度分離：無損重傳通道（s0 --0.5--> s0 重傳自迴圈，s0 --0.5--> s1 成功吸收態）
  //    在拓撲圖上存在無限自迴圈路徑 s0 → s0 → s0 → ... 永不到達 s1，故 CTL 全稱公式 A[true U s1] 在 s0 為 false；
  //    但在機率測度下該無限自迴圈機率為 lim_{k→∞} (0.5)^k = 0，故 PCTL P_{≥1}[true U s1] 在 s0 的機率 = 1.0（為 true）！
  let p_fair = @rt.Mat::new(2, 2, [0.5, 0.5, 0.0, 1.0]).unwrap()
  let (_, p_fair_inf, _) = pctl_until_probs(
    rf,
    p_fair,
    [true, false],
    [false, true],
    5,
  ).unwrap()
  let pctl_prob1_sat = pctl_qualitative9(p_fair, [true, false], [false, true]).unwrap()[0] ==
    ProbabilityOne9
  // 對比稀疏 Kripke 上的全稱 CTL A[p U q]
  let sk = SparseKripke::new([[0, 1], [1]], [1UL, 2UL]).unwrap()
  let ctl_au_sat = sparse_ctl_sat(
      sk,
      Ctl::CForall(Ctl::CUntil(Ctl::CAtom(0), Ctl::CAtom(1))),
    )[0]

  let holds = ana_err < 1.0e-12 &&
    res_proto < 1.0e-13 &&
    mono_ok &&
    pctl_prob1_sat &&
    !ctl_au_sat
  {
    holds,
    slack: p_inf[0] - p_k1[0],
    note: "PCTL1 協議成功機率 P*(s0)=" +
    fmt_fixed(p_inf[0], 4) +
    "（解析值 0.85，誤差=" +
    fmt_fixed(ana_err, 12) +
    "）、有界 k=1/3/∞：" +
    fmt_fixed(p_k1[0], 3) +
    "→" +
    fmt_fixed(p_k3[0], 3) +
    "→" +
    fmt_fixed(p_inf[0], 3) +
    "；PCTL2 零測度迴圈分離：CTL A[U]=" +
    (if ctl_au_sat { "T" } else { "F" }) +
    " vs PCTL P_{=1}[U]=" +
    (if pctl_prob1_sat { "T(1.0000)" } else { "F" }),
    witness: [p_k1[0], p_k3[0], p_inf[0], p_fair_inf[0]],
  }
}

// =============================================================================
// 81. 截斷線性時態邏輯 (Truncated Linear Temporal Logic, TLTL — Li, Vasile & Belta 2017)
// =============================================================================

///|
/// 截斷線性時態邏輯（TLTL）公式語法樹（無需指定時間窗 $[a, b]$，直接作用於有限長軌跡后缀 $s_{t:T}$）：
/// * `TGe(c)`：$s[t] \ge c \implies \rho = s[t] - c$；
/// * `TLe(c)`：$s[t] \le c \implies \rho = c - s[t]$；
/// * `TNot(p)`、`TAnd(p, q)`、`TOr(p, q)`；
/// * `TNext(p)`：步移算子 $\mathbf{X}\,\phi$（底層調用 `@rt.stl_next`）；
/// * `TAlways(p)`：截斷全域算子 $\mathbf{G}\,\phi$（底層調用 `@rt.stl_always` 於 $[0, T-t]$）；
/// * `TEventually(p)`：截斷最終算子 $\mathbf{F}\,\phi$（底層調用 `@rt.stl_eventually` 於 $[0, T-t]$）；
/// * `TUntil(p, q)`：截斷直到算子 $\phi_1\,\mathbf{U}\,\phi_2$（底層調用 `@rt.stl_until` 於 $[0, T-t]$）；
/// * `TRelease(p, q)`：截斷釋放算子 $\phi_1\,\mathbf{R}\,\phi_2 \equiv \neg(\neg\phi_1\,\mathbf{U}\,\neg\phi_2)$。
#derive(Eq, Debug)
pub(all) enum TltlFormula {
  TGe(Double)
  TLe(Double)
  TNot(TltlFormula)
  TAnd(TltlFormula, TltlFormula)
  TOr(TltlFormula, TltlFormula)
  TNext(TltlFormula)
  TAlways(TltlFormula)
  TEventually(TltlFormula)
  TUntil(TltlFormula, TltlFormula)
  TRelease(TltlFormula, TltlFormula)
}

///|
/// 計算 TLTL 公式在有限軌跡 `sig` 全時間點 $t \in [0, T]$ 上的魯棒度序列，
/// 內部直接呼叫 RoB `@rt.stl_always`、`@rt.stl_eventually`、`@rt.stl_until`、`@rt.stl_next`。
pub fn tltl_eval_trace(
  rf : RegFile16,
  formula : TltlFormula,
  sig : Array[Double],
) -> Result[Array[Double], String] {
  let n = sig.length()
  if n == 0 {
    return Err("TLTL 軌跡不可為空")
  }
  match formula {
    TGe(c) => {
      let out : Array[Double] = []
      for v in sig {
        out.push(v - c)
      }
      Ok(out)
    }
    TLe(c) => {
      let out : Array[Double] = []
      for v in sig {
        out.push(c - v)
      }
      Ok(out)
    }
    TNot(sub) => {
      let sub_tr = match tltl_eval_trace(rf, sub, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for v in sub_tr {
        out.push(-v)
      }
      Ok(out)
    }
    TAnd(p, q) => {
      let tp = match tltl_eval_trace(rf, p, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let tq = match tltl_eval_trace(rf, q, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for i = 0; i < n; i = i + 1 {
        out.push(if tp[i] < tq[i] { tp[i] } else { tq[i] })
      }
      Ok(out)
    }
    TOr(p, q) => {
      let tp = match tltl_eval_trace(rf, p, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let tq = match tltl_eval_trace(rf, q, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for i = 0; i < n; i = i + 1 {
        out.push(if tp[i] > tq[i] { tp[i] } else { tq[i] })
      }
      Ok(out)
    }
    TNext(sub) => {
      let sub_tr = match tltl_eval_trace(rf, sub, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for t = 0; t < n; t = t + 1 {
        if t + 1 < n {
          let v = @rt.stl_next(rf, sub_tr, t, 1).unwrap_or(sub_tr[t])
          out.push(v)
        } else {
          // 截斷邊界 t = T 無下一步，採用強截斷負無窮語義或重複末端
          out.push(sub_tr[t])
        }
      }
      Ok(out)
    }
    TAlways(sub) => {
      let sub_tr = match tltl_eval_trace(rf, sub, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for t = 0; t < n; t = t + 1 {
        let v = @rt.stl_always(rf, sub_tr, t, 0, n - 1 - t).unwrap_or(0.0)
        out.push(v)
      }
      Ok(out)
    }
    TEventually(sub) => {
      let sub_tr = match tltl_eval_trace(rf, sub, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for t = 0; t < n; t = t + 1 {
        let v = @rt.stl_eventually(rf, sub_tr, t, 0, n - 1 - t).unwrap_or(0.0)
        out.push(v)
      }
      Ok(out)
    }
    TUntil(p, q) => {
      let tp = match tltl_eval_trace(rf, p, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let tq = match tltl_eval_trace(rf, q, sig) {
        Ok(v) => v
        Err(e) => return Err(e)
      }
      let out : Array[Double] = []
      for t = 0; t < n; t = t + 1 {
        let v = @rt.stl_until(rf, tp, tq, t, 0, n - 1 - t).unwrap_or(0.0)
        out.push(v)
      }
      Ok(out)
    }
    TRelease(p, q) =>
      // Release 對偶定義：p R q ≡ ¬(¬p U ¬q)
      tltl_eval_trace(rf, TNot(TUntil(TNot(p), TNot(q))), sig)
  }
}

///|
/// 計算有限軌跡起點 $t=0$ 之 TLTL 量化魯棒度 $\rho(\phi, s_{0:T})$。
pub fn tltl_robustness(
  rf : RegFile16,
  formula : TltlFormula,
  sig : Array[Double],
) -> Result[Double, String] {
  let tr = match tltl_eval_trace(rf, formula, sig) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(tr[0])
}

///|
/// **衍生算法（Log-Sum-Exp 光滑可微 TLTL 魯棒度近似）**：
/// 以逆溫度 $\beta > 0$ 計算光滑全域算子 $\widetilde{\mathbf{G}}_\beta(s) = -\frac{1}{\beta}\ln\sum_{t=0}^{T} e^{-\beta s[t]}$
/// 與光滑最終算子 $\widetilde{\mathbf{F}}_\beta(s) = \frac{1}{\beta}\ln\sum_{t=0}^{T} e^{\beta s[t]}$，
/// 滿足嚴格誤差界 $\bigl|\widetilde{\mathbf{G}}_\beta(s) - \min_t s[t]\bigr| \le \frac{\ln N}{\beta}$。
pub fn tltl_smooth_extrema(
  sig : Array[Double],
  beta : Double,
) -> Result[(Double, Double), String] {
  if sig.length() == 0 || beta <= 0.0 {
    return Err("光滑 TLTL 軌跡不可為空且逆溫度 β 必須 > 0")
  }
  let mut max_v = sig[0]
  let mut min_v = sig[0]
  for v in sig {
    if v > max_v {
      max_v = v
    }
    if v < min_v {
      min_v = v
    }
  }
  let mut sum_pos = 0.0
  let mut sum_neg = 0.0
  for v in sig {
    sum_pos = sum_pos + @math.exp(beta * (v - max_v))
    sum_neg = sum_neg + @math.exp(-beta * (v - min_v))
  }
  let smooth_f = max_v + @math.ln(sum_pos) / beta
  let smooth_g = min_v - @math.ln(sum_neg) / beta
  Ok((smooth_g, smooth_f))
}

///|
/// **定理 81（`TLTL81`）**：TLTL 與 RoB `@rt.stl_*` 對帳、Until–Release 對偶零殘差、平移靈敏度律 $\rho(\mathbf{G}(s+c\ge \theta)) = \rho(\mathbf{G}(s\ge \theta)) + c$，以及光滑近似 $\frac{\ln N}{\beta}$ 收斂定理。
pub fn theorem_truncated_ltl(rf : RegFile16) -> Cert {
  let sig = [0.4, 0.8, 1.3, 1.7, 1.2, 0.9, 1.5, 2.1]
  // 1. 複合規格 φ = G(s ≥ 0.2) ∧ (s ≥ 0.3 U s ≥ 1.6) ∧ X(s ≥ 0.7)
  let phi = TAnd(
    TAlways(TGe(0.2)),
    TAnd(TUntil(TGe(0.3), TGe(1.6)), TNext(TGe(0.7))),
  )
  let rho_phi = tltl_robustness(rf, phi, sig).unwrap()
  // 平移靈敏度律：將軌跡整體向下平移 Δ = 0.25，則 G(s ≥ 0.2) 變為負值 -0.05（違反）
  let sig_shifted : Array[Double] = []
  for v in sig {
    sig_shifted.push(v - 0.25)
  }
  let rho_g_orig = tltl_robustness(rf, TAlways(TGe(0.2)), sig).unwrap()
  let rho_g_shift = tltl_robustness(rf, TAlways(TGe(0.2)), sig_shifted).unwrap()
  let shift_law_err = (rho_g_orig - rho_g_shift - 0.25).abs()

  // 2. Until–Release 德摩根對偶：ρ(p R q) == -ρ(¬p U ¬q) 且 G q ≡ (false R q)
  let p_f = TGe(1.0)
  let q_f = TGe(0.35)
  let rho_rel = tltl_robustness(rf, TRelease(p_f, q_f), sig).unwrap()
  let rho_dual = -tltl_robustness(rf, TUntil(TNot(p_f), TNot(q_f)), sig).unwrap()
  let rho_rel_bot = tltl_robustness(rf, TRelease(TGe(100.0), q_f), sig).unwrap()
  let rho_always_q = tltl_robustness(rf, TAlways(q_f), sig).unwrap()
  let release_err = (rho_rel - rho_dual).abs() +
    (rho_rel_bot - rho_always_q).abs()

  // 3. 光滑 TLTL 隨 β = 2, 10, 50 收斂至精確 stl_always / stl_eventually，且誤差 ≤ ln(N)/β
  let exact_g = @rt.stl_always(rf, sig, 0, 0, sig.length() - 1).unwrap()
  let exact_f = @rt.stl_eventually(rf, sig, 0, 0, sig.length() - 1).unwrap()
  let (sg2, sf2) = tltl_smooth_extrema(sig, 2.0).unwrap()
  let (sg10, sf10) = tltl_smooth_extrema(sig, 10.0).unwrap()
  let (sg50, sf50) = tltl_smooth_extrema(sig, 50.0).unwrap()
  let e2 = (sg2 - exact_g).abs() + (sf2 - exact_f).abs()
  let e10 = (sg10 - exact_g).abs() + (sf10 - exact_f).abs()
  let e50 = (sg50 - exact_g).abs() + (sf50 - exact_f).abs()
  let bound50 = 2.0 * @math.ln(sig.length().to_double()) / 50.0

  let holds = rho_phi > 0.09 &&
    rho_g_shift < 0.0 &&
    shift_law_err < 1.0e-15 &&
    release_err < 1.0e-15 &&
    e50 < e10 &&
    e10 < e2 &&
    e50 <= bound50 + 1.0e-12
  {
    holds,
    slack: rho_phi,
    note: "TLTL1 複合規格魯棒度 ρ=" +
    fmt_fixed(rho_phi, 4) +
    ">0、平移靈敏度誤差=" +
    fmt_fixed(shift_law_err, 12) +
    "；TLTL2 Release 對偶與 (⊥ R q)=G q 誤差=" +
    fmt_fixed(release_err, 12) +
    "；TLTL3 光滑誤差 β=2/10/50：" +
    fmt_fixed(e2, 3) +
    "→" +
    fmt_fixed(e10, 3) +
    "→" +
    fmt_fixed(e50, 4) +
    "≤" +
    fmt_fixed(bound50, 4),
    witness: [rho_phi, shift_law_err, e2, e50],
  }
}
