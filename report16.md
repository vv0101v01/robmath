# 第十六輪報告：權重空間的偏微分、幾何與隨機分析＋動力學深度定理（名詞 138–151，合併版）

第十六輪把「權重不是靜態向量，而是時間與圖上的場與流」這一觀點計算機化：
138–142 建立權重**場與測度流**（擴散—平流—反應、瓦瑟斯坦測度流、記憶捲積、演化膠合、鞅與因果傳輸）；
143–147 建立**圖與訊號結構**（圖拉普拉斯熱流、解析度不變算子、腦網共識/相位流、時空解耦譜與小波、脈衝編碼）；
148–150 建立**採樣與多時間尺度迭代**（流匹配整流、均質化慢快分離、隨機近似雙迴圈）。
每個名詞先寫計算機定義（可執行函式），再從執行中悟出定理（37 條憑證）並衍生演算法；
其中五處主動復用既有基礎（`sorted_copy` 分位排序、`circular_conv10` 循環捲積、
`flow_trajectory10` RK4、`cfm_loss10` 流匹配損失、`dft10` 一維譜），避免平行重造。

## 1. 範圍與證據界線

> 本報告由 `moon run cli -- report16` 產生；兩個實作族（r_wadr16 系＋r_wflow16/r_tscale16 系）並存合併。
> §2–§5 為 138–151 的偏微分／幾何／隨機分析實作族見證；§6–§11 為權重場—流實作族的
> 名詞表、方法憑證（37 條）、深度定理補強與打通鏈（15 條）、函式總表與 trusted surface。

### 1.1 權重場—流視角（簡文介紹）

本輪新增 14 個名詞，主題是「權重空間上的分析」：權重測度下的擴散—平流—反應與最優傳輸、帶記憶與層結構的因果算子、鞅與動態圖上的拉普拉斯、連續時間算子半群與權重流、時空分離與事件驅動計算、流匹配與多尺度均質化、以及得分式擴散與隨機熱力學。

每列結果都由固定種子或有限枚舉執行產生。**通過證書不等於一般數學形式證明**；連續量使用一般浮點運算，有限樣本不自動給出分佈外或無限狀態保證。本輪所有數值見證都由 `round16_examples` 重新執行，報告不另存數字。

## 2. 名詞與計算機表示

| 編號 | 名詞 | 可執行表示 | 結構／驗證焦點 |
|---|---|---|---|
| 138 | 權重空間擴散—平流—反應方程 | `Wadr16` `wadr16_make` `wadr16_cfl` `wadr16_step` `wadr16_symbol` `wadr16_matrix` `wadr16_strang_step` | 離散正性保持（CFL）、質量守恆只由反應項驅動、週期係數的循環矩陣對角化、指數積分與 Strang 分裂的觀測階數 |
| 139 | 熵正則最優傳輸與 Sinkhorn | `Wmeas16` `wmeas16_quantile` `w2_16` `w2_brute16` `wmeas16_geodesic` `jko16_step` `sinkhorn16` | 分位數閉式 w₂、暴力枚舉交叉核對、測地線凸性、ε-熵最優計劃的偏差 `≤ ε·ln n`、JKO 步的 w₂ 收縮 |
| 140 | 因果核與記憶濾波 | `CausalKernel16` `ck16_make` `ck16_l1` `ck16_apply` `ck16_leaky` `ck16_geometric` `ck16_half_life` `ck16_trunc_error` `ck16_compose` | 因果支撐、ℓ¹ 收縮 `‖h∗x‖∞ ≤ ‖h‖₁‖x‖∞`、半衰期、截斷誤差、IIR 遞歸與 FIR 幾何核等價、卷積結合律 |
| 141 | 動態層黏合 | `Sheaf16` `sheaf16_make` `sheaf16_obstruction` `sheaf16_glue` `sheaf16_restrict` `sheaf16_pair_delta` `sheaf16_reconstruct` `evo16_transition` `evo16_cocycle_res` | 區間覆蓋的障礙量、`δ² = 0` ⇒ `H¹ = 0` 的重建、限制映射相容、演化么半群的黏合缺陷 `= e^{−λΔ}·δ` |
| 142 | 鞅與因果 OT 計劃 | `Mtree16` `mtree16_make` `mtree16_fair` `mtree16_drift` `mtree16_terminal` `mart16_violation` `mart16_mean` `mart16_second` `mart16_cond_expect` | 二元樹上公平計劃的唯一性（隨機枚舉對照）、二次變差 `E[X_T²] = T`、偏置 `b` 的閉式、Doob 分解與局部 `O(n)` 檢查 |
| 143 | 動態圖拉普拉斯 | `graphlap16` `lap16_dirichlet` `lap16_quadform` `lap16_components` `lap16_heat` `lap16_interp` | `xᵀLx = Σ w(Δx)²`、零特徵值數 = 連通分量數、Hellmann–Feynman 導數與中心差分、切換下的均值守恆與 `−2λ₂` 變異數衰減 |
| 144 | 解析度不變算子 | `ResOp16` `resop16_make` `res16_exp_steps` `res16_euler_steps` `res16_upsample` | `(A/n)ⁿ` 的指數不變性（對照 Euler 的 `O(h)` 誤差）、線性插值重採樣的 `O(Δ²)` 缺陷、快取指數的範數不增 |
| 145 | 連續時間圖與權重流 | `Ctg16` `ctg16_make` `ctg16_flow` `ctg16_total` `ctg16_consensus` `ctg16_generator` `ctg16_uniformize` `ctg16_hitting_mc` `ctg16_hitting_exact` | `W(t) = e^{−Lt}W₀e^{−Lt}`、`1ᵀW1` 守恆、共識極限、模態 `e^{−λᵢs}e^{−2λᵢt}`、均勻化截斷 `≤ 2×` Poisson 尾、K₄ 命中時間 `3/Λ` |
| 146 | 時空分離與可分解算子 | `StSep16` `stsep16_make` `stsep16_haar` `stsep16_ihaar` `stsep16_time_mul` `stsep16_space_haar` `stsep16_identity_mul` `stsep16_uncertainty` | `(F⊗H)` 的交換性與 Haar 往返、`‖(F⊗H)u‖² = ‖u‖²`、`ΔtΔω ≥ 1/2`、張量化的評估成本分離 |
| 147 | 事件與尖峰驅動計算 | `Spike16` `spike16_make` `spike16_potential` `spike16_recur` `spike16_scale` `spike16_renorm` `spike16_naive` | 尖峰時刻單調性與近因支配、IIR 遞歸等價、時間尺度協變、絕對時間求值的 `0·∞ = NaN` 與重正化後的閉式 |
| 148 | 流匹配與整流流迭代採樣 | `PairSet16` `rf16_make` `rf16_interp` `rf16_mean_velocity` `rf16_euler_const` `rf16_rot_euler` `rf16_rot_exact` | CFM 損失為 0 的判準、路徑長三角不等式（弦 ≤ 弧）、重整流成本比 `= 2sin(ω/2)/ω` 的閉式 |
| 149 | 多尺度均質化與慢快分離 | `homo16_effective` `homo16_flux` `homo16_averaged_flow` `homo16_slowfast` | 層狀介質的調和平均等效係數、通量重算一致、平均化 `O(ε)` 誤差、微觀步長穩定界 `h_f < 2/γ` |
| 150 | 得分式擴散與機率流 | `Score16` `score16_make` `score16_alpha` `score16_var` `score16_score` `score16_tweedie` `score16_cond_mean` `score16_affine` `score16_affine_euler` `score16_ancestral` | Tweedie 反投影恆等式、機率流推前與 FPE 邊際一致、DDIM 的確定性與一階收斂、誤用純噪聲得分的對照組 |
| 151 | 隨機熱力學漲落定理 | `Ft16` `ft16_make` `ft16_free_energy` `ft16_mean_path` `ft16_work_mean` `ft16_work_var` `ft16_dissipation` `ft16_logpdf` `ft16_reverse_mean` `ft16_simulate_forward` `ft16_simulate_reverse` | Jarzynski 等式（高斯功 ⇒ `⟨W⟩ − ΔF = βVar/2`）、Crooks 比值與反向耗散、第二定律與耗散的倒數律 |

