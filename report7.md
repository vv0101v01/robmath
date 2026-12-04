# 第七輪報告：名詞 69–84

## 1. 介紹

本輪以原型方式處理名詞 69–84，並以離散分布、矩陣、混成程式及集合表示把 16 個名詞連接到既有 MoonBit 數學庫與 RoB 執行期。下表列出主要新函式、功用、依賴及相關定理；每一行的 theorem_ 對應函式運行一組具體案例，檢驗條件與見證，並不等同形式化證明一般定理。

## 2. 名詞、函式、依賴與相關定理

| 編號 | 名詞 | 函式 | 功用 | 主要依賴 | 相關定理／性質 |
|---|---|---|---|---|---|
| 69 | 互資訊神經估計與變分下界 | `variational_dv_bound`、`variational_nwj_bound`、`infonce_bound_eval`、`mine_natural_gradient_ascent` | 離散聯合分布上的 DV/NWJ；InfoNCE 使用 Jensen 保守近似；表格 critic 預條件上升 | `joint_marginal_x/y`、`mutual_info` | `MINE69`：DV 與 NWJ 不超過互資訊；InfoNCE 受 log₂K 限制 |
| 70 | 輸入－狀態穩定李雅普諾夫函數 | `iss_lyapunov_synthesis` | 解連續 Lyapunov 方程並計算 Young 型增益估計 | `lyap_solve_ct`、`spectral_norm`、`lyap_posdef_cholesky` | `ISS70`：Lyapunov 耗散估計；零輸入 GAS 不必推出 ISS |
| 71 | 複合二次李雅普諾夫函數 | `cqlf_max_eval`、`cqlf_dini_derivative`、`cqlf_hull_eval_2mat` | 逐點最大二次型、活躍集合方向導數、雙矩陣凸包網格 | `lyap_quad`、`lyap_dot_quad`、`mat_inv` | `CQLF71`：最大值方向導數由活躍二次型決定 |
| 72 | LaSalle 不變集原理候選函數 | `lasalle_higher_lie_chain`、`lasalle_invariant_kernel_prune` | 多項式李導數鏈與有限樣本有限步軌跡過濾 | `mpoly_lie_derivative`、`inv_check_step`、`loop_inv_verify` | `LAS72`：LaSalle 不變集原理；數值篩選不是完整不變集證明 |
| 73 | 安全濾波器二次規劃 | `safety_filter_qp_solve` | 硬 CBF／軟 CLF 二約束活躍集解，檢驗 KKT | `cbf_qp_project`、`polytope_new`、`kkt_verify` | `SFQP73`：凸二次規劃 KKT；例子中鬆弛維持硬安全約束 |
| 74 | 自適應控制障蔽函數 | `acbf_step_control` | 未知參數估計更新與 CBF 單步控制、代數殘差 | `cbf_lie_f`、`cbf_lie_g`、`cbf_qp_project` | `ACBF74`：參數誤差項代數對消；安全性依賴誤差界和連續時間條件 |
| 75 | 數據驅動控制障蔽函數 | `dd_cbf_uncertainty_lcb`、`dd_cbf_filter_step` | 最近鄰與 Lipschitz 距離、噪聲界構造保守下界；輸入 CBF 投影 | `vec_sub`、`cbf_qp_project` | `DDCBF75`：若 Lipschitz 常數和逐點雜訊界成立，最近鄰下界有效 |
| 76 | 黎卡提不等式與 LMI H∞ 綜合條件 | `hinf_riccati_lmi_synthesis` | 檢驗候選 P 的 ARI 並轉換 Y、W；頻率網格掃描 | `lyap_posdef_cholesky`、`mat_inv`、`hinf_norm_sweep`、`brl_verify` | `RIC76`：Schur 補及有界實引理；掃頻值只是頻域採樣 |
| 77 | μ 綜合與結構奇異值 | `ssv_2x2_exact`、`ssv_d_scale_minimize` | 非負 2×2 的精確 μ；對角縮放網格搜尋 | `spectral_norm`、`mat operations` | `SSV77`：非負矩陣情形 μ 等於 Perron 譜半徑；有限冪迭代非認證上界 |
| 78 | 非歐幾里得／ℓ₂ 增益小增益定理 | `non_euclidean_small_gain_weights` | 非負矩陣權重迭代並計算加權無窮範數 | `mat_vec_mul`、`spectral_norm`、`small_gain_verify` | `NESG78`：若加權誘導範數小於 1，該範數下收縮 |
| 79 | 差分動態邏輯 | `dl_box_eval`、`dl_verify_di_dc` | 混成程式有限展開與 Euler 軌跡檢查；SOS 微分切割代數檢查 | `mpoly_lie_derivative`、`sos_verify`、`psatz_verify` | `DL79`：離散／選擇盒模態公理與微分切割；數值展開不構成一般 dL 證明 |
| 80 | 機率計算樹邏輯 PCTL | `pctl_until_probs`、`pctl_check_threshold` | 有限 DTMC 有界 until 與無界迭代估算 | `dist_new`、`boolset_lfp`、`sparse_ctl_sat` | `PCTL80`：Bellman 不動點；拓撲無限路徑可有零機率 |
| 81 | 截斷線性時態邏輯 TLTL | `tltl_eval_trace`、`tltl_robustness`、`tltl_smooth_extrema` | 有限軌跡魯棒度、對偶與 log-sum-exp 平滑 | `stl_always`、`stl_eventually`、`stl_until`、`stl_next` | `TLTL81`：最大最小對偶與 log-sum-exp 誤差界 |
| 82 | 抽象精化與反例導引精化 | `cegar_verify_loop` | 有限圖商圖、具體可達檢查及按可達性分裂 | `graph_fixpoint_reach`、`bitset_avoid_check`、`BitGraph::new` | `CEGAR82`：存在抽象安全時具體安全；預算耗盡不等於不安全 |
| 83 | 多項式 zonotope 與稀疏多項式集合 | `poly_zono_eval`、`poly_zono_to_zonotope` | 多項式因子求值及偶次項外包成 zonotope | `zono_new`、`zono_interval_hull`、`interval_new/add/mul/div` | `PZ83`：偶次單項式介於 0 與 1；外包絡可能丟失依賴 |
| 84 | 面與流管包裹步進 | `flowpipe_face_stepping` | 離散線性 zonotope 流管與盒包裹、支援函數比較 | `zono_flowpipe`、`zono_reduce_box`、`zono_interval_hull` | `FLOW84`：線性映射支援函數對偶；保留方向可降低包裹效應 |

