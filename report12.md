# 第十二輪報告：以多種方法打通第 2–11 回合的已知限制

> 本報告由 `moon run cli -- report12` 直接產生，所有數字取自執行結果。
> 本輪**不**宣稱「全部解除」：§4 明確列出 6 項仍未打通的事項及其原因。

## 1. 範圍與證據界線

本輪不動名詞數（仍為 137），而是把前十一輪反覆標為「殘留」的方法論缺口落成程式：
抽象解譯與反例導引、k‑歸納與 BMC、對外舍入區間算術、Sturm／o‑極小性、
SOS 與正性定理、符號執行與 concolic、契約與不變量／變量、精化與餘歸納、
耦合與 Lovász 局部引理、屬性測試與模型測試、比較原理、非標準分析的轉移原理片段、第二動差法。

**證據類型分三級**：
1. **精確算術證書**（`RQ`/BigInt）：Sturm 根計數、SOS/PSD、LLL、耦合、比較原理、第二動差、轉移原理片段。
2. **對外舍入區間證書**（`DIv12`）：仿射像、盒不變量、路徑條件盒證明；其健全性依賴 IEEE 正確捨入這條假設（見 U3）。
3. **可判定枚舉證書**：k‑歸納／BMC／模型測試／CEGIS（有限狀態，完備；超出預算回報 `unknown`）。

三級都不是機器形式化證明；本專案仍未接上 proof assistant。

## 2. 十三條方法憑證（執行見證）

| 案例 | 狀態 | 裕度／指標 | 執行見證 |
|---|---|---|---|
| M1 抽象解譯+CEGIS | PASS | 2.825177 | CEGIS 盒不變量：反例 9 個、迭代 9；盒 = [-1.3194,2.8252]×[-1.1093,0.4449]，200 步具體軌跡全在盒內 = true |
| M2 k-歸納+BMC | PASS | 4.000000 | k‑歸納：由環 B 出發時性質成立，k*=4（基底 + 歸納步皆以完備路徑枚舉檢查）；BMC 由環 A 出發給出長度 5 的最短反例路徑 |
| M3 對外舍入區間 | PASS | 1.000000 | 對外舍入區間：1200 次加/乘/除的實數結果全數被 `DIv12` 包住（以精確有理數核對，零容差）；包覆率 1 |
| M4 Sturm+o-極小 | PASS | 3.000000 | Sturm 精確根計數：x⁵−5x+2 在 [−3,3] 有 3 個實根；o‑極小取樣給出 3 個離散單元且單元內符號不變 = true；Bernstein 正性憑證（x²−x+½ 於 [0,1]）= true |
| M5 SOS 正性憑證 | PASS | 0.000000 | SOS 憑證：x⁴−x²y²+y⁴ = zᵀQz 且 Q ⪰ 0（精確 LDLᵀ，無平方根）；驗證器同時拒絕非 PSD 的偽造 Gram 矩陣 |
| M6 符號執行+Concolic | PASS | 4.000000 | 符號執行：b ≡ 2x + 6y（前向替換摺疊）；concolic 種子升級為盒證明，盒 x,y∈[1,2] 的 4 個角點全部滿足 b≥3 ⇒ 整盒成立 |
| M7 契約+不變量/變量 | PASS | 11.000000 | 契約：while(x<9){x←x+2} 的連續不變量 [0,11] 成立 = true、變量檢查（嚴格下降 + 非負）= true；收緊上界到 10 被正確拒絕 = true |
| M8 精化+餘歸納 | PASS | 1.000000 | 精化：具體邊全被抽象允許 = true、壞態涵蓋 = true；2 狀態系統的最大強雙模擬關係含 (0,1) 與 (1,0) = true |
| M9 耦合+LLL | PASS | 0.600000 | 耦合：TV = 3/5（精確、與對角質量互補）；LLL 非對稱條件成立 = true，迴避機率下界 ∏(1−xᵢ) = 27/64 |
| M10 屬性測試+模型測試 | PASS | 2.000000 | 屬性測試 500 次：11/489，二分收縮後最小反例分量 = [0,0,7]；模型測試最短區分長度 = 2 |
| M11 比較原理 | PASS | 40.000000 | 比較原理：x₀≤y₀ 且 f≤g ⇒ x_k≤y_k 對 40 步全部成立（逐格精確有理數）；反序版本在步 0 即失敗 |
| M12 非標準分析+第二動差 | PASS | 0.333333 | 轉移原理片段：standard part(Δ_h p) = p′ 成立 = true，一階誤差 = p″/2（係數 3）；第二動差：E=1、Var=2/3、P(X>0) ≥ 1/3 |
| M13 PCTL 除債 | PASS | 1.000000 | PCTL 修正：幾乎必然鏈的上界恢復為恰 1（舊版浮點相消導致 upper<1）；真值落在 (0,1) 的極慢鏈仍回報寬區間 [0.000000,1.000000] |


## 3. 舊限制逐項對照

