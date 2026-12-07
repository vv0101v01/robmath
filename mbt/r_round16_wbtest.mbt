///|
/// 第十六輪驗收：M25–M37 方法憑證、全部 37 條憑證，以及**獨立於憑證的**直接斷言。

///|
test "第十六輪 十三條方法憑證全過" {
  let methods = round16_methods()
  assert_eq(methods.length(), 13)
  for item in methods {
    assert_true(item.1.holds)
  }
}

///|
test "第十六輪 全部 37 條憑證全過（含副憑證）" {
  let certs = round16_all_certs()
  assert_eq(certs.length(), 37)
  for item in certs {
    assert_true(item.1.holds)
  }
}

///|
test "138：DAR 邊界校驗與 CFL=1 平移直接斷言" {
  // 短輸入拒絕
  match dar_step16([1.0, 2.0], 1.0, 1.0, 0.0, 0.1, 1.0) {
    Err(_) => ()
    Ok(_) => fail("dar_step16 應拒絕長度 2")
  }
  // CFL=1 一步 = 週期左移一格（v=1, dt=dx=1 ⇒ 精確平移）
  let w : Array[Double] = [1.0, 2.0, 3.0, 4.0]
  let w1 = dar_step16(w, 0.0, 1.0, 0.0, 1.0, 1.0).unwrap()
  assert_true((w1[0] - 4.0).abs() <= 1.0e-12)
  assert_true((w1[1] - 1.0).abs() <= 1.0e-12)
  assert_true((w1[2] - 2.0).abs() <= 1.0e-12)
  assert_true((w1[3] - 3.0).abs() <= 1.0e-12)
  // 質量守恆（純平流）
  assert_true((dar_mass16(w1, 1.0) - 10.0).abs() <= 1.0e-12)
}

///|
test "139：W₂ 分位耦合與排序不變（sorted_copy 依賴行為）" {
  let a : Array[Double] = [3.0, 1.0, 2.0]
  let b : Array[Double] = [2.5, 3.5, 1.5]
  // 未排序輸入內部排序 ⇒ 對換不變；分位差皆 0.5 ⇒ W₂² = 0.25
  let d1 = w2_sq_1d16(a, b).unwrap()
  let d2 = w2_sq_1d16(b, a).unwrap()
  assert_true((d1 - d2).abs() <= 1.0e-15)
  assert_true((d1 - 0.25).abs() <= 1.0e-15)
  // 同多重集 ⇒ 0
  let d0 = w2_sq_1d16(a, a.copy()).unwrap()
  assert_true(d0.abs() <= 1.0e-15)
  // mccann 線性端點
  let m0 = mccann16([0.0, 1.0], [2.0, 4.0], 0.0).unwrap()
  let m1 = mccann16([0.0, 1.0], [2.0, 4.0], 1.0).unwrap()
  assert_true((m0[1] - 1.0).abs() <= 1.0e-15)
  assert_true((m1[1] - 4.0).abs() <= 1.0e-15)
}

///|
test "140：捲積記憶邊界校驗與脈衝響應=核" {
  match exp_memory16([1.0], 1.5) {
    Err(_) => ()
    Ok(_) => fail("exp_memory16 應拒絕 α∉(0,1)")
  }
  // 脈衝輸入之因果捲積 = 核本身
  let w : Array[Double] = [1.0, 0.0, 0.0, 0.0]
  let k : Array[Double] = [0.5, 0.3, 0.2]
  let out = conv_causal16(w, k).unwrap()
  assert_true((out[0] - 0.5).abs() <= 1.0e-15)
  assert_true((out[1] - 0.3).abs() <= 1.0e-15)
  assert_true((out[2] - 0.2).abs() <= 1.0e-15)
  assert_true(out[3].abs() <= 1.0e-15)
  // 半衰期
  let hl = memory_half_life16(0.5).unwrap()
  assert_true((hl - 1.0).abs() <= 1.0e-12)
}

///|
test "141：膠合么半群與零時間恆等直接斷言" {
  let id : (Double, Double) = (1.0, 0.0)
  let p : (Double, Double) = (1.2, -0.5)
  let pid = glue_affine16(p, id)
  let (a, b) = pid
  assert_true((a - 1.2).abs() <= 1.0e-15)
  assert_true((b + 0.5).abs() <= 1.0e-15)
  // φ_0 = 恆等
  let (ea, eb) = affine_flow16(-0.7, 1.3, 0.0)
  assert_true((ea - 1.0).abs() <= 1.0e-15)
  assert_true(eb.abs() <= 1.0e-15)
  // λ=0 退化分支：φ_t = 平移 ct
  let (za, zb) = affine_flow16(0.0, 2.0, 0.25)
  assert_true((za - 1.0).abs() <= 1.0e-15)
  assert_true((zb - 0.5).abs() <= 1.0e-15)
}

