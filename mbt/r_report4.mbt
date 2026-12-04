///|
/// # 第四輪報告：限制消解 + 名詞 49–51
///
/// 本檔只做「彙整」，不重新實作任何數學；所有數字仍由各定理的執行結果產生。

///|
/// 18 個舊限制的消解狀態。`Resolved`＝通用算法、`Certified`＝數值觀察升級為
/// 區間／SOS／有限樣本／比較原理憑證、`Boundary`＝不可判定邊界（反證）。
pub fn limitation_resolutions4(
  rf : RegFile16,
) -> Array[(String, String, String, Cert)] {
  [
    (
      "R1-01",
      "多維區間 CEGAR + 二分",
      "Resolved",
      theorem_interval_cegar_nd(rf),
    ),
    (
      "R1-02",
      "kNN / KL 有限樣本熵估計",
      "Resolved",
      theorem_entropy_nongaussian(rf),
    ),
    (
      "R1-03",
      "反證法：BB(n) 有限燃料不可解",
      "Boundary",
      bounded_halting_refutation(128),
    ),
    (
      "R1-04",
      "參數化投影 + 單調／否定對稱",
      "Resolved",
      theorem_tau_projection(rf),
    ),
    (
      "R2-01",
      "n 維 m 模式 Lyapunov + min-switching",
      "Resolved",
      theorem_mlf_multimode(rf),
    ),
    (
      "R2-02",
      "class-K 比較原理 + 符號多項式",
      "Resolved",
      theorem_hocbf_relative_degree(rf),
    ),
    ("R2-03", "n 維 KYP / Riccati + 掃頻", "Resolved", theorem_brl_ndim(rf)),
    (
      "R2-04",
      "稀疏集合 CTL（least/greatest fixed point）",
      "Resolved",
      theorem_sparse_ctl(rf),
    ),
    (
      "R2-05",
      "時變區間 robustness + 二分半徑",
      "Resolved",
      theorem_stl_time_varying(rf),
    ),
    (
      "R3-01/02",
      "2D Hamilton–Jacobi + 非擴張比較",
      "Certified",
      theorem_hj2d(rf),
    ),
    (
      "R3-03",
      "行列式精確面積 + 頂點枚舉交叉驗證",
      "Resolved",
      theorem_zono_exact(rf),
    ),
    (
      "R3-04",
      "Kalman / Gramian / PBH + scaled rank",
      "Resolved",
      theorem_controllability_ndim(rf),
    ),
    (
      "R3-05",
      "SOS / Positivstellensatz + 區間反駁",
      "Certified",
      theorem_nagumo_certificate(rf),
    ),
    ("R3-06", "稀疏最大不動點", "Resolved", theorem_viability_sparse(rf)),
    (
      "R3-07",
      "Jacobian 區間 + Frobenius 界",
      "Certified",
      theorem_lipschitz_interval(rf),
    ),
    (
      "R3-08",
      "三分布 × 分層 conformal + Hoeffding",
      "Certified",
      theorem_risk_replication(rf),
    ),
    (
      "R3-09",
      "21 τ 同時化 Bonferroni UCB",
      "Certified",
      theorem_selective_tau_sweep(rf),
    ),
  ]
}

///|
/// 名詞 49–51 的三個主定理。
pub fn causal_theorems4(rf : RegFile16) -> Array[(String, Cert)] {
  [
    ("SCM", theorem_scm(rf)),
    ("2SLS", theorem_two_sls(rf)),
    ("DSEM", theorem_dsem(rf)),
  ]
}

///|
/// 全部第四輪定理（20 條）：3 條新名詞 + 17 條限制消解。
pub fn extension_theorems4(rf : RegFile16) -> Array[(String, Cert)] {
  let out : Array[(String, Cert)] = []
  for item in causal_theorems4(rf) {
    out.push(item)
  }
  for row in limitation_resolutions4(rf) {
    out.push((row.0, row.3))
  }
  out
}

///|
/// 限制消解表（含方法與狀態）。
pub fn table_limitations4(rf : RegFile16) -> MdTable {
  let t = MdTable::new([
    "編號", "打通方法", "分類", "狀態", "執行見證", "裕度",
  ])
  for row in limitation_resolutions4(rf) {
    t.add([
      row.0,
      row.1,
      row.2,
      if row.3.holds {
        "✓"
      } else {
        "✗"
      },
      row.3.note,
      fmt_fixed(row.3.slack, 6),
    ])
  }
  t
}

