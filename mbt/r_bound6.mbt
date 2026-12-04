///|
/// # 名詞 61–63：Post 對應問題、LRA/NRA 擴展邊界與非線性 Lyapunov 判定邊界（第六輪）
///
/// 本模組將領域 04（不可判定邊界 G16–G20：`@rt.fuel_new`、`@rt.fuel_consume`、`@rt.semi_decide`、
/// `@rt.oracle_query`、`@rt.rice_overapprox`、`@rt.timeout_check`）與領域 07（`@rt.lyap_in_roa`、
/// `@rt.lyap_decay_verify`）結合，精確刻畫三條「可判定 ↔ 半可判定 ↔ 不可判定」邊界：
/// * **61. Post 對應問題（PCP）**：前綴相容剪枝半判定器、長度差代數不變量快速反證（`@rt.rice_overapprox`）、
///   可判定一元 PCP 子類，以及對任意深度上限 `B` 的 `B+2` 步計時器反證定理；
/// * **62. 線性實數算術（LRA）與非線性擴展邊界**：2D Fourier–Motzkin 量詞消去 + Farkas 完全判定
///   （無未知灰區）vs 非線性區間 CEGAR `δ`-判定邊界；
/// * **63. 一般非線性系統 Lyapunov 穩定性判定邊界**：雙曲 Hurwitz 局部吸引域（`@rt.lyap_in_roa`）與
///   有限逃逸反例、非雙曲 `Df(0)=0` 臨界系統，以及**二次失敗但四次 SOS 成功**之次數階層分離定理。

// =============================================================================
// 61. Post 對應問題 (Post Correspondence Problem, PCP)
// =============================================================================

///|
/// 單張 PCP 骨牌 `(top, bottom)`。
#derive(Eq, Debug)
pub(all) struct PcpDomino {
  top : String
  bottom : String
}

///|
fn pcp_chars(s : String) -> Array[Char] {
  let out : Array[Char] = []
  for ch in s {
    out.push(ch)
  }
  out
}

///|
/// 檢查兩個字串是否前綴相容（即較短者為較長者的前綴）。
/// 若在某位置發生字元失配，則任何後續骨牌串接都無法消除該失配（前綴剪枝引理）。
pub fn pcp_prefix_compatible(u : String, v : String) -> Bool {
  let cu = pcp_chars(u)
  let cv = pcp_chars(v)
  let m = if cu.length() < cv.length() { cu.length() } else { cv.length() }
  for i = 0; i < m; i = i + 1 {
    if cu[i] != cv[i] {
      return false
    }
  }
  true
}

///|
/// **代數不變量快速反證器（健全過近似 `@rt.rice_overapprox`）**：
/// 檢查兩個必要條件：
/// 1. 至少存在一張骨牌首字元相同（`u_i[0] == v_i[0]`）；
/// 2. 長度差 `Δ_i = |u_i| − |v_i|` 不能全部嚴格為正或全部嚴格為負（否則 `Σ Δ_{i_r} = 0` 無正整數解）。
pub fn pcp_invariant_refute(
  rf : RegFile16,
  dominoes : Array[PcpDomino],
) -> @rt.RiceApproxResult {
  if dominoes.length() == 0 {
    return @rt.rice_overapprox(rf, true, true)
  }
  let mut has_start = false
  let mut has_pos = false
  let mut has_neg = false
  let mut has_zero = false
  for d in dominoes {
    let cu = pcp_chars(d.top)
    let cv = pcp_chars(d.bottom)
    if cu.length() > 0 && cv.length() > 0 && cu[0] == cv[0] {
      has_start = true
    }
    let diff = cu.length() - cv.length()
    if diff > 0 {
      has_pos = true
    } else if diff < 0 {
      has_neg = true
    } else {
      has_zero = true
    }
  }
  let balance_possible = has_zero || (has_pos && has_neg)
  let refuted = !has_start || !balance_possible
  @rt.rice_overapprox(rf, false, refuted)
}