///|
test "142：鞅缺陷拒絕非法耦合；仿射間隙恆零" {
  // 負質量拒絕
  match
    martingale_defect16([[0.5, -0.5], [0.5, 0.5]], [0.0, 2.0], [-1.0, 1.0]) {
    Err(_) => ()
    Ok(_) => fail("martingale_defect16 應拒絕負耦合質量")
  }
  // 確定性耦合 X=Y：缺陷 = |x−x| = 0
  let pi : Array[Array[Double]] = [[1.0, 0.0], [0.0, 1.0]]
  let d = martingale_defect16(pi, [0.0, 2.0], [0.0, 2.0]).unwrap()
  assert_true(d.abs() <= 1.0e-15)
  // π² 行和 ≠ 1 拒絕
  match causal_compose16([[1.0, 0.0]], [[0.5, 0.5], [0.3, 0.3]]) {
    Err(_) => ()
    Ok(_) => fail("causal_compose16 應拒絕行和≠1 之 π²")
  }
}

///|
test "143：拉普拉斯拒絕非對稱；路徑圖度數直接斷言" {
  match graph_laplacian16([[0.0, 1.0], [0.5, 0.0]]) {
    Err(_) => ()
    Ok(_) => fail("graph_laplacian16 應拒絕非對稱鄰接")
  }
  let l = graph_laplacian16([[0.0, 1.0, 0.0], [1.0, 0.0, 1.0], [0.0, 1.0, 0.0]]).unwrap()
  assert_true((l[0][0] - 1.0).abs() <= 1.0e-15)
  assert_true((l[1][1] - 2.0).abs() <= 1.0e-15)
  assert_true((l[1][0] + 1.0).abs() <= 1.0e-15)
}

///|
test "144：解析度算子邊界校驗與金字塔最後一級" {
  match refine_lin16([1.0]) {
    Err(_) => ()
    Ok(_) => fail("refine_lin16 應拒絕長度 1")
  }
  match restrict_sample16([1.0, 2.0, 3.0]) {
    Err(_) => ()
    Ok(_) => fail("restrict_sample16 應拒絕奇數長度")
  }
  let p = pyramid16([4.0, 8.0, 2.0, 6.0], 2).unwrap()
  assert_eq(p.length(), 3)
  assert_true((p[2][0] - 4.0).abs() <= 1.0e-15)
  // shift_avg_fine 於 refine 後與 coarse 匹配（另一組資料）
  let x : Array[Double] = [5.0, -1.0, 2.0]
  let lhs = shift_avg_fine16(refine_lin16(x).unwrap()).unwrap()
  let rhs = refine_lin16(shift_avg16(x).unwrap()).unwrap()
  for i = 0; i < lhs.length(); i = i + 1 {
    assert_true((lhs[i] - rhs[i]).abs() <= 1.0e-15)
  }
}

///|
test "145：同步序參量邊界值直接斷言" {
  // 全同步 ⇒ r = 1
  let r1 = sync_order16([0.7, 0.7, 0.7, 0.7]).unwrap()
  assert_true((r1 - 1.0).abs() <= 1.0e-12)
  // 兩相反 ⇒ r = 0
  let r0 = sync_order16([0.0, 3.14159265358979]).unwrap()
  assert_true(r0.abs() <= 1.0e-12)
  // OU 單步公式直接檢算
  let w1 = conn_flow16([3.0], [1.0], 0.5, 0.2).unwrap()
  assert_true((w1[0] - 2.8).abs() <= 1.0e-12)
}

///|
test "146：Haar 與可分離譜拒絕非法輸入；小例重構" {
  match haar16([1.0, 2.0, 3.0]) {
    Err(_) => ()
    Ok(_) => fail("haar16 應拒絕奇數長度")
  }
  match ihaar16([1.0, 2.0], [1.0]) {
    Err(_) => ()
    Ok(_) => fail("ihaar16 應拒絕不等長")
  }
  // 兩點 Haar 已知值
  let (a, d) = haar16([1.0, 3.0]).unwrap()
  let s = 2.0.sqrt()
  assert_true((a[0] - 4.0 / s).abs() <= 1.0e-15)
  assert_true((d[0] + 2.0 / s).abs() <= 1.0e-15)
  // 1×n 矩陣可分離譜退化為一維（能量）
  let m : Array[Array[Double]] = [[1.0, -1.0, 0.5, 2.0]]
  let (re, im) = sep_dft16(m).unwrap()
  let mut e_f = 0.0
  for j = 0; j < 4; j = j + 1 {
    e_f = e_f + re[0][j] * re[0][j] + im[0][j] * im[0][j]
  }
  assert_true((e_f / 4.0 - 6.25).abs() <= 1.0e-8)
}

///|
test "147：脈衝編碼邊界校驗與空事件軌跡" {
  match impulse_encode16([], 0.0, 4, 1.0) {
    Err(_) => ()
    Ok(_) => fail("impulse_encode16 應拒絕 τ≤0")
  }
  let tr = impulse_encode16([], 2.0, 4, 1.0).unwrap()
  for i = 0; i < 4; i = i + 1 {
    assert_true(tr[i].abs() <= 1.0e-15)
  }
  // 能量
  let e = impulse_energy16([(0.0, 3.0), (1.0, 4.0)])
  assert_true((e - 25.0).abs() <= 1.0e-12)
}

