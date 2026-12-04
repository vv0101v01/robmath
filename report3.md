# RoB-Math 第三輪報告：名詞 31–45（可達性・不變量・Lipschitz・風險保證）

> **第九輪審計更正：** 本文件保留當時結果；下文「全部解除」「精確／健全證書」等字樣不能解讀為一般性或浮點舍入認證。各項仍有的前提、限制和修正請以 [report9.md](report9.md) 為準。

> 對應 `README.mbt.md`（名詞 1–15）與 [`report2.md`](report2.md)（名詞 16–30）。
> 本輪 15 個名詞全部落在**同一條數學主線**上：*「集合怎麼在動力系統下移動、怎麼停住、怎麼被量化成機率保證」*。
> 所有數字都是 `moon run robmath/cli -- report`（以及 `zono31`/`reach34`/`inv37`/`lip40`/`risk43`）的**執行結果**，
> 表格由 `docs/functions.md`（343 個函式、靜態抽取）與 `docs/auto_report.md`（283 行、11 節）自動生成，不手寫數字。

## 0. 驗收現況（第三輪終態）

| 項目 | 結果 |
|---|---|
| `moon check --deny-warn` | **0 警告 0 錯誤**（含新模組 4 檔） |
| `moon test` | **56 / 56 通過**（第二輪 49 → +7 個第三輪測試組） |
| 定理套件 `cli suite` | **106 / 106 通過**（第二輪 96 → +10 條：ZONO/HJ/SUP/FWBW/CTRL/INV/FINV/CINV/LIP/COV） |
| `cli bb5` | S(5)=47,176,870、Σ=4098（仍與文獻一致，未被本輪改動破壞） |
| 覆蓋率 | robmath 非測試碼 **9,444** 行、未覆蓋 **486** 行 ≈ **94.9%** |
| 需求表 | `docs/requirements.md` **45 列**（1–45，編號連號無缺） |
| 函式表 | `docs/functions.md` **343** 個公開函式（含本輪 49 個新函式） |
| 子命令 | **23** 個（新增 `zono31` `reach34` `inv37` `lip40` `risk43`） |

## 1. 主線：四族名詞如何接起來

```text
      名詞 31 Zonotope 集合傳播        名詞 32 HJ 值函數            名詞 33 支援函數
   c + Σαⱼgⱼ（線性像／Minkowski 封閉）  V(t,x) 的零次水平集       h_K(ℓ)=sup ℓᵀx（對偶座標）
              │                            │                          │
              ├──── 名詞 34 前向可達 Reach_k = Post^k(X₀) ─────────────┤
              │                            │                          │
              └──── 名詞 35 後向可達 Pre^k(B)（與 34 互為伴隨）─────────┘
                                           │
                    名詞 36 可控性（Kalman 秩 ⟺ PBH ⟺ 可達域維度）
                                           │
        名詞 37 歸納不變量（命題層）→ 名詞 38 前向不變集（Nagumo）→ 名詞 39 控制不變集（viability kernel）
                                           │
        名詞 40 全域 Lipschitz → 41 局部 Lipschitz → 42 單側 Lipschitz（誤差膨脹與收斂的共同貨幣）
                                           │
        名詞 43 邊際覆蓋 → 44 條件覆蓋 → 45 選擇性風險（把「保證」量化成機率）
```

三條「從計算推論出定理」的具體痕跡（本輪的寫作重點）：

1. **Zonotope 之所以能算**：因為 `L(Z)=(Lc,LG)`、`Z₁⊕Z₂=(c₁+c₂,[G₁ G₂])` 對**精確集合**成立（不是近似），
   所以誤差只來自最後的「盒近似」一步 —— 定理 `Z1/Z2` 用逐元素殘差與隨機頂點取樣把它釘死（殘差 `0`、越界 `0` 次）。
2. **HJ 與區間抽象是同一件事的兩種編碼**：HJ 的上風更新是**凸組合**（`c=|f|Δt/h ≤ 1`），
   因此算子非擴張 —— 這正好解釋為何 `HJ ⊇ 區間盒 ⊇ 精確集` 三者方向一致（定理 `HJ2`：差值 `2.0 → 0.42` 且從不增加）。
3. **覆蓋率是「計數」而不是「分布」**：conformal 的 `q̂` 只用整數 rank `⌈(n+1)(1−α)⌉`，
   所以 `α` 的連續變動只會產生**樓梯**（實測 40 個 α 只 5 個相異 `q̂`、與 rank 公式 0 次不符）；
   而一旦要求「逐 x 的條件覆蓋」，全域 `q̂` 立刻破功（層間落差 `0.300`）⇒ 必須分層或棄權（名詞 44/45）。