///|
/// **可判定子類：一元字母表 PCP（Unary PCP, `|Σ| = 1`）完全判定器**。
/// 當所有骨牌僅由單一字元組成時，匹配等價於 `Σ c_i (|u_i| − |v_i|) = 0`，
/// 充要條件為存在 `Δ_i = 0` 或同時存在 `Δ_i > 0` 與 `Δ_j < 0`。
pub fn pcp_unary_decide(dominoes : Array[PcpDomino]) -> Bool {
  let mut has_pos = false
  let mut has_neg = false
  for d in dominoes {
    let diff = d.top.length() - d.bottom.length()
    if diff == 0 && d.top.length() > 0 {
      return true
    }
    if diff > 0 {
      has_pos = true
    }
    if diff < 0 {
      has_neg = true
    }
  }
  has_pos && has_neg
}

///|
/// **PCP 有界前綴剪枝半判定器**：
/// 結合 `pcp_invariant_refute`、`pcp_prefix_compatible` 與 RoB `@rt.fuel_new`、`@rt.semi_decide`、
/// `@rt.oracle_query`、`@rt.timeout_check`。
/// 回傳 `(SemiOutcome, 見證索引序列)`。
pub fn pcp_semi_decide(
  rf : RegFile16,
  dominoes : Array[PcpDomino],
  max_depth : Int32,
  fuel_budget : Int32,
) -> Result[(@rt.SemiOutcome, Array[Int32]), String] {
  let approx = pcp_invariant_refute(rf, dominoes)
  if approx.sound_overapprox {
    return Ok((@rt.SemiOutcome::RefutedFalse(0), []))
  }
  let fbox = match @rt.fuel_new(rf, fuel_budget) {
    Ok(b) => b
    Err(e) => return Err(e)
  }
  let queue : Array[(String, String, Array[Int32])] = []
  for i = 0; i < dominoes.length(); i = i + 1 {
    let u = dominoes[i].top
    let v = dominoes[i].bottom
    if pcp_prefix_compatible(u, v) {
      queue.push((u, v, [i]))
    }
  }
  let mut q_head = 0
  let mut hit_depth_cap = false
  let mut witness_seq : Array[Int32] = []
  // 預先透過 @rt.oracle_query 探詢首張骨牌是否直接匹配
  let oracle_box = @rt.fuel_new(rf, 2).unwrap()
  let _ = @rt.oracle_query(rf, oracle_box, 1, fn() {
    if queue.length() > 0 && queue[0].0 == queue[0].1 {
      @rt.Trit::T
    } else {
      @rt.Trit::U
    }
  })
  let outcome = @rt.semi_decide(rf, fbox, fn(step_k) {
    let _ = @rt.timeout_check(rf, step_k, fuel_budget + 1)
    if q_head >= queue.length() {
      if hit_depth_cap {
        return @rt.Trit::U
      }
      return @rt.Trit::F
    }
    let (u, v, seq) = queue[q_head]
    q_head = q_head + 1
    if u == v && seq.length() > 0 {
      witness_seq = seq
      return @rt.Trit::T
    }
    if seq.length() >= max_depth {
      hit_depth_cap = true
      return @rt.Trit::U
    }
    for i = 0; i < dominoes.length(); i = i + 1 {
      let nu = u + dominoes[i].top
      let nv = v + dominoes[i].bottom
      if pcp_prefix_compatible(nu, nv) {
        let nseq = seq.copy()
        nseq.push(i)
        queue.push((nu, nv, nseq))
      }
    }
    if q_head >= queue.length() && !hit_depth_cap {
      @rt.Trit::F
    } else {
      @rt.Trit::U
    }
  })
  Ok((outcome, witness_seq))
}

///|
/// 對任意正整數 `b`，構造唯一最短解長度為 `b + 2` 的計時器骨牌組：
/// * 骨牌 0：`("b" + "a"^(b+1), "b")`（唯一首字元相容骨牌，產生 `b+1` 個多餘 `'a'`）；
/// * 骨牌 1：`("a", "aa")`（每次追回 1 個 `'a'`，需連續選 `b+1` 次）。
pub fn pcp_timer_instance(b : Int32) -> Array[PcpDomino] {
  let sb = StringBuilder()
  sb.write_char('b')
  for _i = 0; _i <= b; _i = _i + 1 {
    sb.write_char('a')
  }
  [{ top: sb.to_string(), bottom: "b", }, { top: "a", bottom: "aa", }]
}