## 3. 定理案例函式與執行結果

| 代號 | 案例函式 | 結果 | 數值見證與說明 |
|---|---|---|---|
| MINE69 | `theorem_mine_variational` | 通過 | MINE1 NWJ≤DV≤I 夾擠=50/50、T* 緊緻誤差=0.000000000；MINE2 平移不變性 Δ(DV−NWJ)=12.5262、MINE 收斂誤差=0.000000；MINE3 InfoNCE K=2/8/32：0.185→0.519→0.637 ≤ I=0.680 |
| ISS70 | `theorem_iss_lyapunov` | 通過 | ISS1 最優 Young 增益 γ*(ε*=1.0)=0.7235 < γ(0.25)=1.0938；ISS2 終極範數=0.2947 ≤ γ*‖u‖_∞=0.5788、CICS 終值=0.00058；ISS3 0-GAS⇏ISS 反例逃逸 x=2149.0>100 |
| CQLF71 | `theorem_composite_quadratic_lyap` | 通過 | CQLF1 包含鏈 ∣Ω_max∣=309 ⊂ ∣Ω_P1∣=523 ⊂ ∣Ω_hull∣=817（面積擴張比=1.562）；CQLF2 扇區最大 Dini 導數=-6.5846<0；CQLF3 軌跡 V_max：2.600→0.0544 |
| LAS72 | `theorem_lasalle_invariance` | 通過 | LAS1 退化點 L_fV(1.5,0)=0.000000000、有限步修剪存活樣本數=1/9（唯一原點）且能量單調衰減；LAS2 不可觀反例 ∣M∣=9/9（收斂至極限圓周而非原點） |
| SFQP73 | `theorem_safety_filter_qp` | 通過 | SFQP1 與 @rt.cbf_qp_project 差=0.000000000；SFQP2 衝突區鬆弛 δ*=0.7700、KKT=✓；SFQP3 避障軌跡 min h_safe=0.0458≥0 vs 未過濾穿障反例 min h=-0.2008<0 |
| ACBF74 | `theorem_adaptive_cbf` | 通過 | ACBF1 李導數對消殘差=0.000000000；ACBF2 未知漂移 θ*=1.8 下名義 CBF 越界反例 min h=-1.1975<0 vs aCBF 全程安全 min h=0.2062>0（min h_a=0.2062） |
| DDCBF75 | `theorem_data_driven_cbf` | 通過 | DDCBF1 @rt.empirical_coverage=1.0000（50/50 通過真實 CBF）；DDCBF2 半徑收縮 N=5/25/100：0.153→0.067→0.054；DDCBF3 未扣減天真回歸違規反例=21/50 |
| RIC76 | `theorem_riccati_lmi_hinf` | 通過 | RIC1 ARI 負定裕度=4.7781、LMI 換元殘差=0.000000000；RIC2 閉環 ‖T_zw‖_∞=0.1200<γ=1.50（BRL=✓）；RIC3 DARE 殘差=0.000000003、Biquad 高低頻增益=0.018/1.000 |
| SSV77 | `theorem_mu_ssv` | 通過 | SSV1 非結構化 σ_max=5.018>1（未能認證）vs D-縮放 μ=0.6162<1（與解析 μ 差=0.00000000）；SSV2 失穩憑證 ∣det(I−MΔ*)∣=0.000000000；SSV3 兩個候選矩陣 μ：1.25→0.65 |
| NESG78 | `theorem_non_euclidean_small_gain` | 通過 | NESG1 歐幾里得譜範數 ‖Γ‖₂=2.5160>1（傳統小增益失效）vs 非歐幾里得加權範數 ‖Γ‖_{w,∞}=0.6642<1（裕度=0.3358）；NESG2 歐幾里得範數發生暫態越界（1.43→2.58），而 V_{w,∞} 100% 單調收縮 |
| DL79 | `theorem_differential_dynamic_logic` | 通過 | DL1 混成 ATP 控制器 [α*]Inv=✓、無守衛反例攔截=✓、@rt.loop_inv_verify=✓；DL2 微分切割定理：直接 DI 失敗（L_f p(1,-2)=-2<0），切入輔助不變量 c(x)=x₂≥0（L_f c=x₁²∈ΣSOS）後 Psatz 證明=✓ |
| PCTL80 | `theorem_pctl` | 通過 | PCTL1 協議成功機率 P*(s0)=0.8500（解析值 0.85，誤差=0.000000000）、有界 k=1/3/∞：0.600→0.810→0.850；PCTL2 零測度迴圈分離：CTL A[U]=F vs PCTL P_{=1}[U]=T(1.0000) |
| TLTL81 | `theorem_truncated_ltl` | 通過 | TLTL1 複合規格魯棒度 ρ=0.1000>0、平移靈敏度誤差=0.000000000；TLTL2 Release 對偶與 (⊥ R q)=G q 誤差=0.000000000；TLTL3 光滑誤差 β=2/10/50：0.858→0.005→0.0000≤0.0832 |
| CEGAR82 | `theorem_cegar_refinement` | 通過 | CEGAR1 粗分割（4 塊）因 {1,2} 合併產生虛假路徑 B0→B1→B2→B3(Unsafe)；CEGAR2 自動分裂 {1,2} 與 {3,4}（精化 2 輪至 6 塊）消除虛假反例並通過 @rt.bitset_avoid_check=✓ |
| PZ83 | `theorem_polynomial_zonotope` | 通過 | PZ1 區間算術 [-1,1]-[-1,1]²=[-2.0,2.0]（寬 4.0）vs 多項式 Zonotope 偶次分裂包絡 [-2.0,1.0]（寬 3.0，削減上界 1.0 虛假膨脹）；PZ2 101 點包含率=100%、@rt.interval_div=✓ |
| FLOW84 | `theorem_face_flowpipe_stepping` | 通過 | FLOW1 20 步阻尼旋轉流管半寬：無包裹 @rt.zono_flowpipe=0.1669 vs 樸素區間盒包裹爆炸=77.21（膨脹比=462.6×）；FLOW2 面法向支援函數 ρ_{ΦZ₀}(e₀)=ρ_{Z₀}(Φᵀe₀) 誤差=0.000000000 |

