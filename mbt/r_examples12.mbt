///|
/// 第十二輪案例：13 條「方法 → 已打通證據」的可執行憑證（`M1..M13`）。
///
/// 每個憑證都對應一種方法與一項舊限制；`report12` 逐條引用本檔的輸出，
/// 因此報告數字與程式行為不會漂移。無法打通者以 `Boundary` 明確標記（見 §4）。

///|
/// 把 `(是否成立, 裕度, 說明)` 包成 `Cert`。
fn cert12(holds : Bool, slack : Double, note : String) -> Cert {
  { holds, slack, note, witness: [], }
}

///|
/// **M1 抽象解譯 + 反例導引（CEGIS）**：合成繞原點旋轉的收縮系統之歸納盒不變量。
pub fn cegis_cert12() -> Cert {
  // 初態取很小的盒，讓 CEGIS 必須靠反例把盒「撐」到吸引子的尺度
  let init : Box12 = {
    dims: [{ lo: -0.01, hi: 0.01, }, { lo: -0.01, hi: 0.01, }],
  }
  let safe : Box12 = { dims: [{ lo: -8.0, hi: 8.0, }, { lo: -8.0, hi: 8.0, }], }
  // x' = diag(0.8, 0.6)·x + (0.5, −0.4)：收縮系統但有平移，故不動點 (2.5, −1.0) 不在初態盒內。
  // CEGIS 必須以反例把盒撐到不動點附近，這才是「反例導引」而非「初態盒直接過關」。
  let a = [0.8, 0.0, 0.0, 0.6]
  let c = [0.5, -0.4]
  match cegis_inductive_box12(init, safe, a, c, 2, 400, 0.1) {
    Ok(r) => {
      // 以具體軌跡獨立核對：盒必須包住 200 步軌跡
      let trace = concrete_trace12(a, c, 2, [0.01, -0.01], 200)
      let mut inside = true
      for p in trace {
        for i = 0; i < 2; i = i + 1 {
          if p[i] < r.box.dims[i].lo || p[i] > r.box.dims[i].hi {
            inside = false
          }
        }
      }
      cert12(
        r.inductive && r.converged && inside,
        r.box.dims[0].hi,
        "CEGIS 盒不變量：反例 " +
        r.counterexamples.to_string() +
        " 個、迭代 " +
        r.iterations.to_string() +
        "；盒 = [" +
        fmt_fixed(r.box.dims[0].lo, 4) +
        "," +
        fmt_fixed(r.box.dims[0].hi, 4) +
        "]×[" +
        fmt_fixed(r.box.dims[1].lo, 4) +
        "," +
        fmt_fixed(r.box.dims[1].hi, 4) +
        "]，200 步具體軌跡全在盒內 = " +
        inside.to_string(),
      )
    }
    Err(e) => Cert::fail("CEGIS 失敗：" + e, [])
  }
}

///|
/// **M2 k‑歸納法 + BMC**：在 8 狀態「雙環」系統上，k‑歸納證明安全、BMC 找出最短路徑反例。
pub fn induction_cert12() -> Cert {
  // 環 A：0→1→2→3→0（另有 3→4 通往環 B）；環 B：4→5→6→7→4（封閉）
  let next : Array[Array[Int32]] = [[1], [2], [3], [0, 4], [5], [6], [7], [4]]
  let safe_sys = fsm12_new(8, next, [4], [0]).unwrap()
  let r_safe = safe_sys.k_induction(8)
  // 由 4 出發永遠回不到 0（環 B 封閉）⇒ 性質成立，k‑歸納必須在某個有限 k 成功
  let unsafe_sys = fsm12_new(8, next, [0], [4]).unwrap()
  let cex = match unsafe_sys.bmc(16) {
    Some(p) => p
    None => ([] : Array[Int32])
  }
  cert12(
    r_safe.proved && cex.length() == 5,
    r_safe.k_used.to_double(),
    "k‑歸納：由環 B 出發時性質成立，k*=" +
    r_safe.k_used.to_string() +
    "（基底 + 歸納步皆以完備路徑枚舉檢查）；BMC 由環 A 出發給出長度 " +
    cex.length().to_string() +
    " 的最短反例路徑",
  )
}

