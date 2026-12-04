# RoB-Math 第四輪：限制打通與名詞 49–51

> 本檔由 `moon run cli -- report4` 產生；所有數字皆為執行結果。
> 形式：MoonBit 最新穩定工具鏈、RoB `vv0101v01/rob@0.1.0`。

## 1. 簡文

前三輪已把 45 個數學名詞落成可執行定義。第四輪做兩件事：第一，補上 49 SCM、50 2SLS、51 DSEM，把結構方程、圖手術、工具變數投影與跨期展開 SCM 串成同一套可驗證語義；第二，不把工程限制包裝成數學不可能，逐條以 k-歸納／一般歸納／反證／區間算術／SOS 與 Positivstellensatz／有限樣本不等式／比較原理消解。真正不能消除的只有停機型不可判定邊界（R1-03）：對任意燃料 B 構造 B+1 步才停機的機器，有限判定器只能回 U。

實作上同時修正三個既有缺陷：2SLS 的結構殘差改為 y−Xβ（X̂ 只作投影）、Kalman 更新補成完整 Joseph 形式、DSEM 展開補上 A·m0 初值；Zonotope 面積也由開放鞋帶改為精確行列式公式，並以 2^p 頂點凸包獨立核對。

## 2. 名詞 49–51：結構方程、2SLS、DSEM

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| SCM | SCM1 拓撲序=[0,1,2]、環圖拒絕=是；SCM2 觀測斜率=1.851949（偏誤 0.351949）≠ do 效應=1.500000；SCM3 後門效應=1.515010（誤差 0.015010）；SCM4 同值／線性反事實誤差=0.000000000/0.000000000 | 0.151949 | ✓ |
| 2SLS | 2SLS1 ‖2SLS−Wald‖=0.000000000；2SLS2 OLS 偏誤=0.2853、2SLS 誤差=0.0441、第一階段 F=1502.61；2SLS3 Sargan 有效=0.017/無效=1748.375（df=1）；2SLS4 π=1.00:F=195.15,RMSE=0.053; π=0.35:F=25.57,RMSE=0.148; π=0.12:F=4.04,RMSE=0.644; ；2SLS5 95% CI=[1.164,1.248] | 0.241161 | ✓ |
| DSEM | DSEM1 結構殘差=0.000000000；DSEM2 展開 SCM 誤差=0.000000000；DSEM3 loglik 真/錯=-491.575/-596.256；DSEM4 濾波共變不增=是、比較界=成立、do 間隙 2.0831→0.0000；DSEM5 同期環拒絕=是 | 104.680283 | ✓ |

## 3. 第 1–3 回合已知限制的打通