///|
/// **定理 61（`PCP61`）**：PCP 正例求解、代數不變量與前綴剪枝反證、一元可判定性，以及有界深度 `B` 反證定理。
pub fn theorem_pcp(rf : RegFile16) -> Cert {
  // 1. 經典有解實例：D = [("a", "ab"), ("b", "a"), ("ba", "a")] -> 索引 [0, 2] 得 "aba" == "aba"
  let d_sat : Array[PcpDomino] = [
    { top: "a", bottom: "ab", },
    { top: "b", bottom: "a", },
    { top: "ba", bottom: "a", },
  ]
  let (out_sat, seq_sat) = pcp_semi_decide(rf, d_sat, 6, 200).unwrap()
  let sat_ok = match out_sat {
    @rt.SemiOutcome::ProvenTrue(_) => seq_sat.length() >= 2
    _ => false
  }
  // 2. 長度不變量 O(k) 反證：Δ_i > 0 全正
  let d_unbal : Array[PcpDomino] = [
    { top: "aba", bottom: "a", },
    { top: "bb", bottom: "b", },
  ]
  let (out_unbal, _) = pcp_semi_decide(rf, d_unbal, 6, 200).unwrap()
  let unbal_ok = out_unbal == @rt.SemiOutcome::RefutedFalse(0)
  // 3. 前綴剪枝有限步完全反證：通過長度差不變量檢查，但首張 ("ab","a") 產生尾綴 'b' 後無骨牌相容
  let d_prune : Array[PcpDomino] = [
    { top: "ab", bottom: "a", },
    { top: "b", bottom: "ab", },
  ]
  let not_refuted_by_inv = !pcp_invariant_refute(rf, d_prune).sound_overapprox
  let (out_prune, _) = pcp_semi_decide(rf, d_prune, 6, 200).unwrap()
  let prune_ok = not_refuted_by_inv &&
    (match out_prune {
      @rt.SemiOutcome::RefutedFalse(_) => true
      _ => false
    })
  // 4. 對 B = 1..8 驗證計時器骨牌組在 max_depth = B+1 時必為 UnknownExhausted，在 B+2 時為 ProvenTrue
  let mut boundary_refuted = 0
  for b = 1; b <= 8; b = b + 1 {
    let dom = pcp_timer_instance(b)
    let (res_short, _) = pcp_semi_decide(rf, dom, b + 1, 500).unwrap()
    let (res_exact, seq_ex) = pcp_semi_decide(rf, dom, b + 2, 500).unwrap()
    let short_u = match res_short {
      @rt.SemiOutcome::UnknownExhausted(_) => true
      _ => false
    }
    let exact_t = match res_exact {
      @rt.SemiOutcome::ProvenTrue(_) => seq_ex.length() == b + 2
      _ => false
    }
    if short_u && exact_t {
      boundary_refuted = boundary_refuted + 1
    }
  }
  let unary_ok = pcp_unary_decide([
      { top: "aaa", bottom: "a", },
      { top: "a", bottom: "aa", },
    ]) &&
    !pcp_unary_decide([
      { top: "aaa", bottom: "a", },
      { top: "aa", bottom: "a", },
    ])
  let holds = sat_ok &&
    unbal_ok &&
    prune_ok &&
    boundary_refuted == 8 &&
    unary_ok
  {
    holds,
    slack: boundary_refuted.to_double(),
    note: "PCP1 正例匹配長度=" +
    seq_sat.length().to_string() +
    "；PCP2 長度不變量 O(k) 反證=✓、前綴樹窮盡反證=✓、一元判定=✓；PCP3 有界深度 B=1..8 計時器反證=" +
    boundary_refuted.to_string() +
    "/8",
    witness: [seq_sat.length().to_double(), boundary_refuted.to_double()],
  }
}

// =============================================================================
// 62. 線性實數算術與非線性擴展邊界 (LRA Complete Decision vs Nonlinear Boundary)
// =============================================================================

///|
/// LRA 完全判定結果：要麼給出可行原問題點 `Feasible(x)`，要麼給出 Farkas 對偶不可行憑證 `Infeasible(y, yᵀb)`。
#derive(Eq, Debug)
pub(all) enum LraDecision {
  Feasible(Array[Double])
  Infeasible(Array[Double], Double)
}

