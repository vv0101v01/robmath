///|
/// 第十四輪驗收：五條路線的方法憑證、U1–U6 矩陣，以及**獨立於憑證的**
/// 直接斷言（避免「憑證自己說自己過」的循環論證）。

///|
test "第十四輪 五條方法憑證全過並納入套件統計" {
  let methods = round14_methods()
  assert_eq(methods.length(), 5)
  for item in methods {
    assert_true(item.1.holds)
  }
  let rf = RegFile16::new()
  let (pass, total) = suite_stats(rf, UnverifiedCache)
  // Phase 0 誠實化：UnverifiedCache ⇒ 16 條 E4 契約不計通過；總數 295
  assert_eq(total, 360)
  assert_eq(pass, total - 16)
}

///|
test "第十四輪 U1–U6 矩陣誠實標記（不得全列為打通）" {
  let t = table_unresolved14()
  assert_eq(t.rows.length(), 6)
  // 至少一條是「局部打通」、一條是「取代」、一條是「打通」
  let mut partial = 0
  let mut replaced = 0
  let mut full = 0
  for row in t.rows {
    if row[3].contains("局部") {
      partial = partial + 1
    }
    if row[3].contains("取代") {
      replaced = replaced + 1
    }
    if row[3] == "打通" || row[3].contains("打通（小規模）") {
      full = full + 1
    }
  }
  assert_true(partial >= 2)
  assert_true(replaced >= 1)
  assert_true(full >= 2)
  // 每一列都必須有殘留說明（不允許空白）
  for row in t.rows {
    assert_true(row[4].length() > 0)
  }
}

///|
test "第十四輪 trusted surface 六條且含 ℚ[ε] 的無窮大界線" {
  let ts = trusted_surface14()
  assert_eq(ts.length(), 6)
  let mut mentions_unlimited = false
  let mut mentions_effect = false
  for pair in ts {
    if pair.1.contains("無窮大") {
      mentions_unlimited = true
    }
    if pair.1.contains("讀／寫") {
      mentions_effect = true
    }
  }
  assert_true(mentions_unlimited)
  assert_true(mentions_effect)
}

///|
test "第十四輪 結式與判別式對照教科書值（獨立算例）" {
  // Res(x²−1, x−1) = 0；Res(x²−1, x−2) = 3
  let one = rq_int(1)
  let p : RQVec14 = [rq_int(-1), rq_zero(), one]
  assert_eq(rq_sign(resultant14(p, [rq_int(-1), one]).unwrap()), 0)
  assert_true(rq_eq(resultant14(p, [rq_int(-2), one]).unwrap(), rq_int(3)))
  // disc(ax²+bx+c) = b² − 4ac；取 a=1,b=−5,c=6 ⇒ 25−24 = 1
  assert_true(rq_eq(discriminant14([rq_int(6), rq_int(-5), one]).unwrap(), one))
  // (x−1)² 有重根
  assert_true(has_multiple_root14([one, rq_int(-2), one]))
  // x²+1 無實根但無重根（disc = −4）
  assert_true(rq_sign(discriminant14([one, rq_zero(), one]).unwrap()) < 0)
  assert_true(!has_multiple_root14([one, rq_zero(), one]))
  // 共同根判定
  assert_true(
    has_common_root14([rq_int(-1), rq_zero(), one], [rq_int(-1), one]),
  )
  assert_true(
    !has_common_root14([rq_int(-1), rq_zero(), one], [rq_int(-4), one]),
  )
}

///|
test "第十四輪 靜態分析：抽象解譯必包住具體執行（隨機抽樣）" {
  let rng = Rng::new(20241214UL)
  for _trial = 0; _trial < 40; _trial = _trial + 1 {
    // 隨機初始區間與具體點
    let lo1 = rng.rand_int(11) - 5
    let hi1 = lo1 + rng.rand_int(6)
    let lo2 = rng.rand_int(11) - 5
    let hi2 = lo2 + rng.rand_int(6)
    let mut st = AbsState14::new()
    st = st.set("x", { lo: rq_int(lo1), hi: rq_int(hi1), })
    st = st.set("y", { lo: rq_int(lo2), hi: rq_int(hi2), })
    let prog = [
      Stmt14::Mul14("p", "x", "y"),
      Stmt14::Sub14("d", "y", "x"),
      Stmt14::Add14("r", "p", "d"),
    ]
    let abs = abstract_interpret14(prog, st).unwrap()
    let r_abs = abs.state.get("r").unwrap()
    // 具體四角
    for xs in [lo1, hi1] {
      for ys in [lo2, hi2] {
        let cres = concrete_run14(prog, [("x", rq_int(xs)), ("y", rq_int(ys))]).unwrap()
        let mut rv = rq_zero()
        for p in cres.vals {
          if p.0 == "r" {
            rv = p.1
          }
        }
        assert_true(r_abs.contains(rv))
      }
    }
  }
}

///|
test "第十四輪 依賴圖：自動推導的環與人工宣告一致" {
  // 迴圈攜帶依賴才會成環；同一輪內 i<j 永不成環
  let effs = [Effect14::new(["x"], ["y"]), Effect14::new(["y"], ["x"])]
  let (fwd, _) = has_bad_cycle14(2, dependence_from_effects14(effs, false))
  let (has_cycle, path) = has_bad_cycle14(
    2,
    dependence_from_effects14(effs, true),
  )
  assert_true(!fwd)
  assert_true(has_cycle)
  assert_true(path.length() >= 1)
  // 無共享變數 ⇒ 無邊、無環
  let indep = [Effect14::new(["a"], ["b"]), Effect14::new(["c"], ["d"])]
  assert_eq(dependence_from_effects14(indep, true).length(), 0)
}

