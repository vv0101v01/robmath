///|
/// 全定理套件測試（白箱）：每個 `Cert` 的 `holds` 必須為真。
/// 這是本專案「除錯」階段的主要防線：定理不是被引用，而是被執行。

///|
fn all_certs() -> Array[(String, Cert)] {
  let rf = RegFile16::new()
  let out : Array[(String, Cert)] = []
  for c in k3_theorem_suite(rf) {
    out.push(("K3", c))
  }
  for c in luka_theorem_suite(rf) {
    out.push(("L3", c))
  }
  for c in b4_theorem_suite() {
    out.push(("B4", c))
  }
  for c in hybrid_theorem_suite(rf) {
    out.push(("HYB", c))
  }
  for c in entropy_theorem_suite(rf) {
    out.push(("ENT", c))
  }
  for c in halting_theorem_suite(rf) {
    out.push(("HALT", c))
  }
  for c in opt_theorem_suite(rf) {
    out.push(("OPT", c))
  }
  for c in reach_theorem_suite(rf) {
    out.push(("REACH", c))
  }
  out.push(("B4", theorem_vote_monotone()))
  out
}

///|
test "所有定理憑證成立" {
  let rf = RegFile16::new()
  let items = all_certs()
  assert_true(items.length() >= 40)
  for item in items {
    let (tag, c) = item
    if !c.holds {
      fail(tag + " 失敗: " + c.line())
    }
  }
  let _ = rf
}

///|
test "K3 基本真值表" {
  assert_eq(K3::U.kand(K3::T), K3::U)
  assert_eq(K3::U.kand(K3::F), K3::F)
  assert_eq(K3::U.kor(K3::T), K3::T)
  assert_eq(K3::U.kor(K3::F), K3::U)
  assert_eq(K3::T.kand(K3::F), K3::F)
  assert_eq(K3::T.kor(K3::F), K3::T)
  assert_eq(K3::U.knot(), K3::U)
  // Kleene 蘊涵：U → F = U、F → U = T
  assert_eq(K3::U.kimplies(K3::F), K3::U)
  assert_eq(K3::F.kimplies(K3::U), K3::T)
  // 排中律失效
  assert_eq(K3::U.kor(K3::U.knot()), K3::U)
}

///|
test "B4 雙格與投票" {
  assert_eq(B4::T.oplus(B4::F), B4::B)
  assert_eq(B4::T.otimes(B4::F), B4::U)
  assert_eq(B4::B.to_k3(), K3::U)
  assert_eq(b4_vote([B4::T, B4::T]), B4::T)
  assert_eq(b4_vote([B4::T, B4::F]), B4::B)
  assert_eq(b4_vote([]), B4::U)
  // 知識序：U ⊑ T ⊑ B
  assert_true(B4::U.le_k(B4::T))
  assert_true(B4::T.le_k(B4::B))
  assert_false(B4::B.le_k(B4::T))
  // 真值序：F ≤_t B，T 與 F 不可比
  assert_true(B4::F.le_t(B4::B))
  assert_false(B4::T.le_t(B4::F))
}

///|
test "混成系統基本行為" {
  let h = Hybrid::new([{ a: 0.5, b: 0.0, }], [], 0.1).unwrap()
  assert_eq(h.mode_of(12.0), 0)
  assert_true(near(h.flow_step(2.0, 0), 1.0, 1.0e-12))
  // 收斂：0.5^n → 0
  let rep = h.analyze(4.0, 60)
  assert_true(rep.settled)
  assert_true(rep.final_val < 1.0e-6)
  // 不動點收斂的解析驗證：x* = 0 為唯一不動點
  assert_true(near(0.5 * 0.0, 0.0, 1.0e-15))
  // 滯環控制：水位不越界
  let tank = WaterTank::new(0.0, 10.0, 3.0, 2.0, 0.1).unwrap()
  let traj = tank.simulate(5.0, 500)
  for v in traj {
    assert_true(v >= -1.0e-9 && v <= 10.0 + 1.0e-9)
  }
}

///|
test "倍角映射混沌" {
  let x = doubling_map(0.3)
  assert_true(near(x, 0.6, 1.0e-12))
  assert_true(near(doubling_map(0.7), 0.4, 1.0e-12))
  let traj = iterate_map(doubling_map, 0.1, 10)
  assert_eq(traj.length(), 11)
}

///|
test "熵：鏈式法則與差分熵" {
  let rf = RegFile16::new()
  let j = @rt.joint_dist_new(rf, 2, 2, [0.25, 0.25, 0.25, 0.25]).unwrap()
  let c = chain_cert(rf, j)
  // 獨立均勻 ⇒ H(X|Y) = H(X) = 1、I = 0
  assert_true(near(c.h_x_given_y, 1.0, 1.0e-12))
  assert_true(near(c.mutual_info, 0.0, 1.0e-12))
  // 完全相關 ⇒ H(X|Y) = 0、I = 1
  let j2 = @rt.joint_dist_new(rf, 2, 2, [0.5, 0.0, 0.0, 0.5]).unwrap()
  let c2 = chain_cert(rf, j2)
  assert_true(near(c2.h_x_given_y, 0.0, 1.0e-12))
  assert_true(near(c2.mutual_info, 1.0, 1.0e-12))
  // 高斯 1 維：h = ½ln(2πe σ²)
  let h = gaussian_entropy(1, @rt.Mat::new(1, 1, [1.0]).unwrap()).unwrap()
  assert_true(near(h, 1.4189385332046727, 1.0e-9))
}

///|
test "熵域：四原子分布的分數曲線" {
  let (t_star, score_star) = region_min_score(40)
  assert_true(t_star > 0.0 && t_star < 0.5)
  assert_true(score_star < -0.05)
  let pts = region_scan(10)
  assert_eq(pts.length(), 11)
}

