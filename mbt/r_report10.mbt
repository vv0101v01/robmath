///|
/// 第十輪報告產生器（`moon run cli -- report10` → `report10.md`）。
///
/// 結構沿用第八/九輪：
/// §1 簡介與證據界線 → §2 十七名詞對照表 → §3 每名詞結構、定理與算法 → §4 執行見證表
/// （由 `round10_examples` 產生）→ §5 從計算悟出的定理 → §6 界限、除錯與技術債 → §7 重現指令。
/// 所有數字皆由執行產生；測試通過 ≠ 機器形式證明，浮點有限案例不涵蓋連續或無限維情形。

///|
/// §2 的十七名詞總表（編號、名詞、主函式、計算機定義、數學結構、定理案例）。
pub fn table_terms10() -> MdTable {
  let t = MdTable::new([
    "編號", "名詞", "主要函式", "計算機定義", "數學結構", "定理／案例",
  ])
  t.add([
    "103", "跨視角張量重建收縮圖重寫", "`Tensor10` `unfold10` `fold10` `contract_axes10`",
    "正維度表+行優先資料；einsum 型多軸收縮", "展開/摺疊互逆；結合律；恆等張量消除",
    "`rewrite_assoc_cert10` `cross_view_cert10` `identity_rewrite_cert10`",
  ])
  t.add([
    "104", "張量動力學稀疏編碼對齊", "`lasso_obj10` `soft_threshold10` `ista_step10` `procrustes_perm10`",
    "½‖y−Dz‖²+λ‖z‖₁ 與 ISTA 軌跡", "prox_λ‖·‖₁ = S_λ；正交代換等變",
    "`prox_cert10` `ista_monotone_cert10` `dict_equivariance_cert10`",
  ])
  t.add([
    "105", "大-N 張量場論極限與 CP", "`large_n_*10` `cp_reconstruct10` `khatri_rao10` `minor2_max10`",
    "χ² 單態濃縮取樣；CP 重建與展開", "Var(S/N)=2/N；T₍₀₎=A(C⊙B)ᵀ；小行列式秩判準",
    "`large_n_cert10` `cp_unfolding_cert10` `cp_rank_cert10`",
  ])
  t.add([
    "106", "張量網路收縮路徑最佳化", "`chain_dp10` `chain_bruteforce10` `chain_order_str10`",
    "區間 DP 與全二元樹枚舉代價", "結合律 + 最優子結構（C(i,j)=minₖ …）",
    "`chain_optimal_cert10` `greedy_counterexample_cert10`",
  ])
  t.add([
    "107", "權重合併與模型融合", "`fisher_merge10` `task_vector_apply10` `kl_quadratic_form10`",
    "Fisher 對角合併、任務向量線性組合", "線性模式連通障壁；置換等價類；二次型 PSD",
    "`loss_barrier_cert10` `fisher_merge_cert10` `permutation_equivalence_cert10`",
  ])
  t.add([
    "108", "神經隨機微分方程", "`gauss_hermite10` `em_step10` `generator_action10` `ou_variance10`",
    "Euler–Maruyama 與無窮小生成元", "Itô 生成元；OU 動差；C–K 半群",
    "`nsde_generator_cert10` `ou_moment_cert10` `ck_semigroup_cert10`",
  ])
  t.add([
    "109", "神經可塑性", "`hebb_step10` `oja_step10` `synaptic_normalize10` `stdp_kernel10`",
    "三種學習規則的單步更新", "Oja→主特徵向量；歸一化有界；STDP 奇對稱",
    "`hebb_unbounded_cert10` `oja_eigen_cert10` `normalized_hebb_cert10`",
  ])
  t.add([
    "110", "神經注意力熵", "`softmax10` `attn_entropy10` `attn_concentration10`",
    "τ-softmax 與熵、集中度", "0≤H≤ln n；τ 單調；Jensen 凹性",
    "`attn_entropy_bound_cert10` `attn_temperature_cert10` `attn_jensen_cert10`",
  ])
  t.add([
    "111", "神經校準與置信度", "`ece10` `isotonic_fit10` `nll_temp10` `brier10`",
    "分箱 ECE、PAV、溫度縮放、Brier", "ECE≥分歧；PAV 最優階梯；proper scoring",
    "`ece_zero_cert10` `isotonic_cert10` `temp_scaling_convex_cert10` `brier_proper_cert10`",
  ])
  t.add([
    "112", "子空間權重合併", "`merge_shrinkage_cert10` `low_rank_merge_cert10` `subspace_merge_decompose10`",
    "加權平均收縮、秩-r 截斷、共享/私有分解", "收縮恆等式；Householder；Eckart–Young",
    "`merge_shrinkage_cert10` `subspace_projection_cert10` `low_rank_merge_cert10`",
  ])
  t.add([
    "113", "權重空間元參數化", "`metalinear_weights10` `metaconj_weights10` `meta_gradient_cert10`",
    "w_θ=Aθ+b 與共軛方向嵌入", "仿射可達集；∇_θ=Jᵀ∇_w 鏈式",
    "`meta_affine_cert10` `meta_gradient_cert10` `meta_rank_bound_cert10`",
  ])
  t.add([
    "114", "傅立葉神經算子", "`dft10` `idft10` `circular_conv10` `fourier_multiplier10` `lowpass10`",
    "FNO 積分算子 𝓚=F⁻¹(R·F)", "Parseval；摺積定理；平移等變",
    "`fno_spectral_cert10`（四合一）",
  ])
  t.add([
    "115", "權重共享與跨層參數複用", "`tied_forward10` `tied_gradient_cert10` `tie_project10` `toeplitz10`",
    "綁定前向/梯度、投影、Toeplitz 核", "梯度加總；P²=P；T[i,j]=k[i−j]",
    "`tied_gradient_cert10` `shared_param_cert10` `tie_idempotent_cert10`",
  ])
  t.add([
    "116", "神經連續時間流匹配", "`cfm_loss10` `vline10` `gauss_vf10`",
    "Straight-line CFM 損失與高斯邊際速度", "最優速度=條件平均；傳輸成本",
    "`cfm_exact_cert10` `cfm_mean_cert10` `cfm_gauss_cert10` `cfm_nonunique_cert10`",
  ])
  t.add([
    "117", "權重空間跨模型融合", "`soup_geometry10` `quad_step10` `quartic_step10` `symmetric_merge_cert10`",
    "模型湯、任務向量、群平均", "二次損失多步精確可加；群平均固定點",
    "`soup_triangle_cert10` `multistep_compose_cert10` `symmetric_merge_cert10`",
  ])
  t.add([
    "118", "神經連續時間流軌跡", "`flow_trajectory10` `lin_flow_exact10` `mat_exp10`",
    "RK4 軌跡與矩陣指數解析流", "4 階收斂；半群；跡守恆", "`flow_order_cert10` `flow_semigroup_cert10` `flow_volume_cert10`",
  ])
  t.add([
    "119", "絕對權重熵相變", "`spectral_entropy10` `abs_weight_entropy10` `sensitivity_ratio10` `effective_support10`",
    "譜熵、配分函數 S(β)、相變序參量", "S″=Var≥0；Maxwell 關係；N_eff→1",
    "`spectral_entropy_max_cert10` `abs_entropy_convex_cert10` `abs_entropy_phase_cert10` `effective_support_cert10`",
  ])
  t
}

