///|
/// 第十七輪白箱測試：名詞 152–154。
///
/// 與其他各輪相同，這裡**不只看 `Cert.holds`**：參數量、佔用分解、層數、
/// 誤差階數都直接斷言，避免「憑證自己說自己對」。

///|
fn round17_failure(certs : Array[Cert]) -> String {
  let mut i = 0
  for cert in certs {
    if !cert.holds {
      return "子證書 #" + i.to_string() + "：" + cert.note
    }
    i = i + 1
  }
  ""
}

///|
test "第十七輪 152：連續深度的四個憑證" {
  let issue = round17_failure([
    ct17_lift_cert17(),
    ct17_layer_exact_cert17(),
    ct17_semigroup_cert17(),
    ct17_contraction_cert17(),
  ])
  if issue != "" {
    fail("名詞 152 失敗: " + issue)
  }
}

///|
test "第十七輪 153：CFL 與佔用分解" {
  let issue = round17_failure([ct17_cfl_cert17(), ct17_occupancy_cert17()])
  if issue != "" {
    fail("名詞 153 失敗: " + issue)
  }
}

///|
test "第十七輪 154：吸引域與 E4 綁定" {
  let issue = round17_failure([
    ct17_basin_cert17(),
    ct17_bind_cert17(BoundToSource),
    ct17_bind_cert17(UnverifiedCache),
  ])
  if issue != "" {
    fail("名詞 154 失敗: " + issue)
  }
}

///|
test "第十七輪：案例數 8 且全部成立（UnverifiedCache 下亦然）" {
  let items = round17_examples(RegFile16::new(), UnverifiedCache)
  assert_eq(round17_example_count(), 8)
  assert_eq(items.length(), 8)
  for item in items {
    assert_true(item.1.holds)
  }
}

///|
test "第十七輪：Qwen3.5-0.8B 參數分解逐位等於官方總數" {
  // 單層：GDN 21,555,360、全注意力 18,352,640（對齊 safetensors 張量形狀）。
  let gdn = ct17_layer_params(ct17_layer(0, 1024, 16 * 128 * 128, 3584))
  let attn = ct17_layer_params(ct17_layer(1, 1024, 0, 3584))
  assert_eq(gdn, 21555360L)
  assert_eq(attn, 18352640L)
  // 24 層 = 18 GDN + 6 全注意力；文字塔（含綁定嵌入與 MTP）772,845,888。
  let layers = ct17_qwen_layers()
  assert_eq(layers.length(), 24)
  let mut full = 0
  for l in layers {
    if l.kind == 1 {
      full = full + 1
    }
  }
  assert_eq(full, 6)
  assert_eq(ct17_text_params17(), 772845888L)
  assert_eq(ct17_vision_params17(), 100592896L)
  assert_eq(ct17_text_params17() + ct17_vision_params17(), 873438784L)
}

///|
test "第十七輪：佔用表 Σmass = 1 且為 27 個分量" {
  let stages = ct17_stage_table17()
  assert_eq(stages.length(), 27)
  let s = ct17_stage_mass_sum17()
  assert_true((s - 1.0).abs() <= 1.0e-12)
  // 嵌入是最大單一佔用（29.1%），視覺塔次之（11.5%）。
  assert_true(stages[0].mass > 0.29 && stages[0].mass < 0.30)
  let vis = stages[stages.length() - 1]
  assert_true(vis.mass > 0.115 && vis.mass < 0.116)
  assert_true(vis.name.contains("vision"))
}

///|
test "第十七輪：層 = Euler(h=1) ⇒ 誤差約與層數成反比" {
  let n = ct17_net(8, 12, 0.3, 0).unwrap()
  let x0 = ct17_x0(12, 17UL)
  let refsol = ct17_integrate(n, x0, 512)
  let d1 = ct17_dist(ct17_integrate_from(n, x0, 0.0, 8.0, 8), refsol)
  let d2 = ct17_dist(ct17_integrate_from(n, x0, 0.0, 8.0, 16), refsol)
  let d4 = ct17_dist(ct17_integrate_from(n, x0, 0.0, 8.0, 32), refsol)
  assert_true(d1 > d2 && d2 > d4)
  assert_true(d1 / d2 > 1.8 && d1 / d2 < 2.2)
  assert_true(d2 / d4 > 1.8 && d2 / d4 < 2.2)
}