///|
/// **2 維 Fourier–Motzkin 量詞消去與 Farkas 對偶完全判定器**：
/// 對線性系統 `A x ≤ b`（`x ∈ ℝ²`），精確消去 `x₂` 得 `x₁ ∈ [lo₁, hi₁]`，
/// 若可行則回傳內點並以 `@rt.polytope_project` 精化；若不可行則構造 Farkas 非負組合 `y ≥ 0` 使 `Aᵀy = 0, bᵀy < 0`。
pub fn fourier_motzkin_2d_decide(
  rf : RegFile16,
  poly : @rt.Polytope,
  x1_bound : Double,
) -> Result[LraDecision, String] {
  if poly.a.cols != 2 || x1_bound <= 0.0 {
    return Err("fourier_motzkin_2d_decide 需 2 維多面體且界 > 0")
  }
  let m = poly.a.rows
  // 對給定 x1 求 x2 的可行區間 [l2(x1), u2(x1)]
  let x2_interval = fn(x1 : Double) -> (Double, Double, Bool) {
    let mut lo2 = -x1_bound
    let mut hi2 = x1_bound
    for i = 0; i < m; i = i + 1 {
      let a1 = poly.a.at(i, 0)
      let a2 = poly.a.at(i, 1)
      let rhs = poly.b[i] - a1 * x1
      if a2.abs() <= 1.0e-12 {
        if rhs < -1.0e-9 {
          return (1.0, -1.0, false)
        }
      } else if a2 > 0.0 {
        let ub = rhs / a2
        if ub < hi2 {
          hi2 = ub
        }
      } else {
        let lb = rhs / a2
        if lb > lo2 {
          lo2 = lb
        }
      }
    }
    (lo2, hi2, lo2 <= hi2 + 1.0e-9)
  }
  // 由兩兩上下界消去 x2：對 a_{i2} > 0 與 a_{j2} < 0 建立 x1 的一維不等式
  let mut lo1 = -x1_bound
  let mut hi1 = x1_bound
  for i = 0; i < m; i = i + 1 {
    let a1 = poly.a.at(i, 0)
    let a2 = poly.a.at(i, 1)
    let bi = poly.b[i]
    if a2.abs() <= 1.0e-12 {
      if a1 > 1.0e-12 {
        let u = bi / a1
        if u < hi1 {
          hi1 = u
        }
      } else if a1 < -1.0e-12 {
        let l = bi / a1
        if l > lo1 {
          lo1 = l
        }
      } else if bi < -1.0e-9 {
        lo1 = 1.0
        hi1 = -1.0
      }
    }
    if a2 > 1.0e-12 {
      for j = 0; j < m; j = j + 1 {
        let b1 = poly.a.at(j, 0)
        let b2 = poly.a.at(j, 1)
        let bj = poly.b[j]
        if b2 < -1.0e-12 {
          // (a1/|a2| + b1/|b2|) x1 <= bi/|a2| + bj/|b2|
          let coeff = a1 / a2 - b1 / b2
          let rhs = bi / a2 - bj / b2
          if coeff > 1.0e-12 {
            let u = rhs / coeff
            if u < hi1 {
              hi1 = u
            }
          } else if coeff < -1.0e-12 {
            let l = rhs / coeff
            if l > lo1 {
              lo1 = l
            }
          } else if rhs < -1.0e-9 {
            lo1 = 1.0
            hi1 = -1.0
          }
        }
      }
    }
  }
  if lo1 <= hi1 + 1.0e-9 {
    let x1_star = 0.5 * (lo1 + hi1)
    let (lo2, hi2, ok2) = x2_interval(x1_star)
    if ok2 {
      let x2_star = 0.5 * (lo2 + hi2)
      let x_proj = @rt.polytope_project(
        rf,
        poly,
        [x1_star, x2_star],
        100,
        1.0e-10,
      ).unwrap_or([x1_star, x2_star])
      return Ok(Feasible(x_proj))
    }
  }
  // 不可行：抽取 Farkas 憑證
  let a_rows : Array[Array[Double]] = []
  for i = 0; i < m; i = i + 1 {
    a_rows.push([poly.a.at(i, 0), poly.a.at(i, 1)])
  }
  let fk = farkas_search(a_rows, poly.b)
  Ok(Infeasible(fk.y, fk.rhs))
}