## 3. 執行見證（14 條）

| 案例 | 狀態 | 裕度／指標 | 執行見證 |
|---|---|---|---|
| ADR138 | PASS | 0.157164 | 20 步最小值 0.157163608 ≥ 0；最大值 0.424791 ≤ (1+Δtr)^k=0.743563 |
| SINKHORN139 | PASS | 0.076004 | ε=0.0625 偏差 0.023996 ≤ ε·log16=0.173287（最優 0.020408）、迭代 126、下溢拒絕=true |
| MEM140 | PASS | 0.484134 | ‖h*x‖∞=0.4829769660903537 ≤ ‖h‖₁‖x‖∞=0.9671106326041174；因果偏差 0.000 |
| SHEAF141 | PASS | 0.010000 | 一致截面障礙 0.000000、黏合還原誤差 0.000000000；注入 0.25 後障礙 0.250000 且黏合被拒絕 |
| MART142 | PASS | 13726075472976.6 | T=4：局部鞅檢查 15 次運算 vs 枚舉 15 個節點各 9 種分割的 205891132094649 個計畫（比值 13726075472976.6） |
| LAP143 | PASS | 0.000000 | xᵀLx=4.632000000000001 = Σw(Δx)²=4.6320000000000014；‖L1‖∞=0.000000000；零特徵值 2 個 = 連通分量 2；λmin=0.000000000 |
| RES144 | PASS | 0.000000 | n∈{2,4,8,16,32} 的指數積分器最大差 0.000000000；Euler 最大差 0.928685 |
| CTG145 | PASS | 0.000000 | 五個模態的 μ_i(t) 與 e^{−λ_i s}e^{−2λ_i t} 最大差 0.000000000（λ₂=0.961158） |
| STSEP146 | PASS | 0.000000 | 兩路徑最大差 0.000000000、Haar 往返誤差 0.000000000 |
| SPIKE147 | PASS | 0.024544 | 右移 0.5 後 V 由 0.572698 升至 0.597243（時間單調）；貢獻 0.069483 < 0.135335 < 0.367879（遞近支配）；20 組隨機編碼的最小間隔 0.000000311 |
| FLOW148 | PASS | 0.000000 | 常數速度場變異 0.000000000、1 步 Euler 端點誤差 0.000000000、CFM 損失 0.000000000 |
| HOMO149 | PASS | 0.890037 | a*=0.851063829787234（通量重算 0.851063829787234）、調和 ≤ 幾何 1.741101 ≤ 算術 3.050000 |
| SCORE150 | PASS | 0.000000 | Tweedie 與聯合高斯條件期望逐點最大差 8.881784197001252e-16（183 點；α(0.5)=0.722527，s(0.5)=0.812064） |
| FLUCT151 | PASS | 0.000000 | 四個 τ 的 Jarzynski 殘差（⟨W⟩−ΔF−βVar/2）最大 0；模擬相對誤差 均值 0.0374、變異數 0.0332（τ=4 的 ⟨W⟩=-0.311355，ΔF=−0.5） |

## 4. 三個結構性觀察

1. **指數而不是步進（144/145）**：對同一個圖拉普拉斯，`(A/n)ⁿ` 與 `e^{A}` 的差隨 `n` 呈機器精度，而顯式 Euler 以 `O(h)` 偏離；權重流的模態 `e^{−λᵢs}e^{−2λᵢt}` 只有在指標配對正確時才逐項吻合，因為特徵值以遞增順序回傳、而權重矩陣的第二因子是由大到小排列。

2. **分裂誤差來自交換子（138/146）**：常係數週期平流—擴散生成元是循環矩陣因而彼此交換，分裂誤差恰為零；只有讓係數隨空間變化（`wadr_diff_var16`）才觀測到非零交換子 `‖[A,B]‖ = 0.133`，此時 Lie 分裂為一階、Strang 分裂為二階。時空分離算子的交換性同理：`F⊗H` 的兩條作用順序差為 0。

3. **漲落定理的兩半（150/151）**：機率流 ODE 與 Fokker–Planck 邊際給出同一個高斯族，因此 Tweedie 反投影與邊際推前都是機器精度；把得分誤用成純噪聲得分則誤差立刻放大到 0.51。隨機熱力學一側，線性協議下的功是高斯，Jarzynski 等式退化成恆等式 `⟨W⟩ − ΔF = βVar(W)/2`，而耗散 `D(τ)` 隨協議時間單調下降並滿足 `D·τ → f₁²/k²` 的倒數律。

## 5. 工具鏈：把假計時器換成真計時器

第九輪之後 `mbt/r_core.mbt` 一直留著一個 `now_ms()`：它是固定回傳 499500 的迴圈，與時間無關，只為 API 相容而存在。本輪把它**刪除**，改為 `mbt/r_timer.mbt` 的多功效計時器 `Timer16`：

| 功能 | 實作 | 為何需要 |
|---|---|---|
| 真實時鐘 | `@env.now()`（毫秒）× 10⁶ | 量測必須是真的時間，不是常數 |
| 單調夾鉗 | 讀數倒退時回報上次值並累計 `regressions` | 主機時鐘會被 NTP／VM 遷移回捲 |
| 虛擬時鐘 | `timer16_virtual` + `advance`/`rewind` | 測試與重播需要完全確定 |
| 碼錶／巢狀段落／圈時 | `start`/`stop`/`enter`/`exit`/`lap` | 分層量測而不必複製時間讀取 |
| 統計 | count／total／min／max／mean／p50／p90／p99（nearest-rank） | 只看平均會被長尾欺騙 |
| 自適應重複 | `bench`：倍增重複直到超過 `min_ms`，再補量兩批 | 毫秒解析度量不到微操作 |
| 預算檢查 | `budget` | 把「太慢」變成可判定的憑證而非印象 |
| 匯出 | `report_md`／`json` | 報告與 CI 日誌可逐字對帳 |

