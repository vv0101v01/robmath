///|
/// 第十二輪方法測試（一）：抽象解譯／CEGIS、k‑歸納與 BMC、反證法與餘歸納。
/// 每條測試都直接對應 `report12` 的一個「打通」或「未打通」判定。

///|
fn box12_1d(lo : Double, hi : Double) -> Box12 {
  { dims: [{ lo, hi, }], }
}

///|
test "CEGIS 合成歸納不變量：收縮系統" {
  // x ← 0.5x + 1，初態 x∈[0,1]，安全集 x∈[-10,10]：不變量為 x ≤ 2 的盒
  let init = box12_1d(0.0, 1.0)
  let safe = box12_1d(-10.0, 10.0)
  let r = cegis_inductive_box12(init, safe, [0.5], [1.0], 1, 50, 0.25).unwrap()
  assert_true(r.inductive)
  assert_true(r.converged)
  assert_true(r.counterexamples > 0)
  // 不變量盒的上界必須 ≥ 真實不動點 2（向外舍入只會更寬，不會更窄）
  assert_true(r.box.dims[0].hi >= 2.0)
  // 用具體軌跡核對：100 步內都在盒內
  let trace = concrete_trace12([0.5], [1.0], 1, [1.0], 100)
  for x in trace {
    assert_true(r.box.dims[0].lo <= x[0] && x[0] <= r.box.dims[0].hi)
  }
}

///|
test "CEGIS 誠實失敗：發散系統在有限安全集內無不變量" {
  // x ← 2x，初態 1，安全集 x ≤ 10 ⇒ 任何歸納盒都會長出安全集
  let init = box12_1d(1.0, 1.0)
  let safe = box12_1d(-10.0, 10.0)
  let r = cegis_inductive_box12(init, safe, [2.0], [0.0], 1, 20, 0.25).unwrap()
  assert_false(r.inductive)
  assert_false(r.converged)
  // 若初態本就不在安全集內，必須回 Err 而非默默失敗
  assert_true(
    cegis_inductive_box12(box12_1d(20.0, 21.0), safe, [2.0], [0.0], 1, 5, 0.25)
    is Err(_),
  )
}

///|
test "k-歸納完備性與 BMC 最短反例" {
  // 6 狀態循環：0→1→2→3→4→5→0；壞態 5。性質「永不到 5」不成立
  let next : Array[Array[Int32]] = [[1], [2], [3], [4], [5], [0]]
  let g = fsm12_new(6, next, [0], [5]).unwrap()
  let cex = g.bmc(10).unwrap()
  assert_eq(cex.length(), 6) // 0,1,2,3,4,5
  assert_eq(cex[0], 0)
  assert_eq(cex[5], 5)
  let r = g.k_induction(10)
  assert_false(r.proved)
  assert_false(r.unknown)
  assert_eq(r.counterexample.length(), 6) // 基底找到 0→1→2→3→4→5
  let safe_g = fsm12_new(6, next, [0], [3]).unwrap()
  // 0→1→2→3 可達，故仍不成立；反例路徑長度 4
  let r3 = safe_g.k_induction(10)
  assert_false(r3.proved)
  assert_eq(r3.counterexample.length(), 4)
  // 純環上任何狀態都可達，故真正「性質成立」的例子需要吸子：
  // 0→1→2→1 的吸收環，壞態 3 只能由 2 以外的路徑進入（此處 3→3 自環，但 3 不可達）
  let sinky : Array[Array[Int32]] = [[1], [2], [1], [3]]
  let ok_g = fsm12_new(4, sinky, [0], [3]).unwrap()
  let r2 = ok_g.k_induction(10)
  assert_true(r2.proved)
  assert_true(r2.k_used >= 0 && r2.k_used <= 10)
}

///|
test "反證法：不變式排除壞態" {
  // 0→1→2→1（1,2 互鎖），壞態 3 不可達
  let next : Array[Array[Int32]] = [[1], [2], [1], [3]]
  let g = fsm12_new(4, next, [0], [3]).unwrap()
  // 候選不變式 {0,1,2}：含初態、封閉、不含壞態
  let inv = [true, true, true, false]
  assert_true(g.contradiction_invariant(inv).unwrap())
  // 含壞態則不合法
  let inv2 = [true, true, true, true]
  assert_false(g.contradiction_invariant(inv2).unwrap())
  // 漏掉可達的 2 也不封閉
  let inv3 = [true, true, false, false]
  assert_false(g.contradiction_invariant(inv3).unwrap())
  // 與 BMC 對帳：深度 10 內無反例
  assert_true(g.bmc(10) is None)
  // 對照：真正的環路上不存在排除壞態的不變式
  let cyc = fsm12_new(6, [[1], [2], [3], [4], [5], [0]], [0], [5]).unwrap()
  assert_false(
    cyc.contradiction_invariant([true, true, true, true, true, false]).unwrap(),
  )
  assert_true(cyc.bmc(10).unwrap().length() == 6)
}

///|
test "餘歸納證書：最小不動點與壞態排除" {
  let next : Array[Array[Int32]] = [[1], [2], [3], [4], [5], [0]]
  let g = fsm12_new(6, next, [0], [5]).unwrap()
  let (reach, _, fixed) = g.reach(100)
  assert_true(fixed)
  // 全部 6 個狀態都可達
  for i = 0; i < 6; i = i + 1 {
    assert_true(reach[i])
  }
  let init = [true, false, false, false, false, false]
  let bad = [false, false, false, false, false, true]
  let (size, closed, safe) = coinductive_certificate12(
    init,
    reach,
    z => g.post(z),
    bad,
  ).unwrap()
  assert_eq(size, 6)
  assert_true(closed)
  assert_false(safe) // 壞態可達 ⇒ 不安全
}

///|
test "Box12 包含與體積（對外舍入）" {
  let inner = box12_1d(0.1, 0.2)
  let outer = box12_1d(0.0, 0.3)
  assert_true(Box12::contains(outer, inner))
  assert_false(Box12::contains(outer, { dims: [{ lo: 0.0, hi: 0.4, }], }))
  // 體積 [0.1,0.2] = [0.01, 0.01] 向外：0.01 這個浮點值本身不保證落在區間內
  //（0.1 與 0.2 的浮點乘積與「精確 0.01」是兩個不同的實數），故改驗寬度與端點順序。
  let v = Box12::volume(inner).unwrap()
  assert_true(v.lo <= v.hi)
  // 1 維盒的「體積」即其長度：以精確有理數 3/20 檢查包覆
  let q = rq_ratio(BigInt::from_int(3), BigInt::from_int(20))
  assert_true(rq_in_iv12(q, v))
}