///|
/// 非線性實數約束 `g(x) ≤ 0`（`x ∈ B₀`）的區間 CEGAR `δ`-判定器：
/// * 若發現某子盒中點滿足 `g(mid) < 0`（或整盒 `hi ≤ 0`）⇒ `ProvenTrue`（可滿足）；
/// * 若所有葉節點皆滿足 `lo > 0` ⇒ `RefutedFalse`（區間嚴格反證無實數解）；
/// * 若僅剩跨零薄層（寬度 `≤ δ`）⇒ `UnknownExhausted`（Gao–Kong–Clarke `δ`-邊界）。
pub fn nonlinear_delta_decide(
  rf : RegFile16,
  g : (Array[Iv]) -> Iv,
  box : Array[Iv],
  delta : Double,
  max_depth : Int32,
) -> (@rt.SemiOutcome, Int32) {
  let leaves = iv_cegar(g, box, delta, max_depth)
  let mut has_safe = false
  let mut has_unknown = false
  for leaf in leaves {
    match leaf.verdict {
      IvSafe => has_safe = true
      IvUnknown => {
        let mid_box : Array[Iv] = []
        for iv in leaf.box {
          mid_box.push(Iv::exact(iv.mid()))
        }
        let val = g(mid_box)
        if val.hi < -1.0e-9 {
          has_safe = true
        } else {
          has_unknown = true
        }
      }
      IvUnsafe => ()
    }
  }
  let _ = @rt.rice_overapprox(rf, false, !has_safe && !has_unknown)
  if has_safe {
    (@rt.SemiOutcome::ProvenTrue(leaves.length()), leaves.length())
  } else if !has_unknown {
    (@rt.SemiOutcome::RefutedFalse(leaves.length()), leaves.length())
  } else {
    (@rt.SemiOutcome::UnknownExhausted(leaves.length()), leaves.length())
  }
}

///|
/// **定理 62（`LRA62`）**：LRA Fourier–Motzkin + Farkas 完全可判定性（零未知灰區）vs 非線性擴展 `δ`-判定與超越週期根邊界。
pub fn theorem_lra_nonlinear_boundary(rf : RegFile16) -> Cert {
  // 1. LRA 可行多面體：x₁ + x₂ ≤ 2, −x₁ ≤ 0, −x₂ ≤ 0, −x₁ − x₂ ≤ −1
  let poly_sat = @rt.polytope_new(
    rf,
    @rt.Mat::new(4, 2, [1.0, 1.0, -1.0, 0.0, 0.0, -1.0, -1.0, -1.0]).unwrap(),
    [2.0, 0.0, 0.0, -1.0],
  ).unwrap()
  let dec_sat = fourier_motzkin_2d_decide(rf, poly_sat, 10.0).unwrap()
  let sat_ok = match dec_sat {
    Feasible(x) =>
      @rt.polytope_max_violation(poly_sat, x).unwrap_or(1.0) <= 1.0e-9
    Infeasible(_, _) => false
  }
  // 2. LRA 不可行多面體：x₁ + x₂ ≤ 1 且 −x₁ − x₂ ≤ −3（即 x₁ + x₂ ≥ 3）
  let poly_unsat = @rt.polytope_new(
    rf,
    @rt.Mat::new(2, 2, [1.0, 1.0, -1.0, -1.0]).unwrap(),
    [1.0, -3.0],
  ).unwrap()
  let dec_unsat = fourier_motzkin_2d_decide(rf, poly_unsat, 10.0).unwrap()
  let unsat_ok = match dec_unsat {
    Infeasible(_y, rhs) => rhs < 0.0 // farkas_search 中 rhs = yᵀb < 0 見證不可行
    Feasible(_) => false
  }
  // 3. 非線性擴展：
  // (a) 內點可滿足 x₁² + x₂² − 1 ≤ 0 -> ProvenTrue
  // (b) 嚴格不可滿足 x₁² + x₂² + 0.5 ≤ 0 -> RefutedFalse
  // (c) 退化相切奇異點 x₁² + x₂² ≤ 0 -> UnknownExhausted（δ-可判定邊界！）
  let root = [Iv::new(-1.5, 1.5).unwrap(), Iv::new(-1.5, 1.5).unwrap()]
  let (nl_sat, _) = nonlinear_delta_decide(
    rf,
    fn(b) { b[0].square().add(b[1].square()).sub(Iv::exact(1.0)) },
    root,
    0.05,
    10,
  )
  let (nl_unsat, _) = nonlinear_delta_decide(
    rf,
    fn(b) { b[0].square().add(b[1].square()).add(Iv::exact(0.5)) },
    root,
    0.05,
    10,
  )
  let (nl_tangent, _) = nonlinear_delta_decide(
    rf,
    fn(b) { b[0].square().add(b[1].square()) },
    root,
    0.05,
    10,
  )
  let nl_ok = match (nl_sat, nl_unsat, nl_tangent) {
    (
      @rt.SemiOutcome::ProvenTrue(_),
      @rt.SemiOutcome::RefutedFalse(_),
      @rt.SemiOutcome::UnknownExhausted(_),
    ) => true
    _ => false
  }
  let holds = sat_ok && unsat_ok && nl_ok
  {
    holds,
    slack: if holds {
      1.0
    } else {
      0.0
    },
    note: "LRA1 Fourier–Motzkin 可行內點=✓、不可行 Farkas 對偶=✓（零未知區）；LRA2 非線性圓盤=ProvenTrue、正定二次=RefutedFalse、退化相切點 x₁²+x₂²≤0=UnknownExhausted(δ-邊界)",
    witness: [],
  }
}