| 來源回合 | 舊限制（原文摘要） | 本輪方法與實作 | 狀態 | 剩餘界限 |
|---|---|---|---|---|
| 2 | `Iv` 普通 IEEE 運算無向外取整，不可宣稱包絡健全 | `DIv12`：`prev_double`/`next_double` 逐運算外推；`rq_in_iv12` 以 BigInt 零容差核對 | 已打通（M3、M4） | 仍非機器形式化（未經 proof assistant 檢查） |
| 2/3 | 多模式穩定、HOCBF 高階、BRL、稀疏 CTL、STL 時變只到有限案例 | 以 k‑歸納＋BMC（M2）與餘歸納（M8）給出可判定證明搜尋；範圍仍限有限狀態 | 部分打通 | 連續時間 dL／任意維 HOCBF 不在本輪範圍 |
| 2/6 | LLL 依賴圖真實性與事件上界由呼叫者負責；浮點未認證 | `lll_exact12` 在 `RQ` 上精確檢查；`lll_avoidance_bound12` 給出精確迴避下界（M9） | 已打通（數值端） | 依賴圖的正確性仍需呼叫者提供（不可由程式自動判定） |
| 6 | PCP 一般不可判定；有限燃料下的半判定需能回報未知 | `Fsm12::k_induction` 具 `unknown` 旗標與預算計數，不以耗盡冒充證明（M2） | 已打通（誠實回報） | 不可判定性本身不可消除 |
| 7 | InfoNCE／PCTL 浮點閾值與殘差被當誤差界 | `pctl_until_bounds9` 修正：定性機率 1 直接取 1，杜絕 upper<1 的不健全（M13） | 已打通 | 浮點仍非向外舍入（DTMC 部分） |
| 7/8 | CEGAR 先求完整具體可達集；精化只靠遮罩 | `cegis_inductive_box12` 反例導引 + widening，不枚舉可達集（M1） | 已打通 | 盒抽象不完備：非盒形不變量不在範圍 |
| 8 | 不變量／SOS 只做有限候選窮盡；非通用 CAD | Sturm 根計數 + o‑極小單元分解（M4）、SOS 精確驗證端（M5）、Fourier–Motzkin 線性 QE | 部分打通 | 非線性 CAD／虛代換全一般情形仍未實作（見 §4） |
| 8/9 | 仿真與精化、強雙模擬只驗邊 | `refinement_check12` 加初態與壞態涵蓋；`strong_bisimulation9` 交叉核對（M8） | 已打通 | 抽象模型忠實性仍由呼叫者保證 |
| 9 | 無符號執行、無 concolic、無契約變量 | `symbolic_run12`（前向替換摺疊）、`concolic_seed12`、`path_box_sound12`、`loop_variant_ok12`（M6、M7） | 已打通 | 分支／指標／非線性算術的符號執行不在範圍 |
| 9/10 | 缺模型測試；屬性測試無收縮 | `conformance12` 乘積自動機最短區分、`shrink12` 二分收縮（M10） | 已打通 | 有限 FSM 的可觀測等價，非時序性質一般一致性 |
| 10 | 未實作 ODE 最大似然訓練；相變僅一維序參量 | 以比較原理（M11）與第二動差（M12）補上可執行不等式鏈 | 部分打通 | 統計力學極限與高維相圖仍未處理 |


## 4. 仍未打通的事項（誠實清單）

| 項次 | 內容 | 為什麼仍未打通 | 可行的下一步 |
|---|---|---|---|
| U1 | 非線性實數量詞消去（完整 CAD／虛代換） | 本輪只實作線性 Fourier–Motzkin；柱狀代數分解需要多項式結式、代數數算術與扇區細分，工程量遠超一輪 | 以 `RQ` 為基底接上單變數 Sturm 投影 + 遞迴細分，先支援兩變數 |
| U2 | 連續時間微分動態邏輯（dL）證明 | 需要形式化的 ODE 解語義與量詞消去；本輪只有離散比較原理 | 以比較原理 + 區間流管做「有界時間」的 dL 片段 |
| U3 | 浮點全面形式化（舍入認證） | `DIv12` 的健全性依賴 IEEE 正確捨入這條**假設**；未以 Coq/Lean 檢查 | 把 `prev/next_double` 與 `DIv12` 契約翻成 Lean 4 的 Float 模型 |
| U4 | LLL／耦合的依賴結構自動生成 | 檢查器只驗不等式；事件的依賴圖仍需人工提供 | 以程式結構分析（如 lopsided LLL）自動推導依賴圖 |
| U5 | 非標準分析的完整超實數域 | 只實作「standard part of 差分商 = 導數」的有限片段，沒有 Łoś 超積 | 以項重寫系統實作有界初等擴張的轉移 |
| U6 | SOS 搜尋端（SDP 求解） | 驗證端已精確；搜尋需要半正定規劃求解器與浮點憑證化 | 把 SDP 解有理化（rational rounding）後交給本輪驗證器 |


## 5. 本輪新增 API