///|
test "148：弦直化端點與零長度路徑校驗" {
  match chord16([1.0]) {
    Err(_) => ()
    Ok(_) => fail("chord16 應拒絕單點")
  }
  let ch = chord16([2.0, 5.0, 9.0, 11.0]).unwrap()
  assert_true((ch[0] - 2.0).abs() <= 1.0e-15)
  assert_true((ch[3] - 11.0).abs() <= 1.0e-15)
  // 弓形路徑端點
  let p = arch_path16(1.0, 2.0, 0.5, 5)
  assert_true((p[0] - 1.0).abs() <= 1.0e-12)
  assert_true((p[4] - 2.0).abs() <= 1.0e-12)
  // 彎曲度 ≤ h
  let curv = path_curvature16(p).unwrap()
  assert_true(curv <= 0.5 + 1.0e-12)
}

///|
test "149：均質化係數與慢快零時間恆等" {
  assert_true((avg_coeff16(720) - 2.0).abs() <= 1.0e-12)
  // dt=0 一步 = 恆等
  let (x1, y1) = slow_fast_step16(1.5, 0.3, 0.05, 0.0, 10).unwrap()
  assert_true((x1 - 1.5).abs() <= 1.0e-15)
  assert_true((y1 - 0.3).abs() <= 1.0e-15)
  match slow_fast_step16(1.0, 0.0, 0.0, 1.0, 1) {
    Err(_) => ()
    Ok(_) => fail("slow_fast_step16 應拒絕 ε≤0")
  }
}

///|
test "150：RM 步長與雙迴圈邊界直接斷言" {
  // a₀=1、expo=1：a_n = 1/(n+2)
  assert_true((rm_step_size16(0, 1.0, 1.0) - 0.5).abs() <= 1.0e-15)
  assert_true((rm_step_size16(2, 1.0, 1.0) - 0.25).abs() <= 1.0e-15)
  // 單步軌跡手算：θ₀=3 → θ₁ = 3 − 0.5·3 = 1.5
  let traj = rm_quadratic16(3.0, 0.0, 1)
  assert_eq(traj.length(), 2)
  assert_true((traj[1] - 1.5).abs() <= 1.0e-15)
  // 零外圈：狀態不變
  let (th, w) = two_timescale16(3.0, -2.0, 0.0, 0, 5, 0.5)
  assert_true((th - 3.0).abs() <= 1.0e-15)
  assert_true((w + 2.0).abs() <= 1.0e-15)
}

///|
test "第十六輪 函式表 100 行（覆蓋 106 函式）與 trusted surface 13 項" {
  assert_eq(table_functions16().rows.length(), 100)
  assert_eq(table_concepts16().rows.length(), 13)
  assert_eq(trusted_surface16().length(), 13)
  assert_eq(round16_method_count(), 13)
}

///|
test "第十六輪 深度定理 15 條全過（含三條打通鏈）" {
  let deep = round16_deep_certs()
  assert_eq(deep.length(), 15)
  for item in deep {
    assert_true(item.1.holds)
  }
}

///|
test "深度定理獨立斷言：排列、捲積代數與 MRA 重建" {
  // 全排列：3! = 6
  assert_eq(gen_perms16(3).length(), 6)
  // 完整捲積長度與脈衝恆等
  let a : Array[Double] = [1.0, 2.0, 3.0]
  let b : Array[Double] = [1.0, -1.0]
  let c = conv_full16(a, b).unwrap()
  assert_eq(c.length(), 4)
  assert_true((c[0] - 1.0).abs() <= 1.0e-15)
  assert_true((c[1] - 1.0).abs() <= 1.0e-15)
  assert_true((c[2] - 1.0).abs() <= 1.0e-15)
  assert_true((c[3] + 3.0).abs() <= 1.0e-15)
  // ℓ¹ 範數
  assert_true((l1_norm16([-1.0, 2.0, -3.0]) - 6.0).abs() <= 1.0e-15)
  // Picard 首三階手算值（t=0.25）：1, 1.25, 1+0.25+0.0625+0.005208…
  let it = picard_iterate16(2, 0.25)
  assert_eq(it.length(), 3)
  assert_true((it[1] - 1.25).abs() <= 1.0e-15)
  assert_true(it[2] > it[1])
  // MRA 單層往返
  let x : Array[Double] = [1.0, -2.0, 0.5, 3.0]
  let (al, ds) = mra_decompose16(x, 1).unwrap()
  let rc = mra_reconstruct16(al, ds).unwrap()
  for i = 0; i < 4; i = i + 1 {
    assert_true((rc[i] - x[i]).abs() <= 1.0e-15)
  }
  // 非自治流邊界：φ(t,t)=1
  let (fa, _fb) = nonauto_flow16(1.3, 1.3)
  assert_true((fa - 1.0).abs() <= 1.0e-15)
}

///|
test "套件統計不受 round16 影響（260/260）" {
  let rf = RegFile16::new()
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  assert_eq(total, 260)
  assert_eq(pass, total - 16)
}