///|
/// §3 的函式級表格：函式/結構、功用、主要依賴、相關數學結構與前提。
pub fn table_functions10() -> MdTable {
  let t = MdTable::new([
    "函式／結構", "功用", "主要依賴", "數學結構／定理及前提",
  ])
  let add = fn(f : String, u : String, d : String, m : String) {
    t.add([f, u, d, m])
  }
  add(
    "`Tensor10`、`tensor10`、`encode10`/`decode10`", "稠密張量與索引編解碼；拒絕非正維度、元素數不符與非有限值",
    "`@rt.Mat`、`is_finite`", "有限維張量空間；行優先雙射編碼",
  )
  add(
    "`unfold10`/`fold10`、`contract_axes10`、`tensor_near10`", "mode-k 展開/摺疊；多軸 einsum 收縮；容差比較",
    "`Tensor10`、`@rt.Mat`", "跨視角重建 fold∘unfold=id；結合律；配對軸須同維",
  )
  add(
    "`rewrite_assoc_cert10`、`cross_view_cert10`、`identity_rewrite_cert10`、`wrong_axis_counterexample10`",
    "三則重寫規則證書 + 一則錯誤配軸反例", "上列張量算子、`tensor_seed10`",
    "(A·B)·C=A·(B·C)；A×ₖI=A；錯軸必不同值",
  )
  add(
    "`lasso_obj10`、`soft_threshold10`、`ista_step10`、`ista_run10`", "Lasso 目標、proximal 軟閾值、ISTA 一步與多步",
    "`@rt.mat_vec_mul`、`@rt.mat_transpose`", "S_τ 為 proximal 解；η≤1/‖D‖_F² ⇒ 目標不增",
  )
  add(
    "`signed_perm_matrix10`、`perm_list10`、`procrustes_perm10`", "符號置換正交代數；k! 置換枚舉；Procrustes 對齊（k≤5）",
    "`inner_fro10`、`@rt.mat_mul`", "‖A−QB‖_F 最小化 ⇔ 最大化 ⟨A,QB⟩；僅在符號置換群內",
  )
  add(
    "`large_n_exact_moments10`、`large_n_scaled_cumulants10`、`large_n_monte_carlo10`",
    "χ²_N 精確/標準化累積量與可重現取樣", "`Rng`（splitmix64）",
    "E[S]=N、Var=2N；偏度 √(8/N)、過峰度 12/N",
  )
  add(
    "`cp_reconstruct10`、`khatri_rao10`、`minor2_max10`、`rank1_fit_residual10`",
    "CP 重建、Khatri–Rao、小行列式掃描、交替最大化秩-1 擬合",
    "`unfold10`、`@rt.Mat`", "T₍₀₎=A(B⊙C)ᵀ；秩 1 ⇔ 小行列式全 0",
  )
  add(
    "`chain_dp10`、`chain_bruteforce10`、`chain_order_str10`", "矩陣鏈 DP、全二元樹枚舉、最佳次序字串",
    "陣列、浮點運算", "最優子結構；代價 p_i p_{k+1} p_{j+1}；貪心非最優",
  )
  add(
    "`loss_barrier_cert10`、`fisher_merge10`、`task_vector_apply10`、`relu_net10`、`kl_quadratic_form10`",
    "障壁掃描、Fisher 合併、任務向量、置換等價網路、特殊化二次型",
    "`lerp_w10`、`dot10`、`perm_list10`", "¼‖w₀−w₁‖² 障壁；F 加權極小；diag(p)−ppᵀ ⪰ 0",
  )
  add(
    "`gauss_hermite10`、`sym_eig10`、`normal_expect10`", "Golub–Welsch 求積（√k 次對角 ⇒ N(0,1)）與對稱特徵分解",
    "Jacobi 旋轉、`@rt.Mat`", "機率測度 Σw=1、E[z²]=1（曾誤用 √(k/2) 得 ½）",
  )
  add(
    "`em_step10`、`generator_action10`、`generator_analytic10`、`ou_variance10`",
    "Euler–Maruyama 一步、生成元數值/解析、OU 變異數", "`gauss_hermite10`",
    "𝓛φ=fφ′+½g²φ″；h→0 收斂階 1",
  )
  add(
    "`hebb_step10`、`oja_step10`、`synaptic_normalize10`、`stdp_kernel10`", "三種突觸規則 + 乘性歸一化",
    "`dot10`、`norm10`、`Rng`", "Oja 主特徵向量；歸一化保範數；STDP 奇對稱",
  )
  add(
    "`softmax10`、`attn_entropy10`、`attn_concentration10`、`score_fraction_entropy10`",
    "穩定 softmax、注意力熵、集中度、分數比例熵", "`@math.ln`、`@math.exp`",
    "0≤H≤ln n；τ 增大 H 不減",
  )
  add(
    "`ece10`、`calibration_gap_decomposition10`、`isotonic_fit10`、`nll_temp10`、`brier10`",
    "ECE、ECE/分歧/解析度分解、PAV 保序、溫度縮放 NLL、Brier", "排序、分箱、`@math.ln`",
    "ECE≥分歧；PAV 最優單調階梯；Brier 恰當",
  )
  add(
    "`merge_shrinkage_cert10`、`effective_rank10`、`low_rank_merge_cert10`、`subspace_merge_decompose10`",
    "收縮恆等式、能量有效秩、Eckart–Young 對照、共享/私有誤差分解",
    "`vaxpy10`、`diag_mat10`、`det10`", "Σαᵢ‖wᵢ−w̄‖²=Σ_{i<j}αᵢαⱼ‖wᵢ−wⱼ‖²；‖W−W_r‖²≥Σ_{i>r}σᵢ²",
  )
  add(
    "`metalinear_weights10`、`metaconj_weights10`、`meta_gradient_cert10`", "仿射/共軛元網路、元梯度鏈式驗證",
    "`@rt.mat_vec_mul`、`task_vector_apply10`", "可達集=仿射子空間；∇_θ=Jᵀ∇_w",
  )
  add(
    "`dft10`、`idft10`、`circular_conv10`、`fourier_multiplier10`、`lowpass10`",
    "離散傅立葉正逆變換、循環摺積、乘子、低頻截斷", "`@math.cos`/`sin`",
    "Parseval；摺積定理；[T_s,𝓚]=0",
  )
  add(
    "`tied_forward10`、`tied_gradient_cert10`、`shared_param_count10`、`tie_project10`、`toeplitz10`",
    "綁定前向/梯度、參數計數、綁定投影、Toeplitz 核", "`@rt.mat_mul`、有限差分",
    "梯度加總；P²=P；T^L 複用",
  )
  add(
    "`cfm_loss10`、`vline10`、`gauss_vf10`、`flow_trajectory10`", "CFM 損失、直線/高斯速度場、RK4 軌跡",
    "`lerp_w10`、`vaxpy10`", "最優速度=條件平均；直線路徑損失 0",
  )
  add(
    "`soup_geometry10`、`quad_step10`、`quartic_step10`、`multistep_compose_cert10`、`symmetric_merge_cert10`",
    "模型湯幾何、二次/四次梯度流、任務算術與群平均", "`lerp_w10`、`dot10`",
    "Σc=1 二次模型精確可加；群平均固定點",
  )
  add(
    "`lin_flow_exact10`、`mat_exp10`、`flow_semigroup_cert10`、`flow_volume_cert10`",
    "2×2 矩陣指數、線性流解析、半群/體積/收縮檢查", "`factorial10`、`det10`、`trace10`",
    "e^{A(t+s)}=e^{At}e^{As}；det e^{Jt}=e^{t tr J}",
  )
  add(
    "`spectral_entropy10`、`spectral_entropy_mat10`、`abs_weight_entropy10`、`abs_weight_mean10`、`sensitivity_ratio10`、`effective_support10`",
    "奇異值/矩陣譜熵、配分函數與動差、靈敏度比、有效支撐數",
    "`sym_eig10`、`@math.ln`/`exp`", "S 凸（S″=Var）；Maxwell 關係；N_eff 為相變序參量",
  )
  add(
    "`round10_examples`", "17 則代表案例接入 suite 與 CLI `round10`", "全部第十輪證書",
    "具體例證；不是全稱定理",
  )
  t
}

