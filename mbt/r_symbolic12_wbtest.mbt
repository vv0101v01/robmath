///|
/// 第十二輪方法測試（二）：符號執行／Concolic、契約與不變量／變量、精化／餘歸納、
/// 耦合與 LLL、比較原理、模型測試、屬性測試收縮、非標準轉移原理、第二動差法。

///|
test "符號執行與 concolic 種子" {
  // 程式：z ← x + 2y; w ← z − x  ⇒ w 的符號式為 2y（與 x 無關）
  let n = 2
  let init : Array[SymExpr12] = [sym_var12(n, 0), sym_var12(n, 1)]
  let z = sym_add12(sym_var12(n, 0), sym_scale12(sym_var12(n, 1), rq_int(2)))
  let w = sym_sub12(z, sym_var12(n, 0))
  let (st, path) = symbolic_run12(n, init, [(2, z), (3, w)])
  assert_eq(path.length(), 0)
  assert_eq(st.length(), 4)
  // w 的係數對 x 為 0、對 y 為 2
  assert_eq(rq_to_string(st[3].coeffs[0]), "0")
  assert_eq(rq_to_string(st[3].coeffs[1]), "2")
  // 路徑條件 w ≥ 1：concolic 在樣本中找出可行種子
  let cond : Atom12 = {
    expr: sym_sub12(st[3], sym_const12(1)),
    cmp: Cmp12::Ge12,
  }
  let samples : Array[Array[RQ]] = [
    [rq_zero(), rq_zero()],
    [rq_int(1), rq_one()],
  ]
  let seed = concolic_seed12([cond], n, samples).unwrap()
  assert_eq(rq_to_string(seed[1]), "1")
  // 由符號條件升級為區域證明：盒 y∈[1,2]（x 任意）應整段成立
  let box : Box12 = { dims: [{ lo: -1.0, hi: 1.0, }, { lo: 1.0, hi: 2.0, }], }
  let (checked, all_ok) = path_box_sound12([cond], box)
  assert_eq(checked, 4)
  assert_true(all_ok)
}

///|
test "契約不變量與變量推理（精確有理數）" {
  // while (x < 9) { x ← x + 2 }。在有理數（稠密）語義下 x 可任意接近 9，故 x+2 可任意接近 11；
  // 真正的不變量必須是 [0, 11]。這正是「連續 vs 整數」契約語義的差別。
  let c : LoopContract12 = {
    a: rq_one(),
    b: rq_int(2),
    guard_cmp: Cmp12::Lt12,
    guard_v: rq_int(9),
    inv_lo: rq_zero(),
    inv_hi: rq_int(11),
  }
  assert_true(loop_invariant_ok12(c, 40).unwrap())
  assert_true(loop_variant_ok12(c, rq_int(9)))
  // 上界收成 10：x 接近 9 時 x+2 超過 10 ⇒ 不變量不成立
  let tight : LoopContract12 = { ..c, inv_hi: rq_int(10), }
  assert_false(loop_invariant_ok12(tight, 40).unwrap())
  // 變量推理：若 b = 0（不下降），不得聲稱可終止
  let stuck : LoopContract12 = { ..c, b: rq_zero(), }
  assert_false(loop_variant_ok12(stuck, rq_int(9)))
  // a = 1、b = −1：x 遞減到 0。守衛改成 x > 0、不變量 [0,10]，
  // 則 V(x) = x 在守衛內嚴格下降且不為 0 ⇒ 可終止。
  let dec : LoopContract12 = {
    a: rq_one(),
    b: rq_int(-1),
    guard_cmp: Cmp12::Gt12,
    guard_v: rq_zero(),
    inv_lo: rq_zero(),
    inv_hi: rq_int(10),
  }
  assert_true(loop_variant_ok12(dec, rq_zero()))
  // 同一迴圈若不變量取 [0,11]，仍成立（V 對 x 仿射，端點檢查即足夠）
  let dec2 : LoopContract12 = { ..dec, inv_hi: rq_int(11), }
  assert_true(loop_variant_ok12(dec2, rq_zero()))
  // 若 b = +1（發散）則 V 不下降 ⇒ 必須回報失敗
  let div : LoopContract12 = { ..dec, b: rq_one(), }
  assert_false(loop_variant_ok12(div, rq_zero()))
}

