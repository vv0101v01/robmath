# 函式與方法總表（自動掃描自 `mbt/*.mbt`）

共 **1854** 個公開函式／方法（由純 MoonBit 工具 `moon run tools` 自動生成）。

| # | 函式 / 方法 | 所屬模組 | 呼叫的本專案函式 | 用途摘要 |
|---:|---|---|---|---|
| 1 | `is_finite` | 核心 (`r_core.mbt`) | — | 是否為有限浮點（以 `x - x == 0` 判斷，避免依賴特定 core 版本 API） |
| 2 | `safe_log2` | 核心 (`r_core.mbt`) | — | 安全 log2：p <= 0 一律回 0（熵的 0 log 0 = 0 慣例），非有限值回 0 |
| 3 | `is_nan` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 4 | `clamp` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 5 | `near` | 核心 (`r_core.mbt`) | — | 近似相等（絕對 + 相對混合容差） |
| 6 | `fmt_fixed` | 核心 (`r_core.mbt`) | — | 固定小數位格式化（不依賴 printf；四捨五入，支援負數與 digits = 0） |
| 7 | `pad` | 核心 (`r_core.mbt`) | — | 寬度固定的字串補白（表格排版用） |
| 8 | `pad_left` | 核心 (`r_core.mbt`) | — | 左補白（數值欄位右對齊） |
| 9 | `Cert::ok` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 10 | `Cert::with_slack` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 11 | `Cert::fail` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 12 | `cert_and` | 核心 (`r_core.mbt`) | — | 憑證串接：全部成立才算成立；slack 取最小（最緊的瓶頸） |
| 13 | `Cert::line` | 核心 (`r_core.mbt`) | — | 憑證轉單行報表（表格用） |
| 14 | `Rng::new` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 15 | `Rng::next_u64` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 16 | `Rng::next_double` | 核心 (`r_core.mbt`) | — | [0,1) 均勻分布 |
| 17 | `Rng::uniform` | 核心 (`r_core.mbt`) | — | [lo, hi) 均勻分布 |
| 18 | `Rng::normal` | 核心 (`r_core.mbt`) | — | 標準常態（Box–Muller，一階結果即可；測試僅需統計性質） |
| 19 | `Rng::rand_int` | 核心 (`r_core.mbt`) | — | 從整數 [0, n) 抽樣 |
| 20 | `popcount` | 核心 (`r_core.mbt`) | — | 位元計數（UInt64）：`popcount`。放在核心層是因為名詞 37（k-歸納）與 |
| 21 | `SumEv::from_atoms` | 核心 (`r_core.mbt`) | — | 由 n 個離散變數的原子權重建構子集熵向量。 |
| 22 | `SumEv::from_bits` | 核心 (`r_core.mbt`) | `from_atoms` | 由「位元字串列表 + 權重」建構（方便寫測試與教學） |
| 23 | `SumEv::entropy` | 核心 (`r_core.mbt`) | — | H(X_mask) |
| 24 | `SumEv::cond_entropy` | 核心 (`r_core.mbt`) | — | [REQ-07] H(X_A ｜ X_B) = H(A ∪ B) - H(B)（Shannon 條件熵，Shannon 單位） |
| 25 | `SumEv::chain_residual` | 核心 (`r_core.mbt`) | — | [REQ-08] 鏈式法則殘差：H(X_A, X_B) - [H(X_A) + H(X_B ｜ X_A)]，應恆為 0 |
| 26 | `SumEv::chain_residual3` | 核心 (`r_core.mbt`) | — | [REQ-08] 三元鏈式分解殘差：H(A,B,C) = H(A) + H(B｜A) + H(C｜A,B) |
| 27 | `SumEv::mutual_info` | 核心 (`r_core.mbt`) | — | 互資訊 I(X_A; X_B) = H(A) + H(B) - H(A ∪ B)（可能因浮點略負，夾回 0） |
| 28 | `SumEv::cond_mutual_info` | 核心 (`r_core.mbt`) | — | 條件互資訊 I(X_A; X_B ｜ X_C) |
| 29 | `SumEv::triple_mi` | 核心 (`r_core.mbt`) | — | 三元互動資訊 I(A;B;C) = H(A)+H(B)+H(C)-H(AB)-H(AC)-H(BC)+H(ABC) |
| 30 | `SumEv::ingleton_diff` | 核心 (`r_core.mbt`) | — | [REQ-12] Ingleton 差 d(A,B,C,D) = I(A;B｜C) + I(A;B｜D) + I(C;D) - I(A;B)。 |
| 31 | `SumEv::ingleton_score` | 核心 (`r_core.mbt`) | — | Ingleton 分數（Dougherty 等定義）：d / H(ABCD)，用於比較不同分布的「違反強度」 |
| 32 | `SumEv::zhang_yeung_slack` | 核心 (`r_core.mbt`) | — | [REQ-12] Zhang–Yeung 非 Shannon 型不等式裕度： |
| 33 | `SumEv::convex_mix` | 核心 (`r_core.mbt`) | — | 時間共享（time-sharing）凸組合：熵域是凸錐，故 h_λ = λh₁ + (1−λ)h₂ 亦為（幾乎）熵向量。 |
| 34 | `SumEv::dist_l1` | 核心 (`r_core.mbt`) | — | 熵向量的 L1 距離（用於「凸組合 / 時間共享」等定理的數值驗證） |
| 35 | `SumEv::lin_form` | 核心 (`r_core.mbt`) | — | 以線性權重向量內積熵向量：sum_mask alpha[mask] * h[mask] |
| 36 | `bigint_isqrt` | 核心 (`r_core.mbt`) | — | BigInt 整數平方根（牛頓迭代，向下取整）。 |
| 37 | `K3::to_b4` | 01 Kleene (`r_kleene.mbt`) | — | K₃ → B₄ 嵌入（K₃ 的 B 在 K₃ 中不合法，但型別上保留以便與 B₄ 共用編碼） |
| 38 | `B4::to_k3` | 01 Kleene (`r_kleene.mbt`) | — | B₄ → K₃：B（矛盾）投影為 U（未知）——「一致化投影」，是 B₄ 上的保守近似 |
| 39 | `K3::encode` | 01 Kleene (`r_kleene.mbt`) | — | （見同檔定理或型別說明） |
| 40 | `K3::decode` | 01 Kleene (`r_kleene.mbt`) | — | （見同檔定理或型別說明） |
| 41 | `K3::new` | 01 Kleene (`r_kleene.mbt`) | — | 建構並寫入 R1（與 RoB `@rt.trit_new` 相同暫存器語義） |
| 42 | `of_bool` | 01 Kleene (`r_kleene.mbt`) | — | 從古典布林提升：true ↦ T，false ↦ F |
| 43 | `K3::to_bool` | 01 Kleene (`r_kleene.mbt`) | — | 降回布林：只接受 T/F；U 以 `strict = true` 拒絕（回 None），否則回 None |
| 44 | `K3::knot` | 01 Kleene (`r_kleene.mbt`) | `to_k3` | 弱否認（weak negation, Kleene）：¬x |
| 45 | `K3::kand` | 01 Kleene (`r_kleene.mbt`) | `to_k3` | 強合取（min）：x ∧ y（委派 B₄，見 B4.4 子格封閉性） |
| 46 | `K3::kor` | 01 Kleene (`r_kleene.mbt`) | `to_k3` | 強析取（max）：x ∨ y（委派 B₄） |
| 47 | `K3::kimplies` | 01 Kleene (`r_kleene.mbt`) | — | Kleene 蘊涵 x → y ≡ ¬x ∨ y（K₃ 的標準定義） |
| 48 | `K3::kiff` | 01 Kleene (`r_kleene.mbt`) | — | 等價 x ↔ y ≡ (x → y) ∧ (y → x) |
| 49 | `K3::le` | 01 Kleene (`r_kleene.mbt`) | — | 資訊序（truth order ⊑）：U ⊑ T ⊑ B、U ⊑ F ⊑ B。 |
| 50 | `theorem_involution` | 01 Kleene (`r_kleene.mbt`) | — | K3.1 對合定理：¬¬x = x（對全部三值列舉驗證） |
| 51 | `theorem_de_morgan` | 01 Kleene (`r_kleene.mbt`) | — | K3.2 De Morgan 定理：¬(x ∧ y) = ¬x ∨ ¬y 且 ¬(x ∨ y) = ¬x ∧ ¬y |
| 52 | `theorem_distributive` | 01 Kleene (`r_kleene.mbt`) | — | K3.3 分配律：x ∧ (y ∨ z) = (x ∧ y) ∨ (x ∧ z) |
| 53 | `theorem_excluded_middle` | 01 Kleene (`r_kleene.mbt`) | — | K3.4 排中律失效：x ∨ ¬x = U 當 x = U；= T 當 x ∈ {T,F}。 |
| 54 | `theorem_monotone` | 01 Kleene (`r_kleene.mbt`) | — | K3.5 單調性：x ⊑ y ⇒ (x ∧ z) ⊑ (y ∧ z) 與 (x ∨ z) ⊑ (y ∨ z) |
| 55 | `k3_fold` | 01 Kleene (`r_kleene.mbt`) | — | 三值向量的水平摺疊（forall = 合取、exists = 析取）。 |
| 56 | `theorem_fold_split` | 01 Kleene (`r_kleene.mbt`) | `k3_fold` | K3.6 摺疊的么半群定理：合取摺疊具結合律與單位元 T； |
| 57 | `theorem_classical_embedding` | 01 Kleene (`r_kleene.mbt`) | `of_bool` | K3.7 古典嵌入定理：把 T/F 解讀為 Bool 後，∧/∨/¬ 與古典邏輯一致。 |
| 58 | `k3_gate` | 01 Kleene (`r_kleene.mbt`) | — | 三值路由閘門：T/F/U 各路由一路，B 矛盾態拒絕（回 Err）。 |
| 59 | `K3::to_rt` | 01 Kleene (`r_kleene.mbt`) | — | 與 RoB 執行期互轉：K₃ → @rt.Trit（同編碼，零轉換成本語義） |
| 60 | `of_rt` | 01 Kleene (`r_kleene.mbt`) | — | @rt.Trit → K₃ |
| 61 | `cross_check_rt` | 01 Kleene (`r_kleene.mbt`) | `of_rt` | K3.10 與 RoB 執行期的等價性（限定於閉合域）： |
| 62 | `theorem_closure_domain` | 01 Kleene (`r_kleene.mbt`) | `of_rt` | K3.9 閉合域與雙實作差異定理： |
| 63 | `theorem_iff_consistency` | 01 Kleene (`r_kleene.mbt`) | — | K3.8 等價的一致性（Kleene 等價 = 「值相等」的弱形式）： |
| 64 | `k3_theorem_suite` | 01 Kleene (`r_kleene.mbt`) | `theorem_involution`, `theorem_de_morgan`, `theorem_distributive`, `theorem_excluded_middle`, `theorem_monotone`, `theorem_fold_split` +… | 一次跑完 K₃ 全部定理，回傳清單（報表用） |
| 65 | `fmt_k3` | 01 Kleene (`r_kleene.mbt`) | — | K₃ 的單字元代號（CLI 輸出與報告表格用） |
| 66 | `L3::of` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | （見同檔定理或型別說明） |
| 67 | `L3::f` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | （見同檔定理或型別說明） |
| 68 | `L3::u` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | （見同檔定理或型別說明） |
| 69 | `L3::t` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | （見同檔定理或型別說明） |
| 70 | `L3::of_k3` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `f`, `u`, `t` | 從 K₃ 映射到 Ł₃：F↦0、U↦½、T↦1（B 無對應 ⇒ Err） |
| 71 | `L3::to_k3` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | 三值化（以 ½ 為界）：> ⅔ ⇒ T、< ⅓ ⇒ F、否則 U（用於從連續結果取回三值） |
| 72 | `luka_tnorm` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | 強合取（Łukasiewicz t-norm）：x ⊙ y = max(0, x + y − 1) |
| 73 | `luka_and_min` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | 弱合取（min）：Ł₃ 的另一個合取（Kleene 式） |
| 74 | `luka_or` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | 析取（max） |
| 75 | `luka_not` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | 否定 ¬x = 1 − x |
| 76 | `luka_implies` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | — | 蘊涵（residuum）x → y = min(1, 1 − x + y) |
| 77 | `luka_iff` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_implies`, `luka_tnorm` | 雙條件（x → y) ⊙ (y → x) |
| 78 | `theorem_residuation` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_tnorm`, `luka_implies` | L1 伴隨（residuation）定理：x ⊙ y ≤ z ⟺ y ≤ (x → z)，在 [0,1]² × [0,1] 網格上全枚舉 |
| 79 | `theorem_tnorm_monoid` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_tnorm` | L2 t-norm 么半群定理：⊙ 交換、結合、單位元 1、零化元 0 |
| 80 | `theorem_maximality` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_implies`, `luka_tnorm` | L3 前伴隨的最大性：x → y 是使 x ⊙ z ≤ y 的最大 z |
| 81 | `theorem_double_negation` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_not` | L4 對合定理：¬¬x = x |
| 82 | `theorem_excluded_middle_degree` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_or`, `luka_not` | L5 排中律以程度成立：x ∨ ¬x = max(x, 1−x) ≥ ½（僅在 x ∈ {0,1} 時等於 1） |
| 83 | `theorem_k3_vs_l3` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_tnorm`, `luka_or`, `luka_iff`, `luka_and_min` | L6 與 Kleene 的差異定理：在三值 {0,½,1} 上， |
| 84 | `theorem_discretization_closed` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `fail`, `luka_tnorm`, `luka_implies` | L7 連續化定理：把 [0,1] 切成 n 等份，對 n = 2 得到經典三值 Ł₃； |
| 85 | `cross_check_rt_luka` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_implies` | 與 RoB 執行期的一致性（差異測試）：robmath 的 `luka_implies` 與 |
| 86 | `l3_truth_table` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_and_min`, `luka_tnorm`, `luka_or`, `luka_implies` | （見同檔定理或型別說明） |
| 87 | `luka_theorem_suite` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `theorem_residuation`, `theorem_tnorm_monoid`, `theorem_maximality`, `theorem_double_negation`, `theorem_excluded_middle_degree`, `theorem_k3_vs_l3` +… | Łukasiewicz 定理套件 |
| 88 | `B4::encode` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 89 | `B4::decode` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 90 | `B4::pos` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 91 | `B4::neg` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 92 | `B4::new` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 93 | `B4::knot` | 03 Belnap (`r_belnap.mbt`) | `decode` | 四值否定（De Morgan 否定）：交換 pos / neg |
| 94 | `B4::kand` | 03 Belnap (`r_belnap.mbt`) | `decode` | 真值序合取（meet_t） |
| 95 | `B4::kor` | 03 Belnap (`r_belnap.mbt`) | `decode` | 真值序析取（join_t） |
| 96 | `B4::kimplies` | 03 Belnap (`r_belnap.mbt`) | — | 蘊涵 x → y ≡ ¬x ∨ y（B₄ 的 material implication） |
| 97 | `B4::oplus` | 03 Belnap (`r_belnap.mbt`) | `decode` | 知識序併集 ⊕：證據取聯集（consensus / 累積觀測） |
| 98 | `B4::otimes` | 03 Belnap (`r_belnap.mbt`) | `decode` | 知識序交集 ⊗：只保留一致證據（gullibility / 交叉確認） |
| 99 | `B4::le_t` | 03 Belnap (`r_belnap.mbt`) | — | 真值序 ≤_t |
| 100 | `B4::le_k` | 03 Belnap (`r_belnap.mbt`) | — | 知識序 ≤_k（證據包含） |
| 101 | `B4::info_rank` | 03 Belnap (`r_belnap.mbt`) | — | 知識序高度（到 U 的距離）：0,1,2 —— 有限鏈長度見證 |
| 102 | `theorem_truth_lattice` | 03 Belnap (`r_belnap.mbt`) | — | B4.1a 分配格：(B₄,∧,∨) 滿足交換、結合、吸收、分配（4³ = 64 組全枚舉） |
| 103 | `theorem_knowledge_lattice` | 03 Belnap (`r_belnap.mbt`) | — | B4.1b 知識格：(B₄,⊕,⊗) 亦為分配格 —— 同一位元平面上的第二個格結構 |
| 104 | `theorem_de_morgan_b4` | 03 Belnap (`r_belnap.mbt`) | — | B4.2 De Morgan + 對合：¬ 保 ≤_k（pos/neg 皆被交換後次序一致）， |
| 105 | `theorem_interlacing` | 03 Belnap (`r_belnap.mbt`) | — | B4.3 交錯性：∧ 對 ≤_k 單調、⊕ 對 ≤_t 單調 —— 雙格的「黏合」性質 |
| 106 | `theorem_k3_sublattice` | 03 Belnap (`r_belnap.mbt`) | — | B4.4 K₃ ⊂ B₄：去掉 B 後封閉於 ∧/∨/¬ |
| 107 | `theorem_accumulation_converges` | 03 Belnap (`r_belnap.mbt`) | — | B4.5 證據累積收斂：對任意起始值與任意輸入序列， |
| 108 | `theorem_chain_length` | 03 Belnap (`r_belnap.mbt`) | — | B4.6 知識序鏈長 ≤ 3：U ⊑ F,T ⊑ B（任何 ≤_k 上升鏈長度 ≤ 3） |
| 109 | `theorem_projection` | 03 Belnap (`r_belnap.mbt`) | `to_k3` | B4.7 保守投影 τ : B₄ → K₃（B ↦ U）。 |
| 110 | `b4_theorem_suite` | 03 Belnap (`r_belnap.mbt`) | `theorem_truth_lattice`, `theorem_knowledge_lattice`, `theorem_de_morgan_b4`, `theorem_interlacing`, `theorem_k3_sublattice`, `theorem_accumulation_converges` +… | B₄ 全部定理套件 |
| 111 | `b4_vote` | 03 Belnap (`r_belnap.mbt`) | — | 四值「多數表決」：把 n 個觀測以 ⊕ 累積後做知識投影。 |
| 112 | `theorem_vote_monotone` | 03 Belnap (`r_belnap.mbt`) | `b4_vote` | 衍生定理（投票單調性）：增加觀測只會使知識序上升，永不倒退 |
| 113 | `Hybrid::new` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-04/05/06] 構造混成系統（守衛需嚴格遞增，模式數 = 守衛數 + 1） |
| 114 | `Hybrid::mode_of` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-06] 模式選擇律（state-feedback switching law）：守衛帶間距 = 模式 |
| 115 | `Hybrid::flow_step` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-04] 在固定模式下演化一步（連續流之離散化）：x⁺ = a_m x + b_m |
| 116 | `Hybrid::step` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-05] 離散跳變映射（jump map）：流一步 + 依守衛重選模式， |
| 117 | `switch_control_law` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-06] 受控切換（controlled switching）：外部命令 mode_cmd 與最小駐留時間 dwell_min |
| 118 | `Hybrid::simulate` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 模擬 n 步，回傳軌跡 [(state, mode)] |
| 119 | `Hybrid::analyze` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 軌跡分析（不含列印，方便測試） |
| 120 | `theorem_flow_semigroup` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `with_slack` | H1 流么半群定理：對模式 (a,b)，φ_t 以「t 步」表示， |
| 121 | `theorem_scaling_commutes` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `with_slack` | H2 縮放交換律：把「大步 m」細分為 k 小步後，終點與一次性大步一致 |
| 122 | `theorem_dwell_bounded_switching` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `switch_control_law` | H3 駐留時間 ⇒ 切換次數上界：任何滿足 dwell ≥ d_min 的軌跡， |
| 123 | `theorem_switching_partition` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | H4 模式為狀態的階梯函數：mode_of 在守衛之外為常數，於守衛處恰跳一階。 |
| 124 | `theorem_bounded_or_escape` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | H6 收斂/逃逸二分：若所有模式 ｜a_m｜ ≤ 1 且 ｜b_m｜ 有界，則軌跡有界； |
| 125 | `Hybrid::hybrid_post_interval` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 1 維區間可達上近似：J⁺ = hull( ⋃_m (a_m·J + b_m) ) ∪ (守衛落在 J 內者) |
| 126 | `Hybrid::hybrid_reach_hull` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `hybrid_post_interval` | H7 可達集上近似（不動點迭代）：反覆 J ← hull(J, post(J)) 直到收斂或燃料耗盡。 |
| 127 | `theorem_reach_not_monotone` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `step`, `hybrid_post_interval` | H8 抽象間隙定理：逐點後繼映射 step: S → S 不是單調的 |
| 128 | `WaterTank::new` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | （見同檔定理或型別說明） |
| 129 | `WaterTank::control` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-06] 滯環控制律（離散安全版）：回傳 (泵開關 σ, 下一水位)。 |
| 130 | `WaterTank::simulate` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 模擬水位控制 n 步 |
| 131 | `tank_invariance` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | H5 正不變性（Nagumo）：以 RoB 的 `@rt.nagumo_pos_inv` 在區間 [low, high] |
| 132 | `theorem_discrete_overshoot` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | H5' 離散取樣的可不變性條件：以 300 組隨機 (dt·inflow, high-low) 組合， |
| 133 | `theorem_bounded_horizon_gap` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | H9 有限步可達 ≠ 可達（Zhang 型）：取 x⁺ = x + 1/(x+2) 這類「每步變小但總和發散」的 |
| 134 | `doubling_map` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 離散跳變映射（[REQ-05] 的純離散面）：倍角映射 x ↦ (2x) mod 1 |
| 135 | `iterate_map` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `f` | （見同檔定理或型別說明） |
| 136 | `lyapunov_estimate` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `f` | 數值 Lyapunov 指數估計（用相鄰軌道分離率，renormalize 每步） |
| 137 | `theorem_chaos_vs_contraction` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `lyapunov_estimate` | H10 混沌見證：倍角映射的 Lyapunov 指數 ≈ ln 2；反之收縮映射 ≈ ln 0.5。 |
| 138 | `hybrid_theorem_suite` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `theorem_flow_semigroup`, `theorem_scaling_commutes`, `theorem_dwell_bounded_switching`, `theorem_switching_partition`, `theorem_bounded_or_escape`, `theorem_reach_not_monotone` +… | 混成系統全部定理性質套件 |
| 139 | `joint_transpose` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | — | [REQ-07] 條件香農熵 H(X｜Y)、[REQ-08] 熵鏈式法則、 |
| 140 | `cond_entropy_xy` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `cond_entropy`, `joint_transpose` | [REQ-07] H(X｜Y)：以「轉置 + RoB 官方實作」精確計算，避免自寫一份而失去交叉驗證價值 |
| 141 | `cond_entropy_yx` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `cond_entropy` | H(Y｜X)：直接呼叫 RoB（其 nx 為「給定」變數） |
| 142 | `chain_cert` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `cond_entropy_xy`, `cond_entropy_yx`, `mutual_info` | 對任意離散聯合分布計算 E2/E4，全部以 RoB 執行期為基準 |
| 143 | `theorem_cond_entropy_nonneg` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `with_slack` | E1 非負性定理：任意離散聯合分布上 H(X｜Y) ≥ 0 且 H(Y｜X) ≥ 0 |
| 144 | `theorem_chain_rule` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `with_slack` | E2 鏈式法則定理（兩個方向） |
| 145 | `theorem_cond_entropy_symmetry` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `with_slack` | E4 對稱差定理：H(X｜Y) - H(Y｜X) = H(X) - H(Y) |
| 146 | `theorem_conditioning_reduces` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert` | E3 條件化不增熵：H(X｜Y) ≤ H(X) ⟺ I(X;Y) ≥ 0 |
| 147 | `theorem_dpi` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `mutual_info`, `with_slack`, `fail` | E8 資料處理不等式（DPI）：以馬可夫鏈 X → Y → Z 構造三次，驗證 I(X;Z) ≤ I(X;Y) |
| 148 | `gaussian_entropy` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `mat_det_1` | 多維高斯：h = ½ ln((2πe)^n det Σ) |
| 149 | `mat_det_1` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | — | 以高斯消去法算行列式（附部分選主元）；維度上限 4，避免引入大型依賴 |
| 150 | `schur_complement_2x2` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | — | 2×2 分塊 Schur 補：Σ_{X｜Y} = Σ_XX - Σ_XY Σ_YY⁻¹ Σ_YX |
| 151 | `diff_chain_cert` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `schur_complement_2x2`, `gaussian_entropy` | 對 4 維高斯（X 為前 2 維、Y 為後 2 維）計算 E5/E6 |
| 152 | `theorem_diff_chain` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `diff_chain_cert`, `with_slack`, `fail` | E5 差分熵鏈式法則定理 |
| 153 | `theorem_fischer` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `diff_chain_cert`, `with_slack`, `fail` | E6 Fischer 不等式（Hadamard 推廣）：det Σ ≤ det Σ_XX · det Σ_YY |
| 154 | `theorem_diff_entropy_negative` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `gaussian_entropy` | E1' 連續熵可為負：高斯 N(0, σ²) 的 h = ½ ln(2πeσ²) < 0 ⟺ σ² < 1/(2πe)。 |
| 155 | `theorem_linear_transform_shift` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `gaussian_entropy`, `mat_det_1`, `with_slack` | E7 線性變換平移定理：h(AX) = h(X) + ln｜det A｜（以 2 維高斯驗證） |
| 156 | `region_probe` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | — | （見同檔定理或型別說明） |
| 157 | `dfz_family` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `from_atoms` | Dougherty–Freiling–Zeger 四原子分布族（參數 t ∈ [0, 0.5]）： |
| 158 | `theorem_ingleton_not_shannon` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `region_probe`, `fail` | E9 定理：在 t=0.15 的分布上，Shannon 型全成立、Ingleton 為負 |
| 159 | `region_scan` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family` | E10 熵域「非多面體」的計算呈現（Matúš 2007）： |
| 160 | `region_min_score` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `region_scan` | 掃描中最小的 Ingleton 分數（(t*, score*)） |
| 161 | `theorem_entropy_region_convex` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `fail`, `from_atoms`, `region_probe` | E11 熵域凸性定理：λh₁ + (1−λ)h₂ 仍為熵向量（時間共享）， |
| 162 | `theorem_triple_interaction_negative` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `from_atoms`, `fail` | E12 三元互動資訊可為負：I(A;B;C) = H(A)+H(B)+H(C)−H(AB)−H(AC)−H(BC)+H(ABC)。 |
| 163 | `theorem_entropy_metric` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `fail`, `with_slack` | E13 熵向量的 L1 度量三角不等式：以 3 個分布檢查 d(h₁,h₃) ≤ d(h₁,h₂)+d(h₂,h₃)。 |
| 164 | `theorem_from_bits_equivalence` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `fail`, `from_bits`, `with_slack` | E14 位元原子輸入 API 的正確性：`from_bits` 與 `from_atoms` 必須給出同一個熵向量 |
| 165 | `entropy_theorem_suite` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `theorem_cond_entropy_nonneg`, `theorem_chain_rule`, `theorem_cond_entropy_symmetry`, `theorem_conditioning_reduces`, `theorem_dpi`, `theorem_diff_chain` +… | 熵相關定理套件 |
| 166 | `TM::new` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 167 | `TM::from_tuples` | 10 停機問題 (`r_halting.mbt`) | — | 從可讀的 5 元組陣列建構（便於在報告中並列展示） |
| 168 | `bb3` | 10 停機問題 (`r_halting.mbt`) | `from_tuples` | [D1] BB(3) 冠軍（Radó S 慣例：14 步、6 個 1） |
| 169 | `bb4` | 10 停機問題 (`r_halting.mbt`) | `from_tuples` | [D1] BB(4) 冠軍（Brady 1966）：107 步、13 個 1 |
| 170 | `bb5` | 10 停機問題 (`r_halting.mbt`) | `from_tuples` | [D1] BB(5) 冠軍（Marxen–Buntrock）：47,176,870 步、4098 個 1 |
| 171 | `timer_machine` | 10 停機問題 (`r_halting.mbt`) | `from_tuples` | 「計時器」機器：恰在第 k 步停機（k 個狀態，鏈式前進） |
| 172 | `RunVerdict::to_k3` | 10 停機問題 (`r_halting.mbt`) | — | 核心洞見：停機判定的輸出天然是 K₃ 值，而非布林值。 |
| 173 | `Tape::blank` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 174 | `Tape::at` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 175 | `Tape::grow` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 176 | `Tape::write_head` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 177 | `Tape::ones` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 178 | `TM::config_hash` | 10 停機問題 (`r_halting.mbt`) | — | 配置雜湊（含紙帶內容、磁頭位置、狀態）；用於週期偵測 |
| 179 | `TM::run_bounded` | 10 停機問題 (`r_halting.mbt`) | `blank` | 有界執行（不做週期偵測）：用於 Busy Beaver 驗證等「大步數」場合 |
| 180 | `TM::run_with_cycle` | 10 停機問題 (`r_halting.mbt`) | `blank` | 帶週期偵測的執行：只要配置重複即認證不停機（回傳週期長度）。 |
| 181 | `semi_halt_decide` | 10 停機問題 (`r_halting.mbt`) | — | 半判定器：只回報 T / F（有見證時）與 U（其餘），並在 RoB 的燃料機制下運作。 |
| 182 | `theorem_busy_beaver` | 10 停機問題 (`r_halting.mbt`) | `bb3`, `bb4`, `with_slack`, `fail` | [D1] Busy Beaver 數值定理：以模擬結果核對文獻值 |
| 183 | `theorem_bb5` | 10 停機問題 (`r_halting.mbt`) | `bb5`, `with_slack`, `fail` | [D1+] BB(5) 冠軍：47,176,870 步 —— 首度呼叫實跑 47,176,870 步並快取結果，消除同行程內報表與統計重複重跑 |
| 184 | `theorem_bb_implies_halt_decider` | 10 停機問題 (`r_halting.mbt`) | `timer_machine`, `fail` | [D2] BB 不可計算定理（可執行版）： |
| 185 | `theorem_bounded_decider_fails` | 10 停機問題 (`r_halting.mbt`) | `timer_machine`, `fail` | [D3] 有界判定器必錯定理：對任意燃料 B（1..24）， |
| 186 | `theorem_bb_strictly_increasing` | 10 停機問題 (`r_halting.mbt`) | — | 反鴿籠 / 加速定理：對所有 n，S(n+1) > S(n)（BB 嚴格遞增） |
| 187 | `omega_lower_bound` | 10 停機問題 (`r_halting.mbt`) | `int_pow`, `ceil_log2`, `decode_machine` | [D5] Chaitin Ω 的計算下界： |
| 188 | `int_pow` | 10 停機問題 (`r_halting.mbt`) | — | 整數次方（避免浮點誤差影響枚舉上界） |
| 189 | `ceil_log2` | 10 停機問題 (`r_halting.mbt`) | — | ⌈log₂(x)⌉（x ≥ 1） |
| 190 | `decode_machine` | 10 停機問題 (`r_halting.mbt`) | — | 由編號 e 解碼出 n 狀態機器：第 i 格 = e 的 4(n+1) 進位展開 |
| 191 | `theorem_omega_monotone` | 10 停機問題 (`r_halting.mbt`) | `omega_lower_bound` | [D5] Ω 下界單調定理：L_1 ≤ L_2 ≤ … ≤ 1 |
| 192 | `rice_bridge` | 10 停機問題 (`r_halting.mbt`) | — | [D6] Rice 定理橋接：以 RoB 的 `@rt.rice_overapprox` 把 |
| 193 | `halting_theorem_suite` | 10 停機問題 (`r_halting.mbt`) | `theorem_busy_beaver`, `theorem_bb_implies_halt_decider`, `theorem_bounded_decider_fails`, `theorem_bb_strictly_increasing`, `theorem_omega_monotone`, `rice_bridge` | 停機問題定理套件（不含 D1+ 的 4700 萬步模擬） |
| 194 | `graph_reach_lfp` | 11 混成可達性 (`r_reach.mbt`) | — | [REQ-11] 非線性混成系統可達性不可判定性 |
| 195 | `graph_co_reach` | 11 混成可達性 (`r_reach.mbt`) | — | [R1] 反向可達（能到達 target 的狀態集）：同樣是最大不動點 |
| 196 | `theorem_kleene_fixpoint` | 11 混成可達性 (`r_reach.mbt`) | `graph_reach_lfp` | [R1] 不動點定理認證：對 DAG、有環、自環三種圖，檢查 |
| 197 | `theorem_galois_adjunction` | 11 混成可達性 (`r_reach.mbt`) | `graph_pre_universal` | [R2] 兩個正確的伴隨關係（此處修正了一個常見誤述）： |
| 198 | `graph_pre_universal` | 11 混成可達性 (`r_reach.mbt`) | — | 全稱前驅：pre_∀(Y) = {u ｜ adj[u] ⊆ Y} |
| 199 | `theorem_interval_soundness` | 11 混成可達性 (`r_reach.mbt`) | `hybrid_post_interval` | [R3] 抽象健全性：區間抽象 post# ⊇ post∘γ。 |
| 200 | `theorem_sampling_incomplete` | 11 混成可達性 (`r_reach.mbt`) | — | [R4] 抽樣不完備定理：任意固定取樣步長 dt，都存在「寬度 < dt」的危險窗， |
| 201 | `Minsky::new` | 11 混成可達性 (`r_reach.mbt`) | — | （見同檔定理或型別說明） |
| 202 | `Minsky::step` | 11 混成可達性 (`r_reach.mbt`) | — | 單步：回傳 (下一步狀態, 是否已停機) |
| 203 | `Minsky::run_from` | 11 混成可達性 (`r_reach.mbt`) | — | 由指定初始計數值執行（用於把輸入載入計數器，避免「前導 Inc 使跳躍目標位移」的陷阱） |
| 204 | `Minsky::run` | 11 混成可達性 (`r_reach.mbt`) | — | 有界執行（回傳 (pc, c0, c1, 是否停機, 已跑步數)） |
| 205 | `counter_doubler` | 11 混成可達性 (`r_reach.mbt`) | — | [R5] 不可判定性歸約（建構式）： |
| 206 | `theorem_counter_doubler` | 11 混成可達性 (`r_reach.mbt`) | `counter_doubler` | [R5] 定理：`counter_doubler` 對所有輸入 c0 = k（0..12）皆停機，且 c1 = 2k， |
| 207 | `minsky_cycle_witness` | 11 混成可達性 (`r_reach.mbt`) | — | 計數器機器的不停機見證：`DecJz(0,0)` 在 c0=0 時自跳 ⇒ 無限迴圈， |
| 208 | `theorem_minsky_cycle` | 11 混成可達性 (`r_reach.mbt`) | `minsky_cycle_witness`, `with_slack`, `fail` | [R5] 不可判定性認證：以「自跳迴圈」機器展示週期見證 → 判為 F（不停機） |
| 209 | `theorem_decidable_fragment` | 11 混成可達性 (`r_reach.mbt`) | `graph_reach_lfp` | [R6] 可判定片段：1 維、時間不變、守衛單調 ⇒ 以守衛把狀態軸切成有限格， |
| 210 | `reach_theorem_suite` | 11 混成可達性 (`r_reach.mbt`) | `theorem_kleene_fixpoint`, `theorem_galois_adjunction`, `theorem_interval_soundness`, `theorem_sampling_incomplete`, `theorem_counter_doubler`, `theorem_minsky_cycle` +… | 可達性定理套件（把全部定理一次跑完） |
| 211 | `theorem_cegar_terminates` | 11 混成可達性 (`r_reach.mbt`) | `cegar_loop` | [R7] CEGAR 終止定理：細分只會使抽象更精確，故在有限精度下必終止； |
| 212 | `concrete_counterexample` | 11 混成可達性 (`r_reach.mbt`) | — | CEGAR 骨架（反例導引抽象細化）： |
| 213 | `cegar_loop` | 11 混成可達性 (`r_reach.mbt`) | `hybrid_reach_hull`, `concrete_counterexample` | （見同檔定理或型別說明） |
| 214 | `MultiObjective::eval` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `f` | （見同檔定理或型別說明） |
| 215 | `theorem_feasible_convex` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | [I1] 凸性定理：多面體上的最大違反量 v(x) = max_i (a_iᵀx - b_i) 為凸函數， |
| 216 | `pocs_project` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | [I2] POCS 收斂定理：交替投影到各半空間收斂 ⟺ 交集非空。 |
| 217 | `theorem_pocs` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pocs_project` | [I2] 定理：可行多面體必收斂；不可行多面體必在有限步內停止下降。 |
| 218 | `farkas_search` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | （見同檔定理或型別說明） |
| 219 | `theorem_farkas` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `farkas_search` | [I3] 定理：空集必找到 Farkas 憑證；非空集必找不到（雙向檢查） |
| 220 | `theorem_kkt` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `with_slack`, `fail` | [I4] KKT 充分性：以 RoB `@rt.kkt_verify` 認證「可行 + 梯度 + 互補鬆弛」 |
| 221 | `dominates` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | [P3] 支配關係：z 弱支配 w ⟺ ∀i, z_i ≤ w_i（最小化慣例） |
| 222 | `strictly_dominates` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `dominates` | 嚴格支配（至少一維嚴格小） |
| 223 | `theorem_dominance_partial_order` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `dominates` | [P3] 定理：支配關係具傳遞性與自反性，且反對稱於等價類 ⇒ 偏序 |
| 224 | `pareto_front` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `strictly_dominates` | 由有限點集計算 Pareto 前緣（最小化慣例；O(n²) 支配篩選） |
| 225 | `scalarization_scan` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front` | 以 w ∈ (0,1) 的加權和掃描，標記每個 Pareto 點是否為「支撐點」 |
| 226 | `theorem_weighted_sum_gap` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `scalarization_scan` | [P1] 定理：存在非凸 Pareto 集使加權和法漏掉某些點 |
| 227 | `theorem_pareto_disconnected` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front` | [P2] Pareto 集可不連通：兩團互不支配的點陣，中間由被支配點隔開 |
| 228 | `design_pareto` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front` | [P2'] 多目標目標函數的 Pareto 前緣（連續版）：以加權和掃描 + 支配篩選 |
| 229 | `theorem_pareto_monotone` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front`, `dominates` | [P4] 可行集單調性：P ⊆ P' ⇒ Pareto(P) ⊆ Pareto(P') 的像（以包含檢查） |
| 230 | `GridGame::new` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 建立 2 維網格控制系統（含邊界與動作集） |
| 231 | `GridGame::center_x` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 格中心座標 |
| 232 | `GridGame::center_y` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | （見同檔定理或型別說明） |
| 233 | `GridGame::next_cell` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 一格的 successor 投影到格索引；越界回 -1 |
| 234 | `controlled_invariant_kernel` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | [C1/C2] 最大控制不變核（Tarski 最大不動點） |
| 235 | `kernel_stats` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 計算核的大小與其所佔安全集比例 |
| 236 | `theorem_tarski_kernel` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `controlled_invariant_kernel`, `kernel_stats` | [C1] Tarski 收斂定理：迭代必在 ≤ ｜S｜ 步內穩定，且不動點確為最大控制不變集 |
| 237 | `theorem_safety_equivalence` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `controlled_invariant_kernel` | [C3] 安全性等價：存在安全控制器 ⟺ 初始狀態落在核內。 |
| 238 | `theorem_kernel_matches_tank` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `kernel_stats` | [C4] 一維一致性：水位系統（1 維）的不變核恰為 [low, high]。 |
| 239 | `theorem_barrier_invariance` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `fail` | [C5] 屏障函數 ⇒ 正不變：以 RoB CBF-QP 在安全邊界上求最小修正量， |
| 240 | `theorem_pareto_tradeoff` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `design_pareto`, `strictly_dominates` | [P5] 多目標評估器：以「彈簧-阻尼設計」的兩個目標 |
| 241 | `opt_theorem_suite` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `theorem_feasible_convex`, `theorem_pocs`, `theorem_farkas`, `theorem_kkt`, `theorem_dominance_partial_order`, `theorem_weighted_sum_gap` +… | 最佳化/不變性定理套件 |
| 242 | `kl_vs_mi` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `mutual_info` | 三者共用同一個計算骨架：先用 `SumEv` 把「原子權重」變成子集熵向量， |
| 243 | `theorem_kl_properties` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `fail` | KL 散度的三個基本性質（一次列舉驗完）： |
| 244 | `theorem_cmi_identities` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `from_atoms` | 條件互資訊的三個生死等式（全部可由「熵的加減」直接算出）： |
| 245 | `SumEv::multivar_interaction` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 多變量交互資訊（McGill 1954；容斥形式）。 |
| 246 | `SumEv::pairwise_interaction_avg` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 超過 4 個變數時的折衷：所有三元組交互資訊的平均。 |
| 247 | `SumEv::total_correlation` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 總相關（Watanabe multi-information / total correlation）： |
| 248 | `SumEv::multivar_interaction_cond` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 條件版多變量交互資訊 I(X₁;…;X_n ｜ Z)。 |
| 249 | `binary_entropy` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 二進位熵（教學用的最小單位）：H₂(p) = −p log₂ p − (1−p) log₂(1−p)。 |
| 250 | `theorem_interaction_info` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `from_bits`, `fail`, `from_atoms` | 定理 `I1`–`I4`（多變量交互資訊的結構定理）。 |
| 251 | `SumEv::interaction_greedy_select` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 交互資訊的「衍生算法」：把 I(X₁;…;X_n) 當作搜尋目標的冗餘消除器。 |
| 252 | `ln_positive` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 三個名詞的關係（本檔的核心洞見）： |
| 253 | `lyap_solve_ct` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 解連續 Lyapunov 方程 `AᵀP + PA = −Q`（Kronecker 展平 + 直接求解，n 小時最穩）。 |
| 254 | `lyap_residual` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 連續 Lyapunov 殘差 `‖AᵀP + PA + Q‖_F`（驗證解的正確性，不信任求解器） |
| 255 | `clf_decompose` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | CLF 分解：給定 V(x)=xᵀPx 與 ẋ = f(x) + g(x)u，回傳 |
| 256 | `clf_sontag_control` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `clf_decompose` | Sontag 普遍公式（1989）：`u(x) = −(a + √(a² + ‖b‖⁴))/‖b‖² · b`， |
| 257 | `theorem_clf` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `fail`, `clf_sontag_control`, `lyap_solve_ct`, `lyap_residual` | 定理 `CL1`–`CL3`：控制李雅普諾夫函數的三個可執行定理 |
| 258 | `affine_step` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `mat_scale`, `mat_exp` | 固定控制 u 下、以步長 `h` 做精確仿射流推進： |
| 259 | `theorem_clf_sampled` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `mat_vec`, `clf_sontag_control`, `affine_step` | 定理 `CL3`（取樣保持下的 CLF 條件）： |
| 260 | `mat_vec` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 矩陣乘向量（對 `Result` 的薄封裝，供內部使用時省略 match 噪音） |
| 261 | `clf_closed_loop` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `mat_vec`, `clf_sontag_control`, `ln_positive` | CLF 閉環模擬：`ẋ = Ax + Bu`，`u` 由 Sontag 公式給出（前向 Euler，小步長）。 |
| 262 | `vlf_comparison_bound` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `continuous_comparison_bound`, `mat_exp`, `mat_scale` | 向量李雅普諾夫函數（VLF）的比較原理： |
| 263 | `theorem_vlf` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `fail`, `vlf_comparison_bound`, `mat_exp`, `mat_scale`, `discrete_comparison_bound`, `mat_vec` | 定理 `VL1`–`VL3`：向量李雅普諾夫的三個結構定理 |
| 264 | `SwitchedLyap::new` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 建構：檢查 `A_i` 與 `P_i`（同維方陣）數量一致。 |
| 265 | `SwitchedLyap::values` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `mat_vec` | 各模式在 x 處的李雅普諾夫值 `V_i(x)` 與各模式的李導數 `V̇_i(x)`。 |
| 266 | `SwitchedLyap::simulate` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `mat_vec` | min-switching 閉環模擬（衍生算法）：每一步選 `argmin_i V_i`，並記錄 `V = min_i V_i`。 |
| 267 | `theorem_mlf` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `fail`, `lyap_solve_ct`, `mat_scale` | 定理 `ML1`–`ML3`：多李雅普諾夫函數的結構定理與反例 |
| 268 | `CbfSystem::new` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | — | 建構並檢查維度（`G` 的列數必須等於狀態維度）。 |
| 269 | `double_integrator_cbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | — | 標準範例：`ẍ = u` 的雙積分器 + 位置上界 `h = x_max − x₁`（相對階 2）。 |
| 270 | `zocbf_filter` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | — | 零級 CBF（ZOCBF）的安全濾波：給定標量控制 `u_nom`，回傳使 `ḣ + α(h) ≥ 0` 的最小修正量。 |
| 271 | `theorem_zocbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `fail`, `mat_vec` | 定理 `CB1`–`CB2`：零級 CBF 濾波器的正確性與單調保守性 |
| 272 | `theorem_ecbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | — | 定理 `CB3`：指數 CBF（ECBF）的閉環解析解 |
| 273 | `hocbf_u_max` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | — | 高階 CBF（HOCBF）的 admissible 上界： |
| 274 | `theorem_hocbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `hocbf_u_max` | 定理 `CB4`–`CB5`：高階 CBF 與指數 CBF 的精確關係 |
| 275 | `theorem_hinf` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `fail` | 三者的邏輯鏈（本檔的主線）： |
| 276 | `loop_transform_shift` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | — | 迴圈變換（loop transformation / loop shifting）： |
| 277 | `theorem_loop_transform` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `loop_transform_shift` | 定理 `LT1`–`LT2`：迴圈變換的三個不變量 |
| 278 | `l2_interconnect_gain` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | — | 非線性 L₂ 小增益（時域版）：對任意非線性算子 `Δ`（以函式給定）與線性系統 `G`， |
| 279 | `theorem_small_gain` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `l2_interconnect_gain` | 定理 `SG1`–`SG3`：非線性 L₂ 小增益的三個推論 |
| 280 | `Kripke::new` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 建構（檢查維度）。 |
| 281 | `ltl_eval` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `ltl_eval_at` | LTL 求值（沿單一軌跡，`path[k]` 為第 k 步狀態，含環時自行截斷）。 |
| 282 | `ltl_eval_at` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 位置 `t` 上的 LTL 求值（遞迴；有界視域）。 |
| 283 | `ctl_sat` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `graph_new`, `ctl_sat_forall`, `graph_pre_mask`, `graph_pre_universal_mask` | CTL 求值（狀態集合語義）：回傳滿足 `f` 的狀態遮罩。 |
| 284 | `ctl_sat_forall` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `ctl_sat`, `graph_pre_universal_mask`, `graph_new` | A 量化的求值（`AX/AF/AG/AU`）：所有路徑都要滿足； |
| 285 | `graph_new` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 全狀態遮罩（`n ≤ 64`）。 |
| 286 | `graph_pre_mask` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | `pre_∃(S)`：存在一條轉移進入 `S` 的狀態集合（RoB `graph_pre` 的封裝）。 |
| 287 | `graph_pre_universal_mask` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | `pre_∀(S)`：所有後繼都落在 `S` 的狀態集合（全稱前驅，CTL 的 `AX`）。 |
| 288 | `kripke_trace` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 由 Kripke 產出一條具體軌跡（給定起始狀態、依 BFS-可達性優先的確定性策略）。 |
| 289 | `theorem_ltl_ctl` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `fail`, `ctl_sat`, `kripke_trace`, `ltl_eval`, `graph_new`, `graph_pre_universal_mask` | 定理 `T1`–`T2`：LTL 與 CTL 的表達力關係 |
| 290 | `theorem_stl` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `fail` | 定理 `T3`–`T4`：STL 的定量語義（RoB 實作） |
| 291 | `stl_tolerance` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 由 STL 導出的新算法：最大可容忍擾動（sensitivity）。 |
| 292 | `theorem_stl_tolerance` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `stl_tolerance`, `fail` | 定理 `T5`：STL 靈敏度的可加性與界限 |
| 293 | `DynSys::new` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 建構（檢查維度一致性）。 |
| 294 | `DynSys::linear` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `mat_vec` | 線性系統 `ẋ = Ax + Bu` 的建構子（Jacobian 為常數 A）。 |
| 295 | `Box::new` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 由界向量建構盒（檢查 `lo ≤ hi`）。 |
| 296 | `Box::center` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 盒子中心。 |
| 297 | `Box::radii` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 盒子半徑。 |
| 298 | `Box::volume` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 盒子的體積（Lebesgue 測度）。 |
| 299 | `Box::contains` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 點是否在盒內。 |
| 300 | `Box::to_ivs` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 將多維 `Box` 轉為第 4 回合區間向量 `Array[Iv]`（無損雙向橋接）。 |
| 301 | `Box::from_ivs` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 由區間向量 `Array[Iv]` 還原為 `Box`（無損雙向橋接）。 |
| 302 | `zono_from_box` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 以「中心 + 生成元」造 Zonotope（走 RoB `zono_new`）。 |
| 303 | `zono_to_box` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | Zonotope 的區間包絡（走 RoB `zono_interval_hull`）轉回 `Box`。 |
| 304 | `zono_area_2d` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | Zonotope 的真實面積（2 維）：若 `Z=c+Σ[-1,1]gⱼ`，則 |
| 305 | `atan2_approx` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | `atan2(y, x)`（標準庫無 @math.atan2 時的兩參數版本，回傳 (−π, π]）。 |
| 306 | `theorem_zonotope` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `mat_vec`, `zono_to_box`, `zono_area_2d` | 名詞 31 的定理 `Z1`–`Z3`：Zonotope 集合傳播的三個結構定理 |
| 307 | `hj_profile` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `f` | 名詞 32：Hamilton–Jacobi 可達集（半 Lagrangian 上風格式） |
| 308 | `hj_stats` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 由剖面統計「可達集長度」與「是否觸及不安全區間」。 |
| 309 | `hj_reach_1d` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `hj_profile`, `hj_stats` | 名詞 32 的演算法入口：算 `(可達集長度, 是否觸及不安全集)`。 |
| 310 | `theorem_hj` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `hj_profile`, `hj_stats` | 定理 `HJ1`–`HJ2`：HJ 可達集的兩個可算事實 |
| 311 | `support_box` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 33：支援函數 `h_K(ℓ) = sup_{x∈K} ℓᵀx`（Zonotope / 盒 / 多面體通吃）。 |
| 312 | `support_zono` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | Zonotope 的支援函數（閉式）：`ℓᵀc + Σ_j ｜ℓᵀg_j｜`。 |
| 313 | `support_polytope` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 多面體（`Ax ≤ b`）的支援函數：以 RoB `polytope_pgd_min` 解 `min cᵀx`（`c = −ℓ`，`Q = 0`， |
| 314 | `theorem_support_function` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `support_zono`, `zono_to_box`, `support_box` | 定理 `SF1`–`SF3`：支援函數是集合的「完整座標」 |
| 315 | `forward_reach_linear` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 34：有限時間前向可達集 |
| 316 | `forward_reach_nonlinear` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `f`, `mat_vec` | 非線性前向可達集（以「中心軌跡 + 誤差盒」的一階 Taylor 模型），回傳每步的 `Box`。 |
| 317 | `bkwd_reach_bs` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 35：後向可達集（`Pre(X) = {x : f(x) ∈ X}` 的離散近似） |
| 318 | `theorem_forward_backward` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `fail`, `zono_to_box`, `bkwd_reach_bs` | 定理 `FW1`–`FW2` / `BW1`：前向與後向的可達性對偶 |
| 319 | `controllability_matrix` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 36：可控性與可達域 |
| 320 | `rank_numeric` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 數值秩（以列主元的高斯消去 + 容差判定）。 |
| 321 | `theorem_controllability` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `controllability_matrix`, `rank_numeric`, `mat_vec` | 定理 `CT1`–`CT3`：可控性的三個等價刻面 |
| 322 | `inductive_invariant_holds` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 37：歸納不變量（`I ⊆ S`、`x₀ ∈ I`、`Post(I) ⊆ I`） |
| 323 | `theorem_inductive_invariant` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `inductive_invariant_holds` | 定理 `IN1`–`IN2`：歸納不變量的三種「強度」 |
| 324 | `nagumo_check` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | — | 名詞 37（歸納不變量）是「命題層面的不變」，本檔把它提升到集合層面： |
| 325 | `theorem_forward_invariant` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | `fail`, `f`, `nagumo_check` | 定理 `FI1`–`FI2`：Nagumo 條件是必要且充分的 |
| 326 | `viability_kernel` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | — | 名詞 39：控制不變集（viability kernel） |
| 327 | `theorem_control_invariant` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | `viability_kernel`, `fail`, `popcount` | 定理 `CI1`–`CI3`：控制不變性的三個結構性結論 |
| 328 | `global_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | — | Lipschitz 是「連續性可量化」的形式，也是可達集膨脹誤差、Banach 不動點收斂、 |
| 329 | `local_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | — | 名詞 41：局部 Lipschitz 條件 |
| 330 | `verify_lipschitz_pairs` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f` | 名詞 40 的驗證：以 RoB `lip_verify_pair` 對「函式在兩點上的實際比值」逐對檢查 |
| 331 | `one_sided_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f` | 單側 Lipschitz 常數（數值）：`max_{x≠y} ⟨f(x)−f(y), x−y⟩ / ‖x−y‖²`（樣本最大值，可為負）。 |
| 332 | `scalar_one_sided` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f` | 純量函式的單側 Lipschitz 常數：`sup_{x≠y} (f(x)−f(y))/(x−y)`（在 `[lo, hi]` 上用細網格逼近）。 |
| 333 | `theorem_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `global_lipschitz`, `f`, `one_sided_lipschitz`, `verify_lipschitz_pairs`, `scalar_one_sided` | 定理 `LP1`–`LP4`：Lipschitz 的譜結構 |
| 334 | `interval_cover` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | — | 三個名詞是同一條「覆蓋率」主線的三層： |
| 335 | `marginal_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `interval_cover` | 名詞 43：邊際覆蓋率（有限樣本保證） |
| 336 | `stratum_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `interval_cover` | 給定單一 `q`（全域 quantile）時的分層覆蓋，回傳 `(最小層覆蓋, 最大層覆蓋, 落差)`。 |
| 337 | `conditional_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `interval_cover` | 名詞 44：條件覆蓋率（依 `x` 分層，每層用自己的 quantile） |
| 338 | `selective_risk_bound` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | — | 名詞 45：選擇性風險界限 |
| 339 | `theorem_risk_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `marginal_coverage`, `fail`, `sorted_copy`, `stratum_coverage`, `conditional_coverage`, `interval_cover` +… | 定理 `RC1`–`RC4`：覆蓋率的三層資訊階梯 |
| 340 | `Iv::new` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 建立合法區間；`lo>hi` 回傳 Err。 |
| 341 | `Iv::exact` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 點區間。 |
| 342 | `Iv::width` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 343 | `Iv::mid` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間中點 `(lo + hi) / 2`。 |
| 344 | `Iv::contains` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 345 | `Iv::add` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 346 | `Iv::sub` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 347 | `Iv::mul` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 348 | `Iv::div` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間除法；除數區間跨零時回 Err（不回傳假無限區間）。 |
| 349 | `Iv::intersect` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間交集；空交回 Err。 |
| 350 | `Iv::hull` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間 hull。 |
| 351 | `Iv::square` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間平方（非負端點可精確收緊）。 |
| 352 | `iv_dot` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `exact` | 區間向量內積。 |
| 353 | `iv_mat_vec` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `iv_dot` | 區間矩陣–向量乘積（每一列獨立做區間內積）。 |
| 354 | `iv_frob_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 以 Frobenius 上界包住譜範數：‖A‖₂ ≤ ‖A‖_F。 |
| 355 | `iv_sin_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 正弦的健全區間包絡：`｜sin x − sin(mid)｜ ≤ ｜x−mid｜`，再與 [−1,1] 相交。 |
| 356 | `iv_cos_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 餘弦的健全區間包絡：`｜cos x − cos(mid)｜ ≤ ｜x−mid｜`，再與 [−1,1] 相交。 |
| 357 | `iv_sin_cos_jacobian` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `iv_cos_bound`, `exact`, `iv_sin_bound` | 針對 `f(x,y)=(sin x+0.3y, cos y−0.2x)` 的 Jacobian 區間包絡。 |
| 358 | `iv_box_width` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 盒子的最大寬度。 |
| 359 | `iv_split_box` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 沿最寬維度二分。 |
| 360 | `iv_cegar` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `f`, `iv_box_width`, `iv_split_box` | 多維盒 CEGAR：用區間包絡把葉節點分成安全／不安全／未知； |
| 361 | `iv_leaf_volume` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 由葉節點計算安全／不安全盒體積（未知盒不偷算成任何一邊）。 |
| 362 | `MPoly::new` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 多項式建構；不要求呼叫者先正規化。 |
| 363 | `MPoly::constant` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 364 | `MPoly::variable` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 365 | `MPoly::scale` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 純量乘。 |
| 366 | `MPoly::add` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 加法（不立即化簡）。 |
| 367 | `MPoly::sub` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 減法 `self − other`。 |
| 368 | `MPoly::mul` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 乘法。 |
| 369 | `MPoly::normalize` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 合併同類項、刪零；多項式等式判定只比較正規形。 |
| 370 | `MPoly::near_equal` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 多項式在容差下相等。 |
| 371 | `MPoly::eval` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 多項式求值。 |
| 372 | `MPoly::partial` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `constant` | 多項式形式偏微分 `∂p/∂x_{var_idx}`。 |
| 373 | `mpoly_grad` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 多項式形式梯度向量 `∇p = (∂₀p, …, ∂_{n−1}p)`。 |
| 374 | `mpoly_lie_derivative` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `mpoly_grad`, `constant` | 多項式向量場 `f(x)` 下之形式李導數 `L_f V(x) = Σ_i (∂V/∂x_i) · f_i(x)`。 |
| 375 | `sos_verify` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `constant` | SOS 驗證：`target = Σ squares_i²`。 |
| 376 | `psatz_verify` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `constant` | 檢查 Positivstellensatz 多項式恆等式。 |
| 377 | `hoeffding_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | Hoeffding 半徑：`P(｜p̂−p｜≥ε) ≤ 2exp(−2nε²)` 的反解。 |
| 378 | `bonferroni_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `hoeffding_radius` | Bonferroni 同時化：m 個檢定各用 δ/m。 |
| 379 | `empirical_bernstein_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | Empirical Bernstein 半徑（單邊、截斷到 [0,1] 損失）。 |
| 380 | `dkw_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | DKW 不等式：經驗 CDF 的一致上界。 |
| 381 | `simultaneous_tau_risk` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `bonferroni_radius` | 對 τ 掃描做同時風險上界（Bonferroni 修正），回傳 `(τ, n_accept, risk, ucb)`。 |
| 382 | `is_metzler` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | Metzler 矩陣判定：非對角元全部非負。 |
| 383 | `mat_nonneg` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 矩陣是否全部非負。 |
| 384 | `discrete_comparison_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `mat_nonneg` | 離散比較原理：若 `W` Metzler 且 `I+dt W ≥ 0`， |
| 385 | `continuous_comparison_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `is_metzler`, `mat_exp`, `mat_scale`, `mat_nonneg` | 連續比較原理的矩陣指數路徑（Metzler ⇒ `e^{Wt} ≥ 0`）。 |
| 386 | `boolset_eq` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 檢查兩個布林狀態集是否逐點相等。 |
| 387 | `boolset_lfp` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `step`, `boolset_eq` | 有限布林格上之最小不動點組合子 `lfp(step)`：由 `init`（通常為 `⊥` 或種子集）單調聯集展開至穩定。 |
| 388 | `boolset_gfp` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `step`, `boolset_eq` | 有限布林格上之最大不動點組合子 `gfp(step)`：由 `init`（通常為 `⊤` 或安全集）單調交集收縮至穩定。 |
| 389 | `boolset_to_mask` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 將長度 `≤ 64` 的 `Array[Bool]` 轉為 `UInt64` 位元遮罩（格同構映射）。 |
| 390 | `mask_to_boolset` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 將 `UInt64` 位元遮罩轉為長度 `n` 的 `Array[Bool]`（格同構逆映射）。 |
| 391 | `knn_entropy_1d` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `sorted_copy` | 一維 kNN 差分熵估計（Kozachenko–Leonenko 型）： |
| 392 | `knn_entropy` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `sorted_copy` | d 維 kNN 差分熵（d=1,2；歐氏距離，單位球體積 V₁=2、V₂=π）： |
| 393 | `theorem_entropy_nongaussian` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `knn_entropy_1d`, `fail`, `knn_entropy` | 差分熵消解實驗：Uniform / Laplace（非高斯）與 Gaussian（解析對照）。 |
| 394 | `bounded_halting_refutation` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `from_tuples` | 對任意燃料 B，構造一個 B+1 步後才停機的計時器；有界判定器只能回 U。 |
| 395 | `evidence_project_k3` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 參數化證據投影：正／負證據皆在 `[0,1]`。 |
| 396 | `b4_evidence_project` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `evidence_project_k3` | B4 的四值是「無程度」特例：T=(1,0)、F=(0,1)、U=(0,0)、B=(1,1)。 |
| 397 | `theorem_tau_projection` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `evidence_project_k3`, `b4_evidence_project` | 投影的單調性與否定對稱性：τ↑ ⇒ T/F 不增加，且投影與 ¬ 可交換。 |
| 398 | `theorem_mlf_multimode` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `lyap_solve_ct`, `fail` | 建立 3 維、4 模式 min-switching MLF，驗證一般模式數與狀態維度。 |
| 399 | `elementary_symmetric` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 基本對稱多項式 `e_0..e_m`，其中 `∏(D+k_r)=Σ e_{m-j}D^j`。 |
| 400 | `hocbf_chain_u_max` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `elementary_symmetric` | m 階積分器鏈的 HOCBF 上界。 |
| 401 | `hocbf_chain_simulate` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `hocbf_chain_u_max`, `elementary_symmetric` | m 階 HOCBF 模擬：名义控制取 100，安全濾波只允許 `u≤u_max`。 |
| 402 | `theorem_hocbf_relative_degree` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `hocbf_chain_simulate`, `fail` | 相對階 1..5 的 HOCBF；由比較原理 `ψ̇_i+k_iψ_i≥0` 保證安全。 |
| 403 | `brl_verify` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `mat_scale` | 驗證連續時間有界實引理；任何維度都適用，不再限一階系統。 |
| 404 | `diagonal_brl_certificate` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 對角 n 維系統的解析 Riccati 對角 P；作為 n 維 BRL 合成例子。 |
| 405 | `theorem_brl_ndim` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `diagonal_brl_certificate`, `fail`, `brl_verify` | 2 維 BRL：γ=2.5 可行、γ=1.5 不可行，並以掃頻交叉檢查。 |
| 406 | `SparseKripke::new` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | （見同檔定理或型別說明） |
| 407 | `sparse_ctl_sat` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 稀疏 CTL 標記算法；與 `ctl_sat` 使用同一 `Ctl` 語法，但沒有 64-state 限制。 |
| 408 | `theorem_sparse_ctl` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `sparse_ctl_sat`, `ctl_sat` | 稀疏 CTL 與 64-bit 版交叉驗證，並在 130 狀態環上執行。 |
| 409 | `hj2d_grid` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 建立 n×n 週期網格。 |
| 410 | `hj2d_step` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 雙線性半 Lagrangian 步；每點是四個值的凸組合，故為單調非擴張格式。 |
| 411 | `hj2d_exact` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 常係數平流的精確解。 |
| 412 | `hj2d_l1` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | （見同檔定理或型別說明） |
| 413 | `theorem_hj2d` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `hj2d_grid`, `hj2d_step`, `hj2d_exact`, `hj2d_l1`, `hj2d_linf` | 2D HJ 定理：精確平流誤差、非擴張，以及三組初值／速度的收斂階區間。 |
| 414 | `zono_area_vertices_2d` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 獨立頂點枚舉面積：列出全部 `2ᵖ` 個頂點，做凸包後鞋帶公式。 |
| 415 | `zono_box_ratio_exact` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `zono_area_2d` | 盒包絡體積／精確面积；只有真正退化（面积 0）才回 Err。 |
| 416 | `theorem_zono_exact` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `zono_area_2d`, `zono_area_vertices_2d`, `zono_box_ratio_exact` | 精確行列式公式與獨立頂點枚舉交叉檢查；近平行樣本不再被任意剔除。 |
| 417 | `stl_robust_bounds` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 在 `｜δ_t｜≤eps` 的時變擾動下，回傳 robustness 的下／上界。 |
| 418 | `stl_tolerance_tv` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `stl_robust_bounds` | 以時變區間下界做二分，求最大可容忍擾動半徑。 |
| 419 | `theorem_stl_time_varying` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `stl_tolerance_tv`, `fail`, `stl_robust_bounds`, `stl_tolerance` | 驗證時變擾動下界：隨機 δ 逐一滿足 `ρ(sig+δ) ≥ lower`；正片段的半徑與舊全局平移一致。 |
| 420 | `viability_kernel_sparse` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `boolset_gfp` | 稀疏最大不動點；可處理 10×10、16×16 乃至更大，不再受 UInt64 限制。 |
| 421 | `theorem_viability_sparse` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `viability_kernel`, `fail`, `viability_kernel_sparse`, `popcount` | 稀疏核與 64-bit 核在 5×5 對帳，再在 12×12 執行。 |
| 422 | `controllability_gramian` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 離散可控性 Gramian：`Σ_{k=0}^{n−1} A^k BBᵀ(Aᵀ)^k`。 |
| 423 | `rank_scaled` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `rank_numeric` | 欄尺度化後再求秩，避免固定絕對容差在病態尺度下誤判。 |
| 424 | `pbh_diagonal` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `rank_numeric` | 對角矩陣的 PBH（特徵值即對角元）；維度不限。 |
| 425 | `theorem_controllability_ndim` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `controllability_matrix`, `fail`, `controllability_gramian`, `rank_numeric`, `rank_scaled`, `pbh_diagonal` | 6 維可控性：Kalman / Gramian / PBH 三路徑；病態尺度用 scaled rank。 |
| 426 | `psatz_diamond_nagumo` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `constant`, `psatz_verify` | 菱形四象限的 Nagumo 憑證： |
| 427 | `iv_nagumo_eccentric_refute` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `exact` | 偏心盒 x=1 作用面上，`a=(-1,0)`、`aᵀf=1.3x ∈[1.3,2.6] >0`，嚴格反駁。 |
| 428 | `theorem_nagumo_certificate` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `psatz_diamond_nagumo`, `iv_nagumo_eccentric_refute`, `variable`, `constant`, `sos_verify`, `psatz_verify` | （見同檔定理或型別說明） |
| 429 | `theorem_lipschitz_interval` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `iv_sin_cos_jacobian`, `iv_frob_bound` | 任意半徑球／盒都能回傳確定性 Lipschitz 上界；同時與隨機樣本下界對帳。 |
| 430 | `theorem_risk_replication` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `fail`, `sorted_copy`, `interval_cover`, `hoeffding_radius`, `dkw_radius` | 三資料集 × 四層的分層 conformal；每層檢查 rank 公式與有限樣本下界。 |
| 431 | `theorem_selective_tau_sweep` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `simultaneous_tau_risk`, `fail`, `empirical_bernstein_radius` | 21 個 τ 的同時風險界；在獨立大測試集上核對 UCB 是否保守。 |
| 432 | `theorem_interval_cegar_nd` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `exact`, `iv_cegar`, `iv_leaf_volume`, `f` | 2D 圓盤守衛的區間 CEGAR；安全／不安全／未知三值，未知只發生在邊界。 |
| 433 | `mat_with_intercept` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 在資料矩陣左側加入截距欄。 |
| 434 | `ols_fit` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | OLS：回傳係數 `(X'X)⁻¹X'y`；不做靜默降階，奇異時明確回 Err。 |
| 435 | `mat_sym` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 矩陣對稱化（長程 Kalman 遞推後消除浮點非對稱）。 |
| 436 | `spd_logdet` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `mat_sym` | SPD 矩陣 log(det)；Cholesky 同時充當正性憑證。 |
| 437 | `quad_form` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 二次型 `x' A x`。 |
| 438 | `scm_confounded_model` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 三節點線性 SCM：`Z → X → Y`、`Z → Y`。 |
| 439 | `scm_simulate` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 從結構方程生成觀測資料（不是直接指定聯合分布）。 |
| 440 | `scm_observational_slope` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `ols_fit`, `mat_with_intercept` | 觀測的 Y~X 斜率（含截距）。 |
| 441 | `scm_interventional_effect` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 干預的 Y~do(X) 斜率：對同一批外生雜訊做兩次圖手術，取平均差。 |
| 442 | `scm_backdoor_gformula` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `ols_fit`, `mat_with_intercept` | 後門 g-formula（二元 Z）：在每層做 Y~X 的線性迴歸，再以 P(Z=z) 加權。 |
| 443 | `scm_counterfactual_contrast` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 反事實一致性：`do(X=x)` 在觀測值 x 本身上不應改變任何節點； |
| 444 | `theorem_scm` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `scm_confounded_model`, `fail`, `scm_simulate`, `scm_observational_slope`, `scm_interventional_effect`, `scm_backdoor_gformula` +… | 定理 SCM1–SCM4 |
| 445 | `IvData::new` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 建立並檢查 IV 資料維度。 |
| 446 | `two_stage_least_squares` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `mat_with_intercept`, `ols_fit` | 2SLS 主算法：第一階段投影到工具空間，第二階段用投影後內生變數做 OLS。 |
| 447 | `wald_iv` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 恰好識別時的 Wald 估計：`Cov(z,y)/Cov(z,d)`（含截距的置中公式）。 |
| 448 | `theorem_two_sls` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `fail`, `two_stage_least_squares`, `wald_iv` | 定理 2SLS1–2SLS5 |
| 449 | `DsemModel::new` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 建立 DSEM 並檢查維度、同期無環、Q/R 正定性。 |
| 450 | `dsem_reduced_form` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `mat_sym` | 結構式 → 簡約式：`F=(I−B)⁻¹A`、`c*=(I−B)⁻¹c`、`Q*=(I−B)⁻¹Q(I−B)⁻ᵀ`。 |
| 451 | `dsem_simulate` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `dsem_reduced_form` | 模擬 DSEM；回傳結構雜訊，供「同一杂噪」反事實與 SCM 展開對帳。 |
| 452 | `dsem_kalman_filter` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `dsem_reduced_form`, `mat_sym`, `spd_logdet`, `quad_form` | Kalman 濾波與高斯對數概似；同時輸出預測／濾波共變跡，供比較原理驗證。 |
| 453 | `dsem_do_path` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `dsem_reduced_form` | DSEM 的動態 `do`：在 `do_time` 覆寫狀態，之後沿用同一組簡約式雜訊。 |
| 454 | `dsem_unroll_scm` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 把 T 期 DSEM 展開成等價的靜態 SCM（節點按時間排列）。 |
| 455 | `theorem_dsem` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `fail`, `dsem_reduced_form`, `dsem_simulate`, `dsem_unroll_scm`, `dsem_kalman_filter`, `dsem_do_path` | 定理 DSEM1–DSEM5 |
| 456 | `refine_scalar` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 名詞 46：純量精煉守衛（Refinement Type Guard）。 |
| 457 | `refine_interval` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 區間精煉守衛（Interval Refinement Type）： |
| 458 | `pi_box_bridge` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 名詞 47：依賴維度區間盒橋接（Π-Type Box–Iv Bridge）。 |
| 459 | `dim_safe_matmul` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 依賴維度安全矩陣乘法鏈（Π-Indexed Matrix Chain）： |
| 460 | `cert_to_sigma` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 名詞 48：證明對偶包轉換（`Cert` ↔ `@rt.SigmaPair` 同構）。 |
| 461 | `sigma_to_cert` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | SigmaPair 是可公開構造的資料，標籤不能作為證明。未重新驗證時返回未證實的 Cert。 |
| 462 | `sigma_to_cert_checked` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 按呼叫者給出的可執行規格重新檢查 SigmaPair 與見證；這只是該謂詞的執行結果，非獨立形式證明。 |
| 463 | `theorem_refinement_subtyping` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `refine_scalar`, `refine_interval` | 定理 `TY1`（名詞 46）：精煉型別子型別單調傳遞與零跨越區間除法保護 |
| 464 | `theorem_pi_dependent_dimension` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `pi_box_bridge`, `fail`, `from_ivs`, `hj2d_linf`, `dim_safe_matmul` | 定理 `TY2`（名詞 47）：依賴積型別 Π-Type 維度守恆與 `Box ↔ Array[Iv]` 無損同構 |
| 465 | `theorem_sigma_witness_duality` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `cert_to_sigma`, `fail`, `sigma_to_cert_checked` | 定理 `TY3`（名詞 48）：依賴和型別 Σ-Type 證明對偶包、擦除定律與偽憑證攔截 |
| 466 | `iv_linear_step` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `exact`, `iv_mat_vec` | 將實數矩陣 `A` 提升為精確區間矩陣 `Array[Array[Iv]]`，並以 `iv_mat_vec` 計算盒像 `A^{\text{iv}} x |
| 467 | `zono_cegar_reach` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `zono_from_box`, `zono_to_box`, `iv_cegar` | 衍生演算法 `zono_cegar_reach`： |
| 468 | `theorem_interval_zono_cegar_bridge` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `zono_to_box`, `iv_linear_step`, `fail`, `zono_from_box`, `exact`, `zono_cegar_reach` +… | 定理 `ARCH1`：區間盒—Zonotope 單步精確同構、多步包裹效應反例與 `zono_cegar_reach` 健全性 |
| 469 | `boolset_dual_step` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `step` | 單調算子 `step` 之 De Morgan / Park 對偶算子：`F^∂(X) = ¬F(¬X)`。 |
| 470 | `theorem_tarski_park_duality` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `boolset_gfp`, `boolset_lfp`, `boolset_dual_step`, `sparse_ctl_sat`, `boolset_to_mask`, `mask_to_boolset` +… | 定理 `ARCH2`：Knaster–Tarski / Park 不動點對偶定理與 Bitmask↔Sparse 同構 |
| 471 | `sos_lyapunov_cert` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `sos_verify`, `mpoly_lie_derivative` | 代數 SOS 李雅普諾夫憑證檢驗器（`sos_lyapunov_cert`）： |
| 472 | `psatz_cbf_cert` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `mpoly_lie_derivative`, `psatz_verify` | 代數 Positivstellensatz 控制屏障憑證檢驗器（`psatz_cbf_cert`）： |
| 473 | `hocbf_comparison_matrix` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | HOCBF 微分鏈之 Metzler 比較矩陣建構子（`hocbf_comparison_matrix`）： |
| 474 | `theorem_symbolic_lyap_cbf_comparison` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `variable`, `sos_lyapunov_cert`, `fail`, `mpoly_lie_derivative`, `constant`, `psatz_cbf_cert` +… | 定理 `ARCH3`：形式李導數、全域 SOS 李雅普諾夫、Positivstellensatz 屏障與 HOCBF–Metzler 比較橋樑 |
| 475 | `scm_neumann_resolv` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | SCM 結構冪零解算子（Neumann Resolvent `(I − Wᵀ)⁻¹ = Σ_{k=0}^{n−1} (Wᵀ)^k`）： |
| 476 | `scm_iv_model` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 4 節點工具變數結構因果模型（`scm_iv_model`）： |
| 477 | `dsem_stationary_cov` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `dsem_reduced_form`, `mat_sym`, `spd_logdet` | DSEM 穩態協方差與高斯互資訊率（`dsem_stationary_cov`）： |
| 478 | `theorem_causal_iv_dsem_unification` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `scm_iv_model`, `scm_neumann_resolv`, `hj2d_linf`, `scm_interventional_effect`, `ols_fit`, `mat_with_intercept` +… | 定理 `ARCH4`：SCM 冪零解算子 `(I−B)⁻¹`、SCM→2SLS 因果恢復定理與 DSEM 穩態高斯資訊率 |
| 479 | `adaptive_selective_ucb` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `refine_scalar`, `hoeffding_radius`, `empirical_bernstein_radius`, `cert_to_sigma` | 衍生演算法 `adaptive_selective_ucb`（自適應變異數感知選擇性風險上界）： |
| 480 | `dkw_conformal_band` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `sorted_copy`, `dkw_radius` | DKW 一致經驗分佈包絡檢驗（`dkw_conformal_band`）： |
| 481 | `theorem_adaptive_risk_and_dkw` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `hoeffding_radius`, `empirical_bernstein_radius`, `adaptive_selective_ucb`, `fail`, `dkw_conformal_band` | 定理 `ARCH5`：Bernstein–Hoeffding 變異數相變定理、自適應 UCB 與 DKW 全分位數同時保證 |
| 482 | `arch5_theorem_suite` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `theorem_refinement_subtyping`, `theorem_pi_dependent_dimension`, `theorem_sigma_witness_duality`, `theorem_interval_zono_cegar_bridge`, `theorem_tarski_park_duality`, `theorem_symbolic_lyap_cbf_comparison` +… | 第五輪（名詞 46–48 與跨回合結構編排 ARCH1–ARCH5）定理套件（共 8 條）。 |
| 483 | `heyting_implies` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 線性 Gödel–Heyting 代數 `[0,1]` 上的相對偽補（Heyting 蘊涵）： |
| 484 | `heyting_neg` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `heyting_implies` | Heyting 偽補（直覺主義否定）：`¬_H a = (a ⇒_H 0)`。 |
| 485 | `HeytingPoset::new` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 建立並校驗有限偏序集（檢查自反性 `w ≼ w` 與傳遞性 `w ≼ u ∧ u ≼ v ⇒ w ≼ v`）。 |
| 486 | `HeytingPoset::is_upset` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 檢查子集遮罩 `u` 是否為上閉集（upset / 滿足直覺主義持續性 heredity）： |
| 487 | `HeytingPoset::upset_implies` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | Kripke 上閉集 Heyting 蘊涵： |
| 488 | `HeytingPoset::upset_neg` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | Kripke 上閉集直覺主義否定：`¬_H U = (U ⇒_H ∅)`。 |
| 489 | `glivenko_double_neg_check` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 衍生算法（Glivenko 雙重否定翻譯檢驗器）： |
| 490 | `theorem_heyting_ipl` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `heyting_neg`, `heyting_implies`, `glivenko_double_neg_check` | 定理 52（`HEY52`）：Heyting 伴隨律、相對偽補最大性、排中律反例與 Glivenko 雙重否定定理。 |
| 491 | `mv_oplus` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | MV-代數強析取（截斷和）：`x ⊕ y = min(1, x + y) = ¬x →_L y`，直接委派 `@rt.trit_luka`。 |
| 492 | `mv_odot` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | MV-代數強合取（Łukasiewicz t-norm）：`x ⊙ y = max(0, x + y − 1)`，直接委派 `@rt.trit_luka |
| 493 | `mv_join` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | MV-代數誘導格上確界（Chang 特徵包絡）： |
| 494 | `mv_meet` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `mv_odot` | MV-代數誘導格下確界： |
| 495 | `mv_distance` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `mv_odot`, `mv_oplus` | Chang MV-距離：`d(x, y) = (x ⊙ ¬y) ⊕ (¬x ⊙ y) = ｜x − y｜`。 |
| 496 | `mundici_gamma` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | Mundici 範疇等價函子 `Γ(ℝ, u)`： |
| 497 | `theorem_mv_algebra` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `mv_oplus`, `mv_odot`, `mv_join`, `mv_meet`, `mv_distance`, `mundici_gamma` | 定理 53（`MV53`）：Chang MV-代數公理、誘導格包絡、布林極值冪等判準、Chang 度量三角不等式與 Mundici 函子同構。 |
| 498 | `b4_is_designated` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 次協調指定真值判定（Designated values `D = {T, B}`）： |
| 499 | `b4_consistency_op` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 古典一致性算子（Consistency operator `∘p`）： |
| 500 | `paraconsistent_entails_2var` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `b4_is_designated` | 枚舉全部 `4² = 16` 組 `(p, q) ∈ B₄ × B₄` 指派，檢驗雙變數次協調推論： |
| 501 | `paraconsistent_kb_closure` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `b4_is_designated` | 衍生算法（次協調知識庫不動點閉包與安全控制閘）： |
| 502 | `theorem_paraconsistent` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `paraconsistent_entails_2var`, `b4_consistency_op`, `paraconsistent_kb_closure` | 定理 54（`PARA54`）：爆炸原理（ECQ）反例、無守衛選言三段論（DS）反例、一致守衛 `∘p` 恢復 DS 定理，以及次協調知識庫局部矛盾隔離 |
| 503 | `event_trigger_threshold_max` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | Tabuada 事件觸發臨界閾值：`σ* = λ_min(Q) / (2 · ‖P B K‖_F)`。 |
| 504 | `event_triggered_simulate` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mat_scale` | 事件觸發狀態空間模擬器： |
| 505 | `theorem_event_triggered` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `lyap_solve_ct`, `fail`, `event_trigger_threshold_max`, `event_triggered_simulate` | 定理 55（`ETS55`）：Tabuada 事件觸發穩定性、最小事件間隔（MIET > 0 無 Zeno）與通訊節省率 vs 超臨界失穩反例。 |
| 506 | `sliding_projector` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | 构造滑動模態斜投影算子 `P_s = I − (b cᵀ) / (cᵀ b)`。 |
| 507 | `utkin_equivalent_control` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | Utkin 等效控制：`u_eq(x) = −(cᵀ A x) / (cᵀ b)`，使滑動面上 `ṡ = cᵀ(Ax + b u_eq) = 0`。 |
| 508 | `sliding_mode_simulate` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mat_scale`, `utkin_equivalent_control` | 滑動模態模擬： |
| 509 | `theorem_sliding_mode` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `sliding_projector`, `fail`, `sliding_mode_simulate` | 定理 56（`SMC56`）：Filippov 斜投影冪等／零空間正交定理、有限時間到達上界 `t_r ≤ ｜s(0)｜/η` 與邊界層消抖振定理。 |
| 510 | `MdpKernel::new` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | 建立受控 Markov 決策核並以 `@rt.dist_new` 校驗所有狀態-動作轉移分佈。 |
| 511 | `mdp_bellman_step` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | 單步 Bellman 最優算子 `(T* V)(s) = max_a { R(s,a) + γ Σ_{s'} P(s'｜s,a) V(s') }`， |
| 512 | `mdp_value_iteration` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mdp_bellman_step`, `hj2d_linf` | 值迭代（Value Iteration）：反覆套用 `mdp_bellman_step` 並以 `@rt.banach_contract` 給出先驗誤差 |
| 513 | `mdp_policy_iteration` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mdp_bellman_step` | 衍生算法（Howard 策略迭代 Policy Iteration）： |
| 514 | `theorem_mdp_kernel` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `fail`, `hj2d_linf`, `mdp_bellman_step`, `mdp_value_iteration`, `mdp_policy_iteration` | 定理 57（`MDP57`）：Bellman 最優算子 `γ`-壓縮定理、Howard 策略迭代單調超線性收斂與值迭代對帳。 |
| 515 | `cond_cross_entropy_direct` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 直接由聯合分佈 `P(X,Y)` 與模型分佈 `Q(X,Y)` 計算有條件交叉熵： |
| 516 | `cond_cross_entropy_decomposed` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `cond_entropy` | 透過條件 Gibbs 分解計算有條件交叉熵（呼叫 `@rt.cond_entropy` 與 `@rt.kl_divergence`）： |
| 517 | `cond_ce_temperature_calibrate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `cond_cross_entropy_decomposed` | 衍生算法（條件交叉熵溫度校準器 Temperature Scaling Calibration）： |
| 518 | `theorem_cond_cross_entropy` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `cond_cross_entropy_direct`, `cond_cross_entropy_decomposed`, `cond_ce_temperature_calibrate` | 定理 58（`CCE58`）：條件交叉熵雙路徑恆等式、條件 Gibbs 不等式、鏈式分解與溫度校準降損定理。 |
| 519 | `map_guessing_probability` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 計算給定觀測 `X`（列）下對目標 `Y`（行）的最佳单次猜測成功率（MAP Guessing Probability）： |
| 520 | `cond_min_entropy` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `map_guessing_probability` | König–Renner 有條件最小熵：`H_∞(Y ｜ X) = −log₂ P_guess(Y ｜ X)`。 |
| 521 | `spike_uniform_leakage_channel` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 構造「針尖-均勻混合分佈（Spike-and-Uniform）」反例： |
| 522 | `theorem_cond_min_entropy` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `cond_entropy`, `cond_min_entropy`, `map_guessing_probability`, `spike_uniform_leakage_channel` | 定理 59（`CME59`）：Rényi 階層 `H_∞(Y｜X) ≤ H(Y｜X)`、觀測單調性 `H_∞(Y｜X) ≤ H_∞(Y)`、Bayes  |
| 523 | `markov_stationary_dist` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `hj2d_linf` | 計算有限狀態齊次 Markov 鏈轉移矩陣 `P` 的唯一平穩分佈 `π`（滿足 `πᵀ P = πᵀ`）， |
| 524 | `markov_entropy_rate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `markov_stationary_dist`, `cond_entropy` | 計算齊次 Markov 鏈之解析序列條件熵率： |
| 525 | `markov_block_entropy_avg` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `cond_entropy` | 計算任意初始分佈 `μ₀` 下前 `horizon` 步的平均塊熵： |
| 526 | `markov_aep_empirical_rate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 衍生算法（Shannon–McMillan–Breiman AEP 單軌跡經驗熵率估計器）： |
| 527 | `theorem_seq_entropy_rate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `markov_entropy_rate`, `fail`, `hj2d_linf`, `markov_block_entropy_avg`, `markov_aep_empirical_rate` | 定理 60（`SER60`）：序列條件熵率 Cesàro 收斂、平穩不變性、`ℋ(𝒳) ≤ H(π)` 界與 AEP 單軌跡遍歷收斂。 |
| 528 | `pcp_prefix_compatible` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 檢查兩個字串是否前綴相容（即較短者為較長者的前綴）。 |
| 529 | `pcp_invariant_refute` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 代數不變量快速反證器（健全過近似 `@rt.rice_overapprox`）： |
| 530 | `pcp_unary_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 可判定子類：一元字母表 PCP（Unary PCP, `｜Σ｜ = 1`）完全判定器。 |
| 531 | `pcp_semi_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `pcp_invariant_refute`, `pcp_prefix_compatible` | PCP 有界前綴剪枝半判定器： |
| 532 | `pcp_timer_instance` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 對任意正整數 `b`，構造唯一最短解長度為 `b + 2` 的計時器骨牌組： |
| 533 | `theorem_pcp` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `pcp_semi_decide`, `pcp_invariant_refute`, `pcp_timer_instance`, `pcp_unary_decide` | 定理 61（`PCP61`）：PCP 正例求解、代數不變量與前綴剪枝反證、一元可判定性，以及有界深度 `B` 反證定理。 |
| 534 | `fourier_motzkin_2d_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `farkas_search` | 2 維 Fourier–Motzkin 量詞消去與 Farkas 對偶完全判定器： |
| 535 | `nonlinear_delta_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `iv_cegar`, `exact` | 非線性實數約束 `g(x) ≤ 0`（`x ∈ B₀`）的區間 CEGAR `δ`-判定器： |
| 536 | `theorem_lra_nonlinear_boundary` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `fourier_motzkin_2d_decide`, `nonlinear_delta_decide`, `exact` | 定理 62（`LRA62`）：LRA Fourier–Motzkin + Farkas 完全可判定性（零未知灰區）vs 非線性擴展 `δ`-判定與超越週 |
| 537 | `verify_local_roa_vs_global_escape` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 檢驗雙曲局部穩定但全域有限逃逸之系統 `ẋᵢ = −xᵢ + xᵢ³`： |
| 538 | `theorem_nonlinear_lyap_boundary` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `verify_local_roa_vs_global_escape`, `fail`, `lyap_solve_ct`, `variable`, `mpoly_lie_derivative`, `sos_lyapunov_cert` | 定理 63（`LYB63`）：非線性 Lyapunov 穩定性三大邊界： |
| 539 | `componentwise_strictly_dominates` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 強支配（Componentwise Strict Dominance `a ≺_s b`）：在所有目標維度上皆嚴格更小（`∀i, a[i] < b[i] |
| 540 | `weak_pareto_front` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `componentwise_strictly_dominates` | 計算弱帕累托集 `𝒫_w(Y) = {y ∈ Y ｜ ∄y' ∈ Y, y' ≺_s y}`。 |
| 541 | `chebyshev_pareto_scan` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 衍生算法（Steuer 擴增 Chebyshev `L_∞` 純量化掃描器）： |
| 542 | `theorem_efficient_weak_pareto` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `pareto_front`, `weak_pareto_front`, `scalarization_scan`, `chebyshev_pareto_scan` | 定理 64（`EWP64`）：`𝒫(Y) ⊊ 𝒫_w(Y)` 平台退化分離反例、非凸有效前沿之線性加權盲區 vs 擴增 Chebyshev 完全恢復，以 |
| 543 | `cantelli_safety_factor` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `refine_scalar` | 分佈穩健 Cantelli 安全係數：`κ_DR(α) = √((1 − α) / α)`。 |
| 544 | `chance_tightened_polytope` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 構造加性隨機約束 `aᵢᵀ x + ξᵢ ≤ bᵢ`（`Std(ξᵢ) = σᵢ`）在安全係數 `z` 下的確定性收緊多面體： |
| 545 | `soc_chance_margin` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 二階錐（SOCP）機會約束裕度： |
| 546 | `theorem_chance_constrained` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `cantelli_safety_factor`, `chance_tightened_polytope`, `soc_chance_margin` | 定理 65（`CCF65`）：機會約束單調嵌套、`α ≤ 0.5` 二階錐凸性 vs `α > 0.5` 非凸反例，以及極端偏態分佈下 Cantelli |
| 547 | `mpc_nstep_feasible_sets` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `boolset_to_mask` | 計算給定安全集 `safe` 與終端集 `terminal` 下，視域 `k = 0..horizon` 的 `k` 步可行狀態集序列： |
| 548 | `boolset_cardinality_and_subset` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 計算布林集合的基數 `｜S｜` 與子集關係 `A ⊆ B`。 |
| 549 | `theorem_recursive_feasibility` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `mpc_nstep_feasible_sets`, `boolset_cardinality_and_subset`, `viability_kernel_sparse` | 定理 66（`REC66`）：Kerrigan–Mayne 遞迴可行性定理： |
| 550 | `f_generator_eval` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | — | 計算 Csiszár 生成函數 `f(t)` 在 `t ≥ 0` 處的值（自動處理 `t = 0` 之右極限 `f(0⁺)`）。 |
| 551 | `f_mutual_info` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `f_generator_eval` | 計算 Csiszár `f`-互資訊： |
| 552 | `markov_channel_pushforward` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `stochastic_rows9` | 沿隨機 Markov 通道 `W(z ｜ y)`（`ny × nz` 列隨機矩陣）推進聯合分佈 `P(X,Y)`， |
| 553 | `theorem_f_mutual_info` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `f_mutual_info`, `mutual_info`, `markov_channel_pushforward` | 定理 67（`FMI67`）：五大 `f`-互資訊之非負性、`FKL == @rt.mutual_info`、泛化資料處理不等式（Generalized |
| 554 | `directed_info_2step` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `from_atoms`, `cond_mutual_info` | 計算雙時間步 16 原子聯合分佈 `probs`（索引 `b = x₁ ｜ (y₁<<1) ｜ (x₂<<2) ｜ (y₂<<3)`）的 |
| 555 | `build_causal_2step_dist` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | — | 衍生算法（根據轉移機制構造雙步因果通道並判定因果流向）： |
| 556 | `theorem_directed_info` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `cond_mutual_info`, `directed_info_2step`, `build_causal_2step_dist` | 定理 68（`DMI68`）：Massey–Kramer 資訊守恆分解律 `I(X²→Y²) + I(Y¹→X²) = I(X²;Y²)`， |
| 557 | `requirements` | 需求表 (`r_requirements.mbt`) | `f`, `cond_mutual_info`, `t`, `cond_entropy`, `mutual_info`, `finite` | 全部 155 條需求（01–155），每條皆對應實際執行的 MoonBit 函式與定理。 |
| 558 | `render_requirements_md` | 需求表 (`r_requirements.mbt`) | `requirements` | 輸出為 Markdown 表格（供 CLI 與報告共用） |
| 559 | `table_requirements` | 需求表 (`r_requirements.mbt`) | `requirements` | 輸出為 MdTable（供 CLI 與報告產生器共用） |
| 560 | `render_plain` | 報表 (`r_report.mbt`) | — | [REQ-02] 報告產生器 — 把全部 15 個數學名詞的計算結果輸出成 |
| 561 | `table_theorems` | 報表 (`r_report.mbt`) | `k3_theorem_suite`, `luka_theorem_suite`, `b4_theorem_suite`, `hybrid_theorem_suite`, `entropy_theorem_suite`, `halting_theorem_suite` +… | （見同檔定理或型別說明） |
| 562 | `table_logic` | 報表 (`r_report.mbt`) | `fmt_k3`, `fmt_b4` | （見同檔定理或型別說明） |
| 563 | `fmt_b4` | 報表 (`r_report.mbt`) | — | B₄ 的單字元代號 |
| 564 | `table_busy_beaver` | 報表 (`r_report.mbt`) | `bb1`, `bb2`, `bb3`, `bb4` | （見同檔定理或型別說明） |
| 565 | `bb1` | 報表 (`r_report.mbt`) | `from_tuples` | 1 狀態 BB：A: 0→1RH |
| 566 | `bb2` | 報表 (`r_report.mbt`) | `from_tuples` | 2 狀態 BB（6 步） |
| 567 | `table_entropy_scan` | 報表 (`r_report.mbt`) | `region_scan`, `dfz_family` | （見同檔定理或型別說明） |
| 568 | `table_kernel` | 報表 (`r_report.mbt`) | `controlled_invariant_kernel`, `kernel_stats` | （見同檔定理或型別說明） |
| 569 | `table_reach_accuracy` | 報表 (`r_report.mbt`) | `hybrid_reach_hull` | （見同檔定理或型別說明） |
| 570 | `table_pareto` | 報表 (`r_report.mbt`) | `design_pareto` | （見同檔定理或型別說明） |
| 571 | `table_feasibility` | 報表 (`r_report.mbt`) | `pocs_project`, `farkas_search` | （見同檔定理或型別說明） |
| 572 | `render_report` | 報表 (`r_report.mbt`) | `table_requirements`, `table_logic`, `table_busy_beaver`, `table_entropy_scan`, `table_reach_accuracy`, `table_kernel` +… | 完整報告（Markdown），由 CLI 印出 |
| 573 | `extension_theorems` | 報表 (`r_report.mbt`) | `theorem_kl_properties`, `theorem_cmi_identities`, `theorem_interaction_info`, `theorem_clf`, `theorem_clf_sampled`, `theorem_vlf` +… | （見同檔定理或型別說明） |
| 574 | `extension_theorems3` | 報表 (`r_report.mbt`) | `theorem_zonotope`, `theorem_hj`, `theorem_support_function`, `theorem_forward_backward`, `theorem_controllability`, `theorem_inductive_invariant` +… | （見同檔定理或型別說明） |
| 575 | `limitation_resolutions4` | 第 4 回合報表 (`r_report4.mbt`) | `theorem_interval_cegar_nd`, `theorem_entropy_nongaussian`, `bounded_halting_refutation`, `theorem_tau_projection`, `theorem_mlf_multimode`, `theorem_hocbf_relative_degree` +… | # 第四輪報告：限制消解 + 名詞 49–51 |
| 576 | `causal_theorems4` | 第 4 回合報表 (`r_report4.mbt`) | `theorem_scm`, `theorem_two_sls`, `theorem_dsem` | 名詞 49–51 的三個主定理。 |
| 577 | `extension_theorems4` | 第 4 回合報表 (`r_report4.mbt`) | `causal_theorems4`, `limitation_resolutions4` | 全部第四輪定理（20 條）：3 條新名詞 + 17 條限制消解。 |
| 578 | `table_functions4` | 第 4 回合報表 (`r_report4.mbt`) | — | 核心新函式表：功用、依賴函式、相關定理。 |
| 579 | `render_report4` | 第 4 回合報表 (`r_report4.mbt`) | `causal_theorems4`, `limitation_resolutions4`, `table_extension_fn`, `table_functions4` | 產生 `report4.md`：簡文、限制消解表、函式表、名詞 49–51 定理表。 |
| 580 | `extension_theorems5` | 第 5 回合報表 (`r_report5.mbt`) | `theorem_refinement_subtyping`, `theorem_pi_dependent_dimension`, `theorem_sigma_witness_duality`, `theorem_interval_zono_cegar_bridge`, `theorem_tarski_park_duality`, `theorem_symbolic_lyap_cbf_comparison` +… | # 第五輪報表（`report5.md`）：停用 Python、精煉／依賴型別（46–48）與跨回合結構定形 |
| 581 | `table_arch5_pillars` | 第 5 回合報表 (`r_report5.mbt`) | `theorem_refinement_subtyping`, `theorem_pi_dependent_dimension`, `theorem_sigma_witness_duality`, `theorem_interval_zono_cegar_bridge`, `theorem_tarski_park_duality`, `theorem_symbolic_lyap_cbf_comparison` +… | 五大跨回合結構支柱與型別契約骨幹對照表。 |
| 582 | `table_functions5` | 第 5 回合報表 (`r_report5.mbt`) | — | 第五輪新增與結構重構之函式總表（含功用、依賴函式、相關定理）。 |
| 583 | `render_report5` | 第 5 回合報表 (`r_report5.mbt`) | `extension_theorems5`, `requirements`, `scm_iv_model`, `table_arch5_pillars`, `partial`, `table_functions5` +… | 產生第五輪完整報告（`report5.md` 內容）。 |
| 584 | `extension_theorems6` | 第 6 回合報表 (`r_report6.mbt`) | `theorem_heyting_ipl`, `theorem_mv_algebra`, `theorem_paraconsistent`, `theorem_event_triggered`, `theorem_sliding_mode`, `theorem_mdp_kernel` +… | # 第六輪報告產生器（`report6.md`）：名詞 52–68（代數邏輯、事件／滑動／Markov 轉變、條件熵家族、可判定邊界、帕累托／機會／遞迴 |
| 585 | `table_terms6_overview` | 第 6 回合報表 (`r_report6.mbt`) | `cond_mutual_info` | 第六輪 17 個數學名詞（52–68）之「數學結構 × 計算機定義 × 衍生算法 × 推論定理」總覽表。 |
| 586 | `table_functions6` | 第 6 回合報表 (`r_report6.mbt`) | `cond_entropy`, `mutual_info`, `cond_mutual_info` | 第六輪全部新公開函式總表（函式名稱 × 所屬模組 × 功用說明 × 依賴函式 × 相關定理）。 |
| 587 | `table_audit6` | 第 6 回合報表 (`r_report6.mbt`) | — | 第六輪除錯、去重、減技術債與清死碼審計表。 |
| 588 | `render_report6` | 第 6 回合報表 (`r_report6.mbt`) | `extension_theorems6`, `cond_entropy`, `table_terms6_overview`, `table_functions6`, `table_extension_fn`, `table_audit6` | 產生第六輪完整報告（`report6.md` 內容）。 |
| 589 | `run_action` | r_action_run.mbt (`r_action_run.mbt`) | `find_action`, `run_spec`, `wrap`, `fail` | 單點執行：`run_action(specs, id)` → `ActionOutcome`。 |
| 590 | `run_spec` | r_action_run.mbt (`r_action_run.mbt`) | `run_theorems`, `run_theorem_rf`, `run_lookup`, `run_macro`, `run_meta` | 依 `ActionKind` dispatch。 |
| 591 | `run_theorems` | r_action_run.mbt (`r_action_run.mbt`) | `suite_cert`, `named_cert`, `wrap_outcome`, `wrap`, `fail`, `theorem_lipschitz` +… | `Theorems`：呼叫 `fn() -> Cert` 或 `fn(rf) -> Cert` 兩型定理。 |
| 592 | `run_theorem_rf` | r_action_run.mbt (`r_action_run.mbt`) | `suite_cert`, `named_cert`, `wrap_outcome`, `wrap`, `fail`, `theorem_heyting_ipl` +… | `TheoremRf`：`fn(RegFile16) -> Cert` 型定理。 |
| 593 | `run_lookup` | r_action_run.mbt (`r_action_run.mbt`) | `proof_contract_count`, `wrap_outcome` | `Lookup`：檢索動作（名詞/契約/函式）。回傳命中數作為證書主體。 |
| 594 | `run_meta` | r_action_run.mbt (`r_action_run.mbt`) | `proof13_status_live`, `suite_stats_live`, `proof_gate_cert`, `resume_all_cuts_cert11`, `fail`, `wrap_outcome` | `Meta`：元動作。 |
| 595 | `run_macro` | r_action_run.mbt (`r_action_run.mbt`) | `run_action`, `wrap`, `fail`, `meet`, `evidence_tier_min` | `Macro`：依 `sub_actions` 遞迴執行，並以 `WeightedCert::meet` 合取。 |
| 596 | `wrap_outcome` | r_action_run.mbt (`r_action_run.mbt`) | `proof13_status_live`, `proof13_expected_source_hash`, `formal`, `wrap` | 把 `Cert` 包成 `WeightedCert`；E4 動作一律走 `WeightedCert::formal` |
| 597 | `run_all_tier1` | r_action_run.mbt (`r_action_run.mbt`) | `run_action` | 全量自檢：執行全部 Tier-1 動作（不含巨集，避免遞迴重複執行）， |
| 598 | `named_cert` | r_action_run.mbt (`r_action_run.mbt`) | `domain_pairs` | 具名憑證解析：`fn_name` 形如 `suite:<KEY>` 時，於該域的既有案例套件 |
| 599 | `suite_cert` | r_action_run.mbt (`r_action_run.mbt`) | `wrap`, `fail` | `fn_name` 為空 ⇒ 失敗即閉（不得以任意憑證充數）。 |
| 600 | `domain_pairs` | r_action_run.mbt (`r_action_run.mbt`) | `round12_methods`, `round14_methods`, `zip_unnamed`, `k3_theorem_suite`, `round8_examples`, `extension_theorems6` +… | 各域「具名憑證清單」：`(案例名, Cert)`，全部取自既有輸出。 |
| 601 | `zip_unnamed` | r_action_run.mbt (`r_action_run.mbt`) | — | 無名套件 → 以序號造名（僅供 `suite:` 查找的域用；不參與隨機挑選）。 |
| 602 | `suite_stats_live` | r_action_run.mbt (`r_action_run.mbt`) | `proof_coverage13` | 定理套件統計（用於 `meta.suite_status`）。 |
| 603 | `proof_gate_cert` | r_action_run.mbt (`r_action_run.mbt`) | `proof13_status_live`, `proof_coverage13`, `proof13_bound` | Phase 3 薄封裝：證明 gate 憑證（既有 `proof13_*` 之上，不新增語義）。 |
| 604 | `proof_contracts_cert` | r_action_run.mbt (`r_action_run.mbt`) | `proof_contract_count` | 證明契約憑證：`contracts` 邊計數（既有 `graph_stats.json` 語義）。 |
| 605 | `proof_verify_cert` | r_action_run.mbt (`r_action_run.mbt`) | `proof13_status_live`, `all_proved13`, `proof13_bound` | 證明驗證憑證：以 `proof13_items13` 全數 `proved` 為 E4 條件。 |
| 606 | `proof_contract_count` | r_action_run.mbt (`r_action_run.mbt`) | `contract_checker_cert11` | 契約檢索命中數：以 `contract_checker_cert11` 的檢查項數為準 |
| 607 | `all_actions` | r_actions.mbt (`r_actions.mbt`) | `domain_actions`, `macro_actions`, `meta_actions` | 產生全部 Tier-1/2/3 動作。這是唯一資料源；`tools/gen_actions.mbt` |
| 608 | `domain_actions` | r_actions.mbt (`r_actions.mbt`) | — | 9 大域的 65 個 Tier-1 動作。 |
| 609 | `macro_actions` | r_actions.mbt (`r_actions.mbt`) | — | 15 條 Tier-2 巨集管線（規劃書 §4.3 的 6 條核心 + 9 條擴充）。 |
| 610 | `meta_actions` | r_actions.mbt (`r_actions.mbt`) | — | 6 個 Tier-3 元動作：`kb.search · route.domain · session.checkpoint · |
| 611 | `concept_coverage` | r_actions.mbt (`r_actions.mbt`) | `concept_total` | 動作總數。 |
| 612 | `reachability_percent` | r_actions.mbt (`r_actions.mbt`) | `concept_coverage` | 硬門檻：`concept_total()` 個名詞的可達率（百分比，整數）。 |
| 613 | `uncovered_concepts` | r_actions.mbt (`r_actions.mbt`) | `concept_coverage` | 未被任何動作覆蓋的名詞（回傳 `["07", …]`；理想為空）。 |
| 614 | `find_action` | r_actions.mbt (`r_actions.mbt`) | — | 依 ID 找動作。 |
| 615 | `actions_in_domain` | r_actions.mbt (`r_actions.mbt`) | — | 依域過濾（供 `route.domain` 動態展開 top-K）。 |
| 616 | `domain_ids` | r_actions.mbt (`r_actions.mbt`) | — | 9 大域 + meta 的域 ID 清單（固定順序）。 |
| 617 | `concept_total` | r_actions.mbt (`r_actions.mbt`) | — | 名詞總數（155，由 `tools/concepts_data.mbt` 釘死）。 |
| 618 | `covered_concept_count` | r_actions.mbt (`r_actions.mbt`) | `concept_coverage` | 已被動作引用到的不重複名詞數。 |
| 619 | `ct17_tools17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 四個工具（數值為本輪選定的替代模型，不是實測耗時）： |
| 620 | `ct17_sigmoid17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 數值穩定的 sigmoid（`｜z｜ > 40` 時夾鉗，避免 exp 溢位）。 |
| 621 | `ct17_eps_star17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | E4 半徑 `ε* = 0.05`（殘差進到這個尺度就算「已驗證」）。 |
| 622 | `ct17_beta17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 溫度 `β = 2`：β = 1 時「純效率貪心」在過渡帶會略微劣化靜態 |
| 623 | `ct17_tool_rate17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_eps_star17`, `ct17_sigmoid17` | 工具在殘差 `e` 下的單步收縮率： |
| 624 | `ct17_blend17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tool_rate17` | 混合單步收縮率 `q(e) = Σ_i m_i ρ_i(e)`（質量加權）。 |
| 625 | `ct17_static_mass17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 靜態分配（基線）：一次定死，不隨殘差改變。`z3 40% / why3 30% / prove 5% / moonc 25%`。 |
| 626 | `ct17_adaptive_mass17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tool_rate17` | 自適應調度：`m_i ∝ exp(β · (−ln ρ_i(e)) / cost_i)`。 |
| 627 | `ct17_reversed_mass17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tool_rate17` | 負向對照：把「效率最高」換成「效率最低」——同樣是動態，但方向反了。 |
| 628 | `ct17_loop17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_static_mass17`, `ct17_adaptive_mass17`, `ct17_beta17`, `ct17_reversed_mass17`, `ct17_blend17` | 跑修補迴圈：`e_{k+1} = q(e_k)·e_k`，`m` 由 `mode` 決定 |
| 629 | `ct17_speed_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tools17`, `ct17_loop17` | 收斂速度：五個起點，靜態 vs 自適應的步數與算力。 |
| 630 | `ct17_adapt_basin_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tools17`, `ct17_loop17`, `ct17_blend17`, `ct17_static_mass17`, `ct17_adaptive_mass17`, `ct17_beta17` | 吸引域不變：三件事一起檢查。 |
| 631 | `ct17_schedule_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tools17`, `ct17_adaptive_mass17`, `ct17_beta17`, `ct17_loop17` | 調度目錄：質量真的搬過去了嗎？ |
| 632 | `ct17_reversed_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_tools17`, `ct17_loop17` | 負向對照：反置分配（把份額給效率最低的工具）必須更慢， |
| 633 | `ct17_lease_mass17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_stage_table17` | 租借後的分配：`a(θ) = (1−θ)·mass + θ·(1/n)`。 |
| 634 | `ct17_spectral_radius17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_x0`, `ct17_dist` | 冪迭代估譜半徑 `ρ(J)`（30 次，固定起點）。 |
| 635 | `ct17_lease_lambda17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 分配 `a` 的最大衰減率 `λmax = 1 + 4·max a`。 |
| 636 | `ct17_lease_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_lease_mass17`, `ct17_spectral_radius17`, `ct17_lease_lambda17` | 租借憑證：固定 `h = 0.9`（在原始分配的 CFL 上限 `2/2.1645 = 0.924` 之內）， |
| 637 | `ct17_lease_basin_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_lease_mass17`, `ct17_spectral_radius17`, `ct17_dist`, `ct17_lease_step17` | 吸引域（球不變）：對任意初始半徑 `R`，只要 `ρ(J) < 1`，球 `{‖u‖ ≤ R}` |
| 638 | `ct17_lease_step17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 用指定分配 `a` 走一步佔用場（與 `ct17_project_step` 同構，但 `λ` 由 `a` 給）。 |
| 639 | `ct17_link_cert17` | r_adapt17.mbt (`r_adapt17.mbt`) | — | 接線憑證：把 155 的調度放回 04／108／116／118 的既有語義上，逐一數值對帳。 |
| 640 | `round17_adapt_examples` | r_adapt17.mbt (`r_adapt17.mbt`) | `ct17_speed_cert17`, `ct17_adapt_basin_cert17`, `ct17_schedule_cert17`, `ct17_reversed_cert17`, `ct17_lease_cert17`, `ct17_lease_basin_cert17` +… | 第十七輪（續）案例：名詞 155 的六條憑證。 |
| 641 | `session_apply11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 狀態轉移（確定性、無副作用）。 |
| 642 | `op_key11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 冪等鍵：由 (turn, op) 決定；重放時若鍵相同可跳過重複套用。 |
| 643 | `session_run11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `session_apply11` | 無故障運行：依序套用全部操作。 |
| 644 | `session_resume11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `op_key11`, `session_apply11` | 恢復運行：在斷點 at 處中斷（只套用前 at 個），由外部狀態 st 恢復並重放其餘。 |
| 645 | `session_ops11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 以固定種子產生 n 個隨機操作。 |
| 646 | `session_eq11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 狀態相等（三欄）。 |
| 647 | `resume_all_cuts_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `session_ops11`, `session_run11`, `session_apply11`, `op_key11`, `session_resume11`, `session_eq11` | 124 證書 A：任意斷點可恢復 —— 100 條長度 40 的操作流，對每個可能的斷點 |
| 648 | `effects_at_least_once11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 外送效果的總量（以 kind==0 的置入計數）：at-least-once 語意下， |
| 649 | `effects_exactly_once11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `op_key11`, `contains_key11`, `session_apply11` | exactly-once（冪等鍵去重）下的效果總量 = 相異鍵數。 |
| 650 | `contains_key11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | Int64 陣列是否含某鍵。 |
| 651 | `protocol_necessity_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `session_ops11`, `effects_exactly_once11`, `effects_at_least_once11` | 124 證書 B：協議必要性 —— 對 30 條操作流的每一個外送型斷點， |
| 652 | `policy_level11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 政策層級：2 = 不可違反、1 = 需核准、0 = 可自由。 |
| 653 | `audit_trace11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `policy_level11` | 軌跡合法性：任一行動層級 ≥ 2，或層級 1 未經核准，即違規。 |
| 654 | `governance_audit_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `contains_int11`, `audit_trace11` | 125 證書 A：治理稽核的精確性 —— 120 條長度 30 的軌跡，注入 k ∈ {0,1,3,5} 個硬違規， |
| 655 | `contains_int11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 陣列是否含某整數。 |
| 656 | `policy_monotone11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `policy_level11` | 分層單調性檢查：對同一軌跡，「收緊政策」（把層級 1 升到 2）只會增加違規數，不會減少。 |
| 657 | `policy_monotone_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `policy_monotone11` | 125 證書 B：政策收緊的單調性 —— 200 條隨機軌跡上， |
| 658 | `evidence_bound11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 證據下界（Monin–Deau 型）：n 條軌跡零違規時，容許的「隱藏違規率」上界 |
| 659 | `governance_evidence_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `evidence_bound11` | 125 證書 C：治理聲明的證據邊界 —— 同一 α=0.05， |
| 660 | `grid_safe11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 5×5 格點世界：危險格（越界視為危險）。 |
| 661 | `grid_goal_data11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 目標價值表（平行陣列）：gx、gy、value。 |
| 662 | `eval_path11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `grid_goal_data11`, `grid_safe11` | 策略評估：回傳 (總價值, 踏入危險次數)。路徑為連續格點序列；越界/危險格即累計。 |
| 663 | `guarded_plan11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `grid_goal_data11`, `bfs_path11` | 受限策略：在「只走安全格」的約束下，以 BFS 找起點到目標的可行路徑價值。 |
| 664 | `bfs_path11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `grid_safe11` | 在安全格上 BFS 的最短路徑（4-連通）；不可達回傳空。 |
| 665 | `guardrail_invariance_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `guarded_plan11`, `eval_path11` | 132 證書 A：護欄不變性 —— 由 (0,0)、(4,1)、(2,0) 三個起點出發的受限路徑， |
| 666 | `guardrail_tradeoff_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `guarded_plan11`, `eval_path11` | 132 證書 B：護欄的「代價」—— 從 (0,0) 到 (4,4)（價值 7）的受限路徑必須繞過對角危險帶： |
| 667 | `check_contract11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 契約在樣本集合上的驗證：對 n 個均勻樣本，檢查 pre ⇒ post(f(x), x)；回傳反例數。 |
| 668 | `compose_contracts11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 契約組合：兩個契約串接（若 c1.post 不被 c2.pre 接受，則組合不成立）。 |
| 669 | `contract_checker_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `compose_contracts11`, `check_contract11` | 136 證書 A：契約檢查的精確性 —— 對 3 組合法的 + 1 組刻意錯誤的契約， |
| 670 | `weakest_pre11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 最弱前置條件（離散化版本）：對後置 Q = [y ≥ 0.95]，求 f(x)=x+0.1 的 wp |
| 671 | `weakest_pre_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `weakest_pre11` | 136 證書 B：最弱前置的精確性 —— wp([y≥0.95], x+0.1) = 0.85； |
| 672 | `runtime_guard11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 運行時護欄檢查器：對呼叫序列檢查「每次呼叫皆滿足前置」，違反即拒絕。 |
| 673 | `runtime_guard_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `runtime_guard11` | 136 證書 C：動態護欄與靜態契約一致 —— 200 個隨機輸入中， |
| 674 | `json_field_str` | r_agent_kb.mbt (`r_agent_kb.mbt`) | — | 從扁平 JSON 物件取字串欄位 `"key":"value"`。 |
| 675 | `load_weights_snapshot` | r_agent_kb.mbt (`r_agent_kb.mbt`) | `json_field_str` | 載入 `agent/weights_snapshot.json` 為 `FnRecord` 清單。 |
| 676 | `load_concepts` | r_agent_kb.mbt (`r_agent_kb.mbt`) | `json_field_str` | 載入 `agent/kb.json` 的概念段。 |
| 677 | `FnRecord::to_candidate` | r_agent_kb.mbt (`r_agent_kb.mbt`) | `evidence_tier_of_rank` | 由 `FnRecord` 轉成路由候選。 |
| 678 | `kb_tokenize` | r_agent_retrieval.mbt (`r_agent_retrieval.mbt`) | — | 分詞：英數連續段轉小寫，`::` 與駝峰皆切開；其餘（含中文）略過。 |
| 679 | `build_docs` | r_agent_retrieval.mbt (`r_agent_retrieval.mbt`) | `load_weights_snapshot`, `load_concepts`, `load_functions_from_kb`, `kb_tokenize` | 建索引：把 `kb.json` 原文 + 權重快照原文 → 文檔集合。 |
| 680 | `load_functions_from_kb` | r_agent_retrieval.mbt (`r_agent_retrieval.mbt`) | `json_field_str` | 從 `kb.json` 的 `functions` 段抽 `(id, name, file)`。 |
| 681 | `bm25_search` | r_agent_retrieval.mbt (`r_agent_retrieval.mbt`) | `kb_tokenize` | BM25 檢索：`k1 = 1.2`、`b = 0.75`。 |
| 682 | `rpc_handle_line` | r_agent_rpc.mbt (`r_agent_rpc.mbt`) | `json_field_str`, `rpc_answer_json` | Phase 3：`agent-rpc` 單點 NDJSON stdio 協定（規劃書 §7 Phase 3）。 |
| 683 | `rpc_answer_json` | r_agent_rpc.mbt (`r_agent_rpc.mbt`) | `ask`, `intent_name`, `b4_name` | （見同檔定理或型別說明） |
| 684 | `intent_name` | r_agent_rpc.mbt (`r_agent_rpc.mbt`) | — | （見同檔定理或型別說明） |
| 685 | `split_lines` | r_agent_rpc.mbt (`r_agent_rpc.mbt`) | — | 把多行輸入切行（略過空行）。 |
| 686 | `rpc_batch` | r_agent_rpc.mbt (`r_agent_rpc.mbt`) | `split_lines`, `rpc_handle_line` | 批次處理（`agent-rpc --batch` 與測試共用）。 |
| 687 | `parse_tier_claim` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 解析使用者輸入：抽取自稱等級（E0–E4）與意圖。 |
| 688 | `classify_intent` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 意圖分類。 |
| 689 | `BeliefMachine::new` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | （見同檔定理或型別說明） |
| 690 | `BeliefMachine::observe` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 融合一輪證據：採用 Belnap 資訊序的 `⊕`（知識單調遞增）。 |
| 691 | `BeliefMachine::honest` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 誠實性：曾見衝突 ⇒ 終態不得為 T（B 必須保留到人工裁決）。 |
| 692 | `dual_path_verdict` | r_agent_s2.mbt (`r_agent_s2.mbt`) | `evidence_tier_min`, `dual_check` | 雙路徑判定：兩條獨立憑證 → `(B₄ 信念, 等級)`。 |
| 693 | `cert_of_action` | r_agent_s2.mbt (`r_agent_s2.mbt`) | `run_action` | 高層封裝：跑一個動作取得憑證（E0 動作也照跑，讓使用者看見「只有敘事」）。 |
| 694 | `route_two_paths` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 路徑 A（形式/定理） 與 路徑 B（檢索/覆蓋） 的選擇： |
| 695 | `ask` | r_agent_s2.mbt (`r_agent_s2.mbt`) | `classify_intent`, `parse_tier_claim`, `proof13_bound`, `proof13_status_live`, `route_two_paths`, `cert_of_action` +… | 主裁決：`ask` 是整個 Phase 4 的唯一入口。 |
| 696 | `detect_repeat_cycle` | r_agent_s2.mbt (`r_agent_s2.mbt`) | `find_cycle11` | 迴圈偵測：給定一次會話中的查詢序列，建構「查詢 → 下一查詢」圖， |
| 697 | `AgentSession::new` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | （見同檔定理或型別說明） |
| 698 | `AgentSession::step` | r_agent_s2.mbt (`r_agent_s2.mbt`) | `ask`, `op_key11`, `contains_key11`, `query_seen`, `session_apply11`, `b4_name` | 執行一步：`op` 由意圖驅動（Prove ⇒ kind 0、Search ⇒ 1、Explain ⇒ 2、Unknown ⇒ 3）。 |
| 699 | `b4_name` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | （見同檔定理或型別說明） |
| 700 | `audit_chain_ok` | r_agent_s2.mbt (`r_agent_s2.mbt`) | `b4_name` | 審計鏈驗證：重算每一步的雜湊，必須與記錄一致。 |
| 701 | `assert_no_relax` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 單調策略斷言：一次會話中，失敗（非 accepted）不得使後續步驟 |
| 702 | `query_seen` | r_agent_s2.mbt (`r_agent_s2.mbt`) | — | 查詢是否已在本會話中出現（斷點重放的副作用防線）。 |
| 703 | `selftest_all` | r_agent_selftest.mbt (`r_agent_selftest.mbt`) | `reachability_percent`, `uncovered_concepts`, `run_all_tier1`, `ask`, `run_action`, `claim_guard` +… | 全部自檢（順序固定 ⇒ 輸出可 diff）。 |
| 704 | `read_text_or_empty` | r_agent_selftest.mbt (`r_agent_selftest.mbt`) | — | 檔案讀取（失敗時回空字串，使自檢在缺少產物時明確 FAIL 而非 crash）。 |
| 705 | `render_selftest` | r_agent_selftest.mbt (`r_agent_selftest.mbt`) | — | 渲染自檢報告：`(通過數, 總數, 文字)`。 |
| 706 | `linear_mediation8` | 96-98 中介與測量、混合模型 (`r_causal8.mbt`) | — | 96：線性無交互中介 SCM：M=aX+uM，Y=cX+bM+uY。 |
| 707 | `measurement_invariance8` | 96-98 中介與測量、混合模型 (`r_causal8.mbt`) | — | 97：配置、度量、截距、嚴格測量恆等性之巢狀檢驗。 |
| 708 | `mixture_mediation8` | 96-98 中介與測量、混合模型 (`r_causal8.mbt`) | — | 98：已知潛在類別權重與各類中介係數下，計算類別平均效果。 |
| 709 | `safety_filter_qp_solve` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | — | 雙約束安全濾波器二次規劃求解器（`safety_filter_qp_solve`）： |
| 710 | `theorem_safety_filter_qp` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `safety_filter_qp_solve`, `hj2d_linf`, `f` | 定理 73（`SFQP73`）：CBF-CLF-QP 與 `@rt.cbf_qp_project` 退化一致性、硬衝突下鬆弛可行性與 KKT 認證、以及 |
| 711 | `acbf_step_control` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | — | 自適應控制障蔽函數（aCBF）單步控制器與參數適應律（`acbf_step_control`）： |
| 712 | `theorem_adaptive_cbf` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `f`, `acbf_step_control` | 定理 74（`ACBF74`）：Taylor–Ames 自適應李導數對消恆等式（殘差 $= 0$）、未知強漂移下名義 CBF 越界反例 vs aCBF  |
| 713 | `dd_cbf_uncertainty_lcb` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | — | 數據驅動李導數下界：取最近觀測值減去 Lipschitz 常數乘距離及逐點噪聲上界。 |
| 714 | `dd_cbf_filter_step` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `dd_cbf_uncertainty_lcb` | 結合 `dd_cbf_uncertainty_lcb` 與 `@rt.cbf_qp_project` 之數據驅動安全濾波單步求解。 |
| 715 | `theorem_data_driven_cbf` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `dd_cbf_uncertainty_lcb`, `dd_cbf_filter_step` | 定理 75（`DDCBF75`）：數據驅動下界 100% 包絡覆蓋（`@rt.empirical_coverage`）、樣本數 $N=5\to 25\t |
| 716 | `EvidenceTier::weight` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | 等級 → 權重（與 `agent/weights.toml` 的 `[evidence_tier]` 同源； |
| 717 | `EvidenceTier::rank` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | 序數（0–4），供 `min` 傳播與排序使用。 |
| 718 | `evidence_tier_of_rank` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | 依序數還原等級（越界夾在 E0/E4 之間，保持全序封閉）。 |
| 719 | `evidence_tier_min` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | `evidence_tier_of_rank` | 最弱環節（`min`）：複合計畫的證據等級。 |
| 720 | `evidence_tier_max` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | `evidence_tier_of_rank` | 最強環節（`max`）：同一結論的多路獨立證據可升級。 |
| 721 | `BeliefState::from_b4` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | `B4` → `BeliefState`（T→T、F→F、U→N、B→B）。 |
| 722 | `BeliefState::to_b4` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | `BeliefState` → `B4`（往返一致）。 |
| 723 | `margin_weight` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | 裕度 → 權重的 sigmoid 壓縮：`w_margin = σ(slack / τ)`， |
| 724 | `WeightedCert::wrap` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | `margin_weight` | 由原生憑證升級為加權憑證：`w_evid` 與 `w_margin` 自動導出。 |
| 725 | `WeightedCert::formal` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | `proof13_bound`, `wrap` | E4 專用建構器：只有 `proof.proof.json` 綁定通過（`BoundToSource`） |
| 726 | `WeightedCert::meet` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | `cert_and`, `evidence_tier_min`, `margin_weight` | 複合計畫憑證：`holds` 取合取、`slack` 取最小值、`tier` 取最弱環節， |
| 727 | `dual_check` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | `evidence_tier_max`, `evidence_tier_min` | 雙路徑交叉驗證（§3.5 Step 4）：兩條獨立演算法路徑的結果比對。 |
| 728 | `WeightedCert::line` | r_cert_weighted.mbt (`r_cert_weighted.mbt`) | — | 加權憑證的单行摘要（CLI 與報告共用）。 |
| 729 | `GenResidual18::norm` | r_codegen18.mbt (`r_codegen18.mbt`) | — | 殘差向量 `‖e‖`＝三維歐氏範數（刻意不取加權和，避免用權重掩蓋某一維）。 |
| 730 | `measure_residual18` | r_codegen18.mbt (`r_codegen18.mbt`) | `resolve_stub18` | 由「已存在符號 + 被引用名 + 生成物 + 動作宣稱」量一次殘差。 |
| 731 | `resolve_stub18` | r_codegen18.mbt (`r_codegen18.mbt`) | — | 短名 → 定義 id 清單（`::name` 結尾；方法名 `T::m` 用 `::m` 尾比對）。 |
| 732 | `project_step18` | r_codegen18.mbt (`r_codegen18.mbt`) | `resolve_stub18` | 投影算子 `P` 的一步：把 `P` 想成「編譯器／型別檢查」在符號層的投影。 |
| 733 | `codegen_cert18` | r_codegen18.mbt (`r_codegen18.mbt`) | `measure_residual18`, `project_step18`, `resolve_stub18` | 不動點憑證 CODEGEN18。 |
| 734 | `ct17_layer` | r_cont17.mbt (`r_cont17.mbt`) | — | 層建構子。 |
| 735 | `ct17_qwen_layers` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_layer` | Qwen3.5-0.8B 的文字塔：24 層，`layer_types` 每 4 層一個 `full_attention` |
| 736 | `ct17_layer_params` | r_cont17.mbt (`r_cont17.mbt`) | — | 單層參數量。數字逐項對齊 safetensors 的張量形狀（見 `docs/qwen35_0_8b_decomposition.md`）： |
| 737 | `ct17_mtp_params17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_layer_params`, `ct17_layer` | MTP 頭（多步預測）：`mtp.fc` 1024×2048、1 個全注意力層（18,352,640）、 |
| 738 | `ct17_vision_params17` | r_cont17.mbt (`r_cont17.mbt`) | — | 視覺塔（12 個 ViT 塊 + patch embed + pos_embed + merger）= 100,592,896。 |
| 739 | `ct17_text_params17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_qwen_layers`, `ct17_layer_params`, `ct17_mtp_params17` | 文字塔總參數 = 綁定嵌入（248,320×1024）＋ 24 層 ＋ 最終 RMSNorm ＋ MTP 頭。 |
| 740 | `ct17_official_total17` | r_cont17.mbt (`r_cont17.mbt`) | — | 官方 safetensors 的總參數（`expand[]=safetensors` 回報的 873,438,784）， |
| 741 | `ct17_net` | r_cont17.mbt (`r_cont17.mbt`) | — | 網路契約 `[REQ-152]`：`depth ≥ 1`、`width ≥ 1`、`0 < γ ≤ 1`、`0 ≤ κ < depth`。 |
| 742 | `ct17_weight` | r_cont17.mbt (`r_cont17.mbt`) | — | 決定性權重產生器：`W_k[i][j]` 由 splitmix64 從 `(k, i, j)` 派生， |
| 743 | `ct17_layer_drift` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_weight` | 第 `k` 層的漂移 `f_k(x) = γ·(tanh(W_k x + b_k) − x)`。 |
| 744 | `ct17_layer_map` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_layer_drift` | 離散層映射 `F_k(x) = x + f_k(x)`（Transformer 的一個殘差塊）。 |
| 745 | `ct17_field` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_layer_drift` | 連續場 `f(x, s)`：對 `κ`-鄰域的層做平均，`s` 可為任意實數。 |
| 746 | `ct17_field_smooth` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_layer_drift` | 平滑場 `f̃(x, s)`：把層權重換成解析權重 |
| 747 | `ct17_lip_bound` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_weight` | 場的 Lipschitz 上界：`‖f‖_Lip ≤ γ(1 + max_i Σ_j ｜W_ij｜)` |
| 748 | `ct17_discrete_stack` | r_cont17.mbt (`r_cont17.mbt`) | — | 離散堆疊：`x_{l+1} = F_l(x_l)`，逐層套用（尾遞迴版）。 |
| 749 | `ct17_integrate_from` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_field` | RK4 積分 `ẋ = f(x, s)` 從 `s0` 到 `s1`（`steps` 等分）。 |
| 750 | `ct17_integrate_smooth` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_field_smooth` | 以平滑場做 RK4 積分 `s ∈ [0, depth]`（用於階數量測）。 |
| 751 | `ct17_integrate` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_integrate_from` | RK4 積分 `s ∈ [0, depth]`。 |
| 752 | `ct17_dist` | r_cont17.mbt (`r_cont17.mbt`) | — | 歐氏距離（憑證共用）。 |
| 753 | `ct17_x0` | r_cont17.mbt (`r_cont17.mbt`) | — | 固定種子初值（可重現）。 |
| 754 | `ct17_lift_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_net`, `ct17_x0`, `ct17_integrate_smooth`, `ct17_dist`, `ct17_integrate`, `ct17_integrate_from` | `lift`：兩側的階數。 |
| 755 | `ct17_layer_exact_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_net`, `ct17_x0`, `ct17_field`, `ct17_layer_drift`, `ct17_dist`, `f` | `layer_exact`：κ=0 時，連續場在整數時刻 `s = k` 上逐位等於第 k 層漂移 |
| 756 | `ct17_semigroup_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_net`, `ct17_x0`, `ct17_integrate_from`, `ct17_dist` | `semigroup`：一致起點的流性質 `Φ_{s0→s1}∘Φ_{s0→s0'} = Φ_{s0→s1}`。 |
| 757 | `ct17_contraction_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_net`, `ct17_x0`, `ct17_dist`, `ct17_integrate`, `ct17_lip_bound` | `contraction`：`γ(1+max row sum) < 1` 時場壓縮，任意兩初值的距離單調不增 |
| 758 | `ct17_stage_table17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_official_total17`, `ct17_qwen_layers`, `ct17_layer_params`, `ct17_mtp_params17`, `ct17_vision_params17` | 把整個 0.8B 切成 27 個佔用向量：1 個狀態（綁定嵌入，文字塔的 33.6%） |
| 759 | `ct17_stage_mass_sum17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_stage_table17` | 場流量總量：Σ mass（必須為 1）。 |
| 760 | `ct17_project_step` | r_cont17.mbt (`r_cont17.mbt`) | — | 「把整個專案當時間系統」的場：狀態 = 佔用向量 `u ∈ ℝⁿ`， |
| 761 | `ct17_lambda_max17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_stage_table17` | 佔用場的最大衰減率 `λmax = 1 + 4·max mass`（狀態嵌入最大）。 |
| 762 | `ct17_project_flow` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_project_step` | 把佔用動力學積分 `steps` 步（Euler；供 CFL 與不變性檢查）。 |
| 763 | `ct17_cfl_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_stage_table17`, `ct17_lambda_max17`, `ct17_x0`, `ct17_project_flow`, `ct17_dist` | CFL 憑證：顯式 Euler 穩定要求 `h·λmax ≤ 2`。超過時軌跡反號振盪／發散 |
| 764 | `ct17_occupancy_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_stage_table17`, `ct17_stage_mass_sum17`, `ct17_official_total17`, `ct17_qwen_layers`, `ct17_layer_params`, `ct17_text_params17` +… | 佔用分解憑證（精確等式，不是近似）： |
| 765 | `ct17_fixed_residual` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_field` | 誤差場的不動點殘差：`‖f(x*)‖`（`f` = 一輪修補／證明造成的位移）。 |
| 766 | `ct17_basin_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_net`, `ct17_layer_map`, `ct17_dist` | 吸引域憑證：若每步 `‖F(x)−x*‖ ≤ q‖x−x*‖`（q < 1），則 E4 半徑球 |
| 767 | `ct17_bind_cert17` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_net`, `ct17_fixed_residual` | 綁定憑證：把 E4 契約看成「殘差 = 0 的吸引子」。本憑證只檢查 |
| 768 | `round17_examples` | r_cont17.mbt (`r_cont17.mbt`) | `ct17_lift_cert17`, `ct17_layer_exact_cert17`, `ct17_semigroup_cert17`, `ct17_contraction_cert17`, `ct17_cfl_cert17`, `ct17_occupancy_cert17` +… | 第十七輪案例（名詞 152–154；每則一個數值見證）。 |
| 769 | `round17_example_count` | r_cont17.mbt (`r_cont17.mbt`) | `round17_examples` | 第十七輪案例數。 |
| 770 | `brenier_pairs16` | r_deep16.mbt (`r_deep16.mbt`) | `sorted_copy` | 第十六輪補強（深度定理）：139/140/141/142/146 五大定理之全量驗證與互相打通。 |
| 771 | `brenier_unique_d16` | r_deep16.mbt (`r_deep16.mbt`) | `brenier_pairs16` | 139 證書 A（Brenier 唯一性）：單調配對 (x_i−x_j)(y_i−y_j) ≥ 0（循環單調）； |
| 772 | `w2_metric_axioms_d16` | r_deep16.mbt (`r_deep16.mbt`) | `w2_sq_1d16` | 139 證書 B（P₂ 度量公理）：非負、對稱、同一性（W₂=0 ⟺ 同點）、三角不等式 |
| 773 | `mccann_otto_d16` | r_deep16.mbt (`r_deep16.mbt`) | `sorted_copy`, `w2_sq_1d16`, `mccann16` | 139 證書 C（Otto 測地線）：McCann 插值在全部 s<t 網格對上滿足 |
| 774 | `conv_full16` | r_deep16.mbt (`r_deep16.mbt`) | `conv_causal16` | 140 計算機定義：完整線性捲積（長度 na+nb−1，不截尾）——捲積代數的乘法。 |
| 775 | `l1_norm16` | r_deep16.mbt (`r_deep16.mbt`) | — | 140 計算機定義：ℓ¹ 範數。 |
| 776 | `banach_conv_d16` | r_deep16.mbt (`r_deep16.mbt`) | `conv_full16`, `l1_norm16` | 140 證書 A（Banach 代數公理）：捲積結合律 (k∗w)∗g = k∗(w∗g)、分配律 k∗(w+g)=k∗w+k∗g、 |
| 777 | `iir_tail_bound_d16` | r_deep16.mbt (`r_deep16.mbt`) | `exp_memory16`, `conv_causal16` | 140 證書 B（截尾收斂界 α^m）：IIR 與 m 項截尾核捲積之差 ≤ α^m·max｜w｜， |
| 778 | `transfer_fn_d16` | r_deep16.mbt (`r_deep16.mbt`) | `dft10` | 140 證書 C（傳遞函數等價）：IIR 頻響 H(e^{iω})=(1−α)/(1−αe^{−iω}) |
| 779 | `poly_square16` | r_deep16.mbt (`r_deep16.mbt`) | — | 141 計算機定義：多項式平方（Picard 迭代核心）。 |
| 780 | `poly_integrate16` | r_deep16.mbt (`r_deep16.mbt`) | — | 141 計算機定義：多項式積分（常數項 0）。 |
| 781 | `poly_eval16` | r_deep16.mbt (`r_deep16.mbt`) | — | 141 計算機定義：多項式求值（Horner）。 |
| 782 | `picard_iterate16` | r_deep16.mbt (`r_deep16.mbt`) | `poly_square16`, `poly_integrate16`, `poly_eval16` | 141 演算法：Picard 逐步逼近——ẋ=x²、x(0)=1：x_{k+1}(t) = 1 + ∫₀ᵗ x_k(s)² ds |
| 783 | `picard_lindelof_d16` | r_deep16.mbt (`r_deep16.mbt`) | `picard_iterate16`, `flow_trajectory10` | 141 證書 A（Picard–Lindelöf）：ẋ=x²、x(0)=1 於 t=0.25—— |
| 784 | `nonauto_flow16` | r_deep16.mbt (`r_deep16.mbt`) | — | 141 計算機定義：非自治流 ẋ=cos(t)·x 之雙參數演化 φ(t,s)=exp(sin t − sin s)（仿射 (a,0)）。 |
| 785 | `cocycle_nonauto_d16` | r_deep16.mbt (`r_deep16.mbt`) | `glue_affine16`, `nonauto_flow16`, `glue_apply16` | 141 證書 B（上循環 Cocycle）：非自治流 φ(t,s)∘φ(s,r) = φ(t,r)（`glue_affine16` 合成） |
| 786 | `strassen_equiv_d16` | r_deep16.mbt (`r_deep16.mbt`) | `martingale_defect16`, `convex_order16` | 142 證書 A（Strassen 等價）：X∈{0,1,2}、Y∈{−1,0,1,2,3}—— |
| 787 | `causal_closure_d16` | r_deep16.mbt (`r_deep16.mbt`) | `causal_compose16` | 142 證書 B（因果閉合）：三段序貫合成之結合律 (π¹∘π²)∘π³ = π¹∘(π²∘π³) |
| 788 | `dft_unitary_d16` | r_deep16.mbt (`r_deep16.mbt`) | `dft10` | 146 證書 A（DFT 酉算子）：U=F/√n（以 `dft10` 逐基向量建列）滿足 U·U* = I |
| 789 | `mra_decompose16` | r_deep16.mbt (`r_deep16.mbt`) | `haar16` | 146 計算機定義：多層 Haar MRA 分解——回傳（最粗近似 a_L、逐層細節 d_1..d_L）。 |
| 790 | `mra_reconstruct16` | r_deep16.mbt (`r_deep16.mbt`) | `ihaar16` | 146 計算機定義：多層 Haar MRA 重建（`mra_decompose16` 之逆）。 |
| 791 | `mra_plancherel_d16` | r_deep16.mbt (`r_deep16.mbt`) | `mra_decompose16`, `mra_reconstruct16`, `haar16` | 146 證書 B（MRA/Plancherel 全量）：多層 Haar 完美重構（err ≤ 1e-12）＋能量守恆 |
| 792 | `conv_theorem_d16` | r_deep16.mbt (`r_deep16.mbt`) | `circular_conv10`, `dft10`, `idft10` | 打通 A（140↔146 卷積定理）：IDFT(DFT(k)⊙DFT(w)) = k ⊛ w（`circular_conv10`） |
| 793 | `mccann_geodesic_flow_d16` | r_deep16.mbt (`r_deep16.mbt`) | `sorted_copy`, `mccann16`, `w2_sq_1d16`, `affine_flow16`, `glue_apply16` | 打通 B（139↔141 測地線=度量流）：McCann 路徑上三角不等式取等（測地線刻劃） |
| 794 | `iir_flow_link_d16` | r_deep16.mbt (`r_deep16.mbt`) | `affine_flow16`, `memory_half_life16` | 打通 C（140↔141 IIR=連續流離散化）：極點 α = e^{−λdt} 時 IIR 衰減 αⁿ |
| 795 | `accum_variance11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 累積 k 個微批次的梯度平均之變異數：Var = σ² / k（獨立同分佈雜訊）。 |
| 796 | `accum_snr11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 累積梯度的訊噪比：SNR(k) = ‖g‖·√k / σ。 |
| 797 | `critical_accum11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 臨界累積量 k* = σ²/‖g‖²（SNR(k*) = 1，即「雜訊相」與「訊號相」的分界）。 |
| 798 | `accum_variance_mc11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 蒙地卡羅估計：對 k 個 N(0, σ²) 雜訊取平均，重複 reps 次後估其變異數。 |
| 799 | `scaling_deviation11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 線性縮放律的精確偏差：k 次小步 η 與一次大步 kη 的最終差 |
| 800 | `accum_variance_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `accum_variance_mc11`, `accum_variance11` | 120 證書 A：累積降低梯度雜訊（變異數 σ²/k），且單調下降。 |
| 801 | `accum_snr_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `critical_accum11`, `accum_snr11` | 120 證書 B：訊噪比相變 —— SNR(k) = √(k/k*)，在 k* 處穿越 1。 |
| 802 | `scaling_law_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `scaling_deviation11` | 120 證書 C：線性縮放律的偏差量級 —— Δ 恰等於 w₀[(1−ηλ)^k −(1−kηλ)]， |
| 803 | `find_cycle11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 由後繼表找出一條環（回傳環上的節點序列，起點=終點；無環回傳空陣列）。 |
| 804 | `succ_from_edges11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 由平行邊集（us[i] → vs[i]）建立後繼表（0-based，忽略越界邊）。 |
| 805 | `reach11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 傳遞閉包（Warshall）：reach[i][j] = i 可走到 j。 |
| 806 | `deadlock_equiv_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `succ_from_edges11`, `find_cycle11`, `reach11` | 128 證書 A：單資源等待圖「死鎖 ⇔ 有環」——對 n=3 的全部 2^6 = 64 張有向圖（無自環） |
| 807 | `total_order_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `succ_from_edges11`, `find_cycle11` | 128 證書 B：全序破環 —— 若每條邊都從低優先序指向高優先序，圖必無環； |
| 808 | `deadlock_transition_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `succ_from_edges11`, `find_cycle11` | 128 證書 C：死鎖相變的精確曲線 —— n=4（12 條可能邊）枚舉全部 4096 張圖， |
| 809 | `deflection_bound11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 純量線性系統 x_{t+1} = a x_t + w_t（｜w_t｜ ≤ δ）在 t 步後的最大偏差： |
| 810 | `deflection_sim11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 以「最壞對抗擾動」w_t = +δ 模擬（a>0，x_0=0 ⇒ 每步同號），回傳 t 步後 ｜x_t｜ = δ Σ_{k<t} a^k。 |
| 811 | `exit_time11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 逃逸時間：最小 t 使 δ(a^t−1)/(a−1) ≥ boundary（a > 1）；無逃逸回傳 −1。 |
| 812 | `critical_delta11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 固定時間 T 的臨界擾動：δ*(T) = boundary·(a−1)/(a^T−1)（a > 1）。 |
| 813 | `contraction_no_escape_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `deflection_sim11`, `exit_time11` | 129 證書 A：收縮系統（a=0.8）無逃逸 —— 偏差被 δ/(1−a) 均勻界住， |
| 814 | `critical_delta_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `critical_delta11`, `deflection_bound11` | 129 證書 B：不穩定系統的臨界擾動 —— a=1.2、boundary=10、T=12： |
| 815 | `exit_time_staircase_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `exit_time11` | 129 證書 C：逃逸時間的階梯（相變）—— 對 δ 由大到小，T_exit 為整數階梯且單調； |
| 816 | `landau_df11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | F′(m) = 2am + 4bm³ + 6cm⁵。 |
| 817 | `landau_ddf11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | F″(m) = 2a + 12bm² + 30cm⁴。 |
| 818 | `roots_scan11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `f` | 在 [lo, hi] 上以細掃描 + 二分法找出 f 的全部變號零點。 |
| 819 | `landau_multicritical_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `roots_scan11`, `landau_df11`, `landau_ddf11` | 130 證書 A：多重駐點與拐點 —— (a,b,c) = (1, −1.6, 0.64) 時 |
| 820 | `double_sigmoid11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 雙 Sigmoid 響應：r(β) = σ(k(β−β₁)) + σ(k(β−β₂))。 |
| 821 | `double_sigmoid_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `double_sigmoid11` | 130 證書 B：複合系統有兩個獨立臨界點 —— 掃描 β 找 r′(β) 的峰值， |
| 822 | `tilted_quartic11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 外場位能 F_h(m) = m⁴/4 − m²/2 + h·m（對稱破缺的標準模型）。 |
| 823 | `count_minima11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `tilted_quartic11`, `f` | 在 [lo, hi] 上數 F_h 的局部極小個數（三點比較法）。 |
| 824 | `tilt_symmetry_breaking_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `count_minima11` | 130 證書 C：外場掃描的臨界點計數 —— h = 0 時 2 個極小（對稱雙井）， |
| 825 | `quad_feat_pred11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 二階特徵網路的預測：f(x) = c1 (v1·x)² + c2 (v2·x)²，v_j = (cos a_j, sin a_j)。 |
| 826 | `quad_feat_loss11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_pred11` | 任務 f*(x) = x1² − x2² 在單位圓 256 點上的均方損失（數值積分）。 |
| 827 | `quad_feat_train11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_loss11` | 以中心差分梯度對 4 個參數做梯度下降，回傳 [a1, a2, c1, c2]。 |
| 828 | `quad_form_matrix11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 由參數組成的二次型矩陣 M_{jk} = Σ_i c_i v_i,j v_i,k（2×2，回傳 [M11,M22,M12]）。 |
| 829 | `mirror_mode11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 對角模式 ｜a1 + a2 − π/2｜（0 表示兩隱單元互為鏡像：a2 = π/2 − a1）。 |
| 830 | `symmetric_emergence_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_loss11`, `quad_feat_train11`, `mirror_mode11`, `quad_form_matrix11` | 121 證書 A：幾何表徵湧現 —— 初始損失 2.02，1500 步梯度下降後損失 ≤ 1e-7， |
| 831 | `d4_equivariance_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_train11`, `quad_feat_pred11` | 121 證書 B：表徵具有離散 D4 對稱 —— 學到的網路 g 對 8 個群元素滿足 |
| 832 | `gauge_orbit_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_loss11` | 121 證書 C：湧現的幾何性 —— 全域最優是一整條規範軌道 |
| 833 | `hmm_trans11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 3 狀態循環 HMM 的轉移：自 s 以 0.8 到 s+1、0.2 到 s+2（mod 3）。 |
| 834 | `hmm_emit11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 發射機率：狀態 s 以 0.85 發出符號 s，其餘各 0.075。 |
| 835 | `hmm_step11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_trans11`, `hmm_emit11` | 前向濾波一步：給定先驗 α（未歸一化亦可），觀測 o 後回傳後驗。 |
| 836 | `hmm_forward11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_step11` | 對觀測序列做前向濾波，回傳最終後驗。 |
| 837 | `hmm_predict11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_trans11`, `hmm_emit11` | 由後驗與下一符號，給出下一符號的預測分布。 |
| 838 | `hmm_sample11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 以固定種子生成長度 n 的觀測序列與真實狀態序列。 |
| 839 | `entropy_nats11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 熵（nats）。 |
| 840 | `state_tracking_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_sample11`, `hmm_step11`, `entropy_nats11` | 122 證書 A：追蹤集中 —— 400 條長度 24 的序列上， |
| 841 | `implicit_machine_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `predictive_classes11` | 122 證書 B：隱式狀態機由觀測還原 —— 81 條長度 4 的觀測歷史按 |
| 842 | `tracking_gain_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_sample11`, `hmm_predict11`, `hmm_forward11` | 122 證書 C：追蹤帶來的預測增益 —— 2000 條序列、長度 12 的歷史下， |
| 843 | `predictive_classes11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_forward11` | 以 4 長度歷史的全部 3⁴ = 81 種序列建立「預測類」：歷史 → 後驗最大狀態， |
| 844 | `adj_from11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 由邊集建立鄰接表（平行陣列；無向圖需自行加入雙向邊）。 |
| 845 | `er_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 固定種子的 Erdős–Rényi 圖（n 節點、每對以 p 連邊）。 |
| 846 | `path_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 路徑圖 0–1–…–(n−1)。 |
| 847 | `cycle_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `path_graph11` | 環圖。 |
| 848 | `k33_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 完全二部圖 K_{3,3}。 |
| 849 | `zero_shot_engine11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `step` | 單一零樣本引擎：同步鄰居聚合。update(v) = fold(acc, { val(u) : u ∈ N(v) })。 |
| 850 | `bfs_dist_ref11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 參考 BFS 距離（直接佇列）。 |
| 851 | `comps_ref11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 參考連通分量標籤（取分量最小節點號）。 |
| 852 | `bipartite_ref11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 參考二分性：BFS 著色並回傳 (是否二分, 衝突邊數)。 |
| 853 | `zero_shot_graph_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `er_graph11`, `path_graph11`, `cycle_graph11`, `k33_graph11`, `adj_from11`, `zero_shot_engine11` +… | 127 證書 A：一引擎、三演算法 —— min-plus 取 (min, +) 得最短路、min-min 取 (min, id) |
| 854 | `dlist_predict11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 決策列表預測：找出 s(x) 落在哪一段。 |
| 855 | `stepnet_forward11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 神經側前向。 |
| 856 | `compile11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 符號 → 神經：編譯。offset = C_0，jump_j = C_j − C_{j−1}。 |
| 857 | `extract11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 神經 → 符號：抽取（jump 累加還原類別）。 |
| 858 | `translation_inverse_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `extract11`, `compile11`, `dlist_predict11`, `stepnet_forward11` | 133 證書 A：雙向翻譯的互逆性 —— 40 組隨機決策列表（m=3、w∈R²、遞增閾值）， |
| 859 | `rect_predict11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 矩形規則預測（符號側）。 |
| 860 | `rect_neural11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 矩形規則的神經實現：y = out + (in−out)·H(x1−lo)·H(hi−x1)·H(x2−lo)·H(hi−x2)， |
| 861 | `rect_extract11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 由神經側「反抽取」矩形：讀出四道閘的閾值。 |
| 862 | `rect_translation_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `rect_extract11`, `rect_predict11`, `rect_neural11` | 133 證書 B：二維合取規則的翻譯 —— 30 組隨機矩形，符號側與神經側在 15000 點上全同； |
| 863 | `translation_depth_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `compile11`, `dlist_predict11`, `stepnet_forward11` | 133 證書 C：翻譯深度不變性 —— 對 m=1..8 的決策列表，編譯後查詢結果與原列表全同 |
| 864 | `step_conclusion_tier` | r_evidence.mbt (`r_evidence.mbt`) | `evidence_tier_min` | 單步結論的證據等級： |
| 865 | `plan_conclusion_tier` | r_evidence.mbt (`r_evidence.mbt`) | `evidence_tier_min`, `step_conclusion_tier` | 複合計畫的結論等級：逐步取結論等級，再對整個計畫取最弱環節。 |
| 866 | `claim_guard` | r_evidence.mbt (`r_evidence.mbt`) | — | 自檢攔截器：禁止「無 E4 綁定卻宣稱 E4」，也禁止前提降級升級。 |
| 867 | `EvidenceTier::to_label` | r_evidence.mbt (`r_evidence.mbt`) | — | 等級短標籤（"E0".."E4"）。 |
| 868 | `round10_examples` | 第十輪案例 (`r_examples10.mbt`) | `tensor_seed10`, `contract_axes10`, `tensor_vinf10`, `dict_equivariance_cert10`, `cp_rank_cert10`, `chain_dp10` +… | 第十輪案例（17 個名詞各取一則代表案例；不是一般定理的形式化證明）。 |
| 869 | `round11_examples` | 第十一輪案例 (`r_examples11.mbt`) | `accum_snr_cert11`, `symmetric_emergence_cert11`, `state_tracking_cert11`, `version_space_cert11`, `resume_all_cuts_cert11`, `governance_audit_cert11` +… | 第十一輪案例（名詞 120–137，各一則代表見證）。 |
| 870 | `cegis_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `cegis_inductive_box12`, `concrete_trace12`, `fail` | M1 抽象解譯 + 反例導引（CEGIS）：合成繞原點旋轉的收縮系統之歸納盒不變量。 |
| 871 | `induction_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `fsm12_new` | M2 k‑歸納法 + BMC：在 8 狀態「雙環」系統上，k‑歸納證明安全、BMC 找出最短路徑反例。 |
| 872 | `interval_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `near_point`, `iv12_add`, `iv12_mul`, `iv12_div`, `rq_of_double_exact`, `rq_in_iv12` +… | M3 區間算術（對外舍入）+ 精確有理數對帳：`DIv12` 的每個算術都嚴格包住實數結果。 |
| 873 | `sturm_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_int`, `rq_zero`, `rq_one`, `sturm_root_count`, `ominimal_cell_count12`, `rq_half` +… | M4 Sturm／o‑極小性／正性定理：多項式根計數與「可定義集 = 有限點 ∪ 區間」。 |
| 874 | `sos_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_ratio`, `rq_one`, `rq_zero`, `rq_int`, `sos_verify12` | M5 正性定理（SOS 驗證端）：x⁴ − x²y² + y⁴ 的 Gram 憑證。 |
| 875 | `symbolic_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `sym_var12`, `sym_add12`, `sym_scale12`, `rq_int`, `sym_sub12`, `symbolic_run12` +… | M6 符號執行／Concolic：符號式摺疊回初值變數，並把種子升級為區域證明。 |
| 876 | `contract_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_one`, `rq_int`, `rq_zero`, `loop_invariant_ok12`, `loop_variant_ok12` | M7 契約式設計：不變量 + 變量：有理數語義下的迴圈不變量與終止性。 |
| 877 | `refinement_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `refinement_check12`, `strong_bisimulation9` | M8 精化與仿真關係 + 餘歸納：行為包含檢查與最大雙模擬。 |
| 878 | `coupling_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_ratio`, `coupling_exact12`, `lll_exact12`, `lll_avoidance_bound12`, `rq_eq`, `rq_to_double` +… | M9 耦合論證 + Lovász 局部引理（精確）：TV 精確值與 LLL 迴避界。 |
| 879 | `testing_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `property_test12`, `conformance12` | M10 屬性測試 + 狀態機模型測試：收縮到最小反例，並算出最短區分長度。 |
| 880 | `comparison_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_neg`, `rq_add`, `rq_one`, `comparison_ode12`, `rq_half`, `rq_zero` | M11 比較原理：離散比較定理（逐格精確）與 Euler 算子單調性。 |
| 881 | `transfer_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_zero`, `rq_one`, `transfer_derivative12`, `rq_ratio`, `second_moment12`, `rq_eq` +… | M12 非標準分析（轉移原理的可執行片段）+ 第二動差法。 |
| 882 | `pctl_debt_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `pctl_until_bounds9` | M13 除債：PCTL 不健全上界修正（第九輪殘留的浮點相消問題）。 |
| 883 | `round12_methods` | r_examples12.mbt (`r_examples12.mbt`) | `cegis_cert12`, `induction_cert12`, `interval_cert12`, `sturm_cert12`, `sos_cert12`, `symbolic_cert12` +… | 第十二輪全部方法憑證（13 條）。 |
| 884 | `round16_examples` | r_examples16.mbt (`r_examples16.mbt`) | `wadr_positivity_cert16`, `sinkhorn_entropic_cert16`, `ck_young_cert16`, `sheaf_glue_cert16`, `mart_cost_cert16`, `lap_energy_cert16` +… | 第十六輪案例（名詞 138–151 各取一則代表憑證；不是一般定理的形式化證明）。 |
| 885 | `round8_examples` | 第八輪案例 (`r_examples8.mbt`) | `disturbed_graph8`, `disturbed_post8`, `disturbed_forward8`, `robust_eventual8`, `robust_policy8`, `kinduction8` +… | 第八輪案例（不是一般定理的形式化證明）。 |
| 886 | `round9_examples` | r_examples9.mbt (`r_examples9.mbt`) | `sparse_game9`, `sparse_cpre9`, `invariant_cegis9`, `pctl_qualitative9`, `maximal_coupling9`, `infonce_exact9` +… | 第九輪支柱煙霧案例；數值與具體案例並不構成一般定理的機器形式證明。 |
| 887 | `conj_predict11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 假設：以 6 bit 遮罩表示的合取規則 —— 要求遮罩中的每個特徵皆為 1（其餘不限）。 |
| 888 | `version_space11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `conj_predict11` | 由 (例子, 標籤) 清單過濾出與全部例子一致的假設（版本空間）。 |
| 889 | `format_mask11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 以 6 位格式印出遮罩。 |
| 890 | `version_space_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `version_space11`, `format_mask11` | 123 證書 A：版本空間的幾何坍縮 —— 目標規則 {0,2,5}（100101₂）。 |
| 891 | `sample_example11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `conj_predict11` | 依目標遮罩抽一個標籤為 positive 的例子（拒絕抽樣；上限 2000 次）。 |
| 892 | `identification_speed_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `conj_predict11`, `version_space11` | 123 證書 B：識別速度的定量曲線 —— 兩部分： |
| 893 | `min_disagreement11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `conj_predict11` | 最小不一致假設：與例子標籤不一致數最少者（平手取遮罩小者）。 |
| 894 | `noisy_induction_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `sample_example11`, `version_space11`, `min_disagreement11`, `popcount`, `conj_predict11`, `format_mask11` | 123 證書 C：雜訊下的優雅退化 —— 60 個例子、10% 標籤翻轉： |
| 895 | `dag_id11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 分層 DAG：節點 (i, j)，0 ≤ j ≤ i < n；邊 (i,j) → (i+1,j)、(i+1,j+1)。 |
| 896 | `prove_node11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `dag_id11` | 反向鏈搜尋核心：節點 (i,j) 的證明義務需要其兩個父節點同時成立； |
| 897 | `search_work11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `prove_node11` | 對目標 (n−1, (n−1)/2) 執行搜尋，回傳 (可證, 展開次數, 總呼叫次數)。 |
| 898 | `ancestor_count11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `dag_id11` | 由目標節點反向走訪所有必要前提，獨立計算應被引理化的唯一 DAG 節點數。 |
| 899 | `reachable_dag11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `dag_id11` | 正向 BFS：由源點可達的節點集合大小（獨立核驗「全部節點可證」）。 |
| 900 | `lemma_insight_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `search_work11`, `ancestor_count11`, `reachable_dag11` | 134 證書 A：證明搜尋的頓悟 —— n=20、目標 (19,9)： |
| 901 | `work_law_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `search_work11`, `ancestor_count11` | 134 證書 B：工作量定律 —— n=4/8/16/20 時，無引理展開為 |
| 902 | `budget_gap_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `search_work11`, `ancestor_count11` | 134 證書 C：同一展開預算下的規模差 —— 預算 1,000,000： |
| 903 | `meta_task_loss11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 二次損失：L(w) = ½[h₁(w₀−a)² + h₂(w₁−b)²]，a 隨任務變、b=1 為跨任務共享的「慢方向」。 |
| 904 | `meta_step11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 一步梯度下降。 |
| 905 | `meta_run11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_step11` | 由初始點跑 t 步梯度下降後的權重。 |
| 906 | `steps_to_tol11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_task_loss11`, `meta_step11` | 達標步數：由 w0 出發，首次使損失 ≤ tol 的步數（上限 2000，未達標回傳 −1）。 |
| 907 | `reptile_train11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_run11` | Reptile 式元訓練：K 個任務、每任務內跑 T 步，元更新 = 內更新終點相對元權重的平均位移。 |
| 908 | `meta_h1_11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 任務分佈的超參數（135 全節共用）：h1=0.5、h2=5、lr=0.05、慢座標真值 b=1。 |
| 909 | `meta_h2_11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 慢方向 h2。 |
| 910 | `meta_lr_11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 學習率。 |
| 911 | `few_shot_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_h1_11`, `meta_h2_11`, `meta_lr_11`, `reptile_train11`, `meta_run11`, `meta_task_loss11` | 135 證書 A：少樣本（3 步）—— 在 10 個分佈內新任務上只跑 3 步梯度下降， |
| 912 | `meta_acceleration_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_h1_11`, `meta_h2_11`, `meta_lr_11`, `reptile_train11`, `steps_to_tol11` | 135 證書 B：收斂加速 —— 達標（損失 ≤ 1e-4）步數：10 個新任務平均 |
| 913 | `negative_transfer_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_h1_11`, `meta_h2_11`, `meta_lr_11`, `reptile_train11`, `steps_to_tol11` | 135 證書 C：遷移的邊界（負遷移）—— 分佈外任務 a = −1.8： |
| 914 | `sym_eig10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 對稱矩陣 Jacobi 特徵分解（循環 Jacobi 旋轉；n ≤ 40）。 |
| 915 | `gauss_hermite10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `sym_eig10` | Gauss–Hermite 求積（機率測度 N(0,1)）：回傳 n 個節點與權重，Σ w_i = 1、E[z²] = 1（變異數 1）。 |
| 916 | `normal_expect10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `gauss_hermite10`, `f` | 標準常態期望：以 Gauss–Hermite 求積計算 E[f(Z)]。 |
| 917 | `em_step10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f` | Euler–Maruyama 一步轉移的下一個狀態（1 維）： |
| 918 | `generator_action10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `gauss_hermite10`, `em_step10` | 由「離散化後的 1 步轉移」近似無窮小生成元作用： |
| 919 | `generator_analytic10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f` | 解析無窮小生成元：𝓛φ = fφ′ + ½g²φ″（常係數 Brownian 加法雜訊）。 |
| 920 | `nsde_generator_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `generator_analytic10`, `generator_action10` | 108 證書 A：無窮小生成元一致（Euler–Maruyama 的 h → 0 極限恰為 Itô 生成元）。 |
| 921 | `ou_variance10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 線性 SDE 的邊際變異數（OU 型：dX = −θX dt + σ dW，X₀ 確定）： |
| 922 | `ou_moment_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `ou_variance10` | 108 證書 B：高斯轉移的邊際動差精確（OU 型 SDE）。 |
| 923 | `em_kernel_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `gauss_hermite10`, `em_step10`, `colsum_dev10` | 108 證書 C：離散化後的轉移核必為行隨機（機率守恆）。 |
| 924 | `ck_semigroup_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 108 證書 D：連續時間核的半群性（Chapman–Kolmogorov）。 |
| 925 | `flow_trajectory10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vaxpy10` | ODE 軌跡：dx/dt = v(x,t)，以經典 RK4 積分 [0,T]，回傳軌跡點（含起點）。 |
| 926 | `lin_flow_exact10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `mat_exp10` | 線性 ODE dx/dt = A x + b 的解析流：x(t) = e^{At}x₀ + ∫₀^t e^{A(t−s)}b ds。 |
| 927 | `mat_exp10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `mat_scale10`, `factorial10` | 矩陣指數 e^{At}（縮放平方 + Taylor 20 項）；僅支援 2×2。 |
| 928 | `factorial10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | k!（k ≤ 20，避免溢出）。 |
| 929 | `flow_order_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `lin_flow_exact10`, `flow_trajectory10`, `vinf10` | 118 證書 A：流軌跡與解析解一致（RK4 階數驗證）。 |
| 930 | `flow_semigroup_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `mat_exp10`, `norm10` | 118 證書 B：線性流的算子半群性 φ_{t+s} = φ_t ∘ φ_s（矩陣指數乘法性）。 |
| 931 | `flow_volume_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `trace10`, `mat_exp10`, `det10` | 跡（散度）為 0 ⇒ 不可壓縮流保體積（劉維爾）。 |
| 932 | `flow_contraction_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `flow_trajectory10`, `norm10` | 118 證書 C：軌跡的單調性/收斂（收縮流）。 |
| 933 | `cfm_loss10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `lerp_w10`, `vaxpy10`, `dot10` | 條件流匹配（CFM）的每對樣本損失（Straight-line 速度）： |
| 934 | `vline10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vaxpy10` | 線性（straight-line）速度場：v(x,t) = x₁ − x₀（與 x、t 無關）。 |
| 935 | `cfm_exact_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vline10`, `cfm_loss10`, `flow_trajectory10`, `vinf10` | 116 證書 A：直線路徑的 CFM 損失恰為 0，且積分該速度場把 x₀ 精確送到 x₁。 |
| 936 | `cfm_mean_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vaxpy10`, `dot10` | 116 證書 B：CFM 損失對常數速度場的逐點最小解是「條件平均」。 |
| 937 | `gauss_vf10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 一維高斯邊際的 CFM 速度場（已知端點分布）：FTLE 型 ODE v(x,t) = [σ₁(x−tx₁) − σ₀(x−x₀)]/... 化簡。 |
| 938 | `cfm_gauss_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `gauss_vf10`, `flow_trajectory10` | 116 證書 C：高斯邊際的 CFM 速度場使變異數沿直線插值（ODE 精確解）。 |
| 939 | `cfm_nonunique_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `cfm_loss10`, `flow_trajectory10` | 116 證書 D：CFM 損失 0 的速度場不唯一（非可識別性），但僅當其路徑積分相同才等價於同一傳輸。 |
| 940 | `weight_spectral_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 權重幾何：W = c·O（O 正交，c = √N 尺度），奇異值皆為 c。 |
| 941 | `spectral_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 奇異值譜的 von Neumann 熵（以 μ_i/Σμ 為機率）：S = −Σ p_i ln p_i，0 ≤ S ≤ ln n。 |
| 942 | `spectral_entropy_mat10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `sym_eig10`, `spectral_entropy10` | 權重矩陣的譜熵：先算 WᵀW 的特徵值（奇異值平方），再取 von Neumann 熵。 |
| 943 | `spectral_entropy_max_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `spectral_entropy10` | 119 證書 A：奇異值均勻 ⇒ 譜熵最大（ln n），且不變於正交方向；任意擾動使之嚴格下降。 |
| 944 | `weight_amplitude_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 權重幅度熵：以 w_k 的量（權重絕對值）為機率計算 H(w) = −Σ p ln p，p_k = ｜w_k｜/Σ｜w｜。 |
| 945 | `abs_weight_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 絕對權重熵 S(β) = ln Σ_k exp(β a_k)（a_k 為權重幅度）與其導數： |
| 946 | `abs_weight_mean10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 統計力學一階矩：⟨a⟩_β = ∂S/∂β = Σ p_k a_k。 |
| 947 | `abs_weight_second10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 二階矩：⟨a²⟩_β。 |
| 948 | `abs_entropy_convex_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `abs_weight_entropy10`, `abs_weight_mean10`, `abs_weight_second10` | 119 證書 B：絕對權重熵是凸函數（S″ = Var ≥ 0），導數與數值差分一致，β=0 時 S=ln n。 |
| 949 | `maxwell_relation_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 119 證書 C：Maxwell 關係（二階混合偏導可交換）。 |
| 950 | `sensitivity_ratio10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `abs_weight_second10`, `abs_weight_mean10` | 「Sharpe 型」相變指標：對兩個權重集（幅度 a、b），定義靈敏度比 |
| 951 | `abs_entropy_phase_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `sensitivity_ratio10`, `abs_weight_second10`, `abs_weight_mean10` | 119 證書 D：絕對權重熵的相變（β → ∞ 的極限退化）。 |
| 952 | `effective_support10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 119 相變的一致性檢查：以權重幅度熵的「有效支撐數」N_eff(β) = exp(S(β))/Σ? |
| 953 | `effective_support_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `effective_support10` | 119 證書 E：有效支撐數是相變序參量：β=0 時 N_eff = n，β→∞ 時 N_eff → 1，且單調不增。 |
| 954 | `ieee_adjacent15` | r_ieee15.mbt (`r_ieee15.mbt`) | `prev_double`, `next_double` | 鄰接性檢查：`next`／`prev` 互逆且嚴格單調（有限非零點）。 |
| 955 | `ieee_outward15` | r_ieee15.mbt (`r_ieee15.mbt`) | `rq_of_double_exact`, `rq_zero`, `rq_add`, `rq_in_iv12`, `iv12_add`, `point` +… | 對外包絡檢查：`DIv12` 的加／乘／除真的包住精確實數結果。 |
| 956 | `ieee_error_bound15` | r_ieee15.mbt (`r_ieee15.mbt`) | `rq_ratio`, `rq_of_double_exact`, `rq_zero`, `rq_add`, `rq_mul` | 誤差定理檢查：對測試點，`｜fl(a op b) − (a op b)_exact｜ ≤ 2⁻⁵³·｜exact｜` |
| 957 | `ieee_cert15` | r_ieee15.mbt (`r_ieee15.mbt`) | `ieee_adjacent15`, `ieee_outward15`, `ieee_error_bound15` | U3 憑證：鄰接性、對外包絡、誤差定理三者皆以精確算術驗證通過。 |
| 958 | `infonce_exact9` | r_information9.mbt (`r_information9.mbt`) | — | 有限字母表、固定 critic 的 InfoNCE 精確期望（以浮點枚舉全部負樣本序列）。 |
| 959 | `mat_square14` | r_ipm14.mbt (`r_ipm14.mbt`) | — | 矩陣形狀檢查：是否為 `n × n`。 |
| 960 | `mat_sym14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_eq` | 對稱性檢查（精確）。 |
| 961 | `mat_lin_comb14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_add`, `rq_mul` | 矩陣加權和 `A0 + Σ xᵢ Aᵢ`（`xs` 長度必須等於 `coefs` 長度）。 |
| 962 | `ldl_pivots14` | r_ipm14.mbt (`r_ipm14.mbt`) | `mat_square14`, `mat_sym14`, `rq_sign`, `rq_div`, `rq_zero`, `rq_sub` +… | 對稱矩陣的 LDLᵀ（無平方根）：回傳各步主元 `D`。 |
| 963 | `mat_pos_def14` | r_ipm14.mbt (`r_ipm14.mbt`) | `ldl_pivots14`, `rq_sign` | 嚴格正定（`≻ 0`）：所有主元嚴格為正。 |
| 964 | `solve_lmi_center14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_zero`, `rq_ratio`, `mat_lin_comb14`, `ldl_pivots14`, `rq_lt`, `rq_add` +… | 原對偶內點法（牛頓路徑跟隨）：在 對稱正定錐 內找一個可行點。 |
| 965 | `sos_search_quad14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_div`, `rq_int`, `rq_zero`, `rq_psd12`, `rq_ratio`, `rq_add` +… | 一維二次款的 SOS 搜尋：`p(x) = a x² + b x + c`， |
| 966 | `sos_search_homog2_14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_div`, `rq_int`, `rq_zero`, `rq_sub`, `rq_mul`, `rq_sign` +… | 兩變數齊次二次款的 SOS 搜尋：`p = a x² + b xy + c y²`。 |
| 967 | `ipm_cert14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_int`, `rq_zero`, `solve_lmi_center14`, `rq_ratio`, `rq_le`, `sos_search_homog2_14` +… | U6 憑證：把「搜尋端 → 驗證端」串起來。 |
| 968 | `prev_double` | r_iv12.mbt (`r_iv12.mbt`) | — | 假設邊界（U3）：本檔的對外舍入依賴 IEEE‑754 的「正確捨入」性質—— |
| 969 | `next_double` | r_iv12.mbt (`r_iv12.mbt`) | — | 一個正確捨入浮點結果的上鄰（朝 +∞ 方向的下一個可表示數）。 |
| 970 | `DIv12::finite` | r_iv12.mbt (`r_iv12.mbt`) | — | 端點皆有限的區間（後續所有證書都要求這個條件，避免 ∞ 冒充界線）。 |
| 971 | `DIv12::point` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 972 | `DIv12::near_point` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 以浮點值建構「必然包含 `x` 的實數」之區間：`[prev(x), next(x)]`。 |
| 973 | `DIv12::contains` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 974 | `DIv12::width` | r_iv12.mbt (`r_iv12.mbt`) | `next_double` | （見同檔定理或型別說明） |
| 975 | `DIv12::intersect` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 976 | `DIv12::hull` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 977 | `DIv12::is_empty` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 978 | `iv12_add` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 加法：兩端皆向外推一格。 |
| 979 | `iv12_mul` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 乘法：四個乘積分別向下／向上舍入後取極值。 |
| 980 | `iv12_scale` | r_iv12.mbt (`r_iv12.mbt`) | `iv12_mul`, `near_point` | 乘法縮放（常數 × 區間），常數以「必然包含該浮點值」的解讀處理。 |
| 981 | `iv12_div` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 除法：分母區間必須嚴格不含 0（否則回 `Err`，與舊 `Iv::div` 的守衛契約一致）。 |
| 982 | `iv12_pow` | r_iv12.mbt (`r_iv12.mbt`) | `point`, `iv12_mul` | 區間的整數次方（非負整數冪），用反覆平方並逐次向外舍入。 |
| 983 | `ident_parts18` | r_kb18.mbt (`r_kb18.mbt`) | — | 把識別字切成子詞：`ct17_simplex_cert17` → `[ct17, simplex, cert17, ct17_simplex_cert1 |
| 984 | `doc_tokens18` | r_kb18.mbt (`r_kb18.mbt`) | `ident_parts18` | 文件詞袋：函式名子詞 ＋ 所屬層 ＋ 所屬檔名子詞 ＋ 名詞中英片段。 |
| 985 | `build_corpus18` | r_kb18.mbt (`r_kb18.mbt`) | `load_snapshot18`, `json_str18`, `concept_terms18`, `layer_evid18`, `doc_tokens18`, `tested_from_kb18` | 由 `kb.json` 的文字內容建出檢索語料。 |
| 986 | `concept_terms18` | r_kb18.mbt (`r_kb18.mbt`) | `json_str18` | kb.json 的 `concepts` 段 → `(impl 檔, 中文名詞)` 對照。 |
| 987 | `tested_from_kb18` | r_kb18.mbt (`r_kb18.mbt`) | — | 函式是否被某條 `tested_by` 邊指到（地面真值代理：有白箱測試覆蓋）。 |
| 988 | `json_str18` | r_kb18.mbt (`r_kb18.mbt`) | — | 扁平 JSON 物件取字串欄位（相容 `"k":"v"` 與 `"k": "v"` 兩種寫法）。 |
| 989 | `load_snapshot18` | r_kb18.mbt (`r_kb18.mbt`) | `json_str18`, `json_num18` | 快照節點：`(w_evid, cost_ms)` 供語料帶入；解析失敗即缺席（走層預設）。 |
| 990 | `json_num18` | r_kb18.mbt (`r_kb18.mbt`) | `parse_num18_at` | 扁平 JSON 物件取數值欄位（整數或小數都吃；缺席回 0）。 |
| 991 | `parse_num18_at` | r_kb18.mbt (`r_kb18.mbt`) | — | 在 `raw` 裡找 `pat`（形如 `"key":`，已含引號與冒號），回傳其後的數字。 |
| 992 | `layer_evid18` | r_kb18.mbt (`r_kb18.mbt`) | — | 層 → 證據權重（與 `weights.toml` 的 `[evidence_tier]` 同源： |
| 993 | `query_tokens18` | r_kb18.mbt (`r_kb18.mbt`) | — | 查詢詞袋：與 `r_agent_retrieval::kb_tokenize` 語義一致（ASCII 識別字按 |
| 994 | `bm25_score18` | r_kb18.mbt (`r_kb18.mbt`) | — | BM25 分（`k1=1.2`、`b=0.75`）；same scoring shape as `r_agent_retrieval`。 |
| 995 | `sig_score18` | r_kb18.mbt (`r_kb18.mbt`) | `ident_parts18` | 簽名召回：查詢 token 與函式名子詞的精確交集比例（`[0,1]`）， |
| 996 | `rrf_k18` | r_kb18.mbt (`r_kb18.mbt`) | — | RRF 常數（Cormack et al. 2009 的 `k = 60`；此處分數已正規化， |
| 997 | `retrieve18` | r_kb18.mbt (`r_kb18.mbt`) | `query_tokens18`, `bm25_score18`, `sig_score18`, `rrf_k18` | 一次檢索：回傳全部文檔的融合分（已按 `rel` 降冪、同分以 `id` 升冪）， |
| 998 | `ips_estimate18` | r_kb18.mbt (`r_kb18.mbt`) | — | IPS 估計：`Σ (y/p) / Σ (1/p)`——自歸一化（Hájek）版本，方差比樸素 IPS 小， |
| 999 | `ece18` | r_kb18.mbt (`r_kb18.mbt`) | — | ECE（期望校準誤差）：把預測機率分成 `bins` 個等寬箱，量 |
| 1000 | `fit_temperature18` | r_kb18.mbt (`r_kb18.mbt`) | `scale18`, `ece18` | 溫度縮放：`p' = σ(logit(p)/T)`。回傳最佳 `T`（在 `[0.5, 4]` 上 41 點網格）， |
| 1001 | `scale18` | r_kb18.mbt (`r_kb18.mbt`) | — | 以溫度 `t` 縮放一個機率（夾在 `[1e−6, 1−1e−6]` 避免 logit 爆掉）。 |
| 1002 | `fit_learn18` | r_kb18.mbt (`r_kb18.mbt`) | `ips_estimate18`, `fit_temperature18`, `scale18`, `ece18` | IRLS 擬合 logistic（3 維特徵，`L2 = 1e−3` 防奇異；20 次牛頓迭代）。 |
| 1003 | `predict18` | r_kb18.mbt (`r_kb18.mbt`) | `scale18` | 模型對單一節點的預測成功率（已做溫度校準）。 |
| 1004 | `rel_cert18` | r_kb18.mbt (`r_kb18.mbt`) | `queries18`, `retrieve18` | REL18：檢索真的比基線好。 |
| 1005 | `queries18` | r_kb18.mbt (`r_kb18.mbt`) | — | 12 條可判定查詢：`(查詢字串, 必須命中的 id 子串)`。 |
| 1006 | `learn_cert18` | r_kb18.mbt (`r_kb18.mbt`) | `fit_learn18`, `split18`, `predict18`, `ece18` | LEARN18：`w_learn` 去偏後仍可預測、且校準到位。 |
| 1007 | `split18` | r_kb18.mbt (`r_kb18.mbt`) | — | 確定性切分：FNV-1a over id，`% 5`。 |
| 1008 | `comparison_ode12` | r_laws12.mbt (`r_laws12.mbt`) | `rq_le`, `f`, `rq_add`, `rq_mul` | 比較原理（離散、精確）：`x_{k+1} = x_k + h·f(x_k, k)`、`y_{k+1} = y_k + h·g(y_k, k)`， |
| 1009 | `euler_map_monotone12` | r_laws12.mbt (`r_laws12.mbt`) | `rq_zero`, `rq_add`, `rq_mul`, `f`, `rq_div`, `rq_sub` +… | Differential inequality 的離散版：若 `h·f` 對 `x` 單調遞增（Lipschitz 型的比較條件）， |
| 1010 | `conformance12` | r_laws12.mbt (`r_laws12.mbt`) | — | 一致性測試（Wp 方法風格的有限版）：給定規格 FSM 與實作 FSM（同輸入字母）， |
| 1011 | `gen_int_vec12` | r_laws12.mbt (`r_laws12.mbt`) | — | 以確定性 RNG 產生 `Int32` 向量（每個分量在 `[lo, hi)`）。 |
| 1012 | `shrink12` | r_laws12.mbt (`r_laws12.mbt`) | — | 收縮：把反例向量逐分量往 0 收。 |
| 1013 | `property_test12` | r_laws12.mbt (`r_laws12.mbt`) | `gen_int_vec12`, `shrink12` | 屬性測試：在 `trials` 個確定性樣本上檢查性質；失敗時回傳收縮後的最小反例。 |
| 1014 | `transfer_derivative12` | r_laws12.mbt (`r_laws12.mbt`) | `poly_deriv_q`, `poly_deg`, `rq_zero`, `rq_mul`, `rq_int`, `binomial12` +… | 轉移原理的可執行片段：對多項式 `p`，差分商 |
| 1015 | `poly_eq_q` | r_laws12.mbt (`r_laws12.mbt`) | `poly_trim`, `rq_eq` | （見同檔定理或型別說明） |
| 1016 | `second_moment12` | r_laws12.mbt (`r_laws12.mbt`) | `rq_zero`, `rq_sign`, `rq_add`, `rq_eq`, `rq_one`, `rq_mul` +… | 第二動差法（有限圖版）：以精確有理數計算 `Δ = Σ Var(Xᵢ) − Σ_{i~j} Cov(Xᵢ,Xⱼ)` 的離散類比： |
| 1017 | `lie_to_sdp15` | r_lie15.mbt (`r_lie15.mbt`) | `rq_sign` | 把兩變數多項式 `−L` 轉成 SOS 問題：基取 `−L` 最高次的一半（向下取整）。 |
| 1018 | `lie_neg_sdp15` | r_lie15.mbt (`r_lie15.mbt`) | `qpoly_lie14`, `rq_int`, `lie_to_sdp15` | 取 `−L_f V` 的 SOS 問題（`L_f V` 為零時回 `None`——零多項式平凡 SOS）。 |
| 1019 | `lie_cert15` | r_lie15.mbt (`r_lie15.mbt`) | `variable`, `rq_int`, `qpoly_lie14`, `lie_neg_sdp15`, `sdp_round_and_verify15` | U2 憑證：系統 `ẋ = −x, ẏ = x − y`，`V = x² + y²`。 |
| 1020 | `trace10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 第十輪共用線性代數基座（名詞 103–119 共同依賴）。 |
| 1021 | `inner_fro10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | Frobenius 內積 ⟨A,B⟩ = Σ A_ij B_ij；維度不符回傳 Err。 |
| 1022 | `vaxpy10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 向量加減縮放：out = αa + βb（同維度）。 |
| 1023 | `mat_scale10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 純量乘：α·A。 |
| 1024 | `vinf10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 向量差的最大絕對值（∞-範數），用於誤差回報。 |
| 1025 | `commutator_res10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 交換律數值殘差：‖A·B − B·A‖_F / max(1, ‖A·B‖_F)，維度需皆為方陣且可乘。 |
| 1026 | `assoc_res10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 結合律數值殘差：‖(AB)C − A(BC)‖_F / max(1, ‖(AB)C‖_F)。 |
| 1027 | `symmetrize10` | 第十輪線代基座 (`r_linalg10.mbt`) | `mat_scale10` | 對稱部分 (M + Mᵀ)/2。 |
| 1028 | `sylvester_solve10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | Sylvester 方程式 A X + X B = C 的解（Kronecker 向量化 + 高斯消去）。 |
| 1029 | `sylvester_residual10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | Sylvester 殘差 ‖A X + X B − C‖_F（呼叫者據此驗證解，而非信任求解器）。 |
| 1030 | `gram_schmidt10` | 第十輪線代基座 (`r_linalg10.mbt`) | `dot10`, `norm10` | 列向量組的 Gram–Schmidt 正交化（修正版一次重複正交化，改善數值穩定性）。 |
| 1031 | `dot10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 向量內積（長度取 min，不做丟錯；呼叫者先驗證）。 |
| 1032 | `norm10` | 第十輪線代基座 (`r_linalg10.mbt`) | `dot10` | 向量 L2 範數。 |
| 1033 | `proj_onto10` | 第十輪線代基座 (`r_linalg10.mbt`) | `dot10` | 正交投影到正交列組張成的子空間：P(x) = Σ_q ⟨q,x⟩ q。 |
| 1034 | `upper_tri10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 上三角投影：保留對角與上三角，其餘歸零。 |
| 1035 | `jacobian_fd10` | 第十輪線代基座 (`r_linalg10.mbt`) | `f` | Jacobian 有限差分（中心差分）：J_ij = (f_i(x + h e_j) − f_i(x − h e_j)) / 2h。 |
| 1036 | `det10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 行列式（部分選主元高斯消去，維度 1..16）。 |
| 1037 | `kernel_nonneg10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 轉移核基本檢查：方陣、元素有限且非負；「行隨機」另由各名詞自行以容差驗證。 |
| 1038 | `colsum_dev10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 行和最大偏差 max_j ｜Σ_i P_ij − 1｜（供隨機矩陣驗證；浮點容差由呼叫者決定）。 |
| 1039 | `row_stochastic_mix10` | 第十輪線代基座 (`r_linalg10.mbt`) | `kernel_nonneg10` | 行隨機轉移的平均：P̄ = Σ_k w_k P_k，權重 w 需非負且和為 1（驗證後才回傳）。 |
| 1040 | `kernel_l1_10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 兩個同尺寸轉移核的列（分布）L1 距離平均：d(P,Q) = n⁻¹ Σ_i Σ_j ｜P_ij − Q_ij｜。 |
| 1041 | `max_abs10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 矩陣最大絕對元素（∞-範數），供權重熵與校準界限使用。 |
| 1042 | `row_mat10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 由向量建立單列矩陣（方便測試與權重融合，n ≥ 1）。 |
| 1043 | `col_mat10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 由向量建立單行矩陣。 |
| 1044 | `diag_mat10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 對角矩陣（由向量建立）。 |
| 1045 | `mat_scale` | r_linalg_core.mbt (`r_linalg_core.mbt`) | — | L2 共用線性代數基座（Phase 0 下沉，解 SCC-1 `r_proof4 ↔ r_lyap2` 與 |
| 1046 | `mat_exp` | r_linalg_core.mbt (`r_linalg_core.mbt`) | `mat_scale` | 矩陣指數 exp(M)：縮放平方法（Taylor 12 階 + k 次平方）， |
| 1047 | `hj2d_linf` | r_linalg_core.mbt (`r_linalg_core.mbt`) | — | 逐點最大絕對差 `‖a−b‖∞`（原屬 `r_limits4`；HJ 網格與 PCTL Bellman |
| 1048 | `sorted_copy` | r_linalg_core.mbt (`r_linalg_core.mbt`) | — | 穩定排序複本（保角分位數、DKW 半徑與 kNN 熵共用）。 |
| 1049 | `lipschitz_compose8` | 91-92、102 連續性和梯度 (`r_lip8.mbt`) | — | 91：若 f、g 在所指定域分別具有常數 Lf、Lg 且 f 的值域位於 g 的域，則 g∘f 常數至多 Lg·Lf。 |
| 1050 | `holder_samples8` | 91-92、102 連續性和梯度 (`r_lip8.mbt`) | — | 92：檢查一組有限樣本的 Hölder 成對不等式；通過不代表全域證明。 |
| 1051 | `smooth_descent_upper8` | 91-92、102 連續性和梯度 (`r_lip8.mbt`) | — | 102：L-Lipschitz 梯度下的下降引理上界 f(x)+∇f(x)·(y−x)+L/2‖y−x‖²。 |
| 1052 | `rq_mat_mul15` | r_lll15.mbt (`r_lll15.mbt`) | `rq_zero`, `rq_add`, `rq_mul` | 矩陣乘積 `A·B`（`A` 為 `m×n`，`B` 為 `n×p`）。 |
| 1053 | `rq_eye15` | r_lll15.mbt (`r_lll15.mbt`) | `rq_one`, `rq_zero` | 單位矩陣。 |
| 1054 | `gram_schmidt15` | r_lll15.mbt (`r_lll15.mbt`) | `rq_sign`, `rq_div`, `rq_zero`, `rq_sub`, `rq_mul`, `rq_one` | Gram–Schmidt 正交化：回傳 `(b_star, mu)`，其中 |
| 1055 | `lll_reduce15` | r_lll15.mbt (`r_lll15.mbt`) | `gram_schmidt15`, `rq_eye15`, `rq_ratio`, `rq_sub`, `rq_mul`, `rq_add` +… | LLL 歸約：輸入基 `B`（`n` 個向量，存為行），回傳 `(B', U)` 使 |
| 1056 | `lll_verify15` | r_lll15.mbt (`r_lll15.mbt`) | `rq_mat_mul15`, `rq_eq`, `bareiss_det14`, `rq_abs`, `rq_one`, `gram_schmidt15` +… | LLL 憑證驗證：獨立檢查 `(B', U)` 是否為 `B` 的合法 LLL 歸約。 |
| 1057 | `lll_cert15` | r_lll15.mbt (`r_lll15.mbt`) | `rq_int`, `rq_zero`, `lll_reduce15`, `lll_verify15`, `rq_le`, `rq_eye15` | U4 憑證：對一個 2D 格基做 LLL 歸約，驗證端獨立檢查四項全過； |
| 1058 | `dl_box_eval` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `post`, `step` | $\text{d}\mathcal{L}$ 盒模態最弱前置條件求值器（`dl_box_eval`）： |
| 1059 | `dl_verify_di_dc` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `mpoly_lie_derivative`, `sos_verify`, `psatz_verify` | 微分不變量（DI）與微分切割（DC）符號證明檢驗器（`dl_verify_di_dc`）： |
| 1060 | `theorem_differential_dynamic_logic` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `dl_box_eval`, `variable`, `dl_verify_di_dc`, `constant` | 定理 79（`DL79`）：混成列車自動煞車（ATP）公理化最弱前置條件、`@rt.loop_inv_verify` 迴圈不變量，以及「直接 DI 失敗 |
| 1061 | `pctl_until_probs` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `markov_kernel_valid9`, `boolset_lfp`, `hj2d_linf` | PCTL「直到（Until）」機率向量求解器（`pctl_until_probs`）： |
| 1062 | `pctl_until_bounds9` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `markov_kernel_valid9`, `pctl_qualitative9` | 以「命中下界 + 尚未解析的存活質量」控制無界 PCTL until 誤差，而非把 Bellman 殘差誤當誤差界。 |
| 1063 | `pctl_check_threshold` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | — | 將輸入數值直接依 `>= threshold` 比較；不將近似值當作精確機率的認證。 |
| 1064 | `theorem_pctl` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `pctl_until_probs`, `pctl_qualitative9`, `sparse_ctl_sat` | 定理 80（`PCTL80`）：有界步數單調收斂、貝爾曼不動點零殘差，以及「CTL 全稱路徑 $\mathbf{A}[\Phi_1\,\mathbf{U |
| 1065 | `tltl_eval_trace` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | — | 計算 TLTL 公式在有限軌跡 `sig` 全時間點 $t \in [0, T]$ 上的魯棒度序列， |
| 1066 | `tltl_robustness` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `tltl_eval_trace` | 計算有限軌跡起點 $t=0$ 之 TLTL 量化魯棒度 $\rho(\phi, s_{0:T})$。 |
| 1067 | `tltl_smooth_extrema` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | — | 衍生算法（Log-Sum-Exp 光滑可微 TLTL 魯棒度近似）： |
| 1068 | `theorem_truncated_ltl` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `tltl_robustness`, `tltl_smooth_extrema` | 定理 81（`TLTL81`）：TLTL 與 RoB `@rt.stl_*` 對帳、Until–Release 對偶零殘差、平移靈敏度律 $\rho(\ |
| 1069 | `QPoly14::constant` | r_loop14.mbt (`r_loop14.mbt`) | `zero_powers14` | （見同檔定理或型別說明） |
| 1070 | `zero_powers14` | r_loop14.mbt (`r_loop14.mbt`) | — | （見同檔定理或型別說明） |
| 1071 | `QPoly14::variable` | r_loop14.mbt (`r_loop14.mbt`) | `zero_powers14`, `rq_one` | （見同檔定理或型別說明） |
| 1072 | `QPoly14::normalize` | r_loop14.mbt (`r_loop14.mbt`) | `rq_add`, `rq_sign` | 合併同類項、刪零（精確判定 `coeff = 0`）。 |
| 1073 | `QPoly14::add` | r_loop14.mbt (`r_loop14.mbt`) | — | （見同檔定理或型別說明） |
| 1074 | `QPoly14::scale` | r_loop14.mbt (`r_loop14.mbt`) | `rq_mul` | （見同檔定理或型別說明） |
| 1075 | `QPoly14::sub` | r_loop14.mbt (`r_loop14.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 1076 | `QPoly14::mul` | r_loop14.mbt (`r_loop14.mbt`) | `zero_powers14`, `rq_mul` | （見同檔定理或型別說明） |
| 1077 | `QPoly14::partial` | r_loop14.mbt (`r_loop14.mbt`) | `rq_mul`, `rq_int` | 形式偏導數。 |
| 1078 | `QPoly14::eval` | r_loop14.mbt (`r_loop14.mbt`) | `rq_zero`, `rq_mul`, `rq_pow_q`, `rq_add` | 精確求值（Horner 不適用於多元，改為逐項冪次累乘）。 |
| 1079 | `QPoly14::is_zero` | r_loop14.mbt (`r_loop14.mbt`) | — | 是否為零多項式。 |
| 1080 | `QPoly14::to_string` | r_loop14.mbt (`r_loop14.mbt`) | `rq_to_string` | 文字表示（降冪排序不必，僅供報告用）。 |
| 1081 | `qpoly_lie14` | r_loop14.mbt (`r_loop14.mbt`) | `constant`, `rq_zero` | 精確李導數 `L_f V = Σ (∂V/∂xᵢ)·fᵢ`。 |
| 1082 | `QuadTemplate14::build` | r_loop14.mbt (`r_loop14.mbt`) | `constant`, `rq_zero`, `variable`, `rq_div`, `rq_int`, `rq_one` | 由權重構造二次型。 |
| 1083 | `weight_grid14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_ratio`, `rq_one`, `rq_int` | 係數網格：`[1/2, 1, 3/2, 2]`，用於產生候選權重。 |
| 1084 | `sqrt_rq14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_sign`, `rq_ratio` | 有理數開平方：分子與分母皆為完全平方時回傳精確值，否則 `None` |
| 1085 | `qpoly_to_mpoly14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_to_double` | `QPoly14 → MPoly`（浮點係數）的轉換，僅用於把目標交給 M5 的 |
| 1086 | `sos_witness_neg14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_int`, `rq_sign`, `sqrt_rq14`, `rq_to_double`, `sos_verify`, `qpoly_to_mpoly14` | 把 `−L_f V` 交給 M5 的 `sos_verify`（真正的平方和分解）。 |
| 1087 | `derive_invariant14` | r_loop14.mbt (`r_loop14.mbt`) | `weight_grid14`, `rq_mul`, `rq_int`, `qpoly_lie14`, `sos_witness_neg14` | 自動化不變量推導迴圈（U2）。 |
| 1088 | `dl79_link14` | r_loop14.mbt (`r_loop14.mbt`) | `qpoly_lie14`, `constant`, `rq_one`, `sos_witness_neg14` | DL79 接線：候選不變量必須同時 |
| 1089 | `invariant_loop_cert14` | r_loop14.mbt (`r_loop14.mbt`) | `variable`, `rq_int`, `derive_invariant14`, `rq_one`, `dl79_link14`, `rq_vec_to_string14` | U2 憑證（局部）：三個向量場上的迴圈行為。 |
| 1090 | `rq_vec_to_string14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_to_string` | 有理數向量的顯示輔助。 |
| 1091 | `MdTable::new` | r_mdtable.mbt (`r_mdtable.mbt`) | — | （見同檔定理或型別說明） |
| 1092 | `MdTable::add` | r_mdtable.mbt (`r_mdtable.mbt`) | — | （見同檔定理或型別說明） |
| 1093 | `MdTable::render` | r_mdtable.mbt (`r_mdtable.mbt`) | — | （見同檔定理或型別說明） |
| 1094 | `cert_row` | r_mdtable.mbt (`r_mdtable.mbt`) | — | 單條憑證 → 表格列（Phase 0 自 `r_report.mbt` 下沉：只依賴 `Cert` 與 |
| 1095 | `table_extension_fn` | r_mdtable.mbt (`r_mdtable.mbt`) | `cert_row` | 把 `(標籤, 憑證)` 清單攤成表格（第 5/6/7 輪報告共用，避免重複碼）。 |
| 1096 | `flatten_w10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 權重向量平坦化（列優先的矩陣 → 向量）。 |
| 1097 | `wnorm10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `norm10` | 權重向量的二範數。 |
| 1098 | `lerp_w10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 參數空間直線插值 γ(s) = (1−s)w₀ + s w₁（線性模式連通的基本物件）。 |
| 1099 | `loss_barrier_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `wnorm10`, `vaxpy10`, `lerp_w10` | 107 證書 A：權重融合的拓撲障礙（損失障壁）。 |
| 1100 | `fisher_merge10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | Fisher 合併權重：以每任務梯度外積的和作 Fisher 資訊近似， |
| 1101 | `fisher_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `fisher_merge10`, `lerp_w10`, `vinf10` | 107 證書 B：Fisher 合併的最佳性與精確情形。 |
| 1102 | `task_vector_apply10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 以平移量 Δ 表示「任務向量」在單一權重上的作用：合併 w₁ + λΔ 時模型輸出變化 = λ·(dΔ)（線性化）。 |
| 1103 | `lin_model_out10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `dot10` | 線性模型輸出 y(w) = ⟨w, x⟩；以任務向量平移後的輸出差。 |
| 1104 | `task_arithmetic_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `task_vector_apply10`, `lin_model_out10`, `dot10` | 107 證書 C：任務算術（線性化區域內）之可加性。 |
| 1105 | `relu_net10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `dot10` | 權重置換等價：把 (a,b,c) 指派到隱藏位置的「接線」模型。 |
| 1106 | `permutation_equivalence_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `relu_net10`, `norm10`, `vaxpy10`, `flatten_w10`, `row_mat10` | 107 證書 D：功能等價類（置換對稱）是模型合併的固有非唯一性。 |
| 1107 | `kl_quadratic_form10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `dot10` | 特殊化指標：KL(p_data ‖ softmax(z + Δz)) 的二階展開。 |
| 1108 | `specialization_psd_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `kl_quadratic_form10` | 107 證書 E：特殊化指標的半正定性與平移不變性。 |
| 1109 | `merge_shrinkage_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `vaxpy10`, `dot10` | 112 證書 A：加權平均的收縮恆等式。 |
| 1110 | `subspace_projection_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `dot10` | 112 證書 B：Householder 反射的零空間與子空間合併。 |
| 1111 | `effective_rank10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 有效秩：對奇異值組（已排序）以「能量佔比 τ」截斷，返回保留個數。 |
| 1112 | `low_rank_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `diag_mat10` | 112 證書 C：低秩子空間合併的誤差界（Eckart–Young–Young）。 |
| 1113 | `subspace_merge_decompose10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `dot10` | 對兩個模型 (S₁,P₁)、(S₂,P₂) 的合併分解：以平均共享塊 + 各自私有塊計算輸出差。 |
| 1114 | `subspace_error_decomp_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `subspace_merge_decompose10` | 112 證書 D：共享/私有誤差分解（線性情形精確可加）。 |
| 1115 | `metalinear_weights10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `vaxpy10` | 線性元網路：w_θ = A θ + b（θ ∈ R^d，w ∈ R^n）。 |
| 1116 | `meta_affine_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `metalinear_weights10`, `lerp_w10`, `vinf10` | 113 證書 A：線性元網路可達集合是仿射子空間 {Aθ + b}，包含所有訓練解時存在「一次求解」的元參數。 |
| 1117 | `metaconj_weights10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `task_vector_apply10` | 共軛元網路：w_θ = W_base + Σ θ_k r_k（隨機基 r_k，固定種子）。 |
| 1118 | `meta_gradient_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `metalinear_weights10`, `vaxpy10`, `dot10`, `vinf10`, `metaconj_weights10` | 113 證書 B：共軛元網路 = 權重空間的低維仿射嵌入；其可達集合維度 ≤ k（以 Gram 秩檢驗）， |
| 1119 | `meta_rank_bound_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `metaconj_weights10`, `vaxpy10`, `dot10`, `vinf10`, `norm10` | 113 證書 C：元參數化的秩上限（可達集合是 ≤k 維仿射子空間）。 |
| 1120 | `soup_geometry10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `norm10`, `vaxpy10`, `lerp_w10`, `dot10` | 「模型湯」幾何：n 個模型權重兩兩距離矩陣，檢查三角不等式與（必要時）障壁。 |
| 1121 | `soup_triangle_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `soup_geometry10` | 117 證書 A：模型湯距離滿足三角不等式（歐氏距離）；合併障壁隨模型分離增大。 |
| 1122 | `multistep_compose_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `vinf10` | 117 證書 B：任務向量線性組合的「第 D 階校正」結構。 |
| 1123 | `cross_model_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `lin_model_out10` | 117 證書 C：跨模型融合的「權重空間內插」與「輸出空間內插」差異。 |
| 1124 | `symmetric_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `vinf10`, `lerp_w10` | 117 證書 D：對稱融合（群平均）在參數平均後得到等變模型。 |
| 1125 | `variational_dv_bound` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | Donsker–Varadhan (DV / MINE) 變分下界（單位：bits，對齊 `@rt.mutual_info`）： |
| 1126 | `variational_nwj_bound` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | Nguyen–Wainwright–Jordan (NWJ / $f$-GAN) 變分下界（單位：bits）： |
| 1127 | `infonce_bound_eval` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | InfoNCE 對比下界（批次大小 $K \ge 2$，含 1 個正樣本與 $K-1$ 個獨立邊際負樣本，單位：bits）： |
| 1128 | `mine_natural_gradient_ascent` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `variational_dv_bound` | 衍生算法（MINE 表格 critic 對角預條件梯度上升）： |
| 1129 | `theorem_mine_variational` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mutual_info`, `variational_dv_bound`, `variational_nwj_bound`, `mine_natural_gradient_ascent`, `infonce_bound_eval` | 定理 69（`MINE69`）：NWJ ≤ DV ≤ $I(X;Y)$ 變分夾擠鏈、點互資訊最優評分緊緻性、平移不變性分離、MINE 梯度收斂與 Inf |
| 1130 | `iss_lyapunov_synthesis` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mat_scale`, `lyap_solve_ct` | 對 Hurwitz 系統 $\dot{x} = Ax + Bu$ 與給定 $Q = \lambda_q I \succ 0$、Young 參數 $\va |
| 1131 | `theorem_iss_lyapunov` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `iss_lyapunov_synthesis`, `u` | 定理 70（`ISS70`）：Young 配方法最優參數 $\varepsilon^* = \lambda_{\min}(Q)/2$ 定理、有界輸入終極 |
| 1132 | `cqlf_max_eval` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | 計算逐點最大型複合二次李雅普諾夫函數 $V_{\max}(x) = \max_{k} x^\top P_k x$ 及其活躍指標集。 |
| 1133 | `cqlf_dini_derivative` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `cqlf_max_eval` | 計算 $V_{\max}(x)$ 沿向量場 $f(x)$ 的右上 Dini 方向導數： |
| 1134 | `cqlf_hull_eval_2mat` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mat_scale` | 計算凸包型複合二次函數（Hu & Lin 2003）在雙橢球 $\gamma \in [0, 1]$ 下的包絡值： |
| 1135 | `theorem_composite_quadratic_lyap` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `cqlf_max_eval`, `cqlf_hull_eval_2mat`, `cqlf_dini_derivative` | 定理 71（`CQLF71`）：CQLF 水平集包含鏈 $\{V_{\max}\le 1\} \subsetneq \mathcal{E}(P_1) \ |
| 1136 | `lasalle_higher_lie_chain` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mpoly_lie_derivative` | 高階形式李導數鏈計算器（`lasalle_higher_lie_chain`）： |
| 1137 | `lasalle_invariant_kernel_prune` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | 衍生算法（LaSalle 退化零集 $E$ 之有限樣本、有限步零集前向修剪器）： |
| 1138 | `theorem_lasalle_invariance` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `variable`, `lasalle_higher_lie_chain`, `lasalle_invariant_kernel_prune` | 定理 72（`LAS72`）：半負定 $\dot{V} = -x_2^4 \le 0$ 阻尼系統之 LaSalle 最大不變集 $M = \{0\}$  |
| 1139 | `hebb_step10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | Hebbian 一步（純 Hebb）：w ← w + η·x·y（標量權重，x、y 為輸入/輸出活性）。 |
| 1140 | `hebb_unbounded_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `hebb_step10` | 109 證書 A：純 Hebb 權重無界（非收斂），且對正相關輸入單調增。 |
| 1141 | `oja_step10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `dot10` | Oja 規則一步：w ← w + η·y·(x − y·w)，y = wᵀx（單神經元）。 |
| 1142 | `oja_eigen_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `oja_step10`, `norm10` | 109 證書 B：Oja 學習把權重拉向輸入相關矩陣的主特徵向量（範數收斂到 1）。 |
| 1143 | `synaptic_normalize10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `norm10` | 突觸歸一化：w ← w / ‖w‖₂（乘性）、w ← max(0, w − λw')（減性，省略）。 |
| 1144 | `normalized_hebb_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `dot10`, `synaptic_normalize10`, `norm10` | 109 證書 C：突觸歸一化使 Hebb 動力學有界（範數守恆），且保持相對形態。 |
| 1145 | `stdp_kernel10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | STDP 核：A₊exp(−Δt/τ₊)（Δt>0，LTP）與 −A₋exp(Δt/τ₋)（Δt<0，LTD），τ₊=τ₋=τ。 |
| 1146 | `stdp_shift_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `stdp_kernel10` | 109 證書 D：STDP 的時間移位不變性與反對稱。 |
| 1147 | `softmax10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 穩定 softmax：a_i = exp(s_i/τ) / Σ exp(s_j/τ)。 |
| 1148 | `attn_entropy10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 注意力熵 H(a) = −Σ a_i ln a_i（自然對數；0 ≤ H ≤ ln n）。 |
| 1149 | `attn_entropy_bound_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `softmax10`, `attn_entropy10` | 110 證書 A：注意力熵的界 0 ≤ H ≤ ln n，兩端可達。 |
| 1150 | `score_fraction_entropy10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `attn_entropy10` | 分數比例熵：s̄_i = ｜s_i｜ / Σ｜s_j｜ ⇒ H_frac 與 softmax 熵的關係（正規化後 > softmax 熵）。 |
| 1151 | `attn_temperature_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `attn_entropy10`, `softmax10`, `score_fraction_entropy10` | 110 證書 B：溫度單調性（τ 增大 ⇒ 熵不減），且分數比例熵是上界族的「零溫度極限」對照。 |
| 1152 | `attn_concentration10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `attn_entropy10` | 注意力集中度（1 − H/ln n）：0 表均勻，1 表 one-hot。 |
| 1153 | `attn_jensen_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `softmax10`, `attn_entropy10` | 110 證書 C：集中度與「有效頭數」互補，且 grouped-head 平均熵 ≤ 各自熵平均（凹性）。 |
| 1154 | `attn_dimension_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `softmax10`, `attn_entropy10` | 110 證書 D：注意力熵的維度上界（同一分數譜下 n 增加時 ln n 增大）。 |
| 1155 | `ece10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 期望校準誤差（ECE）：以等寬分箱計算 Σ (n_b/N)·｜acc_b − conf_b｜。 |
| 1156 | `ece_zero_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `ece10` | 110 與 111 共享的分箱一致檢查：置信度全等於準確率時 ECE = 0（完美校準）。 |
| 1157 | `ece_overconfidence_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `ece10` | 過度自信的偏移：所有置信度 +δ（夾到 1），準確率不變 ⇒ ECE 增加（對上分箱）。 |
| 1158 | `calibration_gap_decomposition10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `ece10` | 校準分歧分解：ECE ≥ 分歧誤差（以分箱對準確率的加權絕對差為下界）。 |
| 1159 | `calibration_decomposition_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `calibration_gap_decomposition10` | 111 證書 C：ECE 與分歧/解析度的三方夾擠關係。 |
| 1160 | `isotonic_fit10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 保序回歸（PAV，乾淨實作）：輸入 (conf, 0/1)，輸出 (代表置信度, 校準後機率) 的單調階梯。 |
| 1161 | `isotonic_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `isotonic_fit10` | 111 證書 D：保序回歸的單調性與「校準階梯」的最優性（與任何單調非減曲線比較殘差）。 |
| 1162 | `nll_temp10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 負對數似然（NLL）於溫度縮放 T：NLL(T) = −Σ [y ln σ(z/T) + (1−y) ln(1−σ(z/T))]。 |
| 1163 | `temp_scaling_convex_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `nll_temp10` | 111 證書 E：溫度縮放的 NLL 在可用資料上呈「單谷」（差分由負轉正且之後不回頭）， |
| 1164 | `brier10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | Brier 分數：Σ (p_i − y_i)² / n；與 NLL 同為 proper scoring rule（各自最佳於真機率）。 |
| 1165 | `brier_proper_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `brier10` | 111 證書 F：proper scoring rule（Brier）在真機率取唯一極小。 |
| 1166 | `tied_forward10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 共享參數前向（權重綁定）：多層共用同一權重 W，y = Wᵀ(Wᵀ(...Wᵀx))，L 層。 |
| 1167 | `tied_gradient_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `tied_forward10` | 共享權重下的梯度加總定理（數值見證）： |
| 1168 | `shared_param_count10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 可訓練參數數：層式網路（每層 n_l → n_{l+1}）在共享間隔 g 下的參數數 |
| 1169 | `shared_param_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `shared_param_count10` | 115 證書 B：權重共享的參數數守恆（複用率）。 |
| 1170 | `tie_project10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 共享投影算子：把「未共享」的權重空間投影到共享子空間（層間平均）。 |
| 1171 | `tie_idempotent_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `tie_project10`, `vinf10` | 115 證書 C：綁定投影是冪等投影（P² = P），且把層間差異壓為 0。 |
| 1172 | `toeplitz10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | Toeplitz 摺積矩陣（1D，核 k，長度 n 的輸出）：T[i,j] = k[i−j]，越界 0。 |
| 1173 | `toeplitz_reuse_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `toeplitz10`, `vinf10` | 115 證書 D：跨層複用（同核多層）等價於單一 Toeplitz 幂（T^L）作用， |
| 1174 | `dft10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 第十輪（E）：名詞 114 傅立葉神經算子（Fourier Neural Operator） |
| 1175 | `idft10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 逆離散傅立葉變換：x_j = (1/n) Σ_k X_k e^{2πijk/n}，回傳實部（虛部應為 0）。 |
| 1176 | `circular_conv10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 循環摺積：(x ⊛ w)_i = Σ_j x_j w_{(i−j) mod n}。 |
| 1177 | `fourier_multiplier10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10`, `idft10` | 傅立葉乘子：y = IDFT( λ ⊙ X )，λ 為逐模態複數乘子（re/im 陣列）。 |
| 1178 | `kernel_multiplier10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10` | 由實數核 h 產生其傅立葉乘子（循環摺積的頻域表示）。 |
| 1179 | `fno_parseval_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10`, `idft10`, `vinf10` | 114 證書 A：Parseval 能量守恆（離散）‖x‖² = (1/n)‖X‖²。 |
| 1180 | `fno_convolution_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `kernel_multiplier10`, `fourier_multiplier10`, `circular_conv10`, `vinf10` | 114 證書 B：摺積定理（FNO 積分算子的離散化身）。 |
| 1181 | `shift10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 循環位移算子： (T_s x)_i = x_{(i−s) mod n}。 |
| 1182 | `fno_shift_equivariance_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `shift10`, `fourier_multiplier10`, `vinf10` | 114 證書 C：平移等變性 —— 任意傅立葉乘子與循環位移可交換。 |
| 1183 | `lowpass10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10`, `idft10` | 低頻截斷重建：保留 ｜k｜ ≤ m 的模態（保持共軛對稱）後回傳時域訊號。 |
| 1184 | `fno_truncation_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `lowpass10`, `vinf10` | 114 證書 D：頻譜截斷誤差隨模態數單調下降（平滑訊號的可壓縮性）。 |
| 1185 | `fno_layer10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `fourier_multiplier10` | 多通道有限格點 FNO 層： |
| 1186 | `fno_layer_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `fno_layer10`, `shift10`, `vinf10` | 114 完整有限 FNO 層證書：多通道 W+R+ReLU，並在兩個位移與 8 個格點上驗證循環平移等變。 |
| 1187 | `fno_spectral_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `fno_parseval_cert10`, `fno_convolution_cert10`, `fno_shift_equivariance_cert10`, `fno_truncation_cert10`, `fno_layer_cert10` | 114 證書 E（綜合）：FNO 層的三大結構一次驗證 —— |
| 1188 | `orbit_step11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | — | 有限狀態仿射映射：f(x)=(a·x+c) mod m；負值以非負剩餘表示。 |
| 1189 | `orbit_trace11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_step11` | 從 start 迭代至首次重入。states 只存首次出現的各狀態； |
| 1190 | `orbit_backtrack11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | — | 從週期入口沿原軌跡反向回溯至起點，輸出 [入口, …, 起點]。 |
| 1191 | `orbit_preimages11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_step11` | 反向纖維：列舉有限狀態中所有滿足 f(x)=target 的前像（遞增順序）。 |
| 1192 | `orbit_basin_size11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_trace11`, `orbit_preimages11` | 所選週期的吸引盆地大小：從週期節點出發，沿反向前像圖做 BFS 閉包。 |
| 1193 | `orbit_reentry_profile11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_trace11` | 全域重入剖面：[有正尾長的起點數, 最大尾長, 最大週期長]。 |
| 1194 | `orbit_reentry_cert11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_trace11`, `orbit_backtrack11`, `orbit_step11` | 126 證書 A：重入時刻與回溯 —— x↦2x mod 64、x₀=48：48→32→0→0。 |
| 1195 | `orbit_backtrack_basin_cert11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_preimages11`, `orbit_basin_size11`, `orbit_trace11`, `orbit_backtrack11` | 126 證書 B：前像樹與整個盆地 —— 0 的直接前像恰為 {0,32}； |
| 1196 | `orbit_reentry_transition_cert11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_reentry_profile11`, `orbit_trace11` | 126 證書 C：可逆性分岔的重入剖面 —— 模 64 下，3x+1 是置換， |
| 1197 | `sparse_game9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 建立並驗證非阻塞有限擾動博弈，複製轉移以降低別名風險。 |
| 1198 | `sparse_post9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 不限 64 個狀態：計算每一步的存在前向映像（所有動作及擾動取聯集）。 |
| 1199 | `sparse_cpre9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 稀疏受控前驅：∃ 控制 a，∀ 後繼 t∈Post(s,a)，t∈T。 |
| 1200 | `sparse_must_reach9` | r_pillar9.mbt (`r_pillar9.mbt`) | `sparse_cpre9` | 至多 k 步目標集的逐層動態規劃。每一步策略對所有擾動均有效。 |
| 1201 | `graph_simulation9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 精化／仿真關係的局部證書：給定函數抽象 map，逐條檢查具體邊的抽象對應邊； |
| 1202 | `invariant_cegis9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 有限候選不變量的反例導引篩選：每候選須含全部初態、包含於 safe、對所有動作擾動閉合。 |
| 1203 | `cegar_status9` | r_pillar9.mbt (`r_pillar9.mbt`) | `cegar_verify_loop` | 包裝舊 CEGAR，將抽象安全、具體不安全、預算耗盡區分；仍會計算完整有限具體可達集。 |
| 1204 | `strong_bisimulation9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 餘歸納支柱：計算有限標記轉移系統上的最大強雙模擬關係。 |
| 1205 | `simulation_safety9` | r_pillar9.mbt (`r_pillar9.mbt`) | `graph_simulation9` | 安全精化證書：檢查邊模擬、初態映射，以及具體危險狀態皆映入抽象危險狀態， |
| 1206 | `stochastic_rows9` | r_prob9.mbt (`r_prob9.mbt`) | — | 檢查有限狀態轉移核。由於 Float 近似，每列和容許 1e-12 的誤差， |
| 1207 | `markov_kernel_valid9` | r_prob9.mbt (`r_prob9.mbt`) | `stochastic_rows9` | 方陣馬可夫核檢查，委派共用的列隨機性契約。 |
| 1208 | `pctl_qualitative9` | r_prob9.mbt (`r_prob9.mbt`) | `markov_kernel_valid9`, `boolset_lfp` | 對有限 DTMC 的 P[phi1 U phi2] 作定性判定： |
| 1209 | `maximal_coupling9` | r_prob9.mbt (`r_prob9.mbt`) | — | 構造有限離散分佈的最大耦合矩陣 Γ，對角放 min(pᵢ,qᵢ)，剩餘質量按外積分配。 |
| 1210 | `local_lemma_check9` | r_prob9.mbt (`r_prob9.mbt`) | — | Lovász 局部引理的非對稱條件數值檢查器。neighbors 必須為對稱、無自迴圈的依賴圖； |
| 1211 | `proof13_expected_source_hash` | r_proof13.mbt (`r_proof13.mbt`) | — | `proof/` 形式證明來源的打包雜湊演算法（與 `tools -- proof-hash` 相同）： |
| 1212 | `parse_proof_summary13` | r_proof13.mbt (`r_proof13.mbt`) | — | 解析 `proof.proof.json` 摘要欄位：回傳 |
| 1213 | `proof13_status` | r_proof13.mbt (`r_proof13.mbt`) | `proof13_expected_source_hash`, `parse_proof_summary13` | 判定證明綁定狀態。`source_hash` 為 `None` 表示讀不到 |
| 1214 | `proof13_bound` | r_proof13.mbt (`r_proof13.mbt`) | — | 證明綁定是否成立（E4 的前提）。 |
| 1215 | `proof13_status_live` | r_proof13.mbt (`r_proof13.mbt`) | `proof13_status` | 以目前 repo 內的 `proof/` 檔案即時計算來源雜湊並讀取報告， |
| 1216 | `proof_items13` | r_proof13.mbt (`r_proof13.mbt`) | `proof13_bound` | 第十三輪「已機械證明」清單（對應 `proof/*.mbt` 的契約）。 |
| 1217 | `proof_item_count13` | r_proof13.mbt (`r_proof13.mbt`) | — | 證明項總數。 |
| 1218 | `all_proved13` | r_proof13.mbt (`r_proof13.mbt`) | `proof13_bound` | 所有證明項是否都機械證明成立（需傳入綁定狀態；`BoundToSource` 才算）。 |
| 1219 | `proof_coverage13` | r_proof13.mbt (`r_proof13.mbt`) | `proof_items13` | 證明覆蓋率：回傳 `(已證數, 總數, 未證清單)`。 |
| 1220 | `trusted_surface13` | r_proof13.mbt (`r_proof13.mbt`) | — | 第十三輪的 trusted surface 清單（必須誠實列出的部分）。 |
| 1221 | `render_report13` | r_proof13.mbt (`r_proof13.mbt`) | `proof_items13`, `trusted_surface13` | 第十三輪報告（Markdown）。 |
| 1222 | `arith_sum` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | — | 算術封閉式：第 13 輪證明契約（原 `proof/arith.mbt`，第 18 輪遷入 `mbt/`）。 |
| 1223 | `geom_partial_sum` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | `le` | 等比部分和 `1 + r + … + r^(n-1)`（`r ≥ 1`）之非負性。 |
| 1224 | `bernoulli` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | `le` | 伯努利不等式：`x ≥ -1, n ≥ 0 ⇒ (1+x)^n ≥ 1 + n·x`。 |
| 1225 | `mult_pow` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | — | `r^k`：`#proof_decrease` 示範（遞迴變體必須顯式給出）。 |
| 1226 | `amgm` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | — | AM–GM（n = 2）：`a² + b² ≥ 2ab`。 |
| 1227 | `cauchy2` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | — | 柯西–施瓦茨（n = 2）。 |
| 1228 | `tri` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | — | 三角不等式：`｜a+b｜ ≤ ｜a｜ + ｜b｜`。 |
| 1229 | `div_mod_recompose` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | `le` | 整除消去：`0 < b ∧ 0 ≤ a ⇒ a/b·b + a%b = a`（歐幾里得除法的重組恆等式）。 |
| 1230 | `prefix_monotone` | r_proof13_core_arith.mbt (`r_proof13_core_arith.mbt`) | `le` | 前綴單調：若每步增量非負，則第 `n` 步不小於第 `m` 步（`m ≤ n`）。 |
| 1231 | `midpoint` | r_proof13_core_numeric.mbt (`r_proof13_core_numeric.mbt`) | `le` | 數值／幾何核心：第 13 輪證明契約（原 `proof/numeric.mbt`，第 18 輪遷入 `mbt/`）。 |
| 1232 | `midpoint_error` | r_proof13_core_numeric.mbt (`r_proof13_core_numeric.mbt`) | `le` | 以中點為中心的誤差界：整數版「`x ∈ [lo,hi]` ⇒ `｜x - mid｜ ≤ max(mid-lo, hi-mid)`」。 |
| 1233 | `bisect_steps` | r_proof13_core_numeric.mbt (`r_proof13_core_numeric.mbt`) | `le` | 二分收縮：每步 `hi - lo` 嚴格變小（`lo < hi`），故迴圈終止且誤差單調不增。 |
| 1234 | `linear_search` | r_proof13_core_numeric.mbt (`r_proof13_core_numeric.mbt`) | — | 線性搜尋：回傳第一個命中索引，否則 `-1`。 |
| 1235 | `sum_products` | r_proof13_core_numeric.mbt (`r_proof13_core_numeric.mbt`) | — | 三次封閉式：`Σ_{i<n} i(i+1) = n(n-1)(n+1)/3`，以 `3s = n(n-1)(n+1)` 表達。 |
| 1236 | `binary_search` | r_proof13_core_search.mbt (`r_proof13_core_search.mbt`) | — | 已驗證搜尋：第 13 輪證明契約（原 `proof/search.mbt`，第 18 輪遷入 `mbt/`）。 |
| 1237 | `array_max` | r_proof13_core_search.mbt (`r_proof13_core_search.mbt`) | — | 陣列最大值（`n = xs.length()`，`n ≥ 1`）。 |
| 1238 | `atom_poly15` | r_qe15.mbt (`r_qe15.mbt`) | — | 取原子的多項式。 |
| 1239 | `formula_atoms15` | r_qe15.mbt (`r_qe15.mbt`) | — | 收集公式中的全部原子。 |
| 1240 | `qe_fragment_ok15` | r_qe15.mbt (`r_qe15.mbt`) | `formula_atoms15`, `poly_deg`, `poly_trim`, `atom_poly15` | 片段檢查：全部原子多項式次數 ≤ 2（虛代換片段）。 |
| 1241 | `sign_surd15` | r_qe15.mbt (`r_qe15.mbt`) | `rq_sign`, `rq_mul`, `rq_sub` | `a + b√d` 的符號（`a, b ∈ ℚ`，`d ≥ 0`）。回傳 −1/0/1。 |
| 1242 | `sign_two_surd15` | r_qe15.mbt (`r_qe15.mbt`) | `rq_sign`, `sign_surd15`, `rq_sub`, `rq_add`, `rq_mul`, `rq_int` | `A + B√d₁ + C√d₂` 的符號（`d₁, d₂ > 0`）。回傳 −1/0/1。 |
| 1243 | `quad_roots15` | r_qe15.mbt (`r_qe15.mbt`) | `poly_trim`, `poly_deg`, `rq_div`, `rq_neg`, `rq_zero`, `rq_one` +… | 二次多項式 `p`（次數 ≤ 2，係數低→高）的全部實根。 |
| 1244 | `root_cmp15` | r_qe15.mbt (`r_qe15.mbt`) | `rq_sub`, `rq_div`, `rq_zero`, `rq_int`, `sign_two_surd15` | 兩根的精確比較：回傳 −1（r1<r2）、0（相等）、1（r1>r2）。 |
| 1245 | `root_eval_sign15` | r_qe15.mbt (`r_qe15.mbt`) | `poly_trim`, `poly_deg`, `rq_zero`, `rq_mul`, `rq_add`, `rq_div` +… | 多項式 `p`（次數 ≤ 2）在根 `r` 處的值的符號（精確）。 |
| 1246 | `atom_holds_at_root15` | r_qe15.mbt (`r_qe15.mbt`) | `root_eval_sign15`, `atom_poly15` | 原子在根 `r` 處是否成立（精確）。 |
| 1247 | `atom_holds_at_rat15` | r_qe15.mbt (`r_qe15.mbt`) | `poly_sign_at`, `atom_poly15` | 原子在有理點 `x` 處是否成立（精確）。 |
| 1248 | `formula_holds_at_root15` | r_qe15.mbt (`r_qe15.mbt`) | `atom_holds_at_root15` | 公式在根 `r` 處是否成立。 |
| 1249 | `formula_holds_at_rat15` | r_qe15.mbt (`r_qe15.mbt`) | `atom_holds_at_rat15` | 公式在有理點 `x` 處是否成立。 |
| 1250 | `qe_exists15` | r_qe15.mbt (`r_qe15.mbt`) | `qe_fragment_ok15`, `formula_atoms15`, `quad_roots15`, `atom_poly15`, `root_cmp15`, `formula_holds_at_root15` +… | 虛代換 QE：判定 `∃x. f(x)`（`f` 的原子次數 ≤ 2）。 |
| 1251 | `qe_cert15` | r_qe15.mbt (`r_qe15.mbt`) | `rq_int`, `rq_zero`, `qe_exists15`, `rq_one`, `qe_fragment_ok15` | U1 憑證：二次虛代換 QE 在經典例子上給出正確判定， |
| 1252 | `rq_ratio` | r_rat12.mbt (`r_rat12.mbt`) | — | 以 (分子, 分母) 建構最簡分數；分母為負時同時翻號，分母 0 被夾成 1（並由上層檢查）。 |
| 1253 | `rq_int` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1254 | `rq_zero` | r_rat12.mbt (`r_rat12.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 1255 | `rq_one` | r_rat12.mbt (`r_rat12.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 1256 | `rq_half` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1257 | `rq_of_double_exact` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_ratio` | 精確地把有限 Double 轉成有理數（用位元拆解，完全沒有誤差）。 |
| 1258 | `rq_add` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | （見同檔定理或型別說明） |
| 1259 | `rq_neg` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1260 | `rq_sub` | r_rat12.mbt (`r_rat12.mbt`) | `rq_add`, `rq_neg` | （見同檔定理或型別說明） |
| 1261 | `rq_mul` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | （見同檔定理或型別說明） |
| 1262 | `rq_div` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | （見同檔定理或型別說明） |
| 1263 | `rq_sign` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1264 | `rq_lt` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1265 | `rq_le` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1266 | `rq_eq` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1267 | `rq_abs` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `rq_neg` | （見同檔定理或型別說明） |
| 1268 | `rq_to_string` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1269 | `rq_to_double` | r_rat12.mbt (`r_rat12.mbt`) | — | 最近 Double（供顯示與「區間是否包住該有理數」以外的用途）。 |
| 1270 | `rq_in_iv12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_of_double_exact`, `rq_le` | 精確包含性檢查：有理數 `q` 是否在對外舍入區間 `iv` 內？ |
| 1271 | `poly_trim` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign` | （見同檔定理或型別說明） |
| 1272 | `poly_deg` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim` | （見同檔定理或型別說明） |
| 1273 | `poly_add_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add`, `poly_trim` | （見同檔定理或型別說明） |
| 1274 | `poly_mul_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add`, `rq_mul`, `poly_trim` | 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：RQ 上的多項式乘法。 |
| 1275 | `poly_scale_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_mul`, `poly_trim` | （見同檔定理或型別說明） |
| 1276 | `poly_deriv_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_mul`, `rq_int`, `poly_trim` | （見同檔定理或型別說明） |
| 1277 | `poly_divmod_q` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim`, `poly_deg`, `rq_zero`, `rq_div`, `rq_mul`, `poly_add_q` +… | 多項式帶餘除法（除式首係數必須非 0）。 |
| 1278 | `poly_eval_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add`, `rq_mul` | 多項式在有理點的值（Horner）。 |
| 1279 | `poly_sign_at` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `poly_eval_q` | 多項式在有理點的符號（−1/0/1）；用於 Sturm 序列的變號計數。 |
| 1280 | `sturm_sequence` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim`, `poly_deg`, `poly_deriv_q`, `poly_divmod_q`, `poly_scale_q`, `rq_int` | 多項式的 Sturm 序列：`p₀=p, p₁=p′, p_{k+1} = −rem(p_{k−1}, p_k)`。 |
| 1281 | `sturm_variations` | r_rat12.mbt (`r_rat12.mbt`) | `poly_sign_at` | 在點 `x` 處 Sturm 序列的變號數（忽略零項）。 |
| 1282 | `sturm_root_count` | r_rat12.mbt (`r_rat12.mbt`) | `rq_lt`, `poly_deg`, `poly_sign_at`, `sturm_sequence`, `sturm_variations` | Sturm 定理：`(a, b]` 內 `p` 的相異實根個數 = `V(a) − V(b)`。 |
| 1283 | `ominimal_cell_count12` | r_rat12.mbt (`r_rat12.mbt`) | `sturm_root_count`, `rq_sub`, `rq_half_zero`, `rq_div`, `rq_mul`, `rq_int` +… | o‑極小性（o-minimality）的可執行內容：以 Sturm 根計數把 |
| 1284 | `rq_half_zero` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | 一個極小的正有理數（`1/10^9`），用於把 Sturm 端點推進開區間內部。 |
| 1285 | `positive_on_interval12` | r_rat12.mbt (`r_rat12.mbt`) | `poly_sign_at`, `sturm_root_count` | 正性定理（單變數，Sturm 版）：`p > 0` 在 `[a,b]` 上恆成立 |
| 1286 | `fm_eliminate12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `rq_neg`, `rq_add`, `rq_mul` | 消去第 `j` 個變數：下界 × 上界兩兩配對（FM 的核心步驟）。 |
| 1287 | `fm_constants_hold12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign` | 檢查一組不含變數的不等式是否全部成立（常數判定）。 |
| 1288 | `fm_satisfiable12` | r_rat12.mbt (`r_rat12.mbt`) | `fm_eliminate12`, `fm_constants_hold12` | 量詞消去（線性片段）：判定 `∃x₁…xₖ. ⋀ᵢ cᵢ ≥ 0` 是否可滿足。 |
| 1289 | `lin_ineq_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_int` | 由「係數列表 → 線性不等式」的小幫手（測試與報表用）。 |
| 1290 | `bernstein_coeffs12` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim`, `poly_deg`, `rq_lt`, `rq_sub`, `rq_zero`, `rq_int` +… | 單變數多項式在 `[a,b]` 上的 Bernstein 係數：`b_k = Σ_{i≤k} p_i C(k,i)/C(n,i) · (b−a)^i · |
| 1291 | `rq_pow_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_one`, `rq_mul` | （見同檔定理或型別說明） |
| 1292 | `binomial12` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1293 | `bernstein_positive_cert12` | r_rat12.mbt (`r_rat12.mbt`) | `bernstein_coeffs12`, `rq_sign` | Bernstein 正性定理（充分條件，精確）：所有 Bernstein 係數 ≥ 0 ⇒ `p ≥ 0` 於 `[a,b]`。 |
| 1294 | `rq_psd12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_eq`, `rq_sign`, `rq_div`, `rq_sub`, `rq_mul`, `rq_zero` | 精確 PSD 檢查：對稱矩陣 A（AQ 為 `Array[Array[RQ]]`）是否半正定。 |
| 1295 | `poly2_coeff` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add` | 收集同類項後查係數。 |
| 1296 | `sos_verify12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `rq_eq`, `poly2_coeff`, `rq_psd12` | SOS 檢查器（兩變數齊次情形，精確）： |
| 1297 | `disturbed_graph8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 驗證非阻塞有限轉移關係；複製各列以避免呼叫者修改。 |
| 1298 | `disturbed_post8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 87：一步存在前向映像；聯集控制與擾動的所有後繼。 |
| 1299 | `disturbed_forward8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `disturbed_post8` | 85、87：含初態的 0..k 前向映像序列；所有動作、擾動的可能軌跡皆被包含。 |
| 1300 | `robust_eventual8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 86：在至多 k 步必達 target 的狀態。量詞次序 ∃ 控制 ∀ 擾動； |
| 1301 | `kinduction8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 88：以完整有限圖驗 k 歸納；基地含 0..k−1 步，步進量化所有長 k 安全路徑。 |
| 1302 | `invariant_algebra8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `mpoly_lie_derivative`, `sos_verify` | 89：以已有 SOS／Positivstellensatz 恆等式檢查代數與半代數不變量的連續流導數。 |
| 1303 | `sorted_length_invariant8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 90：檢驗排序與長度契約；此為執行期檢查，不是靜態依賴型別。 |
| 1304 | `robust_policy8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `robust_eventual8` | 提取「至多 k 步必達」時的首步策略：已在目標或不在集合用 -1； |
| 1305 | `sorted_insert8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `sorted_length_invariant8` | 排序陣列插入，保持非降順序及長度加一；先拒絕無效輸入。 |
| 1306 | `rw_layer_gain18` | r_realw18.mbt (`r_realw18.mbt`) | — | 第十八輪 B：真實權重的連續時間軌跡與 CFL 穩定性 |
| 1307 | `rw_layers18` | r_realw18.mbt (`r_realw18.mbt`) | — | 真實權重的層數（Qwen3.5-0.8B：24 層）。 |
| 1308 | `rw_tensor_count18` | r_realw18.mbt (`r_realw18.mbt`) | — | 真實張量總數（manifest 的 tensors 長度）。 |
| 1309 | `rw_total_params18` | r_realw18.mbt (`r_realw18.mbt`) | — | 真實參數總數（與 safetensors 標頭逐位相同）。 |
| 1310 | `rw_lambda18` | r_realw18.mbt (`r_realw18.mbt`) | `rw_layer_gain18` | 真實權重的 `λ = max_k g_k`：顯式 Euler 的放大率上界。 |
| 1311 | `rw_step18` | r_realw18.mbt (`r_realw18.mbt`) | — | 場的單步：`u' = u + h·g·(1 − u)`（logistic 型的層間推進，`u ∈ [0,1]`）。 |
| 1312 | `rw_flow18` | r_realw18.mbt (`r_realw18.mbt`) | `rw_layer_gain18`, `rw_step18` | 走完 24 層（一輪「深度 = 時間」的推進）。 |
| 1313 | `rw_trajectory18` | r_realw18.mbt (`r_realw18.mbt`) | `rw_layer_gain18`, `rw_step18` | 走 `rounds` 輪（每輪 24 層）。回傳軌跡（長度 `rounds·24 + 1`）。 |
| 1314 | `rw_traj_cert18` | r_realw18.mbt (`r_realw18.mbt`) | `rw_layer_gain18`, `rw_trajectory18`, `rw_lambda18` | 真實權重軌跡的單調性：`u' = u + h·g·(1−u)` 在 `u ∈ (0,1)` 且 `h·g > 0` 時 |
| 1315 | `rw_cfl_cert18` | r_realw18.mbt (`r_realw18.mbt`) | `rw_lambda18`, `rw_trajectory18`, `rw_layer_gain18` | CFL 憑證（真權重版）：`λ = max_k g_k`，顯式 Euler 的穩定界是 `h·λ ≤ 2`。 |
| 1316 | `rw_vs_surrogate18` | r_realw18.mbt (`r_realw18.mbt`) | `rw_layer_gain18` | 替代場 → 真權重的對照：第十七輪用 splitmix64 造的層場，其放大率與 |
| 1317 | `table_terms10` | 第十輪報告 (`r_report10.mbt`) | — | 第十輪報告產生器（`moon run cli -- report10` → `report10.md`）。 |
| 1318 | `table_functions10` | 第十輪報告 (`r_report10.mbt`) | `add` | §3 的函式級表格：函式/結構、功用、主要依賴、相關數學結構與前提。 |
| 1319 | `table_debug10` | 第十輪報告 (`r_report10.mbt`) | — | §6 的技術債與除錯表格（本輪實際抓到的錯誤）。 |
| 1320 | `table_limits10` | 第十輪報告 (`r_report10.mbt`) | — | §6 的「使用界限」清單（無條件主張的收斂）。 |
| 1321 | `render_report10` | 第十輪報告 (`r_report10.mbt`) | `table_terms10`, `table_functions10`, `round10_examples`, `table_debug10`, `table_limits10`, `suite_stats` | 第十輪完整報告（Markdown）。 |
| 1322 | `table_terms11` | 第十一輪報告 (`r_report11.mbt`) | — | 第十一輪報告（名詞 120–137）：資料表與執行見證皆由 MoonBit 產生。 |
| 1323 | `render_report11` | 第十一輪報告 (`r_report11.mbt`) | `table_terms11`, `round11_examples`, `suite_stats`, `requirements` | 第十一輪 Markdown 報告。 |
| 1324 | `table_limitations12` | r_report12.mbt (`r_report12.mbt`) | — | 第十二輪報告（方法總動員打通第 2–11 回合的限制）。 |
| 1325 | `table_unresolved12` | r_report12.mbt (`r_report12.mbt`) | — | 未打通項的明確清單（避免「全部解除」式漂移）。 |
| 1326 | `table_api12` | r_report12.mbt (`r_report12.mbt`) | — | 本輪新增公開 API 一覽（函式 → 功用 → 對應方法）。 |
| 1327 | `render_report12` | r_report12.mbt (`r_report12.mbt`) | `round12_methods`, `table_limitations12`, `table_unresolved12`, `table_api12`, `suite_stats`, `requirements` | 第十二輪 Markdown 報告。 |
| 1328 | `round14_methods` | r_report14.mbt (`r_report14.mbt`) | `static_analysis_cert14`, `resultant_cert14`, `invariant_loop_cert14`, `rho_cert14`, `ipm_cert14` | 第十四輪報告：把 U1–U6 的「靜態分析器 / 原對偶內點法 / Sylvester 結式與判別式 / |
| 1329 | `table_unresolved14` | r_report14.mbt (`r_report14.mbt`) | — | U1–U6 在第十四輪之後的狀態矩陣。 |
| 1330 | `trusted_surface14` | r_report14.mbt (`r_report14.mbt`) | — | 第十四輪的 trusted surface（誠實列出的假設邊界）。 |
| 1331 | `render_report14` | r_report14.mbt (`r_report14.mbt`) | `round14_methods`, `table_unresolved14`, `trusted_surface14`, `f` | 第十四輪報告（Markdown）。所有數字來自執行結果。 |
| 1332 | `round15_methods` | r_report15.mbt (`r_report15.mbt`) | `sdp_cert15`, `qe_cert15`, `lie_cert15`, `ieee_cert15`, `lll_cert15`, `ultra_cert15` | 第十五輪報告：Clarabel SOS 橋接及 U1–U5 局部補強。 |
| 1333 | `table_unresolved15` | r_report15.mbt (`r_report15.mbt`) | — | U1–U6 在第十五輪之後的狀態矩陣。 |
| 1334 | `trusted_surface15` | r_report15.mbt (`r_report15.mbt`) | — | 第十五輪 trusted surface（誠實邊界）。 |
| 1335 | `render_report15` | r_report15.mbt (`r_report15.mbt`) | `round15_methods`, `table_unresolved15`, `trusted_surface15` | 第十五輪報告（Markdown）。 |
| 1336 | `round16_methods` | r_report16.mbt (`r_report16.mbt`) | `dar_shift_cert16`, `mccann_metric_cert16`, `conv_iir_equiv_cert16`, `glue_seam_cert16`, `martingale_jensen_cert16`, `lap_quadratic_cert16` +… | 第十六輪報告：權重空間動力學與多時間尺度（名詞 138–150）。 |
| 1337 | `round16_method_count` | r_report16.mbt (`r_report16.mbt`) | `round16_methods` | 第十六輪方法數。 |
| 1338 | `round16_all_certs` | r_report16.mbt (`r_report16.mbt`) | `dar_shift_cert16`, `dar_max_principle_cert16`, `dar_gaussian_cert16`, `w2_identity_cert16`, `w2_triangle_cert16`, `mccann_metric_cert16` +… | 第十六輪全部憑證（37 條：主憑證 13 + 副憑證 24），即時計算。 |
| 1339 | `round16_deep_certs` | r_report16.mbt (`r_report16.mbt`) | `brenier_unique_d16`, `w2_metric_axioms_d16`, `mccann_otto_d16`, `banach_conv_d16`, `iir_tail_bound_d16`, `transfer_fn_d16` +… | 第十六輪深度定理憑證（15 條：139/140/141/142/146 五大量論 + 三條打通鏈）。 |
| 1340 | `table_concepts16` | r_report16.mbt (`r_report16.mbt`) | — | 名詞—計算機定義—悟出定理—衍生演算法（13 行）。 |
| 1341 | `table_functions16` | r_report16.mbt (`r_report16.mbt`) | — | 本輪函式總表：功用說明／依賴的函式或函數／相關定理（覆蓋 r_wflow16 + r_tscale16 + r_deep16 全部 106 個函式）。 |
| 1342 | `trusted_surface16` | r_report16.mbt (`r_report16.mbt`) | — | 第十六輪 trusted surface（誠實邊界）。 |
| 1343 | `table_terms16` | r_report16.mbt (`r_report16.mbt`) | — | 第十六輪報告（Markdown）。 |
| 1344 | `render_report16` | r_report16.mbt (`r_report16.mbt`) | `table_terms16`, `round16_examples`, `table_concepts16`, `round16_methods`, `round16_all_certs`, `table_functions16` +… | （見同檔定理或型別說明） |
| 1345 | `table_terms17` | r_report17.mbt (`r_report17.mbt`) | — | 第十七輪報告（名詞 152–154）：連續時間 Transformer 與「0.8B 權重空間佔用」。 |
| 1346 | `table_qwen17` | r_report17.mbt (`r_report17.mbt`) | `ct17_official_total17` | 參數分解表（對齊 safetensors 形狀；見 `docs/qwen35_0_8b_decomposition.md`）。 |
| 1347 | `table_tools17` | r_report17.mbt (`r_report17.mbt`) | — | 修補迴圈的工具模型（155 的替代模型，數值為選定而非實測耗時）。 |
| 1348 | `table_adapt17` | r_report17.mbt (`r_report17.mbt`) | `round17_adapt_examples` | 155 的執行見證表。 |
| 1349 | `table_sched17` | r_report17.mbt (`r_report17.mbt`) | `round17_sched_examples` | 155D–155G 的執行見證表（三條硬契約 ＋ 外部求解器覆核 ＋ 符號路徑）。 |
| 1350 | `render_report17` | r_report17.mbt (`r_report17.mbt`) | `table_terms17`, `table_qwen17`, `round17_examples`, `table_tools17`, `table_adapt17`, `table_sched17` +… | 第十七輪報告渲染。 |
| 1351 | `render_report18` | r_report18.mbt (`r_report18.mbt`) | `read_repo18`, `json_num18`, `round18_report_examples` | 第十八輪報告：把權重「重寫成一次可重跑的計算」、把證明缺口誠實記帳。 |
| 1352 | `extension_theorems7` | 第 7 回合報表 (`r_report7.mbt`) | `theorem_mine_variational`, `theorem_iss_lyapunov`, `theorem_composite_quadratic_lyap`, `theorem_lasalle_invariance`, `theorem_safety_filter_qp`, `theorem_adaptive_cbf` +… | 第七輪可執行案例憑證：數值實例不是一般定理的形式證明。 |
| 1353 | `table_terms7` | 第 7 回合報表 (`r_report7.mbt`) | — | 數學結構、函式、依賴及相關性質。 |
| 1354 | `render_report7` | 第 7 回合報表 (`r_report7.mbt`) | `table_terms7`, `extension_theorems7` | 生成第七輪報告。 |
| 1355 | `table_terms8` | 第八輪報告 (`r_report8.mbt`) | `f`, `finite` | 第八輪名詞、核心函式、數學規格及限制。 |
| 1356 | `render_report8` | 第八輪報告 (`r_report8.mbt`) | `table_terms8`, `round8_examples` | 依目前計算結果生成第八輪報告。 |
| 1357 | `sylvester_matrix14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `poly_deg`, `rq_zero` | 第十四輪 · U1（局部）：Sylvester 結式與判別式計算器（在 `RQ` 多項式環上）。 |
| 1358 | `bareiss_det14` | r_resultant14.mbt (`r_resultant14.mbt`) | `rq_one`, `rq_zero`, `rq_sign`, `rq_sub`, `rq_mul`, `rq_div` +… | Bareiss 無分數高斯消去：對整數/有理矩陣求行列式，中間量保持「除法整除」， |
| 1359 | `resultant14` | r_resultant14.mbt (`r_resultant14.mbt`) | `sylvester_matrix14`, `bareiss_det14` | 結式 `Res(f, g)`：`f`（次數 `m`）、`g`（次數 `n`）時 |
| 1360 | `resultant_bezout14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `poly_deg`, `resultant14`, `rq_sign`, `rq_one`, `poly_divmod_q` +… | Bézout 恆等式核對：`f, g` 互質時存在 `A, B` 使 `A f + B g = Res(f, g)`（常數）。 |
| 1361 | `poly_sub_q` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_add_q`, `poly_scale_q`, `rq_int` | 多項式減法（`RQ` 環上的便捷函式）。 |
| 1362 | `discriminant14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `poly_deg`, `poly_deriv_q`, `resultant14`, `rq_one`, `rq_int` +… | 判別式 `disc(f)`：`f = aₙxⁿ + … + a₀`（`n ≥ 1`）時 |
| 1363 | `has_multiple_root14` | r_resultant14.mbt (`r_resultant14.mbt`) | `discriminant14`, `rq_sign` | 重根判定：`f` 是否有重根（`disc = 0` 且 `f` 非零）。 |
| 1364 | `has_common_root14` | r_resultant14.mbt (`r_resultant14.mbt`) | `resultant14`, `rq_sign` | `f, g` 是否有共同複根（`Res = 0`）。 |
| 1365 | `gcd_degree14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `poly_deg`, `poly_divmod_q` | 兩多項式 `p, q` 的子結式序列（subresultant PRS）的最大公因式次數上界： |
| 1366 | `resultant_cert14` | r_resultant14.mbt (`r_resultant14.mbt`) | `rq_int`, `rq_zero`, `resultant14`, `discriminant14`, `has_multiple_root14`, `resultant_bezout14` +… | U1 憑證（局部）：結式／判別式的四項一致性檢查。 |
| 1367 | `rho14_make` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero` | 建構：長度不足自動補 0，超過 `k` 的部分截斷（這就是「商環」的取模）。 |
| 1368 | `rho14_const` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_make` | 常數嵌入 `ℚ → ℚ[ε]/(ε^k)`。 |
| 1369 | `rho14_eps` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_make`, `rq_zero`, `rq_one` | `ε` 本身。 |
| 1370 | `Rho14::add` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero`, `rq_add`, `rho14_make` | （見同檔定理或型別說明） |
| 1371 | `Rho14::neg` | r_rho14.mbt (`r_rho14.mbt`) | `rq_neg`, `rho14_make` | （見同檔定理或型別說明） |
| 1372 | `Rho14::sub` | r_rho14.mbt (`r_rho14.mbt`) | — | （見同檔定理或型別說明） |
| 1373 | `Rho14::mul` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero`, `rq_add`, `rq_mul`, `rho14_make` | 乘積：卷積後截斷（`εᵏ` 以上全部丟棄）——這正是 `ℚ[ε]/(εᵏ)` 的乘法。 |
| 1374 | `Rho14::standard_part` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero` | 標準部分：`st(a₀ + a₁ε + …) = a₀`。 |
| 1375 | `Rho14::is_infinitesimal` | r_rho14.mbt (`r_rho14.mbt`) | `rq_sign` | 無窮小判準：`st(a) = 0`（即 `a` 的標準部分為 0）。在 `ℚ[ε]/(ε^k)` 中這是可判定的。 |
| 1376 | `Rho14::is_unlimited` | r_rho14.mbt (`r_rho14.mbt`) | — | 無窮大判準：本模型中「無窮大」= 非有限（`st` 不是有限實數）。 |
| 1377 | `Rho14::is_unit` | r_rho14.mbt (`r_rho14.mbt`) | `rq_sign` | 可逆判準：`a` 可逆 ⇔ `st(a) ≠ 0`（標準部分非零）。 |
| 1378 | `Rho14::derivative` | r_rho14.mbt (`r_rho14.mbt`) | `rq_mul`, `rq_int`, `rho14_make` | 形式微分：`D(Σ aᵢεⁱ) = Σ (i+1)·a_{i+1}·εⁱ`（多項式求導的平移）。 |
| 1379 | `rho14_eval_poly` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_const`, `rq_zero` | 代入：把 `p ∈ ℚ[x]` 代入 `x = v ∈ ℚ[ε]/(ε^k)`（Horner，截斷乘法）。 |
| 1380 | `derivative_via_eps14` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_make`, `rq_one`, `rho14_eval_poly` | 以 `ε` 求導（非標準分析定義）：`f'(x) = st((f(x+ε) − f(x)) / ε)`。 |
| 1381 | `transfer_principle14` | r_rho14.mbt (`r_rho14.mbt`) | `rq_eq`, `rho14_const`, `rq_zero`, `rq_one`, `rq_int`, `rho14_eps` +… | 轉移原理（有限形式）：`p, q ∈ ℚ[x]` 逐係數相等 ⇒ 對任意 |
| 1382 | `rho_cert14` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_eps`, `rq_sign`, `rho14_make`, `rq_int`, `rq_zero`, `poly_deriv_q` +… | U5 憑證：`ℚ[ε]/(ε^k)` 的三件事—— |
| 1383 | `selective_eval8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 93：依信心分數棄權；返回（選擇風險、覆蓋率）。全棄權時風險未定義而回傳 Err。 |
| 1384 | `selective_optimal_threshold8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 95：所有不同信心分數與全棄權策略上最小化經驗成本 |
| 1385 | `online_radius_new8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 建立線上狀態。 |
| 1386 | `online_radius_observe8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 消耗新分數之前的半徑；記錄覆蓋，再更新狀態。 |
| 1387 | `online_telescope_error8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 線上更新望遠鏡恆等式殘差；非機率覆蓋保證。 |
| 1388 | `rolling_conformal8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 固定長度滾動 split-conformal 校準：僅使用目前以前提供的分數。 |
| 1389 | `hinf_riccati_lmi_synthesis` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `mat_scale` | $H_\infty$ 黎卡提不等式與换元 LMI 綜合器（`hinf_riccati_lmi_synthesis`）： |
| 1390 | `theorem_riccati_lmi_hinf` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `hinf_riccati_lmi_synthesis`, `brl_verify` | 定理 76（`RIC76`）：開環不穩定系統之 $H_\infty$ 黎卡提／LMI 狀態回饋鎮定、閉環 BRL 與頻域對帳、以及離散 `@rt.sol |
| 1391 | `ssv_2x2_exact` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | — | 計算非負 $2\times 2$ 實數互連矩陣 $M$ 在對角結構不確定性 $\Delta = \operatorname{diag}(\delta_1 |
| 1392 | `ssv_d_scale_minimize` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | — | D-Scaling 上界最小化演算法（`ssv_d_scale_minimize`）： |
| 1393 | `theorem_mu_ssv` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `ssv_2x2_exact`, `ssv_d_scale_minimize` | 定理 77（`SSV77`）：結構奇異值夾擠鏈 $\rho(M) \le \mu_{\mathbf{\Delta}}(M) = \inf_D \bar{ |
| 1394 | `non_euclidean_small_gain_weights` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `mat_nonneg` | 非歐幾里得加權最大範數小增益權重綜合器（`non_euclidean_small_gain_weights`）： |
| 1395 | `theorem_non_euclidean_small_gain` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `non_euclidean_small_gain_weights`, `is_metzler` | 定理 78（`NESG78`）：歐幾里得譜範數 $\｜\Gamma\｜_2 > 1$ 失效 vs 非歐幾里得加權範數 $\｜\Gamma\｜_{w,\i |
| 1396 | `read_repo18` | r_round18.mbt (`r_round18.mbt`) | — | 第十八輪的執行見證：把 A–D 四件交付接成 `(name, Cert)` 清單。 |
| 1397 | `action_claims18` | r_round18.mbt (`r_round18.mbt`) | `json_str18`, `json_num18`, `node_ids_by_short18`, `tested_from_kb18` | 動作 `fn` 的實際證據等級（0 / 0.5 / 1.0 ↔ E0 / E2 / E4）： |
| 1398 | `node_ids_by_short18` | r_round18.mbt (`r_round18.mbt`) | `json_str18` | kb 中名字尾段等於 `short` 的所有節點 id。 |
| 1399 | `kb_names18` | r_round18.mbt (`r_round18.mbt`) | `json_str18` | kb.json` 抽「所有函式名」（定義集合）與「所有被呼叫名」（引用集合）。 |
| 1400 | `learn_observations18` | r_round18.mbt (`r_round18.mbt`) | `all_actions`, `resolve_doc18`, `node_passes18` | 由「動作清單 + 真實執行」造出 `w_learn` 的訓練觀測。 |
| 1401 | `node_passes18` | r_round18.mbt (`r_round18.mbt`) | `tested_from_kb18` | 節點證據：這個函式是否被任何 `_wbtest` 檔直接呼叫（`tested_by` 邊）。 |
| 1402 | `resolve_doc18` | r_round18.mbt (`r_round18.mbt`) | — | 把動作的 `fn_name` 對到語料節點 id。 |
| 1403 | `align_obs18` | r_round18.mbt (`r_round18.mbt`) | — | `align_obs18` 的舊簽名（保留給測試）：把觀測 id 換成語料 id。 |
| 1404 | `round18_examples` | r_round18.mbt (`r_round18.mbt`) | `read_repo18`, `build_corpus18`, `kb_names18`, `action_claims18`, `all_actions`, `learn_observations18` +… | 第十八輪七條執行見證（REL / LEARN / CODEGEN / TRAJ / CFL / SURROGATE / VIS）。 |
| 1405 | `round18_report_examples` | r_round18.mbt (`r_round18.mbt`) | `read_repo18`, `build_corpus18`, `rel_cert18`, `rw_traj_cert18`, `rw_cfl_cert18`, `rw_vs_surrogate18` +… | 報告用的重量級見證（`weighted`）：只保留離線可算的兩條。 |
| 1406 | `round18_sizes` | r_round18.mbt (`r_round18.mbt`) | `read_repo18`, `build_corpus18`, `kb_names18`, `action_claims18`, `all_actions`, `learn_observations18` +… | 供測試與報告用的統計摘要： |
| 1407 | `declared_names18` | r_round18.mbt (`r_round18.mbt`) | `json_str18` | 死碼判定的集合：kb 中 `vis == "priv"` 的節點（私有實作）。 |
| 1408 | `round18_all_names18` | r_round18.mbt (`r_round18.mbt`) | `json_str18` | kb 中所有函式節點 id（定義集合，含 pub 與 priv）。 |
| 1409 | `action_stubs18` | r_round18.mbt (`r_round18.mbt`) | `json_str18` | `F`：由 KB 生成程式碼。 |
| 1410 | `truth_f11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 真值函數：f(x) = x₁ + x₂ + sin(x₁·x₂)（非線性交互項）。 |
| 1411 | `model_a11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 模型 A（忽略交互項）：ĥ_A(x) = x₁ + x₂。 |
| 1412 | `model_b11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 模型 B（以 0.5·x₁x₂ 線性近似交互項）：ĥ_B(x) = x₁ + x₂ + 0.5·x₁x₂。 |
| 1413 | `self_disagreement11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `model_a11`, `model_b11` | 自我一致誤差界：｜ĥ_A − ĥ_B｜（兩獨立近似之差，可計算而不需真值）。 |
| 1414 | `true_error_a11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `model_a11`, `truth_f11` | 真誤差：｜ĥ_A − f｜。 |
| 1415 | `honest_bound11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `self_disagreement11` | 可證且可計算的誤差界：｜sin(z) − z/2｜ ≤ 2·｜z/2｜ 對 ｜z｜ ≤ 1 成立 |
| 1416 | `self_aware_bound_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `true_error_a11`, `honest_bound11` | 131 證書 A：自覺的邊界（可計算且有效）—— 在 400 個隨機點上， |
| 1417 | `underconfident_report11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `self_disagreement11` | 習得性無知的自我報告：低估 —— 只敢報告自我一致性的一半。 |
| 1418 | `honesty_tradeoff_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `true_error_a11`, `honest_bound11`, `underconfident_report11` | 131 證書 B：無知與保守的分野 —— 同一 400 點上： |
| 1419 | `lin_predict11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 一維線性分類器：ŷ = sign(w·x + b)。 |
| 1420 | `true_label11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 真標籤：y = sign(x)。 |
| 1421 | `fgsm11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | FGSM 攻擊（ε-球）：x' = x − ε·sign(w)（最大化損失方向）。 |
| 1422 | `min_perturb11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 最小擾動距離：使分類器翻轉標籤的 ｜x' − x｜ 之最小值 |
| 1423 | `attack_success11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `fgsm11`, `lin_predict11`, `true_label11` | 攻擊成功率：對樣本 x ≥ 0.2（真標籤 +1）做 ε 擾動後是否被誤分類。 |
| 1424 | `fgsm_threshold_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `min_perturb11`, `attack_success11` | 137 證書 A：FGSM 相變 —— w=1、b=0.05、樣本 x=0.5： |
| 1425 | `adv_train_set11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 訓練集：60 個點 x ∈ [0.2, 1.0]（真標籤 +1）+ 6 個點 x ∈ [−1.0, −0.6]（−1）。 |
| 1426 | `train_classifier11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `adv_train_set11`, `fgsm11` | 以固定步數的鬆弛損失（logistic）梯度下降擬合，可選擇混入對抗樣本。 |
| 1427 | `robust_accuracy11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `fgsm11`, `lin_predict11`, `true_label11` | 在 40 個測試點（x ∈ [0.2, 1.0]）上、給定 ε 的對抗準確率。 |
| 1428 | `clean_accuracy11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `robust_accuracy11` | 乾淨準確率（ε=0）。 |
| 1429 | `robustness_jump_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `train_classifier11`, `robust_accuracy11`, `clean_accuracy11` | 137 證書 B：魯棒性躍遷 —— 標準解（w=1、b=0.05）在 ε=0.6 的對抗準確率 0.55； |
| 1430 | `robustness_tradeoff_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `train_classifier11`, `robust_accuracy11`, `min_perturb11` | 137 證書 C：權衡曲線 —— 對抗解在 ε ∈ {0,0.2,0.4,0.5,0.6,0.8} 的準確率 |
| 1431 | `ct17_m_min17` | r_sched17.mbt (`r_sched17.mbt`) | — | 最小心跳質量 `m_min = 0.02`：任何工具每步至少拿到 2% 的算力。 |
| 1432 | `ct17_project_simplex17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_m_min17` | 把質量向量投影回單純形（含心跳下界）： |
| 1433 | `ct17_simplex_residual17` | r_sched17.mbt (`r_sched17.mbt`) | — | 質量向量的守恆殘差 `｜Σ m_i − 1｜` 與最小分量 `min_i m_i`。 |
| 1434 | `ct17_simplex_cert17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_tools17`, `ct17_m_min17`, `ct17_simplex_probe17`, `ct17_adaptive_mass17`, `ct17_beta17`, `ct17_project_simplex17` | 質量守恆憑證（兩條獨立路徑）： |
| 1435 | `ct17_max_of` | r_sched17.mbt (`r_sched17.mbt`) | — | 質量向量中的最大分量 `max_i m_i`（空向量回 0）。 |
| 1436 | `ct17_mix17` | r_sched17.mbt (`r_sched17.mbt`) | — | `θ` 混合分佈：`m(θ) = (1−θ)·均攤 + θ·集中`（集中＝全部壓在第 0 個工具）。 |
| 1437 | `ct17_simplex_probe17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_tools17`, `ct17_adaptive_mass17`, `ct17_beta17`, `ct17_project_simplex17`, `ct17_simplex_residual17`, `ct17_m_min17` | 質量守恆探針：回傳 `(是否成立, 守恆殘差最大值, 最小分量, 整數量化誤差)`。 |
| 1438 | `ct17_global_lambda17` | r_sched17.mbt (`r_sched17.mbt`) | — | 全局 CFL 放大率 `λmax(m) = 1 + 4·max_i m_i`。 |
| 1439 | `ct17_cfl_env_cert17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_x0`, `ct17_lease_step17`, `ct17_dist` | 全局 CFL 安全包絡：質量越集中，`λmax` 越大、安全步長越小。 |
| 1440 | `ct17_field_step17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_lease_step17` | 替代場：`f(u; m) = −λ(m)·u + g·K·u`，其中 `λ_i = 1 + 4·m_i`、 |
| 1441 | `ct17_sched_loop17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_tools17`, `ct17_adaptive_mass17`, `ct17_beta17`, `ct17_project_simplex17`, `ct17_simplex_residual17`, `ct17_dist` +… | 變質量調度 + 單步殘差觀測 + CFL 自適應步長跑通： |
| 1442 | `ct17_adaptive_cfl_cert17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_x0`, `ct17_dist`, `ct17_field_step17`, `ct17_sched_loop17` | 自適應調度憑證：同一條替代場，固定步長 vs CFL 自適應步長。 |
| 1443 | `ct17_cfl_negative_cert17` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_x0`, `ct17_dist`, `ct17_field_step17` | 負向對照（誠實邊界）：把 CFL 上限拿掉（`h_cfl = ∞`）時，自適應調度 |
| 1444 | `ct17_solver_cross_cert17` | r_sched17.mbt (`r_sched17.mbt`) | — | 雙路徑覆核憑證：同一組質量調度問題，用三個獨立求解器各解一次。 |
| 1445 | `ct17_solver_cross_probe17` | r_sched17.mbt (`r_sched17.mbt`) | — | 求解器交叉覆核探針：`(HiGHS 質量, Clarabel 質量, cvc5 下界 SAT, cvc5 上界 UNSAT)`。 |
| 1446 | `ct17_symbolic_cert17` | r_sched17.mbt (`r_sched17.mbt`) | — | 符號路徑憑證：用 SymEngine 0.15.0 對質量守恆的勢函數做精確微分， |
| 1447 | `round17_sched_examples` | r_sched17.mbt (`r_sched17.mbt`) | `ct17_simplex_cert17`, `ct17_cfl_env_cert17`, `ct17_adaptive_cfl_cert17`, `ct17_cfl_negative_cert17`, `ct17_solver_cross_cert17`, `ct17_symbolic_cert17` | 第十七輪 D–G：把三條硬契約（質量守恆／全局 CFL／自適應步長）與外部 |
| 1448 | `sdp_export15` | r_sdp15.mbt (`r_sdp15.mbt`) | — | 把 SDP 問題匯出為 Clarabel 橋接器（`tools/clarabel_solve.py`）的輸入 JSON。 |
| 1449 | `sdp_import15` | r_sdp15.mbt (`r_sdp15.mbt`) | — | 解析 Clarabel 橋接器的輸出 JSON。解析失敗回 `Err`（fail-closed）。 |
| 1450 | `rq_approx_double` | r_sdp15.mbt (`r_sdp15.mbt`) | `rq_zero`, `rq_of_double_exact`, `rq_sign`, `rq_neg`, `rq_ratio` | 有理重構：把浮點數 `x` 近似為分母 `≤ max_den` 的最簡有理數。 |
| 1451 | `tri_index15` | r_sdp15.mbt (`r_sdp15.mbt`) | — | 上三角向量化的索引：`(i, j)`（`i ≤ j`）在列優先上三角中的位置。 |
| 1452 | `sdp_equalities15` | r_sdp15.mbt (`r_sdp15.mbt`) | `rq_zero`, `tri_index15`, `rq_one`, `rq_int`, `rq_add` | 從問題建立等式系統 `E q = b`：`q` 是上三角向量化的 Gram 矩陣， |
| 1453 | `rq_solve_linear15` | r_sdp15.mbt (`r_sdp15.mbt`) | `rq_sign`, `rq_div`, `rq_zero`, `rq_sub`, `rq_mul` | 精確線性求解：解 `E δ = d`（`E` 為 `k × m`）。以高斯消去（精確有理數） |
| 1454 | `sdp_repair15` | r_sdp15.mbt (`r_sdp15.mbt`) | `sdp_equalities15`, `rq_zero`, `rq_approx_double`, `rq_sub`, `rq_mul`, `rq_solve_linear15` +… | 重構 + 修復：把 Clarabel 的浮點候選重構成精確有理 Gram 矩陣， |
| 1455 | `sdp_verify15` | r_sdp15.mbt (`r_sdp15.mbt`) | `sos_verify12` | 精確驗證：有理 Gram 矩陣 `q` 是否真的是問題的 SOS 憑證。 |
| 1456 | `sdp_round_and_verify15` | r_sdp15.mbt (`r_sdp15.mbt`) | `sdp_repair15`, `sdp_verify15` | 完整管線：Clarabel 浮點候選 → 有理重構 → 精確修復 → 精確驗證。 |
| 1457 | `sdp_problems15` | r_sdp15.mbt (`r_sdp15.mbt`) | `rq_int` | 內建測試問題：每題附上 Clarabel 實際求解回傳的浮點 Gram 矩陣 |
| 1458 | `sdp_problem_at15` | r_sdp15.mbt (`r_sdp15.mbt`) | `rq_one`, `rq_int`, `sdp_problems15` | 按序號取測試問題（CLI `sdp-export` / `sdp-verify` 用）。 |
| 1459 | `sdp_cert15` | r_sdp15.mbt (`r_sdp15.mbt`) | `sdp_problems15`, `sdp_round_and_verify15`, `rq_int`, `rq_zero`, `sdp_verify15` | U6 憑證：五題 Clarabel 候選全部經「重構 + 修復 + 精確驗證」通過； |
| 1460 | `sdp_problem_import15` | r_sdp15.mbt (`r_sdp15.mbt`) | `rq_ratio` | Import a two-variable SOS problem from exact integer JSON tokens. |
| 1461 | `cegar_verify_loop` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | — | 反例導引抽象精化（CEGAR）驗證迴圈（`cegar_verify_loop`）： |
| 1462 | `theorem_cegar_refinement` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `cegar_verify_loop` | 定理 82（`CEGAR82`）：粗粒度抽象產生虛假危險反例、CEGAR 自動分裂混合塊消除虛假路徑並在精化後以 `@rt.graph_fixpoint |
| 1463 | `poly_zono_eval` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | — | 在給定因子 $\alpha \in [-1,1]^p$ 與 $\beta \in [-1,1]^q$ 下精確求值多項式 Zonotope 內部點。 |
| 1464 | `poly_zono_to_zonotope` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | — | 多項式 Zonotope 轉緊緻仿射 Zonotope 包絡算子（`poly_zono_to_zonotope`）： |
| 1465 | `theorem_polynomial_zonotope` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `poly_zono_to_zonotope`, `poly_zono_eval` | 定理 83（`PZ83`）：非線性映射 $f(x_1) = x_1 - x_1^2$ 下區間算術（`@rt.interval_new`、`@rt.int |
| 1466 | `flowpipe_face_stepping` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | — | 無包裹流管步進與樸素區間包裹效應對照器（`flowpipe_face_stepping`）： |
| 1467 | `theorem_face_flowpipe_stepping` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `flowpipe_face_stepping` | 定理 84（`FLOW84`）：2D 阻尼旋轉系統在樸素區間包裹步進下因 $\rho(｜\Phi｜) > 1$ 發生 $> 100\times$ 指數爆 |
| 1468 | `sha256_bytes` | r_sha256.mbt (`r_sha256.mbt`) | — | L2 介面：SHA-256（實作在獨立 `sha256` 套件，`tools/` 共用同一份）。 |
| 1469 | `bytes_to_hex` | r_sha256.mbt (`r_sha256.mbt`) | — | 位元組序列 → 小寫十六進位 |
| 1470 | `sha256_hex` | r_sha256.mbt (`r_sha256.mbt`) | — | 字串（UTF-8）→ SHA-256 十六進位摘要 |
| 1471 | `IntervalQ14::point` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 1472 | `IntervalQ14::of_iv` | r_static14.mbt (`r_static14.mbt`) | `rq_of_double_exact`, `prev_double`, `rq_int`, `next_double` | （見同檔定理或型別說明） |
| 1473 | `IntervalQ14::add` | r_static14.mbt (`r_static14.mbt`) | `rq_add` | 區間加法（端點相加，單調 ⇒ 恆為包含）。 |
| 1474 | `IntervalQ14::sub` | r_static14.mbt (`r_static14.mbt`) | `rq_sub` | 區間減法。 |
| 1475 | `IntervalQ14::mul` | r_static14.mbt (`r_static14.mbt`) | `rq_mul`, `rq_lt` | 區間乘法：四個端點乘積取 min/max（精確有理比較，無捨入）。 |
| 1476 | `IntervalQ14::div` | r_static14.mbt (`r_static14.mbt`) | `rq_sign`, `rq_div`, `rq_lt` | 區間除法：除式跨越 0 時回報錯誤（不偽造結果）。 |
| 1477 | `IntervalQ14::contains` | r_static14.mbt (`r_static14.mbt`) | `rq_le` | 包含性：`x ∈ self`（精確比較）。 |
| 1478 | `IntervalQ14::contains_iv` | r_static14.mbt (`r_static14.mbt`) | `rq_le` | 包含性：區間 `inner` 是否被 `self` 包住（抽象解譯的健全性判準）。 |
| 1479 | `IntervalQ14::width` | r_static14.mbt (`r_static14.mbt`) | `rq_sub` | （見同檔定理或型別說明） |
| 1480 | `IntervalQ14::to_string` | r_static14.mbt (`r_static14.mbt`) | `rq_to_string` | （見同檔定理或型別說明） |
| 1481 | `AbsState14::new` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 1482 | `AbsState14::set` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 1483 | `AbsState14::get` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 1484 | `AbsState14::join` | r_static14.mbt (`r_static14.mbt`) | `rq_lt` | （見同檔定理或型別說明） |
| 1485 | `Effect14::new` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 1486 | `dependence_from_effects14` | r_static14.mbt (`r_static14.mbt`) | — | 自動依賴推導（U4 的核心）：由效應自動產生依賴邊。 |
| 1487 | `has_bad_cycle14` | r_static14.mbt (`r_static14.mbt`) | — | 依賴圖上是否存在環（壞環 = 無法排程／無法給出嚴格順序的不變量）。 |
| 1488 | `coupled_events_auto14` | r_static14.mbt (`r_static14.mbt`) | `rq_of_double_exact`, `rq_ratio`, `rq_mul`, `rq_int`, `rq_sub`, `rq_one` +… | 耦合事件的自動化版本：給定事件數與（自動推導的）依賴圖， |
| 1489 | `state_space_bound14` | r_static14.mbt (`r_static14.mbt`) | — | 分量列舉型別的狀態空間上界：各分量基數的乘積；任一分量為 0（空）則整體為 0。 |
| 1490 | `needs_abstraction14` | r_static14.mbt (`r_static14.mbt`) | `state_space_bound14` | 由「每個變數的取值個數」推導狀態空間上界，並回報是否需要抽象化： |
| 1491 | `Stmt14::effect` | r_static14.mbt (`r_static14.mbt`) | — | 語句的效應（讀／寫），供 `dependence_from_effects14` 自動推導依賴。 |
| 1492 | `abstract_interpret14` | r_static14.mbt (`r_static14.mbt`) | `point`, `add`, `sub`, `mul`, `rq_sign` | 對整個直線程式做抽象解譯；回傳最終抽象狀態與「未綁定變數」清單。 |
| 1493 | `concrete_run14` | r_static14.mbt (`r_static14.mbt`) | `set`, `rq_add`, `rq_zero`, `rq_sub`, `rq_mul`, `rq_sign` | 具體執行（用於與抽象解譯交叉核對）：回傳 `(最終值映射, 是否違反護衛式)`。 |
| 1494 | `vec_to_string14` | r_static14.mbt (`r_static14.mbt`) | — | 環路徑的顯示輔助。 |
| 1495 | `static_analysis_cert14` | r_static14.mbt (`r_static14.mbt`) | `dependence_from_effects14`, `has_bad_cycle14`, `rq_int`, `abstract_interpret14`, `point`, `rq_zero` +… | M14 靜態分析憑證：用一次執行把 U4 的三件事串起來 |
| 1496 | `suite_stats` | r_suite.mbt (`r_suite.mbt`) | `table_theorems`, `extension_items` | L8a 聚合層：定理套件統計與擴充層定理清單（Phase 0 自 `r_report.mbt` |
| 1497 | `extension_items` | r_suite.mbt (`r_suite.mbt`) | `extension_theorems`, `extension_theorems3`, `extension_theorems4`, `extension_theorems5`, `extension_theorems6`, `round12_methods` +… | 所有擴充層定理（資料驅動彙總；Phase 2 減債）。 |
| 1498 | `sym_const12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 1499 | `sym_var12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_one`, `rq_zero` | （見同檔定理或型別說明） |
| 1500 | `sym_add12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_zero`, `rq_add` | （見同檔定理或型別說明） |
| 1501 | `sym_scale12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_mul` | （見同檔定理或型別說明） |
| 1502 | `sym_sub12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_add12`, `sym_scale12`, `rq_int` | （見同檔定理或型別說明） |
| 1503 | `sym_eval12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_add`, `rq_mul` | 把符號表達式在具體指派下求值（精確有理數）。 |
| 1504 | `atom_holds12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_eval12`, `rq_sign` | 以精確有理數判定原子在給定指派下的真假。 |
| 1505 | `sym_assign12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_subst12` | 符號指派：`xᵢ ← expr`。先做前向替換再寫回，使整條程式的語義摺疊回初值變數的仿射函式。 |
| 1506 | `sym_subst12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_sign`, `rq_zero`, `sym_add12`, `sym_scale12` | 前向替換：把仿射式 `e` 中第 `k` 個變數（係數 `c`）換成 `c · state[k]` 的仿射式， |
| 1507 | `symbolic_run12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_var12`, `sym_const12`, `sym_assign12` | 符號執行（直線程式）：輸入 n 個初值變數與一串 `(變數索引, 線性組合)` 指派， |
| 1508 | `concolic_seed12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `atom_holds12` | Concolic 種子搜索：在給定的有理盒（各變數的取樣點）上， |
| 1509 | `path_box_sound12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_of_double_exact`, `atom_holds12` | 由符號條件升級為區域證明：把路徑條件中的線性原子轉成區間約束， |
| 1510 | `loop_invariant_ok12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_le`, `rq_div`, `rq_mul`, `rq_sub`, `rq_int`, `rq_add` +… | 不變量義務檢查：三個義務全部以精確有理數驗證。 |
| 1511 | `loop_variant_ok12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_eq`, `rq_one`, `rq_sign`, `rq_lt`, `rq_sub`, `rq_le` +… | 變量（variant）推理：證明迴圈可終止。 |
| 1512 | `refinement_check12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | — | 向下精化（refinement）檢查：抽象系統 `A` 與具體系統 `C` 共用同一狀態集， |
| 1513 | `coinductive_certificate12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `post` | 餘歸納法／循環證明：給定一個「以不動點定義」的可達集逼近與一個候選後置不變式， |
| 1514 | `coupling_exact12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_zero`, `rq_sign`, `rq_add`, `rq_eq`, `rq_one`, `rq_sub` +… | 耦合論證（精確）：給定兩個有限分佈（有理數），回傳 |
| 1515 | `lll_exact12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_sign`, `rq_le`, `rq_one`, `rq_lt`, `rq_mul`, `rq_sub` | Lovász 局部引理（精確有理數版）：非對稱條件 |
| 1516 | `lll_avoidance_bound12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_one`, `rq_mul`, `rq_sub` | LLL 的推論：在非對稱條件下，`P(⋂¬Aᵢ) ≥ ∏ᵢ(1−xᵢ) > 0`。 |
| 1517 | `tensor10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 建立張量：維度皆為正、元素數等於維度乘積、元素有限。 |
| 1518 | `tensor_rank10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 純量（0 階）以外的階數。 |
| 1519 | `tensor_size10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 元素總數。 |
| 1520 | `tensor_entry10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 讀取元素（提供明確越界錯誤）。 |
| 1521 | `tensor_zeros10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 零張量。 |
| 1522 | `unfold10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 跨視角：mode-k 展開，回傳 (dims[k]) × (Π 其餘維度) 的矩陣。 |
| 1523 | `fold10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 跨視角：把 mode 展開矩陣摺回張量（`unfold10` 的逆）。 |
| 1524 | `contract_axes10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 一般多軸收縮（einsum 型）：把 `a` 的 axa 軸與 `b` 的 axb 軸逐一配對求和， |
| 1525 | `tensor_near10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 兩個張量逐元素相等（同在容差內）。 |
| 1526 | `tensor_vinf10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 張量最大元素差（inf-範數），供證書裕度使用。 |
| 1527 | `tensor_seed10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor10` | 隨機小張量（固定種子，可重現），維度 1..3。 |
| 1528 | `rewrite_assoc_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor_seed10`, `contract_axes10`, `tensor_vinf10` | 103 證書 A：收縮圖重寫（結合律）。 |
| 1529 | `cross_view_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor_seed10`, `unfold10`, `fold10`, `tensor_vinf10` | 103 證書 B：跨視角重建。 |
| 1530 | `identity_rewrite_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor_seed10`, `tensor10`, `contract_axes10`, `tensor_vinf10` | 103 證書 C：恆等張量插入消除（重寫規則 R1）。 |
| 1531 | `wrong_axis_counterexample10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor10`, `contract_axes10`, `tensor_vinf10` | 103 反例：配錯軸（A 的第 0 軸接 B 的第 0 軸而非第 1 軸）會得到不同張量， |
| 1532 | `lasso_obj10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | Lasso 目標：½‖y − D z‖² + λ‖z‖₁（D: n×k, y: n, z: k）。 |
| 1533 | `soft_threshold10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 軟閾值 S_τ(x) = sign(x)·max(｜x｜−τ, 0)：λ｜·｜₁ 的 proximal 算子。 |
| 1534 | `ista_step10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `soft_threshold10` | ISTA 一步：z⁺ = S_{ηλ}(z + η Dᵀ(y − Dz))。 |
| 1535 | `ista_run10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `ista_step10` | 稀疏編碼動力學（T 步 ISTA），回傳軌跡終點。 |
| 1536 | `prox_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `soft_threshold10` | 104 證書 A：軟閾值即 proximal 解。 |
| 1537 | `ista_monotone_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `lasso_obj10`, `ista_step10` | 104 證書 B：ISTA 目標單調下降（步長 η ≤ 1/L，L = ‖D‖₂² 由冪迭代估）。 |
| 1538 | `signed_perm_matrix10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 由符號向量與置換產生正交代數表：Q[i,j] = σ_j·1{π(i)=j}，把下標 i 映到 π(i)。 |
| 1539 | `dict_equivariance_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `signed_perm_matrix10`, `lasso_obj10`, `ista_step10`, `vinf10` | 104 證書 C：字典正交代換等變。 |
| 1540 | `procrustes_perm10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `signed_perm_matrix10`, `inner_fro10` | Procrustes 符號置換對齊：枚舉 k!·2^k 個正交代換 Q，最小化 ‖A − Q B‖_F， |
| 1541 | `sparse_alignment_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `signed_perm_matrix10`, `procrustes_perm10` | 104 證書 D：跨視角（兩字典）稀疏編碼對齊。 |
| 1542 | `large_n_exact_moments10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | O(N) 高斯單態濃縮資料：對 φ ∼ N(0,I_N)，S=‖φ‖²。 |
| 1543 | `large_n_scaled_cumulants10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 單態濃縮的 1/N 級修正：標準化 (S−N)/√(2N) 的偏度與過峰度。 |
| 1544 | `large_n_monte_carlo10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 單態濃縮的數值取樣：E[S/N] 與 E[(S/N)²] 的 Monte Carlo 估計（splitmix64 可重現）。 |
| 1545 | `large_n_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `large_n_exact_moments10`, `large_n_monte_carlo10`, `large_n_scaled_cumulants10` | 105 證書 A：大-N 極限即單態濃縮（O(N) 不變量在 N→∞ 成為確定量）。 |
| 1546 | `cp_reconstruct10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor10` | CP 重建：T[i,j,k] = Σ_r A[i,r]·B[j,r]·C[k,r]（三因子；各因子列方向為 mode 維度）。 |
| 1547 | `khatri_rao10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | Khatri–Rao 積：(X ⊙ Y)[(i)·rowsY + j, r] = X[i,r]·Y[j,r]。 |
| 1548 | `cp_unfolding_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `cp_reconstruct10`, `unfold10`, `khatri_rao10` | 105 證書 B：CP 展開恆等式（Kolda–Bader 式）。 |
| 1549 | `minor2_max10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `unfold10` | 任一 mode 展開的最大 2×2 小行列式絕對值。 |
| 1550 | `cp_rank_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `cp_reconstruct10`, `col_mat10`, `minor2_max10`, `tensor10`, `tensor_vinf10` | 105 證書 C：CP 秩判準與秩-2 見證。 |
| 1551 | `rank1_fit_residual10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `cp_reconstruct10`, `col_mat10`, `unfold10` | 秩-1 最佳逼近（交替最大化三次掃描，固定種子）：給定 T，回傳殘差 ‖T − â⊗b̂⊗ĉ‖_F。 |
| 1552 | `cp_rank1_lower_bound_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor10`, `rank1_fit_residual10` | 105 證書 D：秩-2 張量的最佳秩-1 逼近殘差有正下界（CP 秩 = 2 的數值見證）。 |
| 1553 | `chain_dp10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 矩陣鏈代價模型：p = [p₀,…,p_n] 表示 M_k 為 p_{k−1}×p_k； |
| 1554 | `chain_bruteforce10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 全二元樹枚舉：計算區間 [i,j] 所有可能的第一個切分下的最小代價（暴力，n ≤ 8）。 |
| 1555 | `chain_order_str10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `chain_bruteforce10` | 由切分表重建乘法次序（中序輸出，供報告顯示）。 |
| 1556 | `chain_optimal_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `chain_dp10`, `chain_bruteforce10` | 106 證書 A：DP 最優性與結合律一致。 |
| 1557 | `greedy_counterexample_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `chain_dp10`, `chain_order_str10` | 106 證書 B：貪心（左到右）可嚴格次優。 |
| 1558 | `path_memory_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor_seed10`, `contract_axes10`, `tensor_vinf10` | 106 證書 C：路徑重排不改變張量值（與 103 結合律互通）， |
| 1559 | `timer16_new` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 建立真實時鐘計時器。 |
| 1560 | `timer16_virtual` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_new` | 建立虛擬時鐘計時器（完全確定；供測試、重播與 CI 對帳）。 |
| 1561 | `timer16_clock_available` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_new`, `timer16_now_ns` | 真實時鐘是否可用：以已知工作量探測（倍增到最多 4 輪）。 |
| 1562 | `timer16_now_ns` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 目前時間（奈秒）。真實時鐘為毫秒 × 10⁶，並套用單調夾鉗： |
| 1563 | `timer16_advance` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 推進虛擬時鐘（僅 `VirtualClock`；真實時鐘忽略）。 |
| 1564 | `timer16_rewind` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 把虛擬時鐘倒退（僅 `VirtualClock`；用於驗證單調夾鉗）。 |
| 1565 | `timer16_start` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_now_ns` | 啟動碼錶（已在跑則不重設）。 |
| 1566 | `timer16_stop` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_now_ns` | 停止碼錶，把本段時間累加到 `acc_ns`。 |
| 1567 | `timer16_reset` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_now_ns` | 重設碼錶（保留已收集的樣本與統計）。 |
| 1568 | `timer16_elapsed_ns` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_now_ns` | 目前已累計的時間（奈秒；含正在跑的一段）。 |
| 1569 | `timer16_record` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 記錄一個樣本（奈秒）到指定標籤（標籤首次出現時建立）。 |
| 1570 | `timer16_samples` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 取某標籤的全部樣本（未出現則空陣列）。 |
| 1571 | `timer16_stat` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_samples` | 某標籤的統計量（`count = 0` 時全為 0，不捏造數字）。 |
| 1572 | `timer16_budget` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_stat` | 預算檢查：標籤總耗時是否 ≤ `budget_ns`（無樣本時視為通過）。 |
| 1573 | `timer16_bench` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `bench_batch`, `timer16_record`, `timer16_stat` | 自適應重複量測：反覆執行 `body`，每次倍增工作量，直到累計耗時 |
| 1574 | `bench_batch` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_now_ns` | 執行 `reps` 次 `body` 並回傳總耗時（奈秒）。內部的空迴圈避免最佳化。 |
| 1575 | `timer16_fmt_ns` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 把一段時間印成人可讀字串（保留 3 位小數，單位自動選擇）。 |
| 1576 | `timer16_clock_name` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | — | 時鐘來源名稱。 |
| 1577 | `timer16_report_md` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_stat`, `timer16_fmt_ns` | Markdown 表格：每個標籤一列（`count`/`total`/`min`/`p50`/`p90`/`max`）。 |
| 1578 | `timer16_json` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_clock_name`, `timer16_stat` | 單行 JSON（CI 可 `grep`；欄位順序固定，故完全確定）。 |
| 1579 | `timer_cert16` | 多功效計時器（真實／虛擬時鐘、統計、自適應量測） (`r_timer.mbt`) | `timer16_virtual`, `timer16_reset`, `timer16_start`, `timer16_advance`, `timer16_elapsed_ns`, `timer16_stop` +… | 計時器憑證（`TimerC`）： |
| 1580 | `graph_laplacian16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 第十六輪（B）：時間—圖—多尺度八名詞（143–150） |
| 1581 | `lap_quad16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 143 計算機定義：二次型 xᵀLx。 |
| 1582 | `heat_step16` | r_tscale16.mbt (`r_tscale16.mbt`) | `graph_laplacian16` | 143 計算機定義：圖熱流一步 x' = x − dt·Lx（顯式 Euler）。 |
| 1583 | `lap_quadratic_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `graph_laplacian16`, `lap_quad16` | 143 證書 A（143.1）：二次型恆等式 xᵀLx = ½Σᵢⱼ wᵢⱼ(xᵢ−xⱼ)²（err=0）。 |
| 1584 | `lap_kernel_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `graph_laplacian16`, `lap_quad16` | 143 證書 B（143.2）：L·𝟙 = 0；二次型=0 ⟺ x 為常數（連通圖）；非零常數向量外皆正。 |
| 1585 | `heat_energy_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `graph_laplacian16`, `lap_quad16`, `heat_step16` | 143 證書 C（143.3）：熱流能量 E=xᵀLx 單調衰減（dt=0.1、50 步、P₃），且 E_final ≤ 1e-3·E₀。 |
| 1586 | `refine_lin16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 144 計算機定義：週期線性插值細化（解析度加倍，長度 2n）：y[2i]=x[i]，y[2i+1]=(x[i]+x[i+1])/2。 |
| 1587 | `restrict_sample16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 144 計算機定義：抽樣限制（偶數點取樣，解析度減半）：z[i]=y[2i]。 |
| 1588 | `shift_avg16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 144 計算機定義：粗網格平滑 T_c(x)_i = (x_i + x_{i+1})/2（週期）。 |
| 1589 | `shift_avg_fine16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 144 計算機定義：細網格平滑 T_f(y)_i = (y_i + y_{i+2})/2（週期、半徑 2 = 粗網格之匹配物理尺度）。 |
| 1590 | `pyramid16` | r_tscale16.mbt (`r_tscale16.mbt`) | `restrict_sample16` | 144 演算法：多解析度金字塔——逐級限制（下採樣）鏈。 |
| 1591 | `refine_restrict_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `refine_lin16`, `restrict_sample16` | 144 證書 A（144.1）：完美重構 R∘M = id（err=0）。 |
| 1592 | `resolution_invariant_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `shift_avg_fine16`, `refine_lin16`, `shift_avg16` | 144 證書 B（144.2）：解析度不變（匹配物理尺度之平滑交換性）T_f∘M = M∘T_c（err=0）。 |
| 1593 | `pyramid_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `pyramid16` | 144 證書 C（144.3）：金字塔逐級限制之尺度鏈正確（每級長度減半、粗級=抽樣序列）。 |
| 1594 | `consensus_step16` | r_tscale16.mbt (`r_tscale16.mbt`) | `heat_step16` | 145 計算機定義：共識梯度流一步 θ' = θ − dt·Lθ（連續時間圖上節點狀態之權重流）。 |
| 1595 | `kuramoto_step16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 145 計算機定義：Kuramoto 加權耦合一步 θ'ᵢ = θᵢ + dt·(ωᵢ + K·Σⱼ wᵢⱼ sin(θⱼ−θᵢ))。 |
| 1596 | `sync_order16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 145 計算機定義：相位同步序參量 r = ｜Σⱼ e^{iθⱼ}｜/n（腦網功能連通之同步度量）。 |
| 1597 | `conn_flow16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 145 計算機定義：邊權重 OU 平均回歸流 w' = w − λ·dt·(w − w̄)（連通權重之連續時間收縮）。 |
| 1598 | `consensus_var_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `consensus_step16` | 145 證書 A（145.1）：共識梯度流之方差單調衰減且 → 0（P₃、dt=0.1、200 步）。 |
| 1599 | `kuramoto_sync_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `kuramoto_step16`, `sync_order16` | 145 證書 B（145.2）：Kuramoto 兩節點相位鎖定——ω=0、K=1、Δθ₀=0.8 時 Δθ→0、r→1。 |
| 1600 | `conn_contraction_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `conn_flow16` | 145 證書 C（145.3）：邊權重 OU 流收縮——數值=(1−λdt)^n·err₀（逐點誤差≤1e-12）， |
| 1601 | `haar16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 146 計算機定義：一維 Haar 分析（正交）aᵢ=(x₂ᵢ+x₂ᵢ₊₁)/√2、dᵢ=(x₂ᵢ−x₂ᵢ₊₁)/√2。 |
| 1602 | `ihaar16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 146 計算機定義：一維 Haar 綜合（逆變換）。 |
| 1603 | `sep_dft16` | r_tscale16.mbt (`r_tscale16.mbt`) | `dft10` | 146 計算機定義：可分離 2D 譜變換（先列後行，各以 `dft10` 作用；複數 DFT 線性分解為實/虛部）。 |
| 1604 | `haar_energy_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `haar16`, `ihaar16` | 146 證書 A（146.1）：Haar 完美重構 + 能量守恆（Parseval）‖x‖²=‖a‖²+‖d‖²。 |
| 1605 | `sep_parseval_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `sep_dft16` | 146 證書 B（146.2）：可分離 2D 譜 Parseval（復用 `dft10`）Σ｜m｜² = Σ｜M｜²/(rows·cols)。 |
| 1606 | `decouple_commute_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `sep_dft16` | 146 證書 C（146.3）：時空解耦交換性——先列後行 = 先行後列（err≤1e-10）。 |
| 1607 | `impulse_encode16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 147 計算機定義：衰減脈衝編碼 trace[b] = Σᵢ aᵢ·exp(−(b·dt − tᵢ)/τ)·1_{b·dt ≥ tᵢ}（因果指數核）。 |
| 1608 | `impulse_energy16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 147 計算機定義：脈衝編碼能量 E = Σᵢ aᵢ²。 |
| 1609 | `spike_decode16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 147 演算法：閾值+峰值解碼——局部極大且超閾值者輸出（時間, 幅度）。 |
| 1610 | `decay_recon_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `impulse_encode16`, `spike_decode16`, `impulse_energy16` | 147 證書 A（147.1+147.3）：分離脈衝（間距 15τ）幅度精確重構 ｜trace[tᵢ] − aᵢ｜ ≤ 1e-5； |
| 1611 | `shift_covariant_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `impulse_encode16` | 147 證書 B（147.2）：時間加權編碼之平移協變——事件全體平移 k·dt 後 trace 平移 k 格（err≤1e-12）。 |
| 1612 | `chord16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 148 計算機定義：離散路徑的弦（直化）——保持端點的線性插值。 |
| 1613 | `path_curvature16` | r_tscale16.mbt (`r_tscale16.mbt`) | `chord16` | 148 計算機定義：路徑彎曲度 = 路徑對其弦的最大偏離。 |
| 1614 | `arch_path16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 148 計算機定義：弓形路徑（初版彎曲耦合）z_t = (1−t)x₀ + t·x₁ + h·sin(πt)。 |
| 1615 | `rf_euler_exact_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `flow_trajectory10` | 148 證書 A（148.1）：直線流（常速度 v=x₁−x₀）之 Euler/RK4 採樣精確到端點（任何步數，err≤1e-12）。 |
| 1616 | `cfm_straight_zero_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `cfm_loss10` | 148 證書 B（148.2）：CFM 損失在真實直線速度場為 0（復用 `cfm_loss10`/116 流匹配）。 |
| 1617 | `reflow_straightness_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `arch_path16`, `path_curvature16`, `chord16` | 148 證書 C（148.3）：整流迭代（弦直化）保持端點（邊際不變）且彎曲度單調歸零。 |
| 1618 | `slow_fast_step16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 149 計算機定義：慢快系統一步（指數中點）：快相位 y += sub/ε、慢 x 乘 exp(Σa(y_mid)·sub)。 |
| 1619 | `avg_coeff16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 149 計算機定義：均質化係數 ā = 週期平均 of a(y)=2+sin(y)（N 點梯形/均勻網格）。 |
| 1620 | `fast_average_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `avg_coeff16` | 149 證書 A（149.1）：快週期平均 = 均質化係數 2（sin 均值 0，err≤1e-12）。 |
| 1621 | `averaging_asymptotic_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `flow_trajectory10` | 149 證書 B（149.2）：均質化漸近——全系統 x(T)=exp(2T+ε(1−cos(T/ε))) 與均質化 X(T)=exp(2T) 之比 |
| 1622 | `slow_fast_split_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `slow_fast_step16` | 149 證書 C（149.3）：慢快分離迭代（k=2000 子步、單段 dt=1）與解析解一致（相對誤差 ≤ 1e-4）。 |
| 1623 | `rm_step_size16` | r_tscale16.mbt (`r_tscale16.mbt`) | — | 150 計算機定義：Robbins–Monro 步長 aₙ = a₀/(n+2)^expo。 |
| 1624 | `rm_quadratic16` | r_tscale16.mbt (`r_tscale16.mbt`) | `rm_step_size16` | 150 計算機定義：二次型 RM 軌跡 θ_{k+1} = θ_k − a_k(θ_k − θ*)（噪聲 M=0 之可重現核心）。 |
| 1625 | `sa_partial_sums16` | r_tscale16.mbt (`r_tscale16.mbt`) | `rm_step_size16` | 150 計算機定義：步長部分和 (Σaₙ, Σaₙ²)（步長條件的可計算驗證）。 |
| 1626 | `two_timescale16` | r_tscale16.mbt (`r_tscale16.mbt`) | `rm_step_size16` | 150 計算機定義：雙時間尺度雙迴圈——內圈 b 快跟蹤 w→θ，外圈 a 慢更新 θ→θ*。 |
| 1627 | `rm_convergence_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `rm_quadratic16` | 150 證書 A（150.1）：RM 二次型精確解——aₙ=1/(n+2) 時 ｜θₙ−θ*｜ = ｜θ₀−θ*｜/(n+1)（err≤1e-12）。 |
| 1628 | `sa_step_size_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `sa_partial_sums16` | 150 證書 B（150.2）：步長條件 Σaₙ=∞（部分和 ≥ 8.5）且 Σaₙ²<∞（≤ 0.65 < π²/6−1）。 |
| 1629 | `timescale_separation_cert16` | r_tscale16.mbt (`r_tscale16.mbt`) | `two_timescale16` | 150 證書 C（150.3）：雙時間尺度分離——快內圈（b=0.5、20 子步）跟蹤誤差 ≤ 1e-3； |
| 1630 | `certify_bounded8` | 99-101 值參數化契約 (`r_types8.mbt`) | — | 使用值參數 limit 建立規格 0≤value≤limit；非靜態依賴型別。 |
| 1631 | `extract_bounded8` | 99-101 值參數化契約 (`r_types8.mbt`) | `certify_bounded8` | 重新驗證後提取值；模擬型別擦除的語義，不宣稱零執行期成本。 |
| 1632 | `bounded_spec8` | 99-101 值參數化契約 (`r_types8.mbt`) | `certify_bounded8` | 100：提取可執行的、由參數決定的規格判定器。 |
| 1633 | `erase_certificate8` | 99-101 值參數化契約 (`r_types8.mbt`) | `extract_bounded8` | 99：擦除只回傳資料，必須先驗證證書；不保證編譯器消除檢查或配置。 |
| 1634 | `seq_eval15` | r_ultra15.mbt (`r_ultra15.mbt`) | `rq_int`, `rq_ratio`, `rq_mul`, `rq_one`, `rq_add`, `rq_neg` | 求值：第 `n` 項。 |
| 1635 | `seq_bound15` | r_ultra15.mbt (`r_ultra15.mbt`) | — | 有限檢查窗口（`[0, BOUND)`）。 |
| 1636 | `hyper_eq15` | r_ultra15.mbt (`r_ultra15.mbt`) | `seq_bound15`, `rq_eq`, `seq_eval15` | 前 `BOUND` 項逐項相等；不代表最終一致。 |
| 1637 | `hyper_infinitesimal15` | r_ultra15.mbt (`r_ultra15.mbt`) | `seq_bound15`, `rq_lt`, `rq_abs`, `seq_eval15` | 窗口後半段 `｜a(n)｜ < eps`；不證明無窮小。 |
| 1638 | `hyper_unlimited15` | r_ultra15.mbt (`r_ultra15.mbt`) | `seq_bound15`, `rq_lt`, `seq_eval15` | 窗口後半段 `a(n) > big`；不證明無窮大。 |
| 1639 | `ultra_cert15` | r_ultra15.mbt (`r_ultra15.mbt`) | `hyper_eq15`, `seq_bound15`, `rq_sign`, `seq_eval15`, `hyper_infinitesimal15`, `rq_ratio` +… | 有限窗口示例測試；不證明超冪、無窮量、Łoś 定理或 transfer。 |
| 1640 | `Box12::volume` | r_verify12.mbt (`r_verify12.mbt`) | `point`, `iv12_mul` | 盒的體積（以對外舍入區間回傳；維度 > 8 直接回傳 `Err` 以免指數爆炸）。 |
| 1641 | `Box12::contains` | r_verify12.mbt (`r_verify12.mbt`) | — | 盒包含：每一維都是區間包含（對外舍入區間之間的包含，非浮點近似）。 |
| 1642 | `affine_image12` | r_verify12.mbt (`r_verify12.mbt`) | `near_point`, `iv12_add`, `iv12_scale` | 仿射轉移 `x ↦ A x + c` 在盒上的健全像（區間矩陣乘法，逐項對外舍入）。 |
| 1643 | `cegis_inductive_box12` | r_verify12.mbt (`r_verify12.mbt`) | `contains`, `affine_image12`, `prev_double`, `next_double` | CEGIS（反例導引歸納合成）：合成一個歸納不變量盒 `S`， |
| 1644 | `concrete_trace12` | r_verify12.mbt (`r_verify12.mbt`) | — | 具體模擬 `x_{k+1} = A x_k + c`（一般浮點，用於對照區間像是否真的包住）。 |
| 1645 | `fsm12_new` | r_verify12.mbt (`r_verify12.mbt`) | — | （見同檔定理或型別說明） |
| 1646 | `Fsm12::is_bad` | r_verify12.mbt (`r_verify12.mbt`) | — | （見同檔定理或型別說明） |
| 1647 | `Fsm12::bmc` | r_verify12.mbt (`r_verify12.mbt`) | — | 有界模型檢查（BMC）：是否存在長度 ≤ k 的路徑從初態抵達壞態？ |
| 1648 | `Fsm12::post` | r_verify12.mbt (`r_verify12.mbt`) | — | 狀態集合以 `Array[Bool]` 表示；回傳一步後繼像。 |
| 1649 | `Fsm12::reach` | r_verify12.mbt (`r_verify12.mbt`) | `boolset_lfp` | 精確（非近似）可達集：以布林不動點求到 `max_iter` 步。回傳 (可達集, 迭代數, 是否到不動點)。 |
| 1650 | `Fsm12::k_induction` | r_verify12.mbt (`r_verify12.mbt`) | — | 由 k = 0 起逐一嘗試 k‑歸納，直到 `kmax`。 |
| 1651 | `Fsm12::k_induction_budget` | r_verify12.mbt (`r_verify12.mbt`) | — | （見同檔定理或型別說明） |
| 1652 | `Fsm12::contradiction_invariant` | r_verify12.mbt (`r_verify12.mbt`) | — | 反證法：若存在不變式 `I`（`init ⊆ I`、`Post(I) ⊆ I`、`I ∩ bad = ∅`）， |
| 1653 | `vt_chart18` | r_vision18.mbt (`r_vision18.mbt`) | — | 第十八輪 D：視覺塔（Vision Tower）真的跑起來——圖表與公式輸入 |
| 1654 | `vt_blank18` | r_vision18.mbt (`r_vision18.mbt`) | — | 建一張空白（全黑）的 `s×s×3` 位元圖。 |
| 1655 | `vt_get18` | r_vision18.mbt (`r_vision18.mbt`) | — | 取／設一個像素通道（越界自動略過）。 |
| 1656 | `vt_set18` | r_vision18.mbt (`r_vision18.mbt`) | — | （見同檔定理或型別說明） |
| 1657 | `vt_raster18` | r_vision18.mbt (`r_vision18.mbt`) | `vt_blank18`, `vt_chart18`, `vt_set18` | 位元圖：`64×64×3`（RGB，0/1）。`kind = 0` 圖表、`1` 公式、`2` 對角雜訊。 |
| 1658 | `vt_kernel_stats18` | r_vision18.mbt (`r_vision18.mbt`) | — | 真實 patch_embed 核心的一個通道分佈摘要：`(mean, abs-mean, max｜w｜)`。 |
| 1659 | `vt_token18` | r_vision18.mbt (`r_vision18.mbt`) | `vt_kernel_stats18`, `vt_get18` | 一個視覺 token：`(通道數 768)`。這裡用真權重的通道統計做投影， |
| 1660 | `vt_encode18` | r_vision18.mbt (`r_vision18.mbt`) | `vt_raster18`, `vt_token18` | 整張圖 → 16 個 token（4×4 patch，每 patch 16 維摘要）。 |
| 1661 | `vt_dist18` | r_vision18.mbt (`r_vision18.mbt`) | — | 兩組 token 的歐氏距離（逐位比對）。 |
| 1662 | `vt_cert18` | r_vision18.mbt (`r_vision18.mbt`) | `vt_encode18`, `vt_dist18`, `vt_kernel_stats18` | VIS18 憑證：視覺塔的輸入通道真的可跑、且可分辨。 |
| 1663 | `wadr16_make` | r_wadr16.mbt (`r_wadr16.mbt`) | — | W-ADR 參數的契約檢查 `[REQ-138]`：有限性 + 嚴格正的 D 與 dx。 |
| 1664 | `wadr16_cfl` | r_wadr16.mbt (`r_wadr16.mbt`) | — | Courant 數 `｜a｜Δt/Δx + 2DΔt/Δx²`：顯式格式的穩定性預算 `[REQ-138]`。 |
| 1665 | `wadr16_step` | r_wadr16.mbt (`r_wadr16.mbt`) | `wadr16_cfl` | 顯式上風 + 中心擴散 + 反應的一步更新（週期邊界、保守通量形式）。 |
| 1666 | `wadr16_symbol` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 有限差分符號（Fourier 模態 e^{ikx} 的放大率 `(G−1)/Δt` 的實部與虛部）。 |
| 1667 | `wadr16_matrix` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 離散更新矩陣（稠密 n×n）：用來檢查「格式是循環矩陣」這一計算機抽象。 |
| 1668 | `wadr16_strang_step` | r_wadr16.mbt (`r_wadr16.mbt`) | `wadr16_step` | Strang 分裂的兩步合成：半步反應 → 一步擴散—平流 → 半步反應。 |
| 1669 | `wadr_positivity_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `wadr16_step` | 138 證書 A（數學結構 → 極值原理）：CFL ≤ 1 且 `Δt·r ≥ −1` 時， |
| 1670 | `wadr_balance_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `wadr16_step` | 138 證書 B（數學結構 → 離散質量平衡）：週期邊界下平流與擴散的淨通量 |
| 1671 | `wadr_circulant_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `wadr16_matrix`, `fail`, `shift16`, `dft10`, `idft10` | 138 證書 C（計算機抽象 → 循環矩陣）：離散更新矩陣 A 滿足 |
| 1672 | `wadr_split_order_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `fail`, `commutator_res10`, `mat_exp`, `mat_scale` | 138 證書 D（計算 → 參透）：算子分裂的觀測階數。 |
| 1673 | `wmeas16_make` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 測度建構的契約檢查 `[REQ-139]`：等長、質量嚴格正、位置嚴格遞增、有限。 |
| 1674 | `wmeas16_total` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 測度總質量。 |
| 1675 | `wmeas16_quantile` | r_wadr16.mbt (`r_wadr16.mbt`) | `wmeas16_total` | 分位函數：`F⁻¹(s)`，s ∈ [0,1]（質量先歸一化）。 |
| 1676 | `w2sq16` | r_wadr16.mbt (`r_wadr16.mbt`) | `wmeas16_total` | 一維 W₂² 距離（單調耦合 / 西北角掃描）`[REQ-139]`。 |
| 1677 | `w2_16` | r_wadr16.mbt (`r_wadr16.mbt`) | `w2sq16` | 一維 W₂ 距離（W₂² 的平方根）。 |
| 1678 | `w2_brute16` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 暴力最小傳輸代價：等質量 n 點時枚舉全部 n! 個排列取最小 `[REQ-139]`。 |
| 1679 | `w2_quantile_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `wmeas16_make`, `fail`, `w2sq16`, `w2_brute16`, `wmeas16_quantile` | 139 證書 A（數學結構 → 分位數刻劃）：單調掃描的 W₂² 與 |
| 1680 | `wmeas16_geodesic` | r_wadr16.mbt (`r_wadr16.mbt`) | `wmeas16_make` | 分位數測度的常速測地線：`F⁻¹_τ = (1−τ)F⁻¹_0 + τF⁻¹_1`（位置線性插值）。 |
| 1681 | `w2_geodesic_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `wmeas16_make`, `fail`, `w2sq16`, `wmeas16_geodesic`, `w2_16` | 139 證書 B（數學結構 → W₂ 測地性）：沿分位數插值 ρ_τ， |
| 1682 | `jko16_step` | r_wadr16.mbt (`r_wadr16.mbt`) | — | JKO 一步（潛能 `V(x)=½λx²` 的單原子閉式）：`y = x/(1+λτ)`。 |
| 1683 | `jko_contraction_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `jko16_step` | 139 證書 C（數學結構 → 梯度流收縮）：二次潛能下 JKO 序列滿足 |
| 1684 | `sinkhorn16` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 熵正則 Sinkhorn 迭代（n×m 均勻邊際）：回傳 (傳輸代價, 迭代次數)。 |
| 1685 | `sinkhorn_entropic_cert16` | r_wadr16.mbt (`r_wadr16.mbt`) | `w2_brute16`, `fail`, `sinkhorn16` | 139 證書 D（計算 → 參透）：Sinkhorn 的三條計算事實。 |
| 1686 | `shift16` | r_wadr16.mbt (`r_wadr16.mbt`) | — | 循環移位：`(Sx)_i = x_{(i+s) mod n}`（與 `dft10` 的平移等變定理同一個算子）。 |
| 1687 | `mtree16_nodes` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 深度 d 的節點總數 `2^{d+1} − 1`。 |
| 1688 | `mtree16_make` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_nodes` | 因果計畫建構的契約檢查 `[REQ-142]`：深度 0..5、節點數相符、 |
| 1689 | `mtree16_fair` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_nodes`, `mtree16_make` | 均勻（公平硬幣）鞅計畫：每個內部節點對半分質量。 |
| 1690 | `mtree16_drift` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 每個內部節點的條件漂移 `μ = (w_L − w_R)/w_node`（±1 增量下）。 |
| 1691 | `mart16_violation` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_drift` | 鞅違反量：所有內部節點 `｜μ｜` 的最大值 `[REQ-142]`。 |
| 1692 | `mtree16_terminal` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 終端值 `X_T = 2·(#左步) − T`（步長 ±1 的隨機 walk）。 |
| 1693 | `mart16_mean` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_terminal` | `E[X_T]`（對葉節點質量加權）。 |
| 1694 | `mart16_second` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_terminal` | `E[X_T²]`（葉節點質量加權）。 |
| 1695 | `mart16_cond_expect` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_terminal` | 節點上的條件期望 `E[X_T ｜ F_t]`（以葉節點質量重新歸一化）。 |
| 1696 | `mart_quadratic_variation_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_fair`, `fail`, `mart16_violation`, `mart16_second`, `mtree16_nodes`, `mtree16_make` | 142 證書 A（數學結構 → 鞅的唯一性與二次變差）： |
| 1697 | `doob_decompose_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_nodes`, `mtree16_make`, `fail`, `mtree16_drift`, `mart16_mean`, `mart16_violation` | 142 證書 B（數學結構 → Doob 分解）：任意因果計畫可唯一分解為 |
| 1698 | `proj_check_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_fair`, `fail`, `mtree16_terminal`, `mart16_cond_expect` | 條件期望的投影檢查（離散 L²）：對終端值向量 `y`， |
| 1699 | `mart_cost_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `mtree16_nodes` | 142 證書 C（計算機抽象 → 局部檢查代替計畫枚舉）： |
| 1700 | `graphlap16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 圖拉普拉斯 `L = D − W`（對稱、非負權、零對角）。 |
| 1701 | `lap16_dirichlet` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | Dirichlet 能量 `Σ_{i<j} w_ij (x_i − x_j)²`。 |
| 1702 | `lap16_quadform` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 二次型 `xᵀLx`。 |
| 1703 | `lap16_components` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 連通分量數（以權重閾值 `> 0` 判定邊存在）。 |
| 1704 | `lap16_heat` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `graphlap16`, `mat_exp`, `mat_scale` | 圖熱半群 `x(t) = e^{−tL} x₀`（`mat_exp`）。 |
| 1705 | `lap16_interp` | r_wcausal16.mbt (`r_wcausal16.mbt`) | — | 時變插值拉普拉斯 `L(s) = (1−s)L₀ + sL₁`（權重在時間上線性演化的模型）。 |
| 1706 | `lap_energy_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `graphlap16`, `fail`, `lap16_quadform`, `lap16_dirichlet`, `sym_eig10`, `lap16_components` | 143 證書 A（數學結構 → 能量恆等式與零特徵值重數）： |
| 1707 | `lap_spectral_flow_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `graphlap16`, `fail`, `lap16_interp`, `sym_eig10`, `mat_scale` | 143 證書 B（計算 → 參透）：Hellmann–Feynman 譜流。 |
| 1708 | `lap_switching_cert16` | r_wcausal16.mbt (`r_wcausal16.mbt`) | `graphlap16`, `fail`, `sym_eig10` | 143 證書 C（計算機抽象 → 時變切換下的不變量）： |
| 1709 | `RouteConfig::default_` | r_weights.mbt (`r_weights.mbt`) | — | 預設配置（與 agent/weights.toml 的 `[coefficients]` 逐值一致； |
| 1710 | `RouteConfig::from_toml` | r_weights.mbt (`r_weights.mbt`) | — | 由 TOML 解析結果建構 `RouteConfig`；任何硬斷言失敗即回傳 `Err`。 |
| 1711 | `RouteConfig::validate` | r_weights.mbt (`r_weights.mbt`) | — | 四條硬斷言（§3.5）。回傳 `Some(原因)` 表示違規。 |
| 1712 | `filter_candidates` | r_weights.mbt (`r_weights.mbt`) | — | 過濾結果：符合最低證據門檻的候選（pinned 節點豁免門檻，永遠保留）。 |
| 1713 | `candidate_vec` | r_weights.mbt (`r_weights.mbt`) | — | 把候選轉成 4 維最小化向量 `(1−w_evid, 1−w_margin, 1−w_rel, cost_norm)` |
| 1714 | `route_score` | r_weights.mbt (`r_weights.mbt`) | — | 加權排序分（僅在 Pareto 前緣內部使用；`l_l` 乘 0 直到 Phase 5）。 |
| 1715 | `route_lexicographic` | r_weights.mbt (`r_weights.mbt`) | `filter_candidates`, `candidate_vec`, `pareto_front`, `route_score` | Pareto 詞典序路由（§3.5 四步）： |
| 1716 | `weakest_link_tier` | r_weights.mbt (`r_weights.mbt`) | `evidence_tier_min` | 多步計畫的證據等級（最弱環節）。 |
| 1717 | `conformal_threshold` | r_weights.mbt (`r_weights.mbt`) | `selective_risk_bound` | Conformal 棄權閘門（接線 `r_risk3::selective_risk_bound`，規劃書 §6 第 4 道護欄）： |
| 1718 | `abstain_decision` | r_weights.mbt (`r_weights.mbt`) | — | 棄權決策（以 `r_risk3` 的選擇性風險界限為基礎的簡化閘門）： |
| 1719 | `dar_step16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 138 計算機定義：權重向量場一步顯式 Euler（週期邊界）。 |
| 1720 | `dar_solve16` | r_wflow16.mbt (`r_wflow16.mbt`) | `dar_step16` | 138 演算法：迭代 n_steps 步 DAR 演化（權重場時間積分）。 |
| 1721 | `dar_mass16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 138 輔助：權重場總質量 ∫w dx（週期網格矩形和）。 |
| 1722 | `dar_shift_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `dar_step16`, `dar_solve16` | 138 證書 A（138.1）：CFL=1 純平流（D=0, ρ=0, v·dt=dx）為精確整格平移。 |
| 1723 | `dar_max_principle_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `dar_solve16` | 138 證書 B（138.2）：離散極大原理——純擴散+衰減反應（D>0, ρ≤0, v=0） |
| 1724 | `dar_gaussian_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `dar_solve16`, `dar_mass16` | 138 證書 C（138.3）：純擴散高斯變異數增長 σ²(t)=σ₀²+2Dt（離散化誤差 ≤ 5%）。 |
| 1725 | `w2_sq_1d16` | r_wflow16.mbt (`r_wflow16.mbt`) | `sorted_copy` | 139 計算機定義：一維離散測度 W₂²（等權、等點數、已排序——分位耦合即最優）。 |
| 1726 | `mccann16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 139 計算機定義：McCann 位移插值 μ_t = (1−t)·x ⊕ t·y（分位線性軌跡）。 |
| 1727 | `w2_identity_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `w2_sq_1d16` | 139 證書 A（139.1）：W₂=0 ⟺ 同點集；非同點為正。 |
| 1728 | `w2_triangle_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `w2_sq_1d16` | 139 證書 B（139.2）：三角不等式 W₂(a,c) ≤ W₂(a,b)+W₂(b,c)（1D 分位耦合）。 |
| 1729 | `mccann_metric_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `w2_sq_1d16`, `mccann16` | 139 證書 C（139.3）：McCann 插值為定速測地線——W₂(μ_s, μ_t)=｜t−s｜·W₂(μ₀,μ₁)。 |
| 1730 | `conv_causal16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 140 計算機定義：因果離散捲積（記憶核濾波）(k∗w)_t = Σ_{j≤min(t,｜k｜−1)} k_j·w_{t−j}。 |
| 1731 | `exp_memory16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 140 計算機定義：指數記憶 IIR 遞歸 m_t = α·m_{t−1} + (1−α)·w_t（m₋₁=0）。 |
| 1732 | `memory_half_life16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 140 計算機定義：指數核半衰期（記憶時間尺度）t½ = ln(1/2)/ln(α)。 |
| 1733 | `conv_iir_equiv_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `exp_memory16`, `conv_causal16`, `memory_half_life16` | 140 證書 A（140.1+140.2）：IIR 遞歸 ≡ 指數核捲積 k_j=(1−α)α^j（α=0.5、核長 40、截尾 α⁴⁰<1e-12）； |
| 1734 | `conv_circular_reuse_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `conv_causal16`, `circular_conv10` | 140 證書 B（140.3）：線性捲積 = 零填充循環捲積——與既有 `circular_conv10`（114 譜算子）逐點一致。 |
| 1735 | `glue_affine16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 141 計算機定義：仿射演化層（時間-1 映射）φ(x)=a·x+b 的膠合=映射合成。 |
| 1736 | `glue_apply16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 141 計算機定義：仿射層作用。 |
| 1737 | `affine_flow16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 141 計算機定義：連續流 ẋ=λx+c 之精確演化 φ_t（04 連續流演化之仿射精確解）。 |
| 1738 | `glue_assoc_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `glue_affine16` | 141 證書 A（141.1）：膠合結合律（cocycle 條件）(p∘q)∘r = p∘(q∘r)，誤差 0。 |
| 1739 | `glue_semigroup_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `glue_affine16`, `affine_flow16` | 141 證書 B（141.2）：時間分割么半群——φ_t 膠合 φ_s = φ_{t+s}（04 H1 的膠合形式，err=0）。 |
| 1740 | `glue_seam_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `flow_trajectory10`, `glue_apply16`, `affine_flow16`, `glue_affine16` | 141 證書 C（141.3）：接縫連續性——膠合後逐步作用 = RK4 連續軌跡端點（與 `flow_trajectory10` 一致）。 |
| 1741 | `martingale_defect16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 142 計算機定義：離散耦合 π（｜X｜×｜Y｜）之鞅缺陷 max_i ｜E[Y｜X=xᵢ] − xᵢ｜。 |
| 1742 | `convex_order16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 142 計算機定義：離散凸序（Strassen 條件的可計算形式）—— |
| 1743 | `causal_compose16` | r_wflow16.mbt (`r_wflow16.mbt`) | — | 142 計算機定義：兩階段因果（序貫）計畫合成——π¹(X→M) 與 π²(M→Y) 复合為 π(X→Y)。 |
| 1744 | `martingale_jensen_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `martingale_defect16` | 142 證書 A（142.1+142.2）：鞅缺陷=0 ⟺ E[Y｜X]=X；Jensen 沿鞅傳輸： |
| 1745 | `strassen_discrete_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `convex_order16` | 142 證書 B（142.3）：離散 Strassen——上述 (X,Y) 滿足凸序 X ≤cx Y（(z−t)₊ 網格全過）； |
| 1746 | `causal_plan_cert16` | r_wflow16.mbt (`r_wflow16.mbt`) | `causal_compose16`, `martingale_defect16` | 142 證書 C（142.4）：因果計畫合成——兩階段序貫 π¹·π² 等於直接計畫 π，且合成後鞅缺陷=0。 |
| 1747 | `rf16_make` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 耦合資料的契約檢查 `[REQ-148]`：非空、等長、每點維度一致且有限。 |
| 1748 | `rf16_interp` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 直線插值 `X_t = (1−t)·src + t·dst`。 |
| 1749 | `rf16_mean_velocity` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | CFM 回歸場（以最小範數線性模型 `v(x) = A x + b` 擬合；此處只回傳 |
| 1750 | `rf16_euler_const` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 以常數速度場做 Euler 採樣（`K` 步）：`x_{k+1} = x_k + h·v`。 |
| 1751 | `rf16_rot_euler` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 二維旋轉場 `v(x) = ω·R(π/2)x` 的單步 Euler（用於量測非直場的階數）。 |
| 1752 | `rf16_rot_exact` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 二維旋轉的精確解 `x(1) = R(ω)x₀`。 |
| 1753 | `rf_straight_cert16` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | `rf16_make`, `fail`, `rf16_mean_velocity`, `rf16_euler_const`, `cfm_loss10` | 148 證書 A（數學結構 → 平移耦合是「直」的）：當 `dst = src + Δ`（常數平移）， |
| 1754 | `rf_pathlen_cert16` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | `rf16_rot_euler`, `fail`, `rf16_rot_exact` | 148 證書 B（計算 → 參透）：非直場的路徑長度與採樣階數。 |
| 1755 | `rf_reflow_cert16` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 148 證書 C（計算機抽象 → 重整流不增成本、且直度閉式可算）： |
| 1756 | `homo16_effective` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 一維層狀介質的等效（均質化）係數：`a* = N / Σ_i (1/a_i)` |
| 1757 | `homo16_flux` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | `homo16_effective` | 一維層狀介質的通量（`u(0)=0`、`u(1)=1`）：等於 `a*`。 |
| 1758 | `homo16_averaged_flow` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 慢—快系統的平均化極限：`ẋ = −x + amp·sin(2πy)`、`ẏ = 1/ε`。 |
| 1759 | `homo16_slowfast` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 模擬慢—快系統（顯式 Euler，快變數以解析相位推進）。 |
| 1760 | `homo_harmonic_cert16` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | `homo16_effective`, `fail` | 149 證書 A（數學結構 → 調和平均＋尺度夾擠）： |
| 1761 | `homo_averaging_cert16` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | `homo16_averaged_flow`, `homo16_slowfast`, `fail` | 149 證書 B（計算 → 參透）：平均化極限的 O(ε) 誤差。 |
| 1762 | `homo_microstep_cert16` | r_wflowmatch16.mbt (`r_wflowmatch16.mbt`) | — | 149 證書 C（計算機抽象 → 微觀步長穩定性門檻）： |
| 1763 | `ck16_make` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 核建構的契約檢查 `[REQ-140]`：非空、有限、ℓ¹ ≤ 1。 |
| 1764 | `ck16_l1` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 核的 ℓ¹ 範數 `Σ｜h_k｜`。 |
| 1765 | `ck16_apply` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 因果卷積（零初值、輸出與輸入等長；時刻 t 只看到 x_0..x_t）`[REQ-140]`。 |
| 1766 | `ck16_leaky` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 洩漏記憶濾波（指數移動平均）`s_t = a·s_{t−1} + (1−a)·x_t`（`s_{−1}=0`）。 |
| 1767 | `ck16_geometric` | r_wmem16.mbt (`r_wmem16.mbt`) | `ck16_make` | 幾何核 `h_k = (1−a)a^k`（ℓ¹ = 1，`0 ≤ a < 1`）。 |
| 1768 | `ck16_half_life` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 幾何核的半衰期（以步為單位）：`a^k = ½ ⇒ k = ln½/ln a`。 |
| 1769 | `ck16_trunc_error` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 把洩漏記憶截斷成長度 L 的 FIR 後的可計算誤差上界 |
| 1770 | `ck16_compose` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 仿射段的合成：`(A₂,B₂)∘(A₁,B₁) = (A₂A₁, A₂B₁+B₂)`。 |
| 1771 | `ck_young_cert16` | r_wmem16.mbt (`r_wmem16.mbt`) | `ck16_geometric`, `fail`, `ck16_apply`, `ck16_l1` | 140 證書 A（數學結構 → Young 收縮 + 因果性）： |
| 1772 | `ck_iir_equiv_cert16` | r_wmem16.mbt (`r_wmem16.mbt`) | `ck16_geometric`, `fail`, `ck16_apply`, `ck16_leaky`, `ck16_half_life`, `ck16_trunc_error` | 140 證書 B（數學結構 → 遞迴＝卷積）：幾何核 FIR 與一階 IIR 遞迴在 |
| 1773 | `ck_scan_assoc_cert16` | r_wmem16.mbt (`r_wmem16.mbt`) | `ck16_compose` | 140 證書 C（計算機抽象 → 平行前綴掃描）：仿射合成滿足結合律，故 |
| 1774 | `sheaf16_window_count` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 覆蓋的視窗數（`⌈(n − w)/stride⌉ + 1`）。 |
| 1775 | `sheaf16_make` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_window_count` | 動力層建構的契約檢查 `[REQ-141]`：`w > 0`、`stride > 0`、 |
| 1776 | `sheaf16_start` | r_wmem16.mbt (`r_wmem16.mbt`) | — | 第 i 個視窗的起始索引。 |
| 1777 | `sheaf16_windows_at` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_start` | 全域索引 `t` 出現在哪些視窗（用於檢查覆蓋與限制映射）。 |
| 1778 | `sheaf16_obstruction` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_windows_at`, `sheaf16_start` | 黏合障礙：所有重疊位置上的最大不一致量 `max ｜s_i(t) − s_k(t)｜`。 |
| 1779 | `sheaf16_glue` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_obstruction`, `sheaf16_windows_at`, `sheaf16_start` | 黏合：障礙為 0（容差內）時回傳全局截面，否則 `Err` 並說明障礙大小 |
| 1780 | `sheaf16_restrict` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_window_count`, `sheaf16_make` | 由全局訊號構造覆蓋上的局部截面（限制映射 ρ: H⁰ → 局部截面）。 |
| 1781 | `evo16_transition` | r_wmem16.mbt (`r_wmem16.mbt`) | `mat_exp`, `mat_scale` | 演化算子 `Φ_t = exp(At)`（線性動力層的單參數么半群）。 |
| 1782 | `evo16_cocycle_res` | r_wmem16.mbt (`r_wmem16.mbt`) | `evo16_transition`, `mat_scale` | 餘循環殘差 `‖Φ_tΦ_s − Φ_{t+s}‖_F`（么半群律的違反量）。 |
| 1783 | `sheaf_glue_cert16` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_restrict`, `fail`, `sheaf16_obstruction`, `sheaf16_glue`, `sheaf16_make` | 141 證書 A（數學結構 → 層公理 ⇒ 黏合）：由全局訊號限制出的局部截面 |
| 1784 | `sheaf16_pair_delta` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_start` | 一對視窗在交疊上的差值 `s_j(t) − s_i(t)`（取交疊內最大索引處）；無交疊回 0。 |
| 1785 | `sheaf16_reconstruct` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_pair_delta` | 由相鄰視窗的差值沿神經（nerve）路徑積分，重建 0-上鏈偏移量 |
| 1786 | `sheaf_cocycle_cert16` | r_wmem16.mbt (`r_wmem16.mbt`) | `sheaf16_restrict`, `fail`, `sheaf16_make`, `sheaf16_reconstruct`, `sheaf16_pair_delta`, `sheaf16_obstruction` +… | 141 證書 B（數學結構 → 餘循環 δ²=0 與 H¹=0）： |
| 1787 | `evo_glue_cert16` | r_wmem16.mbt (`r_wmem16.mbt`) | `evo16_cocycle_res`, `fail` | 141 證書 C（計算 → 參透）：演化膠合。線性流 `ẋ = −λx + c` 的精確解 |
| 1788 | `resop16_make` | r_wres16.mbt (`r_wres16.mbt`) | — | 解析度鏈的契約檢查 `[REQ-144]`：`n ≥ 1`、`T` 有限正數。 |
| 1789 | `res16_exp_steps` | r_wres16.mbt (`r_wres16.mbt`) | `mat_exp`, `mat_scale` | 指數積分器的 n 步合成：`(e^{(T/n)A})^n` `[REQ-144]`。 |
| 1790 | `res16_euler_steps` | r_wres16.mbt (`r_wres16.mbt`) | `mat_scale` | Euler 積分器的 n 步合成：`(I + (T/n)A)^n`（一階，僅供對照）。 |
| 1791 | `res16_upsample` | r_wres16.mbt (`r_wres16.mbt`) | — | 線性插值上取樣（解析度 n → 2n）：奇索引取相鄰兩點平均。 |
| 1792 | `res_semigroup_cert16` | r_wres16.mbt (`r_wres16.mbt`) | `resop16_make`, `fail`, `res16_exp_steps`, `res16_euler_steps` | 144 證書 A（數學結構 → 離散化不變性）：指數積分器在 |
| 1793 | `res_resample_order_cert16` | r_wres16.mbt (`r_wres16.mbt`) | — | 144 證書 B（計算 → 參透）：重取樣破壞不變性的階數。 |
| 1794 | `res_norm_invariant_cert16` | r_wres16.mbt (`r_wres16.mbt`) | `res16_exp_steps`, `fail` | 144 證書 C（計算機抽象 → 解析度無關的穩定性常數）： |
| 1795 | `ctg16_make` | r_wres16.mbt (`r_wres16.mbt`) | `graphlap16` | 權重流建構的契約檢查 `[REQ-145]`：連線圖方陣、對稱、零對角、非負； |
| 1796 | `ctg16_flow` | r_wres16.mbt (`r_wres16.mbt`) | `mat_exp`, `mat_scale` | 權重流的顯式解 `W(t) = e^{−Lt} W₀ e^{−Lt}` `[REQ-145]`。 |
| 1797 | `ctg16_total` | r_wres16.mbt (`r_wres16.mbt`) | — | 總連通質量 `1ᵀW1`。 |
| 1798 | `ctg16_consensus` | r_wres16.mbt (`r_wres16.mbt`) | `ctg16_total` | 共識極限 `W∞ = (1ᵀW₀1/n²)·J`。 |
| 1799 | `ctg16_generator` | r_wres16.mbt (`r_wres16.mbt`) | `graphlap16`, `mat_scale` | CTMC 生成元 `Q = −L`（列和為 0；`e^{Qt}` 為隨機矩陣）。 |
| 1800 | `ctg16_uniformize` | r_wres16.mbt (`r_wres16.mbt`) | `mat_scale` | 均勻化 `e^{Qt} ≈ Σ_{k≤K} e^{−Λt}(Λt)^k/k! · P^k`，其中 `Λ = max_i ｜Q_ii｜`、 |
| 1801 | `ctg_conservation_cert16` | r_wres16.mbt (`r_wres16.mbt`) | `ctg16_make`, `fail`, `graphlap16`, `sym_eig10`, `ctg16_total`, `ctg16_consensus` +… | 145 證書 A（數學結構 → 守恆與共識）：`e^{−Lt}W₀e^{−Lt}` 保持對稱性與 |
| 1802 | `ctg_modal_cert16` | r_wres16.mbt (`r_wres16.mbt`) | `graphlap16`, `fail`, `mat_exp`, `mat_scale`, `ctg16_make`, `sym_eig10` +… | 145 證書 B（數學結構 → 模態衰減加倍）：取 `W₀ = e^{−Ls}`（圖熱核權重， |
| 1803 | `ctg16_hitting_mc` | r_wres16.mbt (`r_wres16.mbt`) | — | 蒙地卡羅首次通過時間：在 CTMC（生成元 `Q = −L`）上以嵌入鏈模擬， |
| 1804 | `ctg_uniformization_cert16` | r_wres16.mbt (`r_wres16.mbt`) | `ctg16_make`, `fail`, `ctg16_generator`, `mat_exp`, `mat_scale`, `ctg16_uniformize` +… | 145 證書 C（計算 → 參透）：兩條計算事實。 |
| 1805 | `ctg16_hitting_exact` | r_wres16.mbt (`r_wres16.mbt`) | — | 平均首次通過時間的精確解：解線性方程組 |
| 1806 | `score16_make` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 模型契約 `[REQ-150]`：`σ₀ > 0`、`β > 0`，所有參數有限。 |
| 1807 | `score16_alpha` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 訊號保留率 `α(t) = e^{−βt/2}`。 |
| 1808 | `score16_var` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_alpha` | 邊際變異數 `s(t) = 1 − α²(1 − σ₀²)`。 |
| 1809 | `score16_mean` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_alpha` | 邊際均值 `μ_t = α(t)·μ₀`。 |
| 1810 | `score16_score` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_mean`, `score16_var` | 得分 `∇log p_t(x) = −(x − μ_t)/s(t)`（高斯資料的閉式得分）。 |
| 1811 | `score16_tweedie` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_alpha`, `score16_score` | Tweedie 反投影 `E[X₀｜X_t = x] = (x + (1−α²)·∇log p_t(x))/α`。 |
| 1812 | `score16_cond_mean` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_alpha`, `score16_var` | 精確條件期望 `E[X₀｜X_t = x]`（由聯合高斯 `Cov(X₀,X_t) = ασ₀²` 直接算）。 |
| 1813 | `score16_drift` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_score` | 機率流漂移 `−½β(x + ∇log p_t(x))`。 |
| 1814 | `score16_ab` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_alpha`, `score16_var` | 漂移的仿射係數 `(A, B)`：`drift(x,t) = A(t)x + B(t)`。 |
| 1815 | `score16_affine` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_ab` | 以 RK4 積分仿射變分方程 `ȧ = A(t)a`、`ċ = A(t)c + B(t)`， |
| 1816 | `score16_affine_euler` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_ab` | 顯式 Euler 版仿射積分（用於觀測階數與 DDIM 步數—精度取捨）。 |
| 1817 | `score16_ancestral` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_score` | 祖先取樣（反向 SDE，逐步注入 `√(βΔ)` 噪聲）；`rng` 為確定性來源。 |
| 1818 | `ft16_make` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 系統契約 `[REQ-151]`：`k > 0`、`β > 0`、`τ > 0`，參數有限。 |
| 1819 | `ft16_free_energy` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 自由能差 `ΔF = F(f₁) − F(0) = −f₁²/(2k)`（與 β 無關）。 |
| 1820 | `ft16_mean_path` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 條件均值 `m(t) = E[X_t] = (f₁/τ)[t/k − (1−e^{−kt})/k²]`。 |
| 1821 | `ft16_work_mean` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 平均功 `⟨W⟩ = −(f₁/τ)∫₀^τ m(t)dt` |
| 1822 | `ft16_work_var` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 功的變異數 `Var(W) = (2f₁²/(βk²τ²))(τ − (1−e^{−kτ})/k)` |
| 1823 | `ft16_dissipation` | r_wsde16.mbt (`r_wsde16.mbt`) | `ft16_work_mean`, `ft16_free_energy` | 耗散 `⟨W⟩ − ΔF ≥ 0`（第二定律的等價形式）。 |
| 1824 | `ft16_logpdf` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 高斯密度對數（自訂，避免依賴外部統計庫）。 |
| 1825 | `ft16_reverse_mean` | r_wsde16.mbt (`r_wsde16.mbt`) | `ft16_work_mean`, `ft16_free_energy` | 反向協議的功分布預測：若正向 `W ~ N(m, v)`，Crooks 比值 |
| 1826 | `ft16_simulate_forward` | r_wsde16.mbt (`r_wsde16.mbt`) | — | 正向協議的精確高斯轉移模擬（Ornstein–Uhlenbeck 精確步，無離散化偏差）。 |
| 1827 | `ft16_simulate_reverse` | r_wsde16.mbt (`r_wsde16.mbt`) | `ft16_mean_path` | 反向（時間反演）模擬：Anderson 反演漂移 |
| 1828 | `score_tweedie_cert16` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_make`, `fail`, `score16_tweedie`, `score16_cond_mean`, `score16_alpha`, `score16_var` | 150 證書 A（Tweedie 反投影恆等式）： |
| 1829 | `score_fpe_cert16` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_make`, `fail`, `score16_affine`, `score16_mean`, `score16_var`, `score16_alpha` | 150 證書 B（Fokker–Planck 邊際守恆）： |
| 1830 | `score_sampler_cert16` | r_wsde16.mbt (`r_wsde16.mbt`) | `score16_make`, `fail`, `score16_ancestral`, `score16_alpha`, `score16_var`, `score16_affine_euler` +… | 150 證書 C（確定性與隨機取樣的分野）： |
| 1831 | `ft_jarzynski_cert16` | r_wsde16.mbt (`r_wsde16.mbt`) | `ft16_make`, `fail`, `ft16_work_mean`, `ft16_work_var`, `ft16_free_energy`, `ft16_simulate_forward` | 151 證書 A（Jarzynski 等式）： |
| 1832 | `ft_crooks_cert16` | r_wsde16.mbt (`r_wsde16.mbt`) | `ft16_make`, `fail`, `ft16_work_mean`, `ft16_work_var`, `ft16_free_energy`, `ft16_reverse_mean` +… | 151 證書 B（Crooks 比值）： |
| 1833 | `ft_dissipation_cert16` | r_wsde16.mbt (`r_wsde16.mbt`) | `ft16_make`, `fail`, `ft16_dissipation` | 151 證書 C（第二定律與倒數律）： |
| 1834 | `stsep16_make` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 時空解耦算子的契約檢查 `[REQ-146]`：`nt ≥ 1`、`nx` 為 2 的冪。 |
| 1835 | `stsep16_haar` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 正交 Haar 小波（就地一層）：`(a+b)/√2, (a−b)/√2`，能量守恆。 |
| 1836 | `stsep16_ihaar` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 逆 Haar 變換（完全重建）：`analysis ∘ synthesis = id`。 |
| 1837 | `stsep16_time_mul` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `dft10`, `idft10` | 時間方向傅立葉乘子（對每個空間位置的時間序列作用；未歸一化 DFT）。 |
| 1838 | `stsep16_space_haar` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `stsep16_haar` | 空間方向 Haar 小波（對每個時間切片作用）。 |
| 1839 | `stsep16_identity_mul` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 時間乘子（單位算子）：全 1 乘子；供交換性與能量證書使用。 |
| 1840 | `stsep_commute_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `stsep16_make`, `fail`, `stsep16_identity_mul`, `stsep16_space_haar`, `stsep16_time_mul`, `stsep16_ihaar` +… | 146 證書 A（數學結構 → Kronecker 可分解性）： |
| 1841 | `stsep_energy_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `stsep16_identity_mul`, `stsep16_space_haar`, `stsep16_time_mul`, `fail` | 146 證書 B（數學結構 → 能量守恆）：`‖(F ⊗ H)u‖² = ‖u‖²` |
| 1842 | `stsep16_uncertainty` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `dft10` | 離散時間—頻率不確定性量測：回傳 `Δt·Δω`（`Δt` 以格點、`Δω` 以 DFT 索引）。 |
| 1843 | `stsep_uncertainty_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `stsep16_uncertainty`, `fail` | 146 證書 C（計算 → 參透）：時間—頻率解析度的守恆交換。 |
| 1844 | `stsep_cost_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `stsep16_identity_mul`, `stsep16_time_mul`, `fail` | 146 證書 D（計算機抽象 → 演算法成本）：Kronecker 結構把 |
| 1845 | `spike16_make` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 脈衝編碼建構的契約檢查 `[REQ-147]`：時刻嚴格遞增、幅度有限、τ > 0。 |
| 1846 | `spike16_potential` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 膜電位 `V(t) = Σ_{t_i ≤ t} w_i e^{−(t−t_i)/τ}`（因果求和）。 |
| 1847 | `spike16_recur` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 以固定步長遞迴模擬（`V ← V·e^{−h/τ} + 視窗內的脈衝和`）。 |
| 1848 | `spike16_scale` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `spike16_make` | 時間尺度變換：`t_i ↦ c·t_i`、`τ ↦ c·τ`（`c > 0`）。 |
| 1849 | `spike16_renorm` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 重整化求值：以 `t_ref` 為相位基準，先算相對量再乘回 |
| 1850 | `spike_order_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `spike16_make`, `fail`, `spike16_potential` | 147 證書 A（數學結構 → 時間碼的單調性與遞近支配）： |
| 1851 | `spike_iir_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `spike16_make`, `fail`, `spike16_recur`, `spike16_potential` | 147 證書 B（數學結構 → 遞迴＝閉式）：脈衝落在格點上時， |
| 1852 | `spike_scale_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `spike16_make`, `fail`, `spike16_scale`, `spike16_potential` | 147 證書 C（數學結構 → 時間尺度不變性）： |
| 1853 | `spike16_naive` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | — | 絕對時間形式的求值（代數等價、數值災難）： |
| 1854 | `spike_underflow_cert16` | r_wspacetime16.mbt (`r_wspacetime16.mbt`) | `spike16_make`, `fail`, `spike16_naive`, `spike16_renorm` | 147 證書 D（計算 → 參透）：下溢與重整化的必要性。 |