// =============================================================================
// 63. 一般非線性系統 Lyapunov 穩定性判定邊界 (Nonlinear Lyapunov Decidability Boundary)
// =============================================================================

///|
/// 非線性系統穩定性三層分類結果：
/// * `LocalRoACertified(c_max)`：線性化 Hurwitz，由 `@rt.lyap_in_roa` 與 `@rt.lyap_decay_verify` 認證局部吸引域 `{V ≤ c_max}`，但在外圍存在有限逃逸反例；
/// * `GlobalSosCertified(deg)`：線性化退化或二次失敗，但由 `deg` 次多項式 SOS 李導數認證全域穩定；
/// * `UnstableRefuted`：在原點或指定域上發現發散證明。
#derive(Eq, Debug)
pub(all) enum LyapBoundaryKind {
  LocalRoACertified(Double)
  GlobalSosCertified(Int32)
  UnstableRefuted
}

///|
/// 檢驗雙曲局部穩定但全域有限逃逸之系統 `ẋᵢ = −xᵢ + xᵢ³`：
/// 在次水平集 `V(x) = x₁² + x₂² ≤ c`（`0 < c < 1`）內由 `@rt.lyap_in_roa` 與 `@rt.lyap_decay_verify`
/// 認證指數衰減 `V̇ ≤ −2(1−c)V`；而在 `|x₁| > 1` 處 `V̇ > 0`（反駁全域漸近穩定 GAS）。
pub fn verify_local_roa_vs_global_escape(
  rf : RegFile16,
  level_c : Double,
) -> Result[(Bool, Bool, Double), String] {
  if level_c <= 0.0 || level_c >= 1.0 {
    return Err("吸引域閾值 c 需位於 (0, 1)")
  }
  let p = @rt.Mat::identity(2)
  let lam = 2.0 * (1.0 - level_c)
  let mut roa_decay_ok = true
  let mut min_margin = 1.0e300
  let radii = [0.2, 0.4, 0.6, level_c.sqrt() * 0.98]
  for r in radii {
    for k = 0; k < 16; k = k + 1 {
      let ang = 2.0 * 3.141592653589793 * k.to_double() / 16.0
      let x1 = r * @math.cos(ang)
      let x2 = r * @math.sin(ang)
      let x = [x1, x2]
      let in_roa = @rt.lyap_in_roa(rf, p, x, level_c).unwrap_or(false)
      if !in_roa {
        roa_decay_ok = false
      }
      let fx = [-x1 + x1 * x1 * x1, -x2 + x2 * x2 * x2]
      let v = @rt.lyap_quad(rf, p, x).unwrap_or(0.0)
      let vdot = @rt.lyap_dot_quad(rf, p, x, fx).unwrap_or(0.0)
      match @rt.lyap_decay_verify(rf, v, vdot, lam, 1.0e-9) {
        Ok(m) => if m < min_margin { min_margin = m }
        Err(_) => roa_decay_ok = false
      }
    }
  }
  // 外圍反例點 x = [1.5, 0.0]：V = 2.25 > 1，V̇ = 2 * 1.5 * (-1.5 + 3.375) = +5.625 > 0
  let x_out = [1.5, 0.0]
  let fx_out = [-1.5 + 1.5 * 1.5 * 1.5, 0.0]
  let vdot_out = @rt.lyap_dot_quad(rf, p, x_out, fx_out).unwrap_or(0.0)
  let escape_refuted = vdot_out > 0.0
  Ok((roa_decay_ok, escape_refuted, min_margin))
}