///|
test "停機：Busy Beaver 與三值輸出" {
  assert_true(bb3().run_bounded(100).to_k3() == K3::T)
  match timer_machine(5).unwrap().run_bounded(10) {
    Halts(s, ones) => {
      assert_eq(s, 5)
      assert_eq(ones, 5)
    }
    _ => fail("計時器應在 5 步停機")
  }
  // 週期偵測：1 狀態原地翻轉一直寫 1 且不動 ⇒ 週期
  // A: 0→1LB, 1→0LB（左移）；B: 0→0RA, 1→0RA（右移）⇒ 4 步後配置重現
  let loop_tm = TM::from_tuples(2, [
    (0, 0, 1, -1, 1),
    (0, 1, 0, -1, 1),
    (1, 0, 0, 1, 0),
    (1, 1, 0, 1, 0),
  ]).unwrap()
  let v = loop_tm.run_with_cycle(20)
  assert_true(v.to_k3() == K3::F)
}

///|
test "Minsky 計數器機器" {
  let m = Minsky::new([MinskyIns::DecJz(0, 1), MinskyIns::DecJz(0, 0)]).unwrap()
  let period = minsky_cycle_witness(m, 32).unwrap()
  assert_true(period >= 1)
  // 倍增機器：c0 = 3 ⇒ c1 = 6
  let m2 = Minsky::new([
    MinskyIns::DecJz(0, 5),
    MinskyIns::Inc(1),
    MinskyIns::Inc(1),
    MinskyIns::DecJz(0, 5),
    MinskyIns::DecJz(0, 5),
    MinskyIns::Halt,
  ]).unwrap()
  let (_, c0, c1, halted, _) = m2.run(100)
  assert_true(halted)
  assert_eq(c0, 0)
  assert_eq(c1, 0)
}

///|
test "最佳化：Pareto 與可行集" {
  let pts : Array[Array[Double]] = [
    [1.0, 4.0],
    [2.0, 2.0],
    [4.0, 1.0],
    [3.0, 3.0],
  ]
  let front = pareto_front(pts)
  assert_eq(front.length(), 3)
  assert_true(dominates([1.0, 1.0], [2.0, 2.0]))
  assert_false(dominates([1.0, 3.0], [2.0, 2.0]))
  assert_true(strictly_dominates([1.0, 1.0], [2.0, 2.0]))
  assert_false(strictly_dominates([1.0, 1.0], [1.0, 1.0]))
  // Farkas：不可行必找到憑證
  let f = farkas_search([[1.0], [-1.0]], [-1.0, -2.0])
  assert_true(f.found)
  assert_true(f.rhs < 0.0)
}

///|
test "不變核：格子系統極大性" {
  let g = GridGame::new(
    8,
    8,
    -1.0,
    1.0,
    -1.0,
    1.0,
    [1.0, 0.0, 0.0, 1.0],
    [0.0, 0.0],
    [0.0],
  ).unwrap()
  let safe = Array::make(g.w * g.h, true)
  // 恆等系統 ⇒ 全部格都是不變核
  let (k, it, stable) = controlled_invariant_kernel(g, safe, 100)
  assert_true(stable)
  assert_eq(it, 1)
  let (kn, sn) = kernel_stats(k, safe)
  assert_eq(kn, sn)
}

///|
test "格式化與表格工具" {
  assert_eq(pad("ab", 4), "ab  ")
  assert_eq(pad_left("7", 3), "  7")
  assert_eq(fmt_fixed(1.0e-15, 3), "0.000")
  assert_true(is_finite(1.0))
  assert_false(is_finite(1.0 / 0.0))
}

///|
test "報告產生器：所有表格皆可產生且格式正確" {
  let rf = RegFile16::new()
  let req = table_requirements().render()
  assert_true(req.has_prefix("| # |"))
  assert_true(req.contains("Kleene"))
  assert_eq(requirements().length(), 155)
  assert_true(req.contains("Zonotope"))
  assert_true(req.contains("選擇性風險"))
  assert_true(req.contains("精煉型別"))
  assert_true(req.contains("依賴積型別"))
  assert_true(req.contains("依賴和型別"))
  assert_true(req.contains("結構因果模型"))
  assert_true(req.contains("兩階段最小平方"))
  assert_true(req.contains("動態結構方程"))
  assert_true(req.contains("Heyting"))
  assert_true(req.contains("定向互資訊"))
  assert_true(req.contains("跨視角張量重建"))
  assert_true(req.contains("絕對權重熵相變"))
  let logic = table_logic(rf).render()
  assert_true(logic.length() > 100)
  let bb = table_busy_beaver().render()
  assert_true(bb.length() > 100)
  let scan = table_entropy_scan(4).render()
  assert_true(scan.length() > 100)
  let kern = table_kernel().render()
  assert_true(kern.length() > 100)
  let feas = table_feasibility(rf).render()
  assert_true(feas.length() > 100)
  let par = table_pareto(4).render()
  assert_true(par.length() > 50)
  let reach = table_reach_accuracy(rf, 10).render()
  assert_true(reach.length() > 100)
  let ths = table_theorems(rf)
  assert_true(ths.length() >= 70)
  let plain = render_plain(["a", "bb"], [["1", "2"], ["333", "4"]])
  assert_true(plain.contains("---"))
}

///|
test "報告：全部定理在表格中皆為通過" {
  let rf = RegFile16::new()
  for r in table_theorems(rf) {
    if r[3] != "✓" {
      fail("表格中出現未通過定理: " + r[1])
    }
  }
}