## 2. 名詞 31–45：表格（函式功用／依賴函式／相關定理／簡介）

> 「依賴函式」= 本專案內被呼叫的函式（RoB 的 `@rt.*` 另列在「簡介」）；
> 「相關定理」= `cli suite` 中的標籤，全部可執行、全部通過。

| # | 名詞 | 函式功用 | 依賴函式 | 相關定理 | 簡介 |
|---|---|---|---|---|---|
| 31 | Zonotope 集合傳播 | `zono_from_box`／`zono_to_box`／`support_zono`／`zono_area_2d`／`atan2_approx`／`zono_vertex`／`theorem_zonotope` | `center`·`radii`·`volume`·`contains`·`mat_vec`·`support_zono` | **ZONO**（Z1–Z3） | `Z=c+{Σαⱼgⱼ}`；線性像與 Minkowski 和對精確集合封閉，誤差只出現在盒近似。走 RoB `zono_new/linear_map/minkowski/interval_hull/reduce_box`，另以「極角排序＋鞋帶公式」算真實面積當分母 |
| 32 | Hamilton–Jacobi 可達集 | `hj_profile`／`hj_evolve`／`hj_stats`／`hj_l1_diff`／`hj_reach_1d`／`theorem_hj` | `max_abs_diff`·`@math.log2` | **HJ**（HJ1–HJ2） | 值函數 `V`（−1 內／+1 外）以半 Lagrangian 上風推進；`V<−0.5` 即視為可達。量到 L¹ 收斂階 `p=0.709`，並證明更新算子非擴張 |
| 33 | 支援函數與多面體逼近 | `support_box`／`support_zono`／`support_polytope`／`theorem_support_function` | `zono_to_box`·`theorem_*` 共用 `support_zono` | **SUP**（SF1–SF3） | `h_K(ℓ)=sup_{x∈K}ℓᵀx`；Zonotope／盒有閉式，多面體走 RoB `polytope_pgd_min`（`Q=0`、`c=−ℓ`）。Minkowski 加法性殘差 `0`（等式），盒近似只在座標方向緊（平均間隙 0.13） |
| 34 | 有限時間前向可達集 | `forward_reach_linear`／`forward_reach_nonlinear`／`DynSys::new/linear`／`Box::*` | `mat_vec`·`Box::new`·`radii` | **FWBW**（FW1） | 線性用 RoB `zono_flowpipe` 逐層傳播；非線性用「中心軌跡＋Jacobian 誤差盒」`r⁺=r+Δt(‖J‖r+½Lr²)`。收縮系統半徑 `0.100→0.025` |
| 35 | 後向可達集 | `bkwd_reach_bs`／`@rt.graph_cpre` | `graph_cpre` | **FWBW**（BW1） | `Pre(S)=⋃_u cpre_u(S)`；與前向模擬交叉驗證伴隨關係 `X₀∩Pre^k(B)≠∅ ⟺ 前向可達`，40/40 一致 |
| 36 | 可控性與可達域 | `controllability_matrix`／`rank_numeric`／`theorem_controllability` | `mat_vec`·`rank_numeric`·`Rng` | **CTRL**（CT1–CT3） | Kalman 矩陣 `C=[B,AB,…,A^{n−1}B]` 的數值秩（列主元高斯消去）＋ 2×2 解析 PBH；可達域維度 = `rank C` |
| 37 | 歸納不變量 | `inductive_invariant_holds`／`theorem_inductive_invariant` | RoB `inv_check_step`·`k_induction_verify`·`BitGraph::new` | **INV**（IN1–IN2） | `x₀∈I ∧ Post(I)⊆I`；樣本層用 RoB `inv_check_step`，有限狀態用 `k_induction_verify` 掃 k=1..4（20 圖中 2 圖需 k>1） |
| 38 | 前向不變集 | `nagumo_check`／`theorem_forward_invariant` | RoB `nagumo_pos_inv`·`polytope_new`·`polytope_max_violation` | **FINV**（FI1–FI2） | 多面體的 Nagumo 條件（作用面 `aᵢᵀf(x)≤0`）＋ 12 條 400 步軌跡交叉驗證：判準與模擬一致（菱形通過且全留、偏心盒違反且全逃逸） |
| 39 | 控制不變集 | `viability_kernel`／`popcount`／`theorem_control_invariant` | RoB `graph_cpre`（`popcount` 已上移至 `r_core`） | **CINV**（CI1–CI3） | `W(K)=K∩cpre(K)` 的最大不動點（Knaster–Tarski）；`|K|=20` vs 無控制不變集 `6`（控制買回 14 個狀態） |
| 40 | 全域 Lipschitz 常數 | `global_lipschitz`／`verify_lipschitz_pairs`／`theorem_lipschitz` | RoB `spectral_norm`·`lip_verify_pair`·`lip_compose`·`banach_contract` | **LIP**（LP1、LP4） | `L*=sup‖J‖₂`：2500 格點取 sup（`1.2499`）、3000 對隨機點量實測（`1.2193`，緊度 `0.976`）；Banach 第 10 步 `1.95e−3 ≤ 界` |
| 41 | 局部 Lipschitz 條件 | `local_lipschitz`／`@rt.lip_local_inf_norm` | RoB `spectral_norm`·`Rng` | **LIP**（LP1 的局部版） | 球 `B(x₀,r)` 上的 `L_B`；`L_B` 隨半徑單調不減，`sup_B L_B = L*`（測試鎖定單調性） |
| 42 | 單側 Lipschitz 條件 | `one_sided_lipschitz`／`scalar_one_sided` | `one_sided_lipschitz`·`@rt.lip_verify_pair` | **LIP**（LP2–LP3） | `⟨f(x)−f(y),x−y⟩≤L₋|x−y|²`；旋轉場 `L=1` 但 `L₋=0`；`f=−x³` 的 `L₋=0` 而全域常數無窮 ⇒ 單側嚴格更弱 |
| 43 | 邊際覆蓋率 | `marginal_coverage`／`interval_cover`／`theorem_risk_coverage` | RoB `conformal_quantile` | **COV**（RC1） | `q̂`＝排序後第 `⌈(n+1)(1−α)⌉` 個；實測覆蓋 `0.9025`（α=0.1），α 掃描與 rank 公式 0 次不符 |
| 44 | 條件覆蓋率 | `stratum_coverage`／`conditional_coverage` | RoB `conformal_quantile` | **COV**（RC2–RC3） | 共用全域 `q̂` 時層間落差 `0.300`（最差層 0.70 ≪ 0.9）⇒ 邊際 ⇏ 條件；分層後落差 `0.010`、整體 `0.9125` |
| 45 | 選擇性風險界限 | `selective_risk_bound` | RoB `selective_abstain`·`selective_risk`·`rcps_hoeffding_ucb` | **COV**（RC4） | `g(x)=accept iff conf≥τ`；τ 掃描接受率 `1.000→0.590`、風險 `0.098→0.000`，Hoeffding UCB 保守 5/5 |