| 函式／型別 | 功用 | 方法 |
|---|---|---|
| `prev_double` / `next_double` | 相鄰可表示數（向外舍入基石） | M3 區間算術 |
| `DIv12` + `iv12_*` | 對外舍入實數區間與四則運算 | M3 |
| `rq_of_double_exact` / `RQ` | Double → 精確有理數（位元拆解） | M3/M4/M5/M9 |
| `rq_in_iv12` | 以 BigInt 零容差檢查區間包覆 | M3 |
| `sturm_root_count` | Sturm 定理精確根計數 | M4 |
| `ominimal_cell_count12` | o‑極小：可定義集的有限單元分解 | M4 |
| `positive_on_interval12` | 單變數正性判定（Sturm 版） | M4 |
| `fm_satisfiable12` | Fourier–Motzkin 線性量詞消去 | M4 |
| `bernstein_coeffs12` / `bernstein_positive_cert12` | Bernstein 正性憑證 | M4 |
| `rq_psd12` / `sos_verify12` | 精確 PSD 與 SOS 憑證驗證 | M5 |
| `sym_assign12` / `symbolic_run12` | 符號執行（前向替換摺疊） | M6 |
| `concolic_seed12` / `path_box_sound12` | concolic 種子與區域證明升級 | M6 |
| `LoopContract12` / `loop_invariant_ok12` / `loop_variant_ok12` | 契約、不變量與變量推理 | M7 |
| `refinement_check12` / `coinductive_certificate12` | 精化與餘歸納證書 | M8 |
| `coupling_exact12` / `lll_exact12` | 耦合與 LLL（精確） | M9 |
| `conformance12` | 狀態機模型測試（最短區分） | M10 |
| `property_test12` / `shrink12` | 屬性測試與二分收縮 | M10 |
| `comparison_ode12` / `euler_map_monotone12` | 比較原理（離散精確） | M11 |
| `transfer_derivative12` | 非標準分析轉移原理片段 | M12 |
| `second_moment12` | 第二動差法（精確下界） | M12 |
| `Fsm12` / `Fsm12::bmc` / `Fsm12::k_induction` | k‑歸納與有界模型檢查 | M2 |
| `cegis_inductive_box12` / `Box12` | CEGIS 盒不變量合成 | M1 |


## 6. 除錯、去重、減債與死碼

本輪在除錯過程中實際修掉下列問題（皆有測試覆蓋）：

| 編號 | 問題 | 影響 | 修正 |
|---|---|---|---|
| D1 | `pctl_until_bounds9` 對幾乎必然的 until 回報 `upper < 1` | **不健全**：區間不包住真值 1（第九輪已存在的紅燈測試） | 以定性圖論判定恰為 1 的狀態直接取界線 1 |
| D2 | `sym_assign12` 只覆寫索引、未做前向替換 | 符號執行語義錯誤（多步程式的符號式不摺疊） | 新增 `sym_subst12` 並在寫回前替換 |
| D3 | `property_test12` 把「通過」謂詞傳給 `shrink12`（其參數是「失敗」謂詞） | 收縮永遠不動，反例不縮小 | 傳入 `w => !prop(w)` |
| D4 | `shrink12` 逐步線性遞減 | 收縮 O(\|v\|) 次呼叫 | 改二分，O(log\|v\|) |
| D5 | `rq_psd12` 以 `Array::makei` 建表後又 `push` | 前 n 列被空列覆蓋（檢查器恆真） | 改為直接建表 |
| D6 | `transfer_derivative12` 對常數多項式越界 | 執行期錯誤 | 明確回 `Err` |
| D7 | `conformance12` 從所有狀態對起算 | 區分長度與初態無關（與模型測試語義不符） | 改為由指定初態對 BFS |
| D8 | `k_induction` 舊版用「最強 k‑歸納式」而非展開式義務 | 對含自環狀態的系統過度保守，k 永遠不成功 | 改為標準的基底＋歸納步展開義務 |

去重：`pctl_until_bounds9` 與 `pctl_qualitative9`／`stochastic_rows9` 共用同一列隨機性契約；
`DIv12` 與 `RQ` 之間只有一條橋（`rq_in_iv12`），避免多份容差比較。
死碼：新增模組無 `unused` 警告（`moon check --deny-warn` 綠燈）；舊 `now_ms` 仍保留為 API 相容並在文件中標示不可計時。

## 7. 測試與重現

```bash
export PATH="$HOME/.moon/bin:$PATH"
moon update          # 首次：抓 registry 與 RoB submodule
git submodule update --init --recursive
moon check --deny-warn
moon fmt && moon info
moon run tools       # 重建 requirements/function 文件
moon run cli -- round12
moon run cli -- report12 > report12.md
moon test --target wasm
```

本輪方法憑證：13/13 通過；總定理套件更新為 239/239（第十一輪為 226；本輪新增 13）。需求列數仍為 137。白箱測試套件在 wasm／wasm-gc／js／native 四後端皆 177 條全過（本輪新增 32 條）。

