///|
/// 第八輪案例（不是一般定理的形式化證明）。
pub fn round8_examples(rf : RegFile16) -> Array[(String, Cert)] {
  let out : Array[(String, Cert)] = []
  let g = disturbed_graph8([[6UL, 2UL], [8UL], [4UL], [8UL]]).unwrap()
  let post = disturbed_post8(g, 1UL).unwrap()
  let trace = disturbed_forward8(g, 1UL, 2).unwrap()
  let rb = robust_eventual8(rf, g, 8UL, 2).unwrap()
  out.push(
    (
      "REACH85",
      {
        holds: post == 6UL && trace[2] == 12UL,
        slack: 0.0,
        note: "可能前向映像含受擾動分支：{1,2}，兩步 {2,3}。",
        witness: [post.to_double(), trace[2].to_double()],
      },
    ),
  )
  out.push(
    (
      "MUST86",
      {
        holds: rb[0] == 8UL &&
        rb[1] == 10UL &&
        rb[2] == 11UL &&
        robust_policy8(rf, g, 8UL, 2).unwrap()[0] == 1,
        slack: 0.0,
        note: "∃控制∀擾動的至多兩步必達集為 {0,1,3}；狀態2無法保證。",
        witness: [rb[2].to_double()],
      },
    ),
  )
  out.push(
    (
      "POST87",
      {
        holds: trace[0] == 1UL &&
        trace[1] == post &&
        trace[2] == disturbed_post8(g, post).unwrap(),
        slack: 0.0,
        note: "二步映像等於一步映像的再映像。",
        witness: [trace[1].to_double(), trace[2].to_double()],
      },
    ),
  )
  let ki = disturbed_graph8([[2UL], [2UL], [8UL], [8UL]]).unwrap()
  let k1 = kinduction8(rf, ki, 1UL, 7UL, 1).unwrap()
  let k2 = kinduction8(rf, ki, 1UL, 7UL, 2).unwrap()
  out.push(
    (
      "KIND88",
      {
        holds: !k1 && k2,
        slack: 0.0,
        note: "不可達狀態造成一歸納失敗，二歸納成功。",
        witness: [],
      },
    ),
  )
  let x = MPoly::variable(1, 0)
  let zero = MPoly::constant(1, 0.0)
  let alg = invariant_algebra8(x, [x.mul(x)], [x]).unwrap()
  let semi = psatz_verify({
    target: x.mul(x).mul(x),
    squares: [zero],
    constraints: [x],
    constraint_sos: [x],
    equalities: [],
    eq_multipliers: [],
  })
  out.push(
    (
      "ALG89",
      {
        holds: alg && semi,
        slack: 0.0,
        note: "L_f x=x² 是 SOS；x³=x·x² 在 x≥0 上有代數憑證。",
        witness: [],
      },
    ),
  )
  out.push(
    (
      "DATA90",
      {
        holds: sorted_length_invariant8([1, 2, 2], 3) &&
        !sorted_length_invariant8([2, 1], 2) &&
        !sorted_length_invariant8([1], 2) &&
        sorted_length_invariant8(sorted_insert8([1, 2, 2], 0).unwrap(), 4),
        slack: 0.0,
        note: "排序與長度不變量及反例。",
        witness: [],
      },
    ),
  )
  let comp = lipschitz_compose8(2.0, 3.0).unwrap()
  out.push(
    (
      "LIP91",
      {
        holds: near(comp, 6.0, 1.0e-12),
        slack: 0.0,
        note: "L(g∘f)≤L(g)L(f)=6；局部使用需確認值域包含。",
        witness: [comp],
      },
    ),
  )
  let h = holder_samples8([0.0, 0.25, 1.0], [0.0, 0.5, 1.0], 0.5, 1.0, 1.0e-12).unwrap()
  let not_lip = !holder_samples8([0.0, 0.0001], [0.0, 0.01], 1.0, 10.0, 0.0).unwrap()
  out.push(
    (
      "HOLD92",
      {
        holds: h && not_lip,
        slack: 0.0,
        note: "√x 的 1/2-Hölder 樣本成立；L=10 的 Lipschitz 樣本反例。",
        witness: [],
      },
    ),
  )
  let (risk, cov) = selective_eval8(rf, [0.2, 0.6, 0.9], [1.0, 1.0, 0.0], 0.8).unwrap()
  out.push(
    (
      "SEL93",
      {
        holds: near(risk, 0.0, 1.0e-12) && near(cov, 1.0 / 3.0, 1.0e-12),
        slack: 0.0,
        note: "一個接受，選擇風險0、覆蓋率1/3；全棄權風險未定義。",
        witness: [risk, cov],
      },
    ),
  )
  let st = online_radius_new8(0.2, 0.2, 0.1).unwrap()
  let mut first = 0.0
  for i = 0; i < 100; i = i + 1 {
    let score = if i < 50 { 0.1 } else { 1.0 }
    let (rad, _) = online_radius_observe8(st, score).unwrap()
    if i == 0 {
      first = rad
    }
  }
  let err = online_telescope_error8(st)
  let q_roll = rolling_conformal8(rf, [0.1, 0.2, 0.3, 0.4], 4, 0.25).unwrap()
  out.push(
    (
      "ONLINE94",
      {
        holds: near(first, 0.2, 1.0e-12) &&
        err < 1.0e-10 &&
        near(q_roll, 0.4, 1.0e-12),
        slack: 0.0,
        note: "突變序列逐步先預測後更新；望遠鏡恆等式殘差與歷史滾動分位數。",
        witness: [err, st.misses.to_double(), st.q, q_roll],
      },
    ),
  )
  let (tau, cost, coverage) = selective_optimal_threshold8(
    [0.1, 0.5, 0.9],
    [1.0, 1.0, 0.0],
    0.25,
  ).unwrap()
  out.push(
    (
      "THRESH95",
      {
        holds: near(tau, 0.9, 1.0e-12) &&
        near(cost, 1.0 / 6.0, 1.0e-12) &&
        near(coverage, 1.0 / 3.0, 1.0e-12),
        slack: 0.0,
        note: "經驗拒答成本 0.25 下，閾值 0.9 選擇 1/3。",
        witness: [tau, cost, coverage],
      },
    ),
  )
  let (d, i, total) = linear_mediation8(2.0, 3.0, 1.0, 0.0, 1.0).unwrap()
  out.push(
    (
      "PATH96",
      {
        holds: near(d, 1.0, 1.0e-12) &&
        near(i, 6.0, 1.0e-12) &&
        near(total, 7.0, 1.0e-12),
        slack: 0.0,
        note: "線性 SCM 直接效果 1 + 間接效果 6 = 總效果 7。",
        witness: [d, i, total],
      },
    ),
  )
  let (config, metric, scalar, strict) = measurement_invariance8(
    true,
    [1.0, 0.7],
    [1.0, 0.7],
    [0.0, 0.0],
    [0.0, 0.1],
    [0.2, 0.2],
    [0.2, 0.2],
    1.0e-9,
  ).unwrap()
  out.push(
    (
      "MEAS97",
      {
        holds: config && metric && !scalar && !strict,
        slack: 0.0,
        note: "配置與負載相同，但截距不同，標量及嚴格恆等性失敗。",
        witness: [],
      },
    ),
  )
  let (md, mi, mt) = mixture_mediation8(
    [0.25, 0.75],
    [1.0, 2.0],
    [2.0, 1.0],
    [0.0, 1.0],
    1.0,
  ).unwrap()
  out.push(
    (
      "MIX98",
      {
        holds: near(md, 0.75, 1.0e-12) &&
        near(mi, 2.0, 1.0e-12) &&
        near(mt, 2.75, 1.0e-12),
        slack: 0.0,
        note: "類別固定且權重已知時，平均總效果為 2.75。",
        witness: [md, mi, mt],
      },
    ),
  )
  let c = certify_bounded8(0.4, 1.0).unwrap()
  let erased = erase_certificate8(c).unwrap()
  out.push(
    (
      "ERASE99",
      {
        holds: near(erased, 0.4, 1.0e-12),
        slack: 0.0,
        note: "證書重驗後提取原始值；此例沒有零開銷保證。",
        witness: [erased],
      },
    ),
  )
  let forged : BoundedValueCert8 = { value: 2.0, limit: 1.0, }
  out.push(
    (
      "SPEC100",
      {
        holds: bounded_spec8(1.0, 0.4) && extract_bounded8(forged) is Err(_),
        slack: 0.0,
        note: "可執行規格接受有效值並拒絕偽造證書。",
        witness: [],
      },
    ),
  )
  out.push(
    (
      "PARAM101",
      {
        holds: bounded_spec8(2.0, 1.5) && !bounded_spec8(1.0, 1.5),
        slack: 0.0,
        note: "同值 1.5 對參數 2 有效、對參數 1 無效。",
        witness: [],
      },
    ),
  )
  let upper = smooth_descent_upper8(0.5, [1.0], [1.0], [0.0], 1.0).unwrap()
  out.push(
    (
      "SMOOTH102",
      {
        holds: near(upper, 0.0, 1.0e-12),
        slack: 0.0,
        note: "f(x)=x²/2 且 L=1 時下降引理在 x=1,y=0 取等。",
        witness: [upper],
      },
    ),
  )
  out
}