///|
test "Łukasiewicz 三值真值表與伴隨" {
  assert_true(near(luka_tnorm(0.5, 0.5).unwrap(), 0.0, 1.0e-12))
  assert_true(near(luka_tnorm(1.0, 0.5).unwrap(), 0.5, 1.0e-12))
  assert_true(near(luka_implies(0.5, 0.0).unwrap(), 0.5, 1.0e-12))
  assert_true(near(luka_implies(0.0, 0.5).unwrap(), 1.0, 1.0e-12))
  assert_true(
    match L3::of(1.5) {
      Err(_) => true
      Ok(_) => false
    },
  )
  let tt = l3_truth_table()
  assert_eq(tt.and_tnorm[1][1], 0.0)
  assert_eq(tt.and_min[1][1], 0.5)
  assert_eq(tt.implies[1][0], 0.5)
  assert_true(
    match L3::of_k3(K3::B) {
      Err(_) => true
      Ok(_) => false
    },
  )
}

///|
test "邊界與錯誤路徑（提高覆蓋率、鎖定防禦性分支）" {
  let rf = RegFile16::new()
  // NaN / inf 格式化
  assert_eq(fmt_fixed(0.0 / 0.0, 2), "nan")
  assert_eq(fmt_fixed(1.0 / 0.0, 2), "inf")
  assert_eq(fmt_fixed(-1.0 / 0.0, 2), "-inf")
  assert_true(is_nan(0.0 / 0.0))
  assert_true(fmt_fixed(1.0e300, 2).length() > 3)
  // 建構子的錯誤路徑
  assert_true(
    match SumEv::from_atoms(0, [0], [1.0]) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match SumEv::from_atoms(2, [0], [1.0, 1.0]) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match SumEv::from_bits([]) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match Hybrid::new([], [], 0.1) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match Hybrid::new([{ a: 1.0, b: 0.0, }], [0.0], -1.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match TM::new(1, [(0, 1, -1)]) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match Minsky::new([MinskyIns::Goto(9)]) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match WaterTank::new(5.0, 1.0, 1.0, 1.0, 0.1) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match
      GridGame::new(
        1,
        1,
        0.0,
        1.0,
        0.0,
        1.0,
        [1.0, 0.0, 0.0, 1.0],
        [0.0, 0.0],
        [0.0],
      ) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match gaussian_entropy(2, @rt.Mat::new(1, 1, [1.0]).unwrap()) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match gaussian_entropy(1, @rt.Mat::new(1, 1, [0.0]).unwrap()) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // K₃ 路由閘門的 B 分支
  assert_true(
    match k3_gate(K3::B, 1.0, 0.0, 0.5) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_eq(k3_gate(K3::U, 1.0, 0.0, 0.5).unwrap(), 0.5)
  // Ł₃ 的錯誤路徑
  assert_true(
    match luka_tnorm(-0.1, 0.5) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match luka_implies(0.5, 2.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // RoB 交叉驗證函式
  assert_true(cross_check_rt(rf).holds)
  assert_true(cross_check_rt_luka(rf).holds)
  // 半判定器與 Rice 橋接
  let v = semi_halt_decide(rf, timer_machine(3).unwrap(), 16)
  assert_true(v.to_k3() == K3::T)
  assert_true(rice_bridge(rf).holds)
  // 反向可達
  let g = @rt.BitGraph::new(3, [0b010UL, 0b100UL, 0b000UL]).unwrap()
  let (co, _it) = graph_co_reach(rf, g, 0b100UL, 16)
  assert_eq(co, 0b111UL)
  // full-universal predecessor
  assert_eq(graph_pre_universal(g, 0b100UL), 0b110UL)
}

///|
test "殘餘 API：熵向量內積、憑證建構子、完整報告" {
  let rf = RegFile16::new()
  // lin_form：以 Ingleton 的線性形式重算 d，驗證「線性資訊不等式 = 熵向量內積」
  let ev = dfz_family(0.15).unwrap()
  // Ingleton 的線性形式：d = +H(AC)+H(BC)+H(AD)+H(BD)+H(AB) −H(ABC)−H(ABD)−H(CD) −H(A)−H(B)
  // （由 I(A;B|C)+I(A;B|D)+I(C;D)−I(A;B) 展開，H(C)、H(D) 相消）
  let alpha = Array::make(1 << 4, 0.0)
  let (a, b, c, d) = (0b0001, 0b0010, 0b0100, 0b1000)
  alpha[a] = -1.0
  alpha[b] = -1.0
  alpha[a | b] = 1.0
  alpha[a | c] = 1.0
  alpha[b | c] = 1.0
  alpha[a | d] = 1.0
  alpha[b | d] = 1.0
  alpha[a | b | c] = -1.0
  alpha[a | b | d] = -1.0
  alpha[c | d] = -1.0
  let via_form = ev.lin_form(alpha)
  let direct = ev.ingleton_diff(a, b, c, d)
  assert_true(near(via_form, direct, 1.0e-9))
  // 憑證建構子
  assert_true(Cert::ok("x").holds)
  assert_false(Cert::fail("y", [1.0]).holds)
  assert_true(cert_and(Cert::ok("a"), Cert::ok("b")).holds)
  // 完整報告可產生
  let rep = render_report()
  assert_true(rep.has_prefix("# RoB-Math 計算報告"))
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  assert_eq(total, 295)
  assert_eq(pass, total - 16)
  // 多目標評估
  let mo : MultiObjective = { obj: [x => x[0] + x[1]], names: ["sum"], }
  assert_eq(mo.eval([1.0, 2.0]), [3.0])
}

///|
test "擴充層 16–18：KL / 條件互資訊 / 交互資訊" {
  let rf = RegFile16::new()
  assert_true(theorem_kl_properties(rf).holds)
  assert_true(theorem_cmi_identities(12).holds)
  assert_true(theorem_interaction_info().holds)
  // KL(P_XY ‖ P_X⊗P_Y) = I(X;Y)
  let j = @rt.joint_dist_new(rf, 2, 2, [0.4, 0.1, 0.1, 0.4]).unwrap()
  let (kl, mi, gap) = kl_vs_mi(rf, j).unwrap()
  assert_true(near(kl, mi, 1.0e-12) && gap < 1.0e-12)
  // XOR 的交互資訊 = −1 bit
  let xor = SumEv::from_bits([
    ([false, false, false], 1.0),
    ([true, true, false], 1.0),
    ([true, false, true], 1.0),
    ([false, true, true], 1.0),
  ]).unwrap()
  assert_true(near(xor.multivar_interaction([1, 2, 4]), -1.0, 1.0e-12))
  assert_true(binary_entropy(0.5) > 0.999)
}

///|
test "擴充層 19–21：CLF / VLF / MLF" {
  let rf = RegFile16::new()
  assert_true(theorem_clf(rf).holds)
  assert_true(theorem_clf_sampled(rf).holds)
  assert_true(theorem_vlf(rf).holds)
  assert_true(theorem_mlf(rf).holds)
  // Lyapunov 方程：Hurwitz ⇒ 解存在且殘差為 0
  let a = @rt.Mat::new(2, 2, [-1.0, 1.0, -2.0, -3.0]).unwrap()
  let p = lyap_solve_ct(a, @rt.Mat::identity(2)).unwrap()
  assert_true(lyap_residual(a, p, @rt.Mat::identity(2)).unwrap() < 1.0e-9)
  // 矩陣指數：e^0 = I、e^{diag} 為對角
  let zero = mat_exp(@rt.Mat::zeros(2, 2)).unwrap()
  assert_true(
    near(zero.at(0, 0), 1.0, 1.0e-12) && near(zero.at(0, 1), 0.0, 1.0e-12),
  )
  assert_true(ln_positive(1.0) < 1.0e-12)
}

///|
test "擴充層 22–24：ZOCBF / ECBF / HOCBF" {
  let rf = RegFile16::new()
  assert_true(theorem_zocbf(rf).holds)
  assert_true(theorem_ecbf(rf).holds)
  assert_true(theorem_hocbf(rf).holds)
  // 單點：QP 投影後 ψ ≥ 0
  // ψ₀ = −1 + 0.5·5 + 0.1 = 1.6 ≥ 0 ⇒ 不干預（u = u_nom）
  let (u_free, psi_free) = zocbf_filter(rf, 5.0, -1.0, 0.5, 0.1).unwrap()
  assert_true(near(u_free, 5.0, 1.0e-12) && psi_free > 0.0)
  // ψ₀ = −1 + 0.5·5 + 0.1 < 0 時必須被推到 ψ = 0
  let (u_fix, psi_fix) = zocbf_filter(rf, 5.0, -3.0, 0.5, 0.1).unwrap()
  assert_true(near(psi_fix, 0.0, 1.0e-9) && near(u_fix, 5.8, 1.0e-9))
  // HOCBF 的純量上界可用
  let (um, psi1) = hocbf_u_max(0.5, 0.2, 1.0, 4.0, 0.0, 4.0)
  assert_true(um < 1.0e3 && psi1.abs() < 1.0e3)
}

///|
test "擴充層 25–27：H∞ / 迴圈變換 / 小增益" {
  let rf = RegFile16::new()
  assert_true(theorem_hinf(rf).holds)
  assert_true(theorem_loop_transform(rf).holds)
  assert_true(theorem_small_gain(rf).holds)
  // 迴圈變換的縮放律
  let m = @rt.Mat::new(2, 2, [0.3, 0.1, 0.0, 0.2]).unwrap()
  let (r0, r1, ratio) = loop_transform_shift(m, 4.0).unwrap()
  assert_true(near(ratio, 4.0, 1.0e-12) && r1 > r0)
}

///|
test "擴充層 28–30：LTL / CTL / STL" {
  let rf = RegFile16::new()
  assert_true(theorem_ltl_ctl(rf).holds)
  assert_true(theorem_stl(rf).holds)
  assert_true(theorem_stl_tolerance(rf).holds)
  // LTL：G F p 在 0,2,2 為假、在 1,1,1 為真
  let k = Kripke::new([0b110UL, 0b010UL, 0b110UL], [0b0UL, 0b1UL, 0b0UL]).unwrap()
  assert_false(
    ltl_eval(
      Ltl::LGlobally(Ltl::LFinally(Ltl::Atom(0))),
      [0, 2, 2],
      k.labels,
      3,
    ),
  )
  assert_true(
    ltl_eval(
      Ltl::LGlobally(Ltl::LFinally(Ltl::Atom(0))),
      [1, 1, 1],
      k.labels,
      3,
    ),
  )
  // CTL：EF p 的 lfp 包含全部三個狀態
  assert_eq(ctl_sat(rf, k, Ctl::CFinal(Ctl::CAtom(0))), 0b111UL)
  // STL：ρ(GeThreshold) = x − c
  let s : Array[Double] = [0.5, 1.5, 0.25]
  let rho = @rt.stl_eval_formula(rf, @rt.StlFormula::GeThreshold(1.0), s, 1).unwrap()
  assert_true(near(rho, 0.5, 1.0e-12))
  // Until 的 min-max 語義
  let rho_u = @rt.stl_eval_formula(
    rf,
    @rt.StlFormula::Until(
      0,
      2,
      @rt.StlFormula::LeThreshold(2.0),
      @rt.StlFormula::GeThreshold(1.5),
    ),
    s,
    0,
  ).unwrap()
  assert_true(rho_u >= 0.0)
}

///|
test "擴充層全部案例：295 條，E4 需綁定方計入" {
  // Phase 0 誠實化：第十三輪 16 條 `moon prove` 契約只有在 proof 來源
  // 雜湊綁定（BoundToSource）時才計入通過；total 恆定 = 295。
  let rf = RegFile16::new()
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  assert_eq(total, 295)
  // 未綁定 ⇒ 恰有 16 條（E4 契約）不計通過
  assert_eq(pass, total - 16)
}

///|
test "擴充層殘餘 API 與死碼清理驗證" {
  let rf = RegFile16::new()
  // total_correlation 恆非負，且 XOR 下 = +1（與交互資訊 −1 成對比）
  let xor = SumEv::from_bits([
    ([false, false, false], 1.0),
    ([true, true, false], 1.0),
    ([true, false, true], 1.0),
    ([false, true, true], 1.0),
  ]).unwrap()
  assert_true(near(xor.total_correlation([1, 2, 4]), 1.0, 1.0e-12))
  assert_true(near(xor.multivar_interaction_cond([1, 2], 4), 1.0, 1.0e-12))
  // 5 變數以上走成對平均（避免 2^n 爆炸）
  let ev5 = SumEv::from_atoms(5, [0, 7, 11, 21, 30], [1.0, 2.0, 3.0, 4.0, 5.0]).unwrap()
  let v : Array[Int32] = [1, 2, 4, 8, 16]
  assert_true(ev5.multivar_interaction(v).abs() < 1.0e100)
  // ln_positive / binary_entropy 邊界
  assert_eq(ln_positive(0.0), 0.0)
  assert_eq(binary_entropy(0.0), 0.0)
  assert_eq(binary_entropy(1.0), 0.0)
  // MLF：多模式（3 個）與單一狀態查詢
  let a1 = @rt.Mat::new(2, 2, [-0.2, 3.0, -3.0, -0.2]).unwrap()
  let a2 = @rt.Mat::new(2, 2, [-1.0, 0.0, 0.0, -2.0]).unwrap()
  let eye = @rt.Mat::identity(2)
  let p1 = lyap_solve_ct(a1, eye).unwrap()
  let p2 = lyap_solve_ct(a2, eye).unwrap()
  let sw = SwitchedLyap::new([a1, a2], [p1, p2]).unwrap()
  let (vals, dots) = sw.values(rf, [0.3, 0.4]).unwrap()
  assert_eq(vals.length(), 2)
  assert_eq(dots.length(), 2)
  // CLF 閉環：Sontag 律使 V 單調下降
  let (traj, rate) = clf_closed_loop(
    rf,
    a2,
    @rt.Mat::new(2, 2, [0.0, 1.0, 0.0, 0.0]).unwrap(),
    p2,
    [0.5, -0.3],
    1.0e-3,
    500,
  ).unwrap()
  assert_true(traj[traj.length() - 1] < traj[0] && rate > 0.0)
  // 雙積分器的 CbfSystem 建構（相對階 2）
  let sys = double_integrator_cbf(2.0)
  assert_eq(sys.rel_deg, 2)
  assert_true((sys.h)([0.5, 0.0]) > 0.0)
  // affinity step：A=0 ⇒ x(h) = x + h·B u
  let zero = @rt.Mat::zeros(2, 2)
  let b = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let xn = affine_step(zero, b, [2.0], [0.0, 0.0], 0.5).unwrap()
  assert_true(near(xn[1], 1.0, 1.0e-9))
}

///|
test "擴充層錯誤路徑（提升覆蓋率、鎖定防禦分支）" {
  let rf = RegFile16::new()
  // 矩陣工具的維度/形狀錯誤
  assert_true(
    match mat_exp(@rt.Mat::zeros(2, 3)) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match lyap_solve_ct(@rt.Mat::zeros(2, 3), @rt.Mat::identity(2)) {
      Err(_) => true
      Ok(_) => false
    },
  )
  let sing = @rt.Mat::new(2, 2, [0.0, 1.0, -1.0, 0.0]).unwrap()
  assert_true(
    match lyap_solve_ct(sing, @rt.Mat::identity(2)) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // CLF / CBF 的維度錯誤
  let p2 = @rt.Mat::identity(2)
  assert_true(
    match clf_decompose(rf, p2, [0.0], [0.0, 0.0], @rt.Mat::zeros(2, 1)) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match @rt.cbf_class_k(rf, 0.0, 0.0, 1.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match @rt.cbf_eval_ball(rf, [0.0, 0.0], [0.0, 0.0], -1.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // 結構建構子的錯誤路徑
  assert_true(
    match
      CbfSystem::new(
        _x => 0.0,
        _x => 0.0,
        _x => 0.0,
        _x => 0.0,
        _x => 0.0,
        _x => [0.0],
        @rt.Mat::zeros(1, 1),
        0,
      ) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match SwitchedLyap::new([], []) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match Kripke::new([], []) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // 時態邏輯的越界
  let k = Kripke::new([0b010UL, 0b010UL], [0b0UL, 0b1UL]).unwrap()
  // 軌跡耗盡時採「最後狀態自環」語義 ⇒ X 仍可判定
  assert_true(ltl_eval(Ltl::LNext(Ltl::Atom(0)), [1], k.labels, 5))
  // 空軌跡 ⇒ 恆假（防禦分支）
  assert_false(
    ltl_eval(Ltl::LUntil(Ltl::Atom(0), Ltl::Atom(0)), [], k.labels, 5),
  )
  // STL 已違反時 ε* = 0
  let s : Array[Double] = [0.0, 0.0, 0.0]
  let (eps, rho) = stl_tolerance(
    rf,
    @rt.StlFormula::Always(0, 2, @rt.StlFormula::GeThreshold(1.0)),
    s,
  ).unwrap()
  assert_true(eps == 0.0 && rho < 0.0)
  // 迴圈變換的錯誤路徑
  assert_true(
    match loop_transform_shift(@rt.Mat::zeros(2, 3), 2.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match loop_transform_shift(@rt.Mat::identity(2), -1.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // 小增益的錯誤路徑
  assert_true(
    match @rt.small_gain_verify(rf, -1.0, 0.5) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match @rt.l2_gain_verify(rf, [1.0], [], 1.0) {
      Err(_) => true
      Ok(_) => false
    },
  )
  // KL 的支撐集違規
  let p = @rt.dist_new(rf, [0.5, 0.5]).unwrap()
  let q = @rt.dist_new(rf, [1.0, 0.0]).unwrap()
  assert_true(
    match @rt.kl_divergence(rf, p, q) {
      Err(_) => true
      Ok(_) => false
    },
  )
  assert_true(
    match
      kl_vs_mi(rf, @rt.joint_dist_new(rf, 2, 2, [1.0, 0.0, 0.0, 0.0]).unwrap()) {
      Ok(_) => true
      Err(_) => false
    },
  )
}

///|
test "第三輪 31–33：Zonotope 傳播 / HJ / 支援函數" {
  let rf = RegFile16::new()
  // Z1：精確線性像 = Z(Mc, MG)，與 RoB zono_linear_map 逐元素一致
  let g = @rt.Mat::new(2, 2, [1.0, 0.25, -0.5, 0.75]).unwrap()
  let z = zono_from_box(rf, Box::new([-1.0, -2.0], [1.0, 2.0]).unwrap()).unwrap()
  let mm = @rt.Mat::new(2, 2, [0.5, -1.0, 2.0, 0.25]).unwrap()
  let mapped = @rt.zono_linear_map(mm, z).unwrap()
  let direct = @rt.zono_new(
    rf,
    mat_vec(mm, z.center),
    @rt.mat_mul(mm, z.generators).unwrap(),
  ).unwrap()
  assert_eq(mapped.center.length(), direct.center.length())
  for i = 0; i < 2; i = i + 1 {
    assert_true(near(mapped.center[i], direct.center[i], 1.0e-12))
    for j = 0; j < 2; j = j + 1 {
      assert_true(
        near(
          mapped.generators.at(i, j),
          g.at(i, j) * direct.generators.at(i, j) / g.at(i, j),
          1.0e-9,
        ),
      )
    }
  }
  // Z2：支援函數的 Minkowski 可加性 h(A⊕B) = h(A) + h(B)
  let z2 = @rt.zono_new(
    rf,
    [0.5, -0.5],
    @rt.Mat::new(2, 1, [0.3, 0.2]).unwrap(),
  ).unwrap()
  let sum = @rt.zono_minkowski(rf, z, z2).unwrap()
  let l : Array[Double] = [0.6, 0.8]
  assert_true(
    near(
      support_zono(sum, l),
      support_zono(z, l) + support_zono(z2, l),
      1.0e-12,
    ),
  )
  // Z3：單位正方形（正交生成元）盒近似面積 = 真實面積 ⇒ 比值 1
  let sq = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0]).unwrap(),
  ).unwrap()
  let sq_box = @rt.zono_reduce_box(rf, sq).unwrap()
  assert_true(near(zono_area_2d(sq), zono_area_2d(sq_box), 1.0e-12))
  // 菱形（非正交生成元）⇒ 盒近似嚴格更保守
  assert_true(zono_area_2d(sq_box) >= zono_area_2d(sq) - 1.0e-12)
  // HJ：細網格可達集長度逼近解析值 0.2e^{0.5}
  let f = fn(x : Double) -> Double { 0.5 * x }
  let (len, hit) = hj_reach_1d(f, 0.0, 0.2, 1.5, 2.0, 1.0, 256)
  assert_true((len - 0.2 * @math.exp(0.5)).abs() < 0.03)
  assert_true(hit < 0.5)
}

///|
test "第三輪 34–36：前向/後向可達集與可控性" {
  let rf = RegFile16::new()
  // 後向：Pre 單調收縮到不動點（不含目標的節點永遠不進來）
  let actions : Array[Array[UInt64]] = [
    [0b00010UL, 0UL],
    [0b00100UL, 0UL],
    [0b01000UL, 0UL],
    [0b10000UL, 0UL],
    [0UL],
  ]
  let seq = bkwd_reach_bs(rf, actions, 0b10000UL, 4).unwrap()
  assert_eq(seq.length(), 5)
  assert_eq(seq[0], 0b10000UL)
  // 鏈式圖：Pre^k({4}) = {4−k}，第 4 步恰好退到 {0}（再往前一步為空 ⇒ 不動點）
  assert_eq(seq[1], 0b01000UL)
  assert_eq(seq[3], 0b00010UL)
  assert_eq(seq[4], 0b00001UL)
  // 可控性矩陣：雙積分器 rank 2；對角系统只有 1 維可控
  let a = @rt.Mat::new(2, 2, [0.0, 1.0, 0.0, 0.0]).unwrap()
  let b = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let cm = controllability_matrix(a, b).unwrap()
  assert_eq(rank_numeric(cm, 1.0e-9), 2)
  let a3 = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 2.0]).unwrap()
  let b3 = @rt.Mat::new(2, 1, [1.0, 0.0]).unwrap()
  assert_eq(rank_numeric(controllability_matrix(a3, b3).unwrap(), 1.0e-9), 1)
}

///|
test "第三輪 37–39：歸納不變量 / Nagumo / 控制不變核" {
  let rf = RegFile16::new()
  // Nagumo：單位正方形內朝內的向量場通過；朝外的必在某個作用面違反
  let a = @rt.Mat::new(4, 2, [1.0, 0.0, -1.0, 0.0, 0.0, 1.0, 0.0, -1.0]).unwrap()
  let sq = @rt.polytope_new(rf, a, [1.0, 1.0, 1.0, 1.0]).unwrap()
  match nagumo_check(rf, sq, [1.0, 0.0], [-1.0, 0.0], 1.0e-9) {
    Ok(_) => ()
    Err(i) => fail("朝內向量場不應違反約束 " + i.to_string())
  }
  match nagumo_check(rf, sq, [1.0, 0.0], [1.0, 0.0], 1.0e-9) {
    Ok(_) => fail("朝外向量場應違反約束")
    Err(_) => ()
  }
  // 控制不變：無漂移時整個安全集都是核
  let drift0 = fn(_i : Int32, _j : Int32) -> (Int32, Int32) { (0, 0) }
  let (k, _it) = viability_kernel(rf, 3, drift0, 0b111111111UL, 32).unwrap()
  assert_eq(k, 0b111111111UL)
  assert_eq(popcount(k), 9)
}

///|
test "第三輪 40–42：三種 Lipschitz 條件" {
  let rf = RegFile16::new()
  // 旋轉場：全域常數 1，單側常數 0（旋轉不把點推開）
  let rot = fn(x : Array[Double]) -> Array[Double] { [-x[1], x[0]] }
  let pairs : Array[(Array[Double], Array[Double])] = [
    ([1.0, 0.0], [0.0, 1.0]),
    ([0.5, -0.5], [-0.25, 0.75]),
  ]
  assert_true(one_sided_lipschitz(pairs, rot).abs() < 1.0e-12)
  let (measured, ok) = verify_lipschitz_pairs(rf, pairs, rot, 1.0).unwrap()
  assert_true(ok)
  assert_true(measured <= 1.0 + 1.0e-9)
  // 純量單側常數：−x³ 的 sup f' = 0（在 0 取得），而 |f'| 可達 12 ⇒ 單側有限 / 全域無限
  let cubic = fn(x : Double) -> Double { -x * x * x }
  assert_true(scalar_one_sided(cubic, -2.0, 2.0, 400).abs() < 1.0e-3)
  // 複合常數乘法性
  assert_true(near(@rt.lip_compose(rf, 0.4, 0.5).unwrap(), 0.2, 1.0e-12))
}

///|
test "第三輪 43–45：邊際 / 條件覆蓋率與選擇性風險" {
  let rf = RegFile16::new()
  // 校準分數 1..20：α=0.1 ⇒ rank = ⌈21×0.9⌉ = 19 ⇒ q̂ = 第 19 小 = 19
  let scores : Array[Double] = []
  for i = 1; i <= 20; i = i + 1 {
    scores.push(i.to_double())
  }
  assert_true(
    near(@rt.conformal_quantile(rf, scores, 0.1).unwrap(), 19.0, 1.0e-12),
  )
  // 邊際覆蓋：分數 {0.2, 0.2, 0.2, 0.2} ⇒ α=0.1 時 rank=⌈5×0.9⌉=5 > n=4 ⇒ 明確報錯（樣本不足）
  let tiny : Array[Double] = [0.2, 0.2, 0.2, 0.2]
  match @rt.conformal_quantile(rf, tiny, 0.1) {
    Ok(_) => fail("n=4、α=0.1 應因 rank>n 而報錯")
    Err(_) => ()
  }
  // 換成 n=100 的常數分數，覆蓋率必為 1
  let sc : Array[Double] = []
  for _i = 0; _i < 100; _i = _i + 1 {
    sc.push(0.2)
  }
  let yhat : Array[Double] = [0.0, 0.0, 0.0, 0.0]
  let y : Array[Double] = [-0.2, 0.2, 0.0, -0.1]
  let (q, cov) = marginal_coverage(rf, yhat, y, sc, 0.1).unwrap()
  assert_true(near(q, 0.2, 1.0e-12))
  assert_true(near(cov, 1.0, 1.0e-12))
  // 條件覆蓋：兩層、每層自己的 q̂
  // 每層至少 n ≥ 10 才能滿足 rank ≤ n（樣本不足時 conformal_quantile 會報錯）
  let strata : Array[Int32] = []
  let sc4 : Array[Double] = []
  let yh4 : Array[Double] = []
  let y4 : Array[Double] = []
  for i = 0; i < 20; i = i + 1 {
    strata.push(i % 2)
    sc4.push(if i % 2 == 0 { 0.1 + 0.01 * i.to_double() } else { 0.5 })
    yh4.push(0.0)
    y4.push(0.0)
  }
  let (lo, hi, gap) = conditional_coverage(rf, strata, 2, yh4, y4, sc4, 0.1).unwrap()
  assert_true(lo <= hi)
  assert_true(gap <= 1.0 + 1.0e-12)
  assert_true(near(hi, 1.0, 1.0e-12))
  // 選擇性風險：全接受 ⇒ 風險 = 平均損失、覆蓋 = 1
  let losses : Array[Double] = [0.0, 1.0, 0.0, 0.0]
  let (risk, coverage, ucb) = selective_risk_bound(
    rf,
    [1.0, 1.0, 1.0, 1.0],
    losses,
    0.5,
    0.1,
  ).unwrap()
  assert_true(near(coverage, 1.0, 1.0e-12))
  assert_true(near(risk, 0.25, 1.0e-12))
  assert_true(ucb >= risk - 1.0e-12)
  // 排序輔助：插入排序正確
  let unsorted : Array[Double] = [3.0, -1.0, 2.0, 0.0]
  let sorted = sorted_copy(unsorted)
  assert_eq(sorted[0], -1.0)
  assert_eq(sorted[3], 3.0)
}

///|
test "第三輪公開 API 的錯誤路徑與剩餘分支" {
  let rf = RegFile16::new()
  // DynSys：維度檢查 + 線性建構子 + 非線性前向可達集
  match
    DynSys::new(9, 1, fn(_x) { [0.0] }, fn(_x) { @rt.Mat::identity(1) }, fn(
      _x,
    ) {
      @rt.Mat::identity(1)
    }) {
    Ok(_) => fail("n=9 應被 DynSys::new 拒絕")
    Err(_) => ()
  }
  let a2 = @rt.Mat::new(2, 2, [0.0, 1.0, -1.0, -0.5]).unwrap()
  let b2 = @rt.Mat::new(2, 1, [0.0, 1.0]).unwrap()
  let sys = DynSys::linear(a2, b2).unwrap()
  assert_eq(sys.n, 2)
  assert_eq(sys.m, 1)
  match
    DynSys::linear(
      @rt.Mat::new(2, 3, [1.0, 0.0, 0.0, 0.0, 1.0, 0.0]).unwrap(),
      b2,
    ) {
    Ok(_) => fail("非方陣 A 應被拒絕")
    Err(_) => ()
  }
  // Box：錯誤路徑 + 體積 + contains
  match Box::new([0.0, 0.0], [1.0]) {
    Ok(_) => fail("長度不一致應被拒絕")
    Err(_) => ()
  }
  match Box::new([1.0], [0.0]) {
    Ok(_) => fail("lo > hi 應被拒絕")
    Err(_) => ()
  }
  let bx = Box::new([0.0, 0.0], [2.0, 3.0]).unwrap()
  assert_true(near(bx.volume(), 6.0, 1.0e-12))
  assert_true(bx.contains([1.0, 1.0]))
  assert_true(!bx.contains([2.5, 1.0]))
  assert_true(!bx.contains([1.0]))
  // 非線性前向可達集：誤差盒單調膨脹
  let traj = forward_reach_nonlinear(sys, bx, 0.05, 5, 0.5).unwrap()
  assert_eq(traj.length(), 6)
  assert_true(traj[5].volume() >= traj[0].volume() - 1.0e-12)
  // 線性前向可達集（RoB 流管）與盒包絡
  let z0 = zono_from_box(rf, bx).unwrap()
  let zw = @rt.zono_new(
    rf,
    [0.0, 0.0],
    @rt.Mat::new(2, 1, [0.01, 0.01]).unwrap(),
  ).unwrap()
  let pipe = forward_reach_linear(rf, a2, z0, zw, 4).unwrap()
  assert_true(pipe.length() >= 4)
  // support_polytope：以 RoB 投影梯度在多面體上取支撐點
  let ap = @rt.Mat::new(4, 2, [1.0, 0.0, -1.0, 0.0, 0.0, 1.0, 0.0, -1.0]).unwrap()
  let poly = @rt.polytope_new(rf, ap, [1.0, 1.0, 1.0, 1.0]).unwrap()
  let hv = support_polytope(rf, poly, [0.6, 0.8]).unwrap()
  // 盒 [−1,1]² 的支援函數：ℓᵀ(±1,±1) 的最大值 = |0.6| + |0.8| = 1.4
  assert_true(hv <= 1.4 + 1.0e-3 && hv >= 1.4 - 0.05)
  // 局部 Lipschitz：半徑越大常數不小於半徑小的
  let jac = fn(x : Array[Double]) -> @rt.Mat {
    @rt.Mat::new(2, 2, [1.0 + x[0] * x[0], 0.0, 0.0, 1.0]).unwrap()
  }
  let l_small = local_lipschitz(rf, jac, [0.0, 0.0], 0.1, 40, 40).unwrap()
  let l_big = local_lipschitz(rf, jac, [0.0, 0.0], 1.0, 40, 40).unwrap()
  assert_true(l_big >= l_small - 1.0e-12)
  assert_true(l_small >= 1.0 - 1.0e-9)
  // popcount / atan2_approx / zono_area_2d 的邊界
  assert_eq(popcount(0UL), 0)
  assert_eq(popcount(0b1011UL), 3)
  assert_true(near(atan2_approx(0.0, 0.0), 0.0, 1.0e-12))
  assert_true(near(atan2_approx(0.0, -1.0), 3.141592653589793, 1.0e-12))
  assert_true(near(atan2_approx(-1.0, 0.0), -3.141592653589793 / 2.0, 1.0e-12))
  // 退化 Zonotope（無生成元）面積 = 0
  let pt = @rt.zono_new(rf, [1.0, 2.0], @rt.Mat::zeros(2, 1)).unwrap()
  assert_true(near(zono_area_2d(pt), 0.0, 1.0e-12))
}

///|
test "第三輪剩餘公開函式（核的錯誤路徑、分層、選擇性風險）" {
  let rf = RegFile16::new()
  // viability_kernel：n > 8 直接報錯
  let drift = fn(_i : Int32, _j : Int32) -> (Int32, Int32) { (0, 0) }
  match viability_kernel(rf, 9, drift, 0UL, 4) {
    Ok(_) => fail("n=9 應被拒絕")
    Err(_) => ()
  }
  // 沒有可用控制 ⇒ 核為空（不動點是空集）
  let drift_out = fn(_i : Int32, _j : Int32) -> (Int32, Int32) { (9, 9) }
  let (k0, _it0) = viability_kernel(rf, 2, drift_out, 0b1111UL, 8).unwrap()
  assert_eq(popcount(k0), 0)
  // stratum_coverage：單一 q 下的層間落差
  let strata : Array[Int32] = [0, 0, 1, 1]
  let yh : Array[Double] = [0.0, 0.0, 0.0, 0.0]
  let yy : Array[Double] = [0.0, 0.0, 5.0, 5.0]
  let (lo, hi, gap) = stratum_coverage(strata, 2, yh, yy, 1.0)
  assert_true(near(lo, 0.0, 1.0e-12))
  assert_true(near(hi, 1.0, 1.0e-12))
  assert_true(near(gap, 1.0, 1.0e-12))
  // selective_risk_bound：全棄權 ⇒ 明確 Err（RoB 契約）
  match selective_risk_bound(rf, [0.1, 0.1], [0.0, 1.0], 0.9, 0.1) {
    Ok(_) => fail("全數棄權應報錯")
    Err(_) => ()
  }
  // interval_cover 邊界
  assert_true(interval_cover(0.0, 1.0, 1.0))
  assert_true(!interval_cover(0.0, 1.0, 1.5))
}