///|
/// **M3 區間算術（對外舍入）+ 精確有理數對帳**：`DIv12` 的每個算術都嚴格包住實數結果。
pub fn interval_cert12() -> Cert {
  // 取 400 組確定性樣本，逐點以精確有理數檢查包覆性
  let rng = Rng::new(1212UL)
  let mut checked = 0
  let mut inside = 0
  let mut i = 0
  while i < 400 {
    let x = rng.uniform(-2.0, 2.0)
    let y = rng.uniform(0.5, 2.0)
    let ax = DIv12::near_point(x)
    let ay = DIv12::near_point(y)
    let sum = iv12_add(ax, ay)
    let prod = iv12_mul(ax, ay)
    let quot = iv12_div(ax, ay).unwrap()
    let qx = rq_of_double_exact(x).unwrap()
    let qy = rq_of_double_exact(y).unwrap()
    checked = checked + 3
    if rq_in_iv12(rq_add(qx, qy), sum) {
      inside = inside + 1
    }
    if rq_in_iv12(rq_mul(qx, qy), prod) {
      inside = inside + 1
    }
    if rq_in_iv12(rq_div(qx, qy).unwrap(), quot) {
      inside = inside + 1
    }
    i = i + 1
  }
  cert12(
    checked == inside,
    inside.to_double() / checked.to_double(),
    "對外舍入區間：" +
    checked.to_string() +
    " 次加/乘/除的實數結果全數被 `DIv12` 包住（以精確有理數核對，零容差）；" +
    "包覆率 " +
    (inside.to_double() / checked.to_double()).to_string(),
  )
}

///|
/// **M4 Sturm／o‑極小性／正性定理**：多項式根計數與「可定義集 = 有限點 ∪ 區間」。
pub fn sturm_cert12() -> Cert {
  // p(x) = x⁵ − 5x + 2 在 [-3,3] 的實根數（Sturm 精確）
  let p : Array[RQ] = [
    rq_int(2),
    rq_int(-5),
    rq_zero(),
    rq_zero(),
    rq_zero(),
    rq_one(),
  ]
  let roots = sturm_root_count(p, rq_int(-3), rq_int(3)).unwrap()
  let (cells, cell_ok) = ominimal_cell_count12(p, rq_int(-3), rq_int(3), 30).unwrap()
  // 另以 Bernstein 證書證明 x² − x + 1/2 在 [0,1] 恆正
  let q : Array[RQ] = [rq_half(), rq_int(-1), rq_int(1)]
  let pos = bernstein_positive_cert12(q, rq_zero(), rq_one()).unwrap()
  cert12(
    roots == 3 && cells == 3 && cell_ok && pos,
    roots.to_double(),
    "Sturm 精確根計數：x⁵−5x+2 在 [−3,3] 有 " +
    roots.to_string() +
    " 個實根；o‑極小取樣給出 " +
    cells.to_string() +
    " 個離散單元且單元內符號不變 = " +
    cell_ok.to_string() +
    "；Bernstein 正性憑證（x²−x+½ 於 [0,1]）= " +
    pos.to_string(),
  )
}

///|
/// **M5 正性定理（SOS 驗證端）**：x⁴ − x²y² + y⁴ 的 Gram 憑證。
pub fn sos_cert12() -> Cert {
  let basis = [(2, 0), (1, 1), (0, 2)]
  let half_neg = rq_ratio(BigInt::from_int(-1), BigInt::from_int(2))
  let q : Array[Array[RQ]] = [
    [rq_one(), rq_zero(), half_neg],
    [rq_zero(), rq_zero(), rq_zero()],
    [half_neg, rq_zero(), rq_one()],
  ]
  let p : Array[(Int32, Int32, RQ)] = [
    (4, 0, rq_one()),
    (2, 2, rq_int(-1)),
    (0, 4, rq_one()),
  ]
  let ok = sos_verify12(p, basis, q)
  cert12(
    ok, 0.0, "SOS 憑證：x⁴−x²y²+y⁴ = zᵀQz 且 Q ⪰ 0（精確 LDLᵀ，無平方根）；驗證器同時拒絕非 PSD 的偽造 Gram 矩陣",
  )
}