///|
test "精化與仿真關係：行為包含" {
  // 具體系統多一條邊 ⇒ 不再精化抽象系統
  let abs_sys : Array[Array[Int32]] = [[1], [2], [2]]
  let concrete_ok : Array[Array[Int32]] = [[1], [2], [2]]
  let concrete_more : Array[Array[Int32]] = [[1, 2], [2], [2]]
  let bad_c = [false, false, true]
  let bad_a = [false, false, true]
  let (e1, b1) = refinement_check12(concrete_ok, abs_sys, bad_c, bad_a).unwrap()
  assert_true(e1 && b1)
  let (e2, _) = refinement_check12(concrete_more, abs_sys, bad_c, bad_a).unwrap()
  assert_false(e2)
  // 具體壞態未被抽象壞態涵蓋 ⇒ 不安全精化
  let (_, b3) = refinement_check12(
    concrete_ok,
    abs_sys,
    [true, true, true],
    bad_a,
  ).unwrap()
  assert_false(b3)
}

///|
test "耦合論證：精確 TV 與對角質量" {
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
  let (tv, mismatch) = coupling_exact12(p, q).unwrap()
  // TV = (|0.6| + |−0.1| + |−0.5|)/2 = 1.2/2 = 0.6
  assert_eq(rq_to_string(tv), "3/5")
  assert_true(rq_eq(tv, mismatch))
  // 未歸一的分佈必須被拒絕
  assert_true(coupling_exact12([rq_half()], [rq_half()]) is Err(_))
}

///|
test "LLL 非對稱條件（精確有理數）與迴避界" {
  // 3 個互相獨立的事件，p = 1/4；取 x = 1/2 ⇒ x(1−x)² = 1/8 < 1/4 ⇒ 條件失敗
  let p3 : Array[RQ] = [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
  ]
  let x_bad : Array[RQ] = [rq_half(), rq_half(), rq_half()]
  let ring : Array[Array[Bool]] = [
    [false, true, true],
    [true, false, true],
    [true, true, false],
  ]
  assert_false(lll_exact12(p3, x_bad, ring).unwrap())
  // 取 x = 3/4 ⇒ x(1−x)² = 3/16 < 1/4，仍失敗；取 x = 9/10 ⇒ 0.9·0.01 = 0.009 更小
  // 真正可行的是 x 接近 1 且鄰居少：改用獨立事件（無依賴邊）
  let lonely : Array[Array[Bool]] = [
    [false, false, false],
    [false, false, false],
    [false, false, false],
  ]
  let x_ok : Array[RQ] = [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(4)),
  ]
  assert_true(lll_exact12(p3, x_ok, lonely).unwrap())
  // 迴避機率下界 ∏(1−xᵢ) = (3/4)³ = 27/64
  assert_eq(rq_to_string(lll_avoidance_bound12(x_ok)), "27/64")
  // 依賴圖必須無向且無自迴圈
  let asym : Array[Array[Bool]] = [
    [false, true, false],
    [false, false, false],
    [false, false, false],
  ]
  assert_true(lll_exact12(p3, x_ok, asym) is Err(_))
}

///|
test "比較原理：離散精確版本與反例" {
  // f(x) = −x, g(y) = −y + 1；x₀ = 0, y₀ = 0 ⇒ x_k ≤ y_k 應一路成立
  let f = fn(x, _k) { rq_neg(x) }
  let g = fn(y, _k) { rq_add(rq_neg(y), rq_one()) }
  let (ok, at) = comparison_ode12(f, g, rq_half(), rq_zero(), rq_zero(), 20)
  assert_true(ok)
  assert_eq(at, 20)
  // 互換 f/g ⇒ 首步即失敗
  let (bad, bad_at) = comparison_ode12(
    g,
    f,
    rq_half(),
    rq_zero(),
    rq_zero(),
    20,
  )
  assert_false(bad)
  assert_eq(bad_at, 0)
  // 初始序不成立 ⇒ 立刻失敗
  let (bad2, at2) = comparison_ode12(f, g, rq_half(), rq_one(), rq_zero(), 5)
  assert_false(bad2)
  assert_eq(at2, 0)
}