## 4. 適用範圍及尚待處理

- **69**：評分器是離散表格而非神經網路；原 InfoNCE 用 Jensen 下界；第九輪 `infonce_exact9` 可枚舉有限批次期望；優化器是對角預條件梯度，不是完整自然梯度。
- **70–72**：正定性及範數採浮點計算；有限點與有限步存活不能證明連續最大不變集。ISS 的增益為數值估算，非經舍入認證的界。
- **73–75**：QP 檢查數值 KKT。aCBF 需要真實參數誤差始終不超過給定界，控制函式的真值參數只作審計；示例在已知參數盒中投影。DD-CBF 的保守性源自已知 Lipschitz 常數和逐點有界雜訊，並非有限樣本統計信賴保證；樣本點安全不代表連續閉環安全。
- **76–78**：76 驗證指定 P，不是通用 LMI 優化器，頻率掃描不等於全頻範數認證。77 精確公式只支援非負 2×2，縮放使用有限冪迭代，其值不保證為經認證的上界；所示兩個矩陣不是實作 D-K 迭代。78 的 ℓ₂ 訊號檢查是獨立例子，不構成互連系統的 ℓ₂ 增益證明。
- **79–81**：dL 連續流以固定步長 Euler 近似，重複次數有限，不能證明所有連續時間或無界迴圈。PCTL 無界機率最多迭代 300 次，殘差小亦不保證慢收斂時誤差小；門檻已改為嚴格比較但仍非數值誤差認證；有限 DTMC 的定性機率一請用 `pctl_qualitative9`。TLTL 的末端 Next 採重複末值，Until 使用 RoB 內含終點的語義，與其他文獻約定可能不同。
- **82–84**：CEGAR 先求完整具體可達集合以導引分割，並非可擴展的路徑式 CEGAR；舊 safe_certified=false 同時涵蓋真反例及預算耗盡；第九輪 `cegar_status9` 提供三分狀態。多項式 zonotope 檢驗維度、指數及因子範圍，但仍未處理所有浮點非有限值。流管是離散線性時間，歸約僅末步轉盒；無連續時間面提升或舍入嚴格保證。

## 5. 除錯及驗收

修正 KKT 參數順序、PCTL 轉移列和驗證、CEGAR 分割驗證與精化預算，並把後門加權求和委派執行期；刪除未使用的 EMA 計算及與保證無關的 Hoeffding 計算。`moon check --deny-warn` 通過；`moon test --target all` 在 wasm、wasm-gc、js、native 各 92/92 通過；`moon run cli -- suite` 167/167 數值案例通過。