///|
/// 名詞 49–51 定理表。
pub fn table_causal4(rf : RegFile16) -> MdTable {
  table_extension_fn(causal_theorems4(rf))
}

///|
/// 第四輪定理表（20 條）。
pub fn table_extension4(rf : RegFile16) -> MdTable {
  table_extension_fn(extension_theorems4(rf))
}

///|
/// 核心新函式表：功用、依賴函式、相關定理。
/// 完整公開函式清單由 `python3 tools/gen_table.py` 自動產生於 `docs/functions.md`。
pub fn table_functions4() -> MdTable {
  let t = MdTable::new(["函式", "功用", "依賴函式", "相關定理"])
  let rows : Array[Array[String]] = [
    [
      "`scm_confounded_model`", "建立 Z→X→Y、Z→Y 的線性 SCM", "`@rt.ScmModel::new`",
      "SCM1–4",
    ],
    [
      "`scm_simulate`", "由結構方程與外生雜訊生成觀測資料", "`@rt.scm_eval`",
      "SCM1–4",
    ],
    [
      "`scm_observational_slope`", "計算含截距的觀測 Y~X 斜率", "`c4_ols`",
      "SCM2",
    ],
    [
      "`scm_interventional_effect`", "同一外生雜訊做兩次 do，估計平均介入效應",
      "`@rt.scm_do_intervene`", "SCM2",
    ],
    [
      "`scm_backdoor_gformula`", "後門分層迴歸並按 P(z) 加權", "`c4_ols`",
      "SCM3",
    ],
    [
      "`scm_counterfactual_contrast`", "同值／改變值反事實對比", "`@rt.scm_counterfactual`",
      "SCM4",
    ],
    [
      "`IvData::new`", "檢查 IV 樣本、維度與階條件", "—", "2SLS1–5",
    ],
    [
      "`two_stage_least_squares`", "第一階段投影、第二階段 OLS、Sargan、HC0",
      "`c4_ols`、`c4_first_stage_f`、`c4_sse`", "2SLS1–5",
    ],
    ["`wald_iv`", "恰好識別的共變數比值估計", "—", "2SLS1"],
    [
      "`DsemModel::new`", "檢查 DSEM 維度、同期無環與 Q/R 正定性", "`@rt.mat_inv`、`@rt.lyap_posdef_cholesky`",
      "DSEM1、5",
    ],
    [
      "`dsem_reduced_form`", "結構式轉簡約式 F、c*、Q*", "`c4_sym`、`@rt.mat_mul`",
      "DSEM1–4",
    ],
    [
      "`dsem_simulate`", "由簡約式生成狀態、觀測與結構雜訊", "`dsem_reduced_form`",
      "DSEM1–3",
    ],
    [
      "`dsem_kalman_filter`", "Kalman 預測／完整 Joseph 更新／高斯概似",
      "`c4_logdet_spd`、`c4_quad`", "DSEM3–4",
    ],
    [
      "`dsem_do_path`", "固定雜訊下的動態 do 與反事實路徑", "`dsem_reduced_form`",
      "DSEM4",
    ],
    [
      "`dsem_unroll_scm`", "把 T 期 DSEM 展開成含 A·m0 初值的 DAG-SCM",
      "`@rt.ScmModel::new`", "DSEM2、5",
    ],
    [
      "`knn_entropy`", "1／2 維非高斯差分熵，支援 h(X,Y)−h(Y)", "`c4_digamma_int`、`sorted_copy`",
      "R1-02",
    ],
    [
      "`knn_entropy_1d`", "一維 kNN 熵估計與標準誤", "`c4_digamma_int`",
      "R1-02",
    ],
    [
      "`bounded_halting_refutation`", "以 B+1 步機器反證有限燃料可判定性",
      "`TM::from_tuples`", "R1-03",
    ],
    [
      "`evidence_project_k3`", "τ 參數化且單調的證據投影", "—", "R1-04",
    ],
    [
      "`b4_evidence_project`", "B4 四值嵌入證據投影", "`evidence_project_k3`",
      "R1-04",
    ],
    [
      "`theorem_mlf_multimode`", "3 維 4 模式 MLF 與 min-switching", "`lyap_solve_ct`、`SwitchedLyap`",
      "R2-01",
    ],
    ["`elementary_symmetric`", "展開 ∏(D+kᵣ) 的係數", "—", "R2-02"],
    [
      "`hocbf_chain_u_max`", "m 階積分器鏈的 HOCBF 安全控制上界", "`elementary_symmetric`",
      "R2-02",
    ],
    [
      "`hocbf_chain_simulate`", "相對階 1..5 的安全濾波模擬", "`hocbf_chain_u_max`",
      "R2-02",
    ],
    [
      "`brl_verify`", "任意維連續 BRL／KYP 負定性驗證", "`@rt.lyap_posdef_cholesky`",
      "R2-03",
    ],
    [
      "`diagonal_brl_certificate`", "n 通道解析 Riccati P，嚴格化 KYP", "—",
      "R2-03",
    ],
    [
      "`SparseKripke::new`", "建立不限 64 狀態的稀疏 Kripke 結構", "—",
      "R2-04",
    ],
    [
      "`sparse_ctl_sat`", "稀疏 CTL 標記算法（EU/AU/EG/AG）", "`c4_pre_exists`、`c4_pre_forall`",
      "R2-04",
    ],
    [
      "`stl_robust_bounds`", "任意 ‖δₜ‖∞≤ε 下 robustness 的健全區間",
      "—", "R2-05",
    ],
    [
      "`stl_tolerance_tv`", "以區間下界二分求最大時變擾動半徑", "`stl_robust_bounds`",
      "R2-05",
    ],
    [
      "`hj2d_grid` / `hj2d_step`", "2D 半 Lagrangian 更新（凸組合、非擴張）",
      "`c4_wrap_pos`", "R3-01/02",
    ],
    [
      "`hj2d_exact`", "常係數平流的精確解", "`c4_hj_init_value`", "R3-01/02",
    ],
    [
      "`zono_area_vertices_2d`", "2^p 頂點凸包＋鞋帶，獨立核對面積",
      "—", "R3-03",
    ],
    [
      "`zono_box_ratio_exact`", "盒包絡體積／精確面積，只排除真退化",
      "`zono_area_2d`", "R3-03",
    ],
    [
      "`controllability_gramian`", "n 維離散可控性 Gramian", "`@rt.mat_mul`",
      "R3-04",
    ],
    [
      "`rank_scaled`", "欄尺度化後求秩，避免病態誤判", "`rank_numeric`",
      "R3-04",
    ],
    [
      "`pbh_diagonal`", "對角系統的 n 維 PBH 秩判準", "`rank_numeric`",
      "R3-04",
    ],
    [
      "`psatz_diamond_nagumo`", "菱形四作用面的 Positivstellensatz 憑證",
      "`psatz_verify`", "R3-05",
    ],
    [
      "`iv_nagumo_eccentric_refute`", "偏心盒作用面的區間嚴格反駁",
      "`Iv`", "R3-05",
    ],
    [
      "`viability_kernel_sparse`", "稀疏最大不動點，解除 64-state 上限",
      "`c4_sparse_cpre`", "R3-06",
    ],
    [
      "`theorem_lipschitz_interval`", "Jacobian 區間 Frobenius 上界（確定性）",
      "`iv_sin_cos_jacobian`、`iv_frob_bound`", "R3-07",
    ],
    [
      "`theorem_risk_replication`", "同方差／異方差／重尾 × 四層條件覆蓋",
      "`@rt.conformal_quantile`、`hoeffding_radius`", "R3-08",
    ],
    [
      "`simultaneous_tau_risk`", "m 個 τ 的 Bonferroni 同時風險上界", "`bonferroni_radius`",
      "R3-09",
    ],
    [
      "`theorem_interval_cegar_nd`", "n 維盒分裂的安全／不安全／未知判定",
      "`iv_cegar`、`iv_leaf_volume`", "R1-01",
    ],
    [
      "`theorem_entropy_nongaussian`", "非高斯邊際／條件熵的解析對照",
      "`knn_entropy`", "R1-02",
    ],
    [
      "`theorem_tau_projection`", "τ 單調、否定對稱與 B↦U 驗證", "`evidence_project_k3`",
      "R1-04",
    ],
    [
      "`theorem_sparse_ctl`", "稀疏 CTL 與 64-bit 版交叉驗證", "`sparse_ctl_sat`",
      "R2-04",
    ],
    [
      "`theorem_hj2d`", "2D HJ 精確誤差、非擴張與收斂階區間", "`hj2d_step`、`hj2d_exact`",
      "R3-01/02",
    ],
    [
      "`theorem_zono_exact`", "精確面積與頂點枚舉的 300 組對帳", "`zono_area_2d`、`zono_area_vertices_2d`",
      "R3-03",
    ],
    [
      "`theorem_stl_time_varying`", "時變擾動區間健全性與新舊半徑對帳",
      "`stl_robust_bounds`、`stl_tolerance_tv`", "R2-05",
    ],
    [
      "`theorem_viability_sparse`", "稀疏核與 bitmask 核對帳並越過 64 狀態",
      "`viability_kernel_sparse`", "R3-06",
    ],
    [
      "`theorem_controllability_ndim`", "Kalman／Gramian／PBH 三路徑與尺度化秩",
      "`controllability_gramian`、`rank_scaled`、`pbh_diagonal`", "R3-04",
    ],
    [
      "`theorem_nagumo_certificate`", "SOS／Positivstellensatz／區間反駁總驗收",
      "`psatz_diamond_nagumo`、`iv_nagumo_eccentric_refute`", "R3-05",
    ],
    [
      "`theorem_selective_tau_sweep`", "21 個 τ 的同時 UCB 與獨立母體核對",
      "`simultaneous_tau_risk`", "R3-09",
    ],
    [
      "`zono_area_2d`", "4Σ‖det‖ 精確面積（取代舊開放鞋帶）", "—",
      "R3-03",
    ],
    [
      "`Iv::new` / `Iv::exact`", "區間建構與單點區間", "—", "R1-01、R3-05/07",
    ],
    [
      "`Iv::add` / `sub` / `mul` / `div`", "區間四則與除零錯誤", "—",
      "R1-01、R3-05/07",
    ],
    [
      "`Iv::intersect` / `hull` / `square`", "交集、包絡與平方", "—", "R1-01、R3-05/07",
    ],
    [
      "`iv_dot` / `iv_mat_vec`", "區間內積與矩陣乘向量", "`Iv::mul`、`Iv::add`",
      "R3-05/07",
    ],
    [
      "`iv_frob_bound`", "Jacobian 區間元素的 Frobenius 上界", "—", "R3-07",
    ],
    [
      "`iv_sin_bound` / `iv_cos_bound`", "Lipschitz 型 sin/cos 健全區間包絡",
      "`Iv::intersect`", "R3-07",
    ],
    [
      "`iv_sin_cos_jacobian`", "例子的 2×2 Jacobian 區間", "`iv_sin_bound`、`iv_cos_bound`",
      "R3-07",
    ],
    ["`iv_box_width` / `iv_split_box`", "最寬維度二分", "—", "R1-01"],
    [
      "`iv_cegar`", "n 維盒的 Safe/Unsafe/Unknown 遞迴細分", "`iv_split_box`",
      "R1-01",
    ],
    ["`iv_leaf_volume`", "葉盒體積加總", "—", "R1-01"],
    [
      "`MPoly::new` / `constant` / `variable`", "多變量多項式建構", "—",
      "R3-05",
    ],
    ["`MPoly::scale` / `add` / `mul`", "多項式代數運算", "—", "R3-05"],
    [
      "`MPoly::normalize` / `near_equal` / `eval`", "正規化、等式核對與求值",
      "`c4_same_powers`", "R3-05",
    ],
    [
      "`sos_verify`", "SOS 平方和恆等式驗證", "`MPoly::mul`、`MPoly::add`",
      "R3-05",
    ],
    [
      "`psatz_verify`", "Positivstellensatz 蘊含／空集反證", "`MPoly`", "R3-05",
    ],
    [
      "`hoeffding_radius`", "有界損失的 Hoeffding 半徑", "—", "R3-08/09",
    ],
    [
      "`bonferroni_radius`", "m 個事件的 δ/m 同時化半徑", "`hoeffding_radius`",
      "R3-09",
    ],
    [
      "`empirical_bernstein_radius`", "經驗 Bernstein 半徑", "—", "R3-08/09",
    ],
    ["`dkw_radius`", "經驗 CDF 一致上界", "—", "R3-08"],
    [
      "`is_metzler` / `mat_nonneg`", "Metzler 與非負矩陣判定", "—", "R3-01/02、DSEM4",
    ],
    [
      "`discrete_comparison_bound`", "I+dtW 非負時的逐分量比較界", "`mat_nonneg`",
      "R3-01/02",
    ],
    [
      "`continuous_comparison_bound`", "e^{Wt} 保序的連續比較界", "`is_metzler`、`mat_exp`",
      "R3-01/02、DSEM4",
    ],
    [
      "`theorem_scm`", "SCM 觀測／干預／後門／反事實總定理", "`scm_*`",
      "SCM1–4",
    ],
    [
      "`theorem_two_sls`", "2SLS–Wald／Sargan／弱工具／HC0 總定理", "`two_stage_least_squares`、`wald_iv`",
      "2SLS1–5",
    ],
    [
      "`theorem_dsem`", "DSEM 結構／簡約／SCM／Kalman／do 總定理", "`dsem_*`",
      "DSEM1–5",
    ],
  ]
  for r in rows {
    t.add(r)
  }
  t
}