| 編號 | 打通方法 | 分類 | 狀態 | 執行見證 | 裕度 |
|---|---|---|---|---|---|
| R1-01 | 多維區間 CEGAR + 二分 | Resolved | ✓ | R1-01 多維 CEGAR：2D 盒分裂葉數=1696、安全體積=3.09485（π 的下界）、不安全體積=5.81122、未知邊界體積=0.09393；未知盒均跨邊界 | 0.046744 |
| R1-02 | kNN / KL 有限樣本熵估計 | Resolved | ✓ | R1-02 kNN 熵打通非高斯：Uniform=0.7066（真值 0.6931）、Laplace=1.6514（真值 1.6931）、Gaussian=1.4874（真值 1.4189）；條件熵 非高斯=1.6558（真值 1.6931）、高斯=1.1977（真值 1.1958）；標準誤=0.023/0.046/0.034 | 0.212631 |
| R1-03 | 反證法：BB(n) 有限燃料不可解 | Boundary | ✓ | R1-03 邊界定理：對每個 B=1..128，B+1 步停機機器在 fuel=B 全部為 U，但真值為 T（128/128）；故 BB(5) 實跑是驗證，不是有限燃料求解，且此限制不可由增加工程參數消除 | 128.000000 |
| R1-04 | 參數化投影 + 單調／否定對稱 | Resolved | ✓ | R1-04 參數化 τ 投影：τ↑ 不增加 T/F=是、否定對稱=是、B 在無程度證據時必映 U=是 | 1.000000 |
| R2-01 | n 維 m 模式 Lyapunov + min-switching | Resolved | ✓ | R2-01 任意模式 MLF：3 維 4 模式、切換 2039 次、最大單步增量=-0.035941286、V:0.695→0.288 | 0.000077 |
| R2-02 | class-K 比較原理 + 符號多項式 | Resolved | ✓ | R2-02 HOCBF 相對階 1..5：m=1:min h=0.606576,min ψ=0.000; m=2:min h=0.909834,min ψ=0.000; m=3:min h=0.985626,min ψ=0.000; m=4:min h=0.998251,min ψ=0.000; m=5:min h=0.999828,min ψ=0.000; 最緊 ψ 裕度=0.000000000 | 0.606576 |
| R2-03 | n 維 KYP / Riccati + 掃頻 | Resolved | ✓ | R2-03 n 維 BRL：2 維 P≻0/KYP 負定=是、γ=1.5 反證=是、掃頻峰值=2.000000 < γ=2.5 | 0.500000 |
| R2-04 | 稀疏集合 CTL（least/greatest fixed point） | Resolved | ✓ | R2-04 稀疏 CTL：8 條公式與 64-bit 版一致 8/8；130 狀態鏈 EF p 全真=是、AG p 起點為假=是 | 8.000000 |
| R2-05 | 時變區間 robustness + 二分半徑 | Resolved | ✓ | R2-05 時變 STL：ε=0.200000、ρ=0.200000、區間=[0.000000,0.400000]、300 個獨立時變擾動最大越界=0.000000000；正片段新舊半徑差=0.000000000 | 0.000000 |
| R3-01/02 | 2D Hamilton–Jacobi + 非擴張比較 | Certified | ✓ | R3-01 2D HJ：48² 網格平流 L1 誤差=0.005288、非擴張 L∞ 1.2583→1.2410；R3-02 三組設定收斂階區間=[1.181,1.682]（不再是單一估計） | 0.017303 |
| R3-03 | 行列式精確面積 + 頂點枚舉交叉驗證 | Resolved | ✓ | R3-03 精確面積：300 組與鞋帶公式最大差=0.000000000、非退化=300、退化=0、最大盒體積比=36.4264；近平行面積=0.000004000（無任意門檻剔除） | 0.000000 |
| R3-04 | Kalman / Gramian / PBH + scaled rank | Resolved | ✓ | R3-04 n 維可控性：6 維 Kalman rank=6、Gramian rank=6、PBH=真；缺一通道 PBH=假；病態秩 fixed=1→scaled=2 | 5.000000 |
| R3-05 | SOS / Positivstellensatz + 區間反駁 | Certified | ✓ | R3-05 Nagumo：菱形四作用面 Positivstellensatz 憑證=全部成立；偏心盒區間反駁 aᵀf∈[1.3,2.6]>0=成立；附 SOS(x²+1)=✓、空集反證=✓ | 1.000000 |
| R3-06 | 稀疏最大不動點 | Resolved | ✓ | R3-06 稀疏核：5×5 與 bitmask 一致=是（1/1 步）；12×12 狀態=144、迭代=1 ≤ 狀態數=144 | 80.000000 |
| R3-07 | Jacobian 區間 + Frobenius 界 | Certified | ✓ | R3-07 局部 Lipschitz 區間上界：r=0.10:L≤1.0677; r=0.25:L≤1.0920; r=0.50:L≤1.1747; r=1.00:L≤1.4595; r=2.00:L≤1.4595; 全域 [−3,3]² 上界=1.459452 ≥ 實測 1.219326 | 0.240126 |
| R3-08 | 三分布 × 分層 conformal + Hoeffding | Certified | ✓ | R3-08 三分布 × 四層條件覆蓋：資料0 覆蓋=0.907/0.907/0.906/0.906；資料1 覆蓋=0.910/0.907/0.907/0.910；資料2 覆蓋=0.906/0.909/0.912/0.906；最小覆蓋=0.9060、最大層差=0.0053、rank 誤差=0.000000000、最保守 Hoeffding 下界=0.7913 | 0.156040 |
| R3-09 | 21 τ 同時化 Bonferroni UCB | Certified | ✓ | R3-09 21 個 τ（Bonferroni 同時化）：接受數單調=是、獨立母體風險被 UCB 覆蓋=21/21、全棄權 τ=1 回傳 UCB=1（不除零） | 21.000000 |

## 4. 函式功用／依賴／相關定理