///|
test "第十七輪：κ=0 時整數點與層逐位相等（負向：κ>0 必然不同）" {
  let n = ct17_net(4, 8, 0.5, 0).unwrap()
  let x = ct17_x0(8, 152UL)
  for k = 0; k < 4; k = k + 1 {
    let a = ct17_field(n, x, k.to_double())
    let b = ct17_layer_drift(n, k, x)
    assert_eq(ct17_dist(a, b), 0.0)
  }
  let wide = ct17_net(4, 8, 0.5, 2).unwrap()
  let c = ct17_field(wide, x, 1.0)
  let d = ct17_layer_drift(wide, 1, x)
  assert_true(ct17_dist(c, d) > 0.0)
}

///|
test "第十七輪：契約拒絕非法參數（負向）" {
  assert_true(
    match ct17_net(0, 8, 0.3, 0) {
      Err(_) => true
      Ok(_) => false
    },
  ) // 深度 0
  assert_true(
    match ct17_net(4, 0, 0.3, 0) {
      Err(_) => true
      Ok(_) => false
    },
  ) // 寬度 0
  assert_true(
    match ct17_net(4, 8, 0.0, 0) {
      Err(_) => true
      Ok(_) => false
    },
  ) // γ = 0
  assert_true(
    match ct17_net(4, 8, 1.5, 0) {
      Err(_) => true
      Ok(_) => false
    },
  ) // γ > 1
  assert_true(
    match ct17_net(4, 8, 0.3, 4) {
      Err(_) => true
      Ok(_) => false
    },
  ) // κ = depth
  assert_true(
    match ct17_net(4, 8, 0.3, -1) {
      Err(_) => true
      Ok(_) => false
    },
  ) // κ < 0
  assert_true(
    match ct17_net(4, 8, 0.3, 0) {
      Ok(_) => true
      Err(_) => false
    },
  )
}

///|
test "第十七輪：不動點殘差為 0，偏離則非 0（負向）" {
  let n = ct17_net(4, 16, 0.08, 0).unwrap()
  assert_eq(ct17_fixed_residual(n, Array::make(16, 0.0)), 0.0)
  let x = Array::make(16, 0.0)
  x[3] = 0.5
  assert_true(ct17_fixed_residual(n, x) > 0.0)
}

///|
test "第十七輪：套件統計納入 round17（274 → 282 → 289 → 295）" {
  let rf = RegFile16::new()
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  // Phase 0 誠實化：未綁定 proof ⇒ 16 條 E4 契約不計通過。
  assert_eq(total, 360)
  assert_eq(pass, total - 16)
}

///|
test "第十七輪 155：變質量／自適應場的七條憑證" {
  let issue = round17_failure(
    round17_adapt_examples(RegFile16::new(), UnverifiedCache).map(fn(x) { x.1 }),
  )
  if issue != "" {
    fail("名詞 155 失敗: " + issue)
  }
}

///|
test "155：自適應分配是機率向量，且方向正確（prove 在近處勝出）" {
  let ts = ct17_tools17()
  let far = ct17_adaptive_mass17(ts, 2.0, ct17_beta17())
  let near = ct17_adaptive_mass17(ts, 0.002, ct17_beta17())
  let mut s_far = 0.0
  let mut s_near = 0.0
  for v in far {
    assert_true(v >= 0.0 && v <= 1.0)
    s_far = s_far + v
  }
  for v in near {
    assert_true(v >= 0.0 && v <= 1.0)
    s_near = s_near + v
  }
  assert_true((s_far - 1.0).abs() <= 1.0e-12)
  assert_true((s_near - 1.0).abs() <= 1.0e-12)
  // 遠處 z3 最重；近處 prove 最重（負向：不可能同時成立）
  assert_true(far[0] > far[2])
  assert_true(near[2] > near[0])
  assert_true(near[2] > 0.5)
}

///|
test "155：靜態分配永遠拿不到 3 倍加速（否則憑證沒有內容）" {
  let ts = ct17_tools17()
  let a = ct17_loop17(ts, 0, 1.0, 1.0e-9, 600)
  let b = ct17_loop17(ts, 0, 1.0, 1.0e-9, 600)
  assert_eq(a.steps, b.steps) // 靜態可重現
  assert_eq(a.work.to_string(), b.work.to_string())
  let adapt = ct17_loop17(ts, 1, 1.0, 1.0e-9, 600)
  assert_true(a.steps >= adapt.steps * 3)
}

