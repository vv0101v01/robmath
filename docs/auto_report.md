# RoB-Math 計算報告（自動生成）

> 本檔由 `moon run robmath/cli -- report` 產生，**所有數字皆為執行結果**，無硬編碼數值。
> 名詞定義（計算機／數學／演算法）見 `docs/requirements.md`，函式總表見 `docs/functions.md`。

## 1. 一百五十一個數學名詞（計算機定義／數學定義／演算法／定理）

| # | 數學名詞 | 計算機表示 | 數學定義 | 演算法實現 | 衍生定理及驗證結果 |
|---|---|---|---|---|---|
| 01 | Kleene 三值邏輯 | `K3` 列舉（位元平面編碼）＋ `K3::kand/kor/knot` | 真值集 D={U,T,F}，U≤T≤F，x∧y=min、x∨y=max、¬x=F−x（Kleene 強邏輯 K₃） | 以雙位元平面（is_T, is_F）編碼三值，逐位元做 and/or；真值表 3×3 全枚舉 | K3.10 K₃ 與 `@rt.Trit` 於 {U,T,F} 上 27 組全等 |
| 02 | Łukasiewicz 三值邏輯 | `L3{v}`＋`luka_tnorm/luka_implies`（`@rt.trit_luka`） | Ł₃=({0,½,1}, ⊙=max(0,x+y−1), →=min(1,1−x+y), ¬x=1−x) | 343 組 (x,y,z) 枚舉驗伴隨律；49 組與 `@rt` 逐值比對 | L1 x⊙y≤z ⟺ y≤(x→z)（殘餘格 ⇒ 可做真值度推理） |
| 03 | Belnap 四值邏輯 | `B4::kand/kor/oplus/otimes`（雙格位元運算） | B₄={N,F,T,B} 上並存真值序 ≤_t 與知識序 ≤_k 的雙格（bilattice） | 4×4=64 組全枚舉檢分配律／De Morgan／交錯性 | B4.1a (B₄,∧,∨) 為分配格（64 組） |
| 04 | 連續流演化 | `Hybrid::flow_step`（仿射流 φ_t） | ẋ=ax+b ⇒ φ_t(x)=e^{at}x+(b/a)(e^{at}−1)，{φ_t} 為單參數么半群 | 解析解一步到位；另以 k 次小步合成比對（零模擬誤差驗證） | H1 φ_{t+s}=φ_t∘φ_s（err=0） |
| 05 | 離散跳變映射 | `Hybrid::step` / `doubling_map` / `contraction_map` | 離散映射 x_{n+1}=f(x_n)；Lyapunov 指數 λ=lim (1/n)Σ ln&#124;f′(x_i)&#124; | 迭代 200 步估 λ（doubling 得 ln2、contraction 得 −ln2） | H10 λ(doubling)=ln2、λ(contraction)=−ln2 |
| 06 | 切換信號控制律 | `switch_control_law` / `WaterTank::control`（三層優先序） | 切換訊號 σ:[0,T]→Q 滿足駐留時間 σ 在每段 ≥ d_min | 模擬水位系統 400 步，計數切換次數並與 ⌈T/d_min⌉+1 比較 | H3 切換次數 ≤ ⌈T/d_min⌉+1 |
| 07 | 條件 Shannon 熵 H(X&#124;Y) | `cond_entropy_xy`（轉置聯合分布 + `@rt` 熵） | H(X&#124;Y)=−Σ_{x,y} p(x,y) log₂ p(x&#124;y)=H(X,Y)−H(Y) | 建 3×3 聯合分布，分別算 H(XY)、H(Y)、H(X) 後取差 | E1 H(X&#124;Y)≥0；E2 H(X,Y)=H(Y)+H(X&#124;Y) |
| 08 | 熵鏈式法則 | `chain_residual` / `chain_cert` | H(X₁,…,X_n)=Σ_i H(X_i&#124;X_1…X_{i−1})（歸納即得；差異熵同理） | 計算三元殘差 H(A,B,C)−[H(A)+H(B&#124;A)+H(C&#124;A,B)]，取絕對值 | E2 鏈式法則殘差 = 0（浮點 1e−15 級） |
| 09 | 條件差分熵 h(X&#124;Y) | `diff_chain_cert`（Schur 補 + `@rt` 協方差） | h(X&#124;Y)=½ln((2πe)^k det Σ_{X&#124;Y})，Σ_{X&#124;Y}=Σ_XX−Σ_XYΣ_YY⁻¹Σ_YX | 高斯以 Schur 補／行列式；非高斯以 kNN 估計 h(X,Y) 與 h(Y) 後相減 | E6 h(X)≥h(X&#124;Y)；R1-02 非高斯條件熵亦由 kNN 落地 |
| 10 | 停機問題 | `TM::run_with_cycle` / `semi_halt_decide` / `theorem_bb5` | HALT={⟨M,x⟩ &#124; M 在 x 上停機} 為 Σ⁰₁-完全，非遞迴（Turing 1936） | 可成長紙帶 + 配置雜湊週期偵測 + 有界燃料半判定；BB(5) 實跑 47,176,870 步 | D3 對任意有界判定器都有反例（∀B≤24: decide_B 判 U 而真值 T） |
| 11 | 非線性混成可達性 | `graph_reach_lfp` / `graph_co_reach` / `minsky_step` / `cegar_loop` | Hybrid 自動機可達集 Reach = lfp(X ↦ X₀∪Post(X))；含兩計數器機器時不可判定 | Kleene 不動點迭代至收斂（≤&#124;S&#124; 步）；CEGAR 細分守衛並找具體反例 | R1 Kleene lfp 收斂；R7 CEGAR 終止且結論健全 |
| 12 | 高維熵域不等式 | `region_scan` / `region_probe` / `ingleton_diff` / `zy_slack` | Γ*_n={h∈ℝ^{2ⁿ−1}} 之閉包為凸錐；n≥4 非多面體 ⇒ 無有限線性不等式刻畫（Matúš 2007） | 隨機分布族取樣，對每個 h 計算 Ingleton 差與 Zhang–Yeung 線性形式 | E9 Ingleton 差 <0 的分布存在（DFZ4：−0.1681，score −0.0894） |
| 13 | 約束可行集 | `pocs_project` / `farkas_search` / `kkt_check` | Farkas 引理：{x &#124; Ax≤b}≠∅ ⟺ ∄y≥0 使 yᵀA=0 且 yᵀb<0 | 交替投影（POCS）求解 + 對偶變數搜尋產生不可行憑證 y | I3 不可行 ⇔ 存在 y≥0 憑證（yᵀb=3>0、yᵀA=0） |
| 14 | 帕累托最優集 | `pareto_front` / `scalarization_scan` / `design_pareto` | x* 為 Pareto 最優 ⟺ ∄x 使 f(x)≤f(x*) 且至少一項嚴格；非凸前緣的「非支撐點」無法由加權和取得 | O(n²) 支配排序求前緣；權重掃描求加權和解集並比對 | P1 加權和漏掉非支撐 Pareto 點 ⇒ 純純量化的間隙 |
| 15 | 控制不變核 | `controlled_invariant_kernel` / `WaterTank::safe_control`（CBF） | 最大受控不變集 K=最大 X⊆S 使 ∀x∈X ∃u: Post(x,u)⊆X；為單調算子之最大不動點（Tarski） | 由外而內逐點剔除的 lfp/gfp 迭代，直至穩定 | C1 核大小穩定、迭代 1 步收斂且極大（加任一格即被剔除） |
| 16 | KL 散度互資訊 | `@rt.kl_divergence` / `kl_vs_mi` | D_KL(P‖Q)=Σ_x p(x)log₂(p(x)/q(x))≥0；特別地 D_KL(P_XY‖P_X⊗P_Y)=I(X;Y) | 由聯合分布攤平成 Dist、以邊際外積造乘積分布，呼叫 RoB KL；再與 RoB mutual_info 逐值比對 | KL1 D_KL(P_XY‖P_X⊗P_Y)=I(X;Y)（差 2e−16）；KL 非對稱、不滿足三角不等式 |
| 17 | 條件互資訊 I(X;Y&#124;Z) | `@rt.cond_mutual_info` / `SumEv::cond_mutual_info` | I(X;Y&#124;Z)=H(X&#124;Z)−H(X&#124;YZ)=Σ_z p(z)·I(X;Y&#124;Z=z) | RoB 逐 z 切片正規化後加權求 MI；另以子集熵向量遮罩加減獨立重算並比對 | CMI1 I(X;Y&#124;Z)=I(X;YZ)−I(X;Z)（鏈式）且 ≥0；但可大於或小於 I(X;Y) ⇒ 無固定序 |
| 18 | 多變量交互資訊 | `SumEv::multivar_interaction` / `multivar_interaction_cond` | I(X₁;…;Xₙ)=Σ_i H(X_i)−H(X₁…X_n)（Watanabe 總相關 − 交互資訊，McGill 1954） | 以子集熵向量的遮罩 OR 求聯合熵，O(n) 次查表；另以 6 種排列驗對稱性 | MIX1 XOR 分布 ⇒ I=−1 bit（可為負）；MIX2 獨立 ⇒ I=0；MIX3 排列對稱；MIX4 ΣH=H+I |
| 19 | 控制李雅普諾夫函數（CLF） | `clf_decompose` / `clf_sontag_control` / `@rt.lyap_quad` | V 連續可微、V(0)=0、V(x)>0 (x≠0)、‖x‖→∞⇒V→∞，且 inf_u [L_f V + L_g V·u] < 0 | 分解出 (V, L_f V, L_g V)，以 Sontag 公式 u=−(a+√(a²+‖b‖⁴))/‖b‖²·b 閉式求控制器 | CLF1 V̇=−λV−√(a²+‖b‖⁴)（恆等式，60 組殘差 0）⇒ 全域漸近穩定 |
| 20 | 向量李雅普諾夫函數（VLF） | `vlf_comparison_bound` / `mat_exp` / `theorem_vlf` | V:ℝⁿ→ℝ^k₊，比較矩陣 W 為 Metzler 且 Hurwitz，V̇ ≤_i (WV)_i ⇒ V_i(t) ≤ (e^{Wt}V₀)_i | 以縮放平方法算 e^{Wt}（Taylor 12 階 + k 次平方），逐分量比較 100 條隨機軌跡 | VLF1 Metzler ⇒ e^{Wt}≥0；VLF2 比較界不被擾動破壞；VLF3 任一 c≥0 的加權和仍衰減 |
| 21 | 多李雅普諾夫函數（MLF） | `SwitchedLyap` / `min-switching` 模擬 | 切換系統 ẋ=A_σx，每模式有 V_i=xᵀP_ix，V=min_i V_i 為公共（分段二次）Lyapunov 函數 | 以 Lyapunov 方程解出各模式 P_i，實施 argmin 切換律並量測單步增量 | MLF1 模式內衰減；MLF2 min-switching 單調；MLF3 凸包穿越虛軸 ⇒ 無共同二次 Lyapunov 但 MLF 存在 |
| 22 | 零級控制屏障函數（ZOCBF） | `@rt.cbf_eval_ball/lie_f/lie_g/class_k/qp_project` / `zocbf_filter` | h 連續可微且 h(x)≥0 為安全集；條件 sup_u [L_f h + L_g h·u + α(h)] ≥ 0（α 為 class-K） | 以 CBF-QP 的最小範數閉式投影求 u_safe；2000 組隨機檢查 ψ 是否恰被推到 0 | ZOCBF1 min ψ=0（永不越界）且不干預名義控制（1053 例）；ZOCBF2 α↑ ⇒ 干預↓（單調） |
| 23 | 指數控制屏障函數（ECBF） | `hocbf_u_max`（ECBF 線性版）/ `theorem_ecbf` | 相對階 m 的 ψ 滿足 ψ^{(m)}+Σk_iψ^{(i)} ≥ 0 ⇒ h 指數不變（收斂率 = 多項式主根） | 把約束化為線性不等式 u ≤ −k₁x₂+k₂h，閉環解析解 h(t)=(h₀+(ḣ₀+ωh₀)t)e^{−ωt} | ECBF1 數值 vs 解析最大偏差 7.9e−5（5 個時刻）⇒ 指數界的「精確性」 |
| 24 | 高階控制屏障函數（HOCBF） | `hocbf_u_max` / `theorem_hocbf` | ψ₁=ψ̇+α₁(ψ)、ψ_{i+1}=ψ̇_i+α_i(ψ_i)，要求 ψ_m ≥ 0（α_i 為 class-K） | 遞推展開 admissible 控制上界 u ≤ −α₁'(h)x₂ + α₂(ψ₁)；線性 α 時與 ECBF 逐點比對 | HOCBF1 線性 α ⇒ HOCBF ≡ ECBF(k₁+k₂,k₁k₂)（差 3e−9）；HOCBF2 k₃↑ ⇒ h(T)↑（貼邊可調） |
| 25 | H∞ 次優控制 | `@rt.hinf_norm_sweep` / `solve_dare` / `theorem_hinf` | 求 γ 使 ‖T_zw‖∞ = sup_ω σ_max(G(jω)) < γ；等價於 BRL：∃P≻0，AᵀP+PA+γ⁻²PBBᵀP+CᵀC ≺ 0 | 頻率網格掃描最大奇異值（RoB 用實數同構 + 幂迭代）；另以 1 階解析 Riccati 解掃 γ 找可行下界 | H∞1 掃頻 ‖G‖∞=2.000000 與解析 &#124;cb&#124;/a 一致；H∞2 可行域 = [‖G‖∞,∞)；H∞3 時域能量比一致 |
| 26 | 迴圈變換 | `loop_transform_shift` / `theorem_loop_transform` | w̃=γ⁻¹w、z̃=γz（S=γI 的相似變換）⇒ 特徵值放大 γ 倍但穩定結構不變 | 以 Frobenius 範數比例驗 ρ(γM)=γρ(M)，並檢查 ρ<1 判定在所有 γ 下一致 | LOOP1 6 矩陣 × 5 個 γ：‖γM‖_F/‖M‖_F − γ 最大偏差 1e−15；LOOP2 穩定性判定不變 |
| 27 | 非線性 L₂ 小增益 | `@rt.small_gain_verify` / `l2_interconnect_gain` | 互連 w=d+Δ(Gw)，若 ‖G‖₂≤γ₁、‖Δ‖₂≤γ₂ 且 γ₁γ₂<1 ⇒ 互連 L₂ 增益 ≤ γ₁/(1−γ₁γ₂) | 對非線性 Δ(x)=γ₂(x+0.05x³) 做 400 次定點迭代求互連訊號，量測能量比並與理論界比對 | SG1 γ₁γ₂<1 ⇒ 壓縮映射（實測 ≤ 界，殘差→0）；SG2 γ₁γ₂>1 ⇒ 發散 ⇒ 「小於 1」是臨界條件 |
| 28 | 線性時態邏輯（LTL） | `Ltl`（列舉）/ `ltl_eval_at` | φ ::= p &#124; ¬φ &#124; φ∧φ &#124; Xφ &#124; φUψ &#124; Fφ &#124; Gφ；語義為單一（線性）軌跡上的位置滿足關係 | 有界視域（fuel）下的遞迴求值；U/F/G 以掃描實作，軌跡耗盡採最後狀態自環語義 | LTL1 與 CTL 全稱片段在 4 公式 × 3 起始狀態上一致 12/12 |
| 29 | 計算樹邏輯（CTL） | `Ctl`（列舉）/ `ctl_sat` / `graph_pre_mask` / `graph_pre_universal_mask` | 狀態公式配路徑量化：E X p = ∃ 後繼在 p；A F p = lfp；A G p = gfp；E[p U q] = lfp | 標準標記算法：以 pre_∃ / pre_∀ 的不動點迭代求狀態集合（全走 RoB 圖算子） | CTL1 AG EF p 在「0→{1,2},1→1,2→{2,1}」為真，但同構下 G F p 為假 ⇒ CTL ⊄ LTL |
| 30 | 信號時態邏輯（STL） | `@rt.stl_eval_formula/always/eventually/until/next` / `stl_tolerance` | 定量語義 ρ：ρ(μ)=f(x)−c、ρ(¬φ)=−ρ(φ)、ρ(φ∧ψ)=min、ρ(G_[a,b]φ)=min_t、ρ(F)=max_t、ρ(U) 為 min-max | RoB 遞迴求值 + 二分搜尋最大可容忍下沉量 ε*（安全裕度） | STL1 布林一致性 6/6、組合律殘差 0；STL2 ε*=ρ（平移不變）⇒ 裕度可當門檻 |
| 31 | Zonotope 集合傳播 | `zono_from_box` / `zono_linear_map` / `zono_minkowski` / `zono_interval_hull` / `zono_reduce_box` / `zono_area_2d` / `support_zono` | Z = c + {Σ_{j≤p} αⱼgⱼ : αⱼ ∈ [−1,1]}；集合算子 L(Z) = (Lc, LG)、Z₁⊕Z₂ = (c₁+c₂, [G₁ G₂]) | 以 RoB `zono_*` 做線性像／Minkowski 和／盒近似；2 維以 4Σ&#124;det(gᵢ,gⱼ)&#124; 算精確面積，並以 2^p 頂點凸包獨立核對 | Z1 精確線性像殘差 0；Z2 隨機頂點取樣 0 次越界；Z3 盒近似體積比 > 1 且可量化 |
| 32 | Hamilton–Jacobi 可達集 | `hj_profile` / `hj_evolve` / `hj_stats` / `hj_l1_diff` / `hj_reach_1d` | 值函數 V(t,x)（−1 在可達集內、+1 在外）；V̇=0 沿流保持，可達集 = {V < −0.5} 的水平集 | 半 Lagrangian 上風差分：Vᵢ ← Vᵢ + c(V_upwind − Vᵢ)，c = &#124;f&#124;Δt/h ≤ 1；細網格 Richardson 量收斂階 | HJ1 L¹ 收斂階 p≈0.71（64→256 格）；HJ2 更新算子非擴張：剖面差 2.0 → 0.42 且從不增加 |
| 33 | 支援函數與多面體逼近 | `support_box` / `support_zono` / `support_polytope` | h_K(ℓ) = sup_{x∈K} ℓᵀx；Zonotope 閉式 h = ℓᵀc + Σⱼ&#124;ℓᵀgⱼ&#124;，盒閉式 Σᵢmax(ℓᵢloᵢ, ℓᵢhiᵢ) | 以閉式直接算 Zonotope／盒；多面體用 RoB `polytope_pgd_min` 解 −ℓᵀx 的投影梯度；200 組 × 8 方向量加法性 | SF2 h(A⊕B)=h(A)+h(B) 殘差 0（等式）；SF3 盒近似只在座標方向緊，平均方向間隙 0.13 |
| 34 | 有限時間前向可達集 | `forward_reach_linear` / `forward_reach_nonlinear` | Reach_k = Post^k(X₀)，線性系統 Reach_k = ⊕_{i<k}Aⁱ(X₀⊕W)；非線性以中心軌跡 + Jacobian 誤差盒 | RoB `zono_flowpipe` 逐層傳播；非線性以 x⁺ = x + Δt·f(x)、r⁺ = r + Δt(‖J‖r + ½Lr²) 膨脹 | FW1 收縮系統流管半徑 0.100 → 0.025（單調收緊）；FW2 前向/後向判定一致 40/40 |
| 35 | 後向可達集 | `bkwd_reach_bs` / `@rt.graph_cpre` | Pre(X) = {x : f(x) ∈ X}；有限狀態 Pre(S) = ⋃_u cpre_u(S)；Pre^k(B) | RoB `graph_cpre` 反覆迭代；與前向模擬交叉驗證（伴隨關係 X₀ ∩ Pre^k(B) ≠ ∅ ⟺ 前向可達） | BW1 前向模擬與後向 cpre 判定一致 40/40，後向最長迭代 4 ≤ &#124;S&#124; |
| 36 | 可控性與可達域 | `controllability_matrix` / `rank_numeric` | Kalman：C=[B, AB, …, A^{n−1}B]，rank C = n ⟺ 可控；PBH：∀λ∈σ(A), rank[λI−A, B]=n | 建 C 後以列主元高斯消去求數值秩；PBH 用 2×2 解析特徵值逐點驗；隨機控制序列估計可達域散佈 | CT1/CT2 Kalman 秩與 PBH 一致 3/3；CT3 可控系統可達維度 = n，不可控者 = rank C < n |
| 37 | 歸納不變量 | `inductive_invariant_holds` / `@rt.inv_check_step` / `@rt.k_induction_verify` | I ⊆ S、x₀ ∈ I、Post(I) ⊆ I；k-歸納：允許 k 步緩衝的強化版本 | RoB 在樣本上檢查 P(x) ⇒ P(f(x))；k-歸納以 bitgraph 前驅/後繼遮罩掃 k=1..4 | IN1 P₁(&#124;x&#124;≤1) 對 ẋ=0.5x 為偽（反例索引 17）、P₂(x≥0) 為真；IN2 20 個隨機圖中 2 個需 k>1 |
| 38 | 前向不變集 | `nagumo_check` / `@rt.nagumo_pos_inv` | F(S) ⊆ S；對多面體 S={x:aᵢᵀx≤bᵢ} ⟺ Nagumo 條件：作用面 aᵢᵀf(x) ≤ 0 | 邊界 16 方向射線二分取樣 + RoB `nagumo_pos_inv` 逐點判定；另跑 12 條 400 步軌跡交叉驗證 | FI1 Nagumo 判準與軌跡模擬一致 1/2：菱形通過且全留、偏心盒違反且全數逃逸 |
| 39 | 控制不變集 | `viability_kernel` / `@rt.graph_cpre` / `popcount` | ∀x∈S ∃u∈U: f(x,u)∈S；極大控制不變集 = 算子 W(K)=K∩cpre(K) 的最大不動點 | 網格化 + 逐格四方向控制 → RoB `graph_cpre` 反覆迭代到不動點（Knaster–Tarski 保證 ≤&#124;S&#124; 步） | CI1 收斂 ≤ 6 步（&#124;S&#124;=25）；CI2 &#124;K&#124;=20 > 無控制不變集 6（控制買回 14 個狀態）；CI3 嵌套單調成立 |
| 40 | 全域 Lipschitz 常數 | `global_lipschitz` / `@rt.spectral_norm` / `@rt.lip_verify_pair` / `@rt.lip_compose` / `@rt.banach_contract` | &#124;f(x)−f(y)&#124; ≤ L&#124;x−y&#124; ∀x,y；L* = sup_x‖J(x)‖₂；複合 L(f∘g) ≤ L(f)L(g) | 2500 格點取 sup 譜範數；3000 對隨機點量實測比值；Banach 以 Lᵏd₀/(1−L) 給誤差界 | LP1 L*=1.2499、實測 1.2193（緊度 0.976）；LP4 L(f∘g)=0.30、Banach 第 10 步 1.95e−3 ≤ 界 |
| 41 | 局部 Lipschitz 條件 | `local_lipschitz` / `@rt.lip_local_inf_norm` | &#124;f(x)−f(y)&#124; ≤ L_B&#124;x−y&#124; 對 x,y ∈ B；L_B = sup_{x∈B}‖J(x)‖，r→0 時趨近 ‖J(x₀)‖ | 在球 B(x₀,r) 內隨機取樣並取最大譜範數；與全域常數比較得出 sup_B L_B = L* | L_B 隨半徑單調不減且 L_B ≤ L*；全域常數 = 局部常數的上確界 |
| 42 | 單側 Lipschitz 條件 | `one_sided_lipschitz` / `scalar_one_sided` | ⟨f(x)−f(y), x−y⟩ ≤ L₋&#124;x−y&#124;²；純量時為 sup (f(x)−f(y))/(x−y) = sup f' | 樣本對上取 ⟨Δf,Δx⟩/&#124;Δx&#124;² 的最大值；純量以細網格差商逼近 | LP2 旋轉場 L=1 但 L₋=0；LP3 f=−x³ 的 L₋=0（全域常數卻無窮）⇒ 單側嚴格更弱 |
| 43 | 邊際覆蓋率 | `marginal_coverage` / `interval_cover` / `@rt.conformal_quantile` | P(Y ∈ C(X)) ≥ 1−α；分數 q̂ = 排序後第 ⌈(n+1)(1−α)⌉ 個（有限樣本精確保證） | RoB `conformal_quantile` 取 q̂，逐點檢查 &#124;y−ŷ&#124; ≤ q̂ 後計數 | RC1 邊際覆蓋 0.9025（α=0.1、q̂=0.8910）；α 掃描與 rank 公式 0 次不符（樓梯寬度 1/(n+1)） |
| 44 | 條件覆蓋率 | `conditional_coverage` / `stratum_coverage` / `@rt.conformal_quantile` | P(Y ∈ C(X) &#124; X=x) ≥ 1−α a.s.；分層近似：每層各自的 q̂_k | 以 &#124;x&#124; 分 4 層，每層獨立取 quantile；同時量測「共用同一個 q̂」的層間落差作為對照 | RC2 共用 q̂ 時層間落差 0.300（最差層 0.70 < 0.9）⇒ 邊際 ⇏ 條件；RC3 分層後落差 0.010、覆蓋 0.9125 |
| 45 | 選擇性風險界限 | `selective_risk_bound` / `@rt.selective_abstain` / `@rt.selective_risk` / `@rt.rcps_hoeffding_ucb` | g(x)=accept if conf ≥ τ；R(g)=E[ℓ·1{accept}]/P(accept)，並以 Hoeffding / 經驗 Bernstein 上界給 1−δ 保證 | RoB 三件套：閘門 → 條件風險/覆蓋 → Hoeffding 與經驗 Bernstein 自適應 UCB | RC4 τ 掃描：接受率 1.000→0.590、風險 0.098→0.000，Hoeffding 與 Bernstein UCB 保守 5/5 |
| 46 | 精煉型別（Refinement Types） | `@rt.RefinedDouble` / `@rt.refine_check` / `refine_scalar` / `refine_interval` | ⟦{x : T &#124; P(x)}⟧ = {v ∈ ⟦T⟧ &#124; P(v) = true}；子型別關係 (∀x, P(x)⇒Q(x)) ⇒ {x&#124;P(x)} <: {x&#124;Q(x)} | 在跨模組邊界執行謂詞檢驗並將通過計數壓入 R7(@stk)；連結區間算術與有限樣本風險參數（α,δ,τ,γ）之合法域守衛 | TY1 子型別單調傳遞與反例攔截 100% 健全；R7 堆疊精確追蹤契約深度 |
| 47 | 依賴積型別（Π-Type / 長度索引向量） | `@rt.PiVec` / `@rt.pi_vec_make` / `@rt.dim_matmul` / `pi_box_bridge` | Π(n:ℕ). Vec(ℝ,n)，值域型別依賴於輸入索引 n；矩陣乘法型別 Π(m,k,n). Mat(m,k)×Mat(k,n)→Mat(m,n) | 建構時強制驗證 elems.length()==dim 並推進 R7(@stk)；結合 Box↔Array[Iv]↔Zonotope 建立維度守恆的跨回合管線 | TY2 維度相容時 Π-映射與矩陣乘法無損合成，維度失配時 100% 邊界拒絕 |
| 48 | 依賴和型別（Σ-Type / 證明對偶包） | `@rt.SigmaPair` / `@rt.sigma_pack` / `@rt.witness_erased` / `cert_to_sigma` / `sigma_to_cert` | Σ(x:A). P(x) = {(x, p) &#124; x ∈ A, p : P(x)}；投影 π₁ 擦除證明得計算值，π₂ 保留可核驗憑證 | 將數值輸出與 Cert/SOS/Psatz/Bernstein 憑證打包為 SigmaPair；支援證明擦除（witness_erased）與無損雙向同構 | TY3 Cert↔SigmaPair 雙向同構且擦除滿足 π₁(pack(x,p))=x；偽證明 100% 攔截 |
| 49 | 結構因果模型（SCM） | `scm_confounded_model` / `scm_simulate` / `scm_interventional_effect` / `scm_backdoor_gformula` / `scm_counterfactual_contrast` | V=f(V,U)，DAG 給出唯一遞迴解；do(X=x) 切斷 X 的入邊；反事實依 Abduction→Action→Prediction | Kahn 拓撲求值；圖手術估計介入效應；後門 g-formula 與同值／線性反事實交叉驗證 | SCM1 有環拒絕；SCM2 觀測斜率≠do 效應；SCM3 後門恢復；SCM4 反事實一致 |
| 50 | 兩階段最小平方法（2SLS） | `IvData::new` / `two_stage_least_squares` / `wald_iv` | y=Yβ+ε，Y 內生、Z 為工具；β̂=(Y'P_ZY)⁻¹Y'P_Zy，P_Z=Z(Z'Z)⁻¹Z' | 第一階段 Ŷ=P_ZY，第二階段 y 對 Ŷ OLS；Wald 等價、第一階段 F、Sargan、HC0 | 2SLS1 恰好識別=Wald；2SLS2 OLS 偏誤而 2SLS 一致；2SLS3 Sargan 檢出無效工具；2SLS4 弱工具 F/RMSE |
| 51 | 動態結構方程模型（DSEM） | `DsemModel::new` / `dsem_reduced_form` / `dsem_simulate` / `dsem_kalman_filter` / `dsem_unroll_scm` | αₜ=c+Bαₜ+Aαₜ₋₁+ζₜ，yₜ=Hαₜ+εₜ；I−B 可逆，跨期 A 可回饋 | 簡約式 (I−B)⁻¹；同一雜訊展開為 DAG-SCM；Kalman innovation 概似與動態 do | DSEM1 結構／簡約等價；DSEM2 展開逐值一致；DSEM3 概似選模；DSEM4 比較原理；DSEM5 同期環拒絕 |
| 52 | Heyting 代數與直覺主義命題邏輯 | `heyting_implies` / `heyting_neg` / `HeytingPoset::upset_implies` / `glivenko_double_neg_check` | 有界分配格配相對偽補 a ⇒_H b = max{c &#124; a ∧ c ≤ b}，滿足伴隨律 a ∧ c ≤ b ⟺ c ≤ (a ⇒_H b)；否定 ¬_H a = (a ⇒_H 0) | Gödel–Heyting [0,1] 與有限 Kripke 偏序上閉集格求值；以 Glivenko 雙重否定 ¬_H¬_H φ = ⊤ 分離古典與直覺主義重言式 | HEY1 伴隨律 125/125 與偽補最大性 25/25；HEY2 分岔 Kripke 上排中律與 Peirce 失效，但 ¬_H¬_H 有效率 100% |
| 53 | MV-代數與 Łukasiewicz 算術邏輯 | `mv_oplus` / `mv_odot` / `mv_join` / `mv_meet` / `mv_distance` / `mundici_gamma` | Chang MV-代數 (A, ⊕, ¬, 0)：x⊕y=min(1,x+y)、x⊙y=max(0,x+y−1)；誘導格 x∨y=(x→y)→y=max(x,y) | 委派 `@rt.trit_luka` 與 `@rt.trit_luka_tnorm`；以 Mundici 截斷函子 Γ(ℝ,u) 將阿貝爾格序群映入 [0,1] MV-代數 | MV1 Chang 交換公理與誘導格誤差 0；MV2 冪等元僅限布林 {0,1}；MV3 Chang 距離滿足三角不等式且 Mundici 同構誤差 0 |
| 54 | Paraconsistent 四值／多值推理 | `b4_is_designated` / `b4_consistency_op` / `paraconsistent_entails_2var` / `paraconsistent_kb_closure` | Belnap B₄ / Priest LP 指定真值集 D={T,B}；語義推論 Γ ⊨_para ψ ⟺ (∀φ∈Γ, v(φ)∈D ⇒ v(ψ)∈D) | 枚舉 B₄² 並呼叫 `@rt.trit_quant` 檢驗推論；結合資訊序 ⊕_k 不動點前向鏈與 `@rt.trit_gate` 隔離局部矛盾 | PARA1 爆炸原理 ECQ 與無守衛 DS 各有 2 反例；PARA2 一致守衛 ∘p 恢復 DS（0 反例）；PARA3 知識庫矛盾隔離與閘門攔截 |
| 55 | 事件觸發切換 | `event_trigger_threshold_max` / `event_triggered_simulate` | 量測誤差 e(t)=x(t_k)−x(t)；Tabuada 守衛 ‖e‖₂ ≤ σ‖x‖₂（0 < σ < λ_min(Q)/(2‖PBK‖)）保證 V̇ < 0 與正最小事件間隔 | 串接 `@rt.state_new`、`@rt.state_trans_linear`、`@rt.state_guard_zcross`、`@rt.state_switch_dwell`、`@rt.state_reset_swap` 執行閉環模擬 | ETS1 次臨界 σ<σ* 下 V 單調衰減（max ΔV<0）；ETS2 MIET≥2 步無 Zeno 且節省 >70% 通訊；ETS3 超臨界反例 ΔV>0 |
| 56 | 滑動模態轉變 | `sliding_projector` / `utkin_equivalent_control` / `sliding_mode_simulate` | 滑動流形 s(x)=cᵀx=0；Utkin 等效控制 u_eq=−(cᵀAx)/(cᵀb) 誘導斜投影動態 ẋ=P_s Ax，P_s=I−bcᵀ/(cᵀb) | 檢驗 P_s²=P_s 與零空間正交；以 `@rt.state_guard_zcross` 對比硬切換 sgn(s) 抖振與邊界層飽和平滑化 sat(s/φ) | SMC1 斜投影冪等與正交誤差 0；SMC2 有限時間到達 t_r ≤ &#124;s₀&#124;/η；SMC3 邊界層將百次零越抖振降為 0 且 &#124;s_T&#124;≤φ |
| 57 | 受控 Markov 決策轉變核 | `MdpKernel::new` / `mdp_bellman_step` / `mdp_value_iteration` / `mdp_policy_iteration` | 受控轉移核 P(s'&#124;s,a)∈Δ(S)；Bellman 最優算子 (T*V)(s)=max_a{R(s,a)+γΣ_{s'}P(s'&#124;s,a)V(s')} 為 ‖·‖_∞ 下 γ-壓縮映射 | 以 `@rt.dist_new` 正規化轉移核、值迭代配 `@rt.banach_contract` 誤差界，並實作 Howard 策略迭代解 (I−γP^π)V^π=R^π | MDP1 隨機對壓縮比 ≤ γ=0.85；MDP2 策略迭代 3 步單調超線性收斂，與值迭代差 < 1e−10 |
| 58 | 有條件交叉熵 | `cond_cross_entropy_direct` / `cond_cross_entropy_decomposed` / `cond_ce_temperature_calibrate` | H(P, Q &#124; X) = −Σ_{x,y} P(x,y) log₂ Q(y&#124;x) = H_P(Y&#124;X) + E_X[D_KL(P_{Y&#124;X} ‖ Q_{Y&#124;X})] ≥ H_P(Y&#124;X) | 雙路徑呼叫 `@rt.cond_entropy`、`@rt.kl_divergence`、`@rt.entropy_chain_verify`；以溫度縮放搜尋最佳後驗校準 T* | CCE1 直接式與分解式差 < 1e−13、鏈式殘差 0；CCE2 條件 Gibbs 60/60 成立；CCE3 溫度校準精確消除超額 KL |
| 59 | 有條件最小熵 | `map_guessing_probability` / `cond_min_entropy` / `spike_uniform_leakage_channel` | König–Renner 猜測熵 H_∞(Y&#124;X) = −log₂ Σ_x max_y P(x,y) = −log₂(1 − R_Bayes(Y&#124;X)) ≤ H(Y&#124;X) | 計算 MAP 最佳猜測規則與 Bayes 錯誤率；構造針尖-均勻混合通道診斷高 Shannon 條件熵下的單次猜測洩露 | CME1 H_∞(Y&#124;X)≤H(Y&#124;X) 與 H_∞(Y&#124;X)≤H_∞(Y) 80/80 成立；CME2 針尖反例 H(Y&#124;X)=2.0 bits 但 H_∞(Y&#124;X)=0.9125<1 bit |
| 60 | 序列條件熵率 | `markov_stationary_dist` / `markov_entropy_rate` / `markov_block_entropy_avg` / `markov_aep_empirical_rate` | 齊次不可約 Markov 鏈熵率 ℋ(𝒳) = lim_{T→∞}(1/T)H(X₁..X_T) = H_π(X₂&#124;X₁) = −Σ_{i,j} πᵢ Pᵢⱼ log₂ Pᵢⱼ | 冪迭代求 π 後以 `@rt.joint_dist_new` 與 `@rt.cond_entropy` 算 ℋ(𝒳)；實作 Shannon–McMillan–Breiman AEP 軌跡估計器 | SER1 ℋ(𝒳)≤H(π) 且平穩殘差 0；SER2 非平穩塊熵平均隨 T=2→10→60 單調收斂至 ℋ(𝒳)；SER3 AEP 單軌跡誤差 < 0.03 |
| 61 | Post 對應問題 | `pcp_prefix_compatible` / `pcp_invariant_refute` / `pcp_semi_decide` / `pcp_unary_decide` / `pcp_timer_instance` | 給定骨牌對 {(uᵢ,vᵢ)}，尋找非空序列使 u_{i₁}…u_{i_m} = v_{i₁}…v_{i_m}；&#124;Σ&#124;≥2 不可判定、&#124;Σ&#124;=1 完全可判定 | 結合長度差守恆 ΣΔᵢ=0（`@rt.rice_overapprox`）與前綴相容剪枝，由 `@rt.semi_decide`、`@rt.oracle_query` 驅動 BFS | PCP1 正例求得最短匹配；PCP2 長度不變量與前綴窮盡 100% 反證；PCP3 對 B=1..8 構造 B+2 步計時器反證有界判定器 |
| 62 | 線性實數算術與非線性擴展邊界 | `fourier_motzkin_2d_decide` / `nonlinear_delta_decide` | LRA（∃x∈ℝⁿ, Ax≤b）具量詞消去與 Farkas 強對偶而完全可判定；非線性擴展在退化相切根處僅具 δ-可判定性 | 2D Fourier–Motzkin 變數消去配 `@rt.polytope_project` 與 `farkas_search`；非線性約束以 `iv_cegar` 做三分 δ-判定 | LRA1 可行內點與不可行 Farkas 憑證互斥窮盡（零未知區）；LRA2 非線性圓盤=T、正定二次=F、退化相切 x₁²+x₂²≤0=U(δ-邊界) |
| 63 | 一般非線性系統 Lyapunov 穩定性判定邊界 | `verify_local_roa_vs_global_escape` / `theorem_nonlinear_lyap_boundary` | ẋ=f(x) 局部穩定由 Hurwitz Df(0) 判定；當 Df(0)=0 或存在高階耦合時，固定次數二次 Lyapunov 不完備，需高階 SOS | 結合 `@rt.lyap_in_roa`、`@rt.lyap_decay_verify` 認證局部吸引域，並以 `mpoly_lie_derivative` 與 `sos_lyapunov_cert` 跨次數檢驗 | LYB1 局部 ROA 衰減與外圍逃逸反例；LYB2 Df(0)=0 線性化失敗；LYB3 二次 V₂ 在 (2,1) 處 V̇₂=+14>0 失敗，四次 V₄ SOS 全域成功 |
| 64 | 有效前沿與弱帕累托集 | `componentwise_strictly_dominates` / `weak_pareto_front` / `chebyshev_pareto_scan` | 弱帕累托集 𝒫_w={y &#124; ∄y' ≺_s y} ⊇ 強帕累托有效前沿 𝒫={y &#124; ∄y' ≺ y}；加權 Chebyshev 純量化覆蓋非凸前沿 | 直接過濾強／弱支配；實作 Steuer 擴增 Chebyshev L_∞ 掃描器，並以 `@rt.polytope_pgd_min`、`@rt.kkt_verify` 驗證有效點 | EWP1 平台退化點使 &#124;𝒫&#124;=3 ⊊ &#124;𝒫_w&#124;=5；EWP2 非凸凹陷點 (0.7,0.7) 線性加權漏失但擴增 Chebyshev 100% 恢復；EWP3 KKT 通過 |
| 65 | 機會約束可行域 | `cantelli_safety_factor` / `chance_tightened_polytope` / `soc_chance_margin` | P((a+Δa)ᵀx ≤ b) ≥ 1−α 轉為二階錐 aᵀx + z√(xᵀΣx) ≤ b；高斯 z=Φ⁻¹(1−α)，分佈穩健 Cantelli κ_DR=√((1−α)/α) | 以 `refine_scalar` 守衛 α∈(0,1)，由 `@rt.polytope_new` 與 `@rt.lyap_quad` 計算收緊多面體與 SOCP 裕度 | CCF1 單調嵌套 𝒳_DR⊂𝒳_G(0.05)⊂𝒳_G(0.10)；CCF2 α≤0.5 凸性 vs α>0.5 中點非凸反例；CCF3 偏態分佈下 DRCC 覆蓋 1.0≥0.95 |
| 66 | 遞迴可行域 | `mpc_nstep_feasible_sets` / `boolset_cardinality_and_subset` | MPC 序列可行集 𝒳_0=𝒳_f, 𝒳_k=𝒳∩Pre(𝒳_{k−1})；若終端集控制不變 𝒳_f⊆Pre(𝒳_f)，則 𝒳_0⊆𝒳_1⊆…⊆𝒳_N 且永不死鎖 | 迭代稀疏可控前驅 `c4_sparse_cpre` 並寫入 `r6_frm`；對比未修剪終端集 𝒳_f=𝒳_safe 與最大控制不變核 𝒳_f=K* | REC1 無終端不變集時 &#124;𝒳_k&#124; 由 20→12→3 萎縮並產生死鎖；REC2 以控制不變核 K* 為終端集時 100% 遞迴可行零死鎖 |
| 67 | f-互資訊與泛化互資訊 | `f_generator_eval` / `f_mutual_info` / `markov_channel_pushforward` | Csiszár f-互資訊 I_f(X;Y) = D_f(P_XY ‖ P_X⊗P_Y)，涵蓋 KL、全變差 TV、Pearson χ²、平方 Hellinger 與 Jensen–Shannon | 對 5 種凸生成元計算 I_f，沿 Markov 通道推進並呼叫 `@rt.dpi_verify`、`@rt.ib_lagrangian`、`@rt.mi_hist_estimate` | FMI1 獨立乘積 I_f=0 且 FKL==@rt.mutual_info；FMI2 5 種散度 250/250 通過泛化 DPI；FMI3 Pinsker–Le Cam 夾擠鏈全數成立 |
| 68 | 定向互資訊 | `directed_info_2step` / `build_causal_2step_dist` | Massey 定向互資訊 I(X^T→Y^T) = Σ_t I(X^t; Y_t &#124; Y^{t−1})；守恆律 I(X^T→Y^T) + I(Y^{T−1}→X^T) = I(X^T; Y^T) | 以 4 變數 `SumEv` 與 RoB `@rt.joint_dist_3d_new`、`@rt.cond_mutual_info` 雙向對帳，分解前饋與延遲反饋資訊流 | DMI1 40 組隨機分佈守恆殘差 < 1e−13；DMI2 純前饋 (I_fwd>1, I_fb=0) 與純延遲反饋 (I_fwd=0, I_fb>0.5) 100% 分辨因果方向 |
| 69 | 互資訊神經估計與變分下界 | `variational_dv_bound`、`variational_nwj_bound`、`infonce_bound_eval`、`mine_natural_gradient_ascent` | DV 與 NWJ 不超過互資訊；InfoNCE 受 log₂K 限制 | 離散聯合分布上的 DV/NWJ；InfoNCE 使用 Jensen 保守近似；表格 critic 預條件上升 | `MINE69` |
| 70 | 輸入－狀態穩定李雅普諾夫函數 | `iss_lyapunov_synthesis` | Lyapunov 耗散估計；零輸入 GAS 不必推出 ISS | 解連續 Lyapunov 方程並計算 Young 型增益估計 | `ISS70` |
| 71 | 複合二次李雅普諾夫函數 | `cqlf_max_eval`、`cqlf_dini_derivative`、`cqlf_hull_eval_2mat` | 最大值方向導數由活躍二次型決定 | 逐點最大二次型、活躍集合方向導數、雙矩陣凸包網格 | `CQLF71` |
| 72 | LaSalle 不變集原理候選函數 | `lasalle_higher_lie_chain`、`lasalle_invariant_kernel_prune` | LaSalle 不變集原理；數值篩選不是完整不變集證明 | 多項式李導數鏈與有限樣本有限步軌跡過濾 | `LAS72` |
| 73 | 安全濾波器二次規劃 | `safety_filter_qp_solve` | 凸二次規劃 KKT；例子中鬆弛維持硬安全約束 | 硬 CBF／軟 CLF 二約束活躍集解，檢驗 KKT | `SFQP73` |
| 74 | 自適應控制障蔽函數 | `acbf_step_control` | 參數誤差項代數對消；安全性依賴誤差界和連續時間條件 | 未知參數估計更新與 CBF 單步控制、代數殘差 | `ACBF74` |
| 75 | 數據驅動控制障蔽函數 | `dd_cbf_uncertainty_lcb`、`dd_cbf_filter_step` | 若 Lipschitz 常數和逐點雜訊界成立，最近鄰下界有效 | 最近鄰與 Lipschitz 距離、噪聲界構造保守下界；輸入 CBF 投影 | `DDCBF75` |
| 76 | 黎卡提不等式與 LMI H∞ 綜合條件 | `hinf_riccati_lmi_synthesis` | Schur 補及有界實引理；掃頻值只是頻域採樣 | 檢驗候選 P 的 ARI 並轉換 Y、W；頻率網格掃描 | `RIC76` |
| 77 | μ 綜合與結構奇異值 | `ssv_2x2_exact`、`ssv_d_scale_minimize` | 非負矩陣情形 μ 等於 Perron 譜半徑；有限冪迭代非認證上界 | 非負 2×2 的精確 μ；對角縮放網格搜尋 | `SSV77` |
| 78 | 非歐幾里得／ℓ₂ 增益小增益定理 | `non_euclidean_small_gain_weights` | 若加權誘導範數小於 1，該範數下收縮 | 非負矩陣權重迭代並計算加權無窮範數 | `NESG78` |
| 79 | 差分動態邏輯 | `dl_box_eval`、`dl_verify_di_dc` | 離散／選擇盒模態公理與微分切割；數值展開不構成一般 dL 證明 | 混成程式有限展開與 Euler 軌跡檢查；SOS 微分切割代數檢查 | `DL79` |
| 80 | 機率計算樹邏輯 PCTL | `pctl_until_probs`、`pctl_check_threshold` | Bellman 不動點；拓撲無限路徑可有零機率 | 有限 DTMC 有界 until 與無界迭代估算 | `PCTL80` |
| 81 | 截斷線性時態邏輯 TLTL | `tltl_eval_trace`、`tltl_robustness`、`tltl_smooth_extrema` | 最大最小對偶與 log-sum-exp 誤差界 | 有限軌跡魯棒度、對偶與 log-sum-exp 平滑 | `TLTL81` |
| 82 | 抽象精化與反例導引精化 | `cegar_verify_loop` | 存在抽象安全時具體安全；預算耗盡不等於不安全 | 有限圖商圖、具體可達檢查及按可達性分裂 | `CEGAR82` |
| 83 | 多項式 zonotope 與稀疏多項式集合 | `poly_zono_eval`、`poly_zono_to_zonotope` | 偶次單項式介於 0 與 1；外包絡可能丟失依賴 | 多項式因子求值及偶次項外包成 zonotope | `PZ83` |
| 84 | 面與流管包裹步進 | `flowpipe_face_stepping` | 線性映射支援函數對偶；保留方向可降低包裹效應 | 離散線性 zonotope 流管與盒包裹、支援函數比較 | `FLOW84` |
| 85 | 受擾動最壞情況可達集 | `disturbed_forward8` | X₀=S；Xₖ₊₁=⋃_{x∈Xₖ}⋃_a Post(x,a) | 枚舉各控制、各擾動可達的有限時間狀態包絡 | REACH85：安全核對全部可能軌跡；本模型是有限圖，不是連續空間或成本最大化 |
| 86 | 受擾動必然可達集 | `robust_eventual8`、`robust_policy8` | R₀=T；Rₖ₊₁=T∪{s:∃a∀w F(s,a,w)∈Rₖ} | 求至多 k 步可保證到目標的初始狀態 | MUST86：具狀態回饋，量詞順序是先選控制後擾動；Rₖ 單調擴大 |
| 87 | 一步與多步前向映像 | `disturbed_post8`、`disturbed_forward8` | Post⁰(S)=S；Postᵏ⁺¹(S)=Post(Postᵏ(S)) | 返回一步後繼集合及恰好各步狀態序列 | POST87：恰好 k 步集合不同於至多 k 步聯集 |
| 88 | k-歸納不變量 | `kinduction8` | 基地：初態前 k 步安全；步進：任意長 k 安全路徑的後繼安全 | 檢驗有限圖基地與安全路徑歸納步 | KIND88：通過可證全部可達狀態安全；不通過可能只是歸納不夠強 |
| 89 | 代數與半代數不變量 | `invariant_algebra8`、`psatz_verify` | 若 L_f p=Σq²，p 初值非負則在流存在期間不減；p≥0 域另可用 SOS 乘子 | 求李導數並驗 SOS；既有 Psatz 等式檢驗條件域上的非負性 | ALG89：浮點多項式等式；初始條件、解存在及約束需另驗 |
| 90 | 型別與資料結構不變量 | `sorted_length_invariant8`、`sorted_insert8` | Invₙ(xs) ⇔ len(xs)=n ∧ ∀i<n−1: xsᵢ≤xsᵢ₊₁ | 檢驗陣列長度與非降排序 | DATA90：此為執行期檢查；操作保持性要個別證明 |
| 91 | 全局與局部 Lipschitz 複合界限 | `lipschitz_compose8` | L(g∘f)≤L_g L_f | 以給定界計算複合界 | LIP91：局部界需 f(域) 包含在 g 的有效域；此函式不驗證界本身 |
| 92 | α-Hölder 連續性 | `holder_samples8` | &#124;f(x)−f(y)&#124;≤C&#124;x−y&#124;^α，0<α≤1 | 檢驗有限樣本對的 Hölder 不等式 | HOLD92：樣本通過不證明全域；√x 為 1/2-Hölder 但在零附近非 Lipschitz |
| 93 | 選擇性分類與拒答／棄權機制 | `selective_eval8` | gᵢ=1{cᵢ≥τ}；風險=Σgᵢℓᵢ/Σgᵢ；覆蓋率=Σgᵢ/n | 信心閾值選擇，回傳接受者平均損失及覆蓋率 | SEL93：全棄權時選擇風險未定義而拒絕 |
| 94 | 線上與非可交換時間序列保角覆蓋率 | `rolling_conformal8`、`online_radius_new8`、`online_radius_observe8`、`online_telescope_error8` | qₜ₊₁=qₜ+η(eₜ−α)；平均 e−α=(q_T−q₀)/(ηT) | 因果順序預測、觀測、更新；計算平均錯誤恆等式殘差 | ONLINE94：非可交換時無條件逐時覆蓋保證；只有在狀態有界等條件下才能推出長期平均結果 |
| 95 | 選擇性分類器最佳閾值 | `selective_optimal_threshold8` | minτ n⁻¹Σ[gᵢℓᵢ+(1−gᵢ)c_r] | 掃描各唯一信心值及全拒絕策略，最小化固定拒答成本 | THRESH95：同分數需同時接受或拒絕；這是樣本內最優，非母體最優 |
| 96 | 結構方程因果路徑與直接／間接效應 | `linear_mediation8` | M=aX+U_M；Y=cX+bM+U_Y；直接=cΔx、間接=abΔx | 計算線性中介結構方程的路徑效果 | PATH96：不含交互；模型參數已知，觀測識別另需無混淆等假設 |
| 97 | 測量恆等性階層 | `measurement_invariance8` | 嚴格 ⇒ 標量 ⇒ 度量 ⇒ 配置 | 比較兩組測量結構標記、負載、截距與殘差變異 | MEAS97：已對齊尺度、因子與測量項；只比對已知參數，不做統計模型檢定 |
| 98 | 混合／潛在類別結構方程 | `mixture_mediation8` | TE=Σᶜπ_c(c_c+a_cb_c)Δx | 按已知類別權重加總各類直接與間接效果 | MIX98：類別權重在介入下不變；不擬合或識別潛類、不可取平均係數乘積代替 |
| 99 | 型別擦除與執行期無開銷 | `erase_certificate8` | erase(pack(x,p))=x（有效證書） | 重驗證書後提取值，展示擦除的語義映射 | ERASE99：這是執行期契約，會執行檢查；不宣稱真正擦除或零開銷 |
| 100 | 依賴型別證書與可執行規格提取 | `certify_bounded8`、`extract_bounded8`、`bounded_spec8` | Spec(limit,x) ≡ finite(x,limit) ∧ 0≤x≤limit | 建立、重新驗證並提取值；提供可執行規格謂詞 | SPEC100：運行時證書不是形式證明；公開結構可偽造，消費前重驗 |
| 101 | 依賴型別值參數化規格 | `bounded_spec8` | P_ℓ(x) ≡ 0≤x≤ℓ；ℓ₁≤ℓ₂ ⇒ P_ℓ₁⊆P_ℓ₂ | 給定上限值產生其對應的判定結果 | PARAM101：值依賴關係在執行期檢查，非編譯期依賴型別 |
| 102 | Lipschitz 梯度條件 | `smooth_descent_upper8` | f(y)≤f(x)+∇f(x)ᵀ(y−x)+(L/2)‖y−x‖² | 按輸入的梯度 Lipschitz 界計算下降引理上界 | SMOOTH102：需在含 x、y 線段的域上確有 L-Lipschitz 梯度；並非驗證該假設 |
| 103 | 跨視角張量重建收縮圖重寫 | `Tensor10`、`tensor10`、`unfold10`/`fold10`、`contract_axes10`、`tensor_near10` | T[i₁..i_d]；mode-k 展開 T₍ₖ₎ ∈ ℝ^{n_k×Π_{j≠k}n_j}；einsum 收縮：對配對軸求和，自由軸依序排列 | 展開/摺疊互逆、多軸收縮、恆等張量插入、隨機張量重寫證書（結合律、跨視角、錯誤配軸反例） | R103：fold(unfold(T,k))=T；‖(A·B)·C−A·(B·C)‖∞=0（浮點捨入級）；錯誤配軸可得不同結果 |
| 104 | 張量動力學稀疏編碼對齊 | `lasso_obj10`、`soft_threshold10`、`ista_step10`/`ista_run10`、`dict_equivariance_cert10`、`procrustes_perm10` | min_z ½‖y−Dz‖²+λ‖z‖₁；prox_λ‖·‖₁ = S_λ；ISTA：z⁺=S_{ηλ}(z+ηDᵀ(y−Dz)) | 軟閾值 proximal 網格驗證、ISTA 目標單調、正交代換等變、k!·2^k Procrustes 符號置換對齊 | R104：S_τ 為 ½(z−v)²+τ&#124;z&#124; 的極小；D₂=D₁Q ⇒ z₂(t)=Qᵀz₁(t) 逐步保持；η ≤ 1/‖D‖_F² 時目標不增 |
| 105 | 大-N 張量場論極限與 CP 張量培克 | `large_n_exact_moments10`、`large_n_scaled_cumulants10`、`large_n_monte_carlo10`、`cp_reconstruct10`、`khatri_rao10`、`minor2_max10`、`rank1_fit_residual10` | E[S]=N, Var[S]=2N；偏度 √(8/N)、過峰度 12/N；CP：T=Σ_r a_r∘b_r∘c_r；展開 T₍₀₎=A(C⊙B)ᵀ | 單態濃縮取樣（可重現 RNG）、CP 重建與展開恆等式、所有 2×2 小行列式判準、交替最大化秩-1 殘差 | R105：Var(S/N)=2/N 且 MC 一致；秩 1 ⇔ 三 mode 小行列式全 0；δ 張量小行列式 1（秩≥2）且兩項重建 ⇒ 秩=2 |
| 106 | 張量網路收縮路徑最佳化 | `chain_dp10`、`chain_bruteforce10`、`chain_order_str10` | 代價 (p_a×p_b)·(p_b×p_c) = p_a p_b p_c；區間 DP：C(i,j)=min_k C(i,k)+C(k+1,j)+p_i p_{k+1} p_{j+1} | 矩陣鏈 DP vs 全二元樹枚舉、左到右貪心對照、路徑重排同值不同記憶體 | R106：DP 代價 = 全枚舉最小（4 條鏈無差）；p=[3,2,4,2,5] 貪心 78 > 最優 58；路徑重排值差 0 但中間記憶體改變 |
| 107 | 權重合併與模型融合 | `loss_barrier_cert10`、`fisher_merge10`、`task_vector_apply10`、`relu_net10`、`kl_quadratic_form10` | 線性模式連通：L(γ(s)) ≥ ¼‖w₀−w₁‖²；Fisher 合併 w*=(ΣF_i)⁻¹ΣF_i w_i；任務算術 y(w+ΣcΔ)=y+Σc⟨Δ,x⟩ | 障壁掃描、Fisher 對角合併與梯度殘差、任務向量可加性、置換等價類 24 個、特殊化二次型 PSD | R107：直線插值最小損失 ≥ ¼‖w₀−w₁‖²；Fisher 合併梯度為 0；24 置換下網路輸出完全不變；q(Δz)≥0 且常向量在核 |
| 108 | 神經隨機微分方程 | `gauss_hermite10`、`sym_eig10`、`em_step10`、`generator_action10`、`ou_variance10`、`ck_semigroup_cert10` | dX=f(X)dt+g(X)dW；𝓛φ=fφ′+½g²φ″；Var(X_t)=σ²(1−e^{−2θt})/(2θ) | Golub–Welsch 求積（√k 次對角，E[z²]=1）、生成元 h→0 收斂階 1、OU 動差、EM 核正規化、C–K 特徵函數乘法性 | R108：數值 vs 解析生成元最大差 ~8e-4（階 1.000）；OU 誤差 O(h)；核行和偏差 0；CK 偏差 0（50 個 u） |
| 109 | 神經可塑性 | `hebb_step10`、`oja_step10`、`synaptic_normalize10`、`stdp_kernel10` | 純 Hebb w←w+ηxy（無界）；Oja w←w+ηy(x−yw) 收斂至主特徵向量；STDP K(Δt)=A₊e^{−Δt/τ} (Δt>0) | 幾何爆炸見證、Oja 60000 樣本收斂、歸一化 Hebb 範數守恆 1000 步、STDP 移位/奇對稱 | R109：純 Hebb 100 步 1→11、回饋幾何 1.1¹⁰⁰；Oja &#124;w₁/w₂−φ&#124;→≤0.08；歸一化範數偏差 0；STDP 殘差 0 |
| 110 | 神經注意力熵 | `softmax10`、`attn_entropy10`、`score_fraction_entropy10`、`attn_concentration10` | a=softmax(s/τ)；H(a)=−Σa ln a；0 ≤ H ≤ ln n；τ 增大 ⇒ H 不減（凹性） | τ 掃描 2⁻³..2⁴、極限 τ→±∞、三頭 Jensen 凹性、分數比例熵對照 | R110：τ 掃描熵 ⊂ [0,ln4]；τ→∞ 得 ln4、τ→0 得 0；H(平均注意力) ≥ 平均 H（差 0.886） |
| 111 | 神經校準與置信度 | `ece10`、`calibration_gap_decomposition10`、`isotonic_fit10`、`nll_temp10`、`brier10` | ECE=Σ(n_b/N)&#124;acc_b−conf_b&#124;；PAV 單調回歸；T 縮放 NLL；Brier=Σ(p−y)²/n | 完美校準 ECE=0、過度自信增量、ECE≥分歧、PAV vs 單調網格枚舉、NLL 單谷、Brier 恰當性 | R111：吻合分箱資料 ECE 0；+0.1 置信使 ECE 0.108→0.358；PAV 殘差 ≤ 非減網格最佳；Brier 網格最佳 0.65≈2/3 |
| 112 | 子空間權重合併 | `merge_shrinkage_cert10`、`subspace_projection_cert10`、`effective_rank10`、`low_rank_merge_cert10`、`subspace_merge_decompose10` | 加權平均收縮恆等式；Householder H=I−2uuᵀ；Eckart–Young：‖W−W_r‖_F² ≥ Σ_{i>r}σ_i² | 收縮恆等式殘差、Householder 零空間消去、奇異值尾平方和 vs 枚舉秩-2、共享/私有誤差分解 | R112：收縮恆等式殘差 0；⟨u,½(w₀+Hw₀)⟩=0；秩-2 殘差 = 尾平方和 = 枚舉最小；交叉項 0 |
| 113 | 權重空間元參數化 | `metalinear_weights10`、`metaconj_weights10`、`meta_gradient_cert10`、`meta_rank_bound_cert10` | w_θ=Aθ+b（仿射可達集）；∇_θL=Jᵀ∇_wL；k 維嵌入 ⇒ 可達集維度 ≤ k | θ 平均對應權重平均、Aᵀ vs 有限差分、共軛嵌入生成、秩-1 共線性 | R113：仿射生成誤差 0；元梯度與有限差分差 ≤1e-6；兩可達權重差與唯一方向共線殘差 0 |
| 114 | 傅立葉神經算子 | `dft10`、`idft10`、`circular_conv10`、`fourier_multiplier10`、`lowpass10`、`fno_spectral_cert10` | v_{t+1}=σ(Wv+𝓚v)，𝓚=F⁻¹(R·F)；Parseval ‖x‖²=‖X‖²/n；摺積定理；[T_s,𝓚]=0 | DFT/IDFT、乘子≡循環摺積、隨機訊號 Parseval、3 個位移等變、低頻截斷誤差單調 | R114：Parseval 誤差 ~1e-9（n=16）；摺積差 ~1e-9；等變差 ~1e-9；截斷 m≥3 後為捨入級 |
| 115 | 權重共享與跨層參數複用 | `tied_forward10`、`tied_gradient_cert10`、`shared_param_count10`、`tie_project10`、`toeplitz10` | 綁定：∂L/∂W=Σ_l ∂L/∂W_l；投影 P 冪等；Toeplitz T[i,j]=k[i−j]（對角常數） | 兩層綁定梯度加總 vs 有限差分、參數數節省率、P²=P、T^L 跨層複用等價 | R115：共享梯度相對誤差 ≤1e-6；獨立 202→全綁定 40（節省 0.802）；P²−P 偏差 0；T² 差 0 |
| 116 | 神經連續時間流匹配 | `cfm_loss10`、`vline10`、`gauss_vf10`、`flow_trajectory10` | L(x₀,x₁,t)=‖v_θ(x_t,t)−(x₁−x₀)‖²；最優 v = E[Δ&#124;x_t]；高斯邊際速度 (x₁−x₀)+(σ₁−σ₀)/σ_t (x−x_t) | 直線速度損失 0、變異數分解與 441 點網格、高斯邊際 ODE 解、非唯一速度場 | R116：直線 CFM 損失 0 且積分終點精確；最優速度=條件平均；高斯軌跡偏差 ≤1e-6；振盪速度損失 0.226 但終點差 0 |
| 117 | 權重空間跨模型融合 | `soup_geometry10`、`soup_triangle_cert10`、`quad_step10`、`quartic_step10`、`multistep_compose_cert10`、`symmetric_merge_cert10` | 任務算術：二次損失+Σc=1 ⇒ 任意步精確可加；Σc≠1 出現 η(1−Σc)Hw₀；群平均固定點 P w̄=w̄ | 三角不等式掃描、二次/四次模型多步合成、權重內插 vs 輸出內插、循環群平均 | R117：二次兩步可加殘差 0；Σc≠1 偏差 0.30；四次兩步二階殘差 >0；群平均殘差 0（半平均 1.25） |
| 118 | 神經連續時間流軌跡 | `flow_trajectory10`、`lin_flow_exact10`、`mat_exp10`、`flow_semigroup_cert10`、`flow_volume_cert10`、`flow_contraction_cert10` | dx/dt=v(x,t)；RK4 全域誤差 O(h⁴)；φ_{t+s}=φ_t∘φ_s；tr J=0 ⇒ det e^{Jt}=1 | RK4 steps 8/16/32 收斂比、矩陣指數乘法律、旋轉保範、不可壓縮體積、收縮流單調 | R118：誤差比值 17.8/16.9（理論 16）；半群差 0；det e^{Jt}−1=0；範數最大增加 0 |
| 119 | 絕對權重熵相變 | `spectral_entropy10`、`spectral_entropy_mat10`、`abs_weight_entropy10`、`abs_weight_mean10`、`sensitivity_ratio10`、`effective_support10` | S(β)=ln Σ exp(βa_k)；S″=Var≥0；Maxwell 關係 ∂²S/∂β∂θ=−1；N_eff=exp(H(p_β)) | 均勻譜熵上界、凸性與差分導數、Maxwell 混導、R(β) 單調、N_eff 相變序參量 | R119：均勻譜熵=ln5（尺度不變）；Var_min≥0；混導−1.000000；R(β) 0.75→0.667（單調）；N_eff 4→1.0001 |
| 120 | 微梯度累積閾值相變 | `accum_variance11`、`accum_snr11`、`critical_accum11`、`scaling_deviation11` | 獨立微批次平均 Var(ḡₖ)=σ²/k；SNR(k)=‖g‖√k/σ；k*=σ²/‖g‖²；多小步與線性大步差為有限步展開偏差 | 固定種子蒙地卡羅與 σ²/k 對照、SNR 閾值掃描、二次損失小步/大步解析差及上界 | R120：σ²=4 時 k*=4、SNR(1/4/16)=0.5/1/2；MC 方差符合 σ²/k；縮放差在幾何餘項界內 |
| 121 | 對稱性幾何表徵湧現 | `quad_feat_pred11`、`quad_feat_train11`、`mirror_mode11`、`quad_form_matrix11` | 二階特徵模型 f(x)=Σⱼ cⱼ(vⱼᵀx)²；D4 任務的解可由對稱群作用與二次型表示 | 圓周數值積分上的梯度下降、D4 變換等變性、軌道距離與離軌懲罰對照 | R121：訓練後二次型近似 diag(1,−1)；D4 殘差≤2e−3；軌道點損失近零且離軌點有正間隙 |
| 122 | 隱式狀態機追蹤湧現 | `hmm_*11`、`state_tracking_cert11`、`implicit_machine_cert11`、`tracking_gain_cert11` | 有限狀態 HMM 的前向後驗 b_t(s)∝P(o_t&#124;s)Σ_{s′}P(s&#124;s′)b_{t−1}(s′)，由歷史預測分布辨識隱狀態 | 三狀態循環 HMM 合成軌跡、前向濾波與預測分布分群，和不使用歷史的基線比較 | R122：81 個歷史均分為三組各 27；濾波信心約 0.783；追蹤準確率高於無歷史基線 |
| 123 | 少數樣本規則歸納湧現 | `conj_predict11`、`version_space11`、`min_disagreement11` | 6 位元合取假設空間 H={h∈{0,1}⁶}；版本空間為與已觀察標籤一致的假設子集 | 目標規則針對性負例使版本空間逐次減半；完整真值表識別、隨機樣本曲線與 10% 標籤雜訊下最小不一致解 | R123：64→32→16→8；完整表 64/64 唯一；60 例噪聲資料的最佳假設保留至少 2 個目標位元且測試準確率≥0.65 |
| 124 | 會話狀態恢復協議 | `session_apply11`、`session_resume11`、`op_key11`、`resume_all_cuts_cert11` | 確定性狀態轉移加操作冪等鍵；重放前綴/後綴應與無故障串行執行相同 | 逐一枚舉操作流所有斷點，比較恢復狀態與基準狀態；另構造缺少冪等鍵的副作用分叉反例 | R124：所有 4,100 個操作／斷點案例恢復一致；重複操作鍵被跳過，非冪等反例狀態分叉 |
| 125 | 生產級智能體可信治理 | `governance_audit_cert11`、`policy_monotone_cert11`、`governance_evidence_cert11` | 政策分成不可違反、需核准、可自由三層；審計指標是軌跡違規數，證據聲明帶明確門檻 | 有限治理狀態與政策序比較、軌跡逐項稽核、證據強度分級及錯誤聲明反例 | R125：480 條治理軌跡零違規；200 組政策單調性成立；證據門檻隨樣本支持度收緊 |
| 126 | 回溯軌道重入湧現 | `orbit_trace11`、`orbit_backtrack11`、`orbit_preimages11`、`orbit_basin_size11` | 有限模仿射映射 f(x)=(ax+c) mod m 的軌道首次重入分解為尾長 μ 與週期 λ；反向前像刻畫週期盆地 | 首訪索引表定位重複狀態、回溯週期入口、枚舉反向纖維與盆地；比較置換映射與非單射映射 | R126：48→32→0→0 的 μ=2、λ=1；f⁻¹(0)={0,32} 且盆地 64/64；置換 3x+1 無暫態，2x 有 63/64 暫態起點 |
| 127 | 零樣本圖演算法湧現 | `graph_*11`、`zero_shot_graph_cert11` | 同一同步鄰居聚合器以不同半環替換加總/乘積，實例化為多種圖上的傳播與著色任務 | 在四種有限圖族上用同一引擎執行三項任務；以精確標籤和逐圖有效性檢查交叉驗證 | R127：60/60 圖例正確；迭代次數≤n+1；最壞枚舉見證圖含 247 條邊 |
| 128 | 依賴圖環路死鎖相變 | `succ_from_edges11`、`find_cycle11`、`reach11` | 單資源等待圖存在有向環即為死鎖；若邊遵循嚴格全序則圖無環 | 枚舉 n=3 全部 64 張無自環有向圖；枚舉 n=4 的全序向前邊子集及 4096 張依邊數分層的圖 | R128：死鎖環判定與傳遞閉包一致 64/64；全序破環 64/64；n=4 的環比例隨邊數單調不減 |
| 129 | 對抗軌道偏轉相變 | `contraction_no_escape_cert11`、`critical_delta_cert11`、`exit_time_staircase_cert11` | 擾動系統的軌道偏差受乘子控制；收縮情形偏差不逃逸，不穩定情形逃逸門檻隨時域縮小 | 解析迭代式、臨界初值擾動 δ*(T) 及離散逃逸時間逐格掃描；和收縮基線比較 | R129：收縮倍率下未觀測到逃逸；不穩定倍率下 δ*(T) 與解析式吻合、逃逸時間呈整數階梯 |
| 130 | 多臨界點相變 | `landau_*11`、`double_sigmoid_cert11`、`tilt_symmetry_breaking_cert11` | Landau 位能駐點滿足 V′(x)=0、臨界退化另要求 V″(x)=0；外場項破壞 x↔−x 對稱 | 多項式根/駐點與拐點計數、雙 sigmoid 導數峰定位、正負外場下局部極值延續 | R130：導數/二階導數根數 5/4；雙峰位置約 1.003/2.998；外場使對稱雙井分裂 |
| 131 | 安全邊界自覺湧現 | `self_disagreement11`、`honest_bound11`、`self_aware_bound_cert11`、`honesty_tradeoff_cert11` | 在 &#124;z&#124;=&#124;x₁x₂&#124;≤1 時，&#124;sin z&#124;≤&#124;z&#124;；兩模型分歧 &#124;z&#124;/2，故 2 倍分歧是該區域的誠實誤差上界 | 固定種子 400 點比較真誤差與計算界、相關性、低估違反率與更保守倍數的平均成本 | R131：400 點誠實界違反 0、相關約 0.999；低估違反率 1.0；4 倍超保守平均成本約 4.08 |
| 132 | 受護欄約束智能體 | `guardrail_invariance_cert11`、`guardrail_tradeoff_cert11`、`grid_policy11` | 有限格點 MDP 上只允許安全動作的護欄策略；安全狀態集合對策略轉移封閉 | 精確動態規劃比較受限/未受限策略、逐步檢查遮罩不變性與危險狀態風險/回報權衡 | R132：200 步安全轉移全留在護欄內；受限策略風險為 0，價值 7；未受限基線出現 3 次危險 |
| 133 | 符號—神經雙向翻譯湧現 | `compile11`、`extract11`、`dlist_predict11`、`stepnet_forward11` | 有限決策列表與步階神經網路表示同一分段常數分類器；編譯與抽取在所測類別互逆 | 合成決策列表、編譯、抽取、格點與隨機查詢比對輸出，並掃描規則深度 | R133：8,000 個往返樣例、15,000 個矩形規則查詢及 2,400 個深度查詢皆零失配 |
| 134 | 形式化證明搜尋頓悟 | `dag_id11`、`prove_node11`、`search_work11`、`ancestor_count11` | 分層 AND-DAG 的節點需同時證明兩個前提；純樹回溯重複展開共享義務，memo 將完成義務當引理引用 | 用 n=4/8/16/20 對照未記憶搜尋與 DAG 唯一祖先計數；獨立反向走訪及正向 BFS 核對 | R134：n=20 展開 352715→110（約 3206.5×）；預算 1,000,000 下樹搜尋 n=21 可行、n=22 超額，memo n=64 僅 1056 |
| 135 | 少樣本元訓練頓悟 | `meta_run11`、`reptile_train11`、`steps_to_tol11` | 跨任務二次損失的元初始化；新任務內循環以梯度下降微調，分佈外任務可呈負遷移 | 合成任務族上的 Reptile 更新、3 步少樣本損失、達容差步數及 OOD 任務對照 | R135：3 步平均損失 0.0063 vs 1.0683；達標步數比 0.387；OOD 步數比 1.152 |
| 136 | 形式化護欄與契約驗證器 | `contract_checker_cert11`、`weakest_pre_cert11`、`runtime_guard_cert11` | Hoare 契約 {P} C {Q} 的有限可執行檢查；串接時以前一後置條件支援下一前置條件 | 有限整數域前/後置窮舉、組合閉合、最弱前置條件回代與執行期拒絕非法輸入 | R136：契約合成殘差 0；最弱前置滿足率 0.850；動態護欄 100/100 合法通過、非法拒絕 |
| 137 | 對抗性頓悟與魯棒性躍遷 | `fgsm11`、`min_perturb11`、`train_classifier11`、`robust_accuracy11` | 一維線性分類器的 FGSM 擾動與閉式翻轉距離 &#124;wx+b&#124;/&#124;w&#124;；對抗訓練改變 ε-魯棒準確率 | 跨臨界半徑查驗攻擊翻轉；以乾淨/對抗樣本訓練並掃描 ε 的魯棒準確率曲線 | R137：單點 ε*=0.55；ε=0.6 準確率由 0.55 升至 0.975、乾淨準確率 1.0；ε 曲線單調不增 |
| 138 | 權重空間擴散—平流—反應方程 | `Wadr16`、`wadr16_make`、`wadr16_cfl`、`wadr16_step`、`wadr16_symbol`、`wadr16_matrix`、`wadr16_strang_step` | 權重測度下的線性演化 ∂ₜu = −a∂ₓu + D∂ₓₓu + ru；上風＋中心差分為保守通量形式，正性要求 CFL 數 ≤ 1 | 週期邊界的顯式上風/中心離散、傅立葉符號與循環矩陣對角化、指數積分與 Strang 分裂的觀測階數、變係數下的交換子 | R138：正性見證 min 0.157163608、max 0.424791 ≤ 0.743563；總質量漂移僅由反應項 ru 驅動；常係數交換子為 0，變係數 ‖[A,B]‖=0.133 ⇒ Lie 1.00 階、Strang 1.99 階 |
| 139 | 熵正則最優傳輸與 Sinkhorn | `Wmeas16`、`wmeas16_make`、`wmeas16_quantile`、`w2_16`、`w2_brute16`、`wmeas16_geodesic`、`jko16_step`、`sinkhorn16` | 一維機率測度的 w₂ 有分位數閉式；熵正則最優計劃的目標值與線性計劃的差 ≤ ε·ln n；JKO 步在 w₂ 下收縮 | 分位數積分與暴力排列枚舉交叉核對、Sinkhorn 迭代至雙隨機耦合、熵偏差與 JKO 收縮量測 | R139：w₂ 閉式與 4! 排列枚舉一致（差 0）；16 個邊際的熵最優值 0.020408、與線性計劃差 0.023996 ≤ ε·ln16；JKO 收縮見證 |
| 140 | 因果核與記憶濾波 | `CausalKernel16`、`ck16_make`、`ck16_l1`、`ck16_apply`、`ck16_leaky`、`ck16_geometric`、`ck16_half_life`、`ck16_trunc_error`、`ck16_compose` | 因果核 h（n<0 為 0）的 ℓ¹ 誘導 ‖h∗x‖∞ ≤ ‖h‖₁‖x‖∞；IIR 遞歸與幾何 FIR 核等價；卷積可結合 | 固定種子訊號上的 ℓ¹ 收縮、半衰期、幾何核截斷誤差、IIR≡FIR 逐點比對、仿射掃描的結合律 | R140：‖h∗x‖∞ 0.48297697 ≤ 0.96711063；半衰期 3.106（比值 0.5120）；L=8 截斷誤差 0.065903 ≤ 0.166662；IIR 與 FIR 差為 0 |
| 141 | 動態層黏合 | `Sheaf16`、`sheaf16_make`、`sheaf16_obstruction`、`sheaf16_glue`、`sheaf16_restrict`、`sheaf16_pair_delta`、`sheaf16_reconstruct`、`evo16_transition`、`evo16_cocycle_res` | 區間覆蓋的層滿足 δ²=0，故障礙量收斂後可黏合為整體截面；么半群演化的黏合缺陷按 e^{−λΔ} 衰減 | 滑動窗口的障礙量迭代、限制映射相容檢查、餘圈→餘邊界的重建、演化轉移的黏合缺陷 | R141：障礙 0.17→0；重建殘差 0；演化黏合缺陷 0.049658530 = e^{−λΔ}·0.1 |
| 142 | 鞅與因果 OT 計劃 | `Mtree16`、`mtree16_make`、`mtree16_fair`、`mtree16_drift`、`mtree16_terminal`、`mart16_violation`、`mart16_mean`、`mart16_second`、`mart16_cond_expect` | 二元樹上的公平因果計劃唯一（零漂移 ⇒ 每步條件期望守恆）；偏置 b 的終端二階矩 E[X_T²]=T(1−b²)+(Tb)²；漂移的 w₂ 可加 | 12 個隨機計劃的枚舉與漂移量測、隨機變數的條件期望核對、局部 O(#nodes) 檢查對照 9^15 個計劃 | R142：零漂移計劃與公平計劃最大差 0；公平 E[X_T²]=4=T；b=0.3 時 E[X_T²]=5.08；局部檢查 O(#nodes) |
| 143 | 動態圖拉普拉斯 | `graphlap16`、`lap16_dirichlet`、`lap16_quadform`、`lap16_components`、`lap16_heat`、`lap16_interp` | xᵀLx = Σ w(Δx)²；零特徵值數等於連通分量數；λ₂ 的導數有 Hellmann–Feynman 閉式；權重切換保持均值 | 二次型重算、連通分量計數、Hessian 對中心差分的核對、切換動力學的均值與變異數追蹤 | R143：xᵀLx=4.632 = Σw(Δx)²；‖L1‖∞=0；2 個零特徵值 = 2 個分量；λ₂(0.5)=1.455013087518、dλ₂/ds=−0.76081849 vs −0.76081850；切換漂移 0、變異數率 4.040541 vs 2λ₂=4.000 |
| 144 | 解析度不變算子 | `ResOp16`、`resop16_make`、`res16_exp_steps`、`res16_euler_steps`、`res16_upsample` | 以 n 步 Euler 逼近生成元時 (A/n)ⁿ → e^A，故細解析度極限與解析半群一致；線性插值重採樣的缺陷為 O(Δ²) | 同一步數下的指數與 Euler 對照、重採樣缺陷的階數量測、快取指數的範數不增檢查 | R144：指數不變性差 0（Euler 偏差 0.928685）；重採樣階數 1.953；‖e^{−TA}x‖=0.545194903236475 ≤ ‖x‖ |
| 145 | 連續時間圖與權重流 | `Ctg16`、`ctg16_make`、`ctg16_flow`、`ctg16_total`、`ctg16_consensus`、`ctg16_generator`、`ctg16_uniformize`、`ctg16_hitting_mc`、`ctg16_hitting_exact` | 權重流 W(t)=e^{−Lt}W₀e^{−Lt} 保持 1ᵀW1；共識極限為 (1ᵀW₀1/n²)J；模態為 e^{−λᵢs}e^{−2λᵢt}；均勻化截斷誤差 ≤ 2×Poisson 尾 | 熱核指數的兩側乘積、總量守恆、模態配對（特徵值遞增 ⇒ 反向指標）、均勻化尾界、K₄ 命中時間精確解 | R145：總量守恆漂移 2e-9（總量 6.6）；模態最大差 0、λ₂=0.961158；均勻化 K4 1.0470 vs 1；命中時間 0→1 於 K₄ = 3/Λ = 1 |
| 146 | 時空分離與可分解算子 | `StSep16`、`stsep16_make`、`stsep16_haar`、`stsep16_ihaar`、`stsep16_time_mul`、`stsep16_space_haar`、`stsep16_identity_mul`、`stsep16_uncertainty` | 張量算子 F⊗H 的作用順序可交換、保能量；時間—頻率不確定關係 ΔtΔω ≥ 1/2；評估成本按維度相乘 | 兩條作用路徑與 Haar 往返、能量守恆、三種訊號的不確定積、張量化前後的成本計數 | R146：兩條路徑差 0、Haar 往返 0；‖(F⊗H)u‖²=‖u‖²；ΔtΔω gauss 5.0930、box 20.1706、tone 74.1797 ≥ 0.5；成本 65536→8192（8.00×） |
| 147 | 事件與尖峰驅動計算 | `Spike16`、`spike16_make`、`spike16_potential`、`spike16_recur`、`spike16_scale`、`spike16_renorm`、`spike16_naive` | 殘餘電位 V(t)=Σwᵢe^{−(t−tᵢ)/τ} 對尖峰時刻單調遞增、近因支配；IIR 遞歸等價；時間尺度協變；絕對時間求值會溢位 | 尖峰時刻掃描與貢獻排序、IIR 與閉式比對、尺度縮放、絕對時間與重正化的對照 | R147：V 0.572698→0.597243（貢獻 0.069483 < 0.135335 < 0.367879）；IIR 差 0；尺度協變差 0；naive t/τ=10⁶ → NaN，重正化 0.553001792775919 = 解析值 |
| 148 | 流匹配與整流流迭代採樣 | `PairSet16`、`rf16_make`、`rf16_interp`、`rf16_mean_velocity`、`rf16_euler_const`、`rf16_rot_euler`、`rf16_rot_exact` | 直線路徑的 CFM 目標速度為 E[dst−src&#124;X_t=x]；整流後耦合的路徑長不超過原弧長（弦 ≤ 弧），成本比為 2sin(ω/2)/ω | 配對集合契約、常數場的 1 步精確性、旋轉場的 Euler 觀測階數、路徑長三角不等式與閉式比值 | R148：CFM 損失 0、1 步 Euler 端點誤差 0；直度比 0.841471（弧 2.0000 vs 弦 1.6829）、Euler 階數 1.070；三個 ω 的重整流比值與 2sin(ω/2)/ω 最大差 0 |
| 149 | 多尺度均質化與慢快分離 | `homo16_effective`、`homo16_flux`、`homo16_averaged_flow`、`homo16_slowfast` | 一維層狀介質的等效係數為調和平均；平均化極限誤差 O(ε)；慢快分離中微觀積分器需 h_f < 2/γ | 等效係數閉式與通量重算、ε 減半的誤差階數、快變數的精確參考解與步長掃描 | R149：a*=0.851063829787234（通量重算同值）；調和 1.741101 ≤ 幾何 ≤ 算術 3.05；平均化階數 0.992；h_f=2.5/γ 誤差 2.639855（失穩） |
| 150 | 得分式擴散與機率流 | `Score16`、`score16_make`、`score16_alpha`、`score16_var`、`score16_score`、`score16_tweedie`、`score16_cond_mean`、`score16_affine`、`score16_affine_euler`、`score16_ancestral` | VP-SDE 的邊際為 N(αμ₀, s(t)) 且 s(t)=1−α²(1−σ₀²)；Tweedie 反投影 (x+(1−α²)∇log p)/α 等於條件期望；機率流 ODE 與 FPE 邊際一致 | Tweedie 與聯合高斯條件期望逐點比對、仿射變分方程的 RK4 推前、反向 Euler 的階數、確定性與祖先取樣的對照 | R150：Tweedie 最大差 8.88e-16；機率流推前與 FPE 偏差 3.44e-7（誤用純噪聲得分 0.509456）；反向 Euler 階數 0.998、256 步殘差 0 |
| 151 | 隨機熱力學漲落定理 | `Ft16`、`ft16_make`、`ft16_free_energy`、`ft16_mean_path`、`ft16_work_mean`、`ft16_work_var`、`ft16_dissipation`、`ft16_logpdf`、`ft16_reverse_mean`、`ft16_simulate_forward`、`ft16_simulate_reverse` | 傾斜諧振子的自由能差 ΔF=−f₁²/(2k)；線性協議下功為高斯，Jarzynski 等式退化為 ⟨W⟩−ΔF=βVar(W)/2；耗散 D(τ)>0 且 D·τ→f₁²/k² | 閉式均值/變異數、精確 Ornstein–Uhlenbeck 轉移的路徑模擬、Crooks 比值與時間反演的鏡像功、耗散倒數律 | R151：四個 τ 的 Jarzynski 殘差 0（模擬相對誤差 3.7%/3.3%）；Crooks 殘差 4.44e-16、正/反向耗散差 5.6e-17；最小耗散 0.109380、D·τ=0.875042→1 |

## 2. 三值／四值邏輯真值表

| 運算 | K₃ 結果 | B₄ 結果 | @rt.Trit | 備註 |
|---|---|---|---|---|
| U ∧ T | U | U | U | K₃ 閉合域內 |
| U ∨ T | T | T | T | K₃ 閉合域內 |
| ¬U | U | U | U | K₃ 閉合域內 |
| T ∧ F | F | F | F | K₃ 閉合域內 |
| U → F | U | U | U | K₃ 閉合域內 |
| T ∧ B | n/a | B | U | B 閉合（K₃ 外） |
| T ∨ B | n/a | T | T | B 閉合（K₃ 外） |
| ¬B | n/a | B | U | B 閉合（K₃ 外） |
| T ⊕ F | n/a | B | U | B 閉合（K₃ 外） |
| T ⊗ F | n/a | U | U | B 閉合（K₃ 外） |

## 3. Busy Beaver 與停機問題

| n | S(n) 步數 | Σ(n) 個 1 | 執行結果 | 文獻 |
|---|---|---|---|---|
| 1 | 1 | 1 | Halts(1,1) | 1 |
| 2 | 6 | 4 | Halts(6,4) | 6 |
| 3 | 14 | 6 | Halts(14,6) | 14 |
| 4 | 107 | 13 | Halts(107,13) | 107 |

## 4. 熵域：Ingleton 分數掃描（非 Shannon 型證據）

| t | Ingleton 差 d | Ingleton 分數 d/H(ABCD) | 分類 |
|---|---|---|---|
| 0.000 | 0.000000 | 0.000000 | 邊界 |
| 0.050 | -0.085549 | -0.058236 | 違反 Ingleton（非 Shannon 型） |
| 0.100 | -0.141901 | -0.082408 | 違反 Ingleton（非 Shannon 型） |
| 0.150 | -0.168136 | -0.089373 | 違反 Ingleton（非 Shannon 型） |
| 0.200 | -0.162582 | -0.082489 | 違反 Ingleton（非 Shannon 型） |
| 0.250 | -0.122556 | -0.061278 | 違反 Ingleton（非 Shannon 型） |
| 0.300 | -0.043856 | -0.022251 | 違反 Ingleton（非 Shannon 型） |
| 0.350 | 0.080319 | 0.042694 | 滿足 Ingleton |
| 0.400 | 0.262009 | 0.152160 | 滿足 Ingleton |
| 0.450 | 0.527206 | 0.358889 | 滿足 Ingleton |
| 0.500 | 1.000000 | 1.000000 | 滿足 Ingleton |

## 5. 可達性抽象精度

| 系統 | 抽象 | 初始區間 | 抽象可達上界 | 真軌跡終點 | 健全 | 收斂 |
|---|---|---|---|---|---|---|
| 收斂型 (0.5x) | 區間 | [-1,1] | [-1.00,1.00] | 0.500 | ✓ | ✓(1) |
| 發散型 (1.2x) | 區間 | [-1,1] | [-6858816903929004,6858816903929004] | 1.200 | ✓ | ✗ |
| 切換型 (±) | 區間 | [-1,1] | [-2.00,2.50] | -1.100 | ✓ | ✓(120) |

## 6. 控制不變核

| 網格 | 安全格數 | 核大小 | 迭代步數 | 穩定 | 極大 |
|---|---|---|---|---|---|
| 4×4 | 16 | 16 | 1 | ✓ | ✓ |
| 8×8 | 64 | 64 | 1 | ✓ | ✓ |
| 12×12 | 144 | 144 | 1 | ✓ | ✓ |
| 16×16 | 256 | 256 | 1 | ✓ | ✓ |

## 7. 約束可行集：POCS 與 Farkas

| 多面體 | POCS 收斂 | 剩餘違反量 | 迭代 | Farkas 憑證 |
|---|---|---|---|---|
| 可行：x≤1, y≤1, x+y≥0.5 | ✓ | 0.000000000 | 1 | 無（可行，符合 Farkas） |
| 不可行：x≤-1, x≥2 | ✗ | 3 | 2 | 有 (yᵀb=-3.00) |

## 8. 帕累托前緣（彈簧-阻尼取捨）

| 質量 m | 剛度 k | 備註 |
|---|---|---|
| 0.500 | 6.500 |  |
| 0.950 | 4.638 |  |
| 1.400 | 3.658 |  |
| 1.850 | 3.053 |  |
| 2.300 | 2.643 |  |
| 2.750 | 2.346 |  |
| 3.200 | 2.122 |  |
| 3.650 | 1.946 |  |
| 4.100 | 1.804 |  |
| 4.550 | 1.688 |  |
| 5.000 | 1.591 |  |

## 9. 擴充層：控制／時態（名詞 16–30）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| KL | KL 三性質：非負 min=0.000000、對稱性破壞 1.319335、三角不等式反例 8/64 | 1.319335 | ✓ |
| CMI | CMI 恆等式：鏈式殘差=0.000000000、熵差殘差=0.000000000、min I=0.000315；條件化使互資訊變大 51 例、變小 9 例 ⇒ 與 I(X;Y) 無固定序 | 0.000000 | ✓ |
| MIX | I1 XOR ⇒ I=-1.000000（極小）；I2 獨立 ⇒ I=0.000000000；I3 排列對稱殘差=0.000000000；I4 收支/橋接殘差=0.000000000；貪心去冗餘首二選掩碼=5 | 1.000000 | ✓ |
| CLF | CL1 Sontag 恆等式殘差=0.000000000（max V̇=-0.343581366）；CL2 Hurwitz=P≻0 虛軸 ±j=無解/非正定 不穩定=無解/非正定 （Lyapunov 定理：Hurwitz ⟺ AᵀP+PA=−I 有正定解；虛軸/不穩定則無正定解）；CL3 取樣實現見 `theorem_clf_sampled` | 0.000000 | ✓ |
| CLF+ | CL3 取樣保持：臨界週期 h*=0.2048（h ≤ 0.1024 時 V 單調下降；h ≥ h* 出現上升）⇒ 連續 CLF 保證不能無條件離散實現 | 0.204800 | ✓ |
| VLF | VL1 min(e^{Wt})=0.096733093 ≥ 0；VL2 比較界最大違反=-0.000136750（100 條軌跡）；VL3 加權和單調衰減=是；W 最大實部特徵值=-0.372508 | 0.372508 | ✓ |
| MLF | ML1 模式內衰減 ✓✓；ML2 min-switching 2000 步最大單步增量=-0.001690930、切換 626 次、V 由 1219763.7 降至 517265.04420894856；ML3 凸包 λA₁+(1−λ)A₂ 於 λ*=0.001 起最大實部特徵值達 49.900 ≥ 0 ⇒ 依 Liberzon 必要條件**不存在**共同二次 Lyapunov；而 400 個隨機 P 只命中 0 次、逐模式 Lyapunov 方程皆有解 ⇒ MLF 嚴格強於 CQLF | 0.000004 | ✓ |
| ZOCBF | CB1 QP 精確性（2000 組）：min ψ=0.000000000、不干預 1053 例（u_safe=u_nom）、修正 947 例且皆推到 ψ=0（最大偏差 0.000000000）；CB2 邊界層平均修正量 α=0.5:修正=0.570 α=1.0:修正=0.563 α=2.0:修正=0.552 α=4.0:修正=0.528 α=8.0:修正=0.481 ⇒ 隨 α 單調遞減=是 | 0.000000 | ✓ |
| ECBF | CB3 ECBF 閉環解析解 h(t)=h0(1+ωt)e^{−ωt}：ω=2.00、h0=1.000、t=1 時數值 h=0.338311 vs 解析 0.338338、5 個時刻最大偏差=0.000079100、min h=0.338359 ≥ 0（指數不變性） | 0.000921 | ✓ |
| HOCBF | CB4 線性 HOCBF ≡ ECBF(k₁+k₂,k₁k₂)：500 組逐點最大差=0.000000003；CB5 k₃=0:minh=0.002672,h(T)=0.00266696,ū=-0.245 k₃=5:minh=0.005032,h(T)=0.00502320,ū=-0.241 k₃=50:minh=0.018509,h(T)=0.01848112,ū=-0.222 ⇒ min h ≥ 0 恆成立且 h(T) 隨 k₃ 單調增大（貼邊程度可調） | 0.000000 | ✓ |
| HINF | H1 掃頻 ‖G‖∞=2.000000 vs 解析 &#124;cb&#124;/a=2.000000（峰值在 ω=0.0000）；H1' 時域能量比最大偏差=1.809%；H2/H3 BRL 最小可行 γ=2.0000 ⇒ 次優可行域 [‖G‖∞,∞) | 0.000000 | ✓ |
| LOOP | LT1/LT2 迴圈變換：6 矩陣 × 5 個 γ，‖γM‖_F/‖M‖_F − γ 的最大偏差=0.000000000；穩定性判定於所有 γ 下一致=是 ⇒ γ 只是「增益座標」，不改變系統結構 | 0.000000 | ✓ |
| SG | SG1–SG3 L₂ 小增益（8 次隨機 d，Δ=飽和+增益）：(0.30,0.50):實測=0.151,界=0.353,殘差=0.000000✓ (0.50,0.50):實測=0.268,界=0.667,殘差=0.000000✓ (0.80,0.40):實測=0.451,界=1.176,殘差=0.000000✓ (0.90,1.20):實測=inf,殘差=0.000000✗ (1.05,0.98):實測=inf,殘差=0.000000✗ ⇒ γ₁γ₂<1 時實測增益 ≤ γ₁/(1−γ₁γ₂)（壓縮映射），γ₁γ₂>1 時界失效 | 1.000000 | ✓ |
| LTLCTL | T1 LTL↔CTL(全稱) 在 4 公式 × 3 起始狀態上一致 21/21；T2 於「0→{{1,2}}, 1→1, 2→{{2,1}}」結構：AG EF p 從狀態 0 成立，但 G F p 在軌跡 0,2,2,2,… 上 不成立 ⇒ AG EF p 不是 LTL 可表達（CTL 嚴格更強）；另 E X p 於狀態 0 成立、A X p 不成立 ⇒ 分支量化的本質差異 | 1.000000 | ✓ |
| STL | T3 STL 布林一致性 6/6（ρ=0.050,0.200,0.050,…）；T4 組合律：∧ 的最大殘差=0.000000000、¬ 的殘差=0.000000000 ⇒ ρ 是 true-Boolean 的可微嵌入 | 0.000000 | ✓ |
| STL* | T5 STL 靈敏度：100 組隨機訊號上 &#124;ε*−ρ&#124; 最大=0.000000000；合取公式 ε*=0.200000、ρ=0.200000 ⇒ 平移不變性 ⇒ ε* 即「安全裕度」 | 0.000001 | ✓ |

## 9b. 擴充層：可達性／不變量／Lipschitz／風險（名詞 31–45）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| ZONO | Z1 精確線性像殘差=0.000000000；Z2 包含性違反=0；Z3 盒近似最大體積比=36.1840 | 1.000000 | ✓ |
| HJ | HJ1 半 Lagrangian 上風的 L¹ 收斂階 p=0.709（64→128→256 格；細網格可達集長度 0.31250、解析 0.32974、未誤觸不安全集=是（d1=0.380625 d2=0.219590）；HJ2 非擴張：兩剖面差 2.0000 → 0.4245（增量 0.000000000 ≤ 0） | 0.709075 | ✓ |
| SUP | SF1/SF2 支援函數的 Minkowski 加法性：最大殘差=0.000000000（200 組 × 8 方向，全部為等式）；SF3 盒近似的平均方向間隙=0.131756、最小 0.000000 ≥ 0 ⇒ 盒只在座標方向緊 | 1.000000 | ✓ |
| FWBW | FW1 收縮流管半徑 r₀=0.10000 → r₂₀=0.02476（收緊=是）；BW1 前向模擬與後向 cpre 判定一致 40/40（後向最長迭代 4 ≤ &#124;S&#124;=6） | 1.000000 | ✓ |
| CTRL | CT1/CT2 Kalman 秩判準與 PBH 測試一致 3/3：雙積分器=rank2/PBH✓/可達維度2/散佈√=1.350 無控制通道=rank2/PBH✓/可達維度2/散佈√=22.128 不可控（B 落在 A 的不變子空間）=rank1/PBH✗/可達維度1/散佈√=4.351 （Kalman 秩 = 可達子空間維度：可控者張滿 n 維，不可控者只剩 rank C 維） | 3.000000 | ✓ |
| INV | IN1 P₁(&#124;x&#124;≤1) 對 ẋ=0.5x 為偽不變量（反例索引 17）、P₂(x≥0) 為真不變量；IN2 k-歸納最小成功 k 分佈（k=1..4, 未成功記 0）=[15, 3, 2, 0, 0] ⇒ 需 k>1 的案例 2/20（1-歸納不足） | 2.000000 | ✓ |
| FINV | FI1 Nagumo 判準與 400 步軌跡模擬一致 1/2：菱形 &#124;x&#124;₁≤1：Nagumo=真、12 條軌跡全留=是；偏心盒 [1,2]²：Nagumo=假(約束3)、12 條軌跡全留=否(0/12)；⇒ 收縮系統的不含原點集合必被逃逸（條件與模擬同向） | 0.000000 | ✓ |
| CINV | CI1 W 不動點疊代：全空間收斂用 1 步、去右列用 1 步（≤ &#124;S&#124;=25）；CI2 控制不變集 &#124;K&#124;=20 嚴格大於無控制不變集 &#124;I&#124;=6（差 14 個狀態 = 控制買回的安全）；CI3 K(S₁) ⊆ K(S₂) 對嵌套安全集成立=是 | 14.000000 | ✓ |
| LIP | LP1 全域常數 L*=1.249911、實測上確界 1.219326（緊度 0.9755，6 項檢查通過 6/6）；LP2 旋轉場 L=1 但單側常數 L₋=0.000000000、實測比值 1.000000；LP3 f=−x³ 單側常數 L₋=-0.000100（[−2,2] 上斜率達 12.0 ⇒ 非全域 Lipschitz）；LP4 L(f∘g)=0.300000、Banach 第 10 步誤差 0.001953125 ≤ 界 0.001953125 | 0.030585 | ✓ |
| COV | RC1 邊際覆蓋=0.9025（α=0.1、q̂=0.8910）；α 掃 40 點（步長 0.00025 = 0.1×樓梯）與 rank 公式差 0 次、只得 5 個相異 q̂、樓梯寬度 1/(n+1)=0.002494；RC2 單一 q̂ 的分層覆蓋：0.700~1.000、落差 0.300（最差層遠低於 1−α=0.9）；RC3 分層 q̂ 後：0.910~0.920、落差 0.010、整體覆蓋 0.9125、平均寬度 1.782→1.435；RC4 τ 掃描接受率 1.000→0.590（單調=是）、風險 0.098→0.000、Hoeffding UCB 保守 5/5 | 0.042500 | ✓ |

## 9c. 名詞 49–51 與第 1–3 回合限制打通

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| SCM | SCM1 拓撲序=[0,1,2]、環圖拒絕=是；SCM2 觀測斜率=1.851949（偏誤 0.351949）≠ do 效應=1.500000；SCM3 後門效應=1.515010（誤差 0.015010）；SCM4 同值／線性反事實誤差=0.000000000/0.000000000 | 0.151949 | ✓ |
| 2SLS | 2SLS1 ‖2SLS−Wald‖=0.000000000；2SLS2 OLS 偏誤=0.2853、2SLS 誤差=0.0441、第一階段 F=1502.61；2SLS3 Sargan 有效=0.017/無效=1748.375（df=1）；2SLS4 π=1.00:F=195.15,RMSE=0.053; π=0.35:F=25.57,RMSE=0.148; π=0.12:F=4.04,RMSE=0.644; ；2SLS5 95% CI=[1.164,1.248] | 0.241161 | ✓ |
| DSEM | DSEM1 結構殘差=0.000000000；DSEM2 展開 SCM 誤差=0.000000000；DSEM3 loglik 真/錯=-491.575/-596.256；DSEM4 濾波共變不增=是、比較界=成立、do 間隙 2.0831→0.0000；DSEM5 同期環拒絕=是 | 104.680283 | ✓ |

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

## 9d. 名詞 46–48（精煉／Π／Σ 型別）與第 5 輪跨回合結構編排

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| TY46 | TY1 精煉型別：子型別 P<:Q 7/7 單調傳遞、越界反例 4/4 攔截、正區間保護 Iv::div=[0.25,1.0]、R7 推進=19 | 19.000000 | ✓ |
| TY47 | TY2 Π-Type：Box↔Array[Iv] 雙向同構誤差=0.000000000、矩陣結合律誤差=0.000000000、錯維攔截=2/2 | 1.000000 | ✓ |
| TY48 | TY3 Σ-Type：π₁(pack(x,p))=x 誤差=0、Σ 消費端重驗見證、失敗 Cert 打包被拒絕 | 0.425000 | ✓ |
| ARCH1 | ARCH1 單步區間↔Zonotope 差=0.000000000；16 步純區間寬=13.4858（包裹爆炸）vs Zonotope 寬=0.0527；zono_cegar_reach 消除偽反例 | 256.000000 | ✓ |
| ARCH2 | ARCH2 Park 對偶 gfp(F)=¬lfp(F^∂) 成立、AG p=¬EF¬p 遮罩=0（與位元版 ctl_sat 全等，步數=7/7） | 1.000000 | ✓ |
| ARCH3 | ARCH3 形式李導數誤差=0.000000000、三次非線性 SOS 李雅普諾夫=✓、Psatz 圓盤 CBF=✓、HOCBF Metzler 比較界=0.7396、鏈模擬 min_h=0.9248 | 1.664366 | ✓ |
| ARCH4 | ARCH4 (I−B)⁻¹ 誤差=0.000000000；SCM 隱混淆 OLS 偏誤=0.4054 vs 2SLS 誤差=0.0362（恢復 do 效應 1.5）；DSEM Stein 殘差=0.000000004、互資訊率=0.5372 nats | 0.369166 | ✓ |
| ARCH5 | ARCH5 變異相變：V=0.25 時 Hoeffding(0.0480)<Bernstein(0.0660)；p=0.02 時 Bernstein 領先=0.0181（mean=0.0225, UCB=0.0567）；DKW 同時包絡覆蓋率=0.9550 | 0.018123 | ✓ |

## 9e. 名詞 52–68（代數與非古典邏輯／混成與 Markov 轉變／條件熵族／不可判定邊界／可行域／泛化與定向互資訊）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| HEY52 | HEY1 伴隨律=125/125、偽補最大性=25/25；HEY2 分岔 Kripke 排中律有效率=0.40、Peirce=0.88（反例成立），Glivenko ¬¬有效率=1.00/1.00、三否定律誤差=0.000000000 | 0.600000 | ✓ |
| MV53 | MV1 Chang 公理誤差=0.000000000、誘導格誤差=0.000000000；MV2 冪等僅限布林元=是(0.5⊙0.5=0)；MV3 距離三角不等式=✓、Mundici 函子誤差=0.000000000 | 0.500000 | ✓ |
| PARA54 | PARA1 爆炸原理 ECQ 反例=2/16、無守衛 DS 反例=2/16；PARA2 一致守衛 ∘p 恢復 DS 反例=0/16；PARA3 知識庫矛盾隔離 kb=[B,B,T,T]、@rt.trit_gate 攔截 B=✓ | 4.000000 | ✓ |
| ETS55 | ETS1 σ*=0.3551、V:1.476→0.00004、max ΔV=-0.000001；ETS2 MIET=6 步、節省通訊=91.5%；ETS3 超臨界反例 max ΔV=10.0771>0 | 0.915000 | ✓ |
| SMC56 | SMC1 斜投影 ‖P_s²−P_s‖=0.000000000、‖cᵀP_s‖+‖P_sb‖=0.000000000；SMC2 到達時間=0.798≤&#124;s₀&#124;/η=0.800；SMC3 硬切換抖振=1099 次 vs 邊界層抖振=0 次（&#124;s_T&#124;=0.00000≤φ=0.04, &#124;s_hard&#124;=0.00100） | 1099 | ✓ |
| MDP57 | MDP1 Bellman 壓縮比=0.7924≤γ=0.85；MDP2 策略迭代 2 步收斂（單調=是）vs 值迭代 165 步、‖V_PI−V_VI‖_∞=0.000000002、Banach 殘餘界=0.000000000 | 0.057577 | ✓ |
| CCE58 | CCE1 雙路徑差=0.000000000、鏈式誤差=0.000000000；CCE2 Gibbs H(P,Q&#124;X)≥H(Y&#124;X) 60/60 成立（Q=P 超額=0.000000000）；CCE3 溫度校準 T*=3.0 損失 1.8513→1.2955 | 0.555877 | ✓ |
| CME59 | CME1 H_∞(Y&#124;X)≤H(Y&#124;X) 與 H_∞(Y&#124;X)≤H_∞(Y) 80/80 成立、Bayes 對偶誤差=0.000000000；CME2 針尖洩露反例：Shannon H(Y&#124;X)=2.0000 bits 看似安全，但 H_∞(Y&#124;X)=0.9125 bits < 1（落差=1.0875） | 1.087463 | ✓ |
| SER60 | SER1 熵率 ℋ(𝒳)=1.2830 ≤ H(π)=1.5486、平穩殘差=0.000000000；SER2 塊熵誤差 T=2/10/60：0.4084→0.0933→0.0156；SER3 AEP 軌跡誤差=0.0221 | 0.265628 | ✓ |
| PCP61 | PCP1 正例匹配長度=2；PCP2 長度不變量 O(k) 反證=✓、前綴樹窮盡反證=✓、一元判定=✓；PCP3 有界深度 B=1..8 計時器反證=8/8 | 8.000000 | ✓ |
| LRA62 | LRA1 Fourier–Motzkin 可行內點=✓、不可行 Farkas 對偶=✓（零未知區）；LRA2 非線性圓盤=ProvenTrue、正定二次=RefutedFalse、退化相切點 x₁²+x₂²≤0=UnknownExhausted(δ-邊界) | 1.000000 | ✓ |
| LYB63 | LYB1 局部 ROA(c=0.64) 衰減=✓（裕度=0.0312）、外圍逃逸反例 V̇(1.5,0)=+5.625>0；LYB2 Df(0)=0 線性化失敗=✓；LYB3 次數分離：二次 V₂ 在 (2,1) 處 V̇₂=+14.0>0 失敗，四次 V₄=x₁⁴+x₂⁴ SOS 全域證明=✓ | 14.000000 | ✓ |
| EWP64 | EWP1 強帕累托 &#124;𝒫&#124;=3 ⊊ 弱帕累托 &#124;𝒫_w&#124;=5（分離 2 個平台退化點）；EWP2 非凸凹陷點 (0.7,0.7) 線性純量化僅得 2/3 點，擴增 Chebyshev 恢復 3/3 點；EWP3 KKT 認證=✓ | 2.000000 | ✓ |
| CCF65 | CCF1 單調嵌套 𝒳_DR(0.05)⊂𝒳_G(0.05)⊂𝒳_G(0.10)=✓；CCF2 α≤0.5 凸性=✓、α>0.5 中點非凸反例 margin=-1.00<0；CCF3 偏態同矩分佈下高斯覆蓋=0.90<0.95 vs Cantelli DRCC 覆蓋=1.00≥0.95 | 0.100000 | ✓ |
| REC66 | REC1 無終端不變集反例：&#124;𝒳_0&#124;=20→&#124;𝒳_1&#124;=15→&#124;𝒳_5&#124;=15（產生 5 個有限步死鎖狀態）；REC2 終端控制不變集 &#124;𝒳_f&#124;=10→&#124;𝒳_5&#124;=&#124;K*&#124;=15 滿足 𝒳_k⊆𝒳_{k+1} 全視域遞迴可行=✓ | 5.000000 | ✓ |
| FMI67 | FMI1 獨立乘積 5 種 I_f=0（誤差=0.000000000）、FKL==@rt.mutual_info 差=0.000000000；FMI2 泛化 DPI 通過=250/250；FMI3 Pinsker–Le Cam 夾擠鏈=✓、IB=0.4716、直方圖 MI=2.00 | 2.000000 | ✓ |
| DMI68 | DMI1 Massey–Kramer 守恆殘差=0.000000000、@rt.cond_mutual_info 差=0.000000000；DMI2 純前饋 (I_fwd=1.0620, I_fb=0.0000) vs 純反饋 (I_fwd=0.0000, I_fb=0.5310) 100% 分辨因果流向 | 1.062009 | ✓ |

## 9f. 名詞 69–84（第七輪）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| MINE69 | MINE1 NWJ≤DV≤I 夾擠=50/50、T* 緊緻誤差=0.000000000；MINE2 平移不變性 Δ(DV−NWJ)=12.5262、MINE 收斂誤差=0.000000；MINE3 InfoNCE K=2/8/32：0.185→0.519→0.637 ≤ I=0.680 | 12.526191 | ✓ |
| ISS70 | ISS1 最優 Young 增益 γ*(ε*=1.0)=0.7235 < γ(0.25)=1.0938；ISS2 終極範數=0.2947 ≤ γ*‖u‖_∞=0.5788、CICS 終值=0.00058；ISS3 0-GAS⇏ISS 反例逃逸 x=2149.0>100 | 0.284083 | ✓ |
| CQLF71 | CQLF1 包含鏈 &#124;Ω_max&#124;=309 ⊂ &#124;Ω_P1&#124;=523 ⊂ &#124;Ω_hull&#124;=817（面積擴張比=1.562）；CQLF2 扇區最大 Dini 導數=-6.5846<0；CQLF3 軌跡 V_max：2.600→0.0544 | 0.562141 | ✓ |
| LAS72 | LAS1 退化點 L_fV(1.5,0)=0.000000000、有限步修剪存活樣本數=1/9（唯一原點）且能量單調衰減；LAS2 不可觀反例 &#124;M&#124;=9/9（收斂至極限圓周而非原點） | 8.000000 | ✓ |
| SFQP73 | SFQP1 與 @rt.cbf_qp_project 差=0.000000000；SFQP2 衝突區鬆弛 δ*=0.7700、KKT=✓；SFQP3 避障軌跡 min h_safe=0.0458≥0 vs 未過濾穿障反例 min h=-0.2008<0 | 0.246663 | ✓ |
| ACBF74 | ACBF1 李導數對消殘差=0.000000000；ACBF2 未知漂移 θ*=1.8 下名義 CBF 越界反例 min h=-1.1975<0 vs aCBF 全程安全 min h=0.2062>0（min h_a=0.2062） | 1.403630 | ✓ |
| DDCBF75 | DDCBF1 @rt.empirical_coverage=1.0000（50/50 通過真實 CBF）；DDCBF2 半徑收縮 N=5/25/100：0.153→0.067→0.054；DDCBF3 未扣減天真回歸違規反例=21/50 | 0.099081 | ✓ |
| RIC76 | RIC1 ARI 負定裕度=4.7781、LMI 換元殘差=0.000000000；RIC2 閉環 ‖T_zw‖_∞=0.1200<γ=1.50（BRL=✓）；RIC3 DARE 殘差=0.000000003、Biquad 高低頻增益=0.018/1.000 | 1.380048 | ✓ |
| SSV77 | SSV1 非結構化 σ_max=5.018>1（未能認證）vs D-縮放 μ=0.6162<1（與解析 μ 差=0.00000000）；SSV2 失穩憑證 &#124;det(I−MΔ*)&#124;=0.000000000；SSV3 兩個候選矩陣 μ：1.25→0.65 | 4.401779 | ✓ |
| NESG78 | NESG1 歐幾里得譜範數 ‖Γ‖₂=2.5160>1（傳統小增益失效）vs 非歐幾里得加權範數 ‖Γ‖_{w,∞}=0.6642<1（裕度=0.3358）；NESG2 歐幾里得範數發生暫態越界（1.43→2.58），而 V_{w,∞} 100% 單調收縮 | 1.851849 | ✓ |
| DL79 | DL1 混成 ATP 控制器 [α*]Inv=✓、無守衛反例攔截=✓、@rt.loop_inv_verify=✓；DL2 微分切割定理：直接 DI 失敗（L_f p(1,-2)=-2<0），切入輔助不變量 c(x)=x₂≥0（L_f c=x₁²∈ΣSOS）後 Psatz 證明=✓ | 1.000000 | ✓ |
| PCTL80 | PCTL1 協議成功機率 P*(s0)=0.8500（解析值 0.85，誤差=0.000000000）、有界 k=1/3/∞：0.600→0.810→0.850；PCTL2 零測度迴圈分離：CTL A[U]=F vs PCTL P_{=1}[U]=T(1.0000) | 0.250000 | ✓ |
| TLTL81 | TLTL1 複合規格魯棒度 ρ=0.1000>0、平移靈敏度誤差=0.000000000；TLTL2 Release 對偶與 (⊥ R q)=G q 誤差=0.000000000；TLTL3 光滑誤差 β=2/10/50：0.858→0.005→0.0000≤0.0832 | 0.100000 | ✓ |
| CEGAR82 | CEGAR1 粗分割（4 塊）因 {1,2} 合併產生虛假路徑 B0→B1→B2→B3(Unsafe)；CEGAR2 自動分裂 {1,2} 與 {3,4}（精化 2 輪至 6 塊）消除虛假反例並通過 @rt.bitset_avoid_check=✓ | 2.000000 | ✓ |
| PZ83 | PZ1 區間算術 [-1,1]-[-1,1]²=[-2.0,2.0]（寬 4.0）vs 多項式 Zonotope 偶次分裂包絡 [-2.0,1.0]（寬 3.0，削減上界 1.0 虛假膨脹）；PZ2 101 點包含率=100%、@rt.interval_div=✓ | 1.000000 | ✓ |
| FLOW84 | FLOW1 20 步阻尼旋轉流管半寬：無包裹 @rt.zono_flowpipe=0.1669 vs 樸素區間盒包裹爆炸=77.21（膨脹比=462.6×）；FLOW2 面法向支援函數 ρ_{ΦZ₀}(e₀)=ρ_{Z₀}(Φᵀe₀) 誤差=0.000000000 | 462.6081270503061 | ✓ |

## 9g. 名詞 85–102（第八輪）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| REACH85 | 可能前向映像含受擾動分支：{1,2}，兩步 {2,3}。 | 0.000000 | ✓ |
| MUST86 | ∃控制∀擾動的至多兩步必達集為 {0,1,3}；狀態2無法保證。 | 0.000000 | ✓ |
| POST87 | 二步映像等於一步映像的再映像。 | 0.000000 | ✓ |
| KIND88 | 不可達狀態造成一歸納失敗，二歸納成功。 | 0.000000 | ✓ |
| ALG89 | L_f x=x² 是 SOS；x³=x·x² 在 x≥0 上有代數憑證。 | 0.000000 | ✓ |
| DATA90 | 排序與長度不變量及反例。 | 0.000000 | ✓ |
| LIP91 | L(g∘f)≤L(g)L(f)=6；局部使用需確認值域包含。 | 0.000000 | ✓ |
| HOLD92 | √x 的 1/2-Hölder 樣本成立；L=10 的 Lipschitz 樣本反例。 | 0.000000 | ✓ |
| SEL93 | 一個接受，選擇風險0、覆蓋率1/3；全棄權風險未定義。 | 0.000000 | ✓ |
| ONLINE94 | 突變序列逐步先預測後更新；望遠鏡恆等式殘差與歷史滾動分位數。 | 0.000000 | ✓ |
| THRESH95 | 經驗拒答成本 0.25 下，閾值 0.9 選擇 1/3。 | 0.000000 | ✓ |
| PATH96 | 線性 SCM 直接效果 1 + 間接效果 6 = 總效果 7。 | 0.000000 | ✓ |
| MEAS97 | 配置與負載相同，但截距不同，標量及嚴格恆等性失敗。 | 0.000000 | ✓ |
| MIX98 | 類別固定且權重已知時，平均總效果為 2.75。 | 0.000000 | ✓ |
| ERASE99 | 證書重驗後提取原始值；此例沒有零開銷保證。 | 0.000000 | ✓ |
| SPEC100 | 可執行規格接受有效值並拒絕偽造證書。 | 0.000000 | ✓ |
| PARAM101 | 同值 1.5 對參數 2 有效、對參數 1 無效。 | 0.000000 | ✓ |
| SMOOTH102 | f(x)=x²/2 且 L=1 時下降引理在 x=1,y=0 取等。 | 0.000000 | ✓ |

## 9h. 名詞 103–119（第十輪：張量網路／權重融合／神經 SDE 與流／熵相變）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| TENSOR103 | 2×3×4×2 兩路徑 inf-差 0.000000000 | 0.000000 | ✓ |
| SPARSE104 | ISTA 在 Q 置換下逐步等變，字典正交代換等變：25 步 ISTA 的 z₂−Qᵀz₁ 最大偏差 = 0.000000000，目標差 = 0.000000000 | 0.000000 | ✓ |
| CP105 | 秩-1 小行列式 0 vs δ 張量 1：CP 秩判準：秩-1 張量最大 2×2 小行列式 = 0.000000000；δ 張量 = 1.000（秩≥2）且兩項重建殘差 = 0.000000000（秩=2） | 1.000000 | ✓ |
| PATH106 | DP 最優 58.0 vs 左到右 78.0，根切分 2 | 20.000000 | ✓ |
| FISHER107 | Fisher 合併 = (0.500,1.000)，梯度殘差 0.000000000；等資訊時與算術平均差 0.000000000 | 0.000000 | ✓ |
| SDE108 | SDE 生成元：數值 vs 解析最大差 0.000792（h=1e-2..1e-4），收斂階 ≈ 1.000（理論 1） | 0.004208 | ✓ |
| PLASTIC109 | Oja 收斂到主特徵向量：&#124;w₁/w₂−φ&#124; = 0.128→0.075→0.044（φ=1.618），‖w‖ = 1.0013，60000 樣本 η=0.01；歸一化範數偏差 0.000000000 | 0.036134 | ✓ |
| ATTN110 | 注意力熵界：τ 掃描 [0.0000,1.3863] ⊂ [0, ln4=1.3863]，τ→∞ 得 1.386294，τ→0 得 0.000000000 | 0.000000 | ✓ |
| CALIB111 | 完美校準 ECE 0.000000000；過度自信 0.108→0.358 | 0.250000 | ✓ |
| SUBMERGE112 | 加權合併收縮恆等式殘差 = 0.000000000（k=4，α=(0.1,0.2,0.3,0.4)） | 0.000000 | ✓ |
| META113 | 元梯度鏈式法則（Aᵀ vs 有限差分）誤差 0.000000001；共軛嵌入生成誤差 0.000000000（2 維嵌入 3 維權重） | 0.000001 | ✓ |
| FNO114 | FNO 結構四合一：Parseval 0.000000001、摺積差 0.000000001、等變差 0.000000001、截斷 m=4 誤差 0.000000000、含 W 與 ReLU 的多通道層等變差 0.000000000 | 0.000000 | ✓ |
| TIED115 | 共享梯度相對誤差 0.000000000；參數節省率 0.802 | 0.801980 | ✓ |
| CFM116 | 直線 CFM：5 個 t 的損失最大 0.000000000，積分終點誤差 0.000000000（⇒ 損失 0 ⇒ 傳輸正確） | 0.000000 | ✓ |
| SOUP117 | 三角違反 0.000000000；群平均固定點殘差 0.000000000 | 0.000000 | ✓ |
| FLOW118 | RK4 終點誤差 0.000000051；det e^{Jt}−1 = 0.000000000 | 0.000000 | ✓ |
| ENTROPY119 | 均勻譜熵 = ln5、幾何譜熵 1.3862；有效支撐 N_eff(0)=4.0 → N_eff(12)=1.000 | 0.223214 | ✓ |

## 9i. 名詞 120–137（第十一輪：離散相變、湧現、治理與魯棒性）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| R120 微梯度累積 | SNR 相變：k* = σ²/‖g‖² = 4.00；SNR(1,4,16) = 0.50,1.00,2.00（穿越 1） | 1.000000 | ✓ |
| R121 對稱表徵 | 表徵幾何化：損失 2.0247 → 0.000000011，鏡像模態 0.000046，M≈diag(1,−1) 偏差 0.000010/0.000010，交叉 0.000018 | 0.000000 | ✓ |
| R122 隱式狀態機 | 追蹤集中：真實狀態後驗 0.724 → 0.784 (t=8) → 0.806，平均熵 0.527 → 0.344 nats | 0.003911 | ✓ |
| R123 少樣本歸納 | 版本空間：64 → 32 → 16 → 8（精確減半；剩餘 8 個皆為 100101 之超集） | 1.000000 | ✓ |
| R124 會話恢復 | 會話恢復：41 個斷點 × 100 條流，恢復狀態與無故障運行一致 4100/4100 | 1.000000 | ✓ |
| R125 可信治理 | 治理稽核：480 條軌跡（k=0/1/3/5），硬違規計數全對（錯 0） | 1.000000 | ✓ |
| R126 軌道重入 | 軌道重入：48→32→0→0；首次重複 t=3，μ=2、λ=1；回溯 0←32←48 | 1.000000 | ✓ |
| R127 零樣本圖算法 | 零樣本圖演算法：60 張圖（4 族）× 3 任務全對 60/60，最大收斂輪數 10 ≤ n+1；ER 總邊數 247 | 0.909091 | ✓ |
| R128 死鎖相變 | 死鎖相變（n=4 精確）：m=2→0.091、m=3→0.309、m=4→0.624、m=6→0.974、m=8→1.000（單調；對向弧為不同邊，2 邊即可成 2-環） | 0.024026 | ✓ |
| R129 對抗偏轉 | 逃逸階梯：δ=0.5→T=9、0.25→13、0.125→16、0.0625→20、0.03125→23（單調、整數跳變） | 14.000000 | ✓ |
| R130 多臨界點 | 多重臨界點：F′ 零點 5 個（首尾 -1.118,1.118）、F″ 零點 4 個（-0.939,0.939） | 1.000000 | ✓ |
| R131 安全自覺 | 自覺邊界：400 點真誤差 ≤ 自我一致界（違反 0），平均 界/真誤差 = 1.038，相關 0.999 | 0.098791 | ✓ |
| R132 護欄智能體 | 護欄代價：受限路徑 9 步（危險 0、價值 7）；直線 5 步但危險 3 次、沿線價值 9 | 3.000000 | ✓ |
| R133 符號神經翻譯 | 翻譯深度不變：m=1..8、共 2400 次查詢全同（失配 0） | 1.000000 | ✓ |
| R134 證明搜尋頓悟 | 頓悟引理：n=20 證明義務展開 352715 → 110（減少 3206.5×）；祖先節點 110，全圖可達 210/210 | 3205.5 | ✓ |
| R135 少樣本元訓練 | 少樣本（3 步）：元初始化平均損失 0.0063 vs 冷啟動 1.0683（比 168.5×） | 0.043660 | ✓ |
| R136 契約驗證器 | 契約檢查：單獨 0/0、組合 0、錯誤契約 2000 個反例 | 1900 | ✓ |
| R137 對抗魯棒性 | 魯棒躍遷：ε=0.6 下 標準 0.550 → 對抗訓練 0.975（乾淨 1.000，w=4.86, b=1.89） | 0.075000 | ✓ |

## 10. 全部定理憑證（220 條）

| 領域 | 定理／性質 | 裕度 | 狀態 |
|---|---|---|---|
| K3 | K3.1 ¬¬x = x | 1.000000 | ✓ |
| K3 | K3.2 De Morgan (9 組合) | 9.000000 | ✓ |
| K3 | K3.3 分配律 (27 組合) | 1.000000 | ✓ |
| K3 | K3.4 U∨¬U=U, T∨¬T=T, F∨¬F=T | 1.000000 | ✓ |
| K3 | K3.5 單調性 | 1.000000 | ✓ |
| K3 | K3.6 摺疊可分治 | 1.000000 | ✓ |
| K3 | K3.7 {T,F} ≅ Bool | 1.000000 | ✓ |
| K3 | K3.8 (x↔y)=T ⟺ x=y∈{T,F}（2/9）；(U↔U)=U ≠ T ⇒ 等價不可用來判定含未知之相等 | 2.000000 | ✓ |
| K3 | K3.9 {U,T,F} 對 ∧/∨/¬ 封閉；委派 B₄ 後與 @rt.Trit 的差異為 7/64（且僅出現在含 B 的組合）—— 差異可量測、已定位 | 7.000000 | ✓ |
| K3 | K3.10 K₃↔@rt.Trit 於閉合域上 27 個組合全等 | 27.000000 | ✓ |
| MAT | L1 x⊙y ≤ z ⟺ y ≤ (x→z)（343 組全枚舉） | 343.000000 | ✓ |
| MAT | L2 ⊙ 為交換么半群（單位元 1） | 1.000000 | ✓ |
| MAT | L3 x→y 為 {z &#124; x⊙z ≤ y} 之最大值（49 對） | 49.000000 | ✓ |
| MAT | L4 ¬¬x = x | 1.000000 | ✓ |
| MAT | L5 min_x (x ∨ ¬x) = 0.500 = ½（Ł₃ 中 ½∨½ = ½ ≠ 1） | 0.500000 | ✓ |
| MAT | L6 三值上 K₃ ½∧½=½，Ł₃ ½⊙½=0.000、½↔½=1.000（1−(x↔y)=&#124;x−y&#124; 度量恆等） | 0.500000 | ✓ |
| MAT | L7 3 值 Łukasiewicz 邏輯對 ⊙/→ 封閉（9 組；levels=2 ⇒ 3 值即經典 Ł₃） | 9.000000 | ✓ |
| MAT | L7 5 值 Łukasiewicz 邏輯對 ⊙/→ 封閉（25 組；levels=2 ⇒ 3 值即經典 Ł₃） | 25.000000 | ✓ |
| MAT | Ł₃↔@rt.trit_luka 49 組一致 | 49.000000 | ✓ |
| B4 | B4.1a (B₄,∧,∨) 分配格 64 組 | 64.000000 | ✓ |
| B4 | B4.1b (B₄,⊕,⊗) 分配格 | 1.000000 | ✓ |
| B4 | B4.2 De Morgan/反序/對合 | 1.000000 | ✓ |
| B4 | B4.3 交錯性 (∧ 對 ≤_k, ⊕ 對 ≤_t) | 1.000000 | ✓ |
| B4 | B4.4 K₃ 為 B₄ 真值序子格 | 1.000000 | ✓ |
| B4 | B4.5 ⊕ 累積 ≤2 步收斂 | 2.000000 | ✓ |
| B4 | B4.6 ≤_k 最長嚴格鏈 = 3 (≤ 4) | 3.000000 | ✓ |
| B4 | B4.7 τ 保 ¬（嚴格）；∧/∨ 僅在「矛盾消去」(4/32) 處失真 —— 此即保守抽象的資訊損失量 | 4.000000 | ✓ |
| HYB | H1 φ_{t+s} = φ_t ∘ φ_s, err=0.000000000 | 0.000000 | ✓ |
| HYB | H2 大步=小步合成, err=0.000000000 | 0.000000 | ✓ |
| HYB | H3 切換次數 28 ≤ ⌈T/d_min⌉+1 = 41 | 0.317073 | ✓ |
| HYB | H4 mode_of 為單調階梯（每步最多跳一階） | 1.000000 | ✓ |
| HYB | H6 有界(max=0.844) vs 逃逸(final=1.1615427512434998e+39) | 1.1615427512434998e+39 | ✓ |
| HYB | H8 逐點 step(1.0)=0.500 > step(2.5)=0.000（非單調）；區間包絡 post#([1,1.5])⊆post#([1,3])（單調）⇒ 抽象健全但抹平了切換資訊 | 0.500000 | ✓ |
| HYB | H9 horizon=64 x_T=9.6124 < x_{4T}=20.9434（可達性隨視域改變） | 11.331024 | ✓ |
| HYB | H10 λ(doubling)=0.6931 ≈ ln2=0.6931; λ(contraction)=-0.6931 ≈ ln0.5 | 1.386294 | ✓ |
| HYB | H5 Nagumo 切錐: 上界 ✓、下界 ✓ ⇒ [0.00,10.00] 正不變 | 10.000000 | ✓ |
| ENT | E1 H(X&#124;Y)=0.904522 ≥ 0 | 0.904522 | ✓ |
| ENT | E2 H(X,Y)=H(Y)+H(X&#124;Y) 殘差=0.000000000 | 0.000000 | ✓ |
| ENT | E4 gap=0.000000000 | 0.000000 | ✓ |
| ENT | E3 I(X;Y)=1.205794 ≥ 0 ⇒ H(X&#124;Y) ≤ H(X) | 1.205794 | ✓ |
| ENT | E8 I(X;Z)=0.031446 ≤ I(X;Y)=0.387873 | 0.356427 | ✓ |
| ENT | E5 h(X,Y)=h(Y)+h(X&#124;Y) 殘差=0.000000000 | 0.000000 | ✓ |
| ENT | E6 h(X)=2.762466 ≥ h(X&#124;Y)=2.192385（Fischer） | 0.570081 | ✓ |
| ENT | E1' h(σ²=0.01)=-0.8836 < 0 < h(σ²=4)=2.1121（臨界 σ²=1/2πe≈0.058550） | 0.883647 | ✓ |
| ENT | E7 h(AX)-h(X)=0.357674 vs ln&#124;det A&#124;=0.357674 err=0.000000000 | 0.000000 | ✓ |
| ENT | E9 min(單調)=0.000000000 min(次模)=0.000000000 Ingleton=-0.168136 ZY=1.247223 | 0.000000 | ✓ |
| ENT | E11 熵域凸性：d(λ)=λd₁+(1−λ)d₂ 誤差=0.000000000；d₁=-0.1681 < 0 ⇒ 違反區為開放錐 | 0.000000 | ✓ |
| ENT | E12 XOR 分布: I(A;B)=0.000000、I(A;B;C)=-1.000000（負互動 ⇒ 協同資訊，互資訊不可天真推廣） | 1.000000 | ✓ |
| ENT | E13 L1 三角不等式: d(a,c)=3.628071 ≤ d(a,b)+d(b,c)=5.911186 | 2.283115 | ✓ |
| ENT | E14 from_bits ≡ from_atoms，L1 差=0.000000000 | 0.000000 | ✓ |
| HALT | D1 S(3)=14, Σ(3)=6 (文獻 14 / 6) | 1.000000 | ✓ |
| HALT | D1 S(4)=107, Σ(4)=13 (文獻 107 / 13) | 1.000000 | ✓ |
| HALT | D2 n≤4 時『BB(n)+1 步』判準有效 ⇒ 若能算出 BB 即可解停機問題 | 4.000000 | ✓ |
| HALT | D3 ∀B≤24: decide_B(計時器 B+1) = U，而真值為 T（判定器必錯） | 24.000000 | ✓ |
| HALT | S(1)<S(2)<S(3)<S(4)（Rado/Brady） | 1.000000 | ✓ |
| HALT | D5 Ω 下界 L_N 單調非減且 ≤1；L_2 = 0.143661（Kraft） | 0.856339 | ✓ |
| HALT | D6 Rice: rice_cut: downgraded to sound over-approximation（非平凡語義性質 ⇒ 僅能過近似） | 1.000000 | ✓ |
| REACH | R1 Kleene lfp 收斂，最多 4 步（≤ &#124;S&#124;） | 4.000000 | ✓ |
| REACH | R2 (a) ∃ 伴隨 25/25 成立；(b) 全稱伴隨成立；誤用 pre_∃ 會產生 3/25 個反例 | 3.000000 | ✓ |
| REACH | R3 區間抽象健全（600 組隨機區間 × 8 點, 最大逃逸=0.000000000） | 1.000000 | ✓ |
| REACH | R4 dt=0.100 時寬度 0.0250 的危險窗被 64 個取樣點完全略過（漏報） | 0.025000 | ✓ |
| REACH | R4 dt=0.017 時寬度 0.0043 的危險窗被 64 個取樣點完全略過（漏報） | 0.004250 | ✓ |
| REACH | R5 計數器機器 c1 = 2·c0 全數正確（k=0..12，最後步數 50 = 4k+2）⇒ 混成系統可精確模擬 2 計數器機器 | 13.000000 | ✓ |
| REACH | R5 週期見證: 週期長度=2 ⇒ 判定 F（不停機），此即計數器機器等價於混成系統的不可判定核心 | 2.000000 | ✓ |
| REACH | R6 單調守衛 ⇒ 有限商系統可判定（不動點 2 步），200 步模擬皆落在可達格集合 | 2.000000 | ✓ |
| REACH | R7 CEGAR 終止並給出健全結論：收斂 0.5x=安全(1 次,1 切分) 發散 1.2x=不安全(13 次,8192 切分) 切換 ±0.5=安全(1 次,1 切分)  | 15.000000 | ✓ |
| OPT | I1 違反量凸性（500 組凸組合, 最大超出=0.000000000） | 1.000000 | ✓ |
| OPT | I2 可行域收斂(1 步, 殘量=0.000000000)；不可行域停止(2 步, 殘量=3.0000) | 0.000001 | ✓ |
| OPT | I3 空集憑證 y=1.000,1.000（yᵀA 範數=0.000000000、yᵀb=-3.000）；可行集無憑證 | 3.000000 | ✓ |
| OPT | I4 KKT 殘差=0.000000000（primal=✓, dual=✓, comp=✓）⇒ (0.5,0.5) 全域最優 | 0.000001 | ✓ |
| OPT | P3 自反 + 傳遞（6³ = 216 組） | 1.000000 | ✓ |
| OPT | P1 加權和抓到 3 個支撐點，漏掉 1 個非支撐 Pareto 點（非凸前緣） | 1.000000 | ✓ |
| OPT | P2 前緣分裂為兩個叢集（y<1.5: 3 點；y>1.5: 3 點）⇒ Pareto 集不連通且非凸 | 6.000000 | ✓ |
| OPT | P4 可行集擴大後前緣點數 3 → 5（舊前緣全被新前緣弱支配） | 2.000000 | ✓ |
| OPT | C1/C2 核大小 64/64，迭代 1 步穩定，且為極大（加入任一格皆被剔除） | 1.000000 | ✓ |
| OPT | C3 核內皆可留、核外皆不可留 ⇒ 安全控制器存在 ⟺ 初始狀態 ∈ 核 | 1.000000 | ✓ |
| OPT | C4 水位 400 步保持在 [0.0,10.0]，離散安全格 20/20 全在核內 | 10.000000 | ✓ |
| OPT | C5 x=1.90, h=0.098, u_nom=1.00 → u_safe=0.1026，ḣ+αh=0.000000 ≥ 0 | 0.000000 | ✓ |
| OPT | P5 前緣 41 點皆互不支配（目標: mass / stiffness） | 41.000000 | ✓ |
| HALT | D1+ S(5)=47176870, Σ(5)=4098 (文獻 47176870 / 4098) | 1.000000 | ✓ |
| KL | KL 三性質：非負 min=0.000000、對稱性破壞 1.319335、三角不等式反例 8/64 | 1.319335 | ✓ |
| CMI | CMI 恆等式：鏈式殘差=0.000000000、熵差殘差=0.000000000、min I=0.000315；條件化使互資訊變大 51 例、變小 9 例 ⇒ 與 I(X;Y) 無固定序 | 0.000000 | ✓ |
| MIX | I1 XOR ⇒ I=-1.000000（極小）；I2 獨立 ⇒ I=0.000000000；I3 排列對稱殘差=0.000000000；I4 收支/橋接殘差=0.000000000；貪心去冗餘首二選掩碼=5 | 1.000000 | ✓ |
| CLF | CL1 Sontag 恆等式殘差=0.000000000（max V̇=-0.343581366）；CL2 Hurwitz=P≻0 虛軸 ±j=無解/非正定 不穩定=無解/非正定 （Lyapunov 定理：Hurwitz ⟺ AᵀP+PA=−I 有正定解；虛軸/不穩定則無正定解）；CL3 取樣實現見 `theorem_clf_sampled` | 0.000000 | ✓ |
| CLF+ | CL3 取樣保持：臨界週期 h*=0.2048（h ≤ 0.1024 時 V 單調下降；h ≥ h* 出現上升）⇒ 連續 CLF 保證不能無條件離散實現 | 0.204800 | ✓ |
| VLF | VL1 min(e^{Wt})=0.096733093 ≥ 0；VL2 比較界最大違反=-0.000136750（100 條軌跡）；VL3 加權和單調衰減=是；W 最大實部特徵值=-0.372508 | 0.372508 | ✓ |
| MLF | ML1 模式內衰減 ✓✓；ML2 min-switching 2000 步最大單步增量=-0.001690930、切換 626 次、V 由 1219763.7 降至 517265.04420894856；ML3 凸包 λA₁+(1−λ)A₂ 於 λ*=0.001 起最大實部特徵值達 49.900 ≥ 0 ⇒ 依 Liberzon 必要條件**不存在**共同二次 Lyapunov；而 400 個隨機 P 只命中 0 次、逐模式 Lyapunov 方程皆有解 ⇒ MLF 嚴格強於 CQLF | 0.000004 | ✓ |
| ZOCBF | CB1 QP 精確性（2000 組）：min ψ=0.000000000、不干預 1053 例（u_safe=u_nom）、修正 947 例且皆推到 ψ=0（最大偏差 0.000000000）；CB2 邊界層平均修正量 α=0.5:修正=0.570 α=1.0:修正=0.563 α=2.0:修正=0.552 α=4.0:修正=0.528 α=8.0:修正=0.481 ⇒ 隨 α 單調遞減=是 | 0.000000 | ✓ |
| ECBF | CB3 ECBF 閉環解析解 h(t)=h0(1+ωt)e^{−ωt}：ω=2.00、h0=1.000、t=1 時數值 h=0.338311 vs 解析 0.338338、5 個時刻最大偏差=0.000079100、min h=0.338359 ≥ 0（指數不變性） | 0.000921 | ✓ |
| HOCBF | CB4 線性 HOCBF ≡ ECBF(k₁+k₂,k₁k₂)：500 組逐點最大差=0.000000003；CB5 k₃=0:minh=0.002672,h(T)=0.00266696,ū=-0.245 k₃=5:minh=0.005032,h(T)=0.00502320,ū=-0.241 k₃=50:minh=0.018509,h(T)=0.01848112,ū=-0.222 ⇒ min h ≥ 0 恆成立且 h(T) 隨 k₃ 單調增大（貼邊程度可調） | 0.000000 | ✓ |
| HINF | H1 掃頻 ‖G‖∞=2.000000 vs 解析 &#124;cb&#124;/a=2.000000（峰值在 ω=0.0000）；H1' 時域能量比最大偏差=1.809%；H2/H3 BRL 最小可行 γ=2.0000 ⇒ 次優可行域 [‖G‖∞,∞) | 0.000000 | ✓ |
| LOOP | LT1/LT2 迴圈變換：6 矩陣 × 5 個 γ，‖γM‖_F/‖M‖_F − γ 的最大偏差=0.000000000；穩定性判定於所有 γ 下一致=是 ⇒ γ 只是「增益座標」，不改變系統結構 | 0.000000 | ✓ |
| SG | SG1–SG3 L₂ 小增益（8 次隨機 d，Δ=飽和+增益）：(0.30,0.50):實測=0.151,界=0.353,殘差=0.000000✓ (0.50,0.50):實測=0.268,界=0.667,殘差=0.000000✓ (0.80,0.40):實測=0.451,界=1.176,殘差=0.000000✓ (0.90,1.20):實測=inf,殘差=0.000000✗ (1.05,0.98):實測=inf,殘差=0.000000✗ ⇒ γ₁γ₂<1 時實測增益 ≤ γ₁/(1−γ₁γ₂)（壓縮映射），γ₁γ₂>1 時界失效 | 1.000000 | ✓ |
| LTLCTL | T1 LTL↔CTL(全稱) 在 4 公式 × 3 起始狀態上一致 21/21；T2 於「0→{{1,2}}, 1→1, 2→{{2,1}}」結構：AG EF p 從狀態 0 成立，但 G F p 在軌跡 0,2,2,2,… 上 不成立 ⇒ AG EF p 不是 LTL 可表達（CTL 嚴格更強）；另 E X p 於狀態 0 成立、A X p 不成立 ⇒ 分支量化的本質差異 | 1.000000 | ✓ |
| STL | T3 STL 布林一致性 6/6（ρ=0.050,0.200,0.050,…）；T4 組合律：∧ 的最大殘差=0.000000000、¬ 的殘差=0.000000000 ⇒ ρ 是 true-Boolean 的可微嵌入 | 0.000000 | ✓ |
| STL* | T5 STL 靈敏度：100 組隨機訊號上 &#124;ε*−ρ&#124; 最大=0.000000000；合取公式 ε*=0.200000、ρ=0.200000 ⇒ 平移不變性 ⇒ ε* 即「安全裕度」 | 0.000001 | ✓ |
| ZONO | Z1 精確線性像殘差=0.000000000；Z2 包含性違反=0；Z3 盒近似最大體積比=36.1840 | 1.000000 | ✓ |
| HJ | HJ1 半 Lagrangian 上風的 L¹ 收斂階 p=0.709（64→128→256 格；細網格可達集長度 0.31250、解析 0.32974、未誤觸不安全集=是（d1=0.380625 d2=0.219590）；HJ2 非擴張：兩剖面差 2.0000 → 0.4245（增量 0.000000000 ≤ 0） | 0.709075 | ✓ |
| SUP | SF1/SF2 支援函數的 Minkowski 加法性：最大殘差=0.000000000（200 組 × 8 方向，全部為等式）；SF3 盒近似的平均方向間隙=0.131756、最小 0.000000 ≥ 0 ⇒ 盒只在座標方向緊 | 1.000000 | ✓ |
| FWBW | FW1 收縮流管半徑 r₀=0.10000 → r₂₀=0.02476（收緊=是）；BW1 前向模擬與後向 cpre 判定一致 40/40（後向最長迭代 4 ≤ &#124;S&#124;=6） | 1.000000 | ✓ |
| CTRL | CT1/CT2 Kalman 秩判準與 PBH 測試一致 3/3：雙積分器=rank2/PBH✓/可達維度2/散佈√=1.350 無控制通道=rank2/PBH✓/可達維度2/散佈√=22.128 不可控（B 落在 A 的不變子空間）=rank1/PBH✗/可達維度1/散佈√=4.351 （Kalman 秩 = 可達子空間維度：可控者張滿 n 維，不可控者只剩 rank C 維） | 3.000000 | ✓ |
| INV | IN1 P₁(&#124;x&#124;≤1) 對 ẋ=0.5x 為偽不變量（反例索引 17）、P₂(x≥0) 為真不變量；IN2 k-歸納最小成功 k 分佈（k=1..4, 未成功記 0）=[15, 3, 2, 0, 0] ⇒ 需 k>1 的案例 2/20（1-歸納不足） | 2.000000 | ✓ |
| FINV | FI1 Nagumo 判準與 400 步軌跡模擬一致 1/2：菱形 &#124;x&#124;₁≤1：Nagumo=真、12 條軌跡全留=是；偏心盒 [1,2]²：Nagumo=假(約束3)、12 條軌跡全留=否(0/12)；⇒ 收縮系統的不含原點集合必被逃逸（條件與模擬同向） | 0.000000 | ✓ |
| CINV | CI1 W 不動點疊代：全空間收斂用 1 步、去右列用 1 步（≤ &#124;S&#124;=25）；CI2 控制不變集 &#124;K&#124;=20 嚴格大於無控制不變集 &#124;I&#124;=6（差 14 個狀態 = 控制買回的安全）；CI3 K(S₁) ⊆ K(S₂) 對嵌套安全集成立=是 | 14.000000 | ✓ |
| LIP | LP1 全域常數 L*=1.249911、實測上確界 1.219326（緊度 0.9755，6 項檢查通過 6/6）；LP2 旋轉場 L=1 但單側常數 L₋=0.000000000、實測比值 1.000000；LP3 f=−x³ 單側常數 L₋=-0.000100（[−2,2] 上斜率達 12.0 ⇒ 非全域 Lipschitz）；LP4 L(f∘g)=0.300000、Banach 第 10 步誤差 0.001953125 ≤ 界 0.001953125 | 0.030585 | ✓ |
| COV | RC1 邊際覆蓋=0.9025（α=0.1、q̂=0.8910）；α 掃 40 點（步長 0.00025 = 0.1×樓梯）與 rank 公式差 0 次、只得 5 個相異 q̂、樓梯寬度 1/(n+1)=0.002494；RC2 單一 q̂ 的分層覆蓋：0.700~1.000、落差 0.300（最差層遠低於 1−α=0.9）；RC3 分層 q̂ 後：0.910~0.920、落差 0.010、整體覆蓋 0.9125、平均寬度 1.782→1.435；RC4 τ 掃描接受率 1.000→0.590（單調=是）、風險 0.098→0.000、Hoeffding UCB 保守 5/5 | 0.042500 | ✓ |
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
| TY46 | TY1 精煉型別：子型別 P<:Q 7/7 單調傳遞、越界反例 4/4 攔截、正區間保護 Iv::div=[0.25,1.0]、R7 推進=19 | 19.000000 | ✓ |
| TY47 | TY2 Π-Type：Box↔Array[Iv] 雙向同構誤差=0.000000000、矩陣結合律誤差=0.000000000、錯維攔截=2/2 | 1.000000 | ✓ |
| TY48 | TY3 Σ-Type：π₁(pack(x,p))=x 誤差=0、Σ 消費端重驗見證、失敗 Cert 打包被拒絕 | 0.425000 | ✓ |
| ARCH1 | ARCH1 單步區間↔Zonotope 差=0.000000000；16 步純區間寬=13.4858（包裹爆炸）vs Zonotope 寬=0.0527；zono_cegar_reach 消除偽反例 | 256.000000 | ✓ |
| ARCH2 | ARCH2 Park 對偶 gfp(F)=¬lfp(F^∂) 成立、AG p=¬EF¬p 遮罩=0（與位元版 ctl_sat 全等，步數=7/7） | 1.000000 | ✓ |
| ARCH3 | ARCH3 形式李導數誤差=0.000000000、三次非線性 SOS 李雅普諾夫=✓、Psatz 圓盤 CBF=✓、HOCBF Metzler 比較界=0.7396、鏈模擬 min_h=0.9248 | 1.664366 | ✓ |
| ARCH4 | ARCH4 (I−B)⁻¹ 誤差=0.000000000；SCM 隱混淆 OLS 偏誤=0.4054 vs 2SLS 誤差=0.0362（恢復 do 效應 1.5）；DSEM Stein 殘差=0.000000004、互資訊率=0.5372 nats | 0.369166 | ✓ |
| ARCH5 | ARCH5 變異相變：V=0.25 時 Hoeffding(0.0480)<Bernstein(0.0660)；p=0.02 時 Bernstein 領先=0.0181（mean=0.0225, UCB=0.0567）；DKW 同時包絡覆蓋率=0.9550 | 0.018123 | ✓ |
| HEY52 | HEY1 伴隨律=125/125、偽補最大性=25/25；HEY2 分岔 Kripke 排中律有效率=0.40、Peirce=0.88（反例成立），Glivenko ¬¬有效率=1.00/1.00、三否定律誤差=0.000000000 | 0.600000 | ✓ |
| MV53 | MV1 Chang 公理誤差=0.000000000、誘導格誤差=0.000000000；MV2 冪等僅限布林元=是(0.5⊙0.5=0)；MV3 距離三角不等式=✓、Mundici 函子誤差=0.000000000 | 0.500000 | ✓ |
| PARA54 | PARA1 爆炸原理 ECQ 反例=2/16、無守衛 DS 反例=2/16；PARA2 一致守衛 ∘p 恢復 DS 反例=0/16；PARA3 知識庫矛盾隔離 kb=[B,B,T,T]、@rt.trit_gate 攔截 B=✓ | 4.000000 | ✓ |
| ETS55 | ETS1 σ*=0.3551、V:1.476→0.00004、max ΔV=-0.000001；ETS2 MIET=6 步、節省通訊=91.5%；ETS3 超臨界反例 max ΔV=10.0771>0 | 0.915000 | ✓ |
| SMC56 | SMC1 斜投影 ‖P_s²−P_s‖=0.000000000、‖cᵀP_s‖+‖P_sb‖=0.000000000；SMC2 到達時間=0.798≤&#124;s₀&#124;/η=0.800；SMC3 硬切換抖振=1099 次 vs 邊界層抖振=0 次（&#124;s_T&#124;=0.00000≤φ=0.04, &#124;s_hard&#124;=0.00100） | 1099 | ✓ |
| MDP57 | MDP1 Bellman 壓縮比=0.7924≤γ=0.85；MDP2 策略迭代 2 步收斂（單調=是）vs 值迭代 165 步、‖V_PI−V_VI‖_∞=0.000000002、Banach 殘餘界=0.000000000 | 0.057577 | ✓ |
| CCE58 | CCE1 雙路徑差=0.000000000、鏈式誤差=0.000000000；CCE2 Gibbs H(P,Q&#124;X)≥H(Y&#124;X) 60/60 成立（Q=P 超額=0.000000000）；CCE3 溫度校準 T*=3.0 損失 1.8513→1.2955 | 0.555877 | ✓ |
| CME59 | CME1 H_∞(Y&#124;X)≤H(Y&#124;X) 與 H_∞(Y&#124;X)≤H_∞(Y) 80/80 成立、Bayes 對偶誤差=0.000000000；CME2 針尖洩露反例：Shannon H(Y&#124;X)=2.0000 bits 看似安全，但 H_∞(Y&#124;X)=0.9125 bits < 1（落差=1.0875） | 1.087463 | ✓ |
| SER60 | SER1 熵率 ℋ(𝒳)=1.2830 ≤ H(π)=1.5486、平穩殘差=0.000000000；SER2 塊熵誤差 T=2/10/60：0.4084→0.0933→0.0156；SER3 AEP 軌跡誤差=0.0221 | 0.265628 | ✓ |
| PCP61 | PCP1 正例匹配長度=2；PCP2 長度不變量 O(k) 反證=✓、前綴樹窮盡反證=✓、一元判定=✓；PCP3 有界深度 B=1..8 計時器反證=8/8 | 8.000000 | ✓ |
| LRA62 | LRA1 Fourier–Motzkin 可行內點=✓、不可行 Farkas 對偶=✓（零未知區）；LRA2 非線性圓盤=ProvenTrue、正定二次=RefutedFalse、退化相切點 x₁²+x₂²≤0=UnknownExhausted(δ-邊界) | 1.000000 | ✓ |
| LYB63 | LYB1 局部 ROA(c=0.64) 衰減=✓（裕度=0.0312）、外圍逃逸反例 V̇(1.5,0)=+5.625>0；LYB2 Df(0)=0 線性化失敗=✓；LYB3 次數分離：二次 V₂ 在 (2,1) 處 V̇₂=+14.0>0 失敗，四次 V₄=x₁⁴+x₂⁴ SOS 全域證明=✓ | 14.000000 | ✓ |
| EWP64 | EWP1 強帕累托 &#124;𝒫&#124;=3 ⊊ 弱帕累托 &#124;𝒫_w&#124;=5（分離 2 個平台退化點）；EWP2 非凸凹陷點 (0.7,0.7) 線性純量化僅得 2/3 點，擴增 Chebyshev 恢復 3/3 點；EWP3 KKT 認證=✓ | 2.000000 | ✓ |
| CCF65 | CCF1 單調嵌套 𝒳_DR(0.05)⊂𝒳_G(0.05)⊂𝒳_G(0.10)=✓；CCF2 α≤0.5 凸性=✓、α>0.5 中點非凸反例 margin=-1.00<0；CCF3 偏態同矩分佈下高斯覆蓋=0.90<0.95 vs Cantelli DRCC 覆蓋=1.00≥0.95 | 0.100000 | ✓ |
| REC66 | REC1 無終端不變集反例：&#124;𝒳_0&#124;=20→&#124;𝒳_1&#124;=15→&#124;𝒳_5&#124;=15（產生 5 個有限步死鎖狀態）；REC2 終端控制不變集 &#124;𝒳_f&#124;=10→&#124;𝒳_5&#124;=&#124;K*&#124;=15 滿足 𝒳_k⊆𝒳_{k+1} 全視域遞迴可行=✓ | 5.000000 | ✓ |
| FMI67 | FMI1 獨立乘積 5 種 I_f=0（誤差=0.000000000）、FKL==@rt.mutual_info 差=0.000000000；FMI2 泛化 DPI 通過=250/250；FMI3 Pinsker–Le Cam 夾擠鏈=✓、IB=0.4716、直方圖 MI=2.00 | 2.000000 | ✓ |
| DMI68 | DMI1 Massey–Kramer 守恆殘差=0.000000000、@rt.cond_mutual_info 差=0.000000000；DMI2 純前饋 (I_fwd=1.0620, I_fb=0.0000) vs 純反饋 (I_fwd=0.0000, I_fb=0.5310) 100% 分辨因果流向 | 1.062009 | ✓ |
| MINE69 | MINE1 NWJ≤DV≤I 夾擠=50/50、T* 緊緻誤差=0.000000000；MINE2 平移不變性 Δ(DV−NWJ)=12.5262、MINE 收斂誤差=0.000000；MINE3 InfoNCE K=2/8/32：0.185→0.519→0.637 ≤ I=0.680 | 12.526191 | ✓ |
| ISS70 | ISS1 最優 Young 增益 γ*(ε*=1.0)=0.7235 < γ(0.25)=1.0938；ISS2 終極範數=0.2947 ≤ γ*‖u‖_∞=0.5788、CICS 終值=0.00058；ISS3 0-GAS⇏ISS 反例逃逸 x=2149.0>100 | 0.284083 | ✓ |
| CQLF71 | CQLF1 包含鏈 &#124;Ω_max&#124;=309 ⊂ &#124;Ω_P1&#124;=523 ⊂ &#124;Ω_hull&#124;=817（面積擴張比=1.562）；CQLF2 扇區最大 Dini 導數=-6.5846<0；CQLF3 軌跡 V_max：2.600→0.0544 | 0.562141 | ✓ |
| LAS72 | LAS1 退化點 L_fV(1.5,0)=0.000000000、有限步修剪存活樣本數=1/9（唯一原點）且能量單調衰減；LAS2 不可觀反例 &#124;M&#124;=9/9（收斂至極限圓周而非原點） | 8.000000 | ✓ |
| SFQP73 | SFQP1 與 @rt.cbf_qp_project 差=0.000000000；SFQP2 衝突區鬆弛 δ*=0.7700、KKT=✓；SFQP3 避障軌跡 min h_safe=0.0458≥0 vs 未過濾穿障反例 min h=-0.2008<0 | 0.246663 | ✓ |
| ACBF74 | ACBF1 李導數對消殘差=0.000000000；ACBF2 未知漂移 θ*=1.8 下名義 CBF 越界反例 min h=-1.1975<0 vs aCBF 全程安全 min h=0.2062>0（min h_a=0.2062） | 1.403630 | ✓ |
| DDCBF75 | DDCBF1 @rt.empirical_coverage=1.0000（50/50 通過真實 CBF）；DDCBF2 半徑收縮 N=5/25/100：0.153→0.067→0.054；DDCBF3 未扣減天真回歸違規反例=21/50 | 0.099081 | ✓ |
| RIC76 | RIC1 ARI 負定裕度=4.7781、LMI 換元殘差=0.000000000；RIC2 閉環 ‖T_zw‖_∞=0.1200<γ=1.50（BRL=✓）；RIC3 DARE 殘差=0.000000003、Biquad 高低頻增益=0.018/1.000 | 1.380048 | ✓ |
| SSV77 | SSV1 非結構化 σ_max=5.018>1（未能認證）vs D-縮放 μ=0.6162<1（與解析 μ 差=0.00000000）；SSV2 失穩憑證 &#124;det(I−MΔ*)&#124;=0.000000000；SSV3 兩個候選矩陣 μ：1.25→0.65 | 4.401779 | ✓ |
| NESG78 | NESG1 歐幾里得譜範數 ‖Γ‖₂=2.5160>1（傳統小增益失效）vs 非歐幾里得加權範數 ‖Γ‖_{w,∞}=0.6642<1（裕度=0.3358）；NESG2 歐幾里得範數發生暫態越界（1.43→2.58），而 V_{w,∞} 100% 單調收縮 | 1.851849 | ✓ |
| DL79 | DL1 混成 ATP 控制器 [α*]Inv=✓、無守衛反例攔截=✓、@rt.loop_inv_verify=✓；DL2 微分切割定理：直接 DI 失敗（L_f p(1,-2)=-2<0），切入輔助不變量 c(x)=x₂≥0（L_f c=x₁²∈ΣSOS）後 Psatz 證明=✓ | 1.000000 | ✓ |
| PCTL80 | PCTL1 協議成功機率 P*(s0)=0.8500（解析值 0.85，誤差=0.000000000）、有界 k=1/3/∞：0.600→0.810→0.850；PCTL2 零測度迴圈分離：CTL A[U]=F vs PCTL P_{=1}[U]=T(1.0000) | 0.250000 | ✓ |
| TLTL81 | TLTL1 複合規格魯棒度 ρ=0.1000>0、平移靈敏度誤差=0.000000000；TLTL2 Release 對偶與 (⊥ R q)=G q 誤差=0.000000000；TLTL3 光滑誤差 β=2/10/50：0.858→0.005→0.0000≤0.0832 | 0.100000 | ✓ |
| CEGAR82 | CEGAR1 粗分割（4 塊）因 {1,2} 合併產生虛假路徑 B0→B1→B2→B3(Unsafe)；CEGAR2 自動分裂 {1,2} 與 {3,4}（精化 2 輪至 6 塊）消除虛假反例並通過 @rt.bitset_avoid_check=✓ | 2.000000 | ✓ |
| PZ83 | PZ1 區間算術 [-1,1]-[-1,1]²=[-2.0,2.0]（寬 4.0）vs 多項式 Zonotope 偶次分裂包絡 [-2.0,1.0]（寬 3.0，削減上界 1.0 虛假膨脹）；PZ2 101 點包含率=100%、@rt.interval_div=✓ | 1.000000 | ✓ |
| FLOW84 | FLOW1 20 步阻尼旋轉流管半寬：無包裹 @rt.zono_flowpipe=0.1669 vs 樸素區間盒包裹爆炸=77.21（膨脹比=462.6×）；FLOW2 面法向支援函數 ρ_{ΦZ₀}(e₀)=ρ_{Z₀}(Φᵀe₀) 誤差=0.000000000 | 462.6081270503061 | ✓ |
| REACH85 | 可能前向映像含受擾動分支：{1,2}，兩步 {2,3}。 | 0.000000 | ✓ |
| MUST86 | ∃控制∀擾動的至多兩步必達集為 {0,1,3}；狀態2無法保證。 | 0.000000 | ✓ |
| POST87 | 二步映像等於一步映像的再映像。 | 0.000000 | ✓ |
| KIND88 | 不可達狀態造成一歸納失敗，二歸納成功。 | 0.000000 | ✓ |
| ALG89 | L_f x=x² 是 SOS；x³=x·x² 在 x≥0 上有代數憑證。 | 0.000000 | ✓ |
| DATA90 | 排序與長度不變量及反例。 | 0.000000 | ✓ |
| LIP91 | L(g∘f)≤L(g)L(f)=6；局部使用需確認值域包含。 | 0.000000 | ✓ |
| HOLD92 | √x 的 1/2-Hölder 樣本成立；L=10 的 Lipschitz 樣本反例。 | 0.000000 | ✓ |
| SEL93 | 一個接受，選擇風險0、覆蓋率1/3；全棄權風險未定義。 | 0.000000 | ✓ |
| ONLINE94 | 突變序列逐步先預測後更新；望遠鏡恆等式殘差與歷史滾動分位數。 | 0.000000 | ✓ |
| THRESH95 | 經驗拒答成本 0.25 下，閾值 0.9 選擇 1/3。 | 0.000000 | ✓ |
| PATH96 | 線性 SCM 直接效果 1 + 間接效果 6 = 總效果 7。 | 0.000000 | ✓ |
| MEAS97 | 配置與負載相同，但截距不同，標量及嚴格恆等性失敗。 | 0.000000 | ✓ |
| MIX98 | 類別固定且權重已知時，平均總效果為 2.75。 | 0.000000 | ✓ |
| ERASE99 | 證書重驗後提取原始值；此例沒有零開銷保證。 | 0.000000 | ✓ |
| SPEC100 | 可執行規格接受有效值並拒絕偽造證書。 | 0.000000 | ✓ |
| PARAM101 | 同值 1.5 對參數 2 有效、對參數 1 無效。 | 0.000000 | ✓ |
| SMOOTH102 | f(x)=x²/2 且 L=1 時下降引理在 x=1,y=0 取等。 | 0.000000 | ✓ |
| TENSOR103 | 2×3×4×2 兩路徑 inf-差 0.000000000 | 0.000000 | ✓ |
| SPARSE104 | ISTA 在 Q 置換下逐步等變，字典正交代換等變：25 步 ISTA 的 z₂−Qᵀz₁ 最大偏差 = 0.000000000，目標差 = 0.000000000 | 0.000000 | ✓ |
| CP105 | 秩-1 小行列式 0 vs δ 張量 1：CP 秩判準：秩-1 張量最大 2×2 小行列式 = 0.000000000；δ 張量 = 1.000（秩≥2）且兩項重建殘差 = 0.000000000（秩=2） | 1.000000 | ✓ |
| PATH106 | DP 最優 58.0 vs 左到右 78.0，根切分 2 | 20.000000 | ✓ |
| FISHER107 | Fisher 合併 = (0.500,1.000)，梯度殘差 0.000000000；等資訊時與算術平均差 0.000000000 | 0.000000 | ✓ |
| SDE108 | SDE 生成元：數值 vs 解析最大差 0.000792（h=1e-2..1e-4），收斂階 ≈ 1.000（理論 1） | 0.004208 | ✓ |
| PLASTIC109 | Oja 收斂到主特徵向量：&#124;w₁/w₂−φ&#124; = 0.128→0.075→0.044（φ=1.618），‖w‖ = 1.0013，60000 樣本 η=0.01；歸一化範數偏差 0.000000000 | 0.036134 | ✓ |
| ATTN110 | 注意力熵界：τ 掃描 [0.0000,1.3863] ⊂ [0, ln4=1.3863]，τ→∞ 得 1.386294，τ→0 得 0.000000000 | 0.000000 | ✓ |
| CALIB111 | 完美校準 ECE 0.000000000；過度自信 0.108→0.358 | 0.250000 | ✓ |
| SUBMERGE112 | 加權合併收縮恆等式殘差 = 0.000000000（k=4，α=(0.1,0.2,0.3,0.4)） | 0.000000 | ✓ |
| META113 | 元梯度鏈式法則（Aᵀ vs 有限差分）誤差 0.000000001；共軛嵌入生成誤差 0.000000000（2 維嵌入 3 維權重） | 0.000001 | ✓ |
| FNO114 | FNO 結構四合一：Parseval 0.000000001、摺積差 0.000000001、等變差 0.000000001、截斷 m=4 誤差 0.000000000、含 W 與 ReLU 的多通道層等變差 0.000000000 | 0.000000 | ✓ |
| TIED115 | 共享梯度相對誤差 0.000000000；參數節省率 0.802 | 0.801980 | ✓ |
| CFM116 | 直線 CFM：5 個 t 的損失最大 0.000000000，積分終點誤差 0.000000000（⇒ 損失 0 ⇒ 傳輸正確） | 0.000000 | ✓ |
| SOUP117 | 三角違反 0.000000000；群平均固定點殘差 0.000000000 | 0.000000 | ✓ |
| FLOW118 | RK4 終點誤差 0.000000051；det e^{Jt}−1 = 0.000000000 | 0.000000 | ✓ |
| ENTROPY119 | 均勻譜熵 = ln5、幾何譜熵 1.3862；有效支撐 N_eff(0)=4.0 → N_eff(12)=1.000 | 0.223214 | ✓ |
| R120 微梯度累積 | SNR 相變：k* = σ²/‖g‖² = 4.00；SNR(1,4,16) = 0.50,1.00,2.00（穿越 1） | 1.000000 | ✓ |
| R121 對稱表徵 | 表徵幾何化：損失 2.0247 → 0.000000011，鏡像模態 0.000046，M≈diag(1,−1) 偏差 0.000010/0.000010，交叉 0.000018 | 0.000000 | ✓ |
| R122 隱式狀態機 | 追蹤集中：真實狀態後驗 0.724 → 0.784 (t=8) → 0.806，平均熵 0.527 → 0.344 nats | 0.003911 | ✓ |
| R123 少樣本歸納 | 版本空間：64 → 32 → 16 → 8（精確減半；剩餘 8 個皆為 100101 之超集） | 1.000000 | ✓ |
| R124 會話恢復 | 會話恢復：41 個斷點 × 100 條流，恢復狀態與無故障運行一致 4100/4100 | 1.000000 | ✓ |
| R125 可信治理 | 治理稽核：480 條軌跡（k=0/1/3/5），硬違規計數全對（錯 0） | 1.000000 | ✓ |
| R126 軌道重入 | 軌道重入：48→32→0→0；首次重複 t=3，μ=2、λ=1；回溯 0←32←48 | 1.000000 | ✓ |
| R127 零樣本圖算法 | 零樣本圖演算法：60 張圖（4 族）× 3 任務全對 60/60，最大收斂輪數 10 ≤ n+1；ER 總邊數 247 | 0.909091 | ✓ |
| R128 死鎖相變 | 死鎖相變（n=4 精確）：m=2→0.091、m=3→0.309、m=4→0.624、m=6→0.974、m=8→1.000（單調；對向弧為不同邊，2 邊即可成 2-環） | 0.024026 | ✓ |
| R129 對抗偏轉 | 逃逸階梯：δ=0.5→T=9、0.25→13、0.125→16、0.0625→20、0.03125→23（單調、整數跳變） | 14.000000 | ✓ |
| R130 多臨界點 | 多重臨界點：F′ 零點 5 個（首尾 -1.118,1.118）、F″ 零點 4 個（-0.939,0.939） | 1.000000 | ✓ |
| R131 安全自覺 | 自覺邊界：400 點真誤差 ≤ 自我一致界（違反 0），平均 界/真誤差 = 1.038，相關 0.999 | 0.098791 | ✓ |
| R132 護欄智能體 | 護欄代價：受限路徑 9 步（危險 0、價值 7）；直線 5 步但危險 3 次、沿線價值 9 | 3.000000 | ✓ |
| R133 符號神經翻譯 | 翻譯深度不變：m=1..8、共 2400 次查詢全同（失配 0） | 1.000000 | ✓ |
| R134 證明搜尋頓悟 | 頓悟引理：n=20 證明義務展開 352715 → 110（減少 3206.5×）；祖先節點 110，全圖可達 210/210 | 3205.5 | ✓ |
| R135 少樣本元訓練 | 少樣本（3 步）：元初始化平均損失 0.0063 vs 冷啟動 1.0683（比 168.5×） | 0.043660 | ✓ |
| R136 契約驗證器 | 契約檢查：單獨 0/0、組合 0、錯誤契約 2000 個反例 | 1900 | ✓ |
| R137 對抗魯棒性 | 魯棒躍遷：ε=0.6 下 標準 0.550 → 對抗訓練 0.975（乾淨 1.000，w=4.86, b=1.89） | 0.075000 | ✓ |