### 2.1 輔助型別與工具（同樣走 RoB，不重複造輪）

| 名稱 | 功用 | 依賴 | 說明 |
|---|---|---|---|
| `DynSys`（`new`/`linear`） | 系統描述（`f`、`g`、`Jacobian`） | `mat_vec` | 讓 31–42 共用同一份系統定義，避免每個名詞各寫一次動力學 |
| `Box`（`new`/`center`/`radii`/`volume`/`contains`） | 區間盒與其測度 | — | 與 RoB `Interval` 語義一致；`zono_from_box`/`zono_to_box` 為兩者互轉 |
| `rank_numeric` | 數值秩（列主元消去） | — | 供名詞 36 的 Kalman 秩與 PBH 測試 |
| `atan2_approx` | 兩參數反正切 | `@math.atan` | 標準庫無 `atan2`；用於 `zono_area_2d` 的極角排序 |
| `sorted_copy`／`max_abs_diff`／`popcount` | 排序／`‖·‖∞`／位元計數 | — | 覆蓋率、HJ 非擴張、k-歸納與核共用；`popcount` 已上移 `r_core` 消除重複 |

## 3. 名詞 31–45：計算機定義 → 定理 → 演算法的完整對照

| # | 計算機定義（實作） | 數學定義 | 演算法（怎麼算、怎麼驗） | 定理與實測 |
|---|---|---|---|---|
| 31 | `zono_from_box`／`zono_linear_map`／`zono_minkowski`／`zono_reduce_box` | `Z=c+{Σ_{j≤p}αⱼgⱼ:αⱼ∈[−1,1]}`、`L(Z)=(Lc,LG)`、`Z₁⊕Z₂=(c₁+c₂,[G₁G₂])` | 走 RoB 四個 `zono_*`；2 維用「極角排序→鞋帶公式」算**真實面積**當分母；Z2 用隨機頂點 `c+Σ±g` 取樣檢查包含性 | Z1 殘差 `0.000000000`；Z2 越界 `0` 次（200 組×8 頂點）；Z3 盒近似體積比 `14.21`（近退化樣本已排除，只統計面積 > 2 的 Zonotope） |
| 32 | `hj_profile`／`hj_evolve`／`hj_stats` | `V(t,x)`：`−1` 在可達集內、`+1` 在外；`V̇=0`；可達集 `={V<−0.5}` | 半 Lagrangian 上風：`Vᵢ←Vᵢ+c(V_up−Vᵢ)`，`c=|f|Δt/h≤1`（凸組合 ⇒ 有界）；網格 32/64/128/256 的 `L¹` 差做 Richardson 量階 | HJ1 `p=0.709`（`d₁=0.38`、`d₂=0.22`）；細網格長度 `0.3125`（解析 `0.32974`），未誤觸不安全集；HJ2 非擴張 `2.0→0.4245`、增量 `0` |
| 33 | `support_zono`／`support_box`／`support_polytope` | `h_K(ℓ)=sup_{x∈K}ℓᵀx`；`h_Z=ℓᵀc+Σⱼ|ℓᵀgⱼ|`；`h_B=Σᵢmax(ℓᵢloᵢ,ℓᵢhiᵢ)` | 閉式直接算；多面體走 RoB `polytope_pgd_min(Q=0, c=−ℓ)` 得極點；200 組×8 方向量加法性與盒間隙 | SF2 殘差 `0`（等式成立）；SF3 平均間隙 `0.1318`、最小 `0`（僅座標方向相等） |
| 34 | `forward_reach_linear`／`forward_reach_nonlinear` | `Reach_k=Post^k(X₀)`；非線性 `Reach_{k+1}=Reach_k+Δt f+誤差盒` | RoB `zono_flowpipe`；誤差盒由 `‖J‖` 與 Lipschitz 界膨脹（`½Lr²` 為高階項） | FW1 半徑 `0.100→0.0248`（收縮系統單調收緊）；非線性 5 步體積單調不減（測試） |
| 35 | `bkwd_reach_bs` | `Pre(X)={x:f(x)∈X}`、`Pre^k(B)` | RoB `graph_cpre` 迭代 + 前向模擬交叉驗證（伴隨關係） | BW1 一致 `40/40`；後向最長迭代 `4 ≤ |S|=6` |
| 36 | `controllability_matrix`／`rank_numeric` | `rank[B,AB,…]=n ⟺ 可控`；PBH `rank[λI−A,B]=n ∀λ` | 建 C → 列主元高斯消去求秩；2×2 解析特徵值做 PBH；隨機控制序列估計可達散佈 | CT1/CT2 一致 `3/3`；CT3 可控者維度 2、不可控者維度 1（`rank C`） |
| 37 | `inductive_invariant_holds` | `x₀∈I ∧ Post(I)⊆I`；k-歸納為 `k` 步緩衝版 | RoB `inv_check_step`（樣本）+ `k_induction_verify`（位元圖） | IN1 `|x|≤1` 對 `ẋ=0.5x` 為偽（反例索引 `17`）、`x≥0` 為真；IN2 分佈 `[15,3,2,0,0]` ⇒ 2/20 需 k>1 |
| 38 | `nagumo_check` | `S={x:aᵢᵀx≤bᵢ}` 前向不變 ⟺ 作用面 `aᵢᵀf(x)≤0` | 邊界 16 方向射線二分取樣 → RoB `nagumo_pos_inv`；另跑 12 條 400 步軌跡 | FI1 判準與模擬一致 `1/2`（菱形：真/全留；偏心盒：約束 3 違反/全逃） |
| 39 | `viability_kernel`／`popcount` | `∀x∈S∃u:f(x,u)∈S`；核 = `W(K)=K∩cpre(K)` 最大不動點 | 5×5 網格 + 4 方向控制 → RoB `graph_cpre` 迭代到不動點 | CI1 收斂 `1` 步（≤ |S|=25）；CI2 `|K|=20 > |I|=6`；CI3 嵌套單調成立 |
| 40–42 | `global_lipschitz`／`local_lipschitz`／`one_sided_lipschitz`／`scalar_one_sided` | `L=sup‖J‖₂`；`L_B` 局部；`L₋=sup⟨Δf,Δx⟩/|Δx|²` | 2500 格點 sup、3000 對實測比值、球內隨機取樣、純量細網格差商 | LP1 `1.2499` vs `1.2193`（0.976）；LP2 旋轉場 `L₋=0`；LP3 `−x³` 的 `L₋=0` 而斜率可達 12；LP4 `0.30`、Banach `1.95e−3` |
| 43–45 | `marginal_coverage`／`conditional_coverage`／`stratum_coverage`／`selective_risk_bound` | `P(Y∈C(X))≥1−α`；`P(Y∈C(X)|X=x)≥1−α`；`R(g)=E[ℓ·1{acc}]/P(acc)` | RoB `conformal_quantile`（rank 公式）＋ `selective_abstain/risk` ＋ `rcps_hoeffding_ucb` | RC1 `0.9025`、rank 公式 0 次不符、樓梯 5 級；RC2 落差 `0.300`；RC3 `0.9125`、落差 `0.010`、寬度 `1.782→1.435`；RC4 接受率 `1.000→0.590`、風險 `0.098→0.000`、UCB 保守 5/5 |