自檢憑證 `timer_cert16` 驗證五件事：虛擬時鐘 250 ms 精確、回捲被夾鉗且 `regressions` 加一、已知樣本 `{1,2,3,4,100}` 的統計與手算一致、5 ms／4 ms 預算判斷正確、以及自適應量測在毫秒解析度下仍給出單次耗時。`moon run cli -- timing` 會印出自檢結果與五個代表核心的量測表（含 JSON）。

解析度誠實聲明：真實時鐘只有毫秒級，本模組不捏造奈秒精度；表中數字是「每次執行」的估計值，由重複次數攤平，並以 `count`／`p90` 呈現離散程度。

## 6. 輔助名詞：計算機定義—悟出定理—衍生演算法（M25–M37）

| 名詞 | 計算機定義 | 悟出定理 | 衍生演算法 |
|---|---|---|---|
| 138 權重空間擴散—平流—反應方程 | ẇ = D∂ₓₓw − v∂ₓw + ρw；週期網格顯式 Euler＋迎風平流＋中心擴散 | 138.1 CFL=1 純平流為精確整格平移（err=0）；138.2 離散極大原理（max 不增、min 不減）；138.3 純擴散 σ²(t)=σ₀²+2Dt | `dar_step16`/`dar_solve16`/`dar_mass16`（權重場時間積分） |
| 139 瓦瑟斯坦權重測度流 | 一維等權 W₂²=(1/n)Σ(xᵢ−yᵢ)²（分位耦合）；McCann 插值 μ_t=(1−t)x⊕ty | 139.1 W₂=0 ⟺ 同點集；139.2 三角不等式；139.3 插值為定速測地線 W₂(μ_s,μ_t)=&#124;t−s&#124;·W₂(μ₀,μ₁) | `w2_sq_1d16`/`mccann16`（測度流插值） |
| 140 時間卷積權重核與記憶濾波 | 因果捲積 (k∗w)_t=Σ_{j≤t}k_jw_{t−j}；指數記憶 IIR m_t=αm_{t−1}+(1−α)w_t | 140.1 IIR ≡ 指數核捲積（截尾誤差界 α^m）；140.2 核質量守恆 Σk=1−α^m；140.3 線性捲積 = 零填充循環捲積 | `conv_causal16`/`exp_memory16`/`memory_half_life16`（記憶濾波） |
| 141 動力層與演化膠合 | 仿射演化層 φ(x)=ax+b 之膠合=合成 (a₁a₂, a₁b₂+b₁)；連續流 φ_t 精確解 | 141.1 膠合結合律（cocycle）；141.2 時間分割么半群 φ_t∘φ_s=φ_{t+s}；141.3 接縫連續（與 RK4 軌跡端點一致） | `glue_affine16`/`affine_flow16`/`glue_apply16`（演化合成） |
| 142 鞅與因果最佳傳輸計畫 | 耦合 π 之鞅缺陷 max_i&#124;E[Y&#124;xᵢ]−xᵢ&#124;；凸序 E[(X−t)₊]≤E[(Y−t)₊]；序貫合成 π¹∘π² | 142.1 鞅缺陷=0 ⟺ E[Y&#124;X]=X；142.2 Jensen 沿鞅傳輸（凸間隙≥0）；142.3 離散 Strassen（含負控制）；142.4 因果合成閉合 | `martingale_defect16`/`convex_order16`/`causal_compose16`（因果 OT） |
| 143 動態與時變圖拉普拉斯 | L=D−A；熱流 x'=x−dt·Lx；二次型 xᵀLx | 143.1 xᵀLx = ½Σᵢⱼwᵢⱼ(xᵢ−xⱼ)²（err=0）；143.2 L𝟙=0 且二次型=0 ⟺ 常數（連通）；143.3 熱能單調衰減 | `graph_laplacian16`/`heat_step16`（圖上擴散） |
| 144 時間解析度不變權重算子 | 週期線性插值細化（長度加倍）/抽樣限制；匹配物理尺度平滑 T_c、T_f | 144.1 完美重構 R∘M=id（err=0）；144.2 解析度不變 T_f∘M=M∘T_c（err=0）；144.3 金字塔逐級減半鏈 | `refine_lin16`/`restrict_sample16`/`pyramid16`（多解析度） |
| 145 連續時間圖與腦網權重流 | 共識 θ'=θ−dtLθ；Kuramoto θ'=θ+dt(ω+KΣw·sin Δ)；邊權重 OU w'=w−λdt(w−w̄) | 145.1 共識方差單調→0；145.2 兩節點相位鎖定 r→1；145.3 OU 收縮 =(1−λdt)^n（精確）並趨 e^{−λt} | `consensus_step16`/`kuramoto_step16`/`conn_flow16`（腦網權重流） |
| 146 時空解耦傅立葉與小波權重算子 | Haar aᵢ,dᵢ=(x₂ᵢ±x₂ᵢ₊₁)/√2；可分離 2D DFT（行列各以 `dft10`） | 146.1 完美重構＋Parseval ‖x‖²=‖a‖²+‖d‖²；146.2 2D Parseval Σ&#124;m&#124;²=Σ&#124;M&#124;²/(n₁n₂)；146.3 時空交換性（先列後行=先行後列） | `haar16`/`ihaar16`/`sep_dft16`（解耦譜算子） |
| 147 時間加權脈衝編碼權重 | 衰減脈衝 trace[b]=Σaᵢe^{−(t−tᵢ)/τ}（因果核）；能量 Σaᵢ²；閾值峰值解碼 | 147.1 分離脈衝（15τ）幅度重構 ≤ 1e-5；147.2 編碼平移協變（err≤1e-12）；147.3 解碼全數找回 | `impulse_encode16`/`spike_decode16`/`impulse_energy16`（脈衝編碼） |
| 148 流匹配與整流流迭代採樣 | 弓形路徑 z_t=(1−t)x₀+tx₁+h·sin(πt)；弦直化；彎曲度=對弦最大偏離 | 148.1 直線流 RK4 端點精確（任意步數）；148.2 CFM 損失於精確直線場=0；148.3 整流直化保端點且彎曲→0 | `chord16`/`path_curvature16`/`arch_path16`（整流採樣） |
| 149 多尺度均質化與慢快迭代分離 | 慢快 ẋ=(2+sin(t/ε))x、ẏ=1/ε；均質化係數 ā=週期平均 | 149.1 ⟨2+sin⟩=2（均質化係數）；149.2 x/X=e^{ε(1−cos(T/ε))} 且 &#124;x−X&#124;≤X(e^{2ε}−1)；149.3 分離迭代=解析解（≤1e-4） | `slow_fast_step16`/`avg_coeff16`（多尺度分離） |
| 150 隨機近似與多時間尺度雙迴圈迭代 | RM 步長 aₙ=a₀/(n+2)^expo；θ'=θ−a(θ−θ*)；雙迴圈：內 b 快跟蹤、外 a 慢更新 | 150.1 精確收斂 &#124;θₙ−θ*&#124;=&#124;θ₀−θ*&#124;/(n+1)（telescoping）；150.2 Σaₙ=∞ 且 Σaₙ²<∞（部分和驗證）；150.3 快慢分離跟蹤（含負控制） | `rm_quadratic16`/`two_timescale16`（隨機近似） |