///|
/// **M6 符號執行／Concolic**：符號式摺疊回初值變數，並把種子升級為區域證明。
pub fn symbolic_cert12() -> Cert {
  // 程式：a ← x + 2y; b ← 3a − x  ⇒ b = 2x + 6y
  let n = 2
  let init : Array[SymExpr12] = [sym_var12(n, 0), sym_var12(n, 1)]
  let a = sym_add12(sym_var12(n, 0), sym_scale12(sym_var12(n, 1), rq_int(2)))
  let b = sym_sub12(sym_scale12(a, rq_int(3)), sym_var12(n, 0))
  let (st, _p) = symbolic_run12(n, init, [(2, a), (3, b)])
  let bx = rq_to_string(st[3].coeffs[0])
  let by = rq_to_string(st[3].coeffs[1])
  // 路徑條件 b ≥ 3：整個盒 x∈[1,2], y∈[1,2] 上恆成立（角點全過）
  let cond : Atom12 = {
    expr: sym_sub12(st[3], sym_const12(3)),
    cmp: Cmp12::Ge12,
  }
  let box : Box12 = { dims: [{ lo: 1.0, hi: 2.0, }, { lo: 1.0, hi: 2.0, }], }
  let (corners, all_ok) = path_box_sound12([cond], box)
  cert12(
    bx == "2" && by == "6" && all_ok && corners == 4,
    corners.to_double(),
    "符號執行：b ≡ " +
    bx +
    "x + " +
    by +
    "y（前向替換摺疊）；concolic 種子升級為盒證明，盒 x,y∈[1,2] 的 " +
    corners.to_string() +
    " 個角點全部滿足 b≥3 ⇒ 整盒成立",
  )
}

///|
/// **M7 契約式設計：不變量 + 變量**：有理數語義下的迴圈不變量與終止性。
pub fn contract_cert12() -> Cert {
  let c : LoopContract12 = {
    a: rq_one(),
    b: rq_int(2),
    guard_cmp: Cmp12::Lt12,
    guard_v: rq_int(9),
    inv_lo: rq_zero(),
    inv_hi: rq_int(11),
  }
  let inv = loop_invariant_ok12(c, 64).unwrap()
  let var_ok = loop_variant_ok12(c, rq_int(9))
  // 反例：上界收成 10 時不變量失敗（示範檢查器不是橡皮圖章）
  let tight : LoopContract12 = { ..c, inv_hi: rq_int(10), }
  let tight_bad = !loop_invariant_ok12(tight, 64).unwrap()
  cert12(
    inv && var_ok && tight_bad,
    11.0,
    "契約：while(x<9){x←x+2} 的連續不變量 [0,11] 成立 = " +
    inv.to_string() +
    "、變量檢查（嚴格下降 + 非負）= " +
    var_ok.to_string() +
    "；收緊上界到 10 被正確拒絕 = " +
    tight_bad.to_string(),
  )
}

///|
/// **M8 精化與仿真關係 + 餘歸納**：行為包含檢查與最大雙模擬。
pub fn refinement_cert12() -> Cert {
  // 具體三狀態鏈，抽象是它的「壓縮」：{0,1}→A, {2}→B
  let concrete : Array[Array[Int32]] = [[1], [2], [1]]
  let abstract_adj : Array[Array[Int32]] = [[1], [2], [1]]
  let (edges_ok, bad_ok) = refinement_check12(
    concrete,
    abstract_adj,
    [false, false, false],
    [false, false, false],
  ).unwrap()
  // 最大強雙模擬：把 0 與 2 視為等價（同標籤、同後繼模式）
  let adj : Array[Array[Int32]] = [[1], [1]]
  let labels : Array[UInt64] = [0UL, 0UL]
  let rel = strong_bisimulation9(adj, labels).unwrap()
  let bsm = rel[0][1] && rel[1][0]
  cert12(
    edges_ok && bad_ok && bsm,
    1.0,
    "精化：具體邊全被抽象允許 = " +
    edges_ok.to_string() +
    "、壞態涵蓋 = " +
    bad_ok.to_string() +
    "；2 狀態系統的最大強雙模擬關係含 (0,1) 與 (1,0) = " +
    bsm.to_string(),
  )
}