///|
/// **定理 63（`LYB63`）**：非線性 Lyapunov 穩定性三大邊界：
/// (1) 局部 ROA 認證 vs 外圍有限逃逸反例；
/// (2) `Df(0) = 0` 非雙曲系統線性化失效但 SOS 成功；
/// (3) **次數階層分離定理**：系統 `ẋ₁ = −x₁ − 2x₂³, ẋ₂ = 2x₁³ − x₂` 在二次 Lyapunov `V₂ = x₁² + x₂²` 下
///     出現 `V̇₂(2,1) = +14 > 0`（失敗），但提升至四次 `V₄ = x₁⁴ + x₂⁴` 後 `−L_f V₄ = (2x₁²)² + (2x₂²)² ∈ ΣSOS` 全域成立！
pub fn theorem_nonlinear_lyap_boundary(rf : RegFile16) -> Cert {
  // 1. 局部 ROA (c = 0.64) 認證 vs |x|>1 逃逸反例
  let (roa_ok, escape_ok, roa_margin) = match
    verify_local_roa_vs_global_escape(rf, 0.64) {
    Ok(v) => v
    Err(e) => return Cert::fail("ROA 邊界驗證失敗：" + e, [])
  }
  // 2. 非雙曲系統 ẋ₁ = −x₁³, ẋ₂ = −x₂³：Df(0) = 0 使 lyap_solve_ct 失敗，但 SOS 成功
  let j_zero = @rt.Mat::zeros(2, 2)
  let linear_fails_on_nonhyperbolic = lyap_solve_ct(
      j_zero,
      @rt.Mat::identity(2),
    )
    is Err(_)
  let x1 = MPoly::variable(2, 0)
  let x2 = MPoly::variable(2, 1)
  let x1_2 = x1.mul(x1)
  let x2_2 = x2.mul(x2)
  let x1_3 = x1_2.mul(x1)
  let x2_3 = x2_2.mul(x2)
  // 3. 次數階層分離：f = [−x₁ − 2x₂³, 2x₁³ − x₂]
  let f_vec = [x1.scale(-1.0).sub(x2_3.scale(2.0)), x1_3.scale(2.0).sub(x2)]
  // (a) 二次候選 V₂ = x₁² + x₂² 在點 (2, 1) 的李導數 L_f V₂(2,1) = +14 > 0
  let v2 = x1_2.add(x2_2)
  let lfv2 = mpoly_lie_derivative(v2, f_vec).unwrap()
  let lfv2_at_2_1 = lfv2.eval([2.0, 1.0])
  let deg2_fails = lfv2_at_2_1 > 10.0
  // (b) 四次候選 V₄ = x₁⁴ + x₂⁴：-L_f V₄ = 4x₁⁴ + 4x₂⁴ = (2x₁²)² + (2x₂²)² ∈ ΣSOS
  let v4 = x1_2.mul(x1_2).add(x2_2.mul(x2_2))
  let deg4_sos_ok = sos_lyapunov_cert(v4, f_vec, 0.0, [x1_2, x2_2], [
    x1_2.scale(2.0),
    x2_2.scale(2.0),
  ]).unwrap_or(false)
  let holds = roa_ok &&
    escape_ok &&
    linear_fails_on_nonhyperbolic &&
    deg2_fails &&
    deg4_sos_ok
  {
    holds,
    slack: lfv2_at_2_1,
    note: "LYB1 局部 ROA(c=0.64) 衰減=✓（裕度=" +
    fmt_fixed(roa_margin, 4) +
    "）、外圍逃逸反例 V̇(1.5,0)=+5.625>0；LYB2 Df(0)=0 線性化失敗=✓；LYB3 次數分離：二次 V₂ 在 (2,1) 處 V̇₂=+" +
    fmt_fixed(lfv2_at_2_1, 1) +
    ">0 失敗，四次 V₄=x₁⁴+x₂⁴ SOS 全域證明=✓",
    witness: [roa_margin, lfv2_at_2_1],
  }
}
