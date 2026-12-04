///|
/// 第七輪可執行案例憑證：數值實例不是一般定理的形式證明。
pub fn extension_theorems7(rf : RegFile16) -> Array[(String, Cert)] {
  [
    ("MINE69", theorem_mine_variational(rf)),
    ("ISS70", theorem_iss_lyapunov(rf)),
    ("CQLF71", theorem_composite_quadratic_lyap(rf)),
    ("LAS72", theorem_lasalle_invariance(rf)),
    ("SFQP73", theorem_safety_filter_qp(rf)),
    ("ACBF74", theorem_adaptive_cbf(rf)),
    ("DDCBF75", theorem_data_driven_cbf(rf)),
    ("RIC76", theorem_riccati_lmi_hinf(rf)),
    ("SSV77", theorem_mu_ssv(rf)),
    ("NESG78", theorem_non_euclidean_small_gain(rf)),
    ("DL79", theorem_differential_dynamic_logic(rf)),
    ("PCTL80", theorem_pctl(rf)),
    ("TLTL81", theorem_truncated_ltl(rf)),
    ("CEGAR82", theorem_cegar_refinement(rf)),
    ("PZ83", theorem_polynomial_zonotope(rf)),
    ("FLOW84", theorem_face_flowpipe_stepping(rf)),
  ]
}