| 函式 | 功用 | 依賴函式 | 相關定理 |
|---|---|---|---|
| `scm_confounded_model` | 建立 Z→X→Y、Z→Y 的線性 SCM | `@rt.ScmModel::new` | SCM1–4 |
| `scm_simulate` | 由結構方程與外生雜訊生成觀測資料 | `@rt.scm_eval` | SCM1–4 |
| `scm_observational_slope` | 計算含截距的觀測 Y~X 斜率 | `c4_ols` | SCM2 |
| `scm_interventional_effect` | 同一外生雜訊做兩次 do，估計平均介入效應 | `@rt.scm_do_intervene` | SCM2 |
| `scm_backdoor_gformula` | 後門分層迴歸並按 P(z) 加權 | `c4_ols` | SCM3 |
| `scm_counterfactual_contrast` | 同值／改變值反事實對比 | `@rt.scm_counterfactual` | SCM4 |
| `IvData::new` | 檢查 IV 樣本、維度與階條件 | — | 2SLS1–5 |
| `two_stage_least_squares` | 第一階段投影、第二階段 OLS、Sargan、HC0 | `c4_ols`、`c4_first_stage_f`、`c4_sse` | 2SLS1–5 |
| `wald_iv` | 恰好識別的共變數比值估計 | — | 2SLS1 |
| `DsemModel::new` | 檢查 DSEM 維度、同期無環與 Q/R 正定性 | `@rt.mat_inv`、`@rt.lyap_posdef_cholesky` | DSEM1、5 |
| `dsem_reduced_form` | 結構式轉簡約式 F、c*、Q* | `c4_sym`、`@rt.mat_mul` | DSEM1–4 |
| `dsem_simulate` | 由簡約式生成狀態、觀測與結構雜訊 | `dsem_reduced_form` | DSEM1–3 |
| `dsem_kalman_filter` | Kalman 預測／完整 Joseph 更新／高斯概似 | `c4_logdet_spd`、`c4_quad` | DSEM3–4 |
| `dsem_do_path` | 固定雜訊下的動態 do 與反事實路徑 | `dsem_reduced_form` | DSEM4 |
| `dsem_unroll_scm` | 把 T 期 DSEM 展開成含 A·m0 初值的 DAG-SCM | `@rt.ScmModel::new` | DSEM2、5 |
| `knn_entropy` | 1／2 維非高斯差分熵，支援 h(X,Y)−h(Y) | `c4_digamma_int`、`sorted_copy` | R1-02 |
| `knn_entropy_1d` | 一維 kNN 熵估計與標準誤 | `c4_digamma_int` | R1-02 |
| `bounded_halting_refutation` | 以 B+1 步機器反證有限燃料可判定性 | `TM::from_tuples` | R1-03 |
| `evidence_project_k3` | τ 參數化且單調的證據投影 | — | R1-04 |
| `b4_evidence_project` | B4 四值嵌入證據投影 | `evidence_project_k3` | R1-04 |
| `theorem_mlf_multimode` | 3 維 4 模式 MLF 與 min-switching | `lyap_solve_ct`、`SwitchedLyap` | R2-01 |
| `elementary_symmetric` | 展開 ∏(D+kᵣ) 的係數 | — | R2-02 |
| `hocbf_chain_u_max` | m 階積分器鏈的 HOCBF 安全控制上界 | `elementary_symmetric` | R2-02 |
| `hocbf_chain_simulate` | 相對階 1..5 的安全濾波模擬 | `hocbf_chain_u_max` | R2-02 |
| `brl_verify` | 任意維連續 BRL／KYP 負定性驗證 | `@rt.lyap_posdef_cholesky` | R2-03 |
| `diagonal_brl_certificate` | n 通道解析 Riccati P，嚴格化 KYP | — | R2-03 |
| `SparseKripke::new` | 建立不限 64 狀態的稀疏 Kripke 結構 | — | R2-04 |
| `sparse_ctl_sat` | 稀疏 CTL 標記算法（EU/AU/EG/AG） | `c4_pre_exists`、`c4_pre_forall` | R2-04 |
| `stl_robust_bounds` | 任意 ‖δₜ‖∞≤ε 下 robustness 的健全區間 | — | R2-05 |
| `stl_tolerance_tv` | 以區間下界二分求最大時變擾動半徑 | `stl_robust_bounds` | R2-05 |
| `hj2d_grid` / `hj2d_step` | 2D 半 Lagrangian 更新（凸組合、非擴張） | `c4_wrap_pos` | R3-01/02 |
| `hj2d_exact` | 常係數平流的精確解 | `c4_hj_init_value` | R3-01/02 |
| `zono_area_vertices_2d` | 2^p 頂點凸包＋鞋帶，獨立核對面積 | — | R3-03 |
| `zono_box_ratio_exact` | 盒包絡體積／精確面積，只排除真退化 | `zono_area_2d` | R3-03 |
| `controllability_gramian` | n 維離散可控性 Gramian | `@rt.mat_mul` | R3-04 |
| `rank_scaled` | 欄尺度化後求秩，避免病態誤判 | `rank_numeric` | R3-04 |
| `pbh_diagonal` | 對角系統的 n 維 PBH 秩判準 | `rank_numeric` | R3-04 |
| `psatz_diamond_nagumo` | 菱形四作用面的 Positivstellensatz 憑證 | `psatz_verify` | R3-05 |
| `iv_nagumo_eccentric_refute` | 偏心盒作用面的區間嚴格反駁 | `Iv` | R3-05 |
| `viability_kernel_sparse` | 稀疏最大不動點，解除 64-state 上限 | `c4_sparse_cpre` | R3-06 |
| `theorem_lipschitz_interval` | Jacobian 區間 Frobenius 上界（確定性） | `iv_sin_cos_jacobian`、`iv_frob_bound` | R3-07 |
| `theorem_risk_replication` | 同方差／異方差／重尾 × 四層條件覆蓋 | `@rt.conformal_quantile`、`hoeffding_radius` | R3-08 |
| `simultaneous_tau_risk` | m 個 τ 的 Bonferroni 同時風險上界 | `bonferroni_radius` | R3-09 |
| `theorem_interval_cegar_nd` | n 維盒分裂的安全／不安全／未知判定 | `iv_cegar`、`iv_leaf_volume` | R1-01 |
| `theorem_entropy_nongaussian` | 非高斯邊際／條件熵的解析對照 | `knn_entropy` | R1-02 |
| `theorem_tau_projection` | τ 單調、否定對稱與 B↦U 驗證 | `evidence_project_k3` | R1-04 |
| `theorem_sparse_ctl` | 稀疏 CTL 與 64-bit 版交叉驗證 | `sparse_ctl_sat` | R2-04 |
| `theorem_hj2d` | 2D HJ 精確誤差、非擴張與收斂階區間 | `hj2d_step`、`hj2d_exact` | R3-01/02 |
| `theorem_zono_exact` | 精確面積與頂點枚舉的 300 組對帳 | `zono_area_2d`、`zono_area_vertices_2d` | R3-03 |
| `theorem_stl_time_varying` | 時變擾動區間健全性與新舊半徑對帳 | `stl_robust_bounds`、`stl_tolerance_tv` | R2-05 |
| `theorem_viability_sparse` | 稀疏核與 bitmask 核對帳並越過 64 狀態 | `viability_kernel_sparse` | R3-06 |
| `theorem_controllability_ndim` | Kalman／Gramian／PBH 三路徑與尺度化秩 | `controllability_gramian`、`rank_scaled`、`pbh_diagonal` | R3-04 |
| `theorem_nagumo_certificate` | SOS／Positivstellensatz／區間反駁總驗收 | `psatz_diamond_nagumo`、`iv_nagumo_eccentric_refute` | R3-05 |
| `theorem_selective_tau_sweep` | 21 個 τ 的同時 UCB 與獨立母體核對 | `simultaneous_tau_risk` | R3-09 |
| `zono_area_2d` | 4Σ‖det‖ 精確面積（取代舊開放鞋帶） | — | R3-03 |
| `Iv::new` / `Iv::exact` | 區間建構與單點區間 | — | R1-01、R3-05/07 |
| `Iv::add` / `sub` / `mul` / `div` | 區間四則與除零錯誤 | — | R1-01、R3-05/07 |
| `Iv::intersect` / `hull` / `square` | 交集、包絡與平方 | — | R1-01、R3-05/07 |
| `iv_dot` / `iv_mat_vec` | 區間內積與矩陣乘向量 | `Iv::mul`、`Iv::add` | R3-05/07 |
| `iv_frob_bound` | Jacobian 區間元素的 Frobenius 上界 | — | R3-07 |
| `iv_sin_bound` / `iv_cos_bound` | Lipschitz 型 sin/cos 健全區間包絡 | `Iv::intersect` | R3-07 |
| `iv_sin_cos_jacobian` | 例子的 2×2 Jacobian 區間 | `iv_sin_bound`、`iv_cos_bound` | R3-07 |
| `iv_box_width` / `iv_split_box` | 最寬維度二分 | — | R1-01 |
| `iv_cegar` | n 維盒的 Safe/Unsafe/Unknown 遞迴細分 | `iv_split_box` | R1-01 |
| `iv_leaf_volume` | 葉盒體積加總 | — | R1-01 |
| `MPoly::new` / `constant` / `variable` | 多變量多項式建構 | — | R3-05 |
| `MPoly::scale` / `add` / `mul` | 多項式代數運算 | — | R3-05 |
| `MPoly::normalize` / `near_equal` / `eval` | 正規化、等式核對與求值 | `c4_same_powers` | R3-05 |
| `sos_verify` | SOS 平方和恆等式驗證 | `MPoly::mul`、`MPoly::add` | R3-05 |
| `psatz_verify` | Positivstellensatz 蘊含／空集反證 | `MPoly` | R3-05 |
| `hoeffding_radius` | 有界損失的 Hoeffding 半徑 | — | R3-08/09 |
| `bonferroni_radius` | m 個事件的 δ/m 同時化半徑 | `hoeffding_radius` | R3-09 |
| `empirical_bernstein_radius` | 經驗 Bernstein 半徑 | — | R3-08/09 |
| `dkw_radius` | 經驗 CDF 一致上界 | — | R3-08 |
| `is_metzler` / `mat_nonneg` | Metzler 與非負矩陣判定 | — | R3-01/02、DSEM4 |
| `discrete_comparison_bound` | I+dtW 非負時的逐分量比較界 | `mat_nonneg` | R3-01/02 |
| `continuous_comparison_bound` | e^{Wt} 保序的連續比較界 | `is_metzler`、`mat_exp` | R3-01/02、DSEM4 |
| `theorem_scm` | SCM 觀測／干預／後門／反事實總定理 | `scm_*` | SCM1–4 |
| `theorem_two_sls` | 2SLS–Wald／Sargan／弱工具／HC0 總定理 | `two_stage_least_squares`、`wald_iv` | 2SLS1–5 |
| `theorem_dsem` | DSEM 結構／簡約／SCM／Kalman／do 總定理 | `dsem_*` | DSEM1–5 |