///|
/// 產生 `report4.md`：簡文、限制消解表、函式表、名詞 49–51 定理表。
pub fn render_report4() -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string("# RoB-Math 第四輪：限制打通與名詞 49–51\n\n")
  sb.write_string(
    "> 本檔由 `moon run cli -- report4` 產生；所有數字皆為執行結果。\n" +
    "> 形式：MoonBit 最新穩定工具鏈、RoB `vv0101v01/rob@0.1.0`。\n\n",
  )
  sb.write_string("## 1. 簡文\n\n")
  sb.write_string(
    "前三輪已把 45 個數學名詞落成可執行定義。第四輪做兩件事：第一，補上 49 SCM、50 2SLS、51 DSEM，" +
    "把結構方程、圖手術、工具變數投影與跨期展開 SCM 串成同一套可驗證語義；第二，不把工程限制包裝成數學不可能，" +
    "逐條以 k-歸納／一般歸納／反證／區間算術／SOS 與 Positivstellensatz／有限樣本不等式／比較原理消解。" +
    "真正不能消除的只有停機型不可判定邊界（R1-03）：對任意燃料 B 構造 B+1 步才停機的機器，有限判定器只能回 U。\n\n" +
    "實作上同時修正三個既有缺陷：2SLS 的結構殘差改為 y−Xβ（X̂ 只作投影）、Kalman 更新補成完整 Joseph 形式、" +
    "DSEM 展開補上 A·m0 初值；Zonotope 面積也由開放鞋帶改為精確行列式公式，並以 2^p 頂點凸包獨立核對。\n\n",
  )
  sb.write_string("## 2. 名詞 49–51：結構方程、2SLS、DSEM\n\n")
  let c4 = causal_theorems4(rf)
  let lim4 = limitation_resolutions4(rf)
  sb.write_string(table_extension_fn(c4).render())
  sb.write_string("\n## 3. 第 1–3 回合已知限制的打通\n\n")
  let t_lim = MdTable::new([
    "編號", "打通方法", "分類", "狀態", "執行見證", "裕度",
  ])
  let ext4 : Array[(String, Cert)] = []
  for item in c4 {
    ext4.push(item)
  }
  for row in lim4 {
    ext4.push((row.0, row.3))
    t_lim.add([
      row.0,
      row.1,
      row.2,
      if row.3.holds {
        "✓"
      } else {
        "✗"
      },
      row.3.note,
      fmt_fixed(row.3.slack, 6),
    ])
  }
  sb.write_string(t_lim.render())
  sb.write_string("\n## 4. 函式功用／依賴／相關定理\n\n")
  sb.write_string(table_functions4().render())
  sb.write_string("\n## 5. 全部第四輪定理（20 條）\n\n")
  sb.write_string(table_extension_fn(ext4).render())
  sb.write_string("\n## 6. 重現\n\n```bash\n")
  sb.write_string("export PATH=\"$HOME/.moon/bin:$PATH\"\n")
  sb.write_string("cd /home/user/robmath\n")
  sb.write_string("moon check --deny-warn\nmoon test\n")
  sb.write_string("moon run cli -- suite\n")
  sb.write_string("moon run cli -- causal49\n")
  sb.write_string("moon run cli -- limits4\n")
  sb.write_string("moon run cli -- report4 > report4.md\n")
  sb.write_string("moon run tools\n```\n")
  sb.to_string()
}
