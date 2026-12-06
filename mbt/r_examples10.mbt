///|
/// 第十輪案例（17 個名詞各取一則代表案例；不是一般定理的形式化證明）。
/// 每則案例以「最小可重現輸入 → 執行結果 → 一句觀察」呈現，數值全部由執行產生。
/// 與前面各輪相同：`slack` 為裕度（>0 ⇒ 有餘裕），`note` 為人可讀見證。
pub fn round10_examples(rf : RegFile16) -> Array[(String, Cert)] {
  let _ = rf
  let out : Array[(String, Cert)] = []
  // 103：三階張量兩條收縮路徑同值
  out.push(
    (
      "TENSOR103",
      {
        let a = tensor_seed10([2, 3], 103UL).unwrap()
        let b = tensor_seed10([3, 4], 104UL).unwrap()
        let c = tensor_seed10([4, 2], 105UL).unwrap()
        let left = contract_axes10(
          contract_axes10(a, [1], b, [0]).unwrap(),
          [1],
          c,
          [0],
        ).unwrap()
        let right = contract_axes10(
          a,
          [1],
          contract_axes10(b, [1], c, [0]).unwrap(),
          [0],
        ).unwrap()
        let d = tensor_vinf10(left, right)
        {
          holds: d <= 1.0e-12,
          slack: 1.0e-12 - d,
          note: "2×3×4×2 兩路徑 inf-差 " + fmt_fixed(d, 12),
          witness: [d],
        }
      },
    ),
  )
  // 104：字典符號置換等變（25 步 ISTA）
  out.push(
    (
      "SPARSE104",
      {
        let c = dict_equivariance_cert10()
        {
          holds: c.holds,
          slack: c.slack,
          note: "ISTA 在 Q 置換下逐步等變，" + c.note,
          witness: c.witness,
        }
      },
    ),
  )
  // 105：δ 張量的 CP 秩 = 2（小行列式 1、兩項重建）
  out.push(
    (
      "CP105",
      {
        let t = cp_rank_cert10()
        {
          holds: t.holds,
          slack: t.slack,
          note: "秩-1 小行列式 0 vs δ 張量 1：" + t.note,
          witness: t.witness,
        }
      },
    ),
  )
  // 106：矩陣鏈 p=[3,2,4,2,5] 的 DP vs 貪心
  out.push(
    (
      "PATH106",
      {
        let (dp, split, greedy) = chain_dp10([3, 2, 4, 2, 5]).unwrap()
        {
          holds: greedy > dp,
          slack: greedy - dp,
          note: "DP 最優 " +
          fmt_fixed(dp, 1) +
          " vs 左到右 " +
          fmt_fixed(greedy, 1) +
          "，根切分 " +
          split[3].to_string(),
          witness: [dp, greedy],
        }
      },
    ),
  )
  // 107：Fisher 合併 (0.5, 1.0) 與等資訊 ⇒ 算術平均
  out.push(
    (
      "FISHER107",
      {
        let c = fisher_merge_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 108：SDE 生成元解析 vs 數值（O(h)）
  out.push(
    (
      "SDE108",
      {
        let c = nsde_generator_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 109：Oja 主特徵向量收斂 + 歸一化有界
  out.push(
    (
      "PLASTIC109",
      {
        let c = oja_eigen_cert10()
        let n = normalized_hebb_cert10()
        {
          holds: c.holds && n.holds,
          slack: c.slack,
          note: c.note +
          "；歸一化範數偏差 " +
          fmt_fixed(n.witness[0], 12),
          witness: c.witness,
        }
      },
    ),
  )
  // 110：注意力熵上界與溫度極限
  out.push(
    (
      "ATTN110",
      {
        let c = attn_entropy_bound_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 111：ECE 完美校準 = 0、過度自信增加
  out.push(
    (
      "CALIB111",
      {
        let z = ece_zero_cert10()
        let o = ece_overconfidence_cert10()
        {
          holds: z.holds && o.holds,
          slack: o.slack,
          note: "完美校準 ECE " +
          fmt_fixed(z.witness[0], 12) +
          "；過度自信 " +
          fmt_fixed(o.witness[0], 3) +
          "→" +
          fmt_fixed(o.witness[1], 3),
          witness: o.witness,
        }
      },
    ),
  )
  // 112：加權合併收縮恆等式
  out.push(
    (
      "SUBMERGE112",
      {
        let c = merge_shrinkage_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 113：元梯度鏈式法則 + 仿射生成
  out.push(
    (
      "META113",
      {
        let c = meta_gradient_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 114：傅立葉神經算子（見 r_operator10.mbt）
  out.push(
    (
      "FNO114",
      {
        let c = fno_spectral_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 115：共享投影冪等 + 梯度加總
  out.push(
    (
      "TIED115",
      {
        let c = tied_gradient_cert10()
        let p = shared_param_cert10()
        {
          holds: c.holds && p.holds,
          slack: p.slack,
          note: "共享梯度相對誤差 " +
          fmt_fixed(c.witness[0], 9) +
          "；參數節省率 " +
          fmt_fixed(p.slack, 3),
          witness: p.witness,
        }
      },
    ),
  )
  // 116：直線 CFM 損失 0 + 終點精確
  out.push(
    (
      "CFM116",
      {
        let c = cfm_exact_cert10()
        { holds: c.holds, slack: c.slack, note: c.note, witness: c.witness, }
      },
    ),
  )
  // 117：模型湯三角不等式 + 群平均對稱融合
  out.push(
    (
      "SOUP117",
      {
        let c = soup_triangle_cert10()
        let g = symmetric_merge_cert10()
        {
          holds: c.holds && g.holds,
          slack: c.slack,
          note: "三角違反 " +
          fmt_fixed(c.witness[0], 12) +
          "；群平均固定點殘差 " +
          fmt_fixed(g.witness[0], 12),
          witness: c.witness,
        }
      },
    ),
  )
  // 118：流軌跡 RK4 收斂與體積守恆
  out.push(
    (
      "FLOW118",
      {
        let c = flow_order_cert10()
        let v = flow_volume_cert10()
        {
          holds: c.holds && v.holds,
          slack: c.slack,
          note: "RK4 終點誤差 " +
          fmt_fixed(c.witness[2], 9) +
          "；det e^{Jt}−1 = " +
          fmt_fixed(v.witness[1], 12),
          witness: c.witness,
        }
      },
    ),
  )
  // 119：譜熵上界與熵相變序參量
  out.push(
    (
      "ENTROPY119",
      {
        let c = spectral_entropy_max_cert10()
        let p = effective_support_cert10()
        {
          holds: c.holds && p.holds,
          slack: c.slack,
          note: "均勻譜熵 = ln5、幾何譜熵 " +
          fmt_fixed(c.witness[2], 4) +
          "；有效支撐 N_eff(0)=" +
          fmt_fixed(p.witness[0], 1) +
          " → N_eff(12)=" +
          fmt_fixed(p.witness[1], 3),
          witness: c.witness,
        }
      },
    ),
  )
  out
}