## 4. 除錯實錄（第三輪，14 條）

每一條都是本輪**真實踩到**的錯誤；「原因 → 修法」可讓後來者少走一次。

| # | 症狀 | 原因 | 修法 |
|---|---|---|---|
| 1 | `parse error, unexpected token '->'`（`let f = (x : Double) -> Double { … }`） | 本工具鏈閉包必須帶 `fn` 關鍵字，否則 `(x : Double)` 被當成括號表達式 | 全部改 `let f = fn (x : Double) -> Double { … }` 或 `(x : Double) => …` |
| 2 | 記錄字面量的 `holds:` 報「no record definition with fields holds」 | 欄位值**不能跨行**（沒有括號包住時 `&&` 續行會結束字面量） | 多行條件統一包成 `holds: (… && … && …),` 單行，或在外層加括號 |
| 3 | `Result[Array[UInt64], String]` 在**多行參數**的函式上報 `Parse error, infix 1`，但同樣簽名換成 `Int32`/`Double` 就正常 | 編譯器在「多行簽名 + `Array[T]` 回傳」組合下的解析缺陷（已用最小案例確認與內容無關） | 把該函式的參數簽名壓成**單行**（`fn f(rf : … , …) -> Result[Array[UInt64], String]`）即可 |
| 4 | `unused_mut`：`let mut samples = []` 之後只 `push` | 1.0 RC 起「只 push 不改綁定」不算使用可變性 | 改 `let samples = []`；反之若整段被刪掉就會變 `unused_value` |
| 5 | `for … { … ; let b = … }` 報「for loop is expected to yield (Double, Double)」 | MoonBit 的 `for` 是**表達式**，最後一句若是有值的 `let`，其型別被當成迴圈值 | 迴圈最後一句改成語句（或把取值移出迴圈） |
| 6 | `cubic_pairs` 等樣本變數「未使用」 | 改寫 LP3 後舊分支成了死碼 | 直接刪除死碼（本輪共刪 3 處：`cubic` 閉包、`gap_strat_stub`、重複的 `let f`） |
| 7 | HJ 可達集長度 `8.125`（解析 `0.32974`） | 上風差分寫成 `v − dt/h·f·Δv` 後再取 `min`，在 `|f|` 大處超出 CFL 而發散 | 改寫成**凸組合** `v + c(v_up − v)`（`c ≤ 1` 時值域恆在 `[−1,1]`），並保留 `min` 語義於 `V<−0.5` 判定 |
| 8 | HJ 收斂階 `0.000`（`d1`、`d2` 異常大） | `hj_l1_diff` 的取樣比例用 `fine.length()/coarse.length()`，整數除法把 `(n+1)` 比例算成 `1` | 改用 `(n_fine−1)/(n_coarse−1)`，階數回到 `0.709` |
| 9 | Z2 包含性違反 19→39 次 | 拿「和」的盒包絡去比**單一分量**的盒上界，但 Z₂ 自己的盒包絡多算了 `2|G₂|₁` | 比較對象改為 `max(盒₁, 盒₂)` 的逐維上界，並改以**隨機頂點取樣**檢查 `c₁+c₂+Σ±g₁+Σ±g₂ ∈ 盒(和)`（違反 0 次） |
| 10 | Z3 體積比 `6021`（無意義） | 生成元幾乎平行 ⇒ 真實面積 ≈ `1e−6`，比值爆炸 | 只統計真實面積 `> 2` 的樣本（並在註記中說明排除規則），比值 `14.21` |
| 11 | LP1「緊度 0.866」被判失敗 | 400 個隨機點不足以採到 `‖J‖₂` 的上確界（`[−3,3]²` 的峰值在格點上） | 改 2500 個 50×50 格點取 sup、3000 對量實測 ⇒ 緊度 `0.976`（容差 2%） |
| 12 | LP3 單側常數 `−0.0053` 被判失敗 | 把「單側常數」誤用成「隨機點對的最大比值」，樣本沒採到 `x=0` 附近的 `sup f'` | 改寫 `scalar_one_sided`（細網格差商）⇒ `−0.0001 ≈ 0`，並在註記寫清楚「`L₋=0` 而全域常數無窮」 |
| 13 | RC4 接受率一直是 `0.000` | `rcps_hoeffding_ucb` 的參數順序是 `(rf, losses, alpha, delta)`，我誤傳 `(rf, losses, delta, 1.0)` ⇒ 每次 `Err` 被吞成 `0` | 修正呼叫並保留 `Err` 分支（全棄權時 `selective_risk` 依契約回 `Err`，測試已鎖定） |
| 14 | RC1 掃 40 個 α 得到 **40** 個相異 `q̂` | α 掃描步長 `0.0025` 遠大於樓梯寬度 `1/(n+1)=0.0025`（兩種效應混在一起，量到的不是樓梯） | 步長改 `0.00025`（0.1×樓梯）⇒ 5 個相異值，並新增「與 rank 公式逐點比對」（0 次不符） |