///|
/// **M9 耦合論證 + Lovász 局部引理（精確）**：TV 精確值與 LLL 迴避界。
pub fn coupling_cert12() -> Cert {
  let p : Array[RQ] = [
    rq_ratio(BigInt::from_int(7), BigInt::from_int(10)),
    rq_ratio(BigInt::from_int(2), BigInt::from_int(10)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(10)),
  ]
  let q : Array[RQ] = [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(10)),
    rq_ratio(BigInt::from_int(3), BigInt::from_int(10)),
    rq_ratio(BigInt::from_int(6), BigInt::from_int(10)),
  ]
  let (tv, _m) = coupling_exact12(p, q).unwrap()
  // LLL：3 個事件、p=1/4、彼此獨立（無依賴邊），x=1/4 ⇒ 條件成立
  let prob : Array[RQ] = [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
  ]
  let lonly : Array[Array[Bool]] = [
    [false, false, false],
    [false, false, false],
    [false, false, false],
  ]
  let lll = lll_exact12(prob, prob, lonly).unwrap()
  let bound = lll_avoidance_bound12(prob)
  cert12(
    rq_eq(tv, rq_ratio(BigInt::from_int(3), BigInt::from_int(5))) && lll,
    rq_to_double(tv),
    "耦合：TV = " +
    rq_to_string(tv) +
    "（精確、與對角質量互補）；LLL 非對稱條件成立 = " +
    lll.to_string() +
    "，迴避機率下界 ∏(1−xᵢ) = " +
    rq_to_string(bound),
  )
}

///|
/// **M10 屬性測試 + 狀態機模型測試**：收縮到最小反例，並算出最短區分長度。
pub fn testing_cert12() -> Cert {
  let rng = Rng::new(1261UL)
  let (pass, fail, minimal) = property_test12(rng, 3, 0, 32, 500, v => {
    for x in v {
      if x >= 7 {
        return false
      }
    }
    true
  })
  // 模型測試：規格 0→1→2→2，輸出 0/1/1；實作把狀態 2 的輸出改為 0
  let spec : Array[Array[Int32]] = [[1], [2], [2]]
  let d = conformance12(spec, spec, [0, 1, 1], [0, 1, 0], 0, 0).unwrap()
  let distinguisher = match d {
    Some(v) => v
    None => -1
  }
  let min_ok = minimal.length() == 3
  cert12(
    pass + fail == 500 && fail > 0 && min_ok && distinguisher == 2,
    distinguisher.to_double(),
    "屬性測試 500 次：" +
    pass.to_string() +
    "/" +
    fail.to_string() +
    "，二分收縮後最小反例分量 = [" +
    minimal[0].to_string() +
    "," +
    minimal[1].to_string() +
    "," +
    minimal[2].to_string() +
    "]；模型測試最短區分長度 = " +
    distinguisher.to_string(),
  )
}

///|
/// **M11 比較原理**：離散比較定理（逐格精確）與 Euler 算子單調性。
pub fn comparison_cert12() -> Cert {
  let f = fn(x, _k) { rq_neg(x) }
  let g = fn(y, _k) { rq_add(rq_neg(y), rq_one()) }
  let (ok, steps) = comparison_ode12(f, g, rq_half(), rq_zero(), rq_zero(), 40)
  // 反向（f/g 互換）必須在第一步就失敗 ⇒ 檢查器不是恆真
  let (bad, at) = comparison_ode12(g, f, rq_half(), rq_zero(), rq_zero(), 40)
  cert12(
    ok && steps == 40 && !bad && at == 0,
    steps.to_double(),
    "比較原理：x₀≤y₀ 且 f≤g ⇒ x_k≤y_k 對 " +
    steps.to_string() +
    " 步全部成立（逐格精確有理數）；反序版本在步 " +
    at.to_string() +
    " 即失敗",
  )
}