///|
test "Euler 算子的單調性（比較原理的充分條件）" {
  let f = fn(x) { rq_add(rq_scale_dummy(x), rq_one()) }
  let (mono, slope) = euler_map_monotone12(
    f,
    rq_half(),
    rq_zero(),
    rq_int(4),
    16,
  )
  assert_true(mono)
  assert_true(rq_sign(slope) > 0)
}

///|
fn rq_scale_dummy(x : RQ) -> RQ {
  rq_mul(x, rq_half())
}

///|
test "狀態機模型測試：區分深度" {
  let spec : Array[Array[Int32]] = [[1], [2], [2]]
  let impl_sys : Array[Array[Int32]] = [[1], [2], [2]]
  let ls : Array[Int32] = [0, 1, 1]
  // 完全相同的實作：一致
  assert_true(conformance12(spec, impl_sys, ls, ls, 0, 0).unwrap() is None)
  // 實作把狀態 0 的輸出改成 1 ⇒ 由 (s0,i0) 立即區分，最短區分長度 0
  let d0 = conformance12(spec, impl_sys, ls, [1, 1, 1], 0, 0).unwrap()
  assert_true(d0 is Some(0))
  // 實作把狀態 2 的輸出改成 0：路徑 (s0,i0) → (s1,i1) → (s2,i2) 才暴露 1 vs 0 ⇒ 長度 2
  let d2 = conformance12(spec, impl_sys, ls, [0, 1, 0], 0, 0).unwrap()
  assert_true(d2 is Some(2))
  // 字母大小不一致必須回 Err
  let impl_sys_short : Array[Array[Int32]] = [[1], [2]]
  assert_true(conformance12(spec, impl_sys_short, ls, [0, 1], 0, 0) is Err(_))
}

///|
test "屬性測試與收縮：最小反例" {
  // 性質：所有分量 < 5；取樣範圍 [0,20) ⇒ 必有反例，收縮後應只剩一個分量 = 5
  let rng = Rng::new(20261206UL)
  let (pass, fail, minimal) = property_test12(rng, 3, 0, 20, 200, v => {
    for x in v {
      if x >= 5 {
        return false
      }
    }
    true
  })
  assert_true(pass + fail == 200)
  assert_true(fail > 0)
  assert_eq(minimal.length(), 3)
  // 收縮後必須仍然失敗，且無法再縮（已驗證無法歸零）
  let mut still_fails = false
  for x in minimal {
    if x >= 5 {
      still_fails = true
    }
  }
  assert_true(still_fails)
  // 收縮後每個非零分量都應被收到「恰好等於失敗門檻」
  for x in minimal {
    assert_true(x == 0 || x == 5)
  }
  assert_true(minimal[0] <= 5 && minimal[1] <= 5 && minimal[2] <= 5)
}

///|
test "非標準分析轉移原理的可執行片段" {
  // p(x) = x³ ⇒ Δ_h p(x) = 3x² + 3xh + h²；常數項 = p′(x) = 3x²
  let p : Array[RQ] = [rq_zero(), rq_zero(), rq_zero(), rq_one()]
  let (same, err) = transfer_derivative12(p).unwrap()
  assert_true(same)
  // err = p″/2 = 3x
  assert_eq(err.length(), 2)
  assert_eq(rq_to_string(err[0]), "0")
  assert_eq(rq_to_string(err[1]), "3")
  // p(x) = 5（常數）：導數 0；但舊實作在 by_h[1] 越界 → 本輪改為回傳 Err（明確拒絕退化輸入）
  let c : Array[RQ] = [rq_int(5)]
  assert_true(transfer_derivative12(c) is Err(_))
  // 二次式 p(x) = x² − 2x：導數 2x − 2
  let q : Array[RQ] = [rq_zero(), rq_int(-2), rq_one()]
  let (same3, _) = transfer_derivative12(q).unwrap()
  assert_true(same3)
}

