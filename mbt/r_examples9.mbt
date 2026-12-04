///|
/// 第九輪支柱煙霧案例；數值與具體案例並不構成一般定理的機器形式證明。
pub fn round9_examples(rf : RegFile16) -> Array[(String, Cert)] {
  let out : Array[(String, Cert)] = []
  let g = sparse_game9([[[1, 2], [1]], [[1]], [[2]]]).unwrap()
  let (pre, pol) = sparse_cpre9(g, [false, true, false]).unwrap()
  out.push(
    (
      "SPARSE9",
      {
        holds: pre[0] && pol[0] == 1 && !pre[2],
        slack: 0.0,
        note: "∃控制∀擾動策略見證",
        witness: [],
      },
    ),
  )
  let c = invariant_cegis9(g, [true, false, false], [true, true, false], [
    [true, false, false],
    [true, true, false],
  ]).unwrap()
  out.push(
    (
      "CEGIS9",
      {
        holds: c.chosen == -1 && c.counterexamples.length() == 2,
        slack: 0.0,
        note: "全動作閉合拒絕候選（含擾動）",
        witness: [],
      },
    ),
  )
  let p = @rt.Mat::new(3, 3, [
    0.0,
    1.0 - 1.0e-13,
    1.0e-13,
    0.0,
    1.0,
    0.0,
    0.0,
    0.0,
    1.0,
  ]).unwrap()
  let q = pctl_qualitative9(p, [true, false, false], [false, true, false]).unwrap()
  out.push(
    (
      "PCTL9",
      {
        holds: q[0] == ProbabilityBetween9 &&
        q[1] == ProbabilityOne9 &&
        q[2] == ProbabilityZero9,
        slack: 0.0,
        note: "極小正失敗機率不能當作機率一",
        witness: [],
      },
    ),
  )
  let (m, tv) = maximal_coupling9([0.7, 0.3], [0.2, 0.8]).unwrap()
  out.push(
    (
      "COUPLE9",
      {
        holds: near(tv, 0.5, 1.0e-12) && near(m.at(0, 1), 0.5, 1.0e-12),
        slack: 0.0,
        note: "最大耦合差異率等於總變差",
        witness: [tv],
      },
    ),
  )
  let j = @rt.joint_dist_new(rf, 2, 2, [0.5, 0.0, 0.0, 0.5]).unwrap()
  let bound = infonce_exact9(j, @rt.Mat::zeros(2, 2), 2, 10).unwrap()
  out.push(
    (
      "NCE9",
      {
        holds: near(bound, 0.0, 1.0e-12),
        slack: bound,
        note: "常數 critic 的有限枚舉 InfoNCE 為零",
        witness: [bound],
      },
    ),
  )
  let bisim = strong_bisimulation9([[0], [1], []], [0UL, 0UL, 0UL]).unwrap()
  out.push(
    (
      "BISIM9",
      {
        holds: bisim[0][1] && !bisim[0][2],
        slack: 0.0,
        note: "餘歸納區分循環和死鎖",
        witness: [],
      },
    ),
  )
  out
}