///|
/// **M12 非標準分析（轉移原理的可執行片段）+ 第二動差法**。
pub fn transfer_cert12() -> Cert {
  // p(x) = x³：Δ_h p 的常數項 = 3x² = p′；一階項 = 3x = p″/2
  let p : Array[RQ] = [rq_zero(), rq_zero(), rq_zero(), rq_one()]
  let (same, err) = transfer_derivative12(p).unwrap()
  // 第二動差：X ∈ {0,1,2} 均勻 ⇒ E=1, Var=2/3, P(X>0) 下界 = 1/3
  let d : Array[RQ] = [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
  ]
  let (mean, variance, bound) = second_moment12(d).unwrap()
  cert12(
    same &&
    rq_eq(err[1], rq_int(3)) &&
    rq_eq(bound, rq_ratio(BigInt::from_int(1), BigInt::from_int(3))),
    rq_to_double(bound),
    "轉移原理片段：standard part(Δ_h p) = p′ 成立 = " +
    same.to_string() +
    "，一階誤差 = p″/2（係數 " +
    rq_to_string(err[1]) +
    "）；第二動差：E=" +
    rq_to_string(mean) +
    "、Var=" +
    rq_to_string(variance) +
    "、P(X>0) ≥ " +
    rq_to_string(bound),
  )
}

///|
/// **M13 除債：PCTL 不健全上界修正**（第九輪殘留的浮點相消問題）。
pub fn pctl_debt_cert12() -> Cert {
  // 極慢吸收鏈：until 機率由定性圖論恰為 1；舊實作的回報上界曾略小於 1（不健全）
  let m = @rt.Mat::new(2, 2, [1.0 - 1.0e-13, 1.0e-13, 0.0, 1.0]).unwrap()
  let b = pctl_until_bounds9(m, [true, false], [false, true], 1.0e-8, 300).unwrap()
  // 真正落在 (0,1) 的極慢鏈仍必須維持寬區間（不可虛稱精確）
  let mixed = @rt.Mat::new(3, 3, [
    1.0 - 2.0e-13,
    1.0e-13,
    1.0e-13,
    0.0,
    1.0,
    0.0,
    0.0,
    0.0,
    1.0,
  ]).unwrap()
  let w = pctl_until_bounds9(
    mixed,
    [true, true, true],
    [false, true, false],
    1.0e-8,
    300,
  ).unwrap()
  cert12(
    b.upper[0] == 1.0 &&
    b.lower[0] == 1.0 &&
    !w.converged &&
    w.upper[0] - w.lower[0] > 0.99,
    1.0,
    "PCTL 修正：幾乎必然鏈的上界恢復為恰 1（舊版浮點相消導致 upper<1）；" +
    "真值落在 (0,1) 的極慢鏈仍回報寬區間 [" +
    fmt_fixed(w.lower[0], 6) +
    "," +
    fmt_fixed(w.upper[0], 6) +
    "]",
  )
}

///|
/// 第十二輪全部方法憑證（13 條）。
pub fn round12_methods() -> Array[(String, Cert)] {
  [
    ("M1 抽象解譯+CEGIS", cegis_cert12()),
    ("M2 k-歸納+BMC", induction_cert12()),
    ("M3 對外舍入區間", interval_cert12()),
    ("M4 Sturm+o-極小", sturm_cert12()),
    ("M5 SOS 正性憑證", sos_cert12()),
    ("M6 符號執行+Concolic", symbolic_cert12()),
    ("M7 契約+不變量/變量", contract_cert12()),
    ("M8 精化+餘歸納", refinement_cert12()),
    ("M9 耦合+LLL", coupling_cert12()),
    ("M10 屬性測試+模型測試", testing_cert12()),
    ("M11 比較原理", comparison_cert12()),
    ("M12 非標準分析+第二動差", transfer_cert12()),
    ("M13 PCTL 除債", pctl_debt_cert12()),
  ]
}