## 7. 十三條方法憑證（M25–M37，執行見證，13 條）

| 案例 | 狀態 | 裕度／指標 | 執行見證 |
|---|---|---|---|
| M25 138 權重空間擴散—平流—反應方程 | PASS | 0.000000 | 138.1 CFL=1 純平流精確平移：一步誤差 0.000；四步回原誤差 0.000 |
| M26 139 瓦瑟斯坦權重測度流 | PASS | 0.000000 | 139.3 定速測地線：W₂(μ_{.25},μ_{.75})=0.7906 = 0.5·W₂(μ₀,μ₁)=0.7906 |
| M27 140 時間卷積權重核與記憶濾波 | PASS | 0.000000 | 140.1 IIR≡指數核捲積：誤差 0.000；核質量 1.000 = 1−α⁴⁰（守恆 140.2）；半衰期 1.000 |
| M28 141 動力層與演化膠合 | PASS | 0.000000 | 141.3 接縫連續：RK4 軌跡端點誤差 0.000；兩段膠合誤差 0.000 |
| M29 142 鞅與因果最佳傳輸計畫 | PASS | 1.000000 | 142.1 鞅缺陷 0.000（E[Y&#124;X]=X）；142.2 Jensen：仿射間隙 0.000、凸（z²）間隙 1.000 > 0 |
| M30 143 動態與時變圖拉普拉斯 | PASS | 0.000000 | 143.1 二次型恆等式：xᵀLx=2.000 = ½Σw(xᵢ−xⱼ)²=2.000 |
| M31 144 時間解析度不變權重算子 | PASS | 0.000000 | 144.2 解析度不變 T_f∘refine = refine∘T_c：誤差 0.000 |
| M32 145 連續時間圖與腦網權重流 | PASS | 0.000000 | 145.2 Kuramoto 鎖定：&#124;Δθ&#124;=0.000；同步序 r=1.000000 |
| M33 146 時空解耦傅立葉與小波權重算子 | PASS | 0.000000 | 146.1 Haar 重構誤差 0.000；Parseval ‖x‖²=38.750 = ‖a‖²+‖d‖²=38.750 |
| M34 147 時間加權脈衝編碼權重 | PASS | 0.000010 | 147.1 幅度重構誤差 0.000；147.3 解碼 3/3=true；能量 Σa²=1.890 |
| M35 148 流匹配與整流流迭代採樣 | PASS | 0.300000 | 148.3 整流直化：彎曲度 0.300→0.000；端點偏移 0.000 |
| M36 149 多尺度均質化與慢快迭代分離 | PASS | 0.555160 | 149.2 均質化漸近：x/X=1.030038 vs exp(ε(1−cos))=1.030038；&#124;x−X&#124;=0.2220 ≤ Cε 界 0.7771 |
| M37 150 隨機近似與多時間尺度雙迴圈迭代 | PASS | 0.000000 | 150.1 RM 精確收斂：&#124;θ₁₀₀&#124;=0.029703 = &#124;θ₀&#124;/101=0.029703 |


## 8. 動力學憑證清單（37 條，即時計算）

| 憑證 | 狀態 | 見證 |
|---|---|---|
| 138.1 CFL=1 精確平移 | PASS | 138.1 CFL=1 純平流精確平移：一步誤差 0.000；四步回原誤差 0.000 |
| 138.2 離散極大原理 | PASS | 138.2 極大原理：max 3.000→0.304；min 0.100→0.226 |
| 138.3 純擴散高斯變異數 σ²=σ₀²+2Dt | PASS | 138.3 純擴散高斯變異數：σ²(1)=5.0000 vs 理論 5.0000（σ₀²+2Dt） |
| 139.1 W₂=0 ⟺ 同點 | PASS | 139.1 W₂²(x,x)=0.000；W₂²(x,y)=0.188 > 0 |
| 139.2 三角不等式 | PASS | 139.2 三角不等式：W₂(a,c)=1.7321 ≤ W₂(a,b)+W₂(b,c)=2.3452 |
| 139.3 McCann 定速測地線 | PASS | 139.3 定速測地線：W₂(μ_{.25},μ_{.75})=0.7906 = 0.5·W₂(μ₀,μ₁)=0.7906 |
| 140.1 IIR ≡ 指數核捲積（截尾） | PASS | 140.1 IIR≡指數核捲積：誤差 0.000；核質量 1.000 = 1−α⁴⁰（守恆 140.2）；半衰期 1.000 |
| 140.3 線性捲積 = 零填充循環捲積（復用） | PASS | 140.3 線性捲積 = 零填充循環捲積（復用 circular_conv10）：逐點誤差 0.000 |
| 141.1 膠合結合律（cocycle） | PASS | 141.1 膠合結合律（cocycle）：誤差 0.000 |
| 141.2 時間分割么半群 | PASS | 141.2 么半群膠合：φ_{0.6}∘φ_{0.4} vs φ_{1.0} 誤差 0.000 |
| 141.3 接縫連續（RK4 一致） | PASS | 141.3 接縫連續：RK4 軌跡端點誤差 0.000；兩段膠合誤差 0.000 |
| 142.1 鞅缺陷=0 ⟺ E[Y&#124;X]=X | PASS | 142.1 鞅缺陷 0.000（E[Y&#124;X]=X）；142.2 Jensen：仿射間隙 0.000、凸（z²）間隙 1.000 > 0 |
| 142.3 離散 Strassen（含負控制） | PASS | 142.3 Strassen 離散版：X ≤cx Y = true；反向（負控制）= false |
| 142.4 因果計畫合成 | PASS | 142.4 因果合成 π¹∘π² = π 直接計畫：誤差 0.000；合成後鞅缺陷 0.000 |
| 143.1 二次型恆等式 xᵀLx=½Σw(xᵢ−xⱼ)² | PASS | 143.1 二次型恆等式：xᵀLx=2.000 = ½Σw(xᵢ−xⱼ)²=2.000 |
| 143.2 L𝟙=0 與核判定 | PASS | 143.2 L𝟙=0 誤差 0.000；常數 xᵀLx=0.000；非常數 xᵀLx=1.250 > 0 |
| 143.3 熱流能量單調衰減 | PASS | 143.3 熱流能量單調=true；E: 2.0000→0.0001 |
| 144.1 完美重構 R∘M=id | PASS | 144.1 完美重構 restrict∘refine=id：誤差 0.000 |
| 144.2 解析度不變 T_f∘M=M∘T_c | PASS | 144.2 解析度不變 T_f∘refine = refine∘T_c：誤差 0.000 |
| 144.3 金字塔尺度鏈 | PASS | 144.3 金字塔 8→4→2→1 長度鏈=true；首點抽樣=true |
| 145.1 共識方差單調→0 | PASS | 145.1 共識方差單調=true；Var 2.0000→0.0000 |
| 145.2 Kuramoto 相位鎖定 r→1 | PASS | 145.2 Kuramoto 鎖定：&#124;Δθ&#124;=0.000；同步序 r=1.000000 |
| 145.3 OU 精確收縮 (1−λdt)^n | PASS | 145.3 OU 收縮：數值 1.2115 = (1−λdt)^n·err₀=1.2115；連續極限 1.2131 |
| 146.1 Haar 完美重構 + Parseval | PASS | 146.1 Haar 重構誤差 0.000；Parseval ‖x‖²=38.750 = ‖a‖²+‖d‖²=38.750 |
| 146.2 可分離 2D Parseval（復用 dft10） | PASS | 146.2 可分離 Parseval：Σ&#124;m&#124;²=1496.000 = Σ&#124;M&#124;²/16=1496.000 |
| 146.3 時空解耦交換性 | PASS | 146.3 時空解耦交換性（先列後行=先行後列）：誤差 0.000 |
| 147.1 分離脈衝幅度重構 ≤ 1e-5 | PASS | 147.1 幅度重構誤差 0.000；147.3 解碼 3/3=true；能量 Σa²=1.890 |
| 147.2 編碼平移協變 | PASS | 147.2 平移協變（+10 格）：誤差 0.000 |
| 148.1 直線流 RK4 端點精確 | PASS | 148.1 直線流 RK4 採樣精確到端點（步數 2/3/7/16）：誤差 0.000 |
| 148.2 CFM 於精確直線場 = 0（復用） | PASS | 148.2 CFM 損失於精確直線速度場 = 0.000（復用 cfm_loss10） |
| 148.3 整流直化保端點、彎曲→0 | PASS | 148.3 整流直化：彎曲度 0.300→0.000；端點偏移 0.000 |
| 149.1 快變量均質化係數 = 2 | PASS | 149.1 快變量均質化係數 ā=2.000000 = 2（sin 週期均值 0） |
| 149.2 均質化漸近比值與 O(ε) 界 | PASS | 149.2 均質化漸近：x/X=1.030038 vs exp(ε(1−cos))=1.030038；&#124;x−X&#124;=0.2220 ≤ Cε 界 0.7771 |
| 149.3 慢快分離迭代 = 解析解 | PASS | 149.3 慢快分離迭代 vs 解析：x=7.611011、解析 7.611010、相對誤差 0.000 |
| 150.1 RM 精確收斂 err₀/(n+1) | PASS | 150.1 RM 精確收斂：&#124;θ₁₀₀&#124;=0.029703 = &#124;θ₀&#124;/101=0.029703 |
| 150.2 步長條件 Σa=∞, Σa²<∞ | PASS | 150.2 步長條件：Σa=8.7877 ≥ 8.5（發散）；Σa²=0.6448 ≤ 0.65（收斂） |
| 150.3 雙時間尺度分離（含負控制） | PASS | 150.3 雙時間尺度：快跟蹤誤差 0.000 ≤ 1e-3；無分離對照 1.637 ≥ 1；慢變量 θ=0.014925 = 3/201（RM 精確率） |


## 9. 函式總表（功用說明／依賴的函式或函數／相關定理）

| 函式 | 功用說明 | 依賴 | 相關定理 |
|---|---|---|---|
| `max16`/`min16`/`fbool16` | Double 取大取小、Bool 印字串（不依賴 core 方法面） | 無（純內建） | 通用工具 |
| `dar_step16` | DAR 權重場一步顯式 Euler（週期；擴散中心差分、平流迎風、線性反應） | Array 迴圈 | 138.1/138.2/138.3 |
| `dar_solve16` | 迭代 n 步 DAR 演化（權重場時間積分） | `dar_step16` | 138.1（四步回原） |
| `dar_mass16` | 權重場總質量 ∫w dx（矩形和） | 無 | 138.3（質量歸一） |
| `dar_shift_cert16` | 138.1 證書：CFL=1 純平流精確平移＋四步回原 | `dar_step16`/`dar_solve16` | 138.1（CFL=1 零誤差） |
| `dar_max_principle_cert16` | 138.2 證書：純擴散+衰減反應極大原理（max 不增、min 不減、保號） | `dar_solve16` | 138.2（離散極大原理） |
| `dar_gaussian_cert16` | 138.3 證書：純擴散高斯變異數增長 σ²=σ₀²+2Dt（5% 容差） | `dar_solve16`/`dar_mass16`/`@math.exp` | 138.3（擴散自相似解） |
| `w2_sq_1d16` | 一維等權 W₂²（內部排序分位耦合，不動輸入） | `sorted_copy`（r_linalg_core） | 139.1/139.2/139.3 |
| `mccann16` | McCann 位移插值 μ_t=(1−t)x⊕ty | 無 | 139.3（定速測地線） |
| `w2_identity_cert16` | 139.1 證書：W₂=0 ⟺ 同點、異點為正 | `w2_sq_1d16` | 139.1 |
| `w2_triangle_cert16` | 139.2 證書：三角不等式 W₂(a,c)≤W₂(a,b)+W₂(b,c) | `w2_sq_1d16` | 139.2 |
| `mccann_metric_cert16` | 139.3 證書：插值定速 W₂(μ_.25,μ_.75)=0.5·W₂(μ₀,μ₁) | `w2_sq_1d16`/`mccann16` | 139.3 |
| `conv_causal16` | 因果離散捲積（記憶核濾波） | Array 迴圈 | 140.1/140.3 |
| `exp_memory16` | 指數記憶 IIR 遞歸 m=αm+(1−α)w | Array 迴圈 | 140.1（IIR≡核捲積） |
| `memory_half_life16` | 指數核半衰期 t½=ln(1/2)/ln(α) | `@math.ln` | 140.1（記憶時間尺度） |
| `conv_iir_equiv_cert16` | 140.1+140.2 證書：IIR≡指數核捲積（截尾）＋核質量守恆＋半衰期 | `exp_memory16`/`conv_causal16`/`memory_half_life16`/`@math.pow` | 140.1/140.2 |
| `conv_circular_reuse_cert16` | 140.3 證書：線性捲積 = 零填充循環捲積（逐點比對） | `conv_causal16`/`circular_conv10`（r_operator10 復用） | 140.3 |
| `glue_affine16` | 仿射演化層膠合=合成 (a₁a₂, a₁b₂+b₁) | 無 | 141.1（cocycle）/141.2（么半群） |
| `glue_apply16` | 仿射層作用 φ(x)=ax+b | 無 | 141.3 |
| `affine_flow16` | 連續流 ẋ=λx+c 之精確演化 φ_t（λ=0 退化分支） | `@math.exp` | 141.2（么半群）/141.3 |
| `glue_assoc_cert16` | 141.1 證書：膠合結合律 (p∘q)∘r=p∘(q∘r)（err=0） | `glue_affine16` | 141.1 |
| `glue_semigroup_cert16` | 141.2 證書：φ_t 膠合 φ_s = φ_{t+s}（err≤1e-12） | `glue_affine16`/`affine_flow16` | 141.2 |
| `glue_seam_cert16` | 141.3 證書：膠合端點 = RK4 連續軌跡端點＋兩段膠合同值 | `flow_trajectory10`（r_flow10 復用）/`affine_flow16`/`glue_affine16`/`glue_apply16` | 141.3（接縫連續） |
| `martingale_defect16` | 離散耦合之鞅缺陷 max&#124;E[Y&#124;xᵢ]−xᵢ&#124;（含非負/行質量校驗） | Array 迴圈 | 142.1/142.2 |
| `convex_order16` | 離散凸序判定（等均值＋(z−t)₊ 網格 Strassen 條件） | Array 迴圈 | 142.3（離散 Strassen） |
| `causal_compose16` | 兩階段因果計畫合成 π¹∘π²（π² 行=條件機率校驗） | Array 迴圈 | 142.4（序貫閉合） |
| `martingale_jensen_cert16` | 142.1+142.2 證書：缺陷=0 ⟺ E[Y&#124;X]=X；仿射間隙=0、凸（z²）間隙>0 | `martingale_defect16` | 142.1/142.2（Jensen 沿鞅） |
| `strassen_discrete_cert16` | 142.3 證書：X ≤cx Y 成立、反向失敗（負控制） | `convex_order16` | 142.3 |
| `causal_plan_cert16` | 142.4 證書：合成計畫=直接計畫（err=0）且合成後缺陷=0 | `causal_compose16`/`martingale_defect16` | 142.4 |
| `graph_laplacian16` | 對稱非負鄰接 → 圖拉普拉斯 L=D−A（含校驗） | Array 迴圈 | 143.1/143.2 |
| `lap_quad16` | 二次型 xᵀLx | Array 迴圈 | 143.1 |
| `heat_step16` | 圖熱流一步 x'=x−dt·Lx | `graph_laplacian16` | 143.3 |
| `lap_quadratic_cert16` | 143.1 證書：xᵀLx = ½Σw(xᵢ−xⱼ)²（err=0） | `graph_laplacian16`/`lap_quad16` | 143.1 |
| `lap_kernel_cert16` | 143.2 證書：L𝟙=0；常數零能量、非常數正能量 | `graph_laplacian16`/`lap_quad16` | 143.2（核=常數） |
| `heat_energy_cert16` | 143.3 證書：熱能單調衰減且 ≤1e-3·E₀（50 步） | `graph_laplacian16`/`lap_quad16`/`heat_step16` | 143.3 |
| `refine_lin16` | 週期線性插值細化（解析度加倍） | Array 迴圈 | 144.1/144.2 |
| `restrict_sample16` | 抽樣限制（偶數點下採樣） | Array 迴圈 | 144.1 |
| `shift_avg16` | 粗網格平滑 (xᵢ+xᵢ₊₁)/2（週期） | Array 迴圈 | 144.2 |
| `shift_avg_fine16` | 細網格平滑 (yᵢ+yᵢ₊₂)/2（週期、匹配物理尺度） | Array 迴圈 | 144.2 |
| `pyramid16` | 多解析度金字塔（逐級下採樣鏈） | `restrict_sample16` | 144.3 |
| `refine_restrict_cert16` | 144.1 證書：R∘M=id（err=0） | `refine_lin16`/`restrict_sample16` | 144.1 |
| `resolution_invariant_cert16` | 144.2 證書：T_f∘M=M∘T_c（err=0，解析度不變） | `refine_lin16`/`shift_avg16`/`shift_avg_fine16` | 144.2 |
| `pyramid_cert16` | 144.3 證書：金字塔 8→4→2→1 尺度鏈正確 | `pyramid16` | 144.3 |
| `consensus_step16` | 共識梯度流一步 θ'=θ−dtLθ | `heat_step16`（=graph_laplacian16） | 145.1 |
| `kuramoto_step16` | Kuramoto 加權耦合一步（相位） | `@math.sin` | 145.2 |
| `sync_order16` | 相位同步序參量 r=&#124;Σe^{iθ}&#124;/n | `@math.sin`/`@math.cos` | 145.2 |
| `conn_flow16` | 邊權重 OU 平均回歸流 w'=w−λdt(w−w̄) | Array 迴圈 | 145.3 |
| `consensus_var_cert16` | 145.1 證書：方差單調衰減且→0（200 步） | `consensus_step16` | 145.1 |
| `kuramoto_sync_cert16` | 145.2 證書：兩節點相位鎖 &#124;Δθ&#124;≤1e-8、r→1 | `kuramoto_step16`/`sync_order16` | 145.2 |
| `conn_contraction_cert16` | 145.3 證書：OU 收縮=(1−λdt)^n（精確）趨 e^{−λt} | `conn_flow16`/`@math.pow`/`@math.exp` | 145.3 |
| `haar16` | 一維 Haar 分析（正交近似/細節） | Array 迴圈 | 146.1 |
| `ihaar16` | 一維 Haar 綜合（逆變換） | Array 迴圈 | 146.1（完美重構） |
| `sep_dft16` | 可分離 2D 譜變換（先列後行，複數線性分解） | `dft10`（r_operator10 復用） | 146.2/146.3 |
| `haar_energy_cert16` | 146.1 證書：完美重構＋Parseval（err=0） | `haar16`/`ihaar16` | 146.1 |
| `sep_parseval_cert16` | 146.2 證書：2D Parseval Σ&#124;m&#124;²=Σ&#124;M&#124;²/(n₁n₂) | `sep_dft16` | 146.2 |
| `decouple_commute_cert16` | 146.3 證書：時空交換性（先列後行=先行後列，轉置對照） | `sep_dft16` | 146.3 |
| `impulse_encode16` | 衰減脈衝編碼（因果指數核軌跡） | `@math.exp` | 147.1/147.2 |
| `impulse_energy16` | 脈衝編碼能量 Σaᵢ² | 無 | 147.1（能量度量） |
| `spike_decode16` | 閾值+峰值脈衝解碼（時間/幅度） | Array 迴圈 | 147.3 |
| `decay_recon_cert16` | 147.1+147.3 證書：分離脈衝幅度重構 ≤1e-5＋解碼 3/3＋能量 | `impulse_encode16`/`spike_decode16`/`impulse_energy16` | 147.1/147.3 |
| `shift_covariant_cert16` | 147.2 證書：編碼平移協變（+10 格，err≤1e-12） | `impulse_encode16` | 147.2 |
| `chord16` | 離散路徑弦直化（保端點線性插值） | Array 迴圈 | 148.3 |
| `path_curvature16` | 路徑彎曲度（對弦最大偏離） | `chord16` | 148.3 |
| `arch_path16` | 弓形路徑（初版彎曲耦合 z_t=直線+h·sin πt） | `@math.sin` | 148.3 |
| `rf_euler_exact_cert16` | 148.1 證書：直線流 RK4 採樣端點精確（步數 2/3/7/16） | `flow_trajectory10`（r_flow10 復用） | 148.1 |
| `cfm_straight_zero_cert16` | 148.2 證書：CFM 損失於精確直線場=0 | `cfm_loss10`（r_flow10 復用） | 148.2 |
| `reflow_straightness_cert16` | 148.3 證書：整流直化保端點、彎曲 0.3→0 | `arch_path16`/`path_curvature16`/`chord16` | 148.3 |
| `slow_fast_step16` | 慢快一步（指數中點：快相位 y+=sub/ε、慢 x 乘 exp） | `@math.exp`/`@math.sin` | 149.2/149.3 |
| `avg_coeff16` | 均質化係數：a(y)=2+sin(y) 週期平均 | `@math.sin` | 149.1 |
| `fast_average_cert16` | 149.1 證書：快變量平均=2（360 點） | `avg_coeff16` | 149.1 |
| `averaging_asymptotic_cert16` | 149.2 證書：全系統 vs 均質化比值=exp(ε(1−cos))＋O(ε) 界 | `flow_trajectory10`（r_flow10 復用）/`@math.exp`/`@math.sin`/`@math.cos` | 149.2 |
| `slow_fast_split_cert16` | 149.3 證書：分離迭代（2000 子步）=解析解（≤1e-4） | `slow_fast_step16`/`@math.exp`/`@math.cos` | 149.3 |
| `rm_step_size16` | Robbins–Monro 步長 aₙ=a₀/(n+2)^expo | `@math.pow` | 150.2（步長條件） |
| `rm_quadratic16` | 二次型 RM 軌跡 θ'=θ−a(θ−θ*)（零噪聲可重現核心） | `rm_step_size16` | 150.1（telescoping 精確解） |
| `sa_partial_sums16` | 步長部分和 (Σa, Σa²)（條件驗證） | `rm_step_size16` | 150.2 |
| `two_timescale16` | 雙時間尺度雙迴圈（內 b 快跟蹤、外 a 慢更新） | `rm_step_size16` | 150.3 |
| `rm_convergence_cert16` | 150.1 證書：&#124;θ₁₀₀&#124;=&#124;θ₀&#124;/101（精確 telescoping） | `rm_quadratic16` | 150.1 |
| `sa_step_size_cert16` | 150.2 證書：Σa≥8.5（∞）、Σa²≤0.65（<∞） | `sa_partial_sums16` | 150.2 |
| `timescale_separation_cert16` | 150.3 證書：快跟蹤 ≤1e-3；無分離對照 ≥1（負控制） | `two_timescale16` | 150.3 |
| `brenier_pairs16` | 離散 Brenier 配對（`sorted_copy` 分位重排）＝二次成本最優映射支撐 | `sorted_copy`（r_linalg_core） | 139 Brenier/McCann |
| `brenier_unique_d16` | Brenier 證書：循環單調＋120 排列窮舉唯一 argmin | `brenier_pairs16`/`gen_perms16` | Brenier 唯一性（離散） |
| `w2_metric_axioms_d16` | P₂ 度量公理（非負/對稱/同一性/三角）於隨機三元組 | `w2_sq_1d16`/`Rng`/`rand_cloud16` | P₂(X) 度量公理 |
| `mccann_otto_d16` | Otto 測地線：全 s<t 對 W₂(μ_s,μ_t)=&#124;t−s&#124;W₂ | `w2_sq_1d16`/`mccann16` | McCann/Otto 定速測地線 |
| `conv_full16`/`l1_norm16` | 完整線性捲積（代數乘法）；ℓ¹ 範數 | `conv_causal16` | 140 捲積代數 |
| `banach_conv_d16` | Banach 代數公理：結合律/分配律/次乘性 | `conv_full16`/`l1_norm16` | ℓ¹ Banach 代數 |
| `iir_tail_bound_d16` | 截尾收斂界 α^m·max&#124;w&#124;（w≡1 銳利達界） | `exp_memory16`/`conv_causal16`/`@math.pow` | 級數收斂誤差界 α^m |
| `transfer_fn_d16` | 傳遞函數 H(e^{iω})=(1−α)/(1−αe^{−iω}) 與截尾核譜等價 | `dft10`（r_operator10 復用）/`@math.pow` | LTI 傳遞函數等價性 |
| `poly_square16`/`poly_integrate16`/`poly_eval16` | 多項式平方/積分/Horner 求值（Picard 核心） | Array 迴圈 | 141 Picard 迭代 |
| `picard_iterate16` | Picard 逐步逼近 x_{k+1}=1+∫x_k²（精確多項式迭代） | `poly_square16`/`poly_integrate16`/`poly_eval16` | Picard–Lindelöf |
| `picard_lindelof_d16` | Picard 12 階＝解析解＝RK4 三方一致＋壓縮證據 | `picard_iterate16`/`flow_trajectory10`（復用） | Picard–Lindelöf（局部 Lipschitz ⇒ 唯一解） |
| `nonauto_flow16` | 非自治流 φ(t,s)=exp(sin t−sin s)（ẋ=cos(t)x） | `@math.exp`/`@math.sin` | 141 上循環 |
| `cocycle_nonauto_d16` | 非自治上循環 φ(t,s)∘φ(s,r)=φ(t,r)（膠合合成） | `glue_affine16`/`glue_apply16`/`nonauto_flow16` | Cocycle 結合律 |
| `strassen_equiv_d16` | Strassen 等價：構造性鞅耦合＋凸序＋Jensen＋反向負見證 | `martingale_defect16`/`convex_order16` | Strassen 1965（離散等價） |
| `causal_closure_d16` | 因果計畫三段合成結合律＋條件機率閉合 | `causal_compose16` | Backhoff-Veraguas 因果閉合 |
| `dft_unitary_d16` | DFT 酉算子：U=F/√n 之 UU*=I（n=8 全元素） | `dft10`（復用） | Plancherel（矩陣形式） |
| `mra_decompose16`/`mra_reconstruct16` | 多層 Haar MRA 分解/重建（多解析度分析） | `haar16`/`ihaar16` | MRA 正交多解析度 |
| `mra_plancherel_d16` | MRA 完美重構＋能量守恆＋隨機 12/12 零例外 | `mra_decompose16`/`mra_reconstruct16`/`haar16`/`Rng` | MRA 酉性/Plancherel |
| `conv_theorem_d16` | 打通A：IDFT(DFT(k)⊙DFT(w))=k⊛w（捲積定理） | `dft10`/`idft10`/`circular_conv10`（全復用） | 捲積定理（140↔146） |
| `mccann_geodesic_flow_d16` | 打通B：測地線三角取等＋平移特例=仿射流 | `mccann16`/`w2_sq_1d16`/`affine_flow16` | 測地線=度量流（139↔141） |
| `iir_flow_link_d16` | 打通C：α=e^{−λdt} 時 αⁿ≡e^{−λn dt}＋半衰期一致 | `affine_flow16`/`memory_half_life16`/`@math.exp` | IIR=連續流離散化（140↔141） |


## 10. 深度定理補強與打通鏈（15 條，即時計算）

五大量論全量驗證：139 Brenier 唯一最優映射（120 排列窮舉）＋P₂ 度量公理＋Otto 定速測地線；
140 ℓ¹ Banach 捲積代數（結合/分配/次乘性）＋截尾界 α^m（銳利）＋傳遞函數 H(e^{iω}) 等價；
141 Picard–Lindelöf（Picard=解析解=RK4 三方一致）＋非自治上循環；
142 Strassen 等價（構造性 ⟸＋Jensen ⟹＋反向負見證）＋因果三段合成閉合；
146 DFT 酉算子 UU*=I（Plancherel）＋多層 Haar MRA 完美重構（隨機 12/12 零例外）。
打通鏈三條：捲積定理（140↔146）、測地線=度量流（139↔141）、IIR=連續流離散化（140↔141）。

| 深度憑證 | 狀態 | 見證 |
|---|---|---|
| 139B Brenier 唯一最優映射（120 排列窮舉） | PASS | 139B Brenier 唯一最優映射：單調配對循環單調=true；120 排列窮舉 argmin 唯一=true（成本 3.1700） |
| 139M P₂ 度量公理（隨機三元組） | PASS | 139M P₂ 度量公理（4 隨機三元組）：同一性=true；對稱誤差 0.000；三角違反 0.000；最小異點距離 0.525 |
| 139O Otto 定速測地線（全 s<t 對） | PASS | 139O Otto 定速測地線（15 對 s<t）：max &#124;W₂(μ_s,μ_t)−&#124;t−s&#124;W₂&#124; = 0.000 |
| 140B Banach 捲積代數（結合/分配/次乘性） | PASS | 140B Banach 代數：結合律誤差 0.000、分配律誤差 0.000、‖k∗w‖₁=16.000 ≤ ‖k‖₁‖w‖₁=19.500 |
| 140T IIR 截尾界 α^m（銳利達界） | PASS | 140T 截尾界 α^m=0.003906：w≡1 誤差 0.003906（銳利達界）；&#124;w&#124;≤2.4 誤差 0.005491 ≤ 0.009375 |
| 140H 傳遞函數 H(e^{iω}) 等價 | PASS | 140H 傳遞函數等價（64 頻點）：max &#124;K_m(ω)−H(e^{iω})&#124; = 0.013841 ≤ α^m = 0.013841 |
| 141P Picard–Lindelöf 三方一致 | PASS | 141P Picard–Lindelöf：12 階逼近誤差 0.000、RK4 誤差 0.000（解析 1.333333）；最大壓縮比 0.271 |
| 141C 非自治上循環 Cocycle | PASS | 141C 非自治上循環 φ(t,s)∘φ(s,r)=φ(t,r)：誤差 0.000 |
| 142S Strassen 等價（構造⟸＋Jensen⟹＋負見證） | PASS | 142S Strassen 等價：構造性鞅缺陷 0.000（⟸）；凸序 X≤cx Y=true（⟹）；Jensen=true；反向=false（負見證） |
| 142K 因果計畫三段合成閉合 | PASS | 142K 因果閉合：(π¹∘π²)∘π³ = π¹∘(π²∘π³) 誤差 0.000；結果為條件機率計畫=true |
| 146U DFT 酉算子 UU*=I | PASS | 146U DFT 酉算子（n=8）：UU* = I 最大誤差 0.000 |
| 146W MRA/Plancherel（隨機 12/12 零例外） | PASS | 146W MRA/Plancherel：三層重構誤差 0.000、能量誤差 0.000；隨機 12/12 零例外（max 0.000） |
| 打通A 卷積定理（140↔146） | PASS | 打通 A 卷積定理（140↔146）：IDFT(DFT(k)⊙DFT(w)) = k⊛w 誤差 0.000 |
| 打通B 測地線=度量流（139↔141） | PASS | 打通 B 測地線=度量流（139↔141）：三角取等誤差 0.000；平移特例=仿射流誤差 0.000 |
| 打通C IIR=連續流離散化（140↔141） | PASS | 打通 C IIR=連續流離散化（140↔141）：αⁿ vs e^{−λn dt} 最大誤差 0.000；半衰期一致性誤差 0.000 |


## 11. trusted surface（誠實邊界）

| 項目 | 界線 |
|---|---|
| DAR（138） | 顯式 Euler 穩定性以 CFL/步長假設為前提；138.3 高斯驗證是 256 點網格近似（5% 容差），不是連續解的存在唯一性證明 |
| W₂（139） | 只做一維等權分位耦合（非一般 LP 最優傳輸）；三角不等式是有限樣本數值驗證，非符號證明 |
| 捲積記憶（140） | IIR ≡ 指數核是**截尾**等式（α⁴⁰ 顯式界）；非無限序列極限；140.3 需零填充至 n+&#124;k&#124;−1（否則 wrap-around） |
| 膠合（141） | 仿射演化層類（非一般神經動力層）；141.3 是與 RK4 的數值一致性（1e-8），非形式化 ODE 語義 |
| 鞅 OT（142） | 有限離散耦合；凸序以 (z−t)₊ 網格檢驗（連續 t 網格化）；Strassen 是離散版（連續版需測度論前提） |
| 圖拉普拉斯（143） | 對稱非負權圖；熱流單調性以穩定步長（dt·λmax < 2）為前提 |
| 解析度（144） | 週期邊界線性插值類（非一般小波理論）；144.2 交換性只在匹配物理尺度（T_f 半徑 2）成立 |
| 腦網流（145） | Kuramoto 為全耦合簡化；145.2 只驗兩節點鎖定；OU 是線性收縮模型（非隨機 SDE） |
| 譜/小波（146） | Haar 是最簡正交小波（一層）；2D 為可分離矩形情形（非不可分 2D 小波） |
| 脈衝編碼（147） | 指數衰減因果核；147.1 重構假設脈衝間距 15τ（分離假設）；解碼為閾值+峰值啟發式 |
| 整流流（148） | 一維離散路徑直化（非連續流場學習/重流匹配訓練）；端點保持是構造性質 |
| 均質化（149） | 單一週期快變量（ε→0 漸近的計算驗證）；非一般 Γ 收斂/多尺度隨機均質化 |
| 隨機近似（150） | 零噪聲核心（M=0 可重現）；150.1 精確解只對 aₙ=1/(n+2) 成立；一般步長只驗證 Σa、Σa² 條件 |

## 12. 測試與重現

```bash
export PATH="$HOME/.moon/bin:$PATH"
moon update
moon fmt && moon info
moon check --deny-warn
moon run cli -- round16
moon run cli -- suite
moon run cli -- report16 > report16.md
moon run cli -- timing
moon test --target wasm
moon test --target wasm --release
bash scripts/verify_phase34.sh
bash scripts/verify_phase012.sh
```

`report16` 由上述指令產生，內容與 `round16_examples` 的執行結果同步；`binding` 參數保留給證明綁定（本輪全部案例在 `Verified` 與 `UnverifiedCache` 下同值）。

證明綁定：BoundToSource（proof_items13 全數計入）。