///|
test "第十四輪 ℚ[ε]/(εᵏ)：冪零、標準部分、ε-求導" {
  let eps = rho14_eps(3)
  // ε³ = 0（k=3）
  let e2 = eps.mul(eps)
  let e3 = e2.mul(eps)
  for c in e3.coeffs {
    assert_eq(rq_sign(c), 0)
  }
  // ε 不可逆（標準部分 0），1+ε 可逆
  assert_true(!eps.is_unit())
  assert_true(rho14_const(rq_one(), 3).add(eps).is_unit())
  // 無窮大不存在
  assert_true(!eps.is_unlimited())
  // f = x³ − 2x，f'(2) = 3·4 − 2 = 10
  let p : RQVec14 = [rq_zero(), rq_int(-2), rq_zero(), rq_one()]
  assert_true(rq_eq(derivative_via_eps14(p, rq_int(2), 3).unwrap(), rq_int(10)))
  // 標準部分
  let v = rho14_make([rq_int(7), rq_int(3)], 2)
  assert_true(rq_eq(v.standard_part(), rq_int(7)))
  assert_true(v.is_infinitesimal() == false)
  assert_true(rho14_eps(2).is_infinitesimal())
}

///|
test "第十四輪 原對偶內點法：找到的點必定嚴格正定" {
  let a0 : RQMat14 = [[rq_int(2), rq_zero()], [rq_zero(), rq_int(1)]]
  let a1 : RQMat14 = [[rq_int(1), rq_zero()], [rq_zero(), rq_int(1)]]
  let res = solve_lmi_center14(
    a0,
    [a1],
    [rq_zero()],
    rq_int(3),
    30,
    rq_ratio(BigInt::from_int(1), BigInt::from_int(1000)),
  )
  let fin = mat_lin_comb14(a0, [a1], res.x).unwrap()
  assert_true(mat_sym14(fin))
  assert_true(mat_pos_def14(fin))
  assert_true(rq_sign(res.min_pivot) > 0)
  // 負面案例：A0 = −I，且無變數 ⇒ 不可能嚴格正定
  let neg : RQMat14 = [[rq_int(-1), rq_zero()], [rq_zero(), rq_int(-1)]]
  assert_true(!mat_pos_def14(neg))
  let res2 = solve_lmi_center14(neg, [], [], rq_one(), 5, rq_one())
  assert_true(!rq_le(rq_one(), res2.min_pivot))
}

///|
test "第十四輪 SOS 搜尋端：找到的 Gram 矩陣必過 rq_psd12 與 sos_verify12" {
  // p = 2x² − 2xy + 2y²（嚴格正定）
  let (q, ok) = sos_search_homog2_14(rq_int(2), rq_int(-2), rq_int(2))
  assert_true(ok)
  assert_true(rq_psd12(q))
  // 以 sos_verify12 獨立重驗：p 的稀疏係數 + 基底 (x, y) + Gram q
  let p : Array[(Int32, Int32, RQ)] = [
    (2, 0, rq_int(2)),
    (1, 1, rq_int(-2)),
    (0, 2, rq_int(2)),
  ]
  let basis : Array[(Int32, Int32)] = [(1, 0), (0, 1)]
  assert_true(sos_verify12(p, basis, q))
  // 反例：−x² + y² 不是 SOS
  let (_q2, ok2) = sos_search_homog2_14(rq_int(-1), rq_zero(), rq_int(1))
  assert_true(!ok2)
}

///|
test "第十四輪 不變量迴圈：穩定場成功、不穩定場必須失敗" {
  let x = QPoly14::variable(1, 0)
  let stable = derive_invariant14([x.scale(rq_int(-1))], 1, 8)
  assert_true(stable.ok)
  assert_eq(stable.found.length(), 1)
  let unstable = derive_invariant14([x], 1, 8)
  assert_true(!unstable.ok)
  assert_true(unstable.exhausted)
  let mut cex = false
  for it in unstable.iterations {
    if it.counterexample.length() > 0 {
      cex = true
    }
  }
  assert_true(cex)
}

///|
test "第十四輪 報告可產生且含 U1–U6 與 trusted surface" {
  let rep = render_report14()
  assert_true(rep.has_prefix("# 第十四輪報告"))
  assert_true(rep.contains("U1–U6"))
  assert_true(rep.contains("trusted surface"))
  assert_true(rep.contains("局部打通"))
  assert_true(rep.contains("取代"))
}

///|
test "第十四輪 U2 迴圈確實走 M5 的 sos_verify（不是只看係數符號）" {
  // L = −(x² + 3y²) ⇒ −L = x² + 3y²；3 不是有理完全平方 ⇒ 必須退回較弱路徑
  let x = QPoly14::variable(2, 0)
  let y = QPoly14::variable(2, 1)
  let lie_weak = x.mul(x).add(y.mul(y).scale(rq_int(3))).scale(rq_int(-1))
  let (ok_weak, via_m5_weak) = sos_witness_neg14(lie_weak)
  assert_true(ok_weak)
  assert_true(!via_m5_weak)
  // L = −(x² + 9y²) ⇒ −L = x² + (3y)²；係數全為完全平方 ⇒ 必須走 M5 路徑
  let lie_m5 = x.mul(x).add(y.mul(y).scale(rq_int(9))).scale(rq_int(-1))
  let (ok_m5, via_m5) = sos_witness_neg14(lie_m5)
  assert_true(ok_m5)
  assert_true(via_m5)
  // 有理完全平方的平方根必須精確
  assert_true(
    rq_eq(
      sqrt_rq14(rq_ratio(BigInt::from_int(9), BigInt::from_int(4))).unwrap(),
      rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    ),
  )
  assert_true(sqrt_rq14(rq_int(2)) is None)
  assert_true(sqrt_rq14(rq_int(-1)) is None)
}