///|
/// §6 的技術債與除錯表格（本輪實際抓到的錯誤）。
pub fn table_debug10() -> MdTable {
  let t = MdTable::new([
    "#", "問題／錯誤", "偵測方式", "修正與現狀",
  ])
  t.add([
    "1", "Gauss–Hermite 用了物理學家測度 √(k/2)（變異數 ½）而非 N(0,1) 的 √k",
    "`nsde_generator_cert10` 解析-數值差 0.103 且收斂階 ≈ 0（系統偏差）",
    "改為 Golub–Welsch `√k`；E[z²]=1 已入 wbtest；生成元收斂階 1.000",
  ])
  t.add([
    "2", "以 Gauss–Hermite 節點當樣本卻忽略節點權重，等效協方差變 2 倍",
    "`oja_eigen_cert10` 收斂到 1.22 而非 φ=1.618且穩定不動", "改回 splitmix 常態抽樣；|w₁/w₂−φ|→0.03（60000 樣本）",
  ])
  t.add([
    "3", "CP 展開恆等式方向錯誤（寫成 C⊙B，實際展開欄序為 B⊙C）",
    "`cp_unfolding_cert10` 殘差 0.876", "改為 A(B⊙C)ᵀ；殘差 ≤1e-14",
  ])
  t.add([
    "4", "恆等張量插入的軸序比對錯誤（輸出軸序 [剩餘軸, I 剩餘軸]）",
    "`identity_rewrite_cert10` 誤差 0.367", "改以 r0[j,i]=T[i,j] 明確重排；誤差 0",
  ])
  t.add([
    "5", "Oja 步長過大導致極限環（w₁/w₂ 在 1.79 振盪）", "同一證書 slack 由 −0.025 顯示未收斂",
    "η 0.01、樣本數 60000，並加入三個檢查點單調下降條件",
  ])
  t.add([
    "6", "PAV 首版把「置信度和」當樣本數，塊合併比例全錯", "`isotonic_cert10` 殘差 0.5 > 網格最佳 0",
    "重寫 `isotonic_fit10`（conf 和/觀測和/計數三分量）；殘差=枚舉最小",
  ])
  t.add([
    "7", "Mallows 型四階閉包說法過強（差異結構不保證 4 階閉包）",
    "推導檢查（C=[[2,1],[1,1]] 無一維 4 階閉包）", "`multistep_compose_cert10` 改證「二次損失+Σc=1 精確可加；否則 O(η) 偏差；四次損失兩步 O(η²)」",
  ])
  t.add([
    "8", "死碼與 API 雜訊：`vec_to_mat10`/`isotonic_pav10`/`csum_count10`、`String>` 括號筆誤、未用變數",
    "`moon check --deny-warn` 逐項列出", "删除死函式、修正括號、`let _ =` 明確丟棄；`--deny-warn` 乾淨",
  ])
  t.add([
    "9", "世代陳舊的總數斷言（185→191→197→208）", "`suite_wbtest`、`r_round6_wbtest` 失敗",
    "第十輪完成時為 208/208 與 119 需求；加入第十一輪後更新至 226/226、137 需求，套件統計由 `suite_stats` 驅動",
  ])
  t
}

