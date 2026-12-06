# 函式與方法總表（自動掃描自 `mbt/*.mbt`）

共 **1276** 個公開函式／方法（由純 MoonBit 工具 `moon run tools` 自動生成）。

| # | 函式 / 方法 | 所屬模組 | 呼叫的本專案函式 | 用途摘要 |
|---:|---|---|---|---|
| 1 | `is_finite` | 核心 (`r_core.mbt`) | — | 是否為有限浮點（以 `x - x == 0` 判斷，避免依賴特定 core 版本 API） |
| 2 | `safe_log2` | 核心 (`r_core.mbt`) | — | 安全 log2：p <= 0 一律回 0（熵的 0 log 0 = 0 慣例），非有限值回 0 |
| 3 | `is_nan` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 4 | `clamp` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 5 | `near` | 核心 (`r_core.mbt`) | — | 近似相等（絕對 + 相對混合容差） |
| 6 | `fmt_fixed` | 核心 (`r_core.mbt`) | `scale`, `to_string`, `neg` | 固定小數位格式化（不依賴 printf；四捨五入，支援負數與 digits = 0） |
| 7 | `pad` | 核心 (`r_core.mbt`) | `width` | 寬度固定的字串補白（表格排版用） |
| 8 | `pad_left` | 核心 (`r_core.mbt`) | `width` | 左補白（數值欄位右對齊） |
| 9 | `Cert::ok` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 10 | `Cert::with_slack` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 11 | `Cert::fail` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 12 | `cert_and` | 核心 (`r_core.mbt`) | — | 憑證串接：全部成立才算成立；slack 取最小（最緊的瓶頸） |
| 13 | `Cert::line` | 核心 (`r_core.mbt`) | — | 憑證轉單行報表（表格用） |
| 14 | `Rng::new` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 15 | `Rng::next_u64` | 核心 (`r_core.mbt`) | — | （見同檔定理或型別說明） |
| 16 | `Rng::next_double` | 核心 (`r_core.mbt`) | `next_u64` | [0,1) 均勻分布 |
| 17 | `Rng::uniform` | 核心 (`r_core.mbt`) | `next_double` | [lo, hi) 均勻分布 |
| 18 | `Rng::normal` | 核心 (`r_core.mbt`) | `next_double` | 標準常態（Box–Muller，一階結果即可；測試僅需統計性質） |
| 19 | `Rng::rand_int` | 核心 (`r_core.mbt`) | `next_u64` | 從整數 [0, n) 抽樣 |
| 20 | `popcount` | 核心 (`r_core.mbt`) | — | 位元計數（UInt64）：`popcount`。放在核心層是因為名詞 37（k-歸納）與 |
| 21 | `SumEv::from_atoms` | 核心 (`r_core.mbt`) | — | 由 n 個離散變數的原子權重建構子集熵向量。 |
| 22 | `SumEv::from_bits` | 核心 (`r_core.mbt`) | `from_atoms` | 由「位元字串列表 + 權重」建構（方便寫測試與教學） |
| 23 | `SumEv::entropy` | 核心 (`r_core.mbt`) | — | H(X_mask) |
| 24 | `SumEv::cond_entropy` | 核心 (`r_core.mbt`) | `u`, `entropy` | [REQ-07] H(X_A ｜ X_B) = H(A ∪ B) - H(B)（Shannon 條件熵，Shannon 單位） |
| 25 | `SumEv::chain_residual` | 核心 (`r_core.mbt`) | `entropy`, `cond_entropy` | [REQ-08] 鏈式法則殘差：H(X_A, X_B) - [H(X_A) + H(X_B ｜ X_A)]，應恆為 0 |
| 26 | `SumEv::chain_residual3` | 核心 (`r_core.mbt`) | `entropy`, `cond_entropy` | [REQ-08] 三元鏈式分解殘差：H(A,B,C) = H(A) + H(B｜A) + H(C｜A,B) |
| 27 | `SumEv::mutual_info` | 核心 (`r_core.mbt`) | `entropy` | 互資訊 I(X_A; X_B) = H(A) + H(B) - H(A ∪ B)（可能因浮點略負，夾回 0） |
| 28 | `SumEv::cond_mutual_info` | 核心 (`r_core.mbt`) | `cond_entropy` | 條件互資訊 I(X_A; X_B ｜ X_C) |
| 29 | `SumEv::triple_mi` | 核心 (`r_core.mbt`) | `entropy` | 三元互動資訊 I(A;B;C) = H(A)+H(B)+H(C)-H(AB)-H(AC)-H(BC)+H(ABC) |
| 30 | `SumEv::ingleton_diff` | 核心 (`r_core.mbt`) | `cond_mutual_info`, `mutual_info` | [REQ-12] Ingleton 差 d(A,B,C,D) = I(A;B｜C) + I(A;B｜D) + I(C;D) - I(A;B)。 |
| 31 | `SumEv::ingleton_score` | 核心 (`r_core.mbt`) | `entropy`, `ingleton_diff` | Ingleton 分數（Dougherty 等定義）：d / H(ABCD)，用於比較不同分布的「違反強度」 |
| 32 | `SumEv::zhang_yeung_slack` | 核心 (`r_core.mbt`) | `mutual_info`, `entropy`, `cond_mutual_info` | [REQ-12] Zhang–Yeung 非 Shannon 型不等式裕度： |
| 33 | `SumEv::convex_mix` | 核心 (`r_core.mbt`) | — | 時間共享（time-sharing）凸組合：熵域是凸錐，故 h_λ = λh₁ + (1−λ)h₂ 亦為（幾乎）熵向量。 |
| 34 | `SumEv::dist_l1` | 核心 (`r_core.mbt`) | — | 熵向量的 L1 距離（用於「凸組合 / 時間共享」等定理的數值驗證） |
| 35 | `SumEv::lin_form` | 核心 (`r_core.mbt`) | — | 以線性權重向量內積熵向量：sum_mask alpha[mask] * h[mask] |
| 36 | `now_ms` | 核心 (`r_core.mbt`) | — | 舊版相容函式：固定回傳 499500，並非時鐘，不可用於計時。CLI 不再使用。 |
| 37 | `K3::to_b4` | 01 Kleene (`r_kleene.mbt`) | — | K₃ → B₄ 嵌入（K₃ 的 B 在 K₃ 中不合法，但型別上保留以便與 B₄ 共用編碼） |
| 38 | `B4::to_k3` | 01 Kleene (`r_kleene.mbt`) | — | B₄ → K₃：B（矛盾）投影為 U（未知）——「一致化投影」，是 B₄ 上的保守近似 |
| 39 | `K3::encode` | 01 Kleene (`r_kleene.mbt`) | — | （見同檔定理或型別說明） |
| 40 | `K3::decode` | 01 Kleene (`r_kleene.mbt`) | — | （見同檔定理或型別說明） |
| 41 | `K3::new` | 01 Kleene (`r_kleene.mbt`) | `encode` | 建構並寫入 R1（與 RoB `@rt.trit_new` 相同暫存器語義） |
| 42 | `of_bool` | 01 Kleene (`r_kleene.mbt`) | — | 從古典布林提升：true ↦ T，false ↦ F |
| 43 | `K3::to_bool` | 01 Kleene (`r_kleene.mbt`) | — | 降回布林：只接受 T/F；U 以 `strict = true` 拒絕（回 None），否則回 None |
| 44 | `K3::knot` | 01 Kleene (`r_kleene.mbt`) | `to_k3`, `to_b4` | 弱否認（weak negation, Kleene）：¬x |
| 45 | `K3::kand` | 01 Kleene (`r_kleene.mbt`) | `to_k3`, `to_b4` | 強合取（min）：x ∧ y（委派 B₄，見 B4.4 子格封閉性） |
| 46 | `K3::kor` | 01 Kleene (`r_kleene.mbt`) | `to_k3`, `to_b4` | 強析取（max）：x ∨ y（委派 B₄） |
| 47 | `K3::kimplies` | 01 Kleene (`r_kleene.mbt`) | `knot`, `kor` | Kleene 蘊涵 x → y ≡ ¬x ∨ y（K₃ 的標準定義） |
| 48 | `K3::kiff` | 01 Kleene (`r_kleene.mbt`) | `kimplies`, `kand` | 等價 x ↔ y ≡ (x → y) ∧ (y → x) |
| 49 | `K3::le` | 01 Kleene (`r_kleene.mbt`) | `encode` | 資訊序（truth order ⊑）：U ⊑ T ⊑ B、U ⊑ F ⊑ B。 |
| 50 | `theorem_involution` | 01 Kleene (`r_kleene.mbt`) | `ok`, `knot` | K3.1 對合定理：¬¬x = x（對全部三值列舉驗證） |
| 51 | `theorem_de_morgan` | 01 Kleene (`r_kleene.mbt`) | `ok`, `kand`, `knot`, `kor` | K3.2 De Morgan 定理：¬(x ∧ y) = ¬x ∨ ¬y 且 ¬(x ∨ y) = ¬x ∧ ¬y |
| 52 | `theorem_distributive` | 01 Kleene (`r_kleene.mbt`) | `ok`, `kand`, `kor` | K3.3 分配律：x ∧ (y ∨ z) = (x ∧ y) ∨ (x ∧ z) |
| 53 | `theorem_excluded_middle` | 01 Kleene (`r_kleene.mbt`) | `u`, `kor`, `knot`, `t`, `f`, `ok` | K3.4 排中律失效：x ∨ ¬x = U 當 x = U；= T 當 x ∈ {T,F}。 |
| 54 | `theorem_monotone` | 01 Kleene (`r_kleene.mbt`) | `ok`, `le`, `kand`, `kor` | K3.5 單調性：x ⊑ y ⇒ (x ∧ z) ⊑ (y ∧ z) 與 (x ∨ z) ⊑ (y ∨ z) |
| 55 | `k3_fold` | 01 Kleene (`r_kleene.mbt`) | `kand`, `kor` | 三值向量的水平摺疊（forall = 合取、exists = 析取）。 |
| 56 | `theorem_fold_split` | 01 Kleene (`r_kleene.mbt`) | `k3_fold`, `kand`, `ok` | K3.6 摺疊的么半群定理：合取摺疊具結合律與單位元 T； |
| 57 | `theorem_classical_embedding` | 01 Kleene (`r_kleene.mbt`) | `ok`, `of_bool`, `kand`, `to_bool`, `kor`, `knot` | K3.7 古典嵌入定理：把 T/F 解讀為 Bool 後，∧/∨/¬ 與古典邏輯一致。 |
| 58 | `k3_gate` | 01 Kleene (`r_kleene.mbt`) | — | 三值路由閘門：T/F/U 各路由一路，B 矛盾態拒絕（回 Err）。 |
| 59 | `K3::to_rt` | 01 Kleene (`r_kleene.mbt`) | — | 與 RoB 執行期互轉：K₃ → @rt.Trit（同編碼，零轉換成本語義） |
| 60 | `of_rt` | 01 Kleene (`r_kleene.mbt`) | `t` | @rt.Trit → K₃ |
| 61 | `cross_check_rt` | 01 Kleene (`r_kleene.mbt`) | `ok`, `to_rt`, `of_rt`, `kand`, `kor`, `knot` +… | K3.10 與 RoB 執行期的等價性（限定於閉合域）： |
| 62 | `theorem_closure_domain` | 01 Kleene (`r_kleene.mbt`) | `knot`, `kand`, `kor`, `to_rt`, `of_rt`, `to_string` | K3.9 閉合域與雙實作差異定理： |
| 63 | `theorem_iff_consistency` | 01 Kleene (`r_kleene.mbt`) | `ok`, `kiff` | K3.8 等價的一致性（Kleene 等價 = 「值相等」的弱形式）： |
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
| 78 | `theorem_residuation` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `ok`, `luka_tnorm`, `luka_implies`, `to_string` | L1 伴隨（residuation）定理：x ⊙ y ≤ z ⟺ y ≤ (x → z)，在 [0,1]² × [0,1] 網格上全枚舉 |
| 79 | `theorem_tnorm_monoid` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `ok`, `luka_tnorm` | L2 t-norm 么半群定理：⊙ 交換、結合、單位元 1、零化元 0 |
| 80 | `theorem_maximality` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `ok`, `luka_implies`, `luka_tnorm`, `to_string` | L3 前伴隨的最大性：x → y 是使 x ⊙ z ≤ y 的最大 z |
| 81 | `theorem_double_negation` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `ok`, `luka_not` | L4 對合定理：¬¬x = x |
| 82 | `theorem_excluded_middle_degree` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `ok`, `luka_or`, `luka_not` | L5 排中律以程度成立：x ∨ ¬x = max(x, 1−x) ≥ ½（僅在 x ∈ {0,1} 時等於 1） |
| 83 | `theorem_k3_vs_l3` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `kand`, `luka_tnorm`, `kor`, `luka_or`, `kiff`, `luka_iff` +… | L6 與 Kleene 的差異定理：在三值 {0,½,1} 上， |
| 84 | `theorem_discretization_closed` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `fail`, `ok`, `luka_tnorm`, `luka_implies`, `to_string` | L7 連續化定理：把 [0,1] 切成 n 等份，對 n = 2 得到經典三值 Ł₃； |
| 85 | `cross_check_rt_luka` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `ok`, `luka_implies`, `to_string` | 與 RoB 執行期的一致性（差異測試）：robmath 的 `luka_implies` 與 |
| 86 | `l3_truth_table` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `luka_and_min`, `luka_tnorm`, `luka_or`, `luka_implies` | （見同檔定理或型別說明） |
| 87 | `luka_theorem_suite` | 02 Łukasiewicz (`r_lukasiewicz.mbt`) | `theorem_residuation`, `theorem_tnorm_monoid`, `theorem_maximality`, `theorem_double_negation`, `theorem_excluded_middle_degree`, `theorem_k3_vs_l3` +… | Łukasiewicz 定理套件 |
| 88 | `B4::encode` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 89 | `B4::decode` | 03 Belnap (`r_belnap.mbt`) | — | （見同檔定理或型別說明） |
| 90 | `B4::pos` | 03 Belnap (`r_belnap.mbt`) | `encode` | （見同檔定理或型別說明） |
| 91 | `B4::neg` | 03 Belnap (`r_belnap.mbt`) | `encode` | （見同檔定理或型別說明） |
| 92 | `B4::new` | 03 Belnap (`r_belnap.mbt`) | `encode` | （見同檔定理或型別說明） |
| 93 | `B4::knot` | 03 Belnap (`r_belnap.mbt`) | `decode`, `neg`, `pos` | 四值否定（De Morgan 否定）：交換 pos / neg |
| 94 | `B4::kand` | 03 Belnap (`r_belnap.mbt`) | `encode`, `pos`, `neg`, `decode` | 真值序合取（meet_t） |
| 95 | `B4::kor` | 03 Belnap (`r_belnap.mbt`) | `encode`, `pos`, `neg`, `decode` | 真值序析取（join_t） |
| 96 | `B4::kimplies` | 03 Belnap (`r_belnap.mbt`) | `knot`, `kor` | 蘊涵 x → y ≡ ¬x ∨ y（B₄ 的 material implication） |
| 97 | `B4::oplus` | 03 Belnap (`r_belnap.mbt`) | `decode`, `encode` | 知識序併集 ⊕：證據取聯集（consensus / 累積觀測） |
| 98 | `B4::otimes` | 03 Belnap (`r_belnap.mbt`) | `decode`, `encode` | 知識序交集 ⊗：只保留一致證據（gullibility / 交叉確認） |
| 99 | `B4::le_t` | 03 Belnap (`r_belnap.mbt`) | `pos`, `neg` | 真值序 ≤_t |
| 100 | `B4::le_k` | 03 Belnap (`r_belnap.mbt`) | `pos`, `neg` | 知識序 ≤_k（證據包含） |
| 101 | `B4::info_rank` | 03 Belnap (`r_belnap.mbt`) | `pos`, `neg` | 知識序高度（到 U 的距離）：0,1,2 —— 有限鏈長度見證 |
| 102 | `theorem_truth_lattice` | 03 Belnap (`r_belnap.mbt`) | `ok`, `kand`, `kor` | B4.1a 分配格：(B₄,∧,∨) 滿足交換、結合、吸收、分配（4³ = 64 組全枚舉） |
| 103 | `theorem_knowledge_lattice` | 03 Belnap (`r_belnap.mbt`) | `ok`, `oplus`, `otimes` | B4.1b 知識格：(B₄,⊕,⊗) 亦為分配格 —— 同一位元平面上的第二個格結構 |
| 104 | `theorem_de_morgan_b4` | 03 Belnap (`r_belnap.mbt`) | `ok`, `knot`, `kand`, `kor`, `le_t`, `pos` +… | B4.2 De Morgan + 對合：¬ 保 ≤_k（pos/neg 皆被交換後次序一致）， |
| 105 | `theorem_interlacing` | 03 Belnap (`r_belnap.mbt`) | `ok`, `le_k`, `kand`, `le_t`, `oplus` | B4.3 交錯性：∧ 對 ≤_k 單調、⊕ 對 ≤_t 單調 —— 雙格的「黏合」性質 |
| 106 | `theorem_k3_sublattice` | 03 Belnap (`r_belnap.mbt`) | `ok`, `knot`, `kand`, `kor` | B4.4 K₃ ⊂ B₄：去掉 B 後封閉於 ∧/∨/¬ |
| 107 | `theorem_accumulation_converges` | 03 Belnap (`r_belnap.mbt`) | `ok`, `oplus`, `le_k`, `info_rank` | B4.5 證據累積收斂：對任意起始值與任意輸入序列， |
| 108 | `theorem_chain_length` | 03 Belnap (`r_belnap.mbt`) | `le_k`, `to_string` | B4.6 知識序鏈長 ≤ 3：U ⊑ F,T ⊑ B（任何 ≤_k 上升鏈長度 ≤ 3） |
| 109 | `theorem_projection` | 03 Belnap (`r_belnap.mbt`) | `ok`, `to_k3`, `kand`, `kor`, `knot`, `to_string` | B4.7 保守投影 τ : B₄ → K₃（B ↦ U）。 |
| 110 | `b4_theorem_suite` | 03 Belnap (`r_belnap.mbt`) | `theorem_truth_lattice`, `theorem_knowledge_lattice`, `theorem_de_morgan_b4`, `theorem_interlacing`, `theorem_k3_sublattice`, `theorem_accumulation_converges` +… | B₄ 全部定理套件 |
| 111 | `b4_vote` | 03 Belnap (`r_belnap.mbt`) | `oplus` | 四值「多數表決」：把 n 個觀測以 ⊕ 累積後做知識投影。 |
| 112 | `theorem_vote_monotone` | 03 Belnap (`r_belnap.mbt`) | `ok`, `b4_vote`, `le_k` | 衍生定理（投票單調性）：增加觀測只會使知識序上升，永不倒退 |
| 113 | `Hybrid::new` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-04/05/06] 構造混成系統（守衛需嚴格遞增，模式數 = 守衛數 + 1） |
| 114 | `Hybrid::mode_of` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-06] 模式選擇律（state-feedback switching law）：守衛帶間距 = 模式 |
| 115 | `Hybrid::flow_step` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-04] 在固定模式下演化一步（連續流之離散化）：x⁺ = a_m x + b_m |
| 116 | `Hybrid::step` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `mode_of`, `flow_step` | [REQ-05] 離散跳變映射（jump map）：流一步 + 依守衛重選模式， |
| 117 | `switch_control_law` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-06] 受控切換（controlled switching）：外部命令 mode_cmd 與最小駐留時間 dwell_min |
| 118 | `Hybrid::simulate` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `mode_of`, `step` | 模擬 n 步，回傳軌跡 [(state, mode)] |
| 119 | `Hybrid::analyze` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `mode_of`, `step`, `grow` | 軌跡分析（不含列印，方便測試） |
| 120 | `theorem_flow_semigroup` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `t`, `mid`, `with_slack` | H1 流么半群定理：對模式 (a,b)，φ_t 以「t 步」表示， |
| 121 | `theorem_scaling_commutes` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `with_slack` | H2 縮放交換律：把「大步 m」細分為 k 小步後，終點與一次性大步一致 |
| 122 | `theorem_dwell_bounded_switching` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `rand_int`, `switch_control_law`, `to_string` | H3 駐留時間 ⇒ 切換次數上界：任何滿足 dwell ≥ d_min 的軌跡， |
| 123 | `theorem_switching_partition` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `ok`, `mode_of` | H4 模式為狀態的階梯函數：mode_of 在守衛之外為常數，於守衛處恰跳一階。 |
| 124 | `theorem_bounded_or_escape` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `analyze`, `ok` | H6 收斂/逃逸二分：若所有模式 ｜a_m｜ ≤ 1 且 ｜b_m｜ 有界，則軌跡有界； |
| 125 | `Hybrid::hybrid_post_interval` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 1 維區間可達上近似：J⁺ = hull( ⋃_m (a_m·J + b_m) ) ∪ (守衛落在 J 內者) |
| 126 | `Hybrid::hybrid_reach_hull` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `hybrid_post_interval` | H7 可達集上近似（不動點迭代）：反覆 J ← hull(J, post(J)) 直到收斂或燃料耗盡。 |
| 127 | `theorem_reach_not_monotone` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `step`, `post`, `hybrid_post_interval` | H8 抽象間隙定理：逐點後繼映射 step: S → S 不是單調的 |
| 128 | `WaterTank::new` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | （見同檔定理或型別說明） |
| 129 | `WaterTank::control` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | [REQ-06] 滯環控制律（離散安全版）：回傳 (泵開關 σ, 下一水位)。 |
| 130 | `WaterTank::simulate` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `control` | 模擬水位控制 n 步 |
| 131 | `tank_invariance` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `ok` | H5 正不變性（Nagumo）：以 RoB 的 `@rt.nagumo_pos_inv` 在區間 [low, high] |
| 132 | `theorem_discrete_overshoot` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `ok`, `uniform`, `simulate` | H5' 離散取樣的可不變性條件：以 300 組隨機 (dt·inflow, high-low) 組合， |
| 133 | `theorem_bounded_horizon_gap` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `to_string` | H9 有限步可達 ≠ 可達（Zhang 型）：取 x⁺ = x + 1/(x+2) 這類「每步變小但總和發散」的 |
| 134 | `doubling_map` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | — | 離散跳變映射（[REQ-05] 的純離散面）：倍角映射 x ↦ (2x) mod 1 |
| 135 | `iterate_map` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `f` | （見同檔定理或型別說明） |
| 136 | `lyapunov_estimate` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `f` | 數值 Lyapunov 指數估計（用相鄰軌道分離率，renormalize 每步） |
| 137 | `theorem_chaos_vs_contraction` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `lyapunov_estimate`, `doubling_map`, `ok` | H10 混沌見證：倍角映射的 Lyapunov 指數 ≈ ln 2；反之收縮映射 ≈ ln 0.5。 |
| 138 | `hybrid_theorem_suite` | 04-06 混成/跳變/切換 (`r_hybrid.mbt`) | `theorem_flow_semigroup`, `theorem_scaling_commutes`, `theorem_dwell_bounded_switching`, `theorem_switching_partition`, `theorem_bounded_or_escape`, `theorem_reach_not_monotone` +… | 混成系統全部定理性質套件 |
| 139 | `joint_transpose` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | — | [REQ-07] 條件香農熵 H(X｜Y)、[REQ-08] 熵鏈式法則、 |
| 140 | `cond_entropy_xy` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `cond_entropy`, `joint_transpose` | [REQ-07] H(X｜Y)：以「轉置 + RoB 官方實作」精確計算，避免自寫一份而失去交叉驗證價值 |
| 141 | `cond_entropy_yx` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `cond_entropy` | H(Y｜X)：直接呼叫 RoB（其 nx 為「給定」變數） |
| 142 | `chain_cert` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `cond_entropy_xy`, `cond_entropy_yx`, `mutual_info` | 對任意離散聯合分布計算 E2/E4，全部以 RoB 執行期為基準 |
| 143 | `theorem_cond_entropy_nonneg` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `with_slack` | E1 非負性定理：任意離散聯合分布上 H(X｜Y) ≥ 0 且 H(Y｜X) ≥ 0 |
| 144 | `theorem_chain_rule` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `with_slack` | E2 鏈式法則定理（兩個方向） |
| 145 | `theorem_cond_entropy_symmetry` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `with_slack` | E4 對稱差定理：H(X｜Y) - H(Y｜X) = H(X) - H(Y) |
| 146 | `theorem_conditioning_reduces` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `chain_cert`, `mutual_info` | E3 條件化不增熵：H(X｜Y) ≤ H(X) ⟺ I(X;Y) ≥ 0 |
| 147 | `theorem_dpi` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `mutual_info`, `with_slack`, `fail` | E8 資料處理不等式（DPI）：以馬可夫鏈 X → Y → Z 構造三次，驗證 I(X;Z) ≤ I(X;Y) |
| 148 | `gaussian_entropy` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `mat_det_1` | 多維高斯：h = ½ ln((2πe)^n det Σ) |
| 149 | `mat_det_1` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `f` | 以高斯消去法算行列式（附部分選主元）；維度上限 4，避免引入大型依賴 |
| 150 | `schur_complement_2x2` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | — | 2×2 分塊 Schur 補：Σ_{X｜Y} = Σ_XX - Σ_XY Σ_YY⁻¹ Σ_YX |
| 151 | `diff_chain_cert` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `at`, `schur_complement_2x2`, `gaussian_entropy`, `chain_residual` | 對 4 維高斯（X 為前 2 維、Y 為後 2 維）計算 E5/E6 |
| 152 | `theorem_diff_chain` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `diff_chain_cert`, `with_slack`, `chain_residual`, `fail` | E5 差分熵鏈式法則定理 |
| 153 | `theorem_fischer` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `diff_chain_cert`, `with_slack`, `fail` | E6 Fischer 不等式（Hadamard 推廣）：det Σ ≤ det Σ_XX · det Σ_YY |
| 154 | `theorem_diff_entropy_negative` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `gaussian_entropy` | E1' 連續熵可為負：高斯 N(0, σ²) 的 h = ½ ln(2πeσ²) < 0 ⟺ σ² < 1/(2πe)。 |
| 155 | `theorem_linear_transform_shift` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `at`, `gaussian_entropy`, `mat_det_1`, `with_slack` | E7 線性變換平移定理：h(AX) = h(X) + ln｜det A｜（以 2 維高斯驗證） |
| 156 | `region_probe` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `entropy`, `t`, `ingleton_diff`, `ingleton_score`, `zhang_yeung_slack` | （見同檔定理或型別說明） |
| 157 | `dfz_family` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `t`, `from_atoms` | Dougherty–Freiling–Zeger 四原子分布族（參數 t ∈ [0, 0.5]）： |
| 158 | `theorem_ingleton_not_shannon` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `region_probe`, `ingleton_diff`, `zhang_yeung_slack`, `ingleton_score`, `fail` | E9 定理：在 t=0.15 的分布上，Shannon 型全成立、Ingleton 為負 |
| 159 | `region_scan` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `t`, `dfz_family`, `ingleton_score` | E10 熵域「非多面體」的計算呈現（Matúš 2007）： |
| 160 | `region_min_score` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `region_scan`, `t` | 掃描中最小的 Ingleton 分數（(t*, score*)） |
| 161 | `theorem_entropy_region_convex` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `neg`, `dfz_family`, `fail`, `from_atoms`, `ingleton_diff`, `ok` +… | E11 熵域凸性定理：λh₁ + (1−λ)h₂ 仍為熵向量（時間共享）， |
| 162 | `theorem_triple_interaction_negative` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `from_atoms`, `triple_mi`, `mutual_info`, `fail` | E12 三元互動資訊可為負：I(A;B;C) = H(A)+H(B)+H(C)−H(AB)−H(AC)−H(BC)+H(ABC)。 |
| 163 | `theorem_entropy_metric` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `fail`, `dist_l1`, `with_slack` | E13 熵向量的 L1 度量三角不等式：以 3 個分布檢查 d(h₁,h₃) ≤ d(h₁,h₂)+d(h₂,h₃)。 |
| 164 | `theorem_from_bits_equivalence` | 07-09 條件熵/鏈式/差分熵 (`r_entropy.mbt`) | `dfz_family`, `fail`, `from_bits`, `dist_l1`, `with_slack`, `from_atoms` | E14 位元原子輸入 API 的正確性：`from_bits` 與 `from_atoms` 必須給出同一個熵向量 |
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
| 176 | `Tape::write_head` | 10 停機問題 (`r_halting.mbt`) | `grow` | （見同檔定理或型別說明） |
| 177 | `Tape::ones` | 10 停機問題 (`r_halting.mbt`) | — | （見同檔定理或型別說明） |
| 178 | `TM::config_hash` | 10 停機問題 (`r_halting.mbt`) | — | 配置雜湊（含紙帶內容、磁頭位置、狀態）；用於週期偵測 |
| 179 | `TM::run_bounded` | 10 停機問題 (`r_halting.mbt`) | `blank`, `at`, `write_head`, `ones` | 有界執行（不做週期偵測）：用於 Busy Beaver 驗證等「大步數」場合 |
| 180 | `TM::run_with_cycle` | 10 停機問題 (`r_halting.mbt`) | `blank`, `config_hash`, `get`, `at`, `write_head`, `ones` | 帶週期偵測的執行：只要配置重複即認證不停機（回傳週期長度）。 |
| 181 | `semi_halt_decide` | 10 停機問題 (`r_halting.mbt`) | `run_with_cycle`, `to_k3`, `encode` | 半判定器：只回報 T / F（有見證時）與 U（其餘），並在 RoB 的燃料機制下運作。 |
| 182 | `theorem_busy_beaver` | 10 停機問題 (`r_halting.mbt`) | `bb3`, `run_bounded`, `bb4`, `with_slack`, `to_string`, `fail` | [D1] Busy Beaver 數值定理：以模擬結果核對文獻值 |
| 183 | `theorem_bb5` | 10 停機問題 (`r_halting.mbt`) | `bb5`, `run_bounded`, `with_slack`, `to_string`, `fail` | [D1+] BB(5) 冠軍：47,176,870 步 —— 首度呼叫實跑 47,176,870 步並快取結果，消除同行程內報表與統計重複重跑 |
| 184 | `theorem_bb_implies_halt_decider` | 10 停機問題 (`r_halting.mbt`) | `ok`, `timer_machine`, `t`, `fail`, `run_bounded` | [D2] BB 不可計算定理（可執行版）： |
| 185 | `theorem_bounded_decider_fails` | 10 停機問題 (`r_halting.mbt`) | `ok`, `timer_machine`, `t`, `fail`, `run_bounded`, `to_k3` | [D3] 有界判定器必錯定理：對任意燃料 B（1..24）， |
| 186 | `theorem_bb_strictly_increasing` | 10 停機問題 (`r_halting.mbt`) | `ok` | 反鴿籠 / 加速定理：對所有 n，S(n+1) > S(n)（BB 嚴格遞增） |
| 187 | `omega_lower_bound` | 10 停機問題 (`r_halting.mbt`) | `int_pow`, `ceil_log2`, `decode_machine`, `run_bounded` | [D5] Chaitin Ω 的計算下界： |
| 188 | `int_pow` | 10 停機問題 (`r_halting.mbt`) | — | 整數次方（避免浮點誤差影響枚舉上界） |
| 189 | `ceil_log2` | 10 停機問題 (`r_halting.mbt`) | — | ⌈log₂(x)⌉（x ≥ 1） |
| 190 | `decode_machine` | 10 停機問題 (`r_halting.mbt`) | — | 由編號 e 解碼出 n 狀態機器：第 i 格 = e 的 4(n+1) 進位展開 |
| 191 | `theorem_omega_monotone` | 10 停機問題 (`r_halting.mbt`) | `omega_lower_bound`, `ok` | [D5] Ω 下界單調定理：L_1 ≤ L_2 ≤ … ≤ 1 |
| 192 | `rice_bridge` | 10 停機問題 (`r_halting.mbt`) | — | [D6] Rice 定理橋接：以 RoB 的 `@rt.rice_overapprox` 把 |
| 193 | `halting_theorem_suite` | 10 停機問題 (`r_halting.mbt`) | `theorem_busy_beaver`, `theorem_bb_implies_halt_decider`, `theorem_bounded_decider_fails`, `theorem_bb_strictly_increasing`, `theorem_omega_monotone`, `rice_bridge` | 停機問題定理套件（不含 D1+ 的 4700 萬步模擬） |
| 194 | `graph_reach_lfp` | 11 混成可達性 (`r_reach.mbt`) | — | [REQ-11] 非線性混成系統可達性不可判定性 |
| 195 | `graph_co_reach` | 11 混成可達性 (`r_reach.mbt`) | — | [R1] 反向可達（能到達 target 的狀態集）：同樣是最大不動點 |
| 196 | `theorem_kleene_fixpoint` | 11 混成可達性 (`r_reach.mbt`) | `ok`, `graph_reach_lfp`, `post`, `to_string` | [R1] 不動點定理認證：對 DAG、有環、自環三種圖，檢查 |
| 197 | `theorem_galois_adjunction` | 11 混成可達性 (`r_reach.mbt`) | `graph_pre_universal`, `to_string` | [R2] 兩個正確的伴隨關係（此處修正了一個常見誤述）： |
| 198 | `graph_pre_universal` | 11 混成可達性 (`r_reach.mbt`) | `u` | 全稱前驅：pre_∀(Y) = {u ｜ adj[u] ⊆ Y} |
| 199 | `theorem_interval_soundness` | 11 混成可達性 (`r_reach.mbt`) | `ok`, `uniform`, `hybrid_post_interval`, `step`, `to_string` | [R3] 抽象健全性：區間抽象 post# ⊇ post∘γ。 |
| 200 | `theorem_sampling_incomplete` | 11 混成可達性 (`r_reach.mbt`) | `t`, `to_string` | [R4] 抽樣不完備定理：任意固定取樣步長 dt，都存在「寬度 < dt」的危險窗， |
| 201 | `Minsky::new` | 11 混成可達性 (`r_reach.mbt`) | `t` | （見同檔定理或型別說明） |
| 202 | `Minsky::step` | 11 混成可達性 (`r_reach.mbt`) | `t` | 單步：回傳 (下一步狀態, 是否已停機) |
| 203 | `Minsky::run_from` | 11 混成可達性 (`r_reach.mbt`) | `step` | 由指定初始計數值執行（用於把輸入載入計數器，避免「前導 Inc 使跳躍目標位移」的陷阱） |
| 204 | `Minsky::run` | 11 混成可達性 (`r_reach.mbt`) | `step` | 有界執行（回傳 (pc, c0, c1, 是否停機, 已跑步數)） |
| 205 | `counter_doubler` | 11 混成可達性 (`r_reach.mbt`) | — | [R5] 不可判定性歸約（建構式）： |
| 206 | `theorem_counter_doubler` | 11 混成可達性 (`r_reach.mbt`) | `counter_doubler`, `ok`, `run_from`, `to_string` | [R5] 定理：`counter_doubler` 對所有輸入 c0 = k（0..12）皆停機，且 c1 = 2k， |
| 207 | `minsky_cycle_witness` | 11 混成可達性 (`r_reach.mbt`) | `get`, `step`, `to_string` | 計數器機器的不停機見證：`DecJz(0,0)` 在 c0=0 時自跳 ⇒ 無限迴圈， |
| 208 | `theorem_minsky_cycle` | 11 混成可達性 (`r_reach.mbt`) | `minsky_cycle_witness`, `with_slack`, `to_string`, `fail` | [R5] 不可判定性認證：以「自跳迴圈」機器展示週期見證 → 判為 F（不停機） |
| 209 | `theorem_decidable_fragment` | 11 混成可達性 (`r_reach.mbt`) | `reach`, `graph_reach_lfp`, `ok`, `step`, `to_string` | [R6] 可判定片段：1 維、時間不變、守衛單調 ⇒ 以守衛把狀態軸切成有限格， |
| 210 | `reach_theorem_suite` | 11 混成可達性 (`r_reach.mbt`) | `theorem_kleene_fixpoint`, `theorem_galois_adjunction`, `theorem_interval_soundness`, `theorem_sampling_incomplete`, `theorem_counter_doubler`, `theorem_minsky_cycle` +… | 可達性定理套件（把全部定理一次跑完） |
| 211 | `theorem_cegar_terminates` | 11 混成可達性 (`r_reach.mbt`) | `ok`, `cegar_loop`, `step`, `to_string` | [R7] CEGAR 終止定理：細分只會使抽象更精確，故在有限精度下必終止； |
| 212 | `concrete_counterexample` | 11 混成可達性 (`r_reach.mbt`) | `step` | CEGAR 骨架（反例導引抽象細化）： |
| 213 | `cegar_loop` | 11 混成可達性 (`r_reach.mbt`) | `hybrid_reach_hull`, `concrete_counterexample` | （見同檔定理或型別說明） |
| 214 | `MultiObjective::eval` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `f` | （見同檔定理或型別說明） |
| 215 | `theorem_feasible_convex` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `ok`, `uniform`, `to_string` | [I1] 凸性定理：多面體上的最大違反量 v(x) = max_i (a_iᵀx - b_i) 為凸函數， |
| 216 | `pocs_project` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `at` | [I2] POCS 收斂定理：交替投影到各半空間收斂 ⟺ 交集非空。 |
| 217 | `theorem_pocs` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pocs_project`, `to_string` | [I2] 定理：可行多面體必收斂；不可行多面體必在有限步內停止下降。 |
| 218 | `farkas_search` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | （見同檔定理或型別說明） |
| 219 | `theorem_farkas` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `farkas_search` | [I3] 定理：空集必找到 Farkas 憑證；非空集必找不到（雙向檢查） |
| 220 | `theorem_kkt` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `t`, `at`, `with_slack`, `fail` | [I4] KKT 充分性：以 RoB `@rt.kkt_verify` 認證「可行 + 梯度 + 互補鬆弛」 |
| 221 | `dominates` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | [P3] 支配關係：z 弱支配 w ⟺ ∀i, z_i ≤ w_i（最小化慣例） |
| 222 | `strictly_dominates` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `dominates` | 嚴格支配（至少一維嚴格小） |
| 223 | `theorem_dominance_partial_order` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `ok`, `dominates`, `to_string` | [P3] 定理：支配關係具傳遞性與自反性，且反對稱於等價類 ⇒ 偏序 |
| 224 | `pareto_front` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `strictly_dominates` | 由有限點集計算 Pareto 前緣（最小化慣例；O(n²) 支配篩選） |
| 225 | `scalarization_scan` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front` | 以 w ∈ (0,1) 的加權和掃描，標記每個 Pareto 點是否為「支撐點」 |
| 226 | `theorem_weighted_sum_gap` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `scalarization_scan`, `to_string` | [P1] 定理：存在非凸 Pareto 集使加權和法漏掉某些點 |
| 227 | `theorem_pareto_disconnected` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front`, `to_string` | [P2] Pareto 集可不連通：兩團互不支配的點陣，中間由被支配點隔開 |
| 228 | `design_pareto` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front` | [P2'] 多目標目標函數的 Pareto 前緣（連續版）：以加權和掃描 + 支配篩選 |
| 229 | `theorem_pareto_monotone` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `pareto_front`, `ok`, `dominates`, `to_string` | [P4] 可行集單調性：P ⊆ P' ⇒ Pareto(P) ⊆ Pareto(P') 的像（以包含檢查） |
| 230 | `GridGame::new` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 建立 2 維網格控制系統（含邊界與動作集） |
| 231 | `GridGame::center_x` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 格中心座標 |
| 232 | `GridGame::center_y` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | （見同檔定理或型別說明） |
| 233 | `GridGame::next_cell` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `u`, `center_x`, `center_y` | 一格的 successor 投影到格索引；越界回 -1 |
| 234 | `controlled_invariant_kernel` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `u`, `t`, `next_cell` | [C1/C2] 最大控制不變核（Tarski 最大不動點） |
| 235 | `kernel_stats` | 13-14 可行集/帕累托 (`r_opt.mbt`) | — | 計算核的大小與其所佔安全集比例 |
| 236 | `theorem_tarski_kernel` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `controlled_invariant_kernel`, `kernel_stats`, `to_string` | [C1] Tarski 收斂定理：迭代必在 ≤ ｜S｜ 步內穩定，且不動點確為最大控制不變集 |
| 237 | `theorem_safety_equivalence` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `center_x`, `center_y`, `controlled_invariant_kernel`, `u`, `t`, `next_cell` | [C3] 安全性等價：存在安全控制器 ⟺ 初始狀態落在核內。 |
| 238 | `theorem_kernel_matches_tank` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `center_x`, `ok`, `control`, `kernel_stats`, `to_string` | [C4] 一維一致性：水位系統（1 維）的不變核恰為 [low, high]。 |
| 239 | `theorem_barrier_invariance` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `u`, `fail` | [C5] 屏障函數 ⇒ 正不變：以 RoB CBF-QP 在安全邊界上求最小修正量， |
| 240 | `theorem_pareto_tradeoff` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `design_pareto`, `f`, `ok`, `eval`, `strictly_dominates`, `to_string` | [P5] 多目標評估器：以「彈簧-阻尼設計」的兩個目標 |
| 241 | `opt_theorem_suite` | 13-14 可行集/帕累托 (`r_opt.mbt`) | `theorem_feasible_convex`, `theorem_pocs`, `theorem_farkas`, `theorem_kkt`, `theorem_dominance_partial_order`, `theorem_weighted_sum_gap` +… | 最佳化/不變性定理套件 |
| 242 | `kl_vs_mi` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `mutual_info` | 三者共用同一個計算骨架：先用 `SumEv` 把「原子權重」變成子集熵向量， |
| 243 | `theorem_kl_properties` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `fail`, `to_string` | KL 散度的三個基本性質（一次列舉驗完）： |
| 244 | `theorem_cmi_identities` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `next_double`, `from_atoms`, `cond_mutual_info`, `mutual_info`, `cond_entropy`, `to_string` | 條件互資訊的三個生死等式（全部可由「熵的加減」直接算出）： |
| 245 | `SumEv::multivar_interaction` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `pairwise_interaction_avg`, `entropy` | 多變量交互資訊（McGill 1954；容斥形式）。 |
| 246 | `SumEv::pairwise_interaction_avg` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `triple_mi` | 超過 4 個變數時的折衷：所有三元組交互資訊的平均。 |
| 247 | `SumEv::total_correlation` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `entropy` | 總相關（Watanabe multi-information / total correlation）： |
| 248 | `SumEv::multivar_interaction_cond` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `cond_entropy` | 條件版多變量交互資訊 I(X₁;…;X_n ｜ Z)。 |
| 249 | `binary_entropy` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | — | 二進位熵（教學用的最小單位）：H₂(p) = −p log₂ p − (1−p) log₂(1−p)。 |
| 250 | `theorem_interaction_info` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `from_bits`, `fail`, `triple_mi`, `from_atoms`, `next_double`, `entropy` +… | 定理 `I1`–`I4`（多變量交互資訊的結構定理）。 |
| 251 | `SumEv::interaction_greedy_select` | 16-18 KL/CMI/交互資訊 (`r_info2.mbt`) | `mutual_info`, `entropy` | 交互資訊的「衍生算法」：把 I(X₁;…;X_n) 當作搜尋目標的冗餘消除器。 |
| 252 | `mat_scale` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `set`, `at` | 三個名詞的關係（本檔的核心洞見）： |
| 253 | `ln_positive` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 正數自然對數（用 log2 · ln2，避免依賴 core 的函式命名） |
| 254 | `mat_exp` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `scale`, `mat_scale` | 矩陣指數 exp(M)：縮放平方法（Taylor 12 階 + k 次平方），供比較原理計算 e^{Wt} 用。 |
| 255 | `lyap_solve_ct` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `set`, `at` | 解連續 Lyapunov 方程 `AᵀP + PA = −Q`（Kronecker 展平 + 直接求解，n 小時最穩）。 |
| 256 | `lyap_residual` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `at` | 連續 Lyapunov 殘差 `‖AᵀP + PA + Q‖_F`（驗證解的正確性，不信任求解器） |
| 257 | `clf_decompose` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | CLF 分解：給定 V(x)=xᵀPx 與 ẋ = f(x) + g(x)u，回傳 |
| 258 | `clf_sontag_control` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `clf_decompose`, `t`, `u` | Sontag 普遍公式（1989）：`u(x) = −(a + √(a² + ‖b‖⁴))/‖b‖² · b`， |
| 259 | `theorem_clf` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `fail`, `uniform`, `u`, `clf_sontag_control`, `t`, `at` +… | 定理 `CL1`–`CL3`：控制李雅普諾夫函數的三個可執行定理 |
| 260 | `affine_step` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `u`, `mat_scale`, `mat_exp`, `step` | 固定控制 u 下、以步長 `h` 做精確仿射流推進： |
| 261 | `theorem_clf_sampled` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `u`, `t`, `mat_vec`, `clf_sontag_control`, `affine_step` | 定理 `CL3`（取樣保持下的 CLF 條件）： |
| 262 | `mat_vec` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 矩陣乘向量（對 `Result` 的薄封裝，供內部使用時省略 match 噪音） |
| 263 | `clf_closed_loop` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `mat_vec`, `u`, `clf_sontag_control`, `t`, `ln_positive` | CLF 閉環模擬：`ẋ = Ax + Bu`，`u` 由 Sontag 公式給出（前向 Euler，小步長）。 |
| 264 | `vlf_comparison_bound` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `t`, `continuous_comparison_bound`, `mat_exp`, `mat_scale` | 向量李雅普諾夫函數（VLF）的比較原理： |
| 265 | `theorem_vlf` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `fail`, `vlf_comparison_bound`, `t`, `mat_exp`, `at`, `discrete_comparison_bound` +… | 定理 `VL1`–`VL3`：向量李雅普諾夫的三個結構定理 |
| 266 | `SwitchedLyap::new` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | — | 建構：檢查 `A_i` 與 `P_i`（同維方陣）數量一致。 |
| 267 | `SwitchedLyap::values` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `t`, `mat_vec` | 各模式在 x 處的李雅普諾夫值 `V_i(x)` 與各模式的李導數 `V̇_i(x)`。 |
| 268 | `SwitchedLyap::simulate` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `values`, `t`, `mat_vec` | min-switching 閉環模擬（衍生算法）：每一步選 `argmin_i V_i`，並記錄 `V = min_i V_i`。 |
| 269 | `theorem_mlf` | 19-21 CLF/VLF/MLF (`r_lyap2.mbt`) | `fail`, `lyap_solve_ct`, `at`, `mat_scale`, `ok`, `simulate` +… | 定理 `ML1`–`ML3`：多李雅普諾夫函數的結構定理與反例 |
| 270 | `CbfSystem::new` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `f` | 建構並檢查維度（`G` 的列數必須等於狀態維度）。 |
| 271 | `double_integrator_cbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | — | 標準範例：`ẍ = u` 的雙積分器 + 位置上界 `h = x_max − x₁`（相對階 2）。 |
| 272 | `zocbf_filter` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `u` | 零級 CBF（ZOCBF）的安全濾波：給定標量控制 `u_nom`，回傳使 `ḣ + α(h) ≥ 0` 的最小修正量。 |
| 273 | `theorem_zocbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `fail`, `ok`, `uniform`, `t`, `mat_vec`, `u` +… | 定理 `CB1`–`CB2`：零級 CBF 濾波器的正確性與單調保守性 |
| 274 | `theorem_ecbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `t`, `u` | 定理 `CB3`：指數 CBF（ECBF）的閉環解析解 |
| 275 | `hocbf_u_max` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `u` | 高階 CBF（HOCBF）的 admissible 上界： |
| 276 | `theorem_hocbf` | 22-24 ZOCBF/ECBF/HOCBF (`r_cbf2.mbt`) | `uniform`, `hocbf_u_max`, `u` | 定理 `CB4`–`CB5`：高階 CBF 與指數 CBF 的精確關係 |
| 277 | `theorem_hinf` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `fail`, `t` | 三者的邏輯鏈（本檔的主線）： |
| 278 | `loop_transform_shift` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `set`, `at` | 迴圈變換（loop transformation / loop shifting）： |
| 279 | `theorem_loop_transform` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `loop_transform_shift`, `t` | 定理 `LT1`–`LT2`：迴圈變換的三個不變量 |
| 280 | `l2_interconnect_gain` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `uniform`, `ok`, `t` | 非線性 L₂ 小增益（時域版）：對任意非線性算子 `Δ`（以函式給定）與線性系統 `G`， |
| 281 | `theorem_small_gain` | 25-27 H∞/迴圈/小增益 (`r_hinf2.mbt`) | `ok`, `l2_interconnect_gain` | 定理 `SG1`–`SG3`：非線性 L₂ 小增益的三個推論 |
| 282 | `Kripke::new` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 建構（檢查維度）。 |
| 283 | `ltl_eval` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `f`, `ltl_eval_at` | LTL 求值（沿單一軌跡，`path[k]` 為第 k 步狀態，含環時自行截斷）。 |
| 284 | `ltl_eval_at` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `f`, `t`, `ok` | 位置 `t` 上的 LTL 求值（遞迴；有界視域）。 |
| 285 | `ctl_sat` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `f`, `graph_new`, `ctl_sat_forall`, `graph_pre_mask`, `graph_pre_universal_mask` | CTL 求值（狀態集合語義）：回傳滿足 `f` 的狀態遮罩。 |
| 286 | `ctl_sat_forall` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `f`, `ctl_sat`, `graph_pre_universal_mask`, `graph_new` | A 量化的求值（`AX/AF/AG/AU`）：所有路徑都要滿足； |
| 287 | `graph_new` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 全狀態遮罩（`n ≤ 64`）。 |
| 288 | `graph_pre_mask` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | `pre_∃(S)`：存在一條轉移進入 `S` 的狀態集合（RoB `graph_pre` 的封裝）。 |
| 289 | `graph_pre_universal_mask` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | `pre_∀(S)`：所有後繼都落在 `S` 的狀態集合（全稱前驅，CTL 的 `AX`）。 |
| 290 | `kripke_trace` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | — | 由 Kripke 產出一條具體軌跡（給定起始狀態、依 BFS-可達性優先的確定性策略）。 |
| 291 | `theorem_ltl_ctl` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `fail`, `ctl_sat`, `kripke_trace`, `ltl_eval`, `graph_new`, `graph_pre_universal_mask` +… | 定理 `T1`–`T2`：LTL 與 CTL 的表達力關係 |
| 292 | `theorem_stl` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `f`, `fail`, `uniform`, `to_string` | 定理 `T3`–`T4`：STL 的定量語義（RoB 實作） |
| 293 | `stl_tolerance` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `f`, `mid` | 由 STL 導出的新算法：最大可容忍擾動（sensitivity）。 |
| 294 | `theorem_stl_tolerance` | 28-30 LTL/CTL/STL (`r_temporal2.mbt`) | `uniform`, `f`, `stl_tolerance`, `t`, `fail` | 定理 `T5`：STL 靈敏度的可加性與界限 |
| 295 | `DynSys::new` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `f` | 建構（檢查維度一致性）。 |
| 296 | `DynSys::linear` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `mat_vec` | 線性系統 `ẋ = Ax + Bu` 的建構子（Jacobian 為常數 A）。 |
| 297 | `Box::new` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `to_string` | 由界向量建構盒（檢查 `lo ≤ hi`）。 |
| 298 | `Box::center` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 盒子中心。 |
| 299 | `Box::radii` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 盒子半徑。 |
| 300 | `Box::volume` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 盒子的體積（Lebesgue 測度）。 |
| 301 | `Box::contains` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 點是否在盒內。 |
| 302 | `Box::to_ivs` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 將多維 `Box` 轉為第 4 回合區間向量 `Array[Iv]`（無損雙向橋接）。 |
| 303 | `Box::from_ivs` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 由區間向量 `Array[Iv]` 還原為 `Box`（無損雙向橋接）。 |
| 304 | `zono_from_box` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `radii`, `set`, `center` | 以「中心 + 生成元」造 Zonotope（走 RoB `zono_new`）。 |
| 305 | `zono_to_box` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | Zonotope 的區間包絡（走 RoB `zono_interval_hull`）轉回 `Box`。 |
| 306 | `zono_area_2d` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `center`, `at` | Zonotope 的真實面積（2 維）：若 `Z=c+Σ[-1,1]gⱼ`，則 |
| 307 | `atan2_approx` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | `atan2(y, x)`（標準庫無 @math.atan2 時的兩參數版本，回傳 (−π, π]）。 |
| 308 | `theorem_zonotope` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `uniform`, `mat_vec`, `center`, `at`, `zono_to_box`, `contains` +… | 名詞 31 的定理 `Z1`–`Z3`：Zonotope 集合傳播的三個結構定理 |
| 309 | `hj_profile` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `f` | 名詞 32：Hamilton–Jacobi 可達集（半 Lagrangian 上風格式） |
| 310 | `hj_stats` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 由剖面統計「可達集長度」與「是否觸及不安全區間」。 |
| 311 | `hj_reach_1d` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `f`, `hj_profile`, `hj_stats` | 名詞 32 的演算法入口：算 `(可達集長度, 是否觸及不安全集)`。 |
| 312 | `theorem_hj` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `f`, `hj_profile`, `hj_stats` | 定理 `HJ1`–`HJ2`：HJ 可達集的兩個可算事實 |
| 313 | `support_box` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 33：支援函數 `h_K(ℓ) = sup_{x∈K} ℓᵀx`（Zonotope / 盒 / 多面體通吃）。 |
| 314 | `support_zono` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `center`, `at` | Zonotope 的支援函數（閉式）：`ℓᵀc + Σ_j ｜ℓᵀg_j｜`。 |
| 315 | `support_polytope` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `t` | 多面體（`Ax ≤ b`）的支援函數：以 RoB `polytope_pgd_min` 解 `min cᵀx`（`c = −ℓ`，`Q = 0`， |
| 316 | `theorem_support_function` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `uniform`, `support_zono`, `zono_to_box`, `support_box` | 定理 `SF1`–`SF3`：支援函數是集合的「完整座標」 |
| 317 | `forward_reach_linear` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 34：有限時間前向可達集 |
| 318 | `forward_reach_nonlinear` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `center`, `radii`, `f`, `mat_vec` | 非線性前向可達集（以「中心軌跡 + 誤差盒」的一階 Taylor 模型），回傳每步的 `Box`。 |
| 319 | `bkwd_reach_bs` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | — | 名詞 35：後向可達集（`Pre(X) = {x : f(x) ∈ X}` 的離散近似） |
| 320 | `theorem_forward_backward` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `fail`, `zono_to_box`, `radii`, `u`, `rand_int`, `bkwd_reach_bs` +… | 定理 `FW1`–`FW2` / `BW1`：前向與後向的可達性對偶 |
| 321 | `controllability_matrix` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `set`, `at` | 名詞 36：可控性與可達域 |
| 322 | `rank_numeric` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `at`, `f` | 數值秩（以列主元的高斯消去 + 容差判定）。 |
| 323 | `theorem_controllability` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `controllability_matrix`, `rank_numeric`, `at`, `u`, `uniform`, `mat_vec` +… | 定理 `CT1`–`CT3`：可控性的三個等價刻面 |
| 324 | `inductive_invariant_holds` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `step` | 名詞 37：歸納不變量（`I ⊆ S`、`x₀ ∈ I`、`Post(I) ⊆ I`） |
| 325 | `theorem_inductive_invariant` | 31-36 Zonotope/HJ/支援/前後向/可控 (`r_reach3.mbt`) | `step`, `inductive_invariant_holds`, `u`, `rand_int`, `ok`, `to_string` | 定理 `IN1`–`IN2`：歸納不變量的三種「強度」 |
| 326 | `nagumo_check` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | — | 名詞 37（歸納不變量）是「命題層面的不變」，本檔把它提升到集合層面： |
| 327 | `theorem_forward_invariant` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | `f`, `fail`, `t`, `mid`, `nagumo_check`, `uniform` +… | 定理 `FI1`–`FI2`：Nagumo 條件是必要且充分的 |
| 328 | `viability_kernel` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | `u` | 名詞 39：控制不變集（viability kernel） |
| 329 | `theorem_control_invariant` | 37-39 歸納/前向/控制不變 (`r_inv3.mbt`) | `viability_kernel`, `t`, `fail`, `u`, `popcount`, `to_string` | 定理 `CI1`–`CI3`：控制不變性的三個結構性結論 |
| 330 | `global_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | — | Lipschitz 是「連續性可量化」的形式，也是可達集膨脹誤差、Banach 不動點收斂、 |
| 331 | `local_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `uniform` | 名詞 41：局部 Lipschitz 條件 |
| 332 | `verify_lipschitz_pairs` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f`, `ok`, `t` | 名詞 40 的驗證：以 RoB `lip_verify_pair` 對「函式在兩點上的實際比值」逐對檢查 |
| 333 | `one_sided_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f` | 單側 Lipschitz 常數（數值）：`max_{x≠y} ⟨f(x)−f(y), x−y⟩ / ‖x−y‖²`（樣本最大值，可為負）。 |
| 334 | `scalar_one_sided` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f` | 純量函式的單側 Lipschitz 常數：`sup_{x≠y} (f(x)−f(y))/(x−y)`（在 `[lo, hi]` 上用細網格逼近）。 |
| 335 | `theorem_lipschitz` | 40-42 全域/局部/單側 Lipschitz (`r_lip3.mbt`) | `f`, `global_lipschitz`, `uniform`, `one_sided_lipschitz`, `verify_lipschitz_pairs`, `ok` +… | 定理 `LP1`–`LP4`：Lipschitz 的譜結構 |
| 336 | `interval_cover` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | — | 三個名詞是同一條「覆蓋率」主線的三層： |
| 337 | `marginal_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `interval_cover` | 名詞 43：邊際覆蓋率（有限樣本保證） |
| 338 | `stratum_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `interval_cover` | 給定單一 `q`（全域 quantile）時的分層覆蓋，回傳 `(最小層覆蓋, 最大層覆蓋, 落差)`。 |
| 339 | `conditional_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `interval_cover` | 名詞 44：條件覆蓋率（依 `x` 分層，每層用自己的 quantile） |
| 340 | `selective_risk_bound` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `t` | 名詞 45：選擇性風險界限 |
| 341 | `theorem_risk_coverage` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | `uniform`, `normal`, `marginal_coverage`, `t`, `fail`, `sorted_copy` +… | 定理 `RC1`–`RC4`：覆蓋率的三層資訊階梯 |
| 342 | `sorted_copy` | 43-45 邊際/條件覆蓋/選擇性風險 (`r_risk3.mbt`) | — | 升冪排序副本（插入排序，`n ≤ 512` 足夠；避免依賴可變/不可變排序 API 差異）。 |
| 343 | `Iv::new` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 建立合法區間；`lo>hi` 回傳 Err。 |
| 344 | `Iv::exact` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 點區間。 |
| 345 | `Iv::width` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 346 | `Iv::mid` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間中點 `(lo + hi) / 2`。 |
| 347 | `Iv::contains` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 348 | `Iv::add` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 349 | `Iv::sub` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 350 | `Iv::mul` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 351 | `Iv::div` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `mul` | 區間除法；除數區間跨零時回 Err（不回傳假無限區間）。 |
| 352 | `Iv::intersect` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間交集；空交回 Err。 |
| 353 | `Iv::hull` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間 hull。 |
| 354 | `Iv::square` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 區間平方（非負端點可精確收緊）。 |
| 355 | `iv_dot` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `exact`, `add`, `mul` | 區間向量內積。 |
| 356 | `iv_mat_vec` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `iv_dot` | 區間矩陣–向量乘積（每一列獨立做區間內積）。 |
| 357 | `iv_frob_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 以 Frobenius 上界包住譜範數：‖A‖₂ ≤ ‖A‖_F。 |
| 358 | `iv_sin_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `mid`, `intersect` | 正弦的健全區間包絡：`｜sin x − sin(mid)｜ ≤ ｜x−mid｜`，再與 [−1,1] 相交。 |
| 359 | `iv_cos_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `mid`, `intersect` | 餘弦的健全區間包絡：`｜cos x − cos(mid)｜ ≤ ｜x−mid｜`，再與 [−1,1] 相交。 |
| 360 | `iv_sin_cos_jacobian` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `iv_cos_bound`, `exact`, `iv_sin_bound` | 針對 `f(x,y)=(sin x+0.3y, cos y−0.2x)` 的 Jacobian 區間包絡。 |
| 361 | `iv_box_width` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `width` | 盒子的最大寬度。 |
| 362 | `iv_split_box` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `width`, `mid` | 沿最寬維度二分。 |
| 363 | `iv_cegar` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `f`, `iv_box_width`, `iv_split_box` | 多維盒 CEGAR：用區間包絡把葉節點分成安全／不安全／未知； |
| 364 | `iv_leaf_volume` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `width` | 由葉節點計算安全／不安全盒體積（未知盒不偷算成任何一邊）。 |
| 365 | `MPoly::new` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 多項式建構；不要求呼叫者先正規化。 |
| 366 | `MPoly::constant` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 367 | `MPoly::variable` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | （見同檔定理或型別說明） |
| 368 | `MPoly::scale` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `t` | 純量乘。 |
| 369 | `MPoly::add` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `t` | 加法（不立即化簡）。 |
| 370 | `MPoly::sub` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `add`, `scale` | 減法 `self − other`。 |
| 371 | `MPoly::mul` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 乘法。 |
| 372 | `MPoly::normalize` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `t` | 合併同類項、刪零；多項式等式判定只比較正規形。 |
| 373 | `MPoly::near_equal` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `normalize` | 多項式在容差下相等。 |
| 374 | `MPoly::eval` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `t` | 多項式求值。 |
| 375 | `MPoly::partial` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `constant`, `t`, `normalize` | 多項式形式偏微分 `∂p/∂x_{var_idx}`。 |
| 376 | `mpoly_grad` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `partial` | 多項式形式梯度向量 `∇p = (∂₀p, …, ∂_{n−1}p)`。 |
| 377 | `mpoly_lie_derivative` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `mpoly_grad`, `constant`, `to_string`, `add`, `mul`, `normalize` | 多項式向量場 `f(x)` 下之形式李導數 `L_f V(x) = Σ_i (∂V/∂x_i) · f_i(x)`。 |
| 378 | `sos_verify` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `constant`, `add`, `mul`, `near_equal` | SOS 驗證：`target = Σ squares_i²`。 |
| 379 | `psatz_verify` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `constant`, `add`, `mul`, `near_equal` | 檢查 Positivstellensatz 多項式恆等式。 |
| 380 | `hoeffding_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | Hoeffding 半徑：`P(｜p̂−p｜≥ε) ≤ 2exp(−2nε²)` 的反解。 |
| 381 | `bonferroni_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `hoeffding_radius` | Bonferroni 同時化：m 個檢定各用 δ/m。 |
| 382 | `empirical_bernstein_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | Empirical Bernstein 半徑（單邊、截斷到 [0,1] 損失）。 |
| 383 | `dkw_radius` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | DKW 不等式：經驗 CDF 的一致上界。 |
| 384 | `simultaneous_tau_risk` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `bonferroni_radius` | 對 τ 掃描做同時風險上界（Bonferroni 修正），回傳 `(τ, n_accept, risk, ucb)`。 |
| 385 | `is_metzler` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `at` | Metzler 矩陣判定：非對角元全部非負。 |
| 386 | `mat_nonneg` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 矩陣是否全部非負。 |
| 387 | `discrete_comparison_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `set`, `at`, `mat_nonneg` | 離散比較原理：若 `W` Metzler 且 `I+dt W ≥ 0`， |
| 388 | `continuous_comparison_bound` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `t`, `is_metzler`, `mat_exp`, `mat_scale`, `mat_nonneg` | 連續比較原理的矩陣指數路徑（Metzler ⇒ `e^{Wt} ≥ 0`）。 |
| 389 | `boolset_eq` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 檢查兩個布林狀態集是否逐點相等。 |
| 390 | `boolset_lfp` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `step`, `boolset_eq` | 有限布林格上之最小不動點組合子 `lfp(step)`：由 `init`（通常為 `⊥` 或種子集）單調聯集展開至穩定。 |
| 391 | `boolset_gfp` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | `step`, `boolset_eq` | 有限布林格上之最大不動點組合子 `gfp(step)`：由 `init`（通常為 `⊤` 或安全集）單調交集收縮至穩定。 |
| 392 | `boolset_to_mask` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 將長度 `≤ 64` 的 `Array[Bool]` 轉為 `UInt64` 位元遮罩（格同構映射）。 |
| 393 | `mask_to_boolset` | 證明基礎（區間/SOS/統計/比較） (`r_proof4.mbt`) | — | 將 `UInt64` 位元遮罩轉為長度 `n` 的 `Array[Bool]`（格同構逆映射）。 |
| 394 | `knn_entropy_1d` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `sorted_copy` | 一維 kNN 差分熵估計（Kozachenko–Leonenko 型）： |
| 395 | `knn_entropy` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `sorted_copy` | d 維 kNN 差分熵（d=1,2；歐氏距離，單位球體積 V₁=2、V₂=π）： |
| 396 | `theorem_entropy_nongaussian` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `uniform`, `u`, `normal`, `knn_entropy_1d`, `fail`, `knn_entropy` | 差分熵消解實驗：Uniform / Laplace（非高斯）與 Gaussian（解析對照）。 |
| 397 | `bounded_halting_refutation` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `timer_machine`, `from_tuples`, `run_bounded`, `to_string` | 對任意燃料 B，構造一個 B+1 步後才停機的計時器；有界判定器只能回 U。 |
| 398 | `evidence_project_k3` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 參數化證據投影：正／負證據皆在 `[0,1]`。 |
| 399 | `b4_evidence_project` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `evidence_project_k3` | B4 的四值是「無程度」特例：T=(1,0)、F=(0,1)、U=(0,0)、B=(1,1)。 |
| 400 | `theorem_tau_projection` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `pos`, `neg`, `t`, `evidence_project_k3`, `b4_evidence_project` | 投影的單調性與否定對稱性：τ↑ ⇒ T/F 不增加，且投影與 ¬ 可交換。 |
| 401 | `theorem_mlf_multimode` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `lyap_solve_ct`, `fail`, `simulate`, `to_string` | 建立 3 維、4 模式 min-switching MLF，驗證一般模式數與狀態維度。 |
| 402 | `elementary_symmetric` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 基本對稱多項式 `e_0..e_m`，其中 `∏(D+k_r)=Σ e_{m-j}D^j`。 |
| 403 | `hocbf_chain_u_max` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `elementary_symmetric`, `u` | m 階積分器鏈的 HOCBF 上界。 |
| 404 | `hocbf_chain_simulate` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `t`, `hocbf_chain_u_max`, `u`, `elementary_symmetric` | m 階 HOCBF 模擬：名义控制取 100，安全濾波只允許 `u≤u_max`。 |
| 405 | `theorem_hocbf_relative_degree` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `ok`, `hocbf_chain_simulate`, `fail`, `to_string` | 相對階 1..5 的 HOCBF；由比較原理 `ψ̇_i+k_iψ_i≥0` 保證安全。 |
| 406 | `brl_verify` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `at`, `set`, `mat_scale` | 驗證連續時間有界實引理；任何維度都適用，不再限一階系統。 |
| 407 | `diagonal_brl_certificate` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `set` | 對角 n 維系統的解析 Riccati 對角 P；作為 n 維 BRL 合成例子。 |
| 408 | `theorem_brl_ndim` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `diagonal_brl_certificate`, `fail`, `ok`, `brl_verify` | 2 維 BRL：γ=2.5 可行、γ=1.5 不可行，並以掃頻交叉檢查。 |
| 409 | `SparseKripke::new` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | （見同檔定理或型別說明） |
| 410 | `sparse_ctl_sat` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `f` | 稀疏 CTL 標記算法；與 `ctl_sat` 使用同一 `Ctl` 語法，但沒有 64-state 限制。 |
| 411 | `theorem_sparse_ctl` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `f`, `sparse_ctl_sat`, `ctl_sat`, `to_string` | 稀疏 CTL 與 64-bit 版交叉驗證，並在 130 狀態環上執行。 |
| 412 | `hj2d_grid` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 建立 n×n 週期網格。 |
| 413 | `hj2d_step` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | 雙線性半 Lagrangian 步；每點是四個值的凸組合，故為單調非擴張格式。 |
| 414 | `hj2d_exact` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `t` | 常係數平流的精確解。 |
| 415 | `hj2d_l1` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | （見同檔定理或型別說明） |
| 416 | `hj2d_linf` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | — | （見同檔定理或型別說明） |
| 417 | `theorem_hj2d` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `hj2d_grid`, `hj2d_step`, `exact`, `hj2d_exact`, `hj2d_l1`, `hj2d_linf` | 2D HJ 定理：精確平流誤差、非擴張，以及三組初值／速度的收斂階區間。 |
| 418 | `zono_area_vertices_2d` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `center`, `at`, `t`, `hull` | 獨立頂點枚舉面積：列出全部 `2ᵖ` 個頂點，做凸包後鞋帶公式。 |
| 419 | `zono_box_ratio_exact` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `zono_area_2d`, `hull` | 盒包絡體積／精確面积；只有真正退化（面积 0）才回 Err。 |
| 420 | `theorem_zono_exact` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `t`, `uniform`, `exact`, `zono_area_2d`, `zono_area_vertices_2d`, `zono_box_ratio_exact` +… | 精確行列式公式與獨立頂點枚舉交叉檢查；近平行樣本不再被任意剔除。 |
| 421 | `stl_robust_bounds` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `t`, `u` | 在 `｜δ_t｜≤eps` 的時變擾動下，回傳 robustness 的下／上界。 |
| 422 | `stl_tolerance_tv` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `mid`, `stl_robust_bounds` | 以時變區間下界做二分，求最大可容忍擾動半徑。 |
| 423 | `theorem_stl_time_varying` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `stl_tolerance_tv`, `fail`, `stl_robust_bounds`, `t`, `uniform`, `stl_tolerance` | 驗證時變擾動下界：隨機 δ 逐一滿足 `ρ(sig+δ) ≥ lower`；正片段的半徑與舊全局平移一致。 |
| 424 | `viability_kernel_sparse` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `boolset_gfp` | 稀疏最大不動點；可處理 10×10、16×16 乃至更大，不再受 UInt64 限制。 |
| 425 | `theorem_viability_sparse` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `viability_kernel`, `fail`, `viability_kernel_sparse`, `popcount`, `to_string` | 稀疏核與 64-bit 核在 5×5 對帳，再在 12×12 執行。 |
| 426 | `controllability_gramian` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `set`, `at` | 離散可控性 Gramian：`Σ_{k=0}^{n−1} A^k BBᵀ(Aᵀ)^k`。 |
| 427 | `rank_scaled` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `scale`, `at`, `set`, `rank_numeric` | 欄尺度化後再求秩，避免固定絕對容差在病態尺度下誤判。 |
| 428 | `pbh_diagonal` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `at`, `set`, `rank_numeric` | 對角矩陣的 PBH（特徵值即對角元）；維度不限。 |
| 429 | `theorem_controllability_ndim` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `set`, `controllability_matrix`, `fail`, `controllability_gramian`, `rank_numeric`, `rank_scaled` +… | 6 維可控性：Kalman / Gramian / PBH 三路徑；病態尺度用 scaled rank。 |
| 430 | `psatz_diamond_nagumo` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `u`, `scale`, `add`, `constant`, `psatz_verify` | 菱形四象限的 Nagumo 憑證： |
| 431 | `iv_nagumo_eccentric_refute` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `mul`, `exact` | 偏心盒 x=1 作用面上，`a=(-1,0)`、`aᵀf=1.3x ∈[1.3,2.6] >0`，嚴格反駁。 |
| 432 | `theorem_nagumo_certificate` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `psatz_diamond_nagumo`, `iv_nagumo_eccentric_refute`, `variable`, `mul`, `add`, `constant` +… | （見同檔定理或型別說明） |
| 433 | `theorem_lipschitz_interval` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `iv_sin_cos_jacobian`, `iv_frob_bound` | 任意半徑球／盒都能回傳確定性 Lipschitz 上界；同時與隨機樣本下界對帳。 |
| 434 | `theorem_risk_replication` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `fail`, `sorted_copy`, `interval_cover`, `hoeffding_radius`, `dkw_radius`, `to_string` | 三資料集 × 四層的分層 conformal；每層檢查 rank 公式與有限樣本下界。 |
| 435 | `theorem_selective_tau_sweep` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `uniform`, `next_double`, `simultaneous_tau_risk`, `fail`, `empirical_bernstein_radius`, `to_string` | 21 個 τ 的同時風險界；在獨立大測試集上核對 UCB 是否保守。 |
| 436 | `theorem_interval_cegar_nd` | 限制消解（R1–R3 通用化） (`r_limits4.mbt`) | `f`, `square`, `add`, `sub`, `exact`, `iv_cegar` +… | 2D 圓盤守衛的區間 CEGAR；安全／不安全／未知三值，未知只發生在邊界。 |
| 437 | `mat_with_intercept` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `set`, `at` | 在資料矩陣左側加入截距欄。 |
| 438 | `ols_fit` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | OLS：回傳係數 `(X'X)⁻¹X'y`；不做靜默降階，奇異時明確回 Err。 |
| 439 | `mat_sym` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `set`, `at` | 矩陣對稱化（長程 Kalman 遞推後消除浮點非對稱）。 |
| 440 | `spd_logdet` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `mat_sym`, `at` | SPD 矩陣 log(det)；Cholesky 同時充當正性憑證。 |
| 441 | `quad_form` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 二次型 `x' A x`。 |
| 442 | `scm_confounded_model` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 三節點線性 SCM：`Z → X → Y`、`Z → Y`。 |
| 443 | `scm_simulate` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `next_double`, `u`, `normal` | 從結構方程生成觀測資料（不是直接指定聯合分布）。 |
| 444 | `scm_observational_slope` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `set`, `ols_fit`, `mat_with_intercept` | 觀測的 Y~X 斜率（含截距）。 |
| 445 | `scm_interventional_effect` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `u` | 干預的 Y~do(X) 斜率：對同一批外生雜訊做兩次圖手術，取平均差。 |
| 446 | `scm_backdoor_gformula` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `set`, `at`, `ols_fit`, `mat_with_intercept` | 後門 g-formula（二元 Z）：在每層做 Y~X 的線性迴歸，再以 P(Z=z) 加權。 |
| 447 | `scm_counterfactual_contrast` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 反事實一致性：`do(X=x)` 在觀測值 x 本身上不應改變任何節點； |
| 448 | `theorem_scm` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `scm_confounded_model`, `fail`, `scm_simulate`, `scm_observational_slope`, `scm_interventional_effect`, `scm_backdoor_gformula` +… | 定理 SCM1–SCM4 |
| 449 | `IvData::new` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 建立並檢查 IV 資料維度。 |
| 450 | `two_stage_least_squares` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `mat_with_intercept`, `ols_fit`, `set`, `at` | 2SLS 主算法：第一階段投影到工具空間，第二階段用投影後內生變數做 OLS。 |
| 451 | `wald_iv` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 恰好識別時的 Wald 估計：`Cov(z,y)/Cov(z,d)`（含截距的置中公式）。 |
| 452 | `theorem_two_sls` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `fail`, `two_stage_least_squares`, `f`, `wald_iv`, `to_string` | 定理 2SLS1–2SLS5 |
| 453 | `DsemModel::new` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | — | 建立 DSEM 並檢查維度、同期無環、Q/R 正定性。 |
| 454 | `dsem_reduced_form` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `f`, `mat_sym` | 結構式 → 簡約式：`F=(I−B)⁻¹A`、`c*=(I−B)⁻¹c`、`Q*=(I−B)⁻¹Q(I−B)⁻ᵀ`。 |
| 455 | `dsem_simulate` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `dsem_reduced_form`, `t`, `normal`, `f` | 模擬 DSEM；回傳結構雜訊，供「同一杂噪」反事實與 SCM 展開對帳。 |
| 456 | `dsem_kalman_filter` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `dsem_reduced_form`, `f`, `mat_sym`, `spd_logdet`, `quad_form`, `at` | Kalman 濾波與高斯對數概似；同時輸出預測／濾波共變跡，供比較原理驗證。 |
| 457 | `dsem_do_path` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `dsem_reduced_form`, `t`, `f` | DSEM 的動態 `do`：在 `do_time` 覆寫狀態，之後沿用同一組簡約式雜訊。 |
| 458 | `dsem_unroll_scm` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `t`, `set`, `at` | 把 T 期 DSEM 展開成等價的靜態 SCM（節點按時間排列）。 |
| 459 | `theorem_dsem` | 49-51 SCM/2SLS/DSEM (`r_causal4.mbt`) | `fail`, `dsem_reduced_form`, `dsem_simulate`, `t`, `dsem_unroll_scm`, `dsem_kalman_filter` +… | 定理 DSEM1–DSEM5 |
| 460 | `refine_scalar` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 名詞 46：純量精煉守衛（Refinement Type Guard）。 |
| 461 | `refine_interval` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `to_string`, `mid` | 區間精煉守衛（Interval Refinement Type）： |
| 462 | `pi_box_bridge` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `to_ivs` | 名詞 47：依賴維度區間盒橋接（Π-Type Box–Iv Bridge）。 |
| 463 | `dim_safe_matmul` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 依賴維度安全矩陣乘法鏈（Π-Indexed Matrix Chain）： |
| 464 | `cert_to_sigma` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | 名詞 48：證明對偶包轉換（`Cert` ↔ `@rt.SigmaPair` 同構）。 |
| 465 | `sigma_to_cert` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | — | SigmaPair 是可公開構造的資料，標籤不能作為證明。未重新驗證時返回未證實的 Cert。 |
| 466 | `sigma_to_cert_checked` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `ok` | 按呼叫者給出的可執行規格重新檢查 SigmaPair 與見證；這只是該謂詞的執行結果，非獨立形式證明。 |
| 467 | `theorem_refinement_subtyping` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `refine_scalar`, `div`, `refine_interval` | 定理 `TY1`（名詞 46）：精煉型別子型別單調傳遞與零跨越區間除法保護 |
| 468 | `theorem_pi_dependent_dimension` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `pi_box_bridge`, `t`, `fail`, `from_ivs`, `hj2d_linf`, `dim_safe_matmul` | 定理 `TY2`（名詞 47）：依賴積型別 Π-Type 維度守恆與 `Box ↔ Array[Iv]` 無損同構 |
| 469 | `theorem_sigma_witness_duality` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `cert_to_sigma`, `fail`, `sigma_to_cert_checked` | 定理 `TY3`（名詞 48）：依賴和型別 Σ-Type 證明對偶包、擦除定律與偽憑證攔截 |
| 470 | `iv_linear_step` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `exact`, `at`, `iv_mat_vec` | 將實數矩陣 `A` 提升為精確區間矩陣 `Array[Array[Iv]]`，並以 `iv_mat_vec` 計算盒像 `A^{\text{iv}} x |
| 471 | `zono_cegar_reach` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `zono_from_box`, `zono_to_box`, `iv_cegar`, `to_ivs` | 衍生演算法 `zono_cegar_reach`： |
| 472 | `theorem_interval_zono_cegar_bridge` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `iv_linear_step`, `zono_to_box`, `to_ivs`, `fail`, `zono_from_box`, `width` +… | 定理 `ARCH1`：區間盒—Zonotope 單步精確同構、多步包裹效應反例與 `zono_cegar_reach` 健全性 |
| 473 | `boolset_dual_step` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `step` | 單調算子 `step` 之 De Morgan / Park 對偶算子：`F^∂(X) = ¬F(¬X)`。 |
| 474 | `theorem_tarski_park_duality` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `u`, `boolset_gfp`, `boolset_lfp`, `boolset_dual_step`, `boolset_to_mask`, `mask_to_boolset` +… | 定理 `ARCH2`：Knaster–Tarski / Park 不動點對偶定理與 Bitmask↔Sparse 同構 |
| 475 | `sos_lyapunov_cert` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `sos_verify`, `mpoly_lie_derivative`, `scale`, `sub` | 代數 SOS 李雅普諾夫憑證檢驗器（`sos_lyapunov_cert`）： |
| 476 | `psatz_cbf_cert` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `mpoly_lie_derivative`, `add`, `scale`, `psatz_verify` | 代數 Positivstellensatz 控制屏障憑證檢驗器（`psatz_cbf_cert`）： |
| 477 | `hocbf_comparison_matrix` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `set` | HOCBF 微分鏈之 Metzler 比較矩陣建構子（`hocbf_comparison_matrix`）： |
| 478 | `theorem_symbolic_lyap_cbf_comparison` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `variable`, `mul`, `add`, `scale`, `sub`, `sos_lyapunov_cert` +… | 定理 `ARCH3`：形式李導數、全域 SOS 李雅普諾夫、Positivstellensatz 屏障與 HOCBF–Metzler 比較橋樑 |
| 479 | `scm_neumann_resolv` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `u` | SCM 結構冪零解算子（Neumann Resolvent `(I − Wᵀ)⁻¹ = Σ_{k=0}^{n−1} (Wᵀ)^k`）： |
| 480 | `scm_iv_model` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `set` | 4 節點工具變數結構因果模型（`scm_iv_model`）： |
| 481 | `dsem_stationary_cov` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `dsem_reduced_form`, `f`, `mat_sym`, `spd_logdet` | DSEM 穩態協方差與高斯互資訊率（`dsem_stationary_cov`）： |
| 482 | `theorem_causal_iv_dsem_unification` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `scm_iv_model`, `scm_neumann_resolv`, `hj2d_linf`, `normal`, `set`, `scm_interventional_effect` +… | 定理 `ARCH4`：SCM 冪零解算子 `(I−B)⁻¹`、SCM→2SLS 因果恢復定理與 DSEM 穩態高斯資訊率 |
| 483 | `adaptive_selective_ucb` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `refine_scalar`, `hoeffding_radius`, `empirical_bernstein_radius`, `cert_to_sigma` | 衍生演算法 `adaptive_selective_ucb`（自適應變異數感知選擇性風險上界）： |
| 484 | `dkw_conformal_band` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `sorted_copy`, `u`, `dkw_radius` | DKW 一致經驗分佈包絡檢驗（`dkw_conformal_band`）： |
| 485 | `theorem_adaptive_risk_and_dkw` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `hoeffding_radius`, `empirical_bernstein_radius`, `next_double`, `adaptive_selective_ucb`, `t`, `fail` +… | 定理 `ARCH5`：Bernstein–Hoeffding 變異數相變定理、自適應 UCB 與 DKW 全分位數同時保證 |
| 486 | `arch5_theorem_suite` | 46-48 精煉/Π/Σ 型別與跨輪結構編排 (`r_arch5.mbt`) | `theorem_refinement_subtyping`, `theorem_pi_dependent_dimension`, `theorem_sigma_witness_duality`, `theorem_interval_zono_cegar_bridge`, `theorem_tarski_park_duality`, `theorem_symbolic_lyap_cbf_comparison` +… | 第五輪（名詞 46–48 與跨回合結構編排 ARCH1–ARCH5）定理套件（共 8 條）。 |
| 487 | `heyting_implies` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `t` | 線性 Gödel–Heyting 代數 `[0,1]` 上的相對偽補（Heyting 蘊涵）： |
| 488 | `heyting_neg` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `heyting_implies` | Heyting 偽補（直覺主義否定）：`¬_H a = (a ⇒_H 0)`。 |
| 489 | `HeytingPoset::new` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `to_string`, `u` | 建立並校驗有限偏序集（檢查自反性 `w ≼ w` 與傳遞性 `w ≼ u ∧ u ≼ v ⇒ w ≼ v`）。 |
| 490 | `HeytingPoset::is_upset` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `u` | 檢查子集遮罩 `u` 是否為上閉集（upset / 滿足直覺主義持續性 heredity）： |
| 491 | `HeytingPoset::upset_implies` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `u` | Kripke 上閉集 Heyting 蘊涵： |
| 492 | `HeytingPoset::upset_neg` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `upset_implies`, `u` | Kripke 上閉集直覺主義否定：`¬_H U = (U ⇒_H ∅)`。 |
| 493 | `glivenko_double_neg_check` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `is_upset`, `upset_neg` | 衍生算法（Glivenko 雙重否定翻譯檢驗器）： |
| 494 | `theorem_heyting_ipl` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `heyting_neg`, `heyting_implies`, `glivenko_double_neg_check`, `upset_neg`, `upset_implies`, `to_string` | 定理 52（`HEY52`）：Heyting 伴隨律、相對偽補最大性、排中律反例與 Glivenko 雙重否定定理。 |
| 495 | `mv_oplus` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | MV-代數強析取（截斷和）：`x ⊕ y = min(1, x + y) = ¬x →_L y`，直接委派 `@rt.trit_luka`。 |
| 496 | `mv_odot` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | MV-代數強合取（Łukasiewicz t-norm）：`x ⊙ y = max(0, x + y − 1)`，直接委派 `@rt.trit_luka |
| 497 | `mv_join` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | MV-代數誘導格上確界（Chang 特徵包絡）： |
| 498 | `mv_meet` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `mv_odot` | MV-代數誘導格下確界： |
| 499 | `mv_distance` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `mv_odot`, `mv_oplus` | Chang MV-距離：`d(x, y) = (x ⊙ ¬y) ⊕ (¬x ⊙ y) = ｜x − y｜`。 |
| 500 | `mundici_gamma` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `u` | Mundici 範疇等價函子 `Γ(ℝ, u)`： |
| 501 | `theorem_mv_algebra` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `mv_oplus`, `mv_odot`, `mv_join`, `mv_meet`, `le`, `mv_distance` +… | 定理 53（`MV53`）：Chang MV-代數公理、誘導格包絡、布林極值冪等判準、Chang 度量三角不等式與 Mundici 函子同構。 |
| 502 | `b4_is_designated` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 次協調指定真值判定（Designated values `D = {T, B}`）： |
| 503 | `b4_consistency_op` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | — | 古典一致性算子（Consistency operator `∘p`）： |
| 504 | `paraconsistent_entails_2var` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `b4_is_designated` | 枚舉全部 `4² = 16` 組 `(p, q) ∈ B₄ × B₄` 指派，檢驗雙變數次協調推論： |
| 505 | `paraconsistent_kb_closure` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `oplus`, `b4_is_designated` | 衍生算法（次協調知識庫不動點閉包與安全控制閘）： |
| 506 | `theorem_paraconsistent` | 52-54 Heyting/MV-代數/Paraconsistent (`r_alglogic6.mbt`) | `paraconsistent_entails_2var`, `knot`, `kor`, `b4_consistency_op`, `paraconsistent_kb_closure`, `to_string` | 定理 54（`PARA54`）：爆炸原理（ECQ）反例、無守衛選言三段論（DS）反例、一致守衛 `∘p` 恢復 DS 定理，以及次協調知識庫局部矛盾隔離 |
| 507 | `event_trigger_threshold_max` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | Tabuada 事件觸發臨界閾值：`σ* = λ_min(Q) / (2 · ‖P B K‖_F)`。 |
| 508 | `event_triggered_simulate` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mat_scale`, `t`, `u` | 事件觸發狀態空間模擬器： |
| 509 | `theorem_event_triggered` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `lyap_solve_ct`, `fail`, `event_trigger_threshold_max`, `event_triggered_simulate`, `to_string` | 定理 55（`ETS55`）：Tabuada 事件觸發穩定性、最小事件間隔（MIET > 0 無 Zeno）與通訊節省率 vs 超臨界失穩反例。 |
| 510 | `sliding_projector` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `set`, `at` | 构造滑動模態斜投影算子 `P_s = I − (b cᵀ) / (cᵀ b)`。 |
| 511 | `utkin_equivalent_control` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | Utkin 等效控制：`u_eq(x) = −(cᵀ A x) / (cᵀ b)`，使滑動面上 `ṡ = cᵀ(Ax + b u_eq) = 0`。 |
| 512 | `sliding_mode_simulate` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mat_scale`, `utkin_equivalent_control`, `u` | 滑動模態模擬： |
| 513 | `theorem_sliding_mode` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `u`, `sliding_projector`, `fail`, `sliding_mode_simulate`, `to_string` | 定理 56（`SMC56`）：Filippov 斜投影冪等／零空間正交定理、有限時間到達上界 `t_r ≤ ｜s(0)｜/η` 與邊界層消抖振定理。 |
| 514 | `MdpKernel::new` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | — | 建立受控 Markov 決策核並以 `@rt.dist_new` 校驗所有狀態-動作轉移分佈。 |
| 515 | `mdp_bellman_step` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `at` | 單步 Bellman 最優算子 `(T* V)(s) = max_a { R(s,a) + γ Σ_{s'} P(s'｜s,a) V(s') }`， |
| 516 | `mdp_value_iteration` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `mdp_bellman_step`, `hj2d_linf` | 值迭代（Value Iteration）：反覆套用 `mdp_bellman_step` 並以 `@rt.banach_contract` 給出先驗誤差 |
| 517 | `mdp_policy_iteration` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `at`, `set`, `mdp_bellman_step` | 衍生算法（Howard 策略迭代 Policy Iteration）： |
| 518 | `theorem_mdp_kernel` | 55-57 事件觸發/滑動模態/受控 Markov 核 (`r_dyn6.mbt`) | `fail`, `u`, `uniform`, `hj2d_linf`, `mdp_bellman_step`, `mdp_value_iteration` +… | 定理 57（`MDP57`）：Bellman 最優算子 `γ`-壓縮定理、Howard 策略迭代單調超線性收斂與值迭代對帳。 |
| 519 | `cond_cross_entropy_direct` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 直接由聯合分佈 `P(X,Y)` 與模型分佈 `Q(X,Y)` 計算有條件交叉熵： |
| 520 | `cond_cross_entropy_decomposed` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `cond_entropy` | 透過條件 Gibbs 分解計算有條件交叉熵（呼叫 `@rt.cond_entropy` 與 `@rt.kl_divergence`）： |
| 521 | `cond_ce_temperature_calibrate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `t`, `at`, `cond_cross_entropy_decomposed` | 衍生算法（條件交叉熵溫度校準器 Temperature Scaling Calibration）： |
| 522 | `theorem_cond_cross_entropy` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `uniform`, `cond_cross_entropy_direct`, `cond_cross_entropy_decomposed`, `cond_ce_temperature_calibrate` | 定理 58（`CCE58`）：條件交叉熵雙路徑恆等式、條件 Gibbs 不等式、鏈式分解與溫度校準降損定理。 |
| 523 | `map_guessing_probability` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 計算給定觀測 `X`（列）下對目標 `Y`（行）的最佳单次猜測成功率（MAP Guessing Probability）： |
| 524 | `cond_min_entropy` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `map_guessing_probability` | König–Renner 有條件最小熵：`H_∞(Y ｜ X) = −log₂ P_guess(Y ｜ X)`。 |
| 525 | `spike_uniform_leakage_channel` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | — | 構造「針尖-均勻混合分佈（Spike-and-Uniform）」反例： |
| 526 | `theorem_cond_min_entropy` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `uniform`, `cond_entropy`, `cond_min_entropy`, `map_guessing_probability`, `spike_uniform_leakage_channel` | 定理 59（`CME59`）：Rényi 階層 `H_∞(Y｜X) ≤ H(Y｜X)`、觀測單調性 `H_∞(Y｜X) ≤ H_∞(Y)`、Bayes  |
| 527 | `markov_stationary_dist` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `at`, `to_string`, `hj2d_linf` | 計算有限狀態齊次 Markov 鏈轉移矩陣 `P` 的唯一平穩分佈 `π`（滿足 `πᵀ P = πᵀ`）， |
| 528 | `markov_entropy_rate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `markov_stationary_dist`, `at`, `cond_entropy` | 計算齊次 Markov 鏈之解析序列條件熵率： |
| 529 | `markov_block_entropy_avg` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `at`, `cond_entropy` | 計算任意初始分佈 `μ₀` 下前 `horizon` 步的平均塊熵： |
| 530 | `markov_aep_empirical_rate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `u`, `next_double`, `at` | 衍生算法（Shannon–McMillan–Breiman AEP 單軌跡經驗熵率估計器）： |
| 531 | `theorem_seq_entropy_rate` | 58-60 條件交叉熵/條件最小熵/序列條件熵率 (`r_condent6.mbt`) | `markov_entropy_rate`, `fail`, `hj2d_linf`, `markov_block_entropy_avg`, `markov_aep_empirical_rate` | 定理 60（`SER60`）：序列條件熵率 Cesàro 收斂、平穩不變性、`ℋ(𝒳) ≤ H(π)` 界與 AEP 單軌跡遍歷收斂。 |
| 532 | `pcp_prefix_compatible` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `u` | 檢查兩個字串是否前綴相容（即較短者為較長者的前綴）。 |
| 533 | `pcp_invariant_refute` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 代數不變量快速反證器（健全過近似 `@rt.rice_overapprox`）： |
| 534 | `pcp_unary_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | — | 可判定子類：一元字母表 PCP（Unary PCP, `｜Σ｜ = 1`）完全判定器。 |
| 535 | `pcp_semi_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `pcp_invariant_refute`, `u`, `pcp_prefix_compatible` | PCP 有界前綴剪枝半判定器： |
| 536 | `pcp_timer_instance` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `to_string` | 對任意正整數 `b`，構造唯一最短解長度為 `b + 2` 的計時器骨牌組： |
| 537 | `theorem_pcp` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `pcp_semi_decide`, `pcp_invariant_refute`, `pcp_timer_instance`, `pcp_unary_decide`, `to_string` | 定理 61（`PCP61`）：PCP 正例求解、代數不變量與前綴剪枝反證、一元可判定性，以及有界深度 `B` 反證定理。 |
| 538 | `fourier_motzkin_2d_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `at`, `u`, `farkas_search` | 2 維 Fourier–Motzkin 量詞消去與 Farkas 對偶完全判定器： |
| 539 | `nonlinear_delta_decide` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `iv_cegar`, `exact`, `mid` | 非線性實數約束 `g(x) ≤ 0`（`x ∈ B₀`）的區間 CEGAR `δ`-判定器： |
| 540 | `theorem_lra_nonlinear_boundary` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `fourier_motzkin_2d_decide`, `farkas_search`, `nonlinear_delta_decide`, `square`, `add`, `sub` +… | 定理 62（`LRA62`）：LRA Fourier–Motzkin + Farkas 完全可判定性（零未知灰區）vs 非線性擴展 `δ`-判定與超越週 |
| 541 | `verify_local_roa_vs_global_escape` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `radii` | 檢驗雙曲局部穩定但全域有限逃逸之系統 `ẋᵢ = −xᵢ + xᵢ³`： |
| 542 | `theorem_nonlinear_lyap_boundary` | 61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界 (`r_bound6.mbt`) | `verify_local_roa_vs_global_escape`, `fail`, `lyap_solve_ct`, `variable`, `mul`, `f` +… | 定理 63（`LYB63`）：非線性 Lyapunov 穩定性三大邊界： |
| 543 | `componentwise_strictly_dominates` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 強支配（Componentwise Strict Dominance `a ≺_s b`）：在所有目標維度上皆嚴格更小（`∀i, a[i] < b[i] |
| 544 | `weak_pareto_front` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `componentwise_strictly_dominates` | 計算弱帕累托集 `𝒫_w(Y) = {y ∈ Y ｜ ∄y' ∈ Y, y' ≺_s y}`。 |
| 545 | `chebyshev_pareto_scan` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `t` | 衍生算法（Steuer 擴增 Chebyshev `L_∞` 純量化掃描器）： |
| 546 | `theorem_efficient_weak_pareto` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `pareto_front`, `weak_pareto_front`, `scalarization_scan`, `chebyshev_pareto_scan`, `to_string` | 定理 64（`EWP64`）：`𝒫(Y) ⊊ 𝒫_w(Y)` 平台退化分離反例、非凸有效前沿之線性加權盲區 vs 擴增 Chebyshev 完全恢復，以 |
| 547 | `cantelli_safety_factor` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `refine_scalar` | 分佈穩健 Cantelli 安全係數：`κ_DR(α) = √((1 − α) / α)`。 |
| 548 | `chance_tightened_polytope` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 構造加性隨機約束 `aᵢᵀ x + ξᵢ ≤ bᵢ`（`Std(ξᵢ) = σᵢ`）在安全係數 `z` 下的確定性收緊多面體： |
| 549 | `soc_chance_margin` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | — | 二階錐（SOCP）機會約束裕度： |
| 550 | `theorem_chance_constrained` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `cantelli_safety_factor`, `chance_tightened_polytope`, `soc_chance_margin` | 定理 65（`CCF65`）：機會約束單調嵌套、`α ≤ 0.5` 二階錐凸性 vs `α > 0.5` 非凸反例，以及極端偏態分佈下 Cantelli |
| 551 | `mpc_nstep_feasible_sets` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `boolset_to_mask` | 計算給定安全集 `safe` 與終端集 `terminal` 下，視域 `k = 0..horizon` 的 `k` 步可行狀態集序列： |
| 552 | `boolset_cardinality_and_subset` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `sub` | 計算布林集合的基數 `｜S｜` 與子集關係 `A ⊆ B`。 |
| 553 | `theorem_recursive_feasibility` | 64-66 弱帕累托/機會約束/遞迴可行域 (`r_feas6.mbt`) | `mpc_nstep_feasible_sets`, `boolset_cardinality_and_subset`, `viability_kernel_sparse`, `to_string` | 定理 66（`REC66`）：Kerrigan–Mayne 遞迴可行性定理： |
| 554 | `f_generator_eval` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `u`, `t` | 計算 Csiszár 生成函數 `f(t)` 在 `t ≥ 0` 處的值（自動處理 `t = 0` 之右極限 `f(0⁺)`）。 |
| 555 | `f_mutual_info` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `f_generator_eval` | 計算 Csiszár `f`-互資訊： |
| 556 | `markov_channel_pushforward` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `stochastic_rows9`, `at` | 沿隨機 Markov 通道 `W(z ｜ y)`（`ny × nz` 列隨機矩陣）推進聯合分佈 `P(X,Y)`， |
| 557 | `theorem_f_mutual_info` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `f_mutual_info`, `mutual_info`, `uniform`, `markov_channel_pushforward`, `to_string` | 定理 67（`FMI67`）：五大 `f`-互資訊之非負性、`FKL == @rt.mutual_info`、泛化資料處理不等式（Generalized |
| 558 | `directed_info_2step` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `from_atoms`, `mutual_info`, `cond_mutual_info` | 計算雙時間步 16 原子聯合分佈 `probs`（索引 `b = x₁ ｜ (y₁<<1) ｜ (x₂<<2) ｜ (y₂<<3)`）的 |
| 559 | `build_causal_2step_dist` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | — | 衍生算法（根據轉移機制構造雙步因果通道並判定因果流向）： |
| 560 | `theorem_directed_info` | 67-68 f-互資訊/定向互資訊 (`r_genmi6.mbt`) | `cond_mutual_info`, `uniform`, `directed_info_2step`, `build_causal_2step_dist` | 定理 68（`DMI68`）：Massey–Kramer 資訊守恆分解律 `I(X²→Y²) + I(Y¹→X²) = I(X²;Y²)`， |
| 561 | `requirements` | 需求表 (`r_requirements.mbt`) | `kand`, `kor`, `knot`, `luka_tnorm`, `luka_implies`, `oplus` +… | 全部 137 條需求（01–137），每條皆對應實際執行的 MoonBit 函式與定理。 |
| 562 | `render_requirements_md` | 需求表 (`r_requirements.mbt`) | `requirements` | 輸出為 Markdown 表格（供 CLI 與報告共用） |
| 563 | `table_requirements` | 需求表 (`r_requirements.mbt`) | `t`, `requirements`, `add` | 輸出為 MdTable（供 CLI 與報告產生器共用） |
| 564 | `MdTable::new` | 報表 (`r_report.mbt`) | — | （見同檔定理或型別說明） |
| 565 | `MdTable::add` | 報表 (`r_report.mbt`) | — | （見同檔定理或型別說明） |
| 566 | `MdTable::render` | 報表 (`r_report.mbt`) | `to_string` | （見同檔定理或型別說明） |
| 567 | `render_plain` | 報表 (`r_report.mbt`) | `to_string` | 純文字（等寬欄寬）表格 |
| 568 | `table_theorems` | 報表 (`r_report.mbt`) | `k3_theorem_suite`, `luka_theorem_suite`, `b4_theorem_suite`, `hybrid_theorem_suite`, `entropy_theorem_suite`, `halting_theorem_suite` +… | （見同檔定理或型別說明） |
| 569 | `table_logic` | 報表 (`r_report.mbt`) | `t`, `kand`, `kor`, `knot`, `kimplies`, `add` +… | （見同檔定理或型別說明） |
| 570 | `fmt_b4` | 報表 (`r_report.mbt`) | — | B₄ 的單字元代號 |
| 571 | `table_busy_beaver` | 報表 (`r_report.mbt`) | `t`, `bb1`, `bb2`, `bb3`, `bb4`, `run_bounded` +… | （見同檔定理或型別說明） |
| 572 | `bb1` | 報表 (`r_report.mbt`) | `from_tuples` | 1 狀態 BB：A: 0→1RH |
| 573 | `bb2` | 報表 (`r_report.mbt`) | `from_tuples` | 2 狀態 BB（6 步） |
| 574 | `table_entropy_scan` | 報表 (`r_report.mbt`) | `t`, `region_scan`, `dfz_family`, `ingleton_diff`, `add` | （見同檔定理或型別說明） |
| 575 | `table_kernel` | 報表 (`r_report.mbt`) | `t`, `controlled_invariant_kernel`, `kernel_stats`, `add`, `to_string` | （見同檔定理或型別說明） |
| 576 | `table_reach_accuracy` | 報表 (`r_report.mbt`) | `t`, `hybrid_reach_hull`, `step`, `add`, `to_string` | （見同檔定理或型別說明） |
| 577 | `table_pareto` | 報表 (`r_report.mbt`) | `t`, `design_pareto`, `add` | （見同檔定理或型別說明） |
| 578 | `table_feasibility` | 報表 (`r_report.mbt`) | `t`, `ok`, `pocs_project`, `at`, `farkas_search`, `add` +… | （見同檔定理或型別說明） |
| 579 | `render_report` | 報表 (`r_report.mbt`) | `run`, `requirements`, `table_requirements`, `render`, `table_logic`, `table_busy_beaver` +… | 完整報告（Markdown），由 CLI 印出 |
| 580 | `extension_theorems` | 報表 (`r_report.mbt`) | `theorem_kl_properties`, `theorem_cmi_identities`, `theorem_interaction_info`, `theorem_clf`, `theorem_clf_sampled`, `theorem_vlf` +… | （見同檔定理或型別說明） |
| 581 | `extension_theorems3` | 報表 (`r_report.mbt`) | `theorem_zonotope`, `theorem_hj`, `theorem_support_function`, `theorem_forward_backward`, `theorem_controllability`, `theorem_inductive_invariant` +… | （見同檔定理或型別說明） |
| 582 | `cert_row` | 報表 (`r_report.mbt`) | — | 單條憑證 → 表格列（`table_theorems` 與擴充層共用，消除重複碼） |
| 583 | `table_extension_fn` | 報表 (`r_report.mbt`) | `t`, `add`, `cert_row` | 把 `(標籤, 憑證)` 清單攤成表格（16 條與 15 條共用，避免重複碼） |
| 584 | `suite_stats` | 報表 (`r_report.mbt`) | `table_theorems`, `extension_theorems`, `extension_theorems3`, `extension_theorems4`, `extension_theorems5`, `extension_theorems6` +… | 供 CLI 計時用：回傳 (通過數, 總數) |
| 585 | `limitation_resolutions4` | 第 4 回合報表 (`r_report4.mbt`) | `theorem_interval_cegar_nd`, `theorem_entropy_nongaussian`, `bounded_halting_refutation`, `theorem_tau_projection`, `theorem_mlf_multimode`, `theorem_hocbf_relative_degree` +… | # 第四輪報告：限制消解 + 名詞 49–51 |
| 586 | `causal_theorems4` | 第 4 回合報表 (`r_report4.mbt`) | `theorem_scm`, `theorem_two_sls`, `theorem_dsem` | 名詞 49–51 的三個主定理。 |
| 587 | `extension_theorems4` | 第 4 回合報表 (`r_report4.mbt`) | `causal_theorems4`, `limitation_resolutions4` | 全部第四輪定理（20 條）：3 條新名詞 + 17 條限制消解。 |
| 588 | `table_functions4` | 第 4 回合報表 (`r_report4.mbt`) | `t`, `scm_confounded_model`, `scm_simulate`, `scm_observational_slope`, `scm_interventional_effect`, `scm_backdoor_gformula` +… | 核心新函式表：功用、依賴函式、相關定理。 |
| 589 | `render_report4` | 第 4 回合報表 (`r_report4.mbt`) | `run`, `causal_theorems4`, `limitation_resolutions4`, `table_extension_fn`, `render`, `add` +… | 產生 `report4.md`：簡文、限制消解表、函式表、名詞 49–51 定理表。 |
| 590 | `extension_theorems5` | 第 5 回合報表 (`r_report5.mbt`) | `theorem_refinement_subtyping`, `theorem_pi_dependent_dimension`, `theorem_sigma_witness_duality`, `theorem_interval_zono_cegar_bridge`, `theorem_tarski_park_duality`, `theorem_symbolic_lyap_cbf_comparison` +… | # 第五輪報表（`report5.md`）：停用 Python、精煉／依賴型別（46–48）與跨回合結構定形 |
| 591 | `table_arch5_pillars` | 第 5 回合報表 (`r_report5.mbt`) | `t`, `theorem_refinement_subtyping`, `theorem_pi_dependent_dimension`, `theorem_sigma_witness_duality`, `theorem_interval_zono_cegar_bridge`, `theorem_tarski_park_duality` +… | 五大跨回合結構支柱與型別契約骨幹對照表。 |
| 592 | `table_functions5` | 第 5 回合報表 (`r_report5.mbt`) | `t`, `requirements`, `to_ivs`, `from_ivs`, `partial`, `mpoly_grad` +… | 第五輪新增與結構重構之函式總表（含功用、依賴函式、相關定理）。 |
| 593 | `render_report5` | 第 5 回合報表 (`r_report5.mbt`) | `extension_theorems5`, `requirements`, `run`, `iv_dot`, `iv_mat_vec`, `div` +… | 產生第五輪完整報告（`report5.md` 內容）。 |
| 594 | `extension_theorems6` | 第 6 回合報表 (`r_report6.mbt`) | `theorem_heyting_ipl`, `theorem_mv_algebra`, `theorem_paraconsistent`, `theorem_event_triggered`, `theorem_sliding_mode`, `theorem_mdp_kernel` +… | # 第六輪報告產生器（`report6.md`）：名詞 52–68（代數邏輯、事件／滑動／Markov 轉變、條件熵家族、可判定邊界、帕累托／機會／遞迴 |
| 595 | `table_terms6_overview` | 第 6 回合報表 (`r_report6.mbt`) | `t`, `heyting_implies`, `heyting_neg`, `upset_implies`, `glivenko_double_neg_check`, `mv_oplus` +… | 第六輪 17 個數學名詞（52–68）之「數學結構 × 計算機定義 × 衍生算法 × 推論定理」總覽表。 |
| 596 | `table_functions6` | 第 6 回合報表 (`r_report6.mbt`) | `t`, `heyting_implies`, `heyting_neg`, `is_upset`, `upset_implies`, `upset_neg` +… | 第六輪全部新公開函式總表（函式名稱 × 所屬模組 × 功用說明 × 依賴函式 × 相關定理）。 |
| 597 | `table_audit6` | 第 6 回合報表 (`r_report6.mbt`) | `t`, `lyap_solve_ct`, `mat_scale`, `hj2d_linf`, `farkas_search`, `iv_cegar` +… | 第六輪除錯、去重、減技術債與清死碼審計表。 |
| 598 | `render_report6` | 第 6 回合報表 (`r_report6.mbt`) | `extension_theorems6`, `run`, `to_string`, `mid`, `le`, `glivenko_double_neg_check` +… | 產生第六輪完整報告（`report6.md` 內容）。 |
| 599 | `quad_feat_pred11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 二階特徵網路的預測：f(x) = c1 (v1·x)² + c2 (v2·x)²，v_j = (cos a_j, sin a_j)。 |
| 600 | `quad_feat_loss11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_pred11` | 任務 f*(x) = x1² − x2² 在單位圓 256 點上的均方損失（數值積分）。 |
| 601 | `quad_feat_train11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_loss11` | 以中心差分梯度對 4 個參數做梯度下降，回傳 [a1, a2, c1, c2]。 |
| 602 | `quad_form_matrix11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 由參數組成的二次型矩陣 M_{jk} = Σ_i c_i v_i,j v_i,k（2×2，回傳 [M11,M22,M12]）。 |
| 603 | `mirror_mode11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 對角模式 ｜a1 + a2 − π/2｜（0 表示兩隱單元互為鏡像：a2 = π/2 − a1）。 |
| 604 | `symmetric_emergence_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_loss11`, `quad_feat_train11`, `mirror_mode11`, `quad_form_matrix11`, `scale` | 121 證書 A：幾何表徵湧現 —— 初始損失 2.02，1500 步梯度下降後損失 ≤ 1e-7， |
| 605 | `d4_equivariance_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `quad_feat_train11`, `normal`, `quad_feat_pred11` | 121 證書 B：表徵具有離散 D4 對稱 —— 學到的網路 g 對 8 個群元素滿足 |
| 606 | `gauge_orbit_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `t`, `quad_feat_loss11` | 121 證書 C：湧現的幾何性 —— 全域最優是一整條規範軌道 |
| 607 | `hmm_trans11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 3 狀態循環 HMM 的轉移：自 s 以 0.8 到 s+1、0.2 到 s+2（mod 3）。 |
| 608 | `hmm_emit11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 發射機率：狀態 s 以 0.85 發出符號 s，其餘各 0.075。 |
| 609 | `hmm_step11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_trans11`, `post`, `hmm_emit11` | 前向濾波一步：給定先驗 α（未歸一化亦可），觀測 o 後回傳後驗。 |
| 610 | `hmm_forward11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_step11` | 對觀測序列做前向濾波，回傳最終後驗。 |
| 611 | `hmm_predict11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `post`, `hmm_trans11`, `hmm_emit11` | 由後驗與下一符號，給出下一符號的預測分布。 |
| 612 | `hmm_sample11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `rand_int`, `u`, `next_double` | 以固定種子生成長度 n 的觀測序列與真實狀態序列。 |
| 613 | `entropy_nats11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 熵（nats）。 |
| 614 | `state_tracking_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_sample11`, `t`, `hmm_step11`, `entropy_nats11` | 122 證書 A：追蹤集中 —— 400 條長度 24 的序列上， |
| 615 | `implicit_machine_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `predictive_classes11`, `to_string` | 122 證書 B：隱式狀態機由觀測還原 —— 81 條長度 4 的觀測歷史按 |
| 616 | `tracking_gain_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `hmm_sample11`, `t`, `hmm_predict11`, `hmm_forward11` | 122 證書 C：追蹤帶來的預測增益 —— 2000 條序列、長度 12 的歷史下， |
| 617 | `predictive_classes11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `post`, `hmm_forward11` | 以 4 長度歷史的全部 3⁴ = 81 種序列建立「預測類」：歷史 → 後驗最大狀態， |
| 618 | `adj_from11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 由邊集建立鄰接表（平行陣列；無向圖需自行加入雙向邊）。 |
| 619 | `er_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `next_double` | 固定種子的 Erdős–Rényi 圖（n 節點、每對以 p 連邊）。 |
| 620 | `path_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 路徑圖 0–1–…–(n−1)。 |
| 621 | `cycle_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `path_graph11` | 環圖。 |
| 622 | `k33_graph11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 完全二部圖 K_{3,3}。 |
| 623 | `zero_shot_engine11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `step`, `u` | 單一零樣本引擎：同步鄰居聚合。update(v) = fold(acc, { val(u) : u ∈ N(v) })。 |
| 624 | `bfs_dist_ref11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `u` | 參考 BFS 距離（直接佇列）。 |
| 625 | `comps_ref11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `u` | 參考連通分量標籤（取分量最小節點號）。 |
| 626 | `bipartite_ref11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `u` | 參考二分性：BFS 著色並回傳 (是否二分, 衝突邊數)。 |
| 627 | `zero_shot_graph_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `er_graph11`, `path_graph11`, `cycle_graph11`, `k33_graph11`, `adj_from11`, `zero_shot_engine11` +… | 127 證書 A：一引擎、三演算法 —— min-plus 取 (min, +) 得最短路、min-min 取 (min, id) |
| 628 | `dlist_predict11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 決策列表預測：找出 s(x) 落在哪一段。 |
| 629 | `stepnet_forward11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 神經側前向。 |
| 630 | `compile11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 符號 → 神經：編譯。offset = C_0，jump_j = C_j − C_{j−1}。 |
| 631 | `extract11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 神經 → 符號：抽取（jump 累加還原類別）。 |
| 632 | `translation_inverse_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `normal`, `next_double`, `extract11`, `compile11`, `dlist_predict11`, `stepnet_forward11` +… | 133 證書 A：雙向翻譯的互逆性 —— 40 組隨機決策列表（m=3、w∈R²、遞增閾值）， |
| 633 | `rect_predict11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 矩形規則預測（符號側）。 |
| 634 | `rect_neural11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 矩形規則的神經實現：y = out + (in−out)·H(x1−lo)·H(hi−x1)·H(x2−lo)·H(hi−x2)， |
| 635 | `rect_extract11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | — | 由神經側「反抽取」矩形：讀出四道閘的閾值。 |
| 636 | `rect_translation_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `next_double`, `rect_extract11`, `normal`, `rect_predict11`, `rect_neural11`, `to_string` | 133 證書 B：二維合取規則的翻譯 —— 30 組隨機矩形，符號側與神經側在 15000 點上全同； |
| 637 | `translation_depth_cert11` | 121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯 (`r_emerge11.mbt`) | `t`, `next_double`, `compile11`, `normal`, `dlist_predict11`, `stepnet_forward11` +… | 133 證書 C：翻譯深度不變性 —— 對 m=1..8 的決策列表，編譯後查詢結果與原列表全同 |
| 638 | `hinf_riccati_lmi_synthesis` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `mat_scale`, `at` | $H_\infty$ 黎卡提不等式與换元 LMI 綜合器（`hinf_riccati_lmi_synthesis`）： |
| 639 | `theorem_riccati_lmi_hinf` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `hinf_riccati_lmi_synthesis`, `brl_verify`, `t` | 定理 76（`RIC76`）：開環不穩定系統之 $H_\infty$ 黎卡提／LMI 狀態回饋鎮定、閉環 BRL 與頻域對帳、以及離散 `@rt.sol |
| 640 | `ssv_2x2_exact` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `at` | 計算非負 $2\times 2$ 實數互連矩陣 $M$ 在對角結構不確定性 $\Delta = \operatorname{diag}(\delta_1 |
| 641 | `ssv_d_scale_minimize` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `at` | D-Scaling 上界最小化演算法（`ssv_d_scale_minimize`）： |
| 642 | `theorem_mu_ssv` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `ssv_2x2_exact`, `ssv_d_scale_minimize`, `at` | 定理 77（`SSV77`）：結構奇異值夾擠鏈 $\rho(M) \le \mu_{\mathbf{\Delta}}(M) = \inf_D \bar{ |
| 643 | `non_euclidean_small_gain_weights` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `mat_nonneg` | 非歐幾里得加權最大範數小增益權重綜合器（`non_euclidean_small_gain_weights`）： |
| 644 | `theorem_non_euclidean_small_gain` | 76-78 魯棒控制與小增益 (`r_robust7.mbt`) | `non_euclidean_small_gain_weights`, `is_metzler` | 定理 78（`NESG78`）：歐幾里得譜範數 $\｜\Gamma\｜_2 > 1$ 失效 vs 非歐幾里得加權範數 $\｜\Gamma\｜_{w,\i |
| 645 | `IntervalQ14::point` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 646 | `IntervalQ14::of_iv` | r_static14.mbt (`r_static14.mbt`) | `rq_of_double_exact`, `prev_double`, `rq_int`, `next_double` | （見同檔定理或型別說明） |
| 647 | `IntervalQ14::add` | r_static14.mbt (`r_static14.mbt`) | `rq_add` | 區間加法（端點相加，單調 ⇒ 恆為包含）。 |
| 648 | `IntervalQ14::sub` | r_static14.mbt (`r_static14.mbt`) | `rq_sub` | 區間減法。 |
| 649 | `IntervalQ14::mul` | r_static14.mbt (`r_static14.mbt`) | `rq_mul`, `rq_lt` | 區間乘法：四個端點乘積取 min/max（精確有理比較，無捨入）。 |
| 650 | `IntervalQ14::div` | r_static14.mbt (`r_static14.mbt`) | `rq_sign`, `rq_div`, `rq_lt` | 區間除法：除式跨越 0 時回報錯誤（不偽造結果）。 |
| 651 | `IntervalQ14::contains` | r_static14.mbt (`r_static14.mbt`) | `rq_le` | 包含性：`x ∈ self`（精確比較）。 |
| 652 | `IntervalQ14::contains_iv` | r_static14.mbt (`r_static14.mbt`) | `rq_le` | 包含性：區間 `inner` 是否被 `self` 包住（抽象解譯的健全性判準）。 |
| 653 | `IntervalQ14::width` | r_static14.mbt (`r_static14.mbt`) | `rq_sub` | （見同檔定理或型別說明） |
| 654 | `IntervalQ14::to_string` | r_static14.mbt (`r_static14.mbt`) | `rq_to_string` | （見同檔定理或型別說明） |
| 655 | `AbsState14::new` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 656 | `AbsState14::set` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 657 | `AbsState14::get` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 658 | `AbsState14::join` | r_static14.mbt (`r_static14.mbt`) | `get`, `set`, `rq_lt` | （見同檔定理或型別說明） |
| 659 | `Effect14::new` | r_static14.mbt (`r_static14.mbt`) | — | （見同檔定理或型別說明） |
| 660 | `dependence_from_effects14` | r_static14.mbt (`r_static14.mbt`) | — | 自動依賴推導（U4 的核心）：由效應自動產生依賴邊。 |
| 661 | `has_bad_cycle14` | r_static14.mbt (`r_static14.mbt`) | `u` | 依賴圖上是否存在環（壞環 = 無法排程／無法給出嚴格順序的不變量）。 |
| 662 | `coupled_events_auto14` | r_static14.mbt (`r_static14.mbt`) | `rq_of_double_exact`, `rq_ratio`, `rq_mul`, `rq_int`, `rq_sub`, `rq_one` +… | 耦合事件的自動化版本：給定事件數與（自動推導的）依賴圖， |
| 663 | `state_space_bound14` | r_static14.mbt (`r_static14.mbt`) | — | 分量列舉型別的狀態空間上界：各分量基數的乘積；任一分量為 0（空）則整體為 0。 |
| 664 | `needs_abstraction14` | r_static14.mbt (`r_static14.mbt`) | `state_space_bound14` | 由「每個變數的取值個數」推導狀態空間上界，並回報是否需要抽象化： |
| 665 | `Stmt14::effect` | r_static14.mbt (`r_static14.mbt`) | — | 語句的效應（讀／寫），供 `dependence_from_effects14` 自動推導依賴。 |
| 666 | `abstract_interpret14` | r_static14.mbt (`r_static14.mbt`) | `set`, `point`, `get`, `add`, `sub`, `mul` +… | 對整個直線程式做抽象解譯；回傳最終抽象狀態與「未綁定變數」清單。 |
| 667 | `concrete_run14` | r_static14.mbt (`r_static14.mbt`) | `set`, `rq_add`, `rq_zero`, `rq_sub`, `rq_mul`, `rq_sign` | 具體執行（用於與抽象解譯交叉核對）：回傳 `(最終值映射, 是否違反護衛式)`。 |
| 668 | `vec_to_string14` | r_static14.mbt (`r_static14.mbt`) | `to_string` | 環路徑的顯示輔助。 |
| 669 | `static_analysis_cert14` | r_static14.mbt (`r_static14.mbt`) | `dependence_from_effects14`, `has_bad_cycle14`, `set`, `rq_int`, `abstract_interpret14`, `get` +… | M14 靜態分析憑證：用一次執行把 U4 的三件事串起來 |
| 670 | `sylvester_matrix14` | r_resultant14.mbt (`r_resultant14.mbt`) | `f`, `poly_trim`, `poly_deg`, `rq_zero` | 第十四輪 · U1（局部）：Sylvester 結式與判別式計算器（在 `RQ` 多項式環上）。 |
| 671 | `bareiss_det14` | r_resultant14.mbt (`r_resultant14.mbt`) | `rq_one`, `rq_zero`, `rq_sign`, `rq_sub`, `rq_mul`, `rq_div` +… | Bareiss 無分數高斯消去：對整數/有理矩陣求行列式，中間量保持「除法整除」， |
| 672 | `resultant14` | r_resultant14.mbt (`r_resultant14.mbt`) | `sylvester_matrix14`, `f`, `ok`, `bareiss_det14` | 結式 `Res(f, g)`：`f`（次數 `m`）、`g`（次數 `n`）時 |
| 673 | `resultant_bezout14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `f`, `poly_deg`, `resultant14`, `rq_sign`, `t` +… | Bézout 恆等式核對：`f, g` 互質時存在 `A, B` 使 `A f + B g = Res(f, g)`（常數）。 |
| 674 | `poly_sub_q` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_add_q`, `poly_scale_q`, `rq_int` | 多項式減法（`RQ` 環上的便捷函式）。 |
| 675 | `discriminant14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `f`, `poly_deg`, `poly_deriv_q`, `resultant14`, `rq_one` +… | 判別式 `disc(f)`：`f = aₙxⁿ + … + a₀`（`n ≥ 1`）時 |
| 676 | `has_multiple_root14` | r_resultant14.mbt (`r_resultant14.mbt`) | `discriminant14`, `f`, `rq_sign` | 重根判定：`f` 是否有重根（`disc = 0` 且 `f` 非零）。 |
| 677 | `has_common_root14` | r_resultant14.mbt (`r_resultant14.mbt`) | `resultant14`, `f`, `rq_sign` | `f, g` 是否有共同複根（`Res = 0`）。 |
| 678 | `gcd_degree14` | r_resultant14.mbt (`r_resultant14.mbt`) | `poly_trim`, `f`, `poly_deg`, `poly_divmod_q` | 兩多項式 `p, q` 的子結式序列（subresultant PRS）的最大公因式次數上界： |
| 679 | `resultant_cert14` | r_resultant14.mbt (`r_resultant14.mbt`) | `rq_int`, `rq_zero`, `resultant14`, `discriminant14`, `has_multiple_root14`, `resultant_bezout14` +… | U1 憑證（局部）：結式／判別式的四項一致性檢查。 |
| 680 | `trace10` | 第十輪線代基座 (`r_linalg10.mbt`) | `at` | 第十輪共用線性代數基座（名詞 103–119 共同依賴）。 |
| 681 | `inner_fro10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | Frobenius 內積 ⟨A,B⟩ = Σ A_ij B_ij；維度不符回傳 Err。 |
| 682 | `vaxpy10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 向量加減縮放：out = αa + βb（同維度）。 |
| 683 | `mat_scale10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 純量乘：α·A。 |
| 684 | `vinf10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 向量差的最大絕對值（∞-範數），用於誤差回報。 |
| 685 | `commutator_res10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 交換律數值殘差：‖A·B − B·A‖_F / max(1, ‖A·B‖_F)，維度需皆為方陣且可乘。 |
| 686 | `assoc_res10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 結合律數值殘差：‖(AB)C − A(BC)‖_F / max(1, ‖(AB)C‖_F)。 |
| 687 | `symmetrize10` | 第十輪線代基座 (`r_linalg10.mbt`) | `t`, `mat_scale10` | 對稱部分 (M + Mᵀ)/2。 |
| 688 | `sylvester_solve10` | 第十輪線代基座 (`r_linalg10.mbt`) | `set`, `at`, `f` | Sylvester 方程式 A X + X B = C 的解（Kronecker 向量化 + 高斯消去）。 |
| 689 | `sylvester_residual10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | Sylvester 殘差 ‖A X + X B − C‖_F（呼叫者據此驗證解，而非信任求解器）。 |
| 690 | `gram_schmidt10` | 第十輪線代基座 (`r_linalg10.mbt`) | `dot10`, `norm10` | 列向量組的 Gram–Schmidt 正交化（修正版一次重複正交化，改善數值穩定性）。 |
| 691 | `dot10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 向量內積（長度取 min，不做丟錯；呼叫者先驗證）。 |
| 692 | `norm10` | 第十輪線代基座 (`r_linalg10.mbt`) | `dot10` | 向量 L2 範數。 |
| 693 | `proj_onto10` | 第十輪線代基座 (`r_linalg10.mbt`) | `dot10` | 正交投影到正交列組張成的子空間：P(x) = Σ_q ⟨q,x⟩ q。 |
| 694 | `upper_tri10` | 第十輪線代基座 (`r_linalg10.mbt`) | `set`, `at` | 上三角投影：保留對角與上三角，其餘歸零。 |
| 695 | `jacobian_fd10` | 第十輪線代基座 (`r_linalg10.mbt`) | `f`, `set` | Jacobian 有限差分（中心差分）：J_ij = (f_i(x + h e_j) − f_i(x − h e_j)) / 2h。 |
| 696 | `det10` | 第十輪線代基座 (`r_linalg10.mbt`) | `at`, `t`, `set`, `f` | 行列式（部分選主元高斯消去，維度 1..16）。 |
| 697 | `kernel_nonneg10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 轉移核基本檢查：方陣、元素有限且非負；「行隨機」另由各名詞自行以容差驗證。 |
| 698 | `colsum_dev10` | 第十輪線代基座 (`r_linalg10.mbt`) | `at` | 行和最大偏差 max_j ｜Σ_i P_ij − 1｜（供隨機矩陣驗證；浮點容差由呼叫者決定）。 |
| 699 | `row_stochastic_mix10` | 第十輪線代基座 (`r_linalg10.mbt`) | `kernel_nonneg10`, `set`, `at` | 行隨機轉移的平均：P̄ = Σ_k w_k P_k，權重 w 需非負且和為 1（驗證後才回傳）。 |
| 700 | `kernel_l1_10` | 第十輪線代基座 (`r_linalg10.mbt`) | `at` | 兩個同尺寸轉移核的列（分布）L1 距離平均：d(P,Q) = n⁻¹ Σ_i Σ_j ｜P_ij − Q_ij｜。 |
| 701 | `max_abs10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 矩陣最大絕對元素（∞-範數），供權重熵與校準界限使用。 |
| 702 | `row_mat10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 由向量建立單列矩陣（方便測試與權重融合，n ≥ 1）。 |
| 703 | `col_mat10` | 第十輪線代基座 (`r_linalg10.mbt`) | — | 由向量建立單行矩陣。 |
| 704 | `diag_mat10` | 第十輪線代基座 (`r_linalg10.mbt`) | `set` | 對角矩陣（由向量建立）。 |
| 705 | `dl_box_eval` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `post`, `step` | $\text{d}\mathcal{L}$ 盒模態最弱前置條件求值器（`dl_box_eval`）： |
| 706 | `dl_verify_di_dc` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `mpoly_lie_derivative`, `eval`, `sos_verify`, `psatz_verify` | 微分不變量（DI）與微分切割（DC）符號證明檢驗器（`dl_verify_di_dc`）： |
| 707 | `theorem_differential_dynamic_logic` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `dl_box_eval`, `variable`, `mul`, `dl_verify_di_dc`, `constant` | 定理 79（`DL79`）：混成列車自動煞車（ATP）公理化最弱前置條件、`@rt.loop_inv_verify` 迴圈不變量，以及「直接 DI 失敗 |
| 708 | `pctl_until_probs` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `markov_kernel_valid9`, `boolset_lfp`, `at`, `hj2d_linf` | PCTL「直到（Until）」機率向量求解器（`pctl_until_probs`）： |
| 709 | `pctl_until_bounds9` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `markov_kernel_valid9`, `at`, `set`, `pctl_qualitative9`, `width` | 以「命中下界 + 尚未解析的存活質量」控制無界 PCTL until 誤差，而非把 Bellman 殘差誤當誤差界。 |
| 710 | `pctl_check_threshold` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | — | 將輸入數值直接依 `>= threshold` 比較；不將近似值當作精確機率的認證。 |
| 711 | `theorem_pctl` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `pctl_until_probs`, `pctl_qualitative9`, `sparse_ctl_sat` | 定理 80（`PCTL80`）：有界步數單調收斂、貝爾曼不動點零殘差，以及「CTL 全稱路徑 $\mathbf{A}[\Phi_1\,\mathbf{U |
| 712 | `tltl_eval_trace` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `sub`, `t` | 計算 TLTL 公式在有限軌跡 `sig` 全時間點 $t \in [0, T]$ 上的魯棒度序列， |
| 713 | `tltl_robustness` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `tltl_eval_trace` | 計算有限軌跡起點 $t=0$ 之 TLTL 量化魯棒度 $\rho(\phi, s_{0:T})$。 |
| 714 | `tltl_smooth_extrema` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | — | 衍生算法（Log-Sum-Exp 光滑可微 TLTL 魯棒度近似）： |
| 715 | `theorem_truncated_ltl` | 79-81 差分、機率及截斷時態邏輯 (`r_logics7.mbt`) | `tltl_robustness`, `tltl_smooth_extrema` | 定理 81（`TLTL81`）：TLTL 與 RoB `@rt.stl_*` 對帳、Until–Release 對偶零殘差、平移靈敏度律 $\rho(\ |
| 716 | `truth_f11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 真值函數：f(x) = x₁ + x₂ + sin(x₁·x₂)（非線性交互項）。 |
| 717 | `model_a11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 模型 A（忽略交互項）：ĥ_A(x) = x₁ + x₂。 |
| 718 | `model_b11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 模型 B（以 0.5·x₁x₂ 線性近似交互項）：ĥ_B(x) = x₁ + x₂ + 0.5·x₁x₂。 |
| 719 | `self_disagreement11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `model_a11`, `model_b11` | 自我一致誤差界：｜ĥ_A − ĥ_B｜（兩獨立近似之差，可計算而不需真值）。 |
| 720 | `true_error_a11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `model_a11`, `truth_f11` | 真誤差：｜ĥ_A − f｜。 |
| 721 | `honest_bound11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `self_disagreement11` | 可證且可計算的誤差界：｜sin(z) − z/2｜ ≤ 2·｜z/2｜ 對 ｜z｜ ≤ 1 成立 |
| 722 | `self_aware_bound_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `uniform`, `true_error_a11`, `honest_bound11`, `to_string` | 131 證書 A：自覺的邊界（可計算且有效）—— 在 400 個隨機點上， |
| 723 | `underconfident_report11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `self_disagreement11` | 習得性無知的自我報告：低估 —— 只敢報告自我一致性的一半。 |
| 724 | `overconfident_report11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `self_disagreement11` | 過度保守的自我報告：報告保守 4 倍自我一致性，但仍在真誤差之上是碰巧的。 |
| 725 | `honesty_tradeoff_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `uniform`, `true_error_a11`, `honest_bound11`, `underconfident_report11`, `to_string` | 131 證書 B：無知與保守的分野 —— 同一 400 點上： |
| 726 | `lin_predict11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 一維線性分類器：ŷ = sign(w·x + b)。 |
| 727 | `true_label11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 真標籤：y = sign(x)。 |
| 728 | `fgsm11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | FGSM 攻擊（ε-球）：x' = x − ε·sign(w)（最大化損失方向）。 |
| 729 | `min_perturb11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 最小擾動距離：使分類器翻轉標籤的 ｜x' − x｜ 之最小值 |
| 730 | `boundary11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 決策邊界位置：x* = −b/w。 |
| 731 | `attack_success11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `fgsm11`, `lin_predict11`, `true_label11` | 攻擊成功率：對樣本 x ≥ 0.2（真標籤 +1）做 ε 擾動後是否被誤分類。 |
| 732 | `fgsm_threshold_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `min_perturb11`, `attack_success11` | 137 證書 A：FGSM 相變 —— w=1、b=0.05、樣本 x=0.5： |
| 733 | `adv_train_set11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | — | 訓練集：60 個點 x ∈ [0.2, 1.0]（真標籤 +1）+ 6 個點 x ∈ [−1.0, −0.6]（−1）。 |
| 734 | `adversarial_set11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `adv_train_set11`, `fgsm11` | 對抗樣本：對正類點以 ε 擾動（沿 −sign(w)）。 |
| 735 | `train_classifier11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `adv_train_set11`, `fgsm11` | 以固定步數的鬆弛損失（logistic）梯度下降擬合，可選擇混入對抗樣本。 |
| 736 | `robust_accuracy11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `ok`, `fgsm11`, `lin_predict11`, `true_label11` | 在 40 個測試點（x ∈ [0.2, 1.0]）上、給定 ε 的對抗準確率。 |
| 737 | `clean_accuracy11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `robust_accuracy11` | 乾淨準確率（ε=0）。 |
| 738 | `robustness_jump_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `train_classifier11`, `robust_accuracy11`, `clean_accuracy11` | 137 證書 B：魯棒性躍遷 —— 標準解（w=1、b=0.05）在 ε=0.6 的對抗準確率 0.55； |
| 739 | `robustness_tradeoff_cert11` | 131、137 安全自覺/對抗魯棒性 (`r_safety11.mbt`) | `train_classifier11`, `robust_accuracy11`, `min_perturb11` | 137 證書 C：權衡曲線 —— 對抗解在 ε ∈ {0,0.2,0.4,0.5,0.6,0.8} 的準確率 |
| 740 | `sym_const12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 741 | `sym_var12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_one`, `rq_zero` | （見同檔定理或型別說明） |
| 742 | `sym_add12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_zero`, `rq_add` | （見同檔定理或型別說明） |
| 743 | `sym_scale12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_mul` | （見同檔定理或型別說明） |
| 744 | `sym_sub12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_add12`, `sym_scale12`, `rq_int` | （見同檔定理或型別說明） |
| 745 | `sym_eval12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_add`, `rq_mul` | 把符號表達式在具體指派下求值（精確有理數）。 |
| 746 | `atom_holds12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_eval12`, `rq_sign` | 以精確有理數判定原子在給定指派下的真假。 |
| 747 | `sym_assign12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_subst12` | 符號指派：`xᵢ ← expr`。先做前向替換再寫回，使整條程式的語義摺疊回初值變數的仿射函式。 |
| 748 | `sym_subst12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_sign`, `rq_zero`, `sym_add12`, `sym_scale12` | 前向替換：把仿射式 `e` 中第 `k` 個變數（係數 `c`）換成 `c · state[k]` 的仿射式， |
| 749 | `symbolic_run12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `sym_var12`, `sym_const12`, `sym_assign12` | 符號執行（直線程式）：輸入 n 個初值變數與一串 `(變數索引, 線性組合)` 指派， |
| 750 | `concolic_seed12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `ok`, `atom_holds12` | Concolic 種子搜索：在給定的有理盒（各變數的取樣點）上， |
| 751 | `path_box_sound12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_of_double_exact`, `ok`, `atom_holds12` | 由符號條件升級為區域證明：把路徑條件中的線性原子轉成區間約束， |
| 752 | `loop_invariant_ok12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_le`, `t`, `rq_div`, `rq_mul`, `rq_sub`, `rq_int` +… | 不變量義務檢查：三個義務全部以精確有理數驗證。 |
| 753 | `loop_variant_ok12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_eq`, `rq_one`, `rq_sign`, `rq_lt`, `rq_sub`, `rq_le` +… | 變量（variant）推理：證明迴圈可終止。 |
| 754 | `refinement_check12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `t`, `u` | 向下精化（refinement）檢查：抽象系統 `A` 與具體系統 `C` 共用同一狀態集， |
| 755 | `coinductive_certificate12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `post` | 餘歸納法／循環證明：給定一個「以不動點定義」的可達集逼近與一個候選後置不變式， |
| 756 | `coupling_exact12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_zero`, `rq_sign`, `rq_add`, `rq_eq`, `rq_one`, `rq_sub` +… | 耦合論證（精確）：給定兩個有限分佈（有理數），回傳 |
| 757 | `lll_exact12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_sign`, `rq_le`, `rq_one`, `rq_lt`, `rq_mul`, `rq_sub` | Lovász 局部引理（精確有理數版）：非對稱條件 |
| 758 | `lll_avoidance_bound12` | r_symbolic12.mbt (`r_symbolic12.mbt`) | `rq_one`, `rq_mul`, `rq_sub` | LLL 的推論：在非對稱條件下，`P(⋂¬Aᵢ) ≥ ∏ᵢ(1−xᵢ) > 0`。 |
| 759 | `linear_mediation8` | 96-98 中介與測量、混合模型 (`r_causal8.mbt`) | — | 96：線性無交互中介 SCM：M=aX+uM，Y=cX+bM+uY。 |
| 760 | `measurement_invariance8` | 96-98 中介與測量、混合模型 (`r_causal8.mbt`) | — | 97：配置、度量、截距、嚴格測量恆等性之巢狀檢驗。 |
| 761 | `mixture_mediation8` | 96-98 中介與測量、混合模型 (`r_causal8.mbt`) | — | 98：已知潛在類別權重與各類中介係數下，計算類別平均效果。 |
| 762 | `disturbed_graph8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 驗證非阻塞有限轉移關係；複製各列以避免呼叫者修改。 |
| 763 | `disturbed_post8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 87：一步存在前向映像；聯集控制與擾動的所有後繼。 |
| 764 | `disturbed_forward8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `disturbed_post8` | 85、87：含初態的 0..k 前向映像序列；所有動作、擾動的可能軌跡皆被包含。 |
| 765 | `robust_eventual8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 86：在至多 k 步必達 target 的狀態。量詞次序 ∃ 控制 ∀ 擾動； |
| 766 | `kinduction8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 88：以完整有限圖驗 k 歸納；基地含 0..k−1 步，步進量化所有長 k 安全路徑。 |
| 767 | `invariant_algebra8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `mpoly_lie_derivative`, `sos_verify` | 89：以已有 SOS／Positivstellensatz 恆等式檢查代數與半代數不變量的連續流導數。 |
| 768 | `sorted_length_invariant8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | — | 90：檢驗排序與長度契約；此為執行期檢查，不是靜態依賴型別。 |
| 769 | `robust_policy8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `robust_eventual8` | 提取「至多 k 步必達」時的首步策略：已在目標或不在集合用 -1； |
| 770 | `sorted_insert8` | 85-90 擾動可達與不變量 (`r_reach_inv8.mbt`) | `sorted_length_invariant8` | 排序陣列插入，保持非降順序及長度加一；先拒絕無效輸入。 |
| 771 | `flatten_w10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 權重向量平坦化（列優先的矩陣 → 向量）。 |
| 772 | `wnorm10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `norm10` | 權重向量的二範數。 |
| 773 | `lerp_w10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 參數空間直線插值 γ(s) = (1−s)w₀ + s w₁（線性模式連通的基本物件）。 |
| 774 | `loss_barrier_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `wnorm10`, `vaxpy10`, `lerp_w10` | 107 證書 A：權重融合的拓撲障礙（損失障壁）。 |
| 775 | `fisher_merge10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `f` | Fisher 合併權重：以每任務梯度外積的和作 Fisher 資訊近似， |
| 776 | `fisher_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `fisher_merge10`, `lerp_w10`, `vinf10` | 107 證書 B：Fisher 合併的最佳性與精確情形。 |
| 777 | `task_vector_apply10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 以平移量 Δ 表示「任務向量」在單一權重上的作用：合併 w₁ + λΔ 時模型輸出變化 = λ·(dΔ)（線性化）。 |
| 778 | `lin_model_out10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `dot10` | 線性模型輸出 y(w) = ⟨w, x⟩；以任務向量平移後的輸出差。 |
| 779 | `task_arithmetic_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `task_vector_apply10`, `lin_model_out10`, `dot10` | 107 證書 C：任務算術（線性化區域內）之可加性。 |
| 780 | `relu_net10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `dot10` | 權重置換等價：把 (a,b,c) 指派到隱藏位置的「接線」模型。 |
| 781 | `permutation_equivalence_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `uniform`, `t`, `relu_net10`, `norm10`, `vaxpy10`, `flatten_w10` +… | 107 證書 D：功能等價類（置換對稱）是模型合併的固有非唯一性。 |
| 782 | `kl_quadratic_form10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `dot10` | 特殊化指標：KL(p_data ‖ softmax(z + Δz)) 的二階展開。 |
| 783 | `specialization_psd_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `uniform`, `kl_quadratic_form10` | 107 證書 E：特殊化指標的半正定性與平移不變性。 |
| 784 | `merge_shrinkage_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `uniform`, `vaxpy10`, `dot10`, `to_string` | 112 證書 A：加權平均的收縮恆等式。 |
| 785 | `subspace_projection_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `u`, `lerp_w10`, `dot10` | 112 證書 B：Householder 反射的零空間與子空間合併。 |
| 786 | `effective_rank10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | — | 有效秩：對奇異值組（已排序）以「能量佔比 τ」截斷，返回保留個數。 |
| 787 | `low_rank_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `diag_mat10` | 112 證書 C：低秩子空間合併的誤差界（Eckart–Young–Young）。 |
| 788 | `subspace_merge_decompose10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `dot10` | 對兩個模型 (S₁,P₁)、(S₂,P₂) 的合併分解：以平均共享塊 + 各自私有塊計算輸出差。 |
| 789 | `subspace_error_decomp_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `subspace_merge_decompose10` | 112 證書 D：共享/私有誤差分解（線性情形精確可加）。 |
| 790 | `metalinear_weights10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `at`, `vaxpy10` | 線性元網路：w_θ = A θ + b（θ ∈ R^d，w ∈ R^n）。 |
| 791 | `meta_affine_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `metalinear_weights10`, `lerp_w10`, `vinf10` | 113 證書 A：線性元網路可達集合是仿射子空間 {Aθ + b}，包含所有訓練解時存在「一次求解」的元參數。 |
| 792 | `metaconj_weights10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `task_vector_apply10` | 共軛元網路：w_θ = W_base + Σ θ_k r_k（隨機基 r_k，固定種子）。 |
| 793 | `meta_gradient_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `t`, `metalinear_weights10`, `vaxpy10`, `dot10`, `vinf10`, `metaconj_weights10` | 113 證書 B：共軛元網路 = 權重空間的低維仿射嵌入；其可達集合維度 ≤ k（以 Gram 秩檢驗）， |
| 794 | `meta_rank_bound_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `metaconj_weights10`, `vaxpy10`, `dot10`, `vinf10`, `norm10` | 113 證書 C：元參數化的秩上限（可達集合是 ≤k 維仿射子空間）。 |
| 795 | `soup_geometry10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `norm10`, `vaxpy10`, `lerp_w10`, `dot10` | 「模型湯」幾何：n 個模型權重兩兩距離矩陣，檢查三角不等式與（必要時）障壁。 |
| 796 | `soup_triangle_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `soup_geometry10` | 117 證書 A：模型湯距離滿足三角不等式（歐氏距離）；合併障壁隨模型分離增大。 |
| 797 | `multistep_compose_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `vinf10` | 117 證書 B：任務向量線性組合的「第 D 階校正」結構。 |
| 798 | `cross_model_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `lerp_w10`, `lin_model_out10` | 117 證書 C：跨模型融合的「權重空間內插」與「輸出空間內插」差異。 |
| 799 | `symmetric_merge_cert10` | 107、112、113、117 權重融合與元參數化 (`r_merge10.mbt`) | `vinf10`, `lerp_w10` | 117 證書 D：對稱融合（群平均）在參數平均後得到等變模型。 |
| 800 | `prev_double` | r_iv12.mbt (`r_iv12.mbt`) | — | 假設邊界（U3）：本檔的對外舍入依賴 IEEE‑754 的「正確捨入」性質—— |
| 801 | `next_double` | r_iv12.mbt (`r_iv12.mbt`) | — | 一個正確捨入浮點結果的上鄰（朝 +∞ 方向的下一個可表示數）。 |
| 802 | `DIv12::finite` | r_iv12.mbt (`r_iv12.mbt`) | — | 端點皆有限的區間（後續所有證書都要求這個條件，避免 ∞ 冒充界線）。 |
| 803 | `DIv12::point` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 804 | `DIv12::near_point` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 以浮點值建構「必然包含 `x` 的實數」之區間：`[prev(x), next(x)]`。 |
| 805 | `DIv12::contains` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 806 | `DIv12::width` | r_iv12.mbt (`r_iv12.mbt`) | `next_double` | （見同檔定理或型別說明） |
| 807 | `DIv12::intersect` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 808 | `DIv12::hull` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 809 | `DIv12::is_empty` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 810 | `iv12_add` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 加法：兩端皆向外推一格。 |
| 811 | `iv12_neg` | r_iv12.mbt (`r_iv12.mbt`) | — | （見同檔定理或型別說明） |
| 812 | `iv12_sub` | r_iv12.mbt (`r_iv12.mbt`) | `iv12_add`, `iv12_neg` | 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_iv12）：區間減法。 |
| 813 | `iv12_mul` | r_iv12.mbt (`r_iv12.mbt`) | `prev_double`, `next_double` | 乘法：四個乘積分別向下／向上舍入後取極值。 |
| 814 | `iv12_scale` | r_iv12.mbt (`r_iv12.mbt`) | `iv12_mul`, `near_point` | 乘法縮放（常數 × 區間），常數以「必然包含該浮點值」的解讀處理。 |
| 815 | `iv12_div` | r_iv12.mbt (`r_iv12.mbt`) | `finite`, `contains`, `prev_double`, `next_double` | 除法：分母區間必須嚴格不含 0（否則回 `Err`，與舊 `Iv::div` 的守衛契約一致）。 |
| 816 | `iv12_affine` | r_iv12.mbt (`r_iv12.mbt`) | `iv12_add`, `iv12_scale`, `near_point` | 逐格包絡：`[a.lo, a.hi]` 內的單調遞增仿射映射 `k·x + c`。 |
| 817 | `poly_iv_eval12` | r_iv12.mbt (`r_iv12.mbt`) | `point`, `iv12_add`, `iv12_mul`, `near_point` | 以 Horner 形式在區間上求多項式值域（係數由低次到高次）。 |
| 818 | `poly_deriv12` | r_iv12.mbt (`r_iv12.mbt`) | — | 多項式在區間上的導數值域（用於單調性判定與 Farkas 型正性證書）。 |
| 819 | `poly_monotone_range12` | r_iv12.mbt (`r_iv12.mbt`) | `finite`, `poly_deriv12`, `poly_iv_eval12`, `point` | 由「導數不變號」與兩端點值推出多項式在區間上的嚴格單調值域。 |
| 820 | `iv12_div_int` | r_iv12.mbt (`r_iv12.mbt`) | `iv12_mul`, `near_point` | 區間除以正整數（Bernstein 係數常用 `1/C(n,k)`），以乘法實作以維持向外舍入。 |
| 821 | `iv12_pow` | r_iv12.mbt (`r_iv12.mbt`) | `point`, `contains`, `iv12_mul` | 區間的整數次方（非負整數冪），用反覆平方並逐次向外舍入。 |
| 822 | `hebb_step10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | Hebbian 一步（純 Hebb）：w ← w + η·x·y（標量權重，x、y 為輸入/輸出活性）。 |
| 823 | `hebb_unbounded_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `hebb_step10` | 109 證書 A：純 Hebb 權重無界（非收斂），且對正相關輸入單調增。 |
| 824 | `oja_step10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `dot10` | Oja 規則一步：w ← w + η·y·(x − y·w)，y = wᵀx（單神經元）。 |
| 825 | `oja_eigen_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `t`, `normal`, `oja_step10`, `norm10` | 109 證書 B：Oja 學習把權重拉向輸入相關矩陣的主特徵向量（範數收斂到 1）。 |
| 826 | `synaptic_normalize10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `norm10` | 突觸歸一化：w ← w / ‖w‖₂（乘性）、w ← max(0, w − λw')（減性，省略）。 |
| 827 | `normalized_hebb_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `dot10`, `uniform`, `synaptic_normalize10`, `norm10` | 109 證書 C：突觸歸一化使 Hebb 動力學有界（範數守恆），且保持相對形態。 |
| 828 | `stdp_kernel10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | STDP 核：A₊exp(−Δt/τ₊)（Δt>0，LTP）與 −A₋exp(Δt/τ₋)（Δt<0，LTD），τ₊=τ₋=τ。 |
| 829 | `stdp_shift_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `stdp_kernel10` | 109 證書 D：STDP 的時間移位不變性與反對稱。 |
| 830 | `softmax10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 穩定 softmax：a_i = exp(s_i/τ) / Σ exp(s_j/τ)。 |
| 831 | `attn_entropy10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 注意力熵 H(a) = −Σ a_i ln a_i（自然對數；0 ≤ H ≤ ln n）。 |
| 832 | `attn_entropy_bound_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `softmax10`, `attn_entropy10`, `uniform` | 110 證書 A：注意力熵的界 0 ≤ H ≤ ln n，兩端可達。 |
| 833 | `score_fraction_entropy10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `attn_entropy10` | 分數比例熵：s̄_i = ｜s_i｜ / Σ｜s_j｜ ⇒ H_frac 與 softmax 熵的關係（正規化後 > softmax 熵）。 |
| 834 | `attn_temperature_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `attn_entropy10`, `softmax10`, `score_fraction_entropy10` | 110 證書 B：溫度單調性（τ 增大 ⇒ 熵不減），且分數比例熵是上界族的「零溫度極限」對照。 |
| 835 | `attn_concentration10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `attn_entropy10` | 注意力集中度（1 − H/ln n）：0 表均勻，1 表 one-hot。 |
| 836 | `attn_jensen_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `softmax10`, `attn_entropy10` | 110 證書 C：集中度與「有效頭數」互補，且 grouped-head 平均熵 ≤ 各自熵平均（凹性）。 |
| 837 | `attn_dimension_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `softmax10`, `attn_entropy10` | 110 證書 D：注意力熵的維度上界（同一分數譜下 n 增加時 ln n 增大）。 |
| 838 | `ece10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 期望校準誤差（ECE）：以等寬分箱計算 Σ (n_b/N)·｜acc_b − conf_b｜。 |
| 839 | `ece_zero_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `ece10` | 110 與 111 共享的分箱一致檢查：置信度全等於準確率時 ECE = 0（完美校準）。 |
| 840 | `ece_overconfidence_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `ece10` | 過度自信的偏移：所有置信度 +δ（夾到 1），準確率不變 ⇒ ECE 增加（對上分箱）。 |
| 841 | `calibration_gap_decomposition10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `ece10` | 校準分歧分解：ECE ≥ 分歧誤差（以分箱對準確率的加權絕對差為下界）。 |
| 842 | `calibration_decomposition_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `div`, `calibration_gap_decomposition10` | 111 證書 C：ECE 與分歧/解析度的三方夾擠關係。 |
| 843 | `isotonic_fit10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 保序回歸（PAV，乾淨實作）：輸入 (conf, 0/1)，輸出 (代表置信度, 校準後機率) 的單調階梯。 |
| 844 | `isotonic_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `isotonic_fit10`, `to_string` | 111 證書 D：保序回歸的單調性與「校準階梯」的最優性（與任何單調非減曲線比較殘差）。 |
| 845 | `nll_temp10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 負對數似然（NLL）於溫度縮放 T：NLL(T) = −Σ [y ln σ(z/T) + (1−y) ln(1−σ(z/T))]。 |
| 846 | `temp_scaling_convex_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `t`, `nll_temp10` | 111 證書 E：溫度縮放的 NLL 在可用資料上呈「單谷」（差分由負轉正且之後不回頭）， |
| 847 | `brier10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | Brier 分數：Σ (p_i − y_i)² / n；與 NLL 同為 proper scoring rule（各自最佳於真機率）。 |
| 848 | `brier_proper_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `brier10` | 111 證書 F：proper scoring rule（Brier）在真機率取唯一極小。 |
| 849 | `tied_forward10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 共享參數前向（權重綁定）：多層共用同一權重 W，y = Wᵀ(Wᵀ(...Wᵀx))，L 層。 |
| 850 | `tied_gradient_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `t`, `tied_forward10`, `set`, `at`, `scale` | 共享權重下的梯度加總定理（數值見證）： |
| 851 | `shared_param_count10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 可訓練參數數：層式網路（每層 n_l → n_{l+1}）在共享間隔 g 下的參數數 |
| 852 | `shared_param_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `shared_param_count10`, `to_string` | 115 證書 B：權重共享的參數數守恆（複用率）。 |
| 853 | `tie_project10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | — | 共享投影算子：把「未共享」的權重空間投影到共享子空間（層間平均）。 |
| 854 | `tie_idempotent_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `tie_project10`, `vinf10` | 115 證書 C：綁定投影是冪等投影（P² = P），且把層間差異壓為 0。 |
| 855 | `toeplitz10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `t`, `set` | Toeplitz 摺積矩陣（1D，核 k，長度 n 的輸出）：T[i,j] = k[i−j]，越界 0。 |
| 856 | `toeplitz_reuse_cert10` | 109-111、115 可塑性/注意力熵/校準/權重共享 (`r_neuro10.mbt`) | `t`, `toeplitz10`, `at`, `vinf10` | 115 證書 D：跨層複用（同核多層）等價於單一 Toeplitz 幂（T^L）作用， |
| 857 | `table_limitations12` | r_report12.mbt (`r_report12.mbt`) | `t`, `add`, `prev_double`, `next_double`, `rq_in_iv12`, `lll_exact12` +… | 第十二輪報告（方法總動員打通第 2–11 回合的限制）。 |
| 858 | `table_unresolved12` | r_report12.mbt (`r_report12.mbt`) | `t`, `add`, `next_double`, `of` | 未打通項的明確清單（避免「全部解除」式漂移）。 |
| 859 | `table_api12` | r_report12.mbt (`r_report12.mbt`) | `t`, `prev_double`, `next_double`, `rq_of_double_exact`, `rq_in_iv12`, `sturm_root_count` +… | 本輪新增公開 API 一覽（函式 → 功用 → 對應方法）。 |
| 860 | `render_report12` | r_report12.mbt (`r_report12.mbt`) | `run`, `round12_methods`, `add`, `render`, `table_limitations12`, `table_unresolved12` +… | 第十二輪 Markdown 報告。 |
| 861 | `certify_bounded8` | 99-101 值參數化契約 (`r_types8.mbt`) | — | 使用值參數 limit 建立規格 0≤value≤limit；非靜態依賴型別。 |
| 862 | `extract_bounded8` | 99-101 值參數化契約 (`r_types8.mbt`) | `certify_bounded8` | 重新驗證後提取值；模擬型別擦除的語義，不宣稱零執行期成本。 |
| 863 | `bounded_spec8` | 99-101 值參數化契約 (`r_types8.mbt`) | `certify_bounded8` | 100：提取可執行的、由參數決定的規格判定器。 |
| 864 | `erase_certificate8` | 99-101 值參數化契約 (`r_types8.mbt`) | `extract_bounded8` | 99：擦除只回傳資料，必須先驗證證書；不保證編譯器消除檢查或配置。 |
| 865 | `lipschitz_compose8` | 91-92、102 連續性和梯度 (`r_lip8.mbt`) | — | 91：若 f、g 在所指定域分別具有常數 Lf、Lg 且 f 的值域位於 g 的域，則 g∘f 常數至多 Lg·Lf。 |
| 866 | `holder_samples8` | 91-92、102 連續性和梯度 (`r_lip8.mbt`) | — | 92：檢查一組有限樣本的 Hölder 成對不等式；通過不代表全域證明。 |
| 867 | `smooth_descent_upper8` | 91-92、102 連續性和梯度 (`r_lip8.mbt`) | `linear` | 102：L-Lipschitz 梯度下的下降引理上界 f(x)+∇f(x)·(y−x)+L/2‖y−x‖²。 |
| 868 | `extension_theorems7` | 第 7 回合報表 (`r_report7.mbt`) | `theorem_mine_variational`, `theorem_iss_lyapunov`, `theorem_composite_quadratic_lyap`, `theorem_lasalle_invariance`, `theorem_safety_filter_qp`, `theorem_adaptive_cbf` +… | 第七輪可執行案例憑證：數值實例不是一般定理的形式證明。 |
| 869 | `table_terms7` | 第 7 回合報表 (`r_report7.mbt`) | `t`, `add`, `variational_dv_bound`, `variational_nwj_bound`, `infonce_bound_eval`, `mine_natural_gradient_ascent` +… | 數學結構、函式、依賴及相關性質。 |
| 870 | `render_report7` | 第 7 回合報表 (`r_report7.mbt`) | `table_terms7`, `render`, `t`, `extension_theorems7`, `theorem_mine_variational`, `theorem_iss_lyapunov` +… | 生成第七輪報告。 |
| 871 | `round8_examples` | 第八輪案例 (`r_examples8.mbt`) | `disturbed_graph8`, `post`, `disturbed_post8`, `disturbed_forward8`, `robust_eventual8`, `robust_policy8` +… | 第八輪案例（不是一般定理的形式化證明）。 |
| 872 | `selective_eval8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 93：依信心分數棄權；返回（選擇風險、覆蓋率）。全棄權時風險未定義而回傳 Err。 |
| 873 | `selective_optimal_threshold8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 95：所有不同信心分數與全棄權策略上最小化經驗成本 |
| 874 | `online_radius_new8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 建立線上狀態。 |
| 875 | `online_radius_observe8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 消耗新分數之前的半徑；記錄覆蓋，再更新狀態。 |
| 876 | `online_telescope_error8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 線上更新望遠鏡恆等式殘差；非機率覆蓋保證。 |
| 877 | `rolling_conformal8` | 93-95 選擇分類與線上覆蓋 (`r_risk8.mbt`) | — | 固定長度滾動 split-conformal 校準：僅使用目前以前提供的分數。 |
| 878 | `sparse_game9` | r_pillar9.mbt (`r_pillar9.mbt`) | `t` | 建立並驗證非阻塞有限擾動博弈，複製轉移以降低別名風險。 |
| 879 | `sparse_post9` | r_pillar9.mbt (`r_pillar9.mbt`) | `t` | 不限 64 個狀態：計算每一步的存在前向映像（所有動作及擾動取聯集）。 |
| 880 | `sparse_cpre9` | r_pillar9.mbt (`r_pillar9.mbt`) | `t` | 稀疏受控前驅：∃ 控制 a，∀ 後繼 t∈Post(s,a)，t∈T。 |
| 881 | `sparse_must_reach9` | r_pillar9.mbt (`r_pillar9.mbt`) | `sparse_cpre9` | 至多 k 步目標集的逐層動態規劃。每一步策略對所有擾動均有效。 |
| 882 | `graph_simulation9` | r_pillar9.mbt (`r_pillar9.mbt`) | `t`, `u` | 精化／仿真關係的局部證書：給定函數抽象 map，逐條檢查具體邊的抽象對應邊； |
| 883 | `invariant_cegis9` | r_pillar9.mbt (`r_pillar9.mbt`) | `to_string`, `t` | 有限候選不變量的反例導引篩選：每候選須含全部初態、包含於 safe、對所有動作擾動閉合。 |
| 884 | `cegar_status9` | r_pillar9.mbt (`r_pillar9.mbt`) | `cegar_verify_loop` | 包裝舊 CEGAR，將抽象安全、具體不安全、預算耗盡區分；仍會計算完整有限具體可達集。 |
| 885 | `strong_bisimulation9` | r_pillar9.mbt (`r_pillar9.mbt`) | — | 餘歸納支柱：計算有限標記轉移系統上的最大強雙模擬關係。 |
| 886 | `simulation_safety9` | r_pillar9.mbt (`r_pillar9.mbt`) | `graph_simulation9` | 安全精化證書：檢查邊模擬、初態映射，以及具體危險狀態皆映入抽象危險狀態， |
| 887 | `table_terms11` | 第十一輪報告 (`r_report11.mbt`) | `t`, `add`, `accum_variance11`, `accum_snr11`, `scaling_deviation11`, `mirror_mode11` +… | 第十一輪報告（名詞 120–137）：資料表與執行見證皆由 MoonBit 產生。 |
| 888 | `render_report11` | 第十一輪報告 (`r_report11.mbt`) | `table_terms11`, `render`, `round11_examples`, `add`, `t`, `f` +… | 第十一輪 Markdown 報告。 |
| 889 | `round11_examples` | 第十一輪案例 (`r_examples11.mbt`) | `accum_snr_cert11`, `symmetric_emergence_cert11`, `state_tracking_cert11`, `version_space_cert11`, `resume_all_cuts_cert11`, `governance_audit_cert11` +… | 第十一輪案例（名詞 120–137，各一則代表見證）。 |
| 890 | `round9_examples` | r_examples9.mbt (`r_examples9.mbt`) | `sparse_game9`, `sparse_cpre9`, `invariant_cegis9`, `pctl_qualitative9`, `maximal_coupling9`, `at` +… | 第九輪支柱煙霧案例；數值與具體案例並不構成一般定理的機器形式證明。 |
| 891 | `table_terms10` | 第十輪報告 (`r_report10.mbt`) | `t`, `add`, `unfold10`, `fold10`, `contract_axes10`, `rewrite_assoc_cert10` +… | 第十輪報告產生器（`moon run cli -- report10` → `report10.md`）。 |
| 892 | `table_functions10` | 第十輪報告 (`r_report10.mbt`) | `t`, `add`, `f`, `u`, `tensor10`, `unfold10` +… | §3 的函式級表格：函式/結構、功用、主要依賴、相關數學結構與前提。 |
| 893 | `table_debug10` | 第十輪報告 (`r_report10.mbt`) | `t`, `add`, `nsde_generator_cert10`, `oja_eigen_cert10`, `cp_unfolding_cert10`, `identity_rewrite_cert10` +… | §6 的技術債與除錯表格（本輪實際抓到的錯誤）。 |
| 894 | `table_limits10` | 第十輪報告 (`r_report10.mbt`) | `t`, `add` | §6 的「使用界限」清單（無條件主張的收斂）。 |
| 895 | `render_report10` | 第十輪報告 (`r_report10.mbt`) | `table_terms10`, `render`, `table_functions10`, `round10_examples`, `t`, `add` +… | 第十輪完整報告（Markdown）。 |
| 896 | `tensor10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `to_string` | 建立張量：維度皆為正、元素數等於維度乘積、元素有限。 |
| 897 | `tensor_rank10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t` | 純量（0 階）以外的階數。 |
| 898 | `tensor_size10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t` | 元素總數。 |
| 899 | `tensor_entry10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t` | 讀取元素（提供明確越界錯誤）。 |
| 900 | `tensor_zeros10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 零張量。 |
| 901 | `unfold10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t`, `set` | 跨視角：mode-k 展開，回傳 (dims[k]) × (Π 其餘維度) 的矩陣。 |
| 902 | `fold10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `at` | 跨視角：把 mode 展開矩陣摺回張量（`unfold10` 的逆）。 |
| 903 | `contract_axes10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `pos` | 一般多軸收縮（einsum 型）：把 `a` 的 axa 軸與 `b` 的 axb 軸逐一配對求和， |
| 904 | `tensor_near10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 兩個張量逐元素相等（同在容差內）。 |
| 905 | `tensor_vinf10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 張量最大元素差（inf-範數），供證書裕度使用。 |
| 906 | `tensor_seed10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `uniform`, `tensor10` | 隨機小張量（固定種子，可重現），維度 1..3。 |
| 907 | `rewrite_assoc_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor_seed10`, `contract_axes10`, `tensor_vinf10` | 103 證書 A：收縮圖重寫（結合律）。 |
| 908 | `cross_view_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t`, `tensor_seed10`, `unfold10`, `fold10`, `tensor_vinf10` | 103 證書 B：跨視角重建。 |
| 909 | `identity_rewrite_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t`, `tensor_seed10`, `tensor10`, `contract_axes10`, `tensor_vinf10` | 103 證書 C：恆等張量插入消除（重寫規則 R1）。 |
| 910 | `wrong_axis_counterexample10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor10`, `contract_axes10`, `tensor_vinf10` | 103 反例：配錯軸（A 的第 0 軸接 B 的第 0 軸而非第 1 軸）會得到不同張量， |
| 911 | `lasso_obj10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | Lasso 目標：½‖y − D z‖² + λ‖z‖₁（D: n×k, y: n, z: k）。 |
| 912 | `soft_threshold10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 軟閾值 S_τ(x) = sign(x)·max(｜x｜−τ, 0)：λ｜·｜₁ 的 proximal 算子。 |
| 913 | `ista_step10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `soft_threshold10` | ISTA 一步：z⁺ = S_{ηλ}(z + η Dᵀ(y − Dz))。 |
| 914 | `ista_run10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `ista_step10` | 稀疏編碼動力學（T 步 ISTA），回傳軌跡終點。 |
| 915 | `prox_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `soft_threshold10`, `f` | 104 證書 A：軟閾值即 proximal 解。 |
| 916 | `ista_monotone_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `lasso_obj10`, `ista_step10` | 104 證書 B：ISTA 目標單調下降（步長 η ≤ 1/L，L = ‖D‖₂² 由冪迭代估）。 |
| 917 | `signed_perm_matrix10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `set` | 由符號向量與置換產生正交代數表：Q[i,j] = σ_j·1{π(i)=j}，把下標 i 映到 π(i)。 |
| 918 | `dict_equivariance_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `signed_perm_matrix10`, `lasso_obj10`, `ista_step10`, `vinf10` | 104 證書 C：字典正交代換等變。 |
| 919 | `procrustes_perm10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `signed_perm_matrix10`, `inner_fro10` | Procrustes 符號置換對齊：枚舉 k!·2^k 個正交代換 Q，最小化 ‖A − Q B‖_F， |
| 920 | `sparse_alignment_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `signed_perm_matrix10`, `procrustes_perm10`, `exact`, `at` | 104 證書 D：跨視角（兩字典）稀疏編碼對齊。 |
| 921 | `large_n_exact_moments10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | O(N) 高斯單態濃縮資料：對 φ ∼ N(0,I_N)，S=‖φ‖²。 |
| 922 | `large_n_scaled_cumulants10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 單態濃縮的 1/N 級修正：標準化 (S−N)/√(2N) 的偏度與過峰度。 |
| 923 | `large_n_monte_carlo10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `normal` | 單態濃縮的數值取樣：E[S/N] 與 E[(S/N)²] 的 Monte Carlo 估計（splitmix64 可重現）。 |
| 924 | `large_n_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `large_n_exact_moments10`, `large_n_monte_carlo10`, `large_n_scaled_cumulants10` | 105 證書 A：大-N 極限即單態濃縮（O(N) 不變量在 N→∞ 成為確定量）。 |
| 925 | `cp_reconstruct10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `at`, `tensor10` | CP 重建：T[i,j,k] = Σ_r A[i,r]·B[j,r]·C[k,r]（三因子；各因子列方向為 mode 維度）。 |
| 926 | `khatri_rao10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `set`, `at` | Khatri–Rao 積：(X ⊙ Y)[(i)·rowsY + j, r] = X[i,r]·Y[j,r]。 |
| 927 | `cp_unfolding_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t`, `cp_reconstruct10`, `u`, `unfold10`, `khatri_rao10` | 105 證書 B：CP 展開恆等式（Kolda–Bader 式）。 |
| 928 | `minor2_max10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `u`, `unfold10`, `t`, `at` | 任一 mode 展開的最大 2×2 小行列式絕對值。 |
| 929 | `cp_rank_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `cp_reconstruct10`, `col_mat10`, `minor2_max10`, `tensor10`, `tensor_vinf10` | 105 證書 C：CP 秩判準與秩-2 見證。 |
| 930 | `rank1_fit_residual10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t`, `uniform`, `cp_reconstruct10`, `col_mat10`, `unfold10` | 秩-1 最佳逼近（交替最大化三次掃描，固定種子）：給定 T，回傳殘差 ‖T − â⊗b̂⊗ĉ‖_F。 |
| 931 | `cp_rank1_lower_bound_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `t`, `tensor10`, `rank1_fit_residual10` | 105 證書 D：秩-2 張量的最佳秩-1 逼近殘差有正下界（CP 秩 = 2 的數值見證）。 |
| 932 | `chain_dp10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 矩陣鏈代價模型：p = [p₀,…,p_n] 表示 M_k 為 p_{k−1}×p_k； |
| 933 | `chain_bruteforce10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | — | 全二元樹枚舉：計算區間 [i,j] 所有可能的第一個切分下的最小代價（暴力，n ≤ 8）。 |
| 934 | `chain_order_str10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `to_string`, `chain_bruteforce10` | 由切分表重建乘法次序（中序輸出，供報告顯示）。 |
| 935 | `chain_optimal_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `ok`, `chain_dp10`, `chain_bruteforce10` | 106 證書 A：DP 最優性與結合律一致。 |
| 936 | `greedy_counterexample_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `chain_dp10`, `chain_order_str10` | 106 證書 B：貪心（左到右）可嚴格次優。 |
| 937 | `path_memory_cert10` | 103-106 張量網路/稀疏編碼/CP/收縮路徑 (`r_tensor10.mbt`) | `tensor_seed10`, `contract_axes10`, `tensor_vinf10`, `to_string` | 106 證書 C：路徑重排不改變張量值（與 103 結合律互通）， |
| 938 | `dft10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 第十輪（E）：名詞 114 傅立葉神經算子（Fourier Neural Operator） |
| 939 | `idft10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 逆離散傅立葉變換：x_j = (1/n) Σ_k X_k e^{2πijk/n}，回傳實部（虛部應為 0）。 |
| 940 | `circular_conv10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 循環摺積：(x ⊛ w)_i = Σ_j x_j w_{(i−j) mod n}。 |
| 941 | `fourier_multiplier10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10`, `idft10`, `scale` | 傅立葉乘子：y = IDFT( λ ⊙ X )，λ 為逐模態複數乘子（re/im 陣列）。 |
| 942 | `kernel_multiplier10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10` | 由實數核 h 產生其傅立葉乘子（循環摺積的頻域表示）。 |
| 943 | `fno_parseval_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `uniform`, `dft10`, `idft10`, `vinf10` | 114 證書 A：Parseval 能量守恆（離散）‖x‖² = (1/n)‖X‖²。 |
| 944 | `fno_convolution_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `uniform`, `kernel_multiplier10`, `fourier_multiplier10`, `circular_conv10`, `vinf10` | 114 證書 B：摺積定理（FNO 積分算子的離散化身）。 |
| 945 | `shift10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | — | 循環位移算子： (T_s x)_i = x_{(i−s) mod n}。 |
| 946 | `fno_shift_equivariance_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `uniform`, `shift10`, `fourier_multiplier10`, `vinf10` | 114 證書 C：平移等變性 —— 任意傅立葉乘子與循環位移可交換。 |
| 947 | `lowpass10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `dft10`, `idft10` | 低頻截斷重建：保留 ｜k｜ ≤ m 的模態（保持共軛對稱）後回傳時域訊號。 |
| 948 | `fno_truncation_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `lowpass10`, `vinf10` | 114 證書 D：頻譜截斷誤差隨模態數單調下降（平滑訊號的可壓縮性）。 |
| 949 | `fno_layer10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `at`, `fourier_multiplier10` | 多通道有限格點 FNO 層： |
| 950 | `fno_layer_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `uniform`, `fno_layer10`, `shift10`, `vinf10` | 114 完整有限 FNO 層證書：多通道 W+R+ReLU，並在兩個位移與 8 個格點上驗證循環平移等變。 |
| 951 | `fno_spectral_cert10` | 114 傅立葉神經算子 (`r_operator10.mbt`) | `fno_parseval_cert10`, `fno_convolution_cert10`, `fno_shift_equivariance_cert10`, `fno_truncation_cert10`, `fno_layer_cert10` | 114 證書 E（綜合）：FNO 層的三大結構一次驗證 —— |
| 952 | `safety_filter_qp_solve` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `u` | 雙約束安全濾波器二次規劃求解器（`safety_filter_qp_solve`）： |
| 953 | `theorem_safety_filter_qp` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `safety_filter_qp_solve`, `hj2d_linf`, `u`, `f` | 定理 73（`SFQP73`）：CBF-CLF-QP 與 `@rt.cbf_qp_project` 退化一致性、硬衝突下鬆弛可行性與 KKT 認證、以及 |
| 954 | `acbf_step_control` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `u` | 自適應控制障蔽函數（aCBF）單步控制器與參數適應律（`acbf_step_control`）： |
| 955 | `theorem_adaptive_cbf` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `f`, `u`, `acbf_step_control` | 定理 74（`ACBF74`）：Taylor–Ames 自適應李導數對消恆等式（殘差 $= 0$）、未知強漂移下名義 CBF 越界反例 vs aCBF  |
| 956 | `dd_cbf_uncertainty_lcb` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | — | 數據驅動李導數下界：取最近觀測值減去 Lipschitz 常數乘距離及逐點噪聲上界。 |
| 957 | `dd_cbf_filter_step` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `dd_cbf_uncertainty_lcb`, `u` | 結合 `dd_cbf_uncertainty_lcb` 與 `@rt.cbf_qp_project` 之數據驅動安全濾波單步求解。 |
| 958 | `theorem_data_driven_cbf` | 73-75 安全濾波與障蔽函數 (`r_cbf7.mbt`) | `next_double`, `dd_cbf_uncertainty_lcb`, `dd_cbf_filter_step`, `to_string` | 定理 75（`DDCBF75`）：數據驅動下界 100% 包絡覆蓋（`@rt.empirical_coverage`）、樣本數 $N=5\to 25\t |
| 959 | `QPoly14::constant` | r_loop14.mbt (`r_loop14.mbt`) | `zero_powers14` | （見同檔定理或型別說明） |
| 960 | `zero_powers14` | r_loop14.mbt (`r_loop14.mbt`) | — | （見同檔定理或型別說明） |
| 961 | `QPoly14::variable` | r_loop14.mbt (`r_loop14.mbt`) | `zero_powers14`, `rq_one` | （見同檔定理或型別說明） |
| 962 | `QPoly14::normalize` | r_loop14.mbt (`r_loop14.mbt`) | `t`, `rq_add`, `rq_sign` | 合併同類項、刪零（精確判定 `coeff = 0`）。 |
| 963 | `QPoly14::add` | r_loop14.mbt (`r_loop14.mbt`) | `t`, `normalize` | （見同檔定理或型別說明） |
| 964 | `QPoly14::scale` | r_loop14.mbt (`r_loop14.mbt`) | `t`, `rq_mul`, `normalize` | （見同檔定理或型別說明） |
| 965 | `QPoly14::sub` | r_loop14.mbt (`r_loop14.mbt`) | `add`, `scale`, `rq_int` | （見同檔定理或型別說明） |
| 966 | `QPoly14::mul` | r_loop14.mbt (`r_loop14.mbt`) | `zero_powers14`, `rq_mul`, `normalize` | （見同檔定理或型別說明） |
| 967 | `QPoly14::partial` | r_loop14.mbt (`r_loop14.mbt`) | `t`, `rq_mul`, `rq_int`, `normalize` | 形式偏導數。 |
| 968 | `QPoly14::eval` | r_loop14.mbt (`r_loop14.mbt`) | `rq_zero`, `t`, `rq_mul`, `rq_pow_q`, `rq_add` | 精確求值（Horner 不適用於多元，改為逐項冪次累乘）。 |
| 969 | `QPoly14::is_zero` | r_loop14.mbt (`r_loop14.mbt`) | `normalize` | 是否為零多項式。 |
| 970 | `QPoly14::to_string` | r_loop14.mbt (`r_loop14.mbt`) | `normalize`, `t`, `rq_to_string` | 文字表示（降冪排序不必，僅供報告用）。 |
| 971 | `qpoly_lie14` | r_loop14.mbt (`r_loop14.mbt`) | `constant`, `rq_zero`, `add`, `partial`, `mul`, `normalize` | 精確李導數 `L_f V = Σ (∂V/∂xᵢ)·fᵢ`。 |
| 972 | `QuadTemplate14::build` | r_loop14.mbt (`r_loop14.mbt`) | `constant`, `rq_zero`, `variable`, `add`, `mul`, `scale` +… | 由權重構造二次型。 |
| 973 | `weight_grid14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_ratio`, `rq_one`, `rq_int` | 係數網格：`[1/2, 1, 3/2, 2]`，用於產生候選權重。 |
| 974 | `sqrt_rq14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_sign`, `rq_ratio` | 有理數開平方：分子與分母皆為完全平方時回傳精確值，否則 `None` |
| 975 | `qpoly_to_mpoly14` | r_loop14.mbt (`r_loop14.mbt`) | `t`, `rq_to_double` | `QPoly14 → MPoly`（浮點係數）的轉換，僅用於把目標交給 M5 的 |
| 976 | `sos_witness_neg14` | r_loop14.mbt (`r_loop14.mbt`) | `neg`, `scale`, `rq_int`, `normalize`, `t`, `rq_sign` +… | 把 `−L_f V` 交給 M5 的 `sos_verify`（真正的平方和分解）。 |
| 977 | `derive_invariant14` | r_loop14.mbt (`r_loop14.mbt`) | `weight_grid14`, `uniform`, `rq_mul`, `rq_int`, `ok`, `build` +… | 自動化不變量推導迴圈（U2）。 |
| 978 | `dl79_link14` | r_loop14.mbt (`r_loop14.mbt`) | `qpoly_lie14`, `constant`, `rq_one`, `sos_witness_neg14` | DL79 接線：候選不變量必須同時 |
| 979 | `invariant_loop_cert14` | r_loop14.mbt (`r_loop14.mbt`) | `variable`, `scale`, `rq_int`, `derive_invariant14`, `sub`, `rq_one` +… | U2 憑證（局部）：三個向量場上的迴圈行為。 |
| 980 | `rq_vec_to_string14` | r_loop14.mbt (`r_loop14.mbt`) | `rq_to_string` | 有理數向量的顯示輔助。 |
| 981 | `cegis_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `cegis_inductive_box12`, `concrete_trace12`, `to_string`, `fail` | M1 抽象解譯 + 反例導引（CEGIS）：合成繞原點旋轉的收縮系統之歸納盒不變量。 |
| 982 | `induction_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `fsm12_new`, `k_induction`, `bmc`, `to_string` | M2 k‑歸納法 + BMC：在 8 狀態「雙環」系統上，k‑歸納證明安全、BMC 找出最短路徑反例。 |
| 983 | `interval_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `uniform`, `near_point`, `iv12_add`, `iv12_mul`, `iv12_div`, `rq_of_double_exact` +… | M3 區間算術（對外舍入）+ 精確有理數對帳：`DIv12` 的每個算術都嚴格包住實數結果。 |
| 984 | `sturm_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_int`, `rq_zero`, `rq_one`, `sturm_root_count`, `ominimal_cell_count12`, `rq_half` +… | M4 Sturm／o‑極小性／正性定理：多項式根計數與「可定義集 = 有限點 ∪ 區間」。 |
| 985 | `sos_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_ratio`, `rq_one`, `rq_zero`, `rq_int`, `ok`, `sos_verify12` | M5 正性定理（SOS 驗證端）：x⁴ − x²y² + y⁴ 的 Gram 憑證。 |
| 986 | `symbolic_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `sym_var12`, `sym_add12`, `sym_scale12`, `rq_int`, `sym_sub12`, `symbolic_run12` +… | M6 符號執行／Concolic：符號式摺疊回初值變數，並把種子升級為區域證明。 |
| 987 | `contract_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_one`, `rq_int`, `rq_zero`, `loop_invariant_ok12`, `loop_variant_ok12`, `to_string` | M7 契約式設計：不變量 + 變量：有理數語義下的迴圈不變量與終止性。 |
| 988 | `refinement_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `refinement_check12`, `strong_bisimulation9`, `to_string` | M8 精化與仿真關係 + 餘歸納：行為包含檢查與最大雙模擬。 |
| 989 | `coupling_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_ratio`, `coupling_exact12`, `lll_exact12`, `lll_avoidance_bound12`, `rq_eq`, `rq_to_double` +… | M9 耦合論證 + Lovász 局部引理（精確）：TV 精確值與 LLL 迴避界。 |
| 990 | `testing_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `fail`, `property_test12`, `conformance12`, `to_string` | M10 屬性測試 + 狀態機模型測試：收縮到最小反例，並算出最短區分長度。 |
| 991 | `comparison_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `f`, `rq_neg`, `rq_add`, `rq_one`, `ok`, `comparison_ode12` +… | M11 比較原理：離散比較定理（逐格精確）與 Euler 算子單調性。 |
| 992 | `transfer_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `rq_zero`, `rq_one`, `transfer_derivative12`, `rq_ratio`, `second_moment12`, `rq_eq` +… | M12 非標準分析（轉移原理的可執行片段）+ 第二動差法。 |
| 993 | `pctl_debt_cert12` | r_examples12.mbt (`r_examples12.mbt`) | `pctl_until_bounds9` | M13 除債：PCTL 不健全上界修正（第九輪殘留的浮點相消問題）。 |
| 994 | `round12_methods` | r_examples12.mbt (`r_examples12.mbt`) | `cegis_cert12`, `induction_cert12`, `interval_cert12`, `sturm_cert12`, `sos_cert12`, `symbolic_cert12` +… | 第十二輪全部方法憑證（13 條）。 |
| 995 | `round10_examples` | 第十輪案例 (`r_examples10.mbt`) | `tensor_seed10`, `contract_axes10`, `tensor_vinf10`, `dict_equivariance_cert10`, `t`, `cp_rank_cert10` +… | 第十輪案例（17 個名詞各取一則代表案例；不是一般定理的形式化證明）。 |
| 996 | `infonce_exact9` | r_information9.mbt (`r_information9.mbt`) | `at` | 有限字母表、固定 critic 的 InfoNCE 精確期望（以浮點枚舉全部負樣本序列）。 |
| 997 | `conj_predict11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 假設：以 6 bit 遮罩表示的合取規則 —— 要求遮罩中的每個特徵皆為 1（其餘不限）。 |
| 998 | `version_space11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `ok`, `conj_predict11` | 由 (例子, 標籤) 清單過濾出與全部例子一致的假設（版本空間）。 |
| 999 | `format_mask11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 以 6 位格式印出遮罩。 |
| 1000 | `version_space_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `version_space11`, `format_mask11` | 123 證書 A：版本空間的幾何坍縮 —— 目標規則 {0,2,5}（100101₂）。 |
| 1001 | `sample_example11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `rand_int`, `conj_predict11` | 依目標遮罩抽一個標籤為 positive 的例子（拒絕抽樣；上限 2000 次）。 |
| 1002 | `identification_speed_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `conj_predict11`, `version_space11`, `rand_int`, `to_string` | 123 證書 B：識別速度的定量曲線 —— 兩部分： |
| 1003 | `min_disagreement11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `conj_predict11` | 最小不一致假設：與例子標籤不一致數最少者（平手取遮罩小者）。 |
| 1004 | `noisy_induction_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `sample_example11`, `next_double`, `version_space11`, `min_disagreement11`, `popcount`, `rand_int` +… | 123 證書 C：雜訊下的優雅退化 —— 60 個例子、10% 標籤翻轉： |
| 1005 | `dag_id11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 分層 DAG：節點 (i, j)，0 ≤ j ≤ i < n；邊 (i,j) → (i+1,j)、(i+1,j+1)。 |
| 1006 | `prove_node11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `dag_id11`, `ok` | 反向鏈搜尋核心：節點 (i,j) 的證明義務需要其兩個父節點同時成立； |
| 1007 | `search_work11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `ok`, `prove_node11` | 對目標 (n−1, (n−1)/2) 執行搜尋，回傳 (可證, 展開次數, 總呼叫次數)。 |
| 1008 | `ancestor_count11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `dag_id11` | 由目標節點反向走訪所有必要前提，獨立計算應被引理化的唯一 DAG 節點數。 |
| 1009 | `reachable_dag11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `dag_id11` | 正向 BFS：由源點可達的節點集合大小（獨立核驗「全部節點可證」）。 |
| 1010 | `lemma_insight_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `search_work11`, `ancestor_count11`, `reachable_dag11`, `to_string` | 134 證書 A：證明搜尋的頓悟 —— n=20、目標 (19,9)： |
| 1011 | `work_law_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `search_work11`, `ancestor_count11`, `ok`, `to_string` | 134 證書 B：工作量定律 —— n=4/8/16/20 時，無引理展開為 |
| 1012 | `budget_gap_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `search_work11`, `ancestor_count11`, `to_string` | 134 證書 C：同一展開預算下的規模差 —— 預算 1,000,000： |
| 1013 | `meta_task_loss11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 二次損失：L(w) = ½[h₁(w₀−a)² + h₂(w₁−b)²]，a 隨任務變、b=1 為跨任務共享的「慢方向」。 |
| 1014 | `meta_step11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 一步梯度下降。 |
| 1015 | `meta_run11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `t`, `meta_step11` | 由初始點跑 t 步梯度下降後的權重。 |
| 1016 | `steps_to_tol11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_task_loss11`, `t`, `meta_step11` | 達標步數：由 w0 出發，首次使損失 ≤ tol 的步數（上限 2000，未達標回傳 −1）。 |
| 1017 | `reptile_train11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `uniform`, `meta_run11` | Reptile 式元訓練：K 個任務、每任務內跑 T 步，元更新 = 內更新終點相對元權重的平均位移。 |
| 1018 | `meta_h1_11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 任務分佈的超參數（135 全節共用）：h1=0.5、h2=5、lr=0.05、慢座標真值 b=1。 |
| 1019 | `meta_h2_11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 慢方向 h2。 |
| 1020 | `meta_lr_11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | — | 學習率。 |
| 1021 | `few_shot_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_h1_11`, `meta_h2_11`, `meta_lr_11`, `reptile_train11`, `uniform`, `meta_run11` +… | 135 證書 A：少樣本（3 步）—— 在 10 個分佈內新任務上只跑 3 步梯度下降， |
| 1022 | `meta_acceleration_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_h1_11`, `meta_h2_11`, `meta_lr_11`, `reptile_train11`, `uniform`, `steps_to_tol11` | 135 證書 B：收斂加速 —— 達標（損失 ≤ 1e-4）步數：10 個新任務平均 |
| 1023 | `negative_transfer_cert11` | 123、134、135 少樣本歸納/證明搜尋/元訓練 (`r_fewshot11.mbt`) | `meta_h1_11`, `meta_h2_11`, `meta_lr_11`, `reptile_train11`, `steps_to_tol11`, `to_string` | 135 證書 C：遷移的邊界（負遷移）—— 分佈外任務 a = −1.8： |
| 1024 | `sym_eig10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `at`, `t`, `set` | 對稱矩陣 Jacobi 特徵分解（循環 Jacobi 旋轉；n ≤ 40）。 |
| 1025 | `gauss_hermite10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `set`, `sym_eig10`, `at` | Gauss–Hermite 求積（機率測度 N(0,1)）：回傳 n 個節點與權重，Σ w_i = 1、E[z²] = 1（變異數 1）。 |
| 1026 | `normal_expect10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f`, `gauss_hermite10` | 標準常態期望：以 Gauss–Hermite 求積計算 E[f(Z)]。 |
| 1027 | `em_step10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f` | Euler–Maruyama 一步轉移的下一個狀態（1 維）： |
| 1028 | `generator_action10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f`, `gauss_hermite10`, `em_step10` | 由「離散化後的 1 步轉移」近似無窮小生成元作用： |
| 1029 | `generator_analytic10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f` | 解析無窮小生成元：𝓛φ = fφ′ + ½g²φ″（常係數 Brownian 加法雜訊）。 |
| 1030 | `nsde_generator_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `f`, `generator_analytic10`, `generator_action10` | 108 證書 A：無窮小生成元一致（Euler–Maruyama 的 h → 0 極限恰為 Itô 生成元）。 |
| 1031 | `ou_variance10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t` | 線性 SDE 的邊際變異數（OU 型：dX = −θX dt + σ dW，X₀ 確定）： |
| 1032 | `ou_moment_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `ou_variance10` | 108 證書 B：高斯轉移的邊際動差精確（OU 型 SDE）。 |
| 1033 | `em_kernel_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `gauss_hermite10`, `f`, `em_step10`, `set`, `at`, `colsum_dev10` | 108 證書 C：離散化後的轉移核必為行隨機（機率守恆）。 |
| 1034 | `ck_semigroup_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `u`, `uniform` | 108 證書 D：連續時間核的半群性（Chapman–Kolmogorov）。 |
| 1035 | `flow_trajectory10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `vaxpy10` | ODE 軌跡：dx/dt = v(x,t)，以經典 RK4 積分 [0,T]，回傳軌跡點（含起點）。 |
| 1036 | `lin_flow_exact10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `mat_exp10`, `set`, `at` | 線性 ODE dx/dt = A x + b 的解析流：x(t) = e^{At}x₀ + ∫₀^t e^{A(t−s)}b ds。 |
| 1037 | `mat_exp10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `at`, `mat_scale10`, `t`, `f`, `factorial10` | 矩陣指數 e^{At}（縮放平方 + Taylor 20 項）；僅支援 2×2。 |
| 1038 | `factorial10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | k!（k ≤ 20，避免溢出）。 |
| 1039 | `flow_order_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `exact`, `lin_flow_exact10`, `flow_trajectory10`, `vinf10` | 118 證書 A：流軌跡與解析解一致（RK4 階數驗證）。 |
| 1040 | `flow_semigroup_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `mat_exp10`, `norm10` | 118 證書 B：線性流的算子半群性 φ_{t+s} = φ_t ∘ φ_s（矩陣指數乘法性）。 |
| 1041 | `flow_volume_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `trace10`, `mat_exp10`, `det10`, `t` | 跡（散度）為 0 ⇒ 不可壓縮流保體積（劉維爾）。 |
| 1042 | `flow_contraction_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `flow_trajectory10`, `norm10`, `exact` | 118 證書 C：軌跡的單調性/收斂（收縮流）。 |
| 1043 | `cfm_loss10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `lerp_w10`, `vaxpy10`, `dot10` | 條件流匹配（CFM）的每對樣本損失（Straight-line 速度）： |
| 1044 | `vline10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vaxpy10` | 線性（straight-line）速度場：v(x,t) = x₁ − x₀（與 x、t 無關）。 |
| 1045 | `cfm_exact_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vline10`, `t`, `cfm_loss10`, `flow_trajectory10`, `vinf10` | 116 證書 A：直線路徑的 CFM 損失恰為 0，且積分該速度場把 x₀ 精確送到 x₁。 |
| 1046 | `cfm_mean_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `vaxpy10`, `dot10` | 116 證書 B：CFM 損失對常數速度場的逐點最小解是「條件平均」。 |
| 1047 | `gauss_vf10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t` | 一維高斯邊際的 CFM 速度場（已知端點分布）：FTLE 型 ODE v(x,t) = [σ₁(x−tx₁) − σ₀(x−x₀)]/... 化簡。 |
| 1048 | `cfm_gauss_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `t`, `gauss_vf10`, `flow_trajectory10` | 116 證書 C：高斯邊際的 CFM 速度場使變異數沿直線插值（ODE 精確解）。 |
| 1049 | `cfm_nonunique_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `cfm_loss10`, `t`, `flow_trajectory10` | 116 證書 D：CFM 損失 0 的速度場不唯一（非可識別性），但僅當其路徑積分相同才等價於同一傳輸。 |
| 1050 | `weight_spectral_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 權重幾何：W = c·O（O 正交，c = √N 尺度），奇異值皆為 c。 |
| 1051 | `spectral_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 奇異值譜的 von Neumann 熵（以 μ_i/Σμ 為機率）：S = −Σ p_i ln p_i，0 ≤ S ≤ ln n。 |
| 1052 | `spectral_entropy_mat10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `sym_eig10`, `spectral_entropy10` | 權重矩陣的譜熵：先算 WᵀW 的特徵值（奇異值平方），再取 von Neumann 熵。 |
| 1053 | `spectral_entropy_max_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `uniform`, `spectral_entropy10` | 119 證書 A：奇異值均勻 ⇒ 譜熵最大（ln n），且不變於正交方向；任意擾動使之嚴格下降。 |
| 1054 | `weight_amplitude_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 權重幅度熵：以 w_k 的量（權重絕對值）為機率計算 H(w) = −Σ p ln p，p_k = ｜w_k｜/Σ｜w｜。 |
| 1055 | `abs_weight_entropy10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 絕對權重熵 S(β) = ln Σ_k exp(β a_k)（a_k 為權重幅度）與其導數： |
| 1056 | `abs_weight_mean10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 統計力學一階矩：⟨a⟩_β = ∂S/∂β = Σ p_k a_k。 |
| 1057 | `abs_weight_second10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 二階矩：⟨a²⟩_β。 |
| 1058 | `abs_entropy_convex_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `abs_weight_entropy10`, `abs_weight_mean10`, `abs_weight_second10` | 119 證書 B：絕對權重熵是凸函數（S″ = Var ≥ 0），導數與數值差分一致，β=0 時 S=ln n。 |
| 1059 | `maxwell_relation_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 119 證書 C：Maxwell 關係（二階混合偏導可交換）。 |
| 1060 | `sensitivity_ratio10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `abs_weight_second10`, `abs_weight_mean10` | 「Sharpe 型」相變指標：對兩個權重集（幅度 a、b），定義靈敏度比 |
| 1061 | `abs_entropy_phase_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `sensitivity_ratio10`, `abs_weight_second10`, `abs_weight_mean10` | 119 證書 D：絕對權重熵的相變（β → ∞ 的極限退化）。 |
| 1062 | `effective_support10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | — | 119 相變的一致性檢查：以權重幅度熵的「有效支撐數」N_eff(β) = exp(S(β))/Σ? |
| 1063 | `effective_support_cert10` | 108、116、118、119 SDE/流匹配/流軌跡/熵相變 (`r_flow10.mbt`) | `effective_support10` | 119 證書 E：有效支撐數是相變序參量：β=0 時 N_eff = n，β→∞ 時 N_eff → 1，且單調不增。 |
| 1064 | `cegar_verify_loop` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | — | 反例導引抽象精化（CEGAR）驗證迴圈（`cegar_verify_loop`）： |
| 1065 | `theorem_cegar_refinement` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `cegar_verify_loop` | 定理 82（`CEGAR82`）：粗粒度抽象產生虛假危險反例、CEGAR 自動分裂混合塊消除虛假路徑並在精化後以 `@rt.graph_fixpoint |
| 1066 | `poly_zono_eval` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | — | 在給定因子 $\alpha \in [-1,1]^p$ 與 $\beta \in [-1,1]^q$ 下精確求值多項式 Zonotope 內部點。 |
| 1067 | `poly_zono_to_zonotope` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `hull` | 多項式 Zonotope 轉緊緻仿射 Zonotope 包絡算子（`poly_zono_to_zonotope`）： |
| 1068 | `theorem_polynomial_zonotope` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `poly_zono_to_zonotope`, `poly_zono_eval` | 定理 83（`PZ83`）：非線性映射 $f(x_1) = x_1 - x_1^2$ 下區間算術（`@rt.interval_new`、`@rt.int |
| 1069 | `flowpipe_face_stepping` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `f`, `at`, `center` | 無包裹流管步進與樸素區間包裹效應對照器（`flowpipe_face_stepping`）： |
| 1070 | `theorem_face_flowpipe_stepping` | 82-84 抽象精化、多項式 zonotope 與流管 (`r_setreach7.mbt`) | `flowpipe_face_stepping` | 定理 84（`FLOW84`）：2D 阻尼旋轉系統在樸素區間包裹步進下因 $\rho(｜\Phi｜) > 1$ 發生 $> 100\times$ 指數爆 |
| 1071 | `round14_methods` | r_report14.mbt (`r_report14.mbt`) | `static_analysis_cert14`, `resultant_cert14`, `invariant_loop_cert14`, `rho_cert14`, `ipm_cert14` | 第十四輪報告：把 U1–U6 的「靜態分析器 / 原對偶內點法 / Sylvester 結式與判別式 / |
| 1072 | `round14_method_count` | r_report14.mbt (`r_report14.mbt`) | `round14_methods` | 第十四輪方法數。 |
| 1073 | `table_unresolved14` | r_report14.mbt (`r_report14.mbt`) | `t`, `add`, `sylvester_matrix14`, `bareiss_det14`, `resultant14`, `discriminant14` +… | U1–U6 在第十四輪之後的狀態矩陣。 |
| 1074 | `trusted_surface14` | r_report14.mbt (`r_report14.mbt`) | `join`, `mat_pos_def14`, `is_unlimited` | 第十四輪的 trusted surface（誠實列出的假設邊界）。 |
| 1075 | `render_report14` | r_report14.mbt (`r_report14.mbt`) | `run`, `round14_methods`, `add`, `render`, `table_unresolved14`, `trusted_surface14` +… | 第十四輪報告（Markdown）。所有數字來自執行結果。 |
| 1076 | `comparison_ode12` | r_laws12.mbt (`r_laws12.mbt`) | `f`, `rq_le`, `rq_add`, `rq_mul` | 比較原理（離散、精確）：`x_{k+1} = x_k + h·f(x_k, k)`、`y_{k+1} = y_k + h·g(y_k, k)`， |
| 1077 | `euler_map_monotone12` | r_laws12.mbt (`r_laws12.mbt`) | `f`, `rq_zero`, `rq_add`, `rq_mul`, `t`, `rq_div` +… | Differential inequality 的離散版：若 `h·f` 對 `x` 單調遞增（Lipschitz 型的比較條件）， |
| 1078 | `conformance12` | r_laws12.mbt (`r_laws12.mbt`) | `t` | 一致性測試（Wp 方法風格的有限版）：給定規格 FSM 與實作 FSM（同輸入字母）， |
| 1079 | `gen_int_vec12` | r_laws12.mbt (`r_laws12.mbt`) | `rand_int` | 以確定性 RNG 產生 `Int32` 向量（每個分量在 `[lo, hi)`）。 |
| 1080 | `shrink12` | r_laws12.mbt (`r_laws12.mbt`) | `mid` | 收縮：把反例向量逐分量往 0 收。 |
| 1081 | `property_test12` | r_laws12.mbt (`r_laws12.mbt`) | `fail`, `gen_int_vec12`, `shrink12` | 屬性測試：在 `trials` 個確定性樣本上檢查性質；失敗時回傳收縮後的最小反例。 |
| 1082 | `transfer_derivative12` | r_laws12.mbt (`r_laws12.mbt`) | `poly_deriv_q`, `poly_deg`, `rq_zero`, `rq_mul`, `rq_int`, `binomial12` +… | 轉移原理的可執行片段：對多項式 `p`，差分商 |
| 1083 | `poly_eq_q` | r_laws12.mbt (`r_laws12.mbt`) | `poly_trim`, `rq_eq` | （見同檔定理或型別說明） |
| 1084 | `second_moment12` | r_laws12.mbt (`r_laws12.mbt`) | `rq_zero`, `rq_sign`, `rq_add`, `rq_eq`, `rq_one`, `rq_mul` +… | 第二動差法（有限圖版）：以精確有理數計算 `Δ = Σ Var(Xᵢ) − Σ_{i~j} Cov(Xᵢ,Xⱼ)` 的離散類比： |
| 1085 | `table_terms8` | 第八輪報告 (`r_report8.mbt`) | `t`, `add`, `disturbed_forward8`, `disturbed_post8`, `robust_eventual8`, `robust_policy8` +… | 第八輪名詞、核心函式、數學規格及限制。 |
| 1086 | `render_report8` | 第八輪報告 (`r_report8.mbt`) | `table_terms8`, `render`, `disturbed_graph8`, `round8_examples`, `psatz_verify`, `t` +… | 依目前計算結果生成第八輪報告。 |
| 1087 | `rq_ratio` | r_rat12.mbt (`r_rat12.mbt`) | — | 以 (分子, 分母) 建構最簡分數；分母為負時同時翻號，分母 0 被夾成 1（並由上層檢查）。 |
| 1088 | `rq_int` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1089 | `rq_zero` | r_rat12.mbt (`r_rat12.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 1090 | `rq_one` | r_rat12.mbt (`r_rat12.mbt`) | `rq_int` | （見同檔定理或型別說明） |
| 1091 | `rq_half` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1092 | `rq_of_double_exact` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `neg`, `rq_ratio` | 精確地把有限 Double 轉成有理數（用位元拆解，完全沒有誤差）。 |
| 1093 | `rq_add` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | （見同檔定理或型別說明） |
| 1094 | `rq_neg` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1095 | `rq_sub` | r_rat12.mbt (`r_rat12.mbt`) | `rq_add`, `rq_neg` | （見同檔定理或型別說明） |
| 1096 | `rq_mul` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | （見同檔定理或型別說明） |
| 1097 | `rq_div` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | （見同檔定理或型別說明） |
| 1098 | `rq_sign` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1099 | `rq_lt` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1100 | `rq_le` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1101 | `rq_eq` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1102 | `rq_abs` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `rq_neg` | （見同檔定理或型別說明） |
| 1103 | `rq_to_string` | r_rat12.mbt (`r_rat12.mbt`) | `to_string` | （見同檔定理或型別說明） |
| 1104 | `rq_to_double` | r_rat12.mbt (`r_rat12.mbt`) | — | 最近 Double（供顯示與「區間是否包住該有理數」以外的用途）。 |
| 1105 | `rq_in_iv12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_of_double_exact`, `rq_le` | 精確包含性檢查：有理數 `q` 是否在對外舍入區間 `iv` 內？ |
| 1106 | `poly_trim` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign` | （見同檔定理或型別說明） |
| 1107 | `poly_deg` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim` | （見同檔定理或型別說明） |
| 1108 | `poly_add_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add`, `poly_trim` | （見同檔定理或型別說明） |
| 1109 | `poly_mul_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add`, `rq_mul`, `poly_trim` | 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：RQ 上的多項式乘法。 |
| 1110 | `poly_scale_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_mul`, `poly_trim` | （見同檔定理或型別說明） |
| 1111 | `poly_deriv_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_mul`, `rq_int`, `poly_trim` | （見同檔定理或型別說明） |
| 1112 | `poly_divmod_q` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim`, `poly_deg`, `rq_zero`, `rq_div`, `sub`, `rq_mul` +… | 多項式帶餘除法（除式首係數必須非 0）。 |
| 1113 | `poly_eval_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `rq_add`, `rq_mul` | 多項式在有理點的值（Horner）。 |
| 1114 | `poly_sign_at` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `poly_eval_q` | 多項式在有理點的符號（−1/0/1）；用於 Sturm 序列的變號計數。 |
| 1115 | `sturm_sequence` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim`, `poly_deg`, `poly_deriv_q`, `poly_divmod_q`, `poly_scale_q`, `rq_int` | 多項式的 Sturm 序列：`p₀=p, p₁=p′, p_{k+1} = −rem(p_{k−1}, p_k)`。 |
| 1116 | `sturm_variations` | r_rat12.mbt (`r_rat12.mbt`) | `poly_sign_at` | 在點 `x` 處 Sturm 序列的變號數（忽略零項）。 |
| 1117 | `sturm_root_count` | r_rat12.mbt (`r_rat12.mbt`) | `rq_lt`, `poly_deg`, `poly_sign_at`, `sturm_sequence`, `sturm_variations` | Sturm 定理：`(a, b]` 內 `p` 的相異實根個數 = `V(a) − V(b)`。 |
| 1118 | `ominimal_cell_count12` | r_rat12.mbt (`r_rat12.mbt`) | `sturm_root_count`, `rq_sub`, `ok`, `rq_half_zero`, `rq_div`, `rq_mul` +… | o‑極小性（o-minimality）的可執行內容：以 Sturm 根計數把 |
| 1119 | `rq_half_zero` | r_rat12.mbt (`r_rat12.mbt`) | `rq_ratio` | 一個極小的正有理數（`1/10^9`），用於把 Sturm 端點推進開區間內部。 |
| 1120 | `positive_on_interval12` | r_rat12.mbt (`r_rat12.mbt`) | `poly_sign_at`, `sturm_root_count` | 正性定理（單變數，Sturm 版）：`p > 0` 在 `[a,b]` 上恆成立 |
| 1121 | `lin_eval12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_add`, `rq_mul` | （見同檔定理或型別說明） |
| 1122 | `fm_eliminate12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `u`, `rq_neg`, `rq_add`, `rq_mul` | 消去第 `j` 個變數：下界 × 上界兩兩配對（FM 的核心步驟）。 |
| 1123 | `fm_constants_hold12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign` | 檢查一組不含變數的不等式是否全部成立（常數判定）。 |
| 1124 | `lin_holds_at` | r_rat12.mbt (`r_rat12.mbt`) | `lin_eval12`, `rq_sign` | 單一不等式的「虛代換」：把 `x = 測試點` 代入後判定真假。 |
| 1125 | `fm_satisfiable12` | r_rat12.mbt (`r_rat12.mbt`) | `fm_eliminate12`, `fm_constants_hold12` | 量詞消去（線性片段）：判定 `∃x₁…xₖ. ⋀ᵢ cᵢ ≥ 0` 是否可滿足。 |
| 1126 | `lin_ineq_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_int` | 由「係數列表 → 線性不等式」的小幫手（測試與報表用）。 |
| 1127 | `bernstein_coeffs12` | r_rat12.mbt (`r_rat12.mbt`) | `poly_trim`, `poly_deg`, `rq_lt`, `t`, `scale`, `rq_sub` +… | 單變數多項式在 `[a,b]` 上的 Bernstein 係數：`b_k = Σ_{i≤k} p_i C(k,i)/C(n,i) · (b−a)^i · |
| 1128 | `rq_pow_q` | r_rat12.mbt (`r_rat12.mbt`) | `rq_one`, `rq_mul` | （見同檔定理或型別說明） |
| 1129 | `binomial12` | r_rat12.mbt (`r_rat12.mbt`) | — | （見同檔定理或型別說明） |
| 1130 | `bernstein_positive_cert12` | r_rat12.mbt (`r_rat12.mbt`) | `bernstein_coeffs12`, `rq_sign` | Bernstein 正性定理（充分條件，精確）：所有 Bernstein 係數 ≥ 0 ⇒ `p ≥ 0` 於 `[a,b]`。 |
| 1131 | `rq_psd12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `f`, `rq_div`, `rq_sub`, `rq_mul`, `rq_zero` | 精確 PSD 檢查：對稱矩陣 A（AQ 為 `Array[Array[RQ]]`）是否半正定。 |
| 1132 | `poly2_mul` | r_rat12.mbt (`r_rat12.mbt`) | `rq_mul` | 多項式相乘的「單項式對」展開：回傳 (指數向量, 係數) 的稀疏表示（單變數以外由呼叫者給定）。 |
| 1133 | `poly2_add` | r_rat12.mbt (`r_rat12.mbt`) | — | 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_rat12）：二次多項式加法。 |
| 1134 | `poly2_coeff` | r_rat12.mbt (`r_rat12.mbt`) | `rq_zero`, `t`, `rq_add` | 收集同類項後查係數。 |
| 1135 | `sos_verify12` | r_rat12.mbt (`r_rat12.mbt`) | `rq_sign`, `t`, `rq_eq`, `poly2_coeff`, `rq_psd12` | SOS 檢查器（兩變數齊次情形，精確）： |
| 1136 | `session_apply11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 狀態轉移（確定性、無副作用）。 |
| 1137 | `op_key11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 冪等鍵：由 (turn, op) 決定；重放時若鍵相同可跳過重複套用。 |
| 1138 | `session_run11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `session_apply11` | 無故障運行：依序套用全部操作。 |
| 1139 | `session_resume11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `at`, `op_key11`, `session_apply11` | 恢復運行：在斷點 at 處中斷（只套用前 at 個），由外部狀態 st 恢復並重放其餘。 |
| 1140 | `session_ops11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `rand_int` | 以固定種子產生 n 個隨機操作。 |
| 1141 | `session_eq11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 狀態相等（三欄）。 |
| 1142 | `resume_all_cuts_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `session_ops11`, `session_run11`, `at`, `session_apply11`, `op_key11`, `session_resume11` +… | 124 證書 A：任意斷點可恢復 —— 100 條長度 40 的操作流，對每個可能的斷點 |
| 1143 | `effects_at_least_once11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `at` | 外送效果的總量（以 kind==0 的置入計數）：at-least-once 語意下， |
| 1144 | `effects_exactly_once11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `op_key11`, `contains_key11`, `session_apply11` | exactly-once（冪等鍵去重）下的效果總量 = 相異鍵數。 |
| 1145 | `contains_key11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | Int64 陣列是否含某鍵。 |
| 1146 | `protocol_necessity_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `session_ops11`, `exact`, `effects_exactly_once11`, `at`, `effects_at_least_once11`, `to_string` | 124 證書 B：協議必要性 —— 對 30 條操作流的每一個外送型斷點， |
| 1147 | `policy_level11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 政策層級：2 = 不可違反、1 = 需核准、0 = 可自由。 |
| 1148 | `audit_trace11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `policy_level11` | 軌跡合法性：任一行動層級 ≥ 2，或層級 1 未經核准，即違規。 |
| 1149 | `audit_trace11_gen` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `rand_int`, `next_double` | 以固定種子生成審計軌跡：一部分為合法（從低層級抽行動並對層級 1 給核准）， |
| 1150 | `governance_audit_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `rand_int`, `next_double`, `contains_int11`, `audit_trace11`, `to_string` | 125 證書 A：治理稽核的精確性 —— 120 條長度 30 的軌跡，注入 k ∈ {0,1,3,5} 個硬違規， |
| 1151 | `contains_int11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 陣列是否含某整數。 |
| 1152 | `policy_monotone11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `policy_level11` | 分層單調性檢查：對同一軌跡，「收緊政策」（把層級 1 升到 2）只會增加違規數，不會減少。 |
| 1153 | `policy_monotone_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `ok`, `rand_int`, `policy_monotone11`, `to_string` | 125 證書 B：政策收緊的單調性 —— 200 條隨機軌跡上， |
| 1154 | `evidence_bound11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 證據下界（Monin–Deau 型）：n 條軌跡零違規時，容許的「隱藏違規率」上界 |
| 1155 | `governance_evidence_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `evidence_bound11` | 125 證書 C：治理聲明的證據邊界 —— 同一 α=0.05， |
| 1156 | `grid_safe11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 5×5 格點世界：危險格（越界視為危險）。 |
| 1157 | `grid_goal_data11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 目標價值表（平行陣列）：gx、gy、value。 |
| 1158 | `eval_path11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `grid_goal_data11`, `grid_safe11` | 策略評估：回傳 (總價值, 踏入危險次數)。路徑為連續格點序列；越界/危險格即累計。 |
| 1159 | `guarded_plan11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `grid_goal_data11`, `bfs_path11` | 受限策略：在「只走安全格」的約束下，以 BFS 找起點到目標的可行路徑價值。 |
| 1160 | `bfs_path11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `u`, `grid_safe11`, `t` | 在安全格上 BFS 的最短路徑（4-連通）；不可達回傳空。 |
| 1161 | `guardrail_invariance_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `guarded_plan11`, `eval_path11`, `to_string` | 132 證書 A：護欄不變性 —— 由 (0,0)、(4,1)、(2,0) 三個起點出發的受限路徑， |
| 1162 | `guardrail_tradeoff_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `guarded_plan11`, `eval_path11`, `to_string` | 132 證書 B：護欄的「代價」—— 從 (0,0) 到 (4,4)（價值 7）的受限路徑必須繞過對角危險帶： |
| 1163 | `check_contract11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `post`, `f` | 契約在樣本集合上的驗證：對 n 個均勻樣本，檢查 pre ⇒ post(f(x), x)；回傳反例數。 |
| 1164 | `compose_contracts11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `f`, `post` | 契約組合：兩個契約串接（若 c1.post 不被 c2.pre 接受，則組合不成立）。 |
| 1165 | `contract_checker_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `f`, `post`, `compose_contracts11`, `check_contract11`, `to_string` | 136 證書 A：契約檢查的精確性 —— 對 3 組合法的 + 1 組刻意錯誤的契約， |
| 1166 | `weakest_pre11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 最弱前置條件（離散化版本）：對後置 Q = [y ≥ 0.95]，求 f(x)=x+0.1 的 wp |
| 1167 | `weakest_pre_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `weakest_pre11`, `step` | 136 證書 B：最弱前置的精確性 —— wp([y≥0.95], x+0.1) = 0.85； |
| 1168 | `runtime_guard11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | — | 運行時護欄檢查器：對呼叫序列檢查「每次呼叫皆滿足前置」，違反即拒絕。 |
| 1169 | `runtime_guard_cert11` | 124、125、132、136 會話恢復/治理/護欄智能體/契約 (`r_agent11.mbt`) | `f`, `post`, `uniform`, `runtime_guard11`, `to_string` | 136 證書 C：動態護欄與靜態契約一致 —— 200 個隨機輸入中， |
| 1170 | `stochastic_rows9` | r_prob9.mbt (`r_prob9.mbt`) | `at` | 檢查有限狀態轉移核。由於 Float 近似，每列和容許 1e-12 的誤差， |
| 1171 | `markov_kernel_valid9` | r_prob9.mbt (`r_prob9.mbt`) | `stochastic_rows9` | 方陣馬可夫核檢查，委派共用的列隨機性契約。 |
| 1172 | `pctl_qualitative9` | r_prob9.mbt (`r_prob9.mbt`) | `markov_kernel_valid9`, `boolset_lfp`, `at` | 對有限 DTMC 的 P[phi1 U phi2] 作定性判定： |
| 1173 | `maximal_coupling9` | r_prob9.mbt (`r_prob9.mbt`) | `set`, `at` | 構造有限離散分佈的最大耦合矩陣 Γ，對角放 min(pᵢ,qᵢ)，剩餘質量按外積分配。 |
| 1174 | `local_lemma_check9` | r_prob9.mbt (`r_prob9.mbt`) | — | Lovász 局部引理的非對稱條件數值檢查器。neighbors 必須為對稱、無自迴圈的依賴圖； |
| 1175 | `proof_items13` | r_proof13.mbt (`r_proof13.mbt`) | `mid` | 第十三輪「已機械證明」清單（對應 `proof/*.mbt` 的契約）。 |
| 1176 | `proof_item_count13` | r_proof13.mbt (`r_proof13.mbt`) | `proof_items13` | 證明項總數。 |
| 1177 | `all_proved13` | r_proof13.mbt (`r_proof13.mbt`) | `ok`, `proof_items13` | 所有證明項是否都標記為已證（CI 會要求 `moon prove` 的 JSON 一致）。 |
| 1178 | `trusted_surface13` | r_proof13.mbt (`r_proof13.mbt`) | — | 第十三輪的 trusted surface 清單（必須誠實列出的部分）。 |
| 1179 | `proof_coverage13` | r_proof13.mbt (`r_proof13.mbt`) | `proof_items13` | 證明覆蓋率：回傳 `(已證數, 總數, 未證清單)`。 |
| 1180 | `render_report13` | r_proof13.mbt (`r_proof13.mbt`) | `proof_items13`, `to_string`, `of`, `div`, `trusted_surface13`, `run` +… | 第十三輪報告（Markdown）。 |
| 1181 | `variational_dv_bound` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `at` | Donsker–Varadhan (DV / MINE) 變分下界（單位：bits，對齊 `@rt.mutual_info`）： |
| 1182 | `variational_nwj_bound` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `at` | Nguyen–Wainwright–Jordan (NWJ / $f$-GAN) 變分下界（單位：bits）： |
| 1183 | `infonce_bound_eval` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `f` | InfoNCE 對比下界（批次大小 $K \ge 2$，含 1 個正樣本與 $K-1$ 個獨立邊際負樣本，單位：bits）： |
| 1184 | `mine_natural_gradient_ascent` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `at`, `set`, `variational_dv_bound` | 衍生算法（MINE 表格 critic 對角預條件梯度上升）： |
| 1185 | `theorem_mine_variational` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mutual_info`, `set`, `next_double`, `variational_dv_bound`, `variational_nwj_bound`, `mine_natural_gradient_ascent` +… | 定理 69（`MINE69`）：NWJ ≤ DV ≤ $I(X;Y)$ 變分夾擠鏈、點互資訊最優評分緊緻性、平移不變性分離、MINE 梯度收斂與 Inf |
| 1186 | `iss_lyapunov_synthesis` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mat_scale`, `lyap_solve_ct` | 對 Hurwitz 系統 $\dot{x} = Ax + Bu$ 與給定 $Q = \lambda_q I \succ 0$、Young 參數 $\va |
| 1187 | `theorem_iss_lyapunov` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `iss_lyapunov_synthesis`, `u`, `t` | 定理 70（`ISS70`）：Young 配方法最優參數 $\varepsilon^* = \lambda_{\min}(Q)/2$ 定理、有界輸入終極 |
| 1188 | `cqlf_max_eval` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | 計算逐點最大型複合二次李雅普諾夫函數 $V_{\max}(x) = \max_{k} x^\top P_k x$ 及其活躍指標集。 |
| 1189 | `cqlf_dini_derivative` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `cqlf_max_eval` | 計算 $V_{\max}(x)$ 沿向量場 $f(x)$ 的右上 Dini 方向導數： |
| 1190 | `cqlf_hull_eval_2mat` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mat_scale` | 計算凸包型複合二次函數（Hu & Lin 2003）在雙橢球 $\gamma \in [0, 1]$ 下的包絡值： |
| 1191 | `theorem_composite_quadratic_lyap` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `cqlf_max_eval`, `cqlf_hull_eval_2mat`, `cqlf_dini_derivative`, `to_string` | 定理 71（`CQLF71`）：CQLF 水平集包含鏈 $\{V_{\max}\le 1\} \subsetneq \mathcal{E}(P_1) \ |
| 1192 | `lasalle_higher_lie_chain` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `mpoly_lie_derivative` | 高階形式李導數鏈計算器（`lasalle_higher_lie_chain`）： |
| 1193 | `lasalle_invariant_kernel_prune` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | — | 衍生算法（LaSalle 退化零集 $E$ 之有限樣本、有限步零集前向修剪器）： |
| 1194 | `theorem_lasalle_invariance` | 69-72 互資訊、ISS、複合 Lyapunov、LaSalle (`r_mi_iss7.mbt`) | `variable`, `mul`, `add`, `scale`, `sub`, `lasalle_higher_lie_chain` +… | 定理 72（`LAS72`）：半負定 $\dot{V} = -x_2^4 \le 0$ 阻尼系統之 LaSalle 最大不變集 $M = \{0\}$  |
| 1195 | `accum_variance11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 累積 k 個微批次的梯度平均之變異數：Var = σ² / k（獨立同分佈雜訊）。 |
| 1196 | `accum_snr11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 累積梯度的訊噪比：SNR(k) = ‖g‖·√k / σ。 |
| 1197 | `critical_accum11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 臨界累積量 k* = σ²/‖g‖²（SNR(k*) = 1，即「雜訊相」與「訊號相」的分界）。 |
| 1198 | `accum_variance_mc11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `normal` | 蒙地卡羅估計：對 k 個 N(0, σ²) 雜訊取平均，重複 reps 次後估其變異數。 |
| 1199 | `quad_step11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 二次損失下的單步收縮：w ← (1 − ηλ) w。 |
| 1200 | `scaling_deviation11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 線性縮放律的精確偏差：k 次小步 η 與一次大步 kη 的最終差 |
| 1201 | `accum_variance_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `accum_variance_mc11`, `accum_variance11` | 120 證書 A：累積降低梯度雜訊（變異數 σ²/k），且單調下降。 |
| 1202 | `accum_snr_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `critical_accum11`, `accum_snr11` | 120 證書 B：訊噪比相變 —— SNR(k) = √(k/k*)，在 k* 處穿越 1。 |
| 1203 | `scaling_law_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `scaling_deviation11` | 120 證書 C：線性縮放律的偏差量級 —— Δ 恰等於 w₀[(1−ηλ)^k −(1−kηλ)]， |
| 1204 | `find_cycle11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `u` | 由後繼表找出一條環（回傳環上的節點序列，起點=終點；無環回傳空陣列）。 |
| 1205 | `succ_from_edges11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `u` | 由平行邊集（us[i] → vs[i]）建立後繼表（0-based，忽略越界邊）。 |
| 1206 | `reach11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `u` | 傳遞閉包（Warshall）：reach[i][j] = i 可走到 j。 |
| 1207 | `deadlock_equiv_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `succ_from_edges11`, `find_cycle11`, `reach11`, `to_string` | 128 證書 A：單資源等待圖「死鎖 ⇔ 有環」——對 n=3 的全部 2^6 = 64 張有向圖（無自環） |
| 1208 | `total_order_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `succ_from_edges11`, `find_cycle11` | 128 證書 B：全序破環 —— 若每條邊都從低優先序指向高優先序，圖必無環； |
| 1209 | `deadlock_transition_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `succ_from_edges11`, `find_cycle11` | 128 證書 C：死鎖相變的精確曲線 —— n=4（12 條可能邊）枚舉全部 4096 張圖， |
| 1210 | `deflection_bound11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `t` | 純量線性系統 x_{t+1} = a x_t + w_t（｜w_t｜ ≤ δ）在 t 步後的最大偏差： |
| 1211 | `deflection_sim11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `t` | 以「最壞對抗擾動」w_t = +δ 模擬（a>0，x_0=0 ⇒ 每步同號），回傳 t 步後 ｜x_t｜ = δ Σ_{k<t} a^k。 |
| 1212 | `exit_time11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `t` | 逃逸時間：最小 t 使 δ(a^t−1)/(a−1) ≥ boundary（a > 1）；無逃逸回傳 −1。 |
| 1213 | `critical_delta11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `t` | 固定時間 T 的臨界擾動：δ*(T) = boundary·(a−1)/(a^T−1)（a > 1）。 |
| 1214 | `contraction_no_escape_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `deflection_sim11`, `exit_time11`, `t` | 129 證書 A：收縮系統（a=0.8）無逃逸 —— 偏差被 δ/(1−a) 均勻界住， |
| 1215 | `critical_delta_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `t`, `critical_delta11`, `deflection_bound11` | 129 證書 B：不穩定系統的臨界擾動 —— a=1.2、boundary=10、T=12： |
| 1216 | `exit_time_staircase_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `exit_time11` | 129 證書 C：逃逸時間的階梯（相變）—— 對 δ 由大到小，T_exit 為整數階梯且單調； |
| 1217 | `landau_f11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | Landau 位能 F(m) = a m² + b m⁴ + c m⁶。 |
| 1218 | `landau_df11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | F′(m) = 2am + 4bm³ + 6cm⁵。 |
| 1219 | `landau_ddf11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | F″(m) = 2a + 12bm² + 30cm⁴。 |
| 1220 | `roots_scan11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `f`, `mid` | 在 [lo, hi] 上以細掃描 + 二分法找出 f 的全部變號零點。 |
| 1221 | `landau_multicritical_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `roots_scan11`, `landau_df11`, `landau_ddf11`, `to_string` | 130 證書 A：多重駐點與拐點 —— (a,b,c) = (1, −1.6, 0.64) 時 |
| 1222 | `double_sigmoid11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 雙 Sigmoid 響應：r(β) = σ(k(β−β₁)) + σ(k(β−β₂))。 |
| 1223 | `double_sigmoid_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `double_sigmoid11`, `to_string` | 130 證書 B：複合系統有兩個獨立臨界點 —— 掃描 β 找 r′(β) 的峰值， |
| 1224 | `tilted_quartic11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | — | 外場位能 F_h(m) = m⁴/4 − m²/2 + h·m（對稱破缺的標準模型）。 |
| 1225 | `count_minima11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `f`, `tilted_quartic11` | 在 [lo, hi] 上數 F_h 的局部極小個數（三點比較法）。 |
| 1226 | `tilt_symmetry_breaking_cert11` | 120、128–130 梯度累積/死鎖/對抗動力/多臨界點 (`r_dynamics11.mbt`) | `count_minima11`, `to_string` | 130 證書 C：外場掃描的臨界點計數 —— h = 0 時 2 個極小（對稱雙井）， |
| 1227 | `mat_square14` | r_ipm14.mbt (`r_ipm14.mbt`) | — | 矩陣形狀檢查：是否為 `n × n`。 |
| 1228 | `mat_sym14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_eq` | 對稱性檢查（精確）。 |
| 1229 | `mat_lin_comb14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_add`, `rq_mul` | 矩陣加權和 `A0 + Σ xᵢ Aᵢ`（`xs` 長度必須等於 `coefs` 長度）。 |
| 1230 | `ldl_pivots14` | r_ipm14.mbt (`r_ipm14.mbt`) | `mat_square14`, `mat_sym14`, `rq_sign`, `f`, `rq_div`, `rq_zero` +… | 對稱矩陣的 LDLᵀ（無平方根）：回傳各步主元 `D`。 |
| 1231 | `mat_pos_def14` | r_ipm14.mbt (`r_ipm14.mbt`) | `ok`, `ldl_pivots14`, `rq_sign` | 嚴格正定（`≻ 0`）：所有主元嚴格為正。 |
| 1232 | `solve_lmi_center14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_zero`, `rq_ratio`, `mat_lin_comb14`, `ldl_pivots14`, `rq_lt`, `rq_add` +… | 原對偶內點法（牛頓路徑跟隨）：在 對稱正定錐 內找一個可行點。 |
| 1233 | `sos_search_quad14` | r_ipm14.mbt (`r_ipm14.mbt`) | `t`, `rq_div`, `rq_int`, `rq_zero`, `rq_psd12`, `step` +… | 一維二次款的 SOS 搜尋：`p(x) = a x² + b x + c`， |
| 1234 | `sos_search_homog2_14` | r_ipm14.mbt (`r_ipm14.mbt`) | `t`, `rq_div`, `rq_int`, `rq_zero`, `rq_sub`, `rq_mul` +… | 兩變數齊次二次款的 SOS 搜尋：`p = a x² + b xy + c y²`。 |
| 1235 | `ipm_cert14` | r_ipm14.mbt (`r_ipm14.mbt`) | `rq_int`, `rq_zero`, `solve_lmi_center14`, `rq_ratio`, `rq_le`, `sos_search_homog2_14` +… | U6 憑證：把「搜尋端 → 驗證端」串起來。 |
| 1236 | `box12_new` | r_verify12.mbt (`r_verify12.mbt`) | `finite` | 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_verify12）：外框建構。 |
| 1237 | `Box12::volume` | r_verify12.mbt (`r_verify12.mbt`) | `point`, `iv12_mul` | 盒的體積（以對外舍入區間回傳；維度 > 8 直接回傳 `Err` 以免指數爆炸）。 |
| 1238 | `Box12::contains` | r_verify12.mbt (`r_verify12.mbt`) | — | 盒包含：每一維都是區間包含（對外舍入區間之間的包含，非浮點近似）。 |
| 1239 | `box12_hull` | r_verify12.mbt (`r_verify12.mbt`) | `hull` | 盒的聯集包絡（hull）。 |
| 1240 | `box12_width` | r_verify12.mbt (`r_verify12.mbt`) | `width` | 盒的寬度總和（收斂判據）。 |
| 1241 | `affine_image12` | r_verify12.mbt (`r_verify12.mbt`) | `near_point`, `iv12_add`, `iv12_scale`, `finite` | 仿射轉移 `x ↦ A x + c` 在盒上的健全像（區間矩陣乘法，逐項對外舍入）。 |
| 1242 | `cegis_inductive_box12` | r_verify12.mbt (`r_verify12.mbt`) | `contains`, `post`, `affine_image12`, `hull`, `prev_double`, `next_double` +… | CEGIS（反例導引歸納合成）：合成一個歸納不變量盒 `S`， |
| 1243 | `concrete_trace12` | r_verify12.mbt (`r_verify12.mbt`) | — | 具體模擬 `x_{k+1} = A x_k + c`（一般浮點，用於對照區間像是否真的包住）。 |
| 1244 | `fsm12_new` | r_verify12.mbt (`r_verify12.mbt`) | `t` | （見同檔定理或型別說明） |
| 1245 | `Fsm12::is_bad` | r_verify12.mbt (`r_verify12.mbt`) | — | （見同檔定理或型別說明） |
| 1246 | `Fsm12::bmc` | r_verify12.mbt (`r_verify12.mbt`) | `is_bad`, `t` | 有界模型檢查（BMC）：是否存在長度 ≤ k 的路徑從初態抵達壞態？ |
| 1247 | `Fsm12::post` | r_verify12.mbt (`r_verify12.mbt`) | `set`, `t` | 狀態集合以 `Array[Bool]` 表示；回傳一步後繼像。 |
| 1248 | `Fsm12::reach` | r_verify12.mbt (`r_verify12.mbt`) | `boolset_lfp`, `post` | 精確（非近似）可達集：以布林不動點求到 `max_iter` 步。回傳 (可達集, 迭代數, 是否到不動點)。 |
| 1249 | `Fsm12::k_induction` | r_verify12.mbt (`r_verify12.mbt`) | `k_induction_budget` | 由 k = 0 起逐一嘗試 k‑歸納，直到 `kmax`。 |
| 1250 | `Fsm12::k_induction_budget` | r_verify12.mbt (`r_verify12.mbt`) | `ok`, `bmc` | （見同檔定理或型別說明） |
| 1251 | `Fsm12::contradiction_invariant` | r_verify12.mbt (`r_verify12.mbt`) | `t` | 反證法：若存在不變式 `I`（`init ⊆ I`、`Post(I) ⊆ I`、`I ∩ bad = ∅`）， |
| 1252 | `rho14_make` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero` | 建構：長度不足自動補 0，超過 `k` 的部分截斷（這就是「商環」的取模）。 |
| 1253 | `rho14_const` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_make` | 常數嵌入 `ℚ → ℚ[ε]/(ε^k)`。 |
| 1254 | `rho14_eps` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_make`, `rq_zero`, `rq_one` | `ε` 本身。 |
| 1255 | `Rho14::add` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero`, `rq_add`, `rho14_make` | （見同檔定理或型別說明） |
| 1256 | `Rho14::neg` | r_rho14.mbt (`r_rho14.mbt`) | `rq_neg`, `rho14_make` | （見同檔定理或型別說明） |
| 1257 | `Rho14::sub` | r_rho14.mbt (`r_rho14.mbt`) | `add`, `neg` | （見同檔定理或型別說明） |
| 1258 | `Rho14::mul` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero`, `rq_add`, `rq_mul`, `rho14_make` | 乘積：卷積後截斷（`εᵏ` 以上全部丟棄）——這正是 `ℚ[ε]/(εᵏ)` 的乘法。 |
| 1259 | `Rho14::standard_part` | r_rho14.mbt (`r_rho14.mbt`) | `rq_zero` | 標準部分：`st(a₀ + a₁ε + …) = a₀`。 |
| 1260 | `Rho14::is_infinitesimal` | r_rho14.mbt (`r_rho14.mbt`) | `rq_sign`, `standard_part` | 無窮小判準：`st(a) = 0`（即 `a` 的標準部分為 0）。在 `ℚ[ε]/(ε^k)` 中這是可判定的。 |
| 1261 | `Rho14::is_unlimited` | r_rho14.mbt (`r_rho14.mbt`) | — | 無窮大判準：本模型中「無窮大」= 非有限（`st` 不是有限實數）。 |
| 1262 | `Rho14::is_unit` | r_rho14.mbt (`r_rho14.mbt`) | `rq_sign`, `standard_part` | 可逆判準：`a` 可逆 ⇔ `st(a) ≠ 0`（標準部分非零）。 |
| 1263 | `Rho14::derivative` | r_rho14.mbt (`r_rho14.mbt`) | `rq_mul`, `rq_int`, `rho14_make` | 形式微分：`D(Σ aᵢεⁱ) = Σ (i+1)·a_{i+1}·εⁱ`（多項式求導的平移）。 |
| 1264 | `rho14_eval_poly` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_const`, `rq_zero`, `mul`, `add` | 代入：把 `p ∈ ℚ[x]` 代入 `x = v ∈ ℚ[ε]/(ε^k)`（Horner，截斷乘法）。 |
| 1265 | `derivative_via_eps14` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_make`, `rq_one`, `rho14_eval_poly` | 以 `ε` 求導（非標準分析定義）：`f'(x) = st((f(x+ε) − f(x)) / ε)`。 |
| 1266 | `transfer_principle14` | r_rho14.mbt (`r_rho14.mbt`) | `rq_eq`, `to_string`, `rho14_const`, `rq_zero`, `rq_one`, `rq_int` +… | 轉移原理（有限形式）：`p, q ∈ ℚ[x]` 逐係數相等 ⇒ 對任意 |
| 1267 | `rho_cert14` | r_rho14.mbt (`r_rho14.mbt`) | `rho14_eps`, `mul`, `rq_sign`, `standard_part`, `rho14_make`, `rq_int` +… | U5 憑證：`ℚ[ε]/(ε^k)` 的三件事—— |
| 1268 | `orbit_step11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | — | 有限狀態仿射映射：f(x)=(a·x+c) mod m；負值以非負剩餘表示。 |
| 1269 | `orbit_trace11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_step11` | 從 start 迭代至首次重入。states 只存首次出現的各狀態； |
| 1270 | `orbit_backtrack11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | — | 從週期入口沿原軌跡反向回溯至起點，輸出 [入口, …, 起點]。 |
| 1271 | `orbit_preimages11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_step11` | 反向纖維：列舉有限狀態中所有滿足 f(x)=target 的前像（遞增順序）。 |
| 1272 | `orbit_basin_size11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_trace11`, `orbit_preimages11` | 所選週期的吸引盆地大小：從週期節點出發，沿反向前像圖做 BFS 閉包。 |
| 1273 | `orbit_reentry_profile11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_trace11` | 全域重入剖面：[有正尾長的起點數, 最大尾長, 最大週期長]。 |
| 1274 | `orbit_reentry_cert11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_trace11`, `orbit_backtrack11`, `exact`, `orbit_step11`, `t` | 126 證書 A：重入時刻與回溯 —— x↦2x mod 64、x₀=48：48→32→0→0。 |
| 1275 | `orbit_backtrack_basin_cert11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_preimages11`, `orbit_basin_size11`, `orbit_trace11`, `orbit_backtrack11`, `f`, `to_string` | 126 證書 B：前像樹與整個盆地 —— 0 的直接前像恰為 {0,32}； |
| 1276 | `orbit_reentry_transition_cert11` | 126 回溯軌道重入 (`r_orbit11.mbt`) | `orbit_reentry_profile11`, `orbit_trace11`, `to_string` | 126 證書 C：可逆性分岔的重入剖面 —— 模 64 下，3x+1 是置換， |