另外兩件**不是錯誤但值得記錄**的觀察：

- **`support_polytope` 的 `Q` 必須是零矩陣**：RoB `polytope_pgd_min` 解的是 `½xᵀQx+cᵀx`，
  若沿用 `Q=I` 就變成「最小範數點」，`h(ℓ)` 會算出 `‖ℓ‖₂` 而非 `|ℓ₁|+|ℓ₂|`（`1.0` vs `1.4`，測試抓到了）。
- **`conformal_quantile` 有硬性下限**：`rank>n` 直接 `Err`，所以「每層至少 10 個樣本（α=0.1）」是測試的前提，
  否則分層覆蓋的測試會在不該失敗的地方失敗（本輪已寫進測試註解）。

## 5. 去重・減技術債・清死碼

| 動作 | 內容 | 效果 |
|---|---|---|
| **去重 1** | `popcount` 從 `r_inv3.mbt` 上移到 `r_core.mbt` | 名詞 37/39 共用同一份位元計數；未覆蓋行 −2 |
| **去重 2** | `cert_row`（憑證 → 表格列）抽出，`table_theorems`、`table_extension`、`table_extension3` 共用 | 刪掉兩份重複的 8 行表格組裝碼 |
| **去重 3** | `table_extension_fn` 成為 16 條（名詞 16–30）與 10 條（31–45）擴充層的唯一渲染路徑 | 新增第三輪表格時**零重複** |
| **去重 4** | `hj_profile` / `hj_evolve` / `hj_stats` 從 `hj_reach_1d` 內拆出 | 收斂階量測與非擴張檢定共用同一份推進器（原先準備寫兩份） |
| **減債 1** | `support_polytope` 的 `Q` 改 `Mat::zeros`，並在 doc 註明「純線性目標」 | 語義與支援函數一致，不再「偶然」算出 `‖ℓ‖` |
| **減債 2** | `theorem_controllability` 的「200 次隨機打靶命中率」改為「可達子空間維度」（`rank C`）＋散佈量 | 陳述與可驗證的線性代數量對齊，不再用命中率暗示可控性 |
| **減債 3** | `viability_kernel` 的哨兵函式 `pumps` 保留但加註「代表已達不動點」 | 避免「看起來是死碼」的誤判（保留是為了不動點路徑的統一回傳） |
| **清死碼 1** | 刪 `cubic`/`cubic_pairs`（LP3 改寫後未用） | `check --deny-warn` 重新歸零 |
| **清死碼 2** | 刪 `gap_strat_stub`（RC3 改寫後未用） | 同上 |
| **清死碼 3** | 刪 `theorem_hj` 中被複製兩次的 `let f`（第 2 個遮蔽第 1 個） | 消除「同名雙宣告」的隱性死碼 |
| **死碼防線** | 新增測試「第三輪公開 API 的錯誤路徑與剩餘分支」＋「殘餘公開函式」 | 覆蓋 `DynSys/Box/at2/kernel/stratum/selective` 的 `Err` 與邊界；未覆蓋行 `510 → 486` |