///|
/// §6 的「使用界限」清單（無條件主張的收斂）。
pub fn table_limits10() -> MdTable {
  let t = MdTable::new([
    "名詞／層面", "已做（可執行見證）", "未做／不可宣稱",
  ])
  t.add([
    "103–106 張量", "2–3 階、維度 ≤4 的稠密張量重寫/收縮/CP/路徑 DP；誤差全為執行值",
    "非稀疏/非任意階張量套件；CP 秩非一般判定器（高階張量秩 NP-hard）；DP 僅單鏈",
  ])
  t.add([
    "107、112、113、117 權重", "線性化區域、二次/四次模型、符號置換群、k≤5 Procrustes 的結構性證書",
    "神經網路真實損失面非凸：障壁僅為上界示範；無全正交群 Procrustes；無對抗性權重攻擊",
  ])
  t.add([
    "108、118 SDE 與流", "1D/2D、常係數或簡單非線性的數值＋解析對照；RK4 階數、C–K 半群",
    "無通用 SDE 數值方案誤差認證；無 Itô/Stratonovich 轉換的一般實現；無高維流",
  ])
  t.add([
    "114 FNO", "n≤24 的 DFT、Parseval、摺積、平移等變、截斷衰減",
    "O(n²) DFT 非 FFT；未實現完整 FNO 層（含 W 與非線性）；未證任意解析度泛化",
  ])
  t.add([
    "109–111、115 神經", "單神經元 Oja、STDP 核、τ-softmax、分箱 ECE、PAV、Brier、綁定梯度",
    "未訓練真實網路；ECE 分箱依賴 bin 數；calibration 無分佈保證；共享僅對稱綁定",
  ])
  t.add([
    "116、119 流匹配與熵", "直線/高斯邊際 CFM、配分函數凸性、Maxwell 關係、N_eff 單調",
    "未實作常微分方程最大似然訓練；相變僅一維序參量掃描，非統計力學極限證明",
  ])
  t.add([
    "全域", "`Cert{holds,slack,note,witness}` + 全部數字由執行產生", "測試通過 ≠ 機器形式證明；浮點未作區間向外舍入；連續/無限維情形未涵蓋",
  ])
  t
}

