# 函式總表（自動抽取）

> 由 `tools/gen_table.py` 以**靜態分析**從原始碼抽取：`函式名`、所屬檔案／需求、呼叫到的其他本專案函式（依賴）、
> 以及每個函式第一行說明。共 343 個公開函式。修改程式碼後重跑即可更新，**不手寫、不重複維護**。
>
> 「依賴」欄只列出本專案內的呼叫（`fmt_fixed`、`near`、`pad` 等格式化小工具已濾除以免雜訊）；
> `+N` 表示還有 N 個未列出的依賴。

| 函式 | 需求 | 依賴（本專案內呼叫） | 簡介 |
|---|---|---|---|
| `cert_and` | 核心 | — | 憑證串接：全部成立才算成立；slack 取最小（最緊的瓶頸） |
| `chain_residual` | 核心 | `cond_entropy`, `entropy` | 鏈式法則殘差：H(X_A, X_B) - [H(X_A) + H(X_B ／ X_A)]，應恆為 0 |
| `chain_residual3` | 核心 | `cond_entropy`, `entropy` | 三元鏈式分解殘差：H(A,B,C) = H(A) + H(B／A) + H(C／A,B) |
| `clamp` | 核心 | — | — |
| `cond_entropy` | 核心 | `entropy` | H(X_A ／ X_B) = H(A ∪ B) - H(B)（Shannon 條件熵，Shannon 單位） |
| `cond_mutual_info` | 核心 | `cond_entropy` | 條件互資訊 I(X_A; X_B ／ X_C) |
| `convex_mix` | 核心 | — | 時間共享（time-sharing）凸組合：熵域是凸錐，故 h_λ = λh₁ + (1−λ)h₂ 亦為（幾乎）熵向量 |
| `dist_l1` | 核心 | — | 熵向量的 L1 距離（用於「凸組合 / 時間共享」等定理的數值驗證） |
| `entropy` | 核心 | — | H(X_mask) |
| `fail` | 核心 | — | — |
| `fmt_fixed` | 核心 | — | 固定小數位格式化（不依賴 printf；四捨五入，支援負數與 digits = 0） 用於報告表格對齊輸出 |
| `from_atoms` | 核心 | — | 由 n 個離散變數的原子權重建構子集熵向量 |
| `from_bits` | 核心 | `from_atoms` | 由「位元字串列表 + 權重」建構（方便寫測試與教學） |
| `ingleton_diff` | 核心 | `cond_mutual_info`, `mutual_info` | Ingleton 差 d(A,B,C,D) = I(A;B／C) + I(A;B／D) + I(C;D) - I(A;B) |
| `ingleton_score` | 核心 | `entropy`, `ingleton_diff` | Ingleton 分數（Dougherty 等定義）：d / H(ABCD)，用於比較不同分布的「違反強度」 |
| `is_finite` | 核心 | — | 是否為有限浮點（以 `x - x == 0` 判斷，避免依賴特定 core 版本 API） |
| `is_nan` | 核心 | — | — |
| `lin_form` | 核心 | — | 以線性權重向量內積熵向量：sum_mask alpha[mask] * h[mask] （所有線性資訊不等式都是這個形式的符號判定） |
| `line` | 核心 | — | 憑證轉單行報表（表格用） |
| `mutual_info` | 核心 | `entropy` | 互資訊 I(X_A; X_B) = H(A) + H(B) - H(A ∪ B)（可能因浮點略負，夾回 0） |
| `near` | 核心 | — | 近似相等（絕對 + 相對混合容差） |
| `next_double` | 核心 | `next_u64` | [0,1) 均勻分布 |
| `next_u64` | 核心 | — | — |
| `normal` | 核心 | `next_double` | 標準常態（Box–Muller，一階結果即可；測試僅需統計性質） |
| `now_ms` | 核心 | — | 單調毫秒計時（CLI 用；以大量空轉估計，避免引入額外依賴） |
| `ok` | 核心 | — | — |
| `pad` | 核心 | — | 寬度固定的字串補白（表格排版用） |
| `pad_left` | 核心 | — | 左補白（數值欄位右對齊） |
| `popcount` | 核心 | — | 位元計數（UInt64）：`popcount` |
| `rand_int` | 核心 | `next_u64` | 從整數 [0, n) 抽樣 |
| `safe_log2` | 核心 | — | 安全 log2：p <= 0 一律回 0（熵的 0 log 0 = 0 慣例），非有限值回 0 |
| `triple_mi` | 核心 | `entropy` | 三元互動資訊 I(A;B;C) = H(A)+H(B)+H(C)-H(AB)-H(AC)-H(BC)+H(ABC) 可為負 —— 「算出來」才看得到的反 |
| `uniform` | 核心 | `next_double` | [lo, hi) 均勻分布 |
| `with_slack` | 核心 | — | — |
| `zhang_yeung_slack` | 核心 | `cond_mutual_info`, `entropy`, `mutual_info` | Zhang–Yeung 非 Shannon 型不等式裕度： 2I(C;D) ≤ I(A;B) + I(A;C,D) + 3I(C;D／A) + I(C; |
| `cross_check_rt` | R01 | `kand`, `knot`, `of_rt`, `to_rt` | K3.10 與 RoB 執行期的等價性（限定於閉合域）： 在 {U,T,F} 的 3×3 全表 × 3 運算（共 27 個組合）上，robmath 的  |
| `decode` | R01 | — | — |
| `encode` | R01 | — | — |
| `fmt_k3` | R01 | — | K₃ 的單字元代號（CLI 輸出與報告表格用） |
| `k3_fold` | R01 | `kand` | 三值向量的水平摺疊（forall = 合取、exists = 析取） |
| `k3_gate` | R01 | — | 三值路由閘門：T/F/U 各路由一路，B 矛盾態拒絕（回 Err） |
| `k3_theorem_suite` | R01 | `cross_check_rt`, `theorem_classical_embedding`, `theorem_closure_domain`, `theorem_de_morgan` +6 | 一次跑完 K₃ 全部定理，回傳清單（報表用） |
| `kand` | R01 | `to_b4`, `to_k3` | 強合取（min）：x ∧ y（委派 B₄，見 B4.4 子格封閉性） |
| `kiff` | R01 | `kand`, `kimplies` | 等價 x ↔ y ≡ (x -> y) ∧ (y -> x) |
| `kimplies` | R01 | `knot` | Kleene 蘊涵 x -> y ≡ ¬x ∨ y（K₃ 的標準定義） |
| `knot` | R01 | `to_b4`, `to_k3` | 弱否認（weak negation, Kleene）：¬x 去重：位元平面運算只在 B₄ 實作一次；K₃ 走「嵌入 -> B₄ 運算 -> 投影」 |
| `kor` | R01 | `to_b4`, `to_k3` | 強析取（max）：x ∨ y（委派 B₄） |
| `le` | R01 | `encode` | 資訊序（truth order ⊑）：U ⊑ T ⊑ B、U ⊑ F ⊑ B |
| `of_bool` | R01 | — | 從古典布林提升：true ↦ T，false ↦ F |
| `of_rt` | R01 | — | @rt.Trit -> K₃ |
| `theorem_classical_embedding` | R01 | `kand`, `knot`, `of_bool`, `to_bool` | K3.7 古典嵌入定理：把 T/F 解讀為 Bool 後，∧/∨/¬ 與古典邏輯一致 |
| `theorem_closure_domain` | R01 | `kand`, `knot`, `of_rt`, `to_rt` | K3.9 閉合域與雙實作差異定理： (a) B 不是 K₃ 的元素（{U,T,F} 對 ∧/∨/¬ 封閉），因此任何涉及 B 的運算都是「K₃ 之外」的 |
| `theorem_de_morgan` | R01 | `kand`, `knot` | K3.2 De Morgan 定理：¬(x ∧ y) = ¬x ∨ ¬y 且 ¬(x ∨ y) = ¬x ∧ ¬y |
| `theorem_distributive` | R01 | `kand` | K3.3 分配律：x ∧ (y ∨ z) = (x ∧ y) ∨ (x ∧ z) |
| `theorem_excluded_middle` | R01 | `knot` | K3.4 排中律失效：x ∨ ¬x = U 當 x = U；= T 當 x ∈ {T,F} |
| `theorem_fold_split` | R01 | `k3_fold`, `kand` | K3.6 摺疊的么半群定理：合取摺疊具結合律與單位元 T； 因此 `fold(xs ++ ys) = fold(xs) ∧ fold(ys)`（分治正確 |
| `theorem_iff_consistency` | R01 | `kiff` | K3.8 等價的一致性（Kleene 等價 = 「值相等」的弱形式）： 在 K₃ 中 (x ↔ y) = T ⟺ x = y = T 或 x = y = |
| `theorem_involution` | R01 | `knot` | K3.1 對合定理：¬¬x = x（對全部三值列舉驗證） |
| `theorem_monotone` | R01 | `kand` | K3.5 單調性：x ⊑ y ⇒ (x ∧ z) ⊑ (y ∧ z) 與 (x ∨ z) ⊑ (y ∨ z) |
| `to_b4` | R01 | — | K₃ -> B₄ 嵌入（K₃ 的 B 在 K₃ 中不合法，但型別上保留以便與 B₄ 共用編碼） |
| `to_bool` | R01 | — | 降回布林：只接受 T/F；U 以 `strict = true` 拒絕（回 None），否則回 None |
| `to_rt` | R01 | — | 與 RoB 執行期互轉：K₃ -> @rt.Trit（同編碼，零轉換成本語義） |
| `cross_check_rt_luka` | R02 | `luka_implies` | 與 RoB 執行期的一致性（差異測試）：robmath 的 `luka_implies` 與 RoB `@rt.trit_luka` 在 7×7 網格上 |
| `f` | R02 | — | — |
| `l3_truth_table` | R02 | `luka_and_min`, `luka_implies`, `luka_or`, `luka_tnorm` | — |
| `luka_and_min` | R02 | — | 弱合取（min）：Ł₃ 的另一個合取（Kleene 式） |
| `luka_iff` | R02 | `luka_implies`, `luka_tnorm` | 雙條件（x -> y) ⊙ (y -> x) |
| `luka_implies` | R02 | — | 蘊涵（residuum）x -> y = min(1, 1 − x + y) |
| `luka_not` | R02 | — | 否定 ¬x = 1 − x |
| `luka_or` | R02 | — | 析取（max） |
| `luka_theorem_suite` | R02 | `cross_check_rt_luka`, `theorem_discretization_closed`, `theorem_double_negation`, `theorem_excluded_middle_degree` +4 | Łukasiewicz 定理套件 |
| `luka_tnorm` | R02 | — | 強合取（Łukasiewicz t-norm）：x ⊙ y = max(0, x + y − 1) |
| `of` | R02 | — | — |
| `of_k3` | R02 | — | 從 K₃ 映射到 Ł₃：F↦0、U↦½、T↦1（B 無對應 ⇒ Err） |
| `t` | R02 | — | — |
| `theorem_discretization_closed` | R02 | `fail`, `luka_implies`, `luka_tnorm` | L7 連續化定理：把 [0,1] 切成 n 等份，對 n = 2 得到經典三值 Ł₃； 對任意 n，值集 {k/n} 對 ⊙/-> 封閉（截斷後仍落在格點 |
| `theorem_double_negation` | R02 | `luka_not` | L4 對合定理：¬¬x = x |
| `theorem_excluded_middle_degree` | R02 | `luka_not`, `luka_or` | L5 排中律以程度成立：x ∨ ¬x = max(x, 1−x) ≥ ½（僅在 x ∈ {0,1} 時等於 1） |
| `theorem_k3_vs_l3` | R02 | `kand`, `luka_and_min`, `luka_or`, `luka_tnorm` | L6 與 Kleene 的差異定理：在三值 {0,½,1} 上， ∧/∨/¬ 與 K₃ 完全一致，但蘊涵不同： Kleene: ½ -> 0 = ½（=  |
| `theorem_maximality` | R02 | `luka_implies`, `luka_tnorm` | L3 前伴隨的最大性：x -> y 是使 x ⊙ z ≤ y 的最大 z |
| `theorem_residuation` | R02 | `luka_implies`, `luka_tnorm` | L1 伴隨（residuation）定理：x ⊙ y ≤ z ⟺ y ≤ (x -> z)，在 [0,1]² × [0,1] 網格上全枚舉 |
| `theorem_tnorm_monoid` | R02 | `luka_tnorm` | L2 t-norm 么半群定理：⊙ 交換、結合、單位元 1、零化元 0 |
| `to_k3` | R02 | — | 三值化（以 ½ 為界）：> ⅔ ⇒ T、< ⅓ ⇒ F、否則 U（用於從連續結果取回三值） |
| `u` | R02 | — | — |
| `b4_theorem_suite` | R03/05 | `theorem_accumulation_converges`, `theorem_chain_length`, `theorem_de_morgan_b4`, `theorem_interlacing` +4 | B₄ 全部定理套件 |
| `b4_vote` | R03/05 | `oplus` | 四值「多數表決」：把 n 個觀測以 ⊕ 累積後做知識投影 |
| `info_rank` | R03/05 | — | 知識序高度（到 U 的距離）：0,1,2 —— 有限鏈長度見證 |
| `le_k` | R03/05 | — | 知識序 ≤_k（證據包含） |
| `le_t` | R03/05 | — | 真值序 ≤_t |
| `neg` | R03/05 | `encode` | — |
| `oplus` | R03/05 | `decode`, `encode` | 知識序併集 ⊕：證據取聯集（consensus / 累積觀測） |
| `otimes` | R03/05 | `decode`, `encode` | 知識序交集 ⊗：只保留一致證據（gullibility / 交叉確認） |
| `pos` | R03/05 | `encode` | — |
| `theorem_accumulation_converges` | R03/05 | `info_rank`, `le_k`, `oplus` | B4.5 證據累積收斂：對任意起始值與任意輸入序列， 反覆 x ← x ⊕ v 後，狀態在 ≤ 2 步內進入不動點（有限格上的單調上升鏈） |
| `theorem_chain_length` | R03/05 | `le_k` | B4.6 知識序鏈長 ≤ 3：U ⊑ F,T ⊑ B（任何 ≤_k 上升鏈長度 ≤ 3） |
| `theorem_de_morgan_b4` | R03/05 | `kand`, `knot`, `le_k`, `le_t` | B4.2 De Morgan + 對合：¬ 保 ≤_k（pos/neg 皆被交換後次序一致）， 且對 ≤_t 反序（neg/pos 交換 ⇒ 一個上升另 |
| `theorem_interlacing` | R03/05 | `kand`, `le_k`, `le_t`, `oplus` | B4.3 交錯性：∧ 對 ≤_k 單調、⊕ 對 ≤_t 單調 —— 雙格的「黏合」性質 |
| `theorem_k3_sublattice` | R03/05 | `kand`, `knot` | B4.4 K₃ ⊂ B₄：去掉 B 後封閉於 ∧/∨/¬ |
| `theorem_knowledge_lattice` | R03/05 | `oplus`, `otimes` | B4.1b 知識格：(B₄,⊕,⊗) 亦為分配格 —— 同一位元平面上的第二個格結構 |
| `theorem_projection` | R03/05 | `kand`, `knot`, `to_k3` | B4.7 保守投影 τ : B₄ -> K₃（B ↦ U） |
| `theorem_truth_lattice` | R03/05 | `kand` | B4.1a 分配格：(B₄,∧,∨) 滿足交換、結合、吸收、分配（4³ = 64 組全枚舉） |
| `theorem_vote_monotone` | R03/05 | `b4_vote`, `le_k` | 衍生定理（投票單調性）：增加觀測只會使知識序上升，永不倒退 —— 即 b4_vote 對 ≤_k 單調，這是「串流式容錯聚合」的正確性基礎 |
| `analyze` | R04-06 | `mode_of`, `step` | 軌跡分析（不含列印，方便測試） |
| `control` | R04-06 | — | 滯環控制律（離散安全版）：回傳 (泵開關 σ, 下一水位) |
| `doubling_map` | R04-06 | — | 離散跳變映射（ 的純離散面）：倍角映射 x ↦ (2x) mod 1 其 Lyapunov 指數 = ln 2 > 0 ⇒ 相鄰軌道指數分離 ⇒ 長期預 |
| `flow_step` | R04-06 | — | 在固定模式下演化一步（連續流之離散化）：x⁺ = a_m x + b_m |
| `hybrid_post_interval` | R04-06 | — | 1 維區間可達上近似：J⁺ = hull( ⋃_m (a_m·J + b_m) ) ∪ (守衛落在 J 內者) —— 因為守衛被跨越時，狀態可「卡」在守 |
| `hybrid_reach_hull` | R04-06 | `hybrid_post_interval` | H7 可達集上近似（不動點迭代）：反覆 J ← hull(J, post(J)) 直到收斂或燃料耗盡 |
| `hybrid_theorem_suite` | R04-06 | `tank_invariance`, `theorem_bounded_horizon_gap`, `theorem_bounded_or_escape`, `theorem_chaos_vs_contraction` +5 | 混成系統全部定理性質套件 |
| `iterate_map` | R04-06 | — | — |
| `lyapunov_estimate` | R04-06 | — | 數值 Lyapunov 指數估計（用相鄰軌道分離率，renormalize 每步） |
| `mode_of` | R04-06 | — | 模式選擇律（state-feedback switching law）：守衛帶間距 = 模式 |
| `switch_control_law` | R04-06 | — | 受控切換（controlled switching）：外部命令 mode_cmd 與最小駐留時間 dwell_min 同時約束，回傳實際生效模式（不滿足 |
| `tank_invariance` | R04-06 | — | H5 正不變性（Nagumo）：以 RoB 的 `@rt.nagumo_pos_inv` 在區間 [low, high] 的兩個邊界點上驗證切錐條件，並 |
| `theorem_bounded_horizon_gap` | R04-06 | — | H9 有限步可達 ≠ 可達（Zhang 型）：取 x⁺ = x + 1/(x+2) 這類「每步變小但總和發散」的 離散映射，任何有限步都停在有限值，但其 |
| `theorem_bounded_or_escape` | R04-06 | `analyze` | H6 收斂/逃逸二分：若所有模式 ／a_m／ ≤ 1 且 ／b_m／ 有界，則軌跡有界； 若有模式 a_m > 1 且 b_m > 0，則存在逃逸初值 |
| `theorem_chaos_vs_contraction` | R04-06 | `lyapunov_estimate` | H10 混沌見證：倍角映射的 Lyapunov 指數 ≈ ln 2；反之收縮映射 ≈ ln 0.5 |
| `theorem_discrete_overshoot` | R04-06 | `simulate`, `uniform` | H5' 離散取樣的可不變性條件：以 300 組隨機 (dt·inflow, high-low) 組合， 檢查 `dt·inflow ≤ high-low |
| `theorem_dwell_bounded_switching` | R04-06 | `rand_int`, `switch_control_law` | H3 駐留時間 ⇒ 切換次數上界：任何滿足 dwell ≥ d_min 的軌跡， 在 T 步內切換次數 ≤ T / d_min + 1 |
| `theorem_flow_semigroup` | R04-06 | `with_slack` | H1 流么半群定理：對模式 (a,b)，φ_t 以「t 步」表示， φ_{t+s}(x) = φ_t(φ_s(x)) |
| `theorem_reach_not_monotone` | R04-06 | `hybrid_post_interval`, `step` | H8 抽象間隙定理：逐點後繼映射 step: S -> S 不是單調的 （因守衛切換會翻轉流的方向），但區間包絡 post# 是單調的 |
| `theorem_scaling_commutes` | R04-06 | `with_slack` | H2 縮放交換律：把「大步 m」細分為 k 小步後，終點與一次性大步一致 （仿射流可精確離散化 ⇒ 數值解與解析解一致，此即「零模擬誤差」條件） |
| `theorem_switching_partition` | R04-06 | `mode_of` | H4 模式為狀態的階梯函數：mode_of 在守衛之外為常數，於守衛處恰跳一階 |
| `chain_cert` | R07-09/12 | `cond_entropy_xy`, `cond_entropy_yx`, `mutual_info` | 對任意離散聯合分布計算 E2/E4，全部以 RoB 執行期為基準 |
| `cond_entropy_xy` | R07-09/12 | `cond_entropy`, `joint_transpose` | H(X／Y)：以「轉置 + RoB 官方實作」精確計算，避免自寫一份而失去交叉驗證價值 |
| `cond_entropy_yx` | R07-09/12 | `cond_entropy` | H(Y／X)：直接呼叫 RoB（其 nx 為「給定」變數） |
| `dfz_family` | R07-09/12 | `from_atoms` | Dougherty–Freiling–Zeger 四原子分布族（參數 t ∈ [0, 0.5]）： p(0000)=0.5-t, p(1111)=0.5 |
| `diff_chain_cert` | R07-09/12 | `chain_residual`, `gaussian_entropy`, `schur_complement_2x2` | 對 4 維高斯（X 為前 2 維、Y 為後 2 維）計算 E5/E6 |
| `entropy_theorem_suite` | R07-09/12 | `theorem_chain_rule`, `theorem_cond_entropy_nonneg`, `theorem_cond_entropy_symmetry`, `theorem_conditioning_reduces` +10 | 熵相關定理套件 |
| `gaussian_entropy` | R07-09/12 | `mat_det_1` | 多維高斯：h = ½ ln((2πe)^n det Σ) |
| `joint_transpose` | R07-09/12 | — | 2×2 轉置（行優先）—— 用於把 RoB 的 H(row／col) 轉成 H(col／row) |
| `mat_det_1` | R07-09/12 | — | 以高斯消去法算行列式（附部分選主元）；維度上限 4，避免引入大型依賴 |
| `region_min_score` | R07-09/12 | `region_scan` | 掃描中最小的 Ingleton 分數（(t*, score*)） |
| `region_probe` | R07-09/12 | `entropy`, `ingleton_diff`, `ingleton_score`, `zhang_yeung_slack` | — |
| `region_scan` | R07-09/12 | `dfz_family`, `ingleton_score` | E10 熵域「非多面體」的計算呈現（Matúš 2007）： 由於 Γ̄ₙ (n ≥ 4) 不是多面體，任何有限的不等式清單都不完備 |
| `schur_complement_2x2` | R07-09/12 | — | 2×2 分塊 Schur 補：Σ_{X／Y} = Σ_XX - Σ_XY Σ_YY⁻¹ Σ_YX （回傳 2×2 或 1×1，直接以公式手算以便零依賴） |
| `theorem_chain_rule` | R07-09/12 | `chain_cert`, `with_slack` | E2 鏈式法則定理（兩個方向） |
| `theorem_cond_entropy_nonneg` | R07-09/12 | `chain_cert`, `with_slack` | E1 非負性定理：任意離散聯合分布上 H(X／Y) ≥ 0 且 H(Y／X) ≥ 0 |
| `theorem_cond_entropy_symmetry` | R07-09/12 | `chain_cert`, `with_slack` | E4 對稱差定理：H(X／Y) - H(Y／X) = H(X) - H(Y) |
| `theorem_conditioning_reduces` | R07-09/12 | `chain_cert` | E3 條件化不增熵：H(X／Y) ≤ H(X) ⟺ I(X;Y) ≥ 0 |
| `theorem_diff_chain` | R07-09/12 | `diff_chain_cert`, `fail`, `with_slack` | E5 差分熵鏈式法則定理 |
| `theorem_diff_entropy_negative` | R07-09/12 | `gaussian_entropy` | E1' 連續熵可為負：高斯 N(0, σ²) 的 h = ½ ln(2πeσ²) < 0 ⟺ σ² < 1/(2πe) |
| `theorem_dpi` | R07-09/12 | `fail`, `mutual_info`, `with_slack` | E8 資料處理不等式（DPI）：以馬可夫鏈 X -> Y -> Z 構造三次，驗證 I(X;Z) ≤ I(X;Y) |
| `theorem_entropy_metric` | R07-09/12 | `dfz_family`, `dist_l1`, `fail`, `with_slack` | E13 熵向量的 L1 度量三角不等式：以 3 個分布檢查 d(h₁,h₃) ≤ d(h₁,h₂)+d(h₂,h₃) |
| `theorem_entropy_region_convex` | R07-09/12 | `convex_mix`, `dfz_family`, `fail`, `from_atoms` +2 | E11 熵域凸性定理：λh₁ + (1−λ)h₂ 仍為熵向量（時間共享）， 且 Ingleton 差在凸組合下滿足 d(λ) = λd₁ + (1−λ) |
| `theorem_fischer` | R07-09/12 | `diff_chain_cert`, `fail`, `with_slack` | E6 Fischer 不等式（Hadamard 推廣）：det Σ ≤ det Σ_XX · det Σ_YY ⟺ h(X／Y) ≤ h(X)（連續版的 |
| `theorem_from_bits_equivalence` | R07-09/12 | `dfz_family`, `dist_l1`, `fail`, `from_bits` +1 | E14 位元原子輸入 API 的正確性：`from_bits` 與 `from_atoms` 必須給出同一個熵向量 （雙實作差異測試，避免手工位元操作錯 |
| `theorem_ingleton_not_shannon` | R07-09/12 | `dfz_family`, `fail`, `region_probe` | E9 定理：在 t=0.15 的分布上，Shannon 型全成立、Ingleton 為負 |
| `theorem_linear_transform_shift` | R07-09/12 | `gaussian_entropy`, `mat_det_1`, `with_slack` | E7 線性變換平移定理：h(AX) = h(X) + ln／det A／（以 2 維高斯驗證） |
| `theorem_triple_interaction_negative` | R07-09/12 | `fail`, `from_atoms`, `mutual_info`, `triple_mi` | E12 三元互動資訊可為負：I(A;B;C) = H(A)+H(B)+H(C)−H(AB)−H(AC)−H(BC)+H(ABC) |
| `at` | R10 | — | — |
| `bb3` | R10 | `from_tuples` | [D1] BB(3) 冠軍（Radó S 慣例：14 步、6 個 1） |
| `bb4` | R10 | `from_tuples` | [D1] BB(4) 冠軍（Brady 1966）：107 步、13 個 1 |
| `bb5` | R10 | `from_tuples` | [D1] BB(5) 冠軍（Marxen–Buntrock）：47,176,870 步、4098 個 1 |
| `blank` | R10 | — | — |
| `ceil_log2` | R10 | — | ⌈log₂(x)⌉（x ≥ 1） |
| `config_hash` | R10 | — | 配置雜湊（含紙帶內容、磁頭位置、狀態）；用於週期偵測 |
| `dbg_verdict` | R10 | — | 供 CLI/測試觀察執行結果的除錯字串（不影響演算法本身） |
| `decode_machine` | R10 | — | 由編號 e 解碼出 n 狀態機器：第 i 格 = e 的 4(n+1) 進位展開 每格數字 d ∈ [0, 4(n+1))：write = d&1、di |
| `from_tuples` | R10 | — | 從可讀的 5 元組陣列建構（便於在報告中並列展示） |
| `grow` | R10 | — | — |
| `halting_theorem_suite` | R10 | `rice_bridge`, `theorem_bb_implies_halt_decider`, `theorem_bb_strictly_increasing`, `theorem_bounded_decider_fails` +2 | 停機問題定理套件（不含 D1+ 的 4700 萬步模擬） |
| `int_pow` | R10 | — | 整數次方（避免浮點誤差影響枚舉上界） |
| `omega_lower_bound` | R10 | `ceil_log2`, `decode_machine`, `int_pow`, `run_bounded` | [D5] Chaitin Ω 的計算下界： 以「n 的一進位編碼 + 2n 個轉移符號（write,dir,next 固定 n+1 進位）」構造前綴自由 |
| `ones` | R10 | — | — |
| `rice_bridge` | R10 | — | [D6] Rice 定理橋接：以 RoB 的 `@rt.rice_overapprox` 把 「程式 P 是否停機」這類非平凡語義性質降級為健全過近似（ |
| `run_bounded` | R10 | `blank`, `ones`, `write_head` | 有界執行（不做週期偵測）：用於 Busy Beaver 驗證等「大步數」場合 |
| `run_with_cycle` | R10 | `blank`, `config_hash`, `ones`, `write_head` | 帶週期偵測的執行：只要配置重複即認證不停機（回傳週期長度） |
| `semi_halt_decide` | R10 | `encode`, `run_with_cycle`, `to_k3` | 半判定器：只回報 T / F（有見證時）與 U（其餘），並在 RoB 的燃料機制下運作 |
| `theorem_bb5` | R10 | `fail`, `run_bounded`, `with_slack` | [D1+] BB(5) 冠軍：47,176,870 步 —— 建議在 CLI 中以 `bb5` 子命令單獨執行 |
| `theorem_bb_implies_halt_decider` | R10 | `fail`, `run_bounded`, `timer_machine` | [D2] BB 不可計算定理（可執行版）： 假設有 `bb_of : (Int32) -> Int32` 能算出 BB(n)， 則「跑 BB(n) +  |
| `theorem_bb_strictly_increasing` | R10 | — | 反鴿籠 / 加速定理：對所有 n，S(n+1) > S(n)（BB 嚴格遞增） 以 D1 的已知值檢查（n = 1..4） |
| `theorem_bounded_decider_fails` | R10 | `fail`, `run_bounded`, `timer_machine`, `to_k3` | [D3] 有界判定器必錯定理：對任意燃料 B（1..24）， 存在 n = B+1 狀態的計時器機器，它在第 B+1 步停機， 但任何「只看 B 步」的 |
| `theorem_busy_beaver` | R10 | `fail`, `run_bounded`, `with_slack` | [D1] Busy Beaver 數值定理：以模擬結果核對文獻值 |
| `theorem_omega_monotone` | R10 | `omega_lower_bound` | [D5] Ω 下界單調定理：L_1 ≤ L_2 ≤ … ≤ 1 |
| `timer_machine` | R10 | `from_tuples` | 「計時器」機器：恰在第 k 步停機（k 個狀態，鏈式前進） —— 用來具體打敗任何「燃料 ≤ k-1」的判定器（定理 D3 的見證生成器） |
| `write_head` | R10 | `grow` | — |
| `cegar_loop` | R11 | `concrete_counterexample`, `hybrid_reach_hull` | — |
| `concrete_counterexample` | R11 | `step` | 具體反例搜尋：從抽象可達盒內取樣，實際模擬是否命中不安全區；命中則回傳該狀態，否則 -1 |
| `counter_doubler` | R11 | — | [R5] 不可判定性歸約（建構式）： Minsky 定理：2 計數器機器可計算所有遞迴函式，故其停機問題不可判定 |
| `graph_co_reach` | R11 | — | [R1] 反向可達（能到達 target 的狀態集）：同樣是最大不動點 |
| `graph_pre_universal` | R11 | — | 全稱前驅：pre_∀(Y) = {u ／ adj[u] ⊆ Y} |
| `graph_reach_lfp` | R11 | — | [R1] Kleene 最小不動點可達集（有限圖，精確） 回傳 (可達遮罩, 迭代次數, 是否達不動點) |
| `minsky_cycle_witness` | R11 | `step` | 計數器機器的不停機見證：`DecJz(0,0)` 在 c0=0 時自跳 ⇒ 無限迴圈， 以週期偵測（pc 相同 + 計數器不變）認證之（f 值 = 不停 |
| `reach_theorem_suite` | R11 | `theorem_cegar_terminates`, `theorem_counter_doubler`, `theorem_decidable_fragment`, `theorem_galois_adjunction` +4 | 可達性定理套件（把全部定理一次跑完） |
| `run` | R11 | `step` | 有界執行（回傳 (pc, c0, c1, 是否停機, 已跑步數)） |
| `run_from` | R11 | `step` | 由指定初始計數值執行（用於把輸入載入計數器，避免「前導 Inc 使跳躍目標位移」的陷阱） |
| `step` | R11 | — | 單步：回傳 (下一步狀態, 是否已停機) |
| `theorem_cegar_terminates` | R11 | `cegar_loop`, `step` | [R7] CEGAR 終止定理：細分只會使抽象更精確，故在有限精度下必終止； 終止時只有兩種結論：(i) 證明安全（抽象可達集與不安全集不相交）， (i |
| `theorem_counter_doubler` | R11 | `counter_doubler`, `run_from` | [R5] 定理：`counter_doubler` 對所有輸入 c0 = k（0..12）皆停機，且 c1 = 2k， 步數恰為 4k+2（每輪 4 步 |
| `theorem_decidable_fragment` | R11 | `graph_reach_lfp`, `step` | [R6] 可判定片段：1 維、時間不變、守衛單調 ⇒ 以守衛把狀態軸切成有限格， 每格內模式固定 ⇒ 可達性化約為有限圖可達性（Kleene） |
| `theorem_galois_adjunction` | R11 | `graph_pre_universal` | [R2] 兩個正確的伴隨關係（此處修正了一個常見誤述）： (a) 存在式：post_∃(X) ∩ Y ≠ ∅ ⟺ X ∩ pre_∃(Y) ≠ ∅ （∃ |
| `theorem_interval_soundness` | R11 | `hybrid_post_interval`, `step`, `uniform` | [R3] 抽象健全性：區間抽象 post# ⊇ post∘γ |
| `theorem_kleene_fixpoint` | R11 | `graph_reach_lfp` | [R1] 不動點定理認證：對 DAG、有環、自環三種圖，檢查 (i) 不動點確實是不動點、(ii) 迭代步數 ≤ 節點數、(iii) 與暴力 BFS 結 |
| `theorem_minsky_cycle` | R11 | `fail`, `minsky_cycle_witness`, `with_slack` | [R5] 不可判定性認證：以「自跳迴圈」機器展示週期見證 -> 判為 F（不停機） |
| `theorem_sampling_incomplete` | R11 | — | [R4] 抽樣不完備定理：任意固定取樣步長 dt，都存在「寬度 < dt」的危險窗， 使任何 dt-取樣模擬完全略過違反 |
| `center_x` | R13-15 | — | 格中心座標 |
| `center_y` | R13-15 | — | — |
| `controlled_invariant_kernel` | R13-15 | `next_cell` | [C1/C2] 最大控制不變核（Tarski 最大不動點） K₀ = S（安全集） K_{k+1} = { s ∈ K_k ／ ∃u ∈ U: post |
| `design_pareto` | R13-15 | `pareto_front` | [P2'] 多目標目標函數的 Pareto 前緣（連續版）：以加權和掃描 + 支配篩選 對「彈簧-阻尼取捨」設計：f1 = 質量、f2 = 剛度倒數 |
| `dominates` | R13-15 | — | [P3] 支配關係：z 弱支配 w ⟺ ∀i, z_i ≤ w_i（最小化慣例） |
| `eval` | R13-15 | — | — |
| `farkas_search` | R13-15 | — | — |
| `kernel_stats` | R13-15 | — | 計算核的大小與其所佔安全集比例 |
| `next_cell` | R13-15 | `center_x`, `center_y` | 一格的 successor 投影到格索引；越界回 -1 |
| `opt_theorem_suite` | R13-15 | `theorem_barrier_invariance`, `theorem_dominance_partial_order`, `theorem_farkas`, `theorem_feasible_convex` +9 | 最佳化/不變性定理套件 |
| `pareto_front` | R13-15 | `strictly_dominates` | 由有限點集計算 Pareto 前緣（最小化慣例；O(n²) 支配篩選） |
| `pocs_project` | R13-15 | — | [I2] POCS 收斂定理：交替投影到各半空間收斂 ⟺ 交集非空 |
| `scalarization_scan` | R13-15 | `pareto_front` | 以 w ∈ (0,1) 的加權和掃描，標記每個 Pareto 點是否為「支撐點」 |
| `strictly_dominates` | R13-15 | `dominates` | 嚴格支配（至少一維嚴格小） |
| `theorem_barrier_invariance` | R13-15 | `fail` | [C5] 屏障函數 ⇒ 正不變：以 RoB CBF-QP 在安全邊界上求最小修正量， 並檢查修正後控制量滿足 ḣ + αh ≥ 0（Nagumo 條件的 |
| `theorem_dominance_partial_order` | R13-15 | `dominates` | [P3] 定理：支配關係具傳遞性與自反性，且反對稱於等價類 ⇒ 偏序 |
| `theorem_farkas` | R13-15 | `farkas_search` | [I3] 定理：空集必找到 Farkas 憑證；非空集必找不到（雙向檢查） |
| `theorem_feasible_convex` | R13-15 | `uniform` | [I1] 凸性定理：多面體上的最大違反量 v(x) = max_i (a_iᵀx - b_i) 為凸函數， 故 {v ≤ 0} 為凸集；隨機凸組合的三點 |
| `theorem_kernel_matches_tank` | R13-15 | `center_x`, `control`, `kernel_stats` | [C4] 一維一致性：水位系統（1 維）的不變核恰為 [low, high] |
| `theorem_kkt` | R13-15 | `fail`, `with_slack` | [I4] KKT 充分性：以 RoB `@rt.kkt_verify` 認證「可行 + 梯度 + 互補鬆弛」 |
| `theorem_pareto_disconnected` | R13-15 | `pareto_front` | [P2] Pareto 集可不連通：兩團互不支配的點陣，中間由被支配點隔開 |
| `theorem_pareto_monotone` | R13-15 | `dominates`, `pareto_front` | [P4] 可行集單調性：P ⊆ P' ⇒ Pareto(P) ⊆ Pareto(P') 的像（以包含檢查） |
| `theorem_pareto_tradeoff` | R13-15 | `design_pareto`, `eval`, `strictly_dominates` | [P5] 多目標評估器：以「彈簧-阻尼設計」的兩個目標 f₁ = 質量 m、f₂ = 柔度 1/k 展示 Pareto 前緣，並檢查前緣點 (i) 互不 |
| `theorem_pocs` | R13-15 | `pocs_project` | [I2] 定理：可行多面體必收斂；不可行多面體必在有限步內停止下降 |
| `theorem_safety_equivalence` | R13-15 | `center_x`, `center_y`, `controlled_invariant_kernel`, `next_cell` | [C3] 安全性等價：存在安全控制器 ⟺ 初始狀態落在核內 |
| `theorem_tarski_kernel` | R13-15 | `controlled_invariant_kernel`, `kernel_stats` | [C1] Tarski 收斂定理：迭代必在 ≤ ／S／ 步內穩定，且不動點確為最大控制不變集 |
| `theorem_weighted_sum_gap` | R13-15 | `scalarization_scan` | [P1] 定理：存在非凸 Pareto 集使加權和法漏掉某些點 |
| `binary_entropy` | R16-18 | — | 二進位熵（教學用的最小單位）：H₂(p) = −p log₂ p − (1−p) log₂(1−p) |
| `interaction_greedy_select` | R16-18 | `entropy`, `mutual_info` | 交互資訊的「衍生算法」：把 I(X₁;…;X_n) 當作搜尋目標的冗餘消除器 |
| `kl_vs_mi` | R16-18 | `mutual_info` | D_KL(P_XY ‖ P_X ⊗ P_Y) = I(X;Y)：以 RoB 的 `Dist` 直接算 KL， 左邊由聯合分布攤平成 `2·` 一維分佈， |
| `multivar_interaction` | R16-18 | `entropy`, `pairwise_interaction_avg` | 多變量交互資訊（McGill 1954；容斥形式） |
| `multivar_interaction_cond` | R16-18 | `cond_entropy` | 條件版多變量交互資訊 I(X₁;…;X_n ／ Z) |
| `pairwise_interaction_avg` | R16-18 | `triple_mi` | 超過 4 個變數時的折衷：所有三元組交互資訊的平均 |
| `theorem_cmi_identities` | R16-18 | `cond_entropy`, `cond_mutual_info`, `from_atoms`, `mutual_info` +1 | 條件互資訊的三個生死等式（全部可由「熵的加減」直接算出）： (a) 鏈式分解 `I(X;Y／Z) = I(X;YZ) − I(X;Z)`（互資訊的鏈式法 |
| `theorem_interaction_info` | R16-18 | `cond_mutual_info`, `entropy`, `fail`, `from_atoms` +6 | 定理 `I1`–`I4`（多變量交互資訊的結構定理） |
| `theorem_kl_properties` | R16-18 | `fail` | KL 散度的三個基本性質（一次列舉驗完）： (a) 非負性 `D(P‖Q) ≥ 0`（Gibbs 不等式），且 `= 0 ⟺ P = Q`； (b) 不 |
| `total_correlation` | R16-18 | `entropy` | 總相關（Watanabe multi-information / total correlation）： `Σ_i H(X_i) − H(X₁…X_n) |
| `affine_step` | R19-21 | `mat_exp`, `mat_scale` | 固定控制 u 下、以步長 `h` 做精確仿射流推進： `x(h) = e^{Ah}x + (∫₀^h e^{As}ds)·Bu`，其中積分項以級數計算  |
| `clf_closed_loop` | R19-21 | `clf_sontag_control`, `ln_positive`, `mat_vec` | CLF 閉環模擬：`ẋ = Ax + Bu`，`u` 由 Sontag 公式給出（前向 Euler，小步長） |
| `clf_decompose` | R19-21 | — | CLF 分解：給定 V(x)=xᵀPx 與 ẋ = f(x) + g(x)u，回傳 `(V, L_f V, L_g V)`，其中 `L_f V = ∇V |
| `clf_sontag_control` | R19-21 | `clf_decompose` | Sontag 普遍公式（1989）：`u(x) = −(a + √(a² + ‖b‖⁴))/‖b‖² · b`， 其中 `a = L_f V(x) +  |
| `ln_positive` | R19-21 | — | 正數自然對數（用 log2 · ln2，避免依賴 core 的函式命名） |
| `lyap_residual` | R19-21 | — | 連續 Lyapunov 殘差 `‖AᵀP + PA + Q‖_F`（驗證解的正確性，不信任求解器） |
| `lyap_solve_ct` | R19-21 | — | 解連續 Lyapunov 方程 `AᵀP + PA = −Q`（Kronecker 展平 + 直接求解，n 小時最穩） |
| `mat_exp` | R19-21 | `mat_scale` | 矩陣指數 exp(M)：縮放平方法（Taylor 12 階 + k 次平方），供比較原理計算 e^{Wt} 用 |
| `mat_scale` | R19-21 | — | 矩陣純量乘（RoB 沒有提供，屬本層小工具） |
| `mat_vec` | R19-21 | — | 矩陣乘向量（對 `Result` 的薄封裝，供內部使用時省略 match 噪音） |
| `simulate` | R19-21 | `mat_vec`, `values` | min-switching 閉環模擬（衍生算法）：每一步選 `argmin_i V_i`，並記錄 `V = min_i V_i` |
| `theorem_clf` | R19-21 | `clf_sontag_control`, `fail`, `lyap_residual`, `lyap_solve_ct` +1 | 定理 `CL1`–`CL3`：控制李雅普諾夫函數的三個可執行定理 |
| `theorem_clf_sampled` | R19-21 | `affine_step`, `clf_sontag_control`, `mat_vec` | 定理 `CL3`（取樣保持下的 CLF 條件）： 控制律 `u = −(a + √(a²+‖b‖⁴))/‖b‖²·bᵀ`（Sontag，`λ = 0`） |
| `theorem_mlf` | R19-21 | `fail`, `lyap_solve_ct`, `mat_scale`, `simulate` +1 | 定理 `ML1`–`ML3`：多李雅普諾夫函數的結構定理與反例 |
| `theorem_vlf` | R19-21 | `fail`, `mat_exp`, `mat_scale`, `mat_vec` +2 | 定理 `VL1`–`VL3`：向量李雅普諾夫的三個結構定理 |
| `values` | R19-21 | `mat_vec` | 各模式在 x 處的李雅普諾夫值 `V_i(x)` 與各模式的李導數 `V̇_i(x)` |
| `vlf_comparison_bound` | R19-21 | `mat_exp`, `mat_scale` | 向量李雅普諾夫函數（VLF）的比較原理： 給定 `V: ℝⁿ -> ℝ^k₊`、比較矩陣 `W`（Metzler：非對角元 ≥ 0）且 `W` Hurwi |
| `double_integrator_cbf` | R22-24 | — | 標準範例：`ẍ = u` 的雙積分器 + 位置上界 `h = x_max − x₁`（相對階 2） |
| `hocbf_u_max` | R22-24 | — | 高階 CBF（HOCBF）的 admissible 上界： `ψ₁ = ḣ + α₁(h)`、`ψ₂ = ψ̇₁ + α₂(ψ₁)`（相對階 2）， 代 |
| `small_h_u` | R22-24 | `hocbf_u_max` | HOCBF 上界的純量版本（供比較用） |
| `theorem_ecbf` | R22-24 | — | 定理 `CB3`：指數 CBF（ECBF）的閉環解析解 |
| `theorem_hocbf` | R22-24 | `hocbf_u_max`, `uniform` | 定理 `CB4`–`CB5`：高階 CBF 與指數 CBF 的精確關係 |
| `theorem_zocbf` | R22-24 | `fail`, `mat_vec`, `uniform` | 定理 `CB1`–`CB2`：零級 CBF 濾波器的正確性與單調保守性 |
| `zocbf_filter` | R22-24 | — | 零級 CBF（ZOCBF）的安全濾波：給定標量控制 `u_nom`，回傳使 `ḣ + α(h) ≥ 0` 的最小修正量 |
| `l2_interconnect_gain` | R25-27 | `uniform` | 非線性 L₂ 小增益（時域版）：對任意非線性算子 `Δ`（以函式給定）與線性系統 `G`， 若 `‖Δ‖₂ ≤ γ₂`、`‖G‖₂ ≤ γ₁` 且 `γ |
| `loop_transform_shift` | R25-27 | — | 迴圈變換（loop transformation / loop shifting）： 對互連 `w = Δz + d`、`z = Gw`，把增益 `γ` |
| `theorem_hinf` | R25-27 | `fail` | 定理 `H1`–`H3`：H∞ 次優性的三個等價刻面 |
| `theorem_loop_transform` | R25-27 | `loop_transform_shift` | 定理 `LT1`–`LT2`：迴圈變換的三個不變量 |
| `theorem_small_gain` | R25-27 | `l2_interconnect_gain` | 定理 `SG1`–`SG3`：非線性 L₂ 小增益的三個推論 |
| `ctl_sat` | R28-30 | `ctl_sat_forall`, `graph_new`, `graph_pre_mask`, `graph_pre_universal_mask` | CTL 求值（狀態集合語義）：回傳滿足 `f` 的狀態遮罩 |
| `ctl_sat_forall` | R28-30 | `ctl_sat`, `graph_new`, `graph_pre_universal_mask` | A 量化的求值（`AX/AF/AG/AU`）：所有路徑都要滿足； `AF` 用「最大不動點 + pre_∀」，`AG` 用「最大不動點」，`AU` 用  |
| `graph_new` | R28-30 | — | 全狀態遮罩（`n ≤ 64`） |
| `graph_pre_mask` | R28-30 | — | `pre_∃(S)`：存在一條轉移進入 `S` 的狀態集合（RoB `graph_pre` 的封裝） |
| `graph_pre_universal_mask` | R28-30 | — | `pre_∀(S)`：所有後繼都落在 `S` 的狀態集合（全稱前驅，CTL 的 `AX`） |
| `kripke_trace` | R28-30 | — | 由 Kripke 產出一條具體軌跡（給定起始狀態、依 BFS-可達性優先的確定性策略） |
| `ltl_eval` | R28-30 | `ltl_eval_at` | LTL 求值（沿單一軌跡，`path[k]` 為第 k 步狀態，含環時自行截斷） |
| `ltl_eval_at` | R28-30 | — | 位置 `t` 上的 LTL 求值（遞迴；有界視域） |
| `new` | R28-30 | — | 建構（檢查維度） |
| `stl_tolerance` | R28-30 | — | 由 STL 導出的新算法：最大可容忍擾動（sensitivity） |
| `theorem_ltl_ctl` | R28-30 | `ctl_sat`, `fail`, `graph_new`, `graph_pre_universal_mask` +2 | 定理 `T1`–`T2`：LTL 與 CTL 的表達力關係 |
| `theorem_stl` | R28-30 | `fail`, `uniform` | 定理 `T3`–`T4`：STL 的定量語義（RoB 實作） |
| `theorem_stl_tolerance` | R28-30 | `fail`, `stl_tolerance`, `uniform` | 定理 `T5`：STL 靈敏度的可加性與界限 * `ε*(φ) = ρ(φ; sig)` 對「純閾值 + Always/Eventually」公式恰等於 |
| `atan2_approx` | R31-38 | — | `atan2(y, x)`（標準庫無 @math.atan2 時的兩參數版本，回傳 (−π, π]） |
| `bkwd_reach_bs` | R31-38 | — | 名詞 35：後向可達集（`Pre(X) = {x : f(x) ∈ X}` 的離散近似） 有限狀態：`Pre(S) = ⋃_u cpre_u(S)`，走 |
| `center` | R31-38 | — | 盒子中心 |
| `contains` | R31-38 | — | 點是否在盒內 |
| `controllability_matrix` | R31-38 | — | 名詞 36：可控性與可達域 * 線性系統：Kalman 可控性矩陣 `C = [B, AB, …, A^{n−1}B]`，`rank C = n ⟺ 可 |
| `forward_reach_linear` | R31-38 | — | 名詞 34：有限時間前向可達集 * 線性系統：`Reach_k = ⊕_{i<k} A^i (X₀ ⊕ 膨脹源)`，用 RoB `zono_flowpi |
| `forward_reach_nonlinear` | R31-38 | `center`, `mat_vec`, `radii` | 非線性前向可達集（以「中心軌跡 + 誤差盒」的一階 Taylor 模型），回傳每步的 `Box` |
| `hj_profile` | R31-38 | — | 名詞 32：Hamilton–Jacobi 可達集（半 Lagrangian 上風格式） |
| `hj_reach_1d` | R31-38 | `hj_profile`, `hj_stats` | 名詞 32 的演算法入口：算 `(可達集長度, 是否觸及不安全集)` |
| `hj_stats` | R31-38 | — | 由剖面統計「可達集長度」與「是否觸及不安全區間」 |
| `inductive_invariant_holds` | R31-38 | `step` | 名詞 37：歸納不變量（`I ⊆ S`、`x₀ ∈ I`、`Post(I) ⊆ I`） 走 RoB `inv_check_step`（樣本上檢查 `P( |
| `linear` | R31-38 | `mat_vec` | 線性系統 `ẋ = Ax + Bu` 的建構子（Jacobian 為常數 A） |
| `radii` | R31-38 | — | 盒子半徑 |
| `rank_numeric` | R31-38 | — | 數值秩（以列主元的高斯消去 + 容差判定） |
| `support_box` | R31-38 | — | 名詞 33：支援函數 `h_K(ℓ) = sup_{x∈K} ℓᵀx`（Zonotope / 盒 / 多面體通吃） |
| `support_polytope` | R31-38 | — | 多面體（`Ax ≤ b`）的支援函數：以 RoB `polytope_pgd_min` 解 `min cᵀx`（`c = −ℓ`，`Q = 0`， 即純 |
| `support_zono` | R31-38 | — | Zonotope 的支援函數（閉式）：`ℓᵀc + Σ_j ／ℓᵀg_j／` |
| `theorem_controllability` | R31-38 | `controllability_matrix`, `mat_vec`, `rank_numeric`, `uniform` | 定理 `CT1`–`CT3`：可控性的三個等價刻面 |
| `theorem_forward_backward` | R31-38 | `bkwd_reach_bs`, `fail`, `radii`, `rand_int` +1 | 定理 `FW1`–`FW2` / `BW1`：前向與後向的可達性對偶 |
| `theorem_hj` | R31-38 | `hj_profile`, `hj_stats` | 定理 `HJ1`–`HJ2`：HJ 可達集的兩個可算事實 |
| `theorem_inductive_invariant` | R31-38 | `inductive_invariant_holds`, `rand_int` | 定理 `IN1`–`IN2`：歸納不變量的三種「強度」 |
| `theorem_support_function` | R31-38 | `support_box`, `support_zono`, `uniform`, `zono_to_box` | 定理 `SF1`–`SF3`：支援函數是集合的「完整座標」 |
| `theorem_zonotope` | R31-38 | `contains`, `mat_vec`, `uniform`, `zono_area_2d` +1 | 名詞 31 的定理 `Z1`–`Z3`：Zonotope 集合傳播的三個結構定理 |
| `volume` | R31-38 | — | 盒子的體積（Lebesgue 測度） |
| `zono_area_2d` | R31-38 | `atan2_approx` | Zonotope 的真實面積（2 維）：把 `2ᵖ` 個生成元組合依「極角排序」串成邊界多邊形， 以鞋帶公式求面積 —— 這正是 `c + Σ(−1,1 |
| `zono_from_box` | R31-38 | `center`, `radii` | 以「中心 + 生成元」造 Zonotope（走 RoB `zono_new`） |
| `zono_to_box` | R31-38 | — | Zonotope 的區間包絡（走 RoB `zono_interval_hull`）轉回 `Box` |
| `nagumo_check` | R38-39 | — | 名詞 38：前向不變集（Nagumo 判準） 對多面體 `S = {x : aᵢᵀx ≤ bᵢ}`，`S` 前向不變 ⟺ 對每個「作用中的約束」（`aᵢ |
| `theorem_control_invariant` | R38-39 | `fail`, `popcount`, `viability_kernel` | 定理 `CI1`–`CI3`：控制不變性的三個結構性結論 |
| `theorem_forward_invariant` | R38-39 | `fail`, `nagumo_check`, `uniform` | 定理 `FI1`–`FI2`：Nagumo 條件是必要且充分的 |
| `viability_kernel` | R38-39 | — | 名詞 39：控制不變集（viability kernel） 離散化：把 `S` 切成 `n×n` 網格，每個格點可選 4 個控制 `(±1, ±1)`  |
| `global_lipschitz` | R40-42 | — | 全域 Lipschitz 常數（數值上界）：`max_{‖v‖=1, x∈samples} ‖J(x)v‖`，用 RoB `spectral_norm` |
| `local_lipschitz` | R40-42 | `uniform` | 名詞 41：局部 Lipschitz 條件 在球 `B(x₀, r)` 上的常數 `L_B = sup_{x∈B} ‖J(x)‖`；隨 `r -> 0`  |
| `one_sided_lipschitz` | R40-42 | — | 單側 Lipschitz 常數（數值）：`max_{x≠y} ⟨f(x)−f(y), x−y⟩ / ‖x−y‖²`（樣本最大值，可為負） |
| `scalar_one_sided` | R40-42 | — | 純量函式的單側 Lipschitz 常數：`sup_{x≠y} (f(x)−f(y))/(x−y)`（在 `[lo, hi]` 上用細網格逼近） |
| `theorem_lipschitz` | R40-42 | `global_lipschitz`, `one_sided_lipschitz`, `scalar_one_sided`, `uniform` +1 | 定理 `LP1`–`LP4`：Lipschitz 的譜結構 |
| `verify_lipschitz_pairs` | R40-42 | — | 名詞 40 的驗證：以 RoB `lip_verify_pair` 對「函式在兩點上的實際比值」逐對檢查 `／f(x)−f(y)／ ≤ L／x−y／`， |
| `conditional_coverage` | R43-45 | `interval_cover` | 名詞 44：條件覆蓋率（依 `x` 分層，每層用自己的 quantile） 對每個 stratum `k`，用該層自己的分數做 quantile，再量測 |
| `interval_cover` | R43-45 | — | 單點預測集：`C(x) = [ŷ − q, ŷ + q]`（對稱 conformal） |
| `marginal_coverage` | R43-45 | `interval_cover` | 名詞 43：邊際覆蓋率（有限樣本保證） 給 n 個校準點與 `α`，`q̂ = conformal_quantile(scores, α)`（RoB 內 |
| `selective_risk_bound` | R43-45 | — | 名詞 45：選擇性風險界限 給定信心分數 `conf` 與閾值 `τ`，`g(x) = accept if conf ≥ τ`； 風險 `R(g) =  |
| `sorted_copy` | R43-45 | — | 升冪排序副本（插入排序，`n ≤ 512` 足夠；避免依賴可變/不可變排序 API 差異） |
| `stratum_coverage` | R43-45 | `interval_cover` | 給定單一 `q`（全域 quantile）時的分層覆蓋，回傳 `(最小層覆蓋, 最大層覆蓋, 落差)` |
| `theorem_risk_coverage` | R43-45 | `conditional_coverage`, `fail`, `interval_cover`, `marginal_coverage` +5 | 定理 `RC1`–`RC4`：覆蓋率的三層資訊階梯 |
| `add` | 報表 | — | — |
| `bb1` | 報表 | `from_tuples` | 1 狀態 BB：A: 0->1RH |
| `bb2` | 報表 | `from_tuples` | 2 狀態 BB（6 步） |
| `cert_row` | 報表 | — | 單條憑證 -> 表格列（`table_theorems` 與擴充層共用，消除重複碼） |
| `extension_theorems` | 報表 | `theorem_clf`, `theorem_clf_sampled`, `theorem_cmi_identities`, `theorem_ecbf` +12 | 擴充層（名詞 16–30）：一鍵彙總全部新定理 |
| `extension_theorems3` | 報表 | `theorem_control_invariant`, `theorem_controllability`, `theorem_forward_backward`, `theorem_forward_invariant` +6 | 擴充層（名詞 31–45）：可達性／不變量／Lipschitz／風險 |
| `fmt_b4` | 報表 | — | B₄ 的單字元代號 |
| `render` | 報表 | — | — |
| `render_plain` | 報表 | — | 純文字（等寬欄寬）表格 |
| `render_report` | 報表 | `cert_row`, `extension_theorems`, `extension_theorems3`, `render` +11 | 完整報告（Markdown），由 CLI 印出 |
| `suite_stats` | 報表 | `extension_theorems`, `extension_theorems3`, `table_theorems` | 供 CLI 計時用：回傳 (通過數, 總數) |
| `table_busy_beaver` | 報表 | `run_bounded` | Busy Beaver 與停機問題數值表 |
| `table_entropy_scan` | 報表 | `dfz_family`, `ingleton_diff`, `region_scan` | 熵域掃描：DFZ 四原子族的 Ingleton 分數 |
| `table_extension` | 報表 | `extension_theorems`, `table_extension_fn` | 擴充層表格（16 條新定理，全部由執行產生） |
| `table_extension3` | 報表 | `extension_theorems3`, `table_extension_fn` | 名詞 31–45 的定理表 |
| `table_extension_fn` | 報表 | `cert_row` | 把 `(標籤, 憑證)` 清單攤成表格（16 條與 15 條共用，避免重複碼） |
| `table_feasibility` | 報表 | `farkas_search`, `pocs_project` | 約束可行集（POCS / Farkas） |
| `table_kernel` | 報表 | `controlled_invariant_kernel`, `kernel_stats` | 控制不變核的網格剖面（大小 / 迭代 / 極大性） |
| `table_logic` | 報表 | `fmt_b4`, `fmt_k3`, `kand`, `kimplies` +5 | 三值/四值真值表（K₃ 與 B₄ 並列） |
| `table_pareto` | 報表 | `design_pareto` | 帕累托前緣 |
| `table_reach_accuracy` | 報表 | `hybrid_reach_hull`, `step` | 可達性抽象精度表（區間抽象 vs 精確模擬） |
| `table_theorems` | 報表 | `b4_theorem_suite`, `entropy_theorem_suite`, `halting_theorem_suite`, `hybrid_theorem_suite` +5 | 定理總表（全部由執行產生） |
| `requirements` | 名詞表 | — | 四十五個數學名詞總表（靜態定義；實測數值見 `table_theorems`） |
| `table_requirements` | 名詞表 | `requirements` | 名詞總表（Markdown） |