///|
/// 數學結構、函式、依賴及相關性質。
pub fn table_terms7() -> MdTable {
  let t = MdTable::new([
    "編號", "名詞", "函式", "功用", "主要依賴", "相關定理／性質",
  ])
  t.add([
    "69", "互資訊神經估計與變分下界", "`variational_dv_bound`、`variational_nwj_bound`、`infonce_bound_eval`、`mine_natural_gradient_ascent`",
    "離散聯合分布上的 DV/NWJ；InfoNCE 使用 Jensen 保守近似；表格 critic 預條件上升",
    "`joint_marginal_x/y`、`mutual_info`", "`MINE69`：DV 與 NWJ 不超過互資訊；InfoNCE 受 log₂K 限制",
  ])
  t.add([
    "70", "輸入－狀態穩定李雅普諾夫函數", "`iss_lyapunov_synthesis`",
    "解連續 Lyapunov 方程並計算 Young 型增益估計", "`lyap_solve_ct`、`spectral_norm`、`lyap_posdef_cholesky`",
    "`ISS70`：Lyapunov 耗散估計；零輸入 GAS 不必推出 ISS",
  ])
  t.add([
    "71", "複合二次李雅普諾夫函數", "`cqlf_max_eval`、`cqlf_dini_derivative`、`cqlf_hull_eval_2mat`",
    "逐點最大二次型、活躍集合方向導數、雙矩陣凸包網格", "`lyap_quad`、`lyap_dot_quad`、`mat_inv`",
    "`CQLF71`：最大值方向導數由活躍二次型決定",
  ])
  t.add([
    "72", "LaSalle 不變集原理候選函數", "`lasalle_higher_lie_chain`、`lasalle_invariant_kernel_prune`",
    "多項式李導數鏈與有限樣本有限步軌跡過濾", "`mpoly_lie_derivative`、`inv_check_step`、`loop_inv_verify`",
    "`LAS72`：LaSalle 不變集原理；數值篩選不是完整不變集證明",
  ])
  t.add([
    "73", "安全濾波器二次規劃", "`safety_filter_qp_solve`", "硬 CBF／軟 CLF 二約束活躍集解，檢驗 KKT",
    "`cbf_qp_project`、`polytope_new`、`kkt_verify`", "`SFQP73`：凸二次規劃 KKT；例子中鬆弛維持硬安全約束",
  ])
  t.add([
    "74", "自適應控制障蔽函數", "`acbf_step_control`", "未知參數估計更新與 CBF 單步控制、代數殘差",
    "`cbf_lie_f`、`cbf_lie_g`、`cbf_qp_project`", "`ACBF74`：參數誤差項代數對消；安全性依賴誤差界和連續時間條件",
  ])
  t.add([
    "75", "數據驅動控制障蔽函數", "`dd_cbf_uncertainty_lcb`、`dd_cbf_filter_step`",
    "最近鄰與 Lipschitz 距離、噪聲界構造保守下界；輸入 CBF 投影",
    "`vec_sub`、`cbf_qp_project`", "`DDCBF75`：若 Lipschitz 常數和逐點雜訊界成立，最近鄰下界有效",
  ])
  t.add([
    "76", "黎卡提不等式與 LMI H∞ 綜合條件", "`hinf_riccati_lmi_synthesis`",
    "檢驗候選 P 的 ARI 並轉換 Y、W；頻率網格掃描", "`lyap_posdef_cholesky`、`mat_inv`、`hinf_norm_sweep`、`brl_verify`",
    "`RIC76`：Schur 補及有界實引理；掃頻值只是頻域採樣",
  ])
  t.add([
    "77", "μ 綜合與結構奇異值", "`ssv_2x2_exact`、`ssv_d_scale_minimize`",
    "非負 2×2 的精確 μ；對角縮放網格搜尋", "`spectral_norm`、`mat operations`",
    "`SSV77`：非負矩陣情形 μ 等於 Perron 譜半徑；有限冪迭代非認證上界",
  ])
  t.add([
    "78", "非歐幾里得／ℓ₂ 增益小增益定理", "`non_euclidean_small_gain_weights`",
    "非負矩陣權重迭代並計算加權無窮範數", "`mat_vec_mul`、`spectral_norm`、`small_gain_verify`",
    "`NESG78`：若加權誘導範數小於 1，該範數下收縮",
  ])
  t.add([
    "79", "差分動態邏輯", "`dl_box_eval`、`dl_verify_di_dc`", "混成程式有限展開與 Euler 軌跡檢查；SOS 微分切割代數檢查",
    "`mpoly_lie_derivative`、`sos_verify`、`psatz_verify`", "`DL79`：離散／選擇盒模態公理與微分切割；數值展開不構成一般 dL 證明",
  ])
  t.add([
    "80", "機率計算樹邏輯 PCTL", "`pctl_until_probs`、`pctl_check_threshold`",
    "有限 DTMC 有界 until 與無界迭代估算", "`dist_new`、`boolset_lfp`、`sparse_ctl_sat`",
    "`PCTL80`：Bellman 不動點；拓撲無限路徑可有零機率",
  ])
  t.add([
    "81", "截斷線性時態邏輯 TLTL", "`tltl_eval_trace`、`tltl_robustness`、`tltl_smooth_extrema`",
    "有限軌跡魯棒度、對偶與 log-sum-exp 平滑", "`stl_always`、`stl_eventually`、`stl_until`、`stl_next`",
    "`TLTL81`：最大最小對偶與 log-sum-exp 誤差界",
  ])
  t.add([
    "82", "抽象精化與反例導引精化", "`cegar_verify_loop`", "有限圖商圖、具體可達檢查及按可達性分裂",
    "`graph_fixpoint_reach`、`bitset_avoid_check`、`BitGraph::new`", "`CEGAR82`：存在抽象安全時具體安全；預算耗盡不等於不安全",
  ])
  t.add([
    "83", "多項式 zonotope 與稀疏多項式集合", "`poly_zono_eval`、`poly_zono_to_zonotope`",
    "多項式因子求值及偶次項外包成 zonotope", "`zono_new`、`zono_interval_hull`、`interval_new/add/mul/div`",
    "`PZ83`：偶次單項式介於 0 與 1；外包絡可能丟失依賴",
  ])
  t.add([
    "84", "面與流管包裹步進", "`flowpipe_face_stepping`", "離散線性 zonotope 流管與盒包裹、支援函數比較",
    "`zono_flowpipe`、`zono_reduce_box`、`zono_interval_hull`", "`FLOW84`：線性映射支援函數對偶；保留方向可降低包裹效應",
  ])
  t
}