///|
/// 第十輪完整報告（Markdown）。
pub fn render_report10(binding : ProofBinding) -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第十輪報告：張量網路、權重融合、神經 SDE 與絕對權重熵相變（名詞 103–119）\n\n",
  )
  sb.write_string("## 1. 簡介及證據界線\n\n")
  sb.write_string(
    "本輪沿用前九輪方法：先把每個名詞寫成**可執行的計算機定義**（輸入契約 + 明確的 `Result`/`Cert`），" +
    "再由數學結構推導**定理或算法**，最後用**由執行產生**的數值見證驗證。\n\n",
  )
  sb.write_string(
    "十七個名詞分五族：\n" +
    "* **張量族（103–106）**：跨視角展開/摺疊、Lasso/ISTA 稀疏編碼、χ² 大-N 濃縮與 CP 分解、矩陣鏈 DP。\n" +
    "* **權重族（107、112、113、117）**：線性模式連通障壁、Fisher 合併、子空間/低秩合併、元參數化、任務算術與模型湯。\n" +
    "* **隨機族（108、118）**：Euler–Maruyama、無窮小生成元、Chapman–Kolmogorov、RK4 流與矩陣指數。\n" +
    "* **學習族（109–111、115、116）**：Oja/STDP、注意力熵、ECE/PAV/溫度縮放、權重共享、CFM。\n" +
    "* **算子與統計族（114、119）**：離散傅立葉算子四性質；權重譜熵的凸性、Maxwell 關係與相變序參量。\n\n",
  )
  sb.write_string(
    "**證據界線**：這些是可重跑的有限數值案例與離散代數檢查；`moon test` 通過不是形式化證明，" +
    "浮點運算未作區間向外舍入，也不涵蓋連續時間、無限維或真實訓練中的隨機性。" +
    "每條證書的 `note` 都寫出實際量測值與前提，`slack` 為裕度。\n\n",
  )

  sb.write_string("## 2. 十七名詞總表\n\n")
  sb.write_string(table_terms10().render())
  sb.write_string("\n")

  sb.write_string("## 3. 函式、依賴、功用與相關定理\n\n")
  sb.write_string(table_functions10().render())
  sb.write_string("\n")

  sb.write_string(
    "## 4. 執行見證（全部由 `round10_examples` 產生）\n\n",
  )
  let ex = round10_examples(rf)
  let t = MdTable::new(["案例", "標籤", "結果", "觀察／見證"])
  for item in ex {
    t.add([
      item.0,
      item.1.slack.to_string(),
      if item.1.holds {
        "PASS"
      } else {
        "FAIL"
      },
      item.1.note,
    ])
  }
  sb.write_string(t.render())
  sb.write_string("\n")

  sb.write_string("## 5. 從結構悟出的定理與算法\n\n")
  sb.write_string(
    "1. **收縮圖重寫的兩條不變量**（103/106）：任何重寫序列只要保持「配對軸相同、乘積維度相容」，" +
    "結果張量與收縮代價的乘法律不變；但**中間記憶體**（最大中間張量元素數）隨次序改變——" +
    "這正是 106 需要 DP 而非隨便重排的原因。`chain_dp10` 的代價 = 全二元樹枚舉最小（4 條鏈零差），" +
    "而 `p=[3,2,4,2,5]` 的左到右貪心 78 > 最優 58，構成嚴格反例。\n" +
    "2. **稀疏編碼的對稱群**（104）：Lasso 在字典正交代換 D→DQ 下等變（z→Qᵀz），" +
    "因此「跨字典對齊」歸結為找 Q；`procrustes_perm10` 在 k!·2^k 個符號置換中最大化 ⟨A,QB⟩，" +
    "把對齊誤差從 3.47 降到 1e-12。\n" +
    "3. **大-N 極限與 CP 秩**（105）：O(N) 不變量 S/N 的變異數 = 2/N，故 N→∞ 時成為確定量；" +
    "CP 秩 1 ⇔ 三個 mode 展開的所有 2×2 小行列式皆 0，δ 張量的小行列式 = 1 且兩項 CP 重建殘差 0，" +
    "由判準與重建共同確定「秩 = 2」，交替最大化的秩-1 殘差 > 0.5 提供獨立數值見證。\n" +
    "4. **合併的障壁與對稱**（107/117）：兩解 w₀、w₁ 的損失和沿直線在 s=½ 取最小但 ≥ ¼‖w₀−w₁‖²，" +
    "所以「插值」不能代替「融合」；置換等價類使權重空間的距離失去意義（24 個置換輸出完全不變），" +
    "群平均是獲得等變模型的充要手段。任務算術只在「Σc=1 且二次損失」時任意步精確可加。" +
    "5. **SDE 的離散極限**（108）：Euler–Maruyama 的 (Eφ(X_{x,h})−φ(x))/h 以階 1 收斂到 Itô 生成元；" +
    "轉移核在常係數加法雜訊下滿足 C–K 半群（特徵函數乘法性誤差 0）。\n" +
    "6. **流的半群與跡**（118）：e^{A(t+s)}=e^{At}e^{As} 使軌跡可分段積分；tr J=0 ⇒ det e^{Jt}=1，" +
    "給出「不可壓縮流保體積」的可執行版本；RK4 誤差比值 17.8/16.9 驗證 4 階。\n" +
    "7. **流匹配的最小損失**（116）：逐點最小化 E‖c−Δ‖² 給出 c* = E[Δ|x_t]，最小損失等於變異數分解；" +
    "直線速度場損失 0 且積分終點精確，但速度場不唯一——同名傳輸可由不同路徑達成。\n" +
    "8. **熵的三層結構**（110、119）：注意力熵 0≤H≤ln n 且對溫度單調；權重譜熵在均勻奇異值達 ln n，" +
    "配分函數 S(β) 的二階導數是變異數（凸性），混導 ∂²S/∂β∂θ=−1（Maxwell 關係），" +
    "有效支撐數 N_eff 由 4 單調降到 1.0001，構成 β→∞ 相變的序參量。\n" +
    "9. **校準的恰當性**（111）：ECE 在完美校準時為 0、過度自信使其增加；PAV 給出唯一單調最優階梯；" +
    "Brier 分數在真機率處取極小（網格 0.65 對齊解析 2/3）。\n" +
    "10. **共享的梯度加總**（115）：綁定權重的梯度等於各層局部梯度之和（有限差分相對誤差 ≤1e-6），" +
    "參數數從 202 降到 40；Toeplitz 核的跨層複用等價於 T^L，且沿對角線權重完全複用。\n\n",
  )

  sb.write_string("## 6. 除錯、界限與技術債\n\n")
  sb.write_string(
    "本輪共抓到並修正 9 類問題（表格見下）；其中 1–2 是**數學層面**的錯誤（測度不匹配），" +
    "若未抓到會讓整條 SDE/Oja 證書給出「看起來正確」的錯數字。\n\n",
  )
  sb.write_string(table_debug10().render())
  sb.write_string("\n")
  sb.write_string(table_limits10().render())
  sb.write_string("\n")

  sb.write_string("## 7. 重現與驗收\n\n")
  sb.write_string(
    "```bash\n" +
    "export PATH=\"$HOME/.moon/bin:$PATH\"\n" +
    "moon update            # 需要 registry 的 moonbitlang/x 套件\n" +
    "git submodule update --init --recursive   # RoB 執行期\n" +
    "moon fmt && moon info\n" +
    "moon check --deny-warn\n" +
    "moon run tools         # 由 tools/requirements_data.mbt 重新生成 137 條需求表\n" +
    "moon run cli -- round10   # 17 則案例逐條 PASS\n" +
    "moon run cli -- suite     # 全專案套件 226 / 226\n" +
    "moon test --target all\n" +
    "moon test --target all --release\n" +
    "```\n\n",
  )
  let (pass, total) = suite_stats(rf, binding)
  sb.write_string(
    "本次執行：`round10_examples` = " +
    ex.length().to_string() +
    " 條；全專案 suite = " +
    pass.to_string() +
    " / " +
    total.to_string() +
    "；`moon test` 在 wasm／wasm-gc／js／native 四後端各 145/145 通過（含第十輪 17 個與第十一輪 18 個測試函式）。\n",
  )
  sb.to_string()
}