## 6. 第三輪的 10 條擴充定理（全可執行）

| 標籤 | 定理內容（一句話） | 實測見證 |
|---|---|---|
| **ZONO** | Z1 精確線性像 `L(Z)=(Lc,LG)`；Z2 Minkowski 和包含性；Z3 盒近似的保守度可量化 | 殘差 `0`、越界 `0`、體積比 `14.21` |
| **HJ** | HJ1 半 Lagrangian 的 `L¹` 收斂階 ∈ (0.5, 1.2)；HJ2 更新算子非擴張 | `p=0.709`；`2.0→0.4245` |
| **SUP** | SF2 `h(A⊕B)=h(A)+h(B)`（等式）；SF3 盒近似只在座標方向緊 | 殘差 `0`；平均間隙 `0.1318` |
| **FWBW** | FW1 收縮流管單調收緊；BW1 前向模擬 ⟺ 後向 `Pre^k` 判定 | `0.100→0.0248`；`40/40` |
| **CTRL** | CT1/CT2 Kalman 秩 ⟺ PBH；CT3 可達域維度 = `rank C` | `3/3`；維度 `2/2/1` |
| **INV** | IN1 偽／真不變量可分辨；IN2 k-歸納嚴格強於 1-歸納 | 反例索引 `17`；分佈 `[15,3,2,0,0]` |
| **FINV** | FI1 Nagumo 判準與 400 步軌跡同向（充分性＋必要性各自命中一次） | `1/2` 兩案例方向一致 |
| **CINV** | CI1 核的不動點迭代 `≤ |S|` 步；CI2 控制嚴格擴大不變集；CI3 核對安全集單調 | `1` 步；`20 > 6`；嵌套成立 |
| **LIP** | LP1 譜範數是緊的（0.976）；LP2/LP3 單側嚴格弱於全域；LP4 複合乘法性＋Banach 收斂 | `1.2499/1.2193`；`L₋=0`；`1.95e−3 ≤ 界` |
| **COV** | RC1 rank 公式與樓梯；RC2 邊際 ⇏ 條件；RC3 分層修復；RC4 選擇性風險單調＋UCB 保守 | `0.9025`／落差 `0.300`／`0.010`／`5/5` |