///|
test "155：租借讓 CFL 上限變寬（原始分配在 h=1.5 必發散）" {
  let static_a = ct17_lease_mass17(0.0)
  let leased_a = ct17_lease_mass17(1.0)
  let rho_static_big = ct17_spectral_radius17(static_a, 1.5)
  let rho_leased_big = ct17_spectral_radius17(leased_a, 1.5)
  assert_true(rho_static_big > 1.0)
  assert_true(rho_leased_big < 1.0)
  // 分配仍是機率向量，且 λmax 嚴格下降
  let mut s = 0.0
  for v in leased_a {
    s = s + v
  }
  assert_true((s - 1.0).abs() <= 1.0e-12)
  assert_true(ct17_lease_lambda17(leased_a) < ct17_lease_lambda17(static_a))
}

///|
test "套件統計含 155（295 條）" {
  let rf = RegFile16::new()
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  assert_eq(total, 360)
  assert_eq(pass, total - 16)
}

///|
test "155D：Simplex 不變式（Σm=1、m ≥ m_min、整數量化無誤差）" {
  let c = ct17_simplex_cert17()
  assert_true(c.holds)
  let (ok, worst_dev, worst_min, quant_err) = ct17_simplex_probe17()
  assert_true(ok)
  assert_true(worst_dev <= 1.0e-12)
  assert_true(worst_min >= ct17_m_min17())
  assert_eq(quant_err, 0)
  // 投影算子的極端輸入：全集中／負值／極小
  let n = 5
  let wild : Array[Array[Double]] = [
    Array::make(n, 1.0 / n.to_double()),
    [1.0, 0.0, 0.0, 0.0, 0.0],
    [-3.0, 5.0, 0.0, 2.0, 0.0],
    Array::make(n, -1.0),
  ]
  for raw in wild {
    let p = ct17_project_simplex17(raw, ct17_beta17())
    let mut s = 0.0
    for v in p {
      assert_true(v >= ct17_m_min17() - 1.0e-12)
      s = s + v
    }
    assert_true((s - 1.0).abs() <= 1.0e-12)
  }
}

///|
test "155E：全局 CFL 包絡隨算力集中單調收窄" {
  let c = ct17_cfl_env_cert17()
  assert_true(c.holds)
  let mut prev_lam = 0.0
  let mut prev_h = 1.0e9
  for t in [0.0, 0.25, 0.5, 0.75, 1.0] {
    let m = ct17_mix17(t)
    let (lam, h) = @massflow.mf_cfl_envelope(m, 0.1)
    assert_true(lam >= prev_lam)
    assert_true(h <= prev_h)
    // λ_i(m) = 1 + 4·m_i 的定義本身也要對得上
    assert_true((lam - (1.0 + 4.0 * ct17_max_of(m))).abs() <= 1.0e-12)
    prev_lam = lam
    prev_h = h
  }
  assert_true(prev_lam > 1.0 + 4.0 / 4.0)
}

///|
test "155F：變質量調度下 CFL 自適應仍收斂、質量不漂移、步長不越界" {
  let c = ct17_adaptive_cfl_cert17()
  assert_true(c.holds)
  let tr = ct17_sched_loop17(1.0, 1.0e-9, 4000, 0.2, 0.5)
  assert_true(tr.e_final <= 1.0e-9)
  assert_true(tr.mass_drift <= 1.0e-12)
  // 夾鉗後絕不越界；且確實發生過夾鉗（調度讓窗口變窄）
  assert_eq(tr.cfl_violations, 0)
  // 調度確實讓 CFL 窗口變窄：h₀ 若放寬到 0.9 就會被夾鉗
  let wide = ct17_sched_loop17(1.0, 1.0e-9, 4000, 0.9, 0.5)
  assert_true(wide.cfl_clamps > 0)
  assert_eq(wide.cfl_violations, 0)
  assert_true(wide.e_final <= 1.0e-9)
  assert_true(tr.h_min_seen >= 1.0e-9)
  assert_true(tr.trail.length() == tr.steps)
}

///|
test "155G：跨求解器（HiGHS／Clarabel／cvc5）質量上限一致" {
  let c = ct17_solver_cross_cert17()
  assert_true(c.holds)
  let n = 4
  let analytic = 1.0 - (n - 1).to_double() * ct17_m_min17()
  assert_true((analytic - 0.94).abs() <= 1.0e-12)
  // 第四個回傳值是「上限那側被 cvc5 判 UNSAT」這一事實是否成立
  let (hs, cl, sat_lo, unsat_hi) = ct17_solver_cross_probe17()
  assert_true((hs - cl).abs() <= 1.0e-6)
  // 兩條路徑回報的都是**同一分量** x_0（質量上限下的最優值 = cap = 0.9）
  assert_true((hs - 0.9).abs() <= 1.0e-9)
  assert_true((cl - 0.9).abs() <= 1.0e-6)
  assert_true(sat_lo)
  assert_true(unsat_hi)
}