## 5. 全部第四輪定理（20 條）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| SCM | SCM1 拓撲序=[0,1,2]、環圖拒絕=是；SCM2 觀測斜率=1.851949（偏誤 0.351949）≠ do 效應=1.500000；SCM3 後門效應=1.515010（誤差 0.015010）；SCM4 同值／線性反事實誤差=0.000000000/0.000000000 | 0.151949 | ✓ |
| 2SLS | 2SLS1 ‖2SLS−Wald‖=0.000000000；2SLS2 OLS 偏誤=0.2853、2SLS 誤差=0.0441、第一階段 F=1502.61；2SLS3 Sargan 有效=0.017/無效=1748.375（df=1）；2SLS4 π=1.00:F=195.15,RMSE=0.053; π=0.35:F=25.57,RMSE=0.148; π=0.12:F=4.04,RMSE=0.644; ；2SLS5 95% CI=[1.164,1.248] | 0.241161 | ✓ |
| DSEM | DSEM1 結構殘差=0.000000000；DSEM2 展開 SCM 誤差=0.000000000；DSEM3 loglik 真/錯=-491.575/-596.256；DSEM4 濾波共變不增=是、比較界=成立、do 間隙 2.0831→0.0000；DSEM5 同期環拒絕=是 | 104.680283 | ✓ |
| R1-01 | R1-01 多維 CEGAR：2D 盒分裂葉數=1696、安全體積=3.09485（π 的下界）、不安全體積=5.81122、未知邊界體積=0.09393；未知盒均跨邊界 | 0.046744 | ✓ |
| R1-02 | R1-02 kNN 熵打通非高斯：Uniform=0.7066（真值 0.6931）、Laplace=1.6514（真值 1.6931）、Gaussian=1.4874（真值 1.4189）；條件熵 非高斯=1.6558（真值 1.6931）、高斯=1.1977（真值 1.1958）；標準誤=0.023/0.046/0.034 | 0.212631 | ✓ |
| R1-03 | R1-03 邊界定理：對每個 B=1..128，B+1 步停機機器在 fuel=B 全部為 U，但真值為 T（128/128）；故 BB(5) 實跑是驗證，不是有限燃料求解，且此限制不可由增加工程參數消除 | 128.000000 | ✓ |
| R1-04 | R1-04 參數化 τ 投影：τ↑ 不增加 T/F=是、否定對稱=是、B 在無程度證據時必映 U=是 | 1.000000 | ✓ |
| R2-01 | R2-01 任意模式 MLF：3 維 4 模式、切換 2039 次、最大單步增量=-0.035941286、V:0.695→0.288 | 0.000077 | ✓ |
| R2-02 | R2-02 HOCBF 相對階 1..5：m=1:min h=0.606576,min ψ=0.000; m=2:min h=0.909834,min ψ=0.000; m=3:min h=0.985626,min ψ=0.000; m=4:min h=0.998251,min ψ=0.000; m=5:min h=0.999828,min ψ=0.000; 最緊 ψ 裕度=0.000000000 | 0.606576 | ✓ |
| R2-03 | R2-03 n 維 BRL：2 維 P≻0/KYP 負定=是、γ=1.5 反證=是、掃頻峰值=2.000000 < γ=2.5 | 0.500000 | ✓ |
| R2-04 | R2-04 稀疏 CTL：8 條公式與 64-bit 版一致 8/8；130 狀態鏈 EF p 全真=是、AG p 起點為假=是 | 8.000000 | ✓ |
| R2-05 | R2-05 時變 STL：ε=0.200000、ρ=0.200000、區間=[0.000000,0.400000]、300 個獨立時變擾動最大越界=0.000000000；正片段新舊半徑差=0.000000000 | 0.000000 | ✓ |
| R3-01/02 | R3-01 2D HJ：48² 網格平流 L1 誤差=0.005288、非擴張 L∞ 1.2583→1.2410；R3-02 三組設定收斂階區間=[1.181,1.682]（不再是單一估計） | 0.017303 | ✓ |
| R3-03 | R3-03 精確面積：300 組與鞋帶公式最大差=0.000000000、非退化=300、退化=0、最大盒體積比=36.4264；近平行面積=0.000004000（無任意門檻剔除） | 0.000000 | ✓ |
| R3-04 | R3-04 n 維可控性：6 維 Kalman rank=6、Gramian rank=6、PBH=真；缺一通道 PBH=假；病態秩 fixed=1→scaled=2 | 5.000000 | ✓ |
| R3-05 | R3-05 Nagumo：菱形四作用面 Positivstellensatz 憑證=全部成立；偏心盒區間反駁 aᵀf∈[1.3,2.6]>0=成立；附 SOS(x²+1)=✓、空集反證=✓ | 1.000000 | ✓ |
| R3-06 | R3-06 稀疏核：5×5 與 bitmask 一致=是（1/1 步）；12×12 狀態=144、迭代=1 ≤ 狀態數=144 | 80.000000 | ✓ |
| R3-07 | R3-07 局部 Lipschitz 區間上界：r=0.10:L≤1.0677; r=0.25:L≤1.0920; r=0.50:L≤1.1747; r=1.00:L≤1.4595; r=2.00:L≤1.4595; 全域 [−3,3]² 上界=1.459452 ≥ 實測 1.219326 | 0.240126 | ✓ |
| R3-08 | R3-08 三分布 × 四層條件覆蓋：資料0 覆蓋=0.907/0.907/0.906/0.906；資料1 覆蓋=0.910/0.907/0.907/0.910；資料2 覆蓋=0.906/0.909/0.912/0.906；最小覆蓋=0.9060、最大層差=0.0053、rank 誤差=0.000000000、最保守 Hoeffding 下界=0.7913 | 0.156040 | ✓ |
| R3-09 | R3-09 21 個 τ（Bonferroni 同時化）：接受數單調=是、獨立母體風險被 UCB 覆蓋=21/21、全棄權 τ=1 回傳 UCB=1（不除零） | 21.000000 | ✓ |

## 6. 重現

```bash
export PATH="$HOME/.moon/bin:$PATH"
cd /home/user/robmath
moon check --deny-warn
moon test
moon run cli -- suite
moon run cli -- causal49
moon run cli -- limits4
moon run cli -- report4 > report4.md
moon run tools
```

耗時約 0 秒