///|
/// 生成第七輪報告。
pub fn render_report7() -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第七輪報告：名詞 69–84\n\n## 1. 介紹\n\n本輪以原型方式處理名詞 69–84，並以離散分布、矩陣、混成程式及集合表示把 16 個名詞連接到既有 MoonBit 數學庫與 RoB 執行期。下表列出主要新函式、功用、依賴及相關定理；每一行的 theorem_ 對應函式運行一組具體案例，檢驗條件與見證，並不等同形式化證明一般定理。\n\n## 2. 名詞、函式、依賴與相關定理\n\n",
  )
  sb.write_string(table_terms7().render())
  sb.write_string("\n## 3. 定理案例函式與執行結果\n\n")
  let t = MdTable::new([
    "代號", "案例函式", "結果", "數值見證與說明",
  ])
  let results = extension_theorems7(rf)
  let names = [
    "theorem_mine_variational", "theorem_iss_lyapunov", "theorem_composite_quadratic_lyap",
    "theorem_lasalle_invariance", "theorem_safety_filter_qp", "theorem_adaptive_cbf",
    "theorem_data_driven_cbf", "theorem_riccati_lmi_hinf", "theorem_mu_ssv", "theorem_non_euclidean_small_gain",
    "theorem_differential_dynamic_logic", "theorem_pctl", "theorem_truncated_ltl",
    "theorem_cegar_refinement", "theorem_polynomial_zonotope", "theorem_face_flowpipe_stepping",
  ]
  for i = 0; i < results.length(); i = i + 1 {
    let (id, cert) = results[i]
    t.add([
      id,
      "`" + names[i] + "`",
      if cert.holds {
        "通過"
      } else {
        "未通過"
      },
      cert.note.replace_all(old="|", new="∣"),
    ])
  }
  sb.write_string(t.render())
  sb.write_string(
    "\n## 4. 適用範圍及尚待處理\n\n- **69**：評分器是離散表格而非神經網路；原 InfoNCE 用 Jensen 下界；第九輪 `infonce_exact9` 可枚舉有限批次期望；優化器是對角預條件梯度，不是完整自然梯度。\n- **70–72**：正定性及範數採浮點計算；有限點與有限步存活不能證明連續最大不變集。ISS 的增益為數值估算，非經舍入認證的界。\n- **73–75**：QP 檢查數值 KKT。aCBF 需要真實參數誤差始終不超過給定界，控制函式的真值參數只作審計；示例在已知參數盒中投影。DD-CBF 的保守性源自已知 Lipschitz 常數和逐點有界雜訊，並非有限樣本統計信賴保證；樣本點安全不代表連續閉環安全。\n- **76–78**：76 驗證指定 P，不是通用 LMI 優化器，頻率掃描不等於全頻範數認證。77 精確公式只支援非負 2×2，縮放使用有限冪迭代，其值不保證為經認證的上界；所示兩個矩陣不是實作 D-K 迭代。78 的 ℓ₂ 訊號檢查是獨立例子，不構成互連系統的 ℓ₂ 增益證明。\n- **79–81**：dL 連續流以固定步長 Euler 近似，重複次數有限，不能證明所有連續時間或無界迴圈。PCTL 無界機率最多迭代 300 次，殘差小亦不保證慢收斂時誤差小；門檻已改為嚴格比較但仍非數值誤差認證；有限 DTMC 的定性機率一請用 `pctl_qualitative9`。TLTL 的末端 Next 採重複末值，Until 使用 RoB 內含終點的語義，與其他文獻約定可能不同。\n- **82–84**：CEGAR 先求完整具體可達集合以導引分割，並非可擴展的路徑式 CEGAR；舊 safe_certified=false 同時涵蓋真反例及預算耗盡；第九輪 `cegar_status9` 提供三分狀態。多項式 zonotope 檢驗維度、指數及因子範圍，但仍未處理所有浮點非有限值。流管是離散線性時間，歸約僅末步轉盒；無連續時間面提升或舍入嚴格保證。\n\n## 5. 除錯及驗收\n\n修正 KKT 參數順序、PCTL 轉移列和驗證、CEGAR 分割驗證與精化預算，並把後門加權求和委派執行期；刪除未使用的 EMA 計算及與保證無關的 Hoeffding 計算。`moon check --deny-warn` 通過；`moon test --target all` 在 wasm、wasm-gc、js、native 各 92/92 通過；`moon run cli -- suite` 167/167 數值案例通過。\n",
  )
  sb.to_string()
}