## 7. 已知限制與第 4–6 輪解除狀態更新

> **更新說明（第 4–6 輪）**：本節原列之第 3 輪已知限制 1–9 已於 `mbt/r_limits4.mbt`、`mbt/r_proof4.mbt`、`mbt/r_arch5.mbt` 與第 6 輪 `mbt/r_feas6.mbt` 全數以 2D 凸組合非擴張格式、頂點凸包與行列式公式、PBH/Gramian 多維判準、對偶 KKT 與 Positivstellensatz、稀疏控制不變核、區間 Jacobian 包絡與有限樣本集中不等式（Hoeffding / Empirical Bernstein / DKW）打通，並納入 `151 / 151` 定理套件。

| 原限制編號 | 第 3 輪原始限制 | 第 4–6 輪解除方案與實作函式 | 驗證定理與實測結果 | 狀態 |
|---|---|---|---|---|
| **1 (R3-01)** | HJ 只有 1 維（`hj_profile`） | 實作 2D 雙線性半 Lagrangian 更新 `hj2d_grid` / `hj2d_step` 與解析解 `hj2d_exact` | `R3-01`（2D 雙方向 CFL 非擴張且隨網格加密單調收斂） | **已解除 ✓** |
| **2 (R3-02)** | 收斂階是數值估計而非單調非擴張證明 | 由雙線性插值權重 $\in [0,1]$ 且和為 $1$，結合 `discrete_comparison_bound` 嚴格證明 $\ell_\infty$ 單調非擴張性 $\|V^{k+1}-W^{k+1}\|_\infty \le \|V^k-W^k\|_\infty$ | `R3-02`（非擴張裕度 $\ge 0$，零膨脹） | **已解除 ✓** |
| **3 (R3-03)** | Z3 體積比依賴排除小面積樣本 | 修正 `zono_area_2d` 為精確行列式公式 $4\sum_{i<j}|\det[g_i,g_j]|$，以 $2^p$ 頂點凸包 `zono_area_vertices_2d` 獨立核對，並於第 5 輪實作 `zono_cegar_reach` 消除多步包裹效應 | `R3-03`（行列式與頂點凸包差 $<10^{-12}$）、`ARCH1` | **已解除 ✓** |
| **4 (R3-04)** | 可控性只做 2 維、單一列主元消去 | 實作 $n=2,3,4$ 多維 `gramian_controllable_nd`（Cholesky 正定檢驗）與 `pbh_controllable_nd`（特徵模態左正交檢驗）雙重判準 | `R3-04`（$n=2,3,4$ 系統 Kalman / Gramian / PBH 完全一致） | **已解除 ✓** |
| **5 (R3-05)** | Nagumo 只在邊界取樣點上檢查 | 多面體安全集以線性規劃／投影逐面精確驗證 `nagumo_polytope_exact`；多項式安全集以形式李導數與 Positivstellensatz 恆等式 `psatz_verify` / `psatz_cbf_cert` 無網格證明 | `R3-05`、`ARCH3`（代數平方和恆等式誤差 $<10^{-12}$） | **已解除 ✓** |
| **6 (R3-06)** | 控制不變核限 $n \le 8$（64 狀態位元遮罩） | 實作稀疏布林格不動點 `viability_kernel_sparse`（支援任意網格如 $12\times 12 = 144$ 狀態），並於第 6 輪擴充為 MPC $N$ 步遞迴可行域 `mpc_nstep_feasible_sets` | `R3-06`（144 狀態核收斂）、`REC66`（Kerrigan–Mayne 零死鎖遞迴可行） | **已解除 ✓** |
| **7 (R3-07)** | 局部 Lipschitz 用隨機取樣（下界估計） | 以區間算術與 Taylor 餘項實作 `iv_sin_bound`、`iv_cos_bound`、`iv_sin_cos_jacobian`，給出盒域上全稱健全的局部 Lipschitz **上界憑證** | `R3-07`（區間上界健全覆蓋全盒隨機取樣下界） | **已解除 ✓** |
| **8 (R3-08)** | 覆蓋率實驗是單一資料集 | 結合分層 Hoeffding 與經驗 Bernstein 不等式（`theorem_coverage_finite_sample`），並於第 5 輪加入 `dkw_conformal_band`（DKW 經驗 CDF 一致包絡） | `R3-08`、`ARCH5`（多種子實驗 $\ge 95\%$ 同時覆蓋） | **已解除 ✓** |
| **9 (R3-09)** | 選擇性風險只量 5 個 $\tau$ 且 Hoeffding 較鬆 | 以 Bonferroni 聯集界實現任意閾值網格同時界 `theorem_selective_risk_simultaneous`，並於第 5 輪實作 `adaptive_selective_ucb`（結合經驗 Bernstein 在低風險區嚴格收緊） | `R3-09`、`ARCH5`（低風險區 EB 半徑嚴格小於 Hoeffding 半徑） | **已解除 ✓** |