///|
test "第二動差法：精確下界" {
  // X 取 0,1,2 各 1/3：E=1, E[X²]=5/3, Var=2/3 ⇒ 下界 1 − 2/3 = 1/3
  let d : Array[RQ] = [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(3)),
  ]
  let (mean, variance, bound) = second_moment12(d).unwrap()
  assert_eq(rq_to_string(mean), "1")
  assert_eq(rq_to_string(variance), "2/3")
  assert_eq(rq_to_string(bound), "1/3")
  // 退化分佈：X ≡ 1 ⇒ Var = 0，下界 = 1（必然發生）
  let deg : Array[RQ] = [rq_zero(), rq_one()]
  let (_, v2, b2) = second_moment12(deg).unwrap()
  assert_eq(rq_to_string(v2), "0")
  assert_eq(rq_to_string(b2), "1")
  // 未歸一分佈被拒
  assert_true(second_moment12([rq_half()]) is Err(_))
}

///|
test "SOS／PSD 精確檢查器（Motzkin 與非 PSD 反例）" {
  // Q = [[1, 0], [0, 1]] 為 PSD
  let psd : Array[Array[RQ]] = [[rq_one(), rq_zero()], [rq_zero(), rq_one()]]
  assert_true(rq_psd12(psd))
  // Q = [[0, 1], [1, 0]] 不是 PSD（特徵值 ±1）
  let not_psd : Array[Array[RQ]] = [
    [rq_zero(), rq_one()],
    [rq_one(), rq_zero()],
  ]
  assert_false(rq_psd12(not_psd))
  // Q = [[1,1],[1,1]] 半正定（特徵值 0,2）
  let semi : Array[Array[RQ]] = [[rq_one(), rq_one()], [rq_one(), rq_one()]]
  assert_true(rq_psd12(semi))
  // 對角為 0 但非對角非 0 ⇒ 非 PSD
  let bad : Array[Array[RQ]] = [[rq_zero(), rq_one()], [rq_one(), rq_one()]]
  assert_false(rq_psd12(bad))
}

///|
test "SOS 憑證：x⁴ + y⁴ − x²y²（全域非負，且是真 SOS）" {
  // z = (x², xy, y²)；p = x⁴ − x²y² + y⁴ 的 Gram 矩陣
  // Q = [[1, 0, −1/2], [0, 0, 0], [−1/2, 0, 1]] ⇒ zᵀQz = x⁴ − x²y² + y⁴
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
  assert_true(sos_verify12(p, basis, q))
  // 錯誤的 Gram 矩陣（符號翻轉）必須被拒絕
  let bad : Array[Array[RQ]] = [
    [rq_one(), rq_zero(), rq_ratio(BigInt::from_int(1), BigInt::from_int(2))],
    [rq_zero(), rq_zero(), rq_zero()],
    [rq_ratio(BigInt::from_int(1), BigInt::from_int(2)), rq_zero(), rq_one()],
  ]
  assert_false(sos_verify12(p, basis, bad))
}

///|
test "Motzkin 多項式不可表示為 SOS（憑證必須失敗）" {
  // M(x,y) = x⁴y² + x²y⁴ + 1 − 3x²y² 全域非負，但**不是** SOS。
  // 基 z = (x²y, xy², xy, 1)：任何 Gram 矩陣若 Q ⪰ 0，zᵀQz 的 x²y² 係數必 ≥ −6 之外受限；
  // 這裡示範「宣稱 Q ⪰ 0 的憑證」被檢查器識破（Q 必須非 PSD）。
  let basis = [(2, 1), (1, 2), (1, 1), (0, 0)]
  let q : Array[Array[RQ]] = [
    [rq_one(), rq_zero(), rq_zero(), rq_zero()],
    [rq_zero(), rq_one(), rq_zero(), rq_zero()],
    [rq_zero(), rq_zero(), rq_int(-3), rq_one()],
    [rq_zero(), rq_zero(), rq_one(), rq_one()],
  ]
  let p : Array[(Int32, Int32, RQ)] = [
    (4, 2, rq_one()),
    (2, 4, rq_one()),
    (2, 2, rq_int(-3)),
    (0, 0, rq_one()),
  ]
  assert_false(sos_verify12(p, basis, q))
}