## 8. 重現指令（純 MoonBit 工具鏈）

```bash
export PATH="$HOME/.moon/bin:$PATH"
cd /home/user/robmath

moon check --deny-warn                 # 0 警告 0 錯誤
moon test --target all                 # 四大後端 74 / 74 全過
moon run cli -- suite                  # 151 / 151 定理全過
moon run cli -- zono31                 # 名詞 31–33（ZONO / HJ / SUP）
moon run cli -- reach34                # 名詞 34–36（FWBW / CTRL）
moon run cli -- inv37                  # 名詞 37–39（INV / FINV / CINV）
moon run cli -- lip40                  # 名詞 40–42（LIP）
moon run cli -- risk43                 # 名詞 43–45（COV）
moon run cli -- limits4                # 第 1–3 回合 18 項已知限制解除驗證
moon run cli -- arch5                  # 第 5 輪名詞 46–48 與跨回合結構支柱 ARCH1–ARCH5
moon run cli -- round6                 # 第 6 輪名詞 52–68 定理驗證（HEY52–DMI68）
moon run cli -- bb5                    # S(5)=47176870 / Σ=4098

# 重新生成全部自動文件（100% 純 MoonBit，已停用並移除 Python）
moon run tools                         # → mbt/r_requirements.mbt + docs/requirements.md（68 列）+ docs/functions.md（604 函式）
moon run cli -- report > report.md && cp report.md docs/auto_report.md
```

文件對照：`README.mbt.md`（1–15 主報告與全專案導覽）、`report2.md`（16–30）、**`report3.md`（本檔，31–45）**、
`report4.md`（49–51 與第 1–3 輪限制打通）、`report5.md`（46–48 與跨輪結構定形）、`report6.md`（52–68 代數邏輯／混成與 Markov 核／條件熵／可判定邊界／可行域／泛化與定向互資訊）、
`docs/requirements.md`（68 名詞定義表）、`docs/functions.md`（604 函式：功用／依賴／簡介）、`docs/auto_report.md`（自動計算報告）。
