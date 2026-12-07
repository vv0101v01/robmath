# RoB-Math 全專案分層、帶權重智能體與 LLM 融合具體方案規劃書（v2.1）

> **研究對象**：[`https://github.com/vv0101v01/robmath`](https://github.com/vv0101v01/robmath)（含釘選子模組 `RoB @ b07dcb8`）  
> **基準 Commit**：`cb76aca0f7ad88d6040b85920e91c90f1741b9d9`（第十四輪完成 + `plan_weighted_agent.md` v1 合入後）  
> **撰寫日期**：2026-12-07　｜　**版本**：v2.1（2026-12-07 修訂：**Phase 5 / 6 / 7 與 F1–F4 已永久取消**，路線終止於 Phase 4；v2.0 原題：全資產覆蓋 × 雙軌權重 × 四階段 LLM 融合）  
> **配套機器清單**：`robmath_layer_manifest.json`（零遺漏記錄主專案 147 檔 + `RoB` 29 支 `.mbt` + 137 名詞 + 44 CLI + 16 形式契約 + 嚴格呼叫圖指標）  
> **誠實性聲明**：本文所有現況數據均直接自原始碼靜態掃描與對帳取得；規劃中之 `agent/`、`bridge/`、`llm_lab/` 等元件均屬**待實作藍圖**，不冒充已完成。
>
> ⛔ **永久取消公告（2026-12-07）**：本規劃書之 **Phase 5、Phase 6、Phase 7**（即 §5 之 LLM 融合 **F1 / F2 / F3 / F4**：MCP 工具化、加權 Graph-RAG + 約束解碼、SFT + RLVR/GRPO、5+1 Domain LoRA 權重合併）**即日起永久取消**——不再實施、不再排期、不得恢復。相關內容（§5 全節、§7 三行、§8.2 KPI、附錄 C 註記等）僅作歷史存檔。替代方向：**「137 與 Qwen3.5-0.8B 權重級融合（合為一體）」研究**（見 [`docs/plan/weight_fusion_137_qwen35_08b.md`](weight_fusion_137_qwen35_08b.md) 與通用化方案 [`weight_fusion_137_universal_delta.md`](weight_fusion_137_universal_delta.md)）。

---

## 目錄

- [0. 執行摘要與設計原則](#0-執行摘要與設計原則)
- [1. 原始碼實證審計：對比現有 `plan_weighted_agent.md` (v1)](#1-原始碼實證審計對比現有-plan_weighted_agentmd-v1)
- [2. 全專案完整分層架構（零遺漏 `L0–L8` + 目標層 `L9`）](#2-全專案完整分層架構零遺漏-l0l8--目標層-l9)
  - [2.1 全景分層與三大宏觀帶（Macro-Bands）](#21-全景分層與三大宏觀帶macro-bands)
  - [2.2 各層規模對帳總表](#22-各層規模對帳總表)
  - [2.3 逐層完整資產映射（147 檔 + `RoB` 29 檔零遺漏）](#23-逐層完整資產映射147-檔--rob-29-檔零遺漏)
  - [2.4 跨層依賴矩陣、循環解環與 MoonBit 多套件重構](#24-跨層依賴矩陣循環解環與-moonbit-多套件重構)
- [3. 雙軌多維權重系統設計（Dual-Track Hierarchical Weights）](#3-雙軌多維權重系統設計dual-track-hierarchical-weights)
- [4. 全專案階層式動作空間封裝（Full Action Registry）](#4-全專案階層式動作空間封裝full-action-registry)
- [5. 加權後之 LLM 深度融合架構（四階段神經符號閉環）](#5-加權後之-llm-深度融合架構四階段神經符號閉環)
- [6. 安全治理、會話恢復與抗幻覺機制（接線 `r_agent11.mbt`）](#6-安全治理會話恢復與抗幻覺機制接線-r_agent11mbt)
- [7. 八階段實施路線圖與可執行驗收（Phase 0–7）](#7-八階段實施路線圖與可執行驗收phase-07)
- [8. 評測基準（RoB-Math-Bench）與定量 KPI](#8-評測基準rob-math-bench與定量-kpi)
- [9. 風險登記簿與誠實邊界](#9-風險登記簿與誠實邊界)
- [10. 立刻可執行的 Day-1 驗證行動](#10-立刻可執行的-day-1-驗證行動)
- [附錄 A：全部 137 個數學名詞分層速查總表（零遺漏）](#附錄-a全部-137-個數學名詞分層速查總表零遺漏)
- [附錄 B：主專案其餘 67 個非核心源碼檔案分層總表](#附錄-b主專案其餘-67-個非核心源碼檔案分層總表)
- [附錄 C：`RoB` 子模組 29 支 `.mbt` 檔案清單](#附錄-crob-子模組-29-支-mbt-檔案清單)

---

## 0. 執行摘要與設計原則

### 0.1 一句話結論

`RoB-Math` 是一座以 MoonBit 建構、由 `RoB` 執行期與 Why3/Z3/CVC5 形式驗證支撐的**高密度可驗證數學引擎**（主專案 **147 檔 / 61,018 行 / 1,276 個公開函式 / 137 個數學名詞 / 260 條可執行定理 / 16 條機械證明契約** + `RoB` 子模組 **29 支 `.mbt` / 8,615 行**）。更關鍵的是，第 10、11 輪已經在專案內部實作了 **9,250 行、325 個公開函式**的**權重合併（Fisher / Task Vector / Subspace SVD）、權重熵相變、注意力熵與 ECE/溫度校準、符號↔神經雙向翻譯、會話狀態恢復、單調治理稽核與形式護欄驗證器**。

本規劃書將專案**100% 全部內容**切分為 **`L0–L8` 共 9 層**（並規劃新增 **`L9` 智能體與 LLM 融合層**），在**不破壞純 MoonBit 核心零外部依賴與四後端測試（wasm / wasm-gc / js / native）**的前提下，先完成**可重算、抗碰撞、Pareto 詞典序的雙軌權重系統**，再沿 **F1（MCP 工具化）→ F2（加權 Graph-RAG + 約束解碼 + B₄/Conformal 護欄）→ F3（驗證器閉環 SFT + RLVR/GRPO）→ F4（域 LoRA 權重空間合併 × 專案自有第 10/11 輪權重數學閉環）**四個階段，將其深度融合進 LLM。（**⛔ 此 F1–F4 融合路線已於 2026-12-07 隨 Phase 5–7 永久取消**，見文首公告；替代方向為「137 與 Qwen3.5-0.8B 權重級融合」研究（見 `docs/plan/weight_fusion_137_qwen35_08b.md`）。）

### 0.2 v1（repo 現存草案）與本方案（v2.0）的核心差異

| 維度 | 現存 `plan_weighted_agent.md` (v1) | 本規劃書 (v2.0) |
|---|---|---|
| **資產覆蓋度** | 首發僅封裝 **12 個動作**（< 10% 模組），未納 `RoB` 編譯器鏈、未完整分層 147 檔 | **100% 全覆蓋**：147 檔 + `RoB` 29 檔 + 137 名詞 + 1,276 函式 + 44 CLI + 16 證明契約，逐項入層 |
| **呼叫圖與權重基底** | 直接解析 `docs/functions.md` 純文字欄（1,503 邊），存在嚴重短名碰撞（詳見 §1.1） | 直接對 `.mbt` 剝離註解/字串做嚴格語法呼叫圖（去雜訊 1,916 邊 / 全圖 2,358 邊），並升級為 Typed-AST + PPR |
| **權重形式** | 單一線性純量加權和 `node_score` | **雙軌六維權重向量 + Pareto 詞典序路由**（遵循本專案名詞 14/64 `P1` 非凸前緣定理，防純量化塌縮） |
| **`Cert` 升級方式** | 直接修改 `pub(all) struct Cert` 加欄位（會破壞 291 處 struct literal） | **`WeightedCert` 零破壞外層封裝**（ABI 100% 向後相容，零改動啟動） |
| **自有第 10/11 輪資產** | 幾乎未利用 | **核心復用**：將 `r_merge10`/`r_neuro10`/`r_flow10`/`r_agent11`/`r_emerge11`/`r_safety11` 升格為 LLM 權重與推理護欄 |
| **LLM 融合策略** | 明確排除訓練與融合，僅於 L5 附註「可當翻譯器」 | **完整四階段融合（F1–F4）**：MCP、加權 RAG、約束解碼、RLVR/GRPO 獎勵塑形、域 LoRA 權重空間合併　**（⛔ 已於 2026-12-07 永久取消）** |
| **架構解環** | 未偵測跨模組循環依賴 | 精確定位 **2 個 SCC 循環**與 **40 條跨層逆向呼叫**，給出 Phase 0 微重構解環方案 |

### 0.3 五大不可讓步的設計原則

1. **內核凍結邊界（Frozen Kernel Boundary）**：`L0–L2` 的精確算術（`RQ`）、對外舍入區間（`DIv12`）、`proof/` 形式證明與 `RoB/src/rt` 永遠不接受 LLM 梯度改寫、線上降權或語義旁路。
2. **證據單調性（Evidence Monotonicity）**：任何由 LLM 產生的推論均預設為 `E0（未驗證敘事）`；唯有通過 `L1–L7` 可執行檢查才能升級為 `E1–E4`。複合計畫的證據等級嚴格取**最弱環節** `min_i tier(step_i)`。
3. **權重可重算與可審計（Reproducible & Auditable Weights）**：軌道 A 靜態權重必須可由純 MoonBit 工具從 repo 狀態確定性重算；軌道 B 可學習權重必須記錄版本雜湊、訓練資料切片、去偏估計量與 ECE 校準報告。
4. **拒絕即一等能力（Abstention as First-Class Action）**：結合 **Belnap `B₄ = {N, F, T, B}`** 與 **Conformal Selective Risk**，對不可判定問題（名詞 10/61/62/63）、`U1–U6` 殘留邊界、超預算或證據衝突一律顯式回報 `N (unknown)` 或 `B (conflict)`，並在 RLVR 給予**正獎勵**。
5. **以己之矛治己之盾（Self-Hosted Mathematical Governance）**：不另造黑盒啟發式——LLM 的注意力熵、置信度校準、棄權閾值、LoRA 合併、譜熵相變、負遷移檢測、會話恢復與契約驗證，**優先直接調用本專案自有模組**。

---

## 1. 原始碼實證審計：對比現有 `plan_weighted_agent.md` (v1)

在規劃分層與權重之前，我們直接對 `/robmath`（`cb76aca`）與 `/RoB`（`b07dcb8`）進行靜態掃描，發現 **6 項必須在寫第一行智能體程式碼前修正的事實與缺陷**：

### 1.1 關鍵缺陷 A：`docs/functions.md` 詞法碰撞導致 v1 PageRank 嚴重失真

檢查 `tools/gen_docs.mbt`（L203–L245）發現：
- `extract_ident_tokens(body)` 僅逐字元切分識別字，**未剝離註解、字串字面量、`.` 接收者呼叫，也未檢查後方是否接 `(`**。
- `docs/functions.md` 第 4 欄共輸出 **2,782** 個反引號 token：其中僅 **1,475** 個唯一精確匹配頂層自由函式，高達 **1,307** 個為歧義短名或方法名（例如單字母區域變數 `t` 出現 **170 次**、`f` **74 次**、`u` **71 次**被誤配給 `K3::t/f/u`；`to_string` **102 次**、`scale` **17 次**、`neg` **12 次**、`width` **8 次**、`new` 碰撞 **23 個型別**）。
- v1 腳本僅保留 `d in full_set` 得到 **1,503 條邊（585 跨模組）**（恰好 `1,475 + 28 = 1,503`），直接丟失 1,279 條方法引用，同時將 **28 條 `next_double` 引用（其中 23 條在 `r_iv12.mbt` 外部！）全部錯配給 `r_iv12.mbt::next_double`（IEEE-754 ULP 對外舍入）**——實際上裡面絕大多數是 `rng.next_double()`（亂數抽樣，在 11 個檔出現 38 次）以及 `r_report12.mbt` Markdown 表格裡的字串 `"next_double"`！

我們在剝離註解與字串後，僅保留**零誤報語法呼叫**（自由函式 `foo(` 且前無 `.`/`::`，加上顯式限定 `Type::method(`），得到三組嚴格對照：

| 指標 | v1 樸素圖（`docs/functions.md`） | v2 嚴格圖（去 `trivial_helper` & `::new`） | v2 嚴格全圖（含基礎設施與 `::new`） |
|---|---:|---:|---:|
| 公開函式節點數 | 1,276 | 1,276 | 1,276 |
| 有向呼叫邊數 | 1,503 | **1,916**（+27.5%） | **2,358**（+56.9%） |
| 跨模組呼叫邊數 | 585 | **836**（+42.9%） | **1,235**（+111.1%） |
| `r_iv12::next_double` 入度 / 排名 | 28（外部 23）/ **#4**（PR `0.009713`） | **7**（外部僅 **2**）/ **#19**（PR `0.003158`） | **7**（外部僅 **2**） |
| `r_iv12.mbt` 跨模組扇入 | 33（虛高 2.5×） | **13**（3 個呼叫模組） | **13**（3 個呼叫模組） |
| `#1` 跨模組扇入模組 | `r_rat12.mbt` (217) | `r_rat12.mbt` (**290** / 8 模組) | **`r_core.mbt` (428 / 58 模組)** |
| `Cert::fail` 排名 | 被丟棄 | **#4**（PR `0.009075`, in=53） | **#11**（PR `0.005956`, in=53） |

> **附註**：另有 **792 次**未限定型別的 `.method()` 呼叫（如 `.to_string()` 334 次、`.add()` 174 次、`.kor()`/`.mul()`/`.kand()` 各 40 次）。**絕不能**在無型別資訊下用短名唯一性亂配（例如 `Array::at` 會撞 `Tape::at`、`Map::set` 會撞 `AbsState14::set`）。Phase 0 需補齊基於接收者型別推導或 `moonc` 介面資訊的精確解析。

**修正後真實 PageRank 前 12 名（damping = 0.85，60 次迭代，去 `trivial_helper` & `::new`）**：

| 排名 | 函式 | PR (v2 嚴格) | 入度 | 所屬模組 | 所屬層 | 備註 |
|---:|---|---:|---:|---|:---:|---|
| 1 | `rq_ratio` | 0.014585 | 15 | `r_rat12.mbt` | L2 | 精確有理數核心建構 |
| 2 | `rq_int` | 0.014194 | 40 | `r_rat12.mbt` | L2 | 整數嵌入 `RQ` |
| 3 | `rq_sign` | 0.009548 | 36 | `r_rat12.mbt` | L2 | 精確符號判定 |
| 4 | `Cert::fail` | 0.009075 | 53 | `r_core.mbt` | L2 | 憑證失敗與反例回報（v1 漏計） |
| 5 | `rq_zero` | 0.007922 | 41 | `r_rat12.mbt` | L2 | `RQ` 零元 |
| 6 | `dot10` | 0.007863 | 17 | `r_linalg10.mbt` | L2 | 第 10 輪內積基座 |
| 7 | `rq_mul` | 0.007032 | 40 | `r_rat12.mbt` | L2 | `RQ` 乘法 |
| 8 | `rq_add` | 0.005800 | 29 | `r_rat12.mbt` | L2 | `RQ` 加法 |
| 9 | `mat_scale` | 0.005204 | 12 | `r_lyap2.mbt` | L4→L2 | **需下沉至 L2 解環** |
| 10 | `TM::from_tuples` | 0.004443 | 7 | `r_halting.mbt` | L3 | 圖靈機建構器 |
| 11 | `SumEv::from_atoms` | 0.004396 | 7 | `r_core.mbt` | L2 | 子集熵向量 |
| 12 | `MPoly::constant` | 0.004346 | 9 | `r_proof4.mbt` | L3 | 多元多項式常數 |

*(若計入 `trivial_helper` 與 `::new`，前三名為 `is_finite` [0.046528, in=34]、`fmt_fixed` [0.028544, in=220]、`rq_ratio` [0.013497]；`Rng::new` 居 #5 [in=73]、`MdTable::new` 居 #6 [in=35]。)*

### 1.2 關鍵缺陷 B：`Cert` 直接加欄位會破壞 291 處 struct literal

`mbt/r_core.mbt` L149 定義為 `pub(all) struct Cert { holds : Bool; slack : Double; note : String; witness : Array[Double] }`。實測全 `mbt/*.mbt` 建構方式分布：
- 直接 struct literal `{ holds: ..., slack: ..., note: ..., witness: ... }`：**291 處**
- `Cert::fail(...)`：**137 處**
- `Cert::with_slack(...)`：**19 處**
- `Cert::ok(...)`：**4 處**

因此 v1 §4.3 建議「改 `Cert` 加 `tier` 欄位」並非只改三個建構子，而是會觸發 **291 處破壞性改寫**。**本方案改採 `WeightedCert` 外層封裝（見 §3.5）**，既有 260 條定理零修改即可立即帶證據等級與權重運行。

### 1.3 關鍵缺陷 C：存在 2 個真實的跨模組循環依賴（Tarjan SCC > 1）

若未來要將分層落實為獨立的 MoonBit 套件（防止跨層誤用與 LLM 越權），以下兩個強連通分量必須先打斷：
1. **`SCC-1`（2 檔互依）**：`r_proof4.mbt` ↔ `r_lyap2.mbt`
   - `r_proof4::continuous_comparison_bound` → `r_lyap2::mat_exp`、`r_lyap2::mat_scale`
   - `r_lyap2::theorem_vlf` / `vlf_comparison_bound` → `r_proof4::discrete_comparison_bound` / `continuous_comparison_bound`
2. **`SCC-2`（7 檔報告環）**：`r_report.mbt` ↔ `r_report{4,5,6,7,14}.mbt` ↔ `r_requirements.mbt`
   - 根因：`r_report.mbt` 同時承擔「表格排版器 `MdTable`」「定理總套件 `suite_stats`」「總報告渲染 `render_report`」三種不同層級的職責。

### 1.4 關鍵缺陷 D：`r_proof13.mbt` 的 E4 證明狀態為硬編碼

`mbt/r_proof13.mbt` 的 `proof_items13()` 將 **16 條契約命題（合計 `goals` 欄位 = 27 個子目標）** 的 `proved: true` 硬編碼在原始碼中。雖然 CI 的 `formal_proof` job 會另跑 `moon prove` + `tools check-proof`，但**若日後 LLM 試圖讀取 `suite_stats` 當作 E4 獎勵，本地未跑 `moon prove` 時可能讀到過期的 `true`**。Phase 0 須改為綁定 `proof.proof.json` 的 SHA-256 雜湊與時間戳憑證。

### 1.5 關鍵發現 E：專案已自帶 9,250 行「神經權重與智能體治理」黃金資產

- **第 10 輪（`L6`，5 檔 / 5,154 行 / 160 `pub fn`）**：完整包含張量收縮重寫、Fisher 權重合併、Task Vector 算術、低秩子空間合併 `SubspaceMerge112`、Model Soup 幾何、Neural SDE、CFM 流匹配、譜熵與絕對權重熵相變、Softmax 注意力熵界、ECE/Brier/等張回歸/溫度縮放校準、權重共享、FNO。且**只依賴 `L2`（151 條邊）與 `@rt`（132 次），對 `L3–L5` 零耦合**！
- **第 11 輪（`L7`，6 檔 / 4,096 行 / 165 `pub fn`）**：完整包含微梯度累積 SNR 臨界點、依賴圖環路死鎖相變、對抗軌道偏轉、Landau 多臨界點、對稱表徵湧現、HMM 狀態追蹤、零樣本圖引擎、**符號↔神經雙向翻譯（`compile11`/`extract11`）**、版本空間歸納、證明搜尋引理頓悟、Reptile 元訓練與負遷移憑證、自我分歧誠實誤差界、FGSM 對抗頓悟、**會話狀態恢復（`SessionState11`）**、**單調治理稽核**、**受護欄規劃**、**契約組合與最弱前置條件**。且**只依賴 `L2`（52 條邊），`@rt` 呼叫數 = 0，完全純淨獨立**！
- **第 0 輪 `RoB` 子模組**：`src/rt/` 14 檔已接線（被呼叫 **1,779 次於 `mbt/` + 1 次於 `cli/` = 1,780 次**，涵蓋 136 個獨立符號，其中 `Mat` 478×、`mat_mul` 94×、`mat_vec_mul` 73×）；另有 **14 支 `.mbt` 檔（4,872 行）的完整 DSL 編譯器鏈**（lexer / parser / analyzer / ast / transpiler / reg）目前尚未接線，正是未來 LLM 輸出可驗證 DSL 的絕佳入口。

### 1.6 細部文檔與資產漂移清單（Phase 0 一併清理）

| 項目 | 現況 | 實測真值 | 修正方式 |
|---|---|---|---|
| `moon.mod` `description` | 寫「51 個數學名詞…126 條可執行定理」 | **137** 名詞 / **260** 定理 | 改由 `tools` 檢查同步 |
| `README.mbt.md` L25 表格 | 寫「套件 239/239」 | **260 / 260** | 同步並引用 `docs/status.md` |
| `cli/main.mbt` 標頭註解 | 漏列 `round9`（match 分支實際有） | 共 **44** 個子命令 | 由 `agent-openapi` 自動校對 |
| `docs/status.md` `proof/` 語彙數 | 寫「25 條 predicate/邏輯函式」 | `spec.mbtp` 實為 **21**（2 `fn` + 19 `predicate`），加 16 證明函式 = 37 導出 | 明確區分並自動計數 |
| `tools/` 舊 Python 檔 | 仍留存 `gen_requirements.py` (278L)、`gen_table.py` (78L) | 第 5 輪起已改純 MoonBit | 移入 `archive/` 或移除 |
| 歷史靜態報告 | `report2.md` / `report3.md` / `report9.md` | 無對應 `r_reportN.mbt`（`report13` 在 `r_proof13.mbt`） | 在 `kb.json` 標為 `static_snapshot` |
| 198 白箱測試對帳 | `docs/status.md` 僅列總數 198 | **`174 (mbt) + 7 (proof) + 17 (RoB) = 198`** | 記錄於 manifest 與 CI 報表 |

---

## 2. 全專案完整分層架構（零遺漏 `L0–L8` + 目標層 `L9`）

### 2.1 全景分層與三大宏觀帶（Macro-Bands）

```text
╔══════════════════════════════════════════════════════════════════════════════╗
║  [新增目標層]  L9  智能體執行期與 LLM 融合層  (agent/ + bridge/ + llm_lab/)   ║
║   ├─ L9c 權重空間融合：域 LoRA (5+1) · Fisher/Subspace 合併 · 相變閘門 (F4)   ║
║   ├─ L9b 訓練與對齊：合成軌跡 · SFT · PRM · RLVR/GRPO · 因果去偏路由 (F3)     ║
║   └─ L9a 推理耦合介面：MCP / JSON-RPC / WASM · Weighted RAG · CFG (F1–F2)    ║
╠══════════════════════════════════════════════════════════════════════════════╣
║  [宏觀帶 IV：觀測、敘事與安全網]  L8  套件、工具鏈、介面、敘事記憶與 CI       ║
║   L8g CI/Hooks (3檔)  │ L8f 敘事記憶/RAG語料 E0 (21檔: reports/docs/README)  ║
║   L8e 工具鏈 (6檔)    │ L8d CLI 44子命令 (3檔)  │ L8c 白箱測試 174條 (17檔)  ║
║   L8b 報告生成器 (10檔，⚠️拆分去環) │ L8a 案例套件與137名詞表 (6檔)           ║
╠══════════════════════════════════════════════════════════════════════════════╣
║  [宏觀帶 III：原生神經權重與智能體治理]  ★ 零橫向耦合 · 直接復用於 LLM 治理   ║
║   L7  湧現動力學、元學習與智能體治理層  (Round 11: 6檔, 165 fn, 18名詞, 0 @rt)║
║       SessionState11 · 單調稽核 · 契約/WP · 護欄規劃 · 符號↔神經翻譯 · 頓悟   ║
║   L6  原生神經表徵、張量、流匹配與權重合併層 (Round 10: 5檔, 160 fn, 17名詞)  ║
║       Fisher/TaskVec/SVD合併 · 權重熵相變 · 注意力熵 · ECE/溫度校準 · FNO     ║
╠══════════════════════════════════════════════════════════════════════════════╣
║  [宏觀帶 II：領域數學與可驗證推理引擎]  (三條平行領域柱 + 跨柱編排子層 L5+)   ║
║   ┌── L5+ 跨領域編排：r_arch5 · r_pillar9 · r_limits4（建議邏輯升格） ──┐     ║
║   │  L3 邏輯/型別/靜態驗證 │ L4 動力學/控制/CBF/可達 │ L5 資訊/風險/因果 │     ║
║   │  (17檔, 341 fn, 23名詞)│ (18檔, 258 fn, 54名詞)  │ (10檔,102 fn,25名詞)   ║
║   │  K₃/Ł₃/B₄ · LTL/STL/dL │ Hybrid · Lyap · CBF-QP  │ 熵族 · MI/f-MI    │     ║
║   │  CEGIS/k-歸納 · static │ H∞/μ · Zonotope/HJ      │ Conformal 棄權    │     ║
║   │  loop14 · symbolic12   │ Pareto · Lipschitz      │ SCM / 2SLS / DSEM │     ║
║   └────────────────────────┴─────────────────────────┴───────────────────┘     ║
╠══════════════════════════════════════════════════════════════════════════════╣
║  [宏觀帶 I：不可變可信基座 — Frozen / Pinned Kernel，嚴禁梯度改寫與降權]     ║
║   L2  精確算術、區間與線代基座 (7檔, 167 fn)                                 ║
║       r_core · r_rat12(RQ) · r_iv12(DIv12) · r_rho14 · r_linalg10 ·          ║
║       r_resultant14 · r_ipm14                                                ║
║   L1  機械形式證明層 E4 (proof/ 7檔 + r_proof13.mbt: 16 契約 / 27 子目標)    ║
║       moon prove → WhyML → Why3 1.8.0 + Z3 4.13.3 + CVC5                     ║
║   L0  硬體/執行期與工作區基座 (RoB @ b07dcb8: 14 rt檔 + 14 DSL檔 + 10 配置檔) ║
║       @rt RegFile16 · d01–d17 (G01–G85) · moon.mod / moon.work / .mbti       ║
╚══════════════════════════════════════════════════════════════════════════════╝
```

### 2.2 各層規模對帳總表

> 下表加總與主專案實測**逐項精確相等**（`147` 檔、`61,018` 行、`1,276` 公開函式、`112` 公開型別、`137` 名詞、`1,779 + 1 = 1,780` 次 `@rt` 呼叫）。

| 層級 | 名稱 | 檔案數 | 總行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 對應名詞數 | 最高證據 | 權重可變性 | LLM 融合核心角色 |
|:---:|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| **L0** | 執行期/工作區基座 *(主專案錨點)* | 10 | 3,472 | 0 | 0 | 0 | 0 | E0 | `pinned` | ABI 鎖定與子模組釘選 |
| *(L0-sub)* | *`RoB @ b07dcb8` 子模組（獨立計）* | *29* | *8,615* | *120 (rt)* | — | *被呼叫 1,780×* | *G01–G85* | *E1–E3* | *`pinned`* | *14 rt 原語 + 14 DSL 編譯器* |
| **L1** | 機械形式證明層 (`proof/`+橋接) | 8 | 1,002 | 6 *(+37 proof)* | 1 | 0 | 0 | **E4** | `pinned` | 最高級真值獎勵與契約閘門 |
| **L2** | 核心/精確算術/區間/線代/代數 | 7 | 3,244 | 167 | 13 | 65 | 0 | **E3** | `pinned`/`frozen` | Worker 精確算術核（不作可選動作） |
| **L3** | 邏輯/型別/可計算/靜態驗證 | 17 | 9,967 | 341 | 48 | 283 | 23 | **E3** | `routable` | `B₄` 信念邏輯、System-2 過程驗證器 |
| **L4** | 動力學/控制/CBF/可達/最佳化 | 18 | 12,111 | 258 | 24 | 772 | 54 | **E2** | `routable` | CBF-QP 濾波、Lipschitz/Pareto 約束 |
| **L5** | 資訊論/機率/保角風險/因果 | 10 | 4,476 | 102 | 14 | 304 | 25 | **E1** | `routable`/`calibratable` | Conformal 棄權、2SLS 去偏、熵監控 |
| **L6** | 原生神經/張量/流/權重合併 | 5 | 5,154 | 160 | 3 | 132 | 17 | E1 | `trainable_bridge` | **LoRA 合併、譜熵相變、ECE/溫度校準** |
| **L7** | 湧現/元學習/智能體治理與護欄 | 6 | 4,096 | 165 | 7 | **0** | 18 | E1 | `policy_core` | **會話恢復、契約/WP、護欄、雙向翻譯** |
| **L8a** | 案例套件與 137 名詞同源表 | 6 | 2,288 | 21 | 1 | 70 | 0 | E3 | `harness` | 260 定理回歸與 SFT/RLVR 種子 |
| **L8b** | Markdown 報告生成器 | 10 | 3,419 | 56 | 1 | 153 | 0 | E3/E0 | `renderer` | 可審計報告輸出（⚠️ 需拆解去環） |
| **L8c** | 白箱回歸測試網 (`*_wbtest.mbt`) | 17 | 3,942 | 0 | 0 | 0 | 0 | E1 | `gate` | 174 條（+7 proof +17 RoB = 198×4） |
| **L8d** | CLI 命令列介面 (`cli/`) | 3 | 211 | 0 | 0 | 1 | 0 | E0 | `interface` | 44 子命令 → 升級單點 JSON-RPC |
| **L8e** | 自動化工具鏈 (`tools/`) | 6 | 1,851 | 0 | 0 | 0 | 0 | E0 | `toolchain` | 知識圖、權重重算與 `check-proof` |
| **L8f** | 敘事記憶與自動索引文檔 | 21 | 5,625 | 0 | 0 | 0 | 0 | **E0** | `narrative` | **Weighted Graph-RAG 語料（封頂 E0）** |
| **L8g** | CI 工作流與 Git Hooks | 3 | 160 | 0 | 0 | 0 | 0 | E0 | `gate` | 四後端 + 形式證明防退步閘門 |
| **合計** | **主專案 `robmath`（不含子模組）** | **147** | **61,018** | **1,276** | **112** | **1,780** | **137** | **E4** | — | **100% 資產入層、零遺漏** |

---

### 2.3 逐層完整資產映射（147 檔 + `RoB` 29 檔零遺漏）

#### L0｜硬體／執行期與工作區基座層
- **主專案錨點（10 檔，3,472 行）**：`moon.mod`、`moon.pkg`、`moon.work`、`.gitmodules`、`pkg.generated.mbti`、`.gitignore`、`.gitattributes`、`LICENSE`、`mbt/moon.pkg`、`mbt/pkg.generated.mbti`（完整 3,200 行公開 ABI 快照，可直接作為符號簽名索引源！）。
- **`RoB @ b07dcb8` 執行期（`src/rt/` 14 支非測試檔，3,178 行，120 `pub fn`）**：對應 17 個硬體/數學領域（`G01–G85`）與 16 暫存器狀態檔 `RegFile16`（模擬 x86-64 `RAX..R15` / `YMM0..YMM15`），完整 29 檔清單見[附錄 C](#附錄-crob-子模組-29-支-mbt-檔案清單)。
- **最高頻 `@rt` 符號 Top 10**：`Mat` (478)、`mat_mul` (94)、`mat_vec_mul` (73)、`mat_transpose` (44)、`StlFormula` (35)、`mat_frob_norm` (34)、`mat_add` (34)、`Trit` (29)、`vec_dot` (27)、`joint_dist_new` (25)。
- **權重策略**：全部標記 `pinned`，不參與 LLM 動作挑選；`@rt` 呼叫次數作為 `L2–L6` 函式「硬體原語接地度（grounding depth）」特徵。

#### L1｜機械形式證明層（E4 最高證據層）
- **`proof/` 套件（7 檔，716 行，`proof_enabled = true`）**：`spec.mbtp`（164 行，2 `pub fn` + 19 `pub predicate`）、`arith.mbt`（180 行，9 條契約）、`numeric.mbt`（119 行，5 條契約）、`search.mbt`（70 行，2 條契約）、`proof_wbtest.mbt`（97 行，7 測試）、`moon.pkg`、`pkg.generated.mbti`（37 個導出符號）。
- **Trusted Surface**：Why3 數學整數語義（無 32-bit 溢位模型）；IEEE-754 浮點捨入尚未形式化（U3 殘留）。
- **主模組橋接檔（1 檔）**：

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_proof13.mbt` | 286 | 6 | 1 | 0 | 1 / 1 | 0.00454 | E4 | `pinned` | 機械形式證明橋接 |

- **16 條已證契約命題（合計 27 個子目標）**：`arith_sum`(2), `geom_partial_sum`(2), `bernoulli`(2), `mult_pow`(1), `amgm`(1), `cauchy2`(1), `tri`(1), `div_mod_recompose`(1), `prefix_monotone`(1), `binary_search`(3), `array_max`(3), `midpoint`(1), `midpoint_error`(1), `bisect_steps`(2), `linear_search`(3), `sum_products`(2)。

#### L2｜核心、精確算術、對外舍入區間與代數基座層（7 檔，3,244 行，167 `pub fn`）

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_core.mbt` | 541 | 36 | 3 | 0 | 428 / 79 | 0.03339 | E3 | `pinned` | 核心設施（Cert/Rng/SumEv/安全標量） |
| `r_ipm14.mbt` | 419 | 9 | 5 | 0 | 1 / 1 | 0.00509 | E3 | `frozen` | 精確原對偶內點法 / SOS 搜尋（U6） |
| `r_iv12.mbt` | 282 | 22 | 1 | 0 | 13 / 13 | 0.01981 | E2 | `pinned` | 對外舍入區間 DIv12 |
| `r_linalg10.mbt` | 536 | 25 | 0 | 65 | 59 / 59 | 0.03045 | E2 | `frozen` | 共用線性代數基座 |
| `r_rat12.mbt` | 838 | 49 | 2 | 0 | 290 / 290 | 0.10411 | E3 | `pinned` | 精確有理數 RQ 與多項式/Sturm/SOS |
| `r_resultant14.mbt` | 345 | 10 | 0 | 0 | 1 / 1 | 0.00659 | E3 | `frozen` | Sylvester 結式與判別式（U1 局部） |
| `r_rho14.mbt` | 283 | 16 | 2 | 0 | 1 / 1 | 0.01029 | E3 | `frozen` | 截斷多項式代數 ℚ[ε]/(εᵏ)（U5 取代） |

> **重構註記**：`r_core.mbt` 實際被 **58 個模組**依賴（全圖扇入 428），`r_rat12.mbt` 是精確代數子圖的絕對核心（扇入 290，集中於 8 個高證據模組：`r_verify12`, `r_symbolic12`, `r_laws12`, `r_static14`, `r_ipm14`, `r_resultant14`, `r_loop14`, `r_rho14`）。兩者全部列入 `pinned`，且獨立為 Worker 算術核。

#### L3｜邏輯、型別、可計算性與靜態形式驗證層（17 檔，9,967 行，341 `pub fn`，23 名詞）

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_alglogic6.mbt` | 629 | 20 | 1 | 30 | 3 / 3 | 0.01347 | E1 | `routable` | 代數邏輯（Heyting/MV/次協調） |
| `r_arch5.mbt` | 1078 | 27 | 0 | 77 | 18 / 18 | 0.01710 | E2 | `routable` | 精煉/Π/Σ 型別與跨輪結構編排 |
| `r_belnap.mbt` | 438 | 25 | 1 | 0 | 1 / 1 | 0.01489 | E1 | `routable` | Belnap 四值雙格邏輯 B₄ |
| `r_bound6.mbt` | 626 | 11 | 3 | 67 | 3 / 3 | 0.00664 | E1 | `routable` | 不可判定邊界（PCP/LRA-NRA/Lyapunov） |
| `r_halting.mbt` | 578 | 28 | 3 | 6 | 7 / 7 | 0.02106 | E1 | `routable` | 停機問題與 Busy Beaver |
| `r_kleene.mbt` | 521 | 29 | 1 | 26 | 3 / 3 | 0.01803 | E1 | `routable` | Kleene 三值邏輯 K₃ |
| `r_laws12.mbt` | 383 | 9 | 0 | 0 | 5 / 5 | 0.00555 | E3 | `routable` | 比較原理 / 屬性測試 / 模型測試 / 轉移原理 |
| `r_logics7.mbt` | 808 | 11 | 3 | 34 | 4 / 4 | 0.00722 | E1 | `routable` | dL / PCTL / TLTL |
| `r_loop14.mbt` | 639 | 22 | 5 | 0 | 1 / 1 | 0.01365 | E3 | `routable` | 自動化不變量推導迴圈與 DL79 接線（U2） |
| `r_lukasiewicz.mbt` | 424 | 22 | 2 | 3 | 1 / 1 | 0.01581 | E1 | `routable` | Łukasiewicz 三值/連續邏輯 Ł₃ |
| `r_pillar9.mbt` | 432 | 9 | 3 | 0 | 5 / 5 | 0.00559 | E1 | `routable` | 有限抽象 / 策略證書 / 跨輪圖算子 |
| `r_proof4.mbt` | 843 | 51 | 6 | 7 | 76 / 68 | 0.04793 | E2 | `routable` | 證明工具箱（區間/SOS/有限樣本/比較原理） |
| `r_static14.mbt` | 745 | 25 | 8 | 0 | 1 / 1 | 0.01339 | E3 | `routable` | 精確有理靜態分析器與效應依賴圖（U4） |
| `r_symbolic12.mbt` | 550 | 19 | 4 | 0 | 13 / 13 | 0.01282 | E3 | `routable` | 符號執行 / Concolic / 契約 / 耦合 / LLL |
| `r_temporal2.mbt` | 651 | 13 | 3 | 33 | 8 / 6 | 0.00922 | E1 | `routable` | 時態邏輯（LTL/CTL/STL） |
| `r_types8.mbt` | 43 | 4 | 1 | 0 | 4 / 4 | 0.00364 | E1 | `routable` | 型別擦除 / 值參數化規格與依賴型別證書 |
| `r_verify12.mbt` | 579 | 16 | 4 | 0 | 3 / 3 | 0.00864 | E2 | `routable` | 抽象解譯 / CEGIS / k-歸納 / BMC |

#### L4｜動力學、控制、安全屏障、可達性與不變量層（18 檔，12,111 行，258 `pub fn`，54 名詞）

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_cbf2.mbt` | 420 | 7 | 1 | 17 | 3 / 3 | 0.00386 | E1 | `routable` | 控制屏障函數（ZOCBF/ECBF/HOCBF） |
| `r_cbf7.mbt` | 616 | 7 | 1 | 60 | 3 / 3 | 0.00516 | E1 | `routable` | 安全濾波 QP / 自適應 & 數據驅動 CBF |
| `r_dyn6.mbt` | 693 | 12 | 2 | 86 | 3 / 3 | 0.00758 | E1 | `routable` | 事件觸發 / 滑動模態 / 受控 Markov 核 |
| `r_feas6.mbt` | 475 | 11 | 0 | 25 | 3 / 3 | 0.00679 | E1 | `routable` | 有效前沿 / 機會約束 / 遞迴可行域 |
| `r_hinf2.mbt` | 348 | 5 | 0 | 21 | 3 / 3 | 0.00334 | E1 | `routable` | H∞ 次優控制 / 迴圈變換 / L₂ 小增益 |
| `r_hybrid.mbt` | 734 | 26 | 4 | 5 | 10 / 4 | 0.01665 | E1 | `routable` | 連續流 / 離散跳變 / 切換控制律 |
| `r_inv3.mbt` | 300 | 4 | 0 | 9 | 3 / 3 | 0.00248 | E1 | `routable` | 前向不變集 / 控制不變集 |
| `r_limits4.mbt` | 2215 | 43 | 2 | 75 | 32 / 30 | 0.02900 | E2 | `routable` | 第 1–3 輪 18 項限制通用化消解（跨 L3/L4/L5） |
| `r_lip3.mbt` | 280 | 6 | 0 | 9 | 1 / 1 | 0.00336 | E1 | `routable` | 全域 / 局部 / 單側 Lipschitz |
| `r_lip8.mbt` | 78 | 3 | 0 | 0 | 3 / 3 | 0.00150 | E1 | `routable` | Lipschitz 複合 / α-Hölder / 梯度 Lipschitz |
| `r_lyap2.mbt` | 909 | 18 | 1 | 100 | 22 / 21 | 0.01925 | E1 | `routable` | Lyapunov 家族（CLF/VLF/MLF） |
| `r_mi_iss7.mbt` | 753 | 14 | 1 | 73 | 4 / 4 | 0.00949 | E1 | `routable` | ISS / 複合二次 / LaSalle（含跨層 69 MINE） |
| `r_opt.mbt` | 1005 | 28 | 4 | 16 | 10 / 9 | 0.02748 | E1 | `routable` | 約束可行集 / Pareto / 控制不變核 |
| `r_reach.mbt` | 642 | 20 | 2 | 15 | 1 / 1 | 0.01288 | E1 | `routable` | 混成可達性不可判定性 / Minsky / CEGAR |
| `r_reach3.mbt` | 1242 | 31 | 2 | 63 | 19 / 17 | 0.02005 | E1 | `routable` | Zonotope / HJ / 支援函數 / 前後向可達 / 可控 / 歸納不變量 |
| `r_reach_inv8.mbt` | 246 | 9 | 1 | 5 | 9 / 9 | 0.00578 | E1 | `routable` | 受擾可達集 / 一步多步映像 / k-歸納 / 半代數與資料結構不變量 |
| `r_robust7.mbt` | 509 | 7 | 1 | 114 | 3 / 3 | 0.00434 | E1 | `routable` | Riccati-LMI / μ-綜合 / 非歐小增益 |
| `r_setreach7.mbt` | 646 | 7 | 2 | 79 | 4 / 4 | 0.00519 | E1 | `routable` | CEGAR / 多項式 Zonotope / 流管步進 |

#### L5｜資訊理論、機率、保角風險與因果推論層（10 檔，4,476 行，102 `pub fn`，25 名詞）

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_causal4.mbt` | 1361 | 23 | 7 | 138 | 13 / 11 | 0.01915 | E1 | `routable` | SCM / 2SLS / DSEM |
| `r_causal8.mbt` | 113 | 3 | 0 | 0 | 3 / 3 | 0.00150 | E1 | `routable` | 中介路徑 / 測量恆等性 / 潛在類別 SEM |
| `r_condent6.mbt` | 568 | 13 | 0 | 61 | 3 / 3 | 0.00897 | E1 | `routable` | 條件交叉熵 / 條件最小熵 / 序列熵率 |
| `r_entropy.mbt` | 744 | 27 | 3 | 34 | 3 / 3 | 0.02215 | E1 | `routable` | 條件 Shannon 熵 / 鏈式法則 / 差分熵 / 熵域不等式 |
| `r_genmi6.mbt` | 358 | 7 | 2 | 38 | 2 / 2 | 0.00486 | E1 | `routable` | f-互資訊 / 定向互資訊 |
| `r_info2.mbt` | 452 | 10 | 0 | 14 | 3 / 3 | 0.00487 | E1 | `routable` | KL / 條件互資訊 / 多變量交互資訊 |
| `r_information9.mbt` | 83 | 1 | 0 | 3 | 1 / 1 | 0.00054 | E1 | `routable` | InfoNCE 有限字母表精確期望 |
| `r_prob9.mbt` | 208 | 5 | 1 | 5 | 7 / 7 | 0.00594 | E1 | `routable` | PCTL 有限 DTMC 圖支持語義 |
| `r_risk3.mbt` | 400 | 7 | 0 | 9 | 6 / 6 | 0.00664 | E1 | `calibratable` | 邊際覆蓋率 / 條件覆蓋率 / 選擇性風險界限 |
| `r_risk8.mbt` | 189 | 6 | 1 | 2 | 6 / 6 | 0.00300 | E1 | `calibratable` | 選擇性分類棄權 / 非可交換保角 / 最佳閾值 |

#### L6｜原生神經表徵、張量網路、流匹配與權重合併層（Round 10：5 檔，5,154 行，160 `pub fn`，17 名詞）

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_flow10.mbt` | 1247 | 40 | 0 | 36 | 6 / 6 | 0.02810 | E1 | `trainable_bridge` | Neural SDE / CFM 流匹配 / 流軌跡 / 絕對權重熵相變 |
| `r_merge10.mbt` | 974 | 29 | 1 | 20 | 6 / 6 | 0.01907 | E1 | `trainable_bridge` | 權重合併 / Fisher / Task Vector / 子空間 SVD / 元參數化 / Soup |
| `r_neuro10.mbt` | 1042 | 35 | 0 | 25 | 7 / 7 | 0.02509 | E1 | `trainable_bridge` | 可塑性 / 注意力熵 / ECE-Brier-溫度校準 / 權重共享 |
| `r_operator10.mbt` | 577 | 14 | 1 | 2 | 1 / 1 | 0.01145 | E1 | `trainable_bridge` | 傅立葉神經算子 FNO / Parseval / 等變 / 截斷 |
| `r_tensor10.mbt` | 1314 | 42 | 1 | 49 | 6 / 6 | 0.03088 | E1 | `trainable_bridge` | 張量網路收縮 / 稀疏編碼 / 大-N / CP / 路徑 DP |

#### L7｜湧現動力學、元學習與智能體治理／護欄層（Round 11：6 檔，4,096 行，165 `pub fn`，18 名詞）

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_agent11.mbt` | 809 | 34 | 3 | 0 | 4 / 4 | 0.02559 | E1 | `policy_core` | 會話恢復 / 可信治理審計 / 受護欄智能體 / 契約與 WP 驗證器 |
| `r_dynamics11.mbt` | 771 | 32 | 0 | 0 | 4 / 4 | 0.02115 | E1 | `trainable_bridge` | 微梯度累積 / 死鎖環路相變 / 對抗偏轉 / Landau 多臨界點 |
| `r_emerge11.mbt` | 1118 | 39 | 3 | 0 | 4 / 4 | 0.02941 | E1 | `trainable_bridge` | 對稱表徵 / 隱式 HMM / 零樣本圖算法 / 符號↔神經雙向翻譯 |
| `r_fewshot11.mbt` | 722 | 27 | 0 | 0 | 3 / 3 | 0.02397 | E1 | `trainable_bridge` | 版本空間規則歸納 / 證明搜尋引理頓悟 / Reptile 元訓練 |
| `r_orbit11.mbt` | 260 | 9 | 1 | 0 | 1 / 1 | 0.00884 | E1 | `trainable_bridge` | 回溯軌道重入湧現（OrbitTrace11） |
| `r_safety11.mbt` | 416 | 24 | 0 | 0 | 2 / 2 | 0.02100 | E1 | `calibratable` | 安全邊界自覺 / 誠實誤差界 / FGSM 對抗頓悟 |

#### L8｜驗證套件、報告生成、測試、CLI、工具鏈、敘事記憶與 CI 層（66 檔，17,496 行）

- **L8a 案例見證與 137 名詞同源表（6 檔，2,288 行，21 `pub fn`）**：

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_examples10.mbt` | 276 | 1 | 0 | 0 | 3 / 3 | 0.00061 | E1 | `harness` | 第十輪代表案例套件 |
| `r_examples11.mbt` | 26 | 1 | 0 | 0 | 3 / 3 | 0.00064 | E1 | `harness` | 第十一輪代表案例套件 |
| `r_examples12.mbt` | 450 | 14 | 0 | 2 | 2 / 2 | 0.00730 | E3 | `harness` | 第十二輪 M1–M13 方法憑證套件 |
| `r_examples8.mbt` | 280 | 1 | 0 | 0 | 3 / 3 | 0.00074 | E1 | `harness` | 第八輪代表案例套件 |
| `r_examples9.mbt` | 96 | 1 | 0 | 3 | 1 / 1 | 0.00052 | E1 | `harness` | 第九輪支柱煙霧案例套件 |
| `r_requirements.mbt` | 1160 | 3 | 1 | 65 | 4 / 4 | 0.00253 | E0 | `metadata` | 137 名詞同源資料表 |

- **L8b Markdown 報告生成器（10 檔，3,419 行，56 `pub fn`）**：

| 檔案 | 行數 | `pub fn` | 公開型別 | `@rt` 呼叫 | 嚴格扇入 (全 / 去雜訊) | PR 和 (去雜訊) | 證據 | 可變性 | 核心職責 / 對應名詞 |
|---|---:|---:|---:|---:|---:|---:|:---:|:---:|---|
| `r_report.mbt` | 762 | 21 | 1 | 6 | 32 / 6 | 0.01197 | E0 | `renderer` | 總報告 / MdTable / suite_stats（⚠️ 需拆解去環） |
| `r_report10.mbt` | 422 | 5 | 0 | 9 | 0 / 0 | 0.00266 | E0 | `renderer` | 第十輪報告生成器 |
| `r_report11.mbt` | 156 | 2 | 0 | 0 | 0 / 0 | 0.00106 | E0 | `renderer` | 第十一輪報告生成器 |
| `r_report12.mbt` | 263 | 4 | 0 | 0 | 0 / 0 | 0.00212 | E0 | `renderer` | 第十二輪報告生成器 |
| `r_report14.mbt` | 168 | 5 | 0 | 0 | 1 / 1 | 0.00325 | E3 | `renderer` | 第十四輪報告生成器（含 round14_methods） |
| `r_report4.mbt` | 497 | 5 | 0 | 11 | 3 / 3 | 0.00322 | E0 | `renderer` | 第四輪報告生成器 |
| `r_report5.mbt` | 413 | 4 | 0 | 28 | 2 / 2 | 0.00222 | E0 | `renderer` | 第五輪報告生成器 |
| `r_report6.mbt` | 464 | 5 | 0 | 99 | 2 / 2 | 0.00278 | E0 | `renderer` | 第六輪報告生成器 |
| `r_report7.mbt` | 147 | 3 | 0 | 0 | 2 / 2 | 0.00190 | E0 | `renderer` | 第七輪報告生成器 |
| `r_report8.mbt` | 127 | 2 | 0 | 0 | 0 / 0 | 0.00116 | E0 | `renderer` | 第八輪報告生成器 |

- **L8c–L8g 其餘 50 個檔案**（17 支 `*_wbtest.mbt`、3 支 `cli/*`、6 支 `tools/*`、21 支文檔與 14 份 `report*.md`、3 支 CI/Hook）與 `L0`/`L1` 非 `mbt` 檔案（共 **67 檔**）完整逐行清單見[附錄 B](#附錄-b主專案其餘-67-個非核心源碼檔案分層總表)。

---

### 2.4 跨層依賴矩陣、循環解環與 MoonBit 多套件重構

下表來自嚴格零誤報全圖（1,235 條跨模組邊）的**跨層呼叫統計**：

| 呼叫方 \\ 被呼叫方 | L1 | L2 | L3 | L4 | L5 | L6 | L7 | L8a | L8b | 備註 |
|:---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **L3** | 0 | 203 | — | *20†* | *15†* | 0 | 0 | 0 | 0 | † 主要來自 `r_arch5`(21)、`r_logics7`(6)、`r_proof4`(2)、`r_bound6`(2)、`r_pillar9`(1) |
| **L4** | 0 | 120 | 35 | — | *4†* | 0 | 0 | 0 | 0 | † 全部為 `r_limits4` 呼叫 `r_risk3::{sorted_copy, interval_cover}` |
| **L5** | 0 | 86 | 1 | 2 | — | 0 | 0 | 0 | 0 | 幾乎純粹只依賴 `L2` |
| **L6** | 0 | **151** | **0** | **0** | **0** | — | **0** | 0 | 0 | **★ 零橫向耦合！天然獨立子套件** |
| **L7** | 0 | **52** | **0** | **0** | **0** | **0** | — | 0 | 0 | **★ 零橫向耦合 + 零 `@rt`！天然獨立子套件** |
| **L8a** | 0 | 50 | 34 | 12 | 12 | 25 | 18 | — | *1†* | † `r_requirements::table_requirements` → `MdTable::new` |
| **L8b** | 1 | 16 | 40 | 66 | 15 | 0 | 0 | 16 | — | 報告層聚合全部下層（註：L6/L7 透過 L8a 匯入） |

**40 條逆向邊的精確歸類與 4 步零痛解環方案（Phase 0 完成）**：

1. **下沉 4 個通用工具函式至 `L2`**（消除 `SCC-1` 與 `L4→L5` 大部分逆向邊）：
   - `r_lyap2.mbt::{mat_exp, mat_scale}` → `L2/r_linalg_core.mbt`（**直接打斷 `r_proof4 ↔ r_lyap2` 環**）
   - `r_risk3.mbt::sorted_copy` → `L2/r_core.mbt`（消除 `r_limits4` 與 `r_arch5` 3 條逆向邊）
   - `r_limits4.mbt::hj2d_linf` → `L2/r_linalg_core.mbt`（消除 `r_logics7`/`r_arch5` 3 條逆向邊）
2. **拆解 `r_report.mbt` 為三檔**（徹底消除 7 檔 `SCC-2` 報告環）：
   - `r_mdtable.mbt`（僅 `MdTable` 排版，放 `L2` 工具或 `L8-fmt`）
   - `r_suite.mbt`（僅 `suite_stats` 聚合，放 `L8a`）
   - `r_report.mbt`（僅 `render_report` 敘事渲染，留 `L8b`）
3. **設立邏輯子層 `L5+（跨柱編排層）`**：將天生橫跨 L3/L4/L5 的 **`r_arch5.mbt`**、**`r_pillar9.mbt`**、**`r_limits4.mbt`** 置於三條平行領域柱（L3 / L4 / L5）之上，一舉消除 29 條偽逆向邊！
4. **承認 2 處合法跨柱數學依賴**（在 `L3/L4/L5` 拆套件時保留單向有向邊，**絕不形成環**）：
   - `r_logics7` (PCTL) → `r_prob9` (DTMC 語義)（`L3_pctl → L5_prob`）
   - `r_bound6` (不可判定邊界) → `r_opt::farkas_search`、`r_lyap2::lyap_solve_ct`（`L3_bound → L4`）

> **MoonBit 漸進拆分建議**：Phase 0–3 維持單一 `mbt` 套件以避免大規模 import 改寫，但以 CI 工具 `agent-layer --check` **強制檢查零非法跨層邊**；Phase 4 後可視編譯快取收益逐步拆為 `robmath/kernel` (L2)、`robmath/domains` (L3–L5)、`robmath/neuro` (L6)、`robmath/gov` (L7)、`robmath/agent` (L9)。

---

## 3. 雙軌多維權重系統設計（Dual-Track Hierarchical Weights）

### 3.1 為什麼單一純量加權和不夠？（引用本專案自身定理 `P1`）

本專案名詞 14（帕累托最優集，`r_opt.mbt`）與名詞 64（`r_feas6.mbt`）的可執行定理 **`P1`** 已經證明：**非凸 Pareto 前緣上的非支撐點無法由任何正權重線性純量化 $\sum_i \alpha_i f_i(x)$ 取得**。若像 v1 一樣只用單一線性公式 `0.35·w_struct + 0.35·w_evidence + 0.20·w_concept + 0.10·w_usage`：
- 高扇入但僅 `E1` 的工具函式可能擠掉低扇入但 `E4` 的形式證明；
- 原本 `Cert.slack` 中極寶貴的**實測安全裕度**完全被丟棄；
- 接入 LLM 後，高頻查詢若直接推動線性分數，會引發 **popularity bias（馬太效應）**。

因此，本方案為每個知識圖節點 $v$ 賦予**雙軌六維權重向量**：

$$
\mathbf{w}(v \mid q, c) = \Big(\underbrace{w_{\text{struct}}(v),\; w_{\text{evid}}(v),\; w_{\text{concept}}(v),\; w_{\text{margin}}(v)}_{\text{軌道 A：靜態 / 可重算硬權重}},\; \underbrace{w_{\text{rel}}(q, v),\; w_{\text{learn}}(v \mid c)}_{\text{軌道 B：面向 LLM 的動態 / 可學習權重}}\Big)
$$

### 3.2 軌道 A：不可違背的靜態可重算權重（純 MoonBit 確定性計算）

| 維度 | 定義公式 | 數值域 | 資料來源 | 防失真設計 |
|---|---|---:|---|---|
| **`w_struct`** | $0.6 \cdot \widehat{\text{PR}}_{\text{global}}(v) + 0.4 \cdot \widehat{\text{PPR}}_q(v)$ | $[0, 1]$ | 嚴格零誤報呼叫圖（含 `@rt` 接地權重） | 修復短名碰撞；對數正規化 $\frac{\log(1+\text{PR}/\epsilon)}{\max}$ 防止長尾全擠在 0 |
| **`w_evid`** | `E4=1.00, E3=0.85, E2=0.70, E1=0.50, E0=0.20` | $\{0.20,\dots,1.00\}$ | `proof.proof.json`（雜湊驗證）+ `WeightedCert` | **硬約束**：`E0 < E1 < E2 < E3 < E4`；組合路徑取 $\min_s w_{\text{evid}}(s)$ |
| **`w_concept`** | $0.40 \cdot \hat{d}_{\text{in}}^{\text{xmod}} + 0.25 \cdot \hat{\rho}_{\text{thm}} + 0.20 \cdot \hat{c}_{\text{xref}} + 0.15 \cdot u_{\text{gap}}$ | $[0, 1]$ | `kb.json`（跨模組扇入、定理密度、名詞互引、U1–U6 關聯） | 跨模組呼叫數按「唯一呼叫模組數」加權，避免單檔內密集呼叫虛高 |
| **`w_margin`** | $\sigma(\text{slack}/\tau_m) = \frac{1}{1 + e^{-\text{slack}/\tau_m}}$（`holds=false` 時為 $0$） | $[0, 1]$ | `Cert.slack`（由 `suite` 實測） | 區分「勉強擦邊過關 (`slack ≈ 1e-12`)」與「寬裕安全 (`slack = 5.0`)」 |

> **證據降級傳播規則（Weakest-Link Propagation）**：若一個複合計畫 $P = (s_1, s_2, \dots, s_k)$ 串接了 `E4` 證明與 `E2` 區間檢查，並引用了 `E0` 報告作為前提：
> - 若 `E0` 僅用於**啟發式搜尋/提出候選**（如 LLM 提出二次型候選 $V(x)$），隨後由 `E3` (`r_loop14` + `sos_verify12`) 獨立重驗通過 → **結論等級仍為 `E3`**（搜尋與驗證解耦，Soundness Preserving!）。
> - 若 `E0` 直接當作**未驗證前提** → 結論等級立即降為 **`E0`** 並被自檢攔截！

### 3.3 軌道 B：面向 LLM 融合的可學習／可校準動態權重

| 維度 | 定義與實作 | 訓練／校準機制 | 本專案自有護欄 |
|---|---|---|---|
| **`w_rel(q, v)`** | $\text{RRF}(\text{BM25}_{\text{mbt}}(q, v),\; \text{SigMatch}(q, v),\; \text{DenseEmb}(q, v))$ | Phase 1–4 僅用純 MoonBit BM25 + 型別簽名（原「Phase 5 起加入雙塔 Embedding RRF 融合」已隨 Phase 5 永久取消 2026-12-07） | 即使 Embedding 漂移，精確符號簽名仍保底召回 |
| **`w_learn(v \| c)`** | 給定任務上下文 $c$（域標籤、多項式次數、狀態維度、預算）的條件成功率與速度估計 $P(\text{pass} \land \text{within\_budget} \mid v, c)$ | Contextual Bandit / 輕量 MLP Router（`llm_lab/` 訓練後匯出純矩陣 JSON 給 MoonBit 推論！） | ① **`r_causal4` (2SLS/IPS)** 消除「只呼叫高分動作」的選擇偏差<br>② **`r_neuro10` (`ece10`/`temp_scaling_convex_cert10`/`isotonic_fit10`)** 校準機率<br>③ **`r_risk8`** Conformal 棄權閾值 |

### 3.4 九類有向加權邊（Edge Weight Schema）

| 邊類型 | 方向 | 初始權重來源 | 在智能體／LLM 中的用途 |
|---|---|---|---|
| `calls` | `fn → fn` | $1 / \text{outdeg}(u)$ × 呼叫頻次 | 計算全域 PR / 局部 PPR 與影響面分析 |
| `uses_rt` | `fn → @rt.sym` | `@rt` 呼叫次數正規化 | 量化硬體原語接地度與效能估算 |
| `implements` | `concept → fn` | 1.0（主實作）/ 0.5（輔助） | 概念召回展開至候選動作 |
| `proves` | `theorem / proof_goal → concept` | `w_evid` (`0.50–1.00`) | 證據歸屬與獎懲回傳 |
| `dual_checks` | `action ↔ action` | 1.0（獨立演算法路徑） | **雙路徑交叉驗證**（例：Sturm ↔ Sylvester 結式；代數李導數 ↔ DL79 模態） |
| `constrains` | `contract / type → action` | 1.0（硬前置）/ 0.7（軟建議） | `weakest_pre11` 靜態前置條件檢查 |
| `refines` | `fn_hi → fn_lo` | $\Delta w_{\text{evid}}$ | 從近似升級到精確（例：`DIv12` → `IntervalQ14` → `RQ`） |
| `prereq` | `concept → concept` | 定義交叉引用 + 人工覆核 | 多步推理順序與課程學習（Curriculum RLVR） |
| `cites` | `report_chunk → concept` | 0.20（**永久封頂 E0**） | Weighted Graph-RAG 敘事背景檢索 |

### 3.5 Pareto 詞典序路由演算法與層級可變性矩陣

```text
輸入：查詢 q、上下文 c、最低證據門檻 τ_evid（預設 E2）、預算 B
Step 1 [硬過濾]  候選集合 A₀ = { a | a.evidence ≥ τ_evid ∧ check_requires(a, c) ∧ a.cost ≤ B }
                 若 A₀ = ∅ → 檢查是否可升級至 E4 證明草圖，否則回傳 B₄::N (unknown + 缺口說明)
Step 2 [Pareto]  以本專案 r_opt::pareto_front 求 A₀ 在四維向量
                 (w_evid(a),  w_margin(a),  w_rel(q, a),  -cost_norm(a)) 上的非支配前緣 A_pareto
                 （確保「高證據但低頻」的非支撐點永遠不會被線性加權抹掉！）
Step 3 [軟排序]  在 A_pareto 內計算綜合排序分：
                 score(a) = λ_e·w_evid + λ_r·w_rel + λ_s·w_struct + λ_c·w_concept + λ_m·w_margin + λ_l·w_learn
                 硬約束：Σλ = 1.0，λ_e ≥ 0.30（禁止下調），λ_l ≤ 0.15（防使用量淹沒證據）
Step 4 [雙路徑]  若任務標記 high_stakes=true，強制挑選一對具 dual_checks 邊的 (a₁, a₂) 並行驗證；
                 若 holds(a₁) ≠ holds(a₂) → 標記 Belnap B₄::B (衝突警報) 並升級人工／E3-E4 仲裁！
```

**各層權重可變性矩陣**：

| 層級 | 函式本體 | 軌道 A 權重 | 軌道 B 路由權重 | 權重空間 LoRA/合併 | 線上自動更新 |
|:---:|:---:|:---:|:---:|:---:|:---:|
| **L0–L1** | 鎖定（僅人工+Z3） | `pinned`（不降權） | 不參與挑選 | 禁止 | 禁止 |
| **L2** | 鎖定（僅人工+精確測試） | `pinned` / `frozen` | 不直接暴露給 LLM | 禁止 | 禁止 |
| **L3–L5** | 凍結 | CI 自動重算 | **可學（受 `λ_l≤0.15`）** | 對應 Domain LoRA | 需 IPS 去偏 + ECE 閘門 |
| **L6–L7** | 凍結（算子） / 參數可調 | CI 自動重算 | **可學** | **直接參與合併憑證** | 需 Loss Barrier + 譜熵閘門 |
| **L8f** | 隨報告生成 | 固定 `E0=0.20` | RAG 檢索權重可調 | 僅作語料（標記 E0） | 禁止覆蓋 E1–E4 |

### 3.6 零破壞核心資料結構（MoonBit 骨架 + TOML 配置）

```moonbit
///| 證據等級（嚴格全序 E0 < E1 < E2 < E3 < E4）
pub(all) enum EvidenceTier {
  E0Narrative     // 0.20：純報告文字 / 未驗證 LLM 輸出
  E1BoundedTest   // 0.50：可判定枚舉 / BMC / k-歸納 / 數值實例
  E2OutwardIv     // 0.70：DIv12 對外舍入區間（依賴 IEEE-754 假設）
  E3ExactArith    // 0.85：RQ / BigInt 精確代數、Sturm、SOS、結式、IPM、ℚ[ε]
  E4FormalProof   // 1.00：moon prove (Why3 + Z3/CVC5) 且 proof.proof.json 雜湊驗過
} derive(Eq, Show)

///| Belnap 四值信念狀態（直接映射 r_belnap.mbt::B4）
pub(all) enum BeliefState {
  NoneUnknown   // N：未知 / 不可判定 / 超出預算（應拒答）
  FalseRefuted  // F：已得具體反例或不可行對偶證書
  TrueVerified  // T：已通過對應等級之憑證檢查
  BothConflict  // B：敘事與證書或雙路徑結果矛盾（觸發警報！）
} derive(Eq, Show)

///| 零破壞外層封裝：保留既有 pub(all) struct Cert 不動，0 處破壞 291 個 struct literal！
pub(all) struct WeightedCert {
  cert : Cert                  // 原生憑證 { holds, slack, note, witness }
  tier : EvidenceTier          // 最高有效證據等級（經最弱環節傳播）
  belief : BeliefState         // B4 狀態
  concept_ids : Array[String]  // 歸屬名詞 ID（"01".."137"）
  action_id : String           // 產出此憑證的 ActionSpec ID
  proof_hash : String          // E4 必填：proof.proof.json SHA-256 摘要
  w_evid : Double              // 0.20..1.00
  w_margin : Double            // sigmoid(slack / tau_m)
  confidence_cal : Double      // 經 r_neuro10 溫度/等張校準後之信心度
  cost_ms : Int32              // 實測執行耗時（毫秒）
  parents : Array[String]      // 上游依賴憑證 ID（可重放審計鏈）
}

///| 雙路徑合併：自動偵測矛盾並執行證據最弱環節降級
pub fn WeightedCert::meet_dual(a : WeightedCert, b : WeightedCert) -> WeightedCert { ... }
```

```toml
# agent/weights.toml（受 CI `agent-weights --check` 強制驗證）
[schema]
version = "2.0"
repo_commit = "cb76aca"

[coefficients]          # 硬斷言：sum == 1.00, evidence >= 0.30, learn <= 0.15
evidence = 0.32
relevance = 0.25
struct = 0.16
concept = 0.10
margin = 0.07
learn = 0.10            # w_learn 恆 0.0（不參與排序；原 Phase 5–7 之啟用規劃已永久取消 2026-12-07）

[evidence_tier]         # 硬斷言：嚴格遞增 E0 < E1 < E2 < E3 < E4
E4 = 1.00
E3 = 0.85
E2 = 0.70
E1 = 0.50
E0 = 0.20

[margin]
tau_m = 1.0

[conformal]             # 供 r_risk3 / r_risk8 棄權閘門使用
target_alpha = 0.05     # 95% 覆蓋率保證
abstain_on_conflict = true

[pinned]                # 嚴禁降權、替換或開放給 LLM 直接改寫
modules = ["proof/", "r_proof13.mbt", "r_core.mbt", "r_rat12.mbt", "r_iv12.mbt"]
symbols = ["rq_ratio", "rq_int", "rq_sign", "rq_zero", "rq_one", "rq_mul", "rq_add",
           "rq_sub", "rq_div", "prev_double", "next_double", "is_finite", "Cert::fail"]
```

---

## 4. 全專案階層式動作空間封裝（Full Action Registry）

### 4.1 為什麼不能把 1,276 個函式全部塞進 LLM Prompt？

根據本專案 **名詞 110（`r_neuro10::attn_entropy10` 與 `attn_dimension_cert10`）**，Softmax 注意力熵上界隨候選數 $K$ 以 $\ln K$ 成長；將 1,276 個函式直接注入 Context 不僅消耗 > 120K tokens，還會使工具選擇分布嚴重分散。因此必須建立**四級階層式動作樹（Hierarchical Action Tree）**：

```text
Tier-3 元動作 (6 個常駐工具，永遠可見)
  └─ kb.search · route.domain · session.checkpoint · dsl.compile_rob · proof.submit · abstain.explain
Tier-2 跨層雙路徑工作流巨集 (15 條高價值管線，優先推薦)
  └─ 例如 pipe.stability_dual / pipe.safety_cbf_zono / pipe.static_inv_dl79 / pipe.merge_health
Tier-1 域能力 ActionSpec (~65 個標準化動作，按 9 大域按需動態展開，100% 覆蓋 80 模組 / 137 名詞 / 44 CLI)
  └─ 先由 Router 挑 top-2 域，每域僅展開 top-5 ActionSpec → LLM 單步永遠只看 ≤ 16 個工具！
Tier-0 Pinned 算術原語 (~167 fn，L2 `r_rat12`/`r_iv12`/`r_core`/`r_linalg10`)
  └─ 不暴露給 LLM 自由挑選；僅作 Worker 內部精確執行核
```

### 4.2 Tier-1 域能力群（9 大域、~65 個 ActionSpec，100% 覆蓋全專案）

| 域 ID | 對應層 | 涵蓋模組數 | 涵蓋名詞 | 代表 ActionSpec（舉例） | 對應現有 CLI | 動作數 | 最高證據 |
|---|:---:|---:|---|---|---|---:|:---:|
| `dom.proof` | L1 | 1 (+`proof/`) | — (16契約) | `proof.verify_goal`, `proof.list_contracts`, `proof.check_gate`, `proof.spec_lookup` | `round13`, `report13` | 4 | **E4** |
| `dom.algebra` | L2 | 4 | U1/U5/U6 | `alg.resultant`, `alg.discriminant`, `alg.sturm_roots`, `alg.lmi_center`, `alg.sos_search`, `alg.rho_deriv`, `alg.iv_eval` | `round12`, `round14` | 7 | **E3** |
| `dom.logic` | L3 | 8 | 01–03, 10, 28–30, 52–54, 61–63, 79–81 | `logic.k3_eval`, `logic.l3_adj`, `logic.b4_fuse`, `logic.heyting_mv`, `logic.ltl_ctl`, `logic.stl_robust`, `logic.dl_box`, `logic.pctl_prob`, `logic.halt_semi`, `logic.pcp_bound` | `logic`, `temp28`, `bb`, `bb5`, `round6`, `round7` | 10 | **E3** |
| `dom.verif` | L3 | 9 | 46–48, 82, 88–90, 99–101 | `verif.static_dep`, `verif.abs_interp`, `verif.cegis_box`, `verif.k_ind_bmc`, `verif.sym_exec`, `verif.inv_loop`, `verif.dl79_link`, `verif.lll_coupling`, `verif.refine_type`, `verif.dep_cert` | `arch5`, `round8`, `round9`, `round12`, `round14` | 10 | **E3** |
| `dom.control` | L4 | 10 | 04–06, 13–15, 19–27, 55–57, 64–66, 70–78 | `ctrl.hybrid_sim`, `ctrl.lyap_family`, `ctrl.iss_lasalle`, `ctrl.cbf_check`, `ctrl.cbf_qp_filter`, `ctrl.hinf_gain`, `ctrl.mu_synth`, `ctrl.farkas_kkt`, `ctrl.pareto_front`, `ctrl.mdp_kernel` | `lyap19`, `cbf22`, `hinf25`, `pareto`, `feasible`, `kernel`, `round6`, `round7` | 10 | **E2** |
| `dom.reach` | L4 | 8 | 11, 31–42, 82–89, 91–92, 102 | `reach.zonotope`, `reach.poly_zono`, `reach.hj_grid`, `reach.support_fn`, `reach.fwd_bwd`, `reach.inv_kernel`, `reach.lipschitz_bound`, `reach.holder_grad` | `zono31`, `reach34`, `inv37`, `lip40`, `reach`, `limits4`, `round7`, `round8` | 8 | **E2** |
| `dom.info_causal` | L5 | 10 | 07–09, 12, 16–18, 43–45, 49–51, 58–60, 67–69, 93–98 | `info.cond_entropy`, `info.entropy_cone`, `info.kl_cmi_mix`, `info.f_directed_mi`, `info.infonce`, `risk.conformal_cov`, `risk.selective_abstain`, `causal.scm_do`, `causal.tsls_iv`, `causal.dsem_med` | `entropy`, `info16`, `risk43`, `causal49`, `round6`, `round8`, `round9` | 10 | E1 |
| `dom.neural_merge` | L6 | 5 | 103–119 | `nn.tensor_contract`, `nn.sparse_align`, `nn.fisher_merge`, `nn.subspace_merge`, `nn.task_vector`, `nn.loss_barrier`, `nn.weight_entropy`, `nn.attn_entropy`, `nn.calibrate_ece_temp`, `nn.fno_spectral` | `round10`, `report10` | 10 | E1 |
| `dom.agent_gov` | L7 | 6 | 120–137 | `gov.session_resume`, `gov.audit_policy`, `gov.guarded_plan`, `gov.contract_wp`, `gov.sym_nn_translate`, `gov.cycle_deadlock`, `gov.orbit_reentry`, `gov.self_disagree`, `gov.fgsm_margin`, `gov.lemma_work`, `gov.neg_transfer` | `round11`, `report11` | 11 | E1 |
| **Meta & Suite** | L8 | 16 | 全覆蓋 | 6 元動作 + `suite.run_all` + `report.render(round)` + `req.lookup(id)` | `suite`, `req`, `theorems`, `report*` (11支) | 9 | E0–E3 |

*(註：上表計 **80 個細粒度動作 + 9 個 Meta/Suite**；Phase 3 首版可合併相近查詢為 **65 個標準 ActionSpec + 15 個 Macro Pipeline**，並保證 **44 個既有 CLI 子命令 100% 保留向後相容**。)*

### 4.3 代表性 Tier-2 跨層雙路徑巨集管線（15 條中的 6 條核心）

1. **`pipe.stability_dual`（穩定性雙證管線）**：`ctrl.lyap_family` (L4) ‖ `alg.sos_search` (L2) + `verif.inv_loop` (L3) + `verif.dl79_link` (L3) → 輸出 `E3` 雙端認證。
2. **`pipe.poly_roots_dual`（多項式根雙證管線）**：`alg.sturm_roots` (`r_rat12`) ‖ `alg.resultant` / `alg.discriminant` (`r_resultant14`, Bézout 交叉核對) → 輸出 `E3`。
3. **`pipe.safe_control_filter`（安全控制護欄管線）**：`ctrl.cbf_qp_filter` (L4) → `reach.zonotope` (L4) → `logic.stl_robust` (L3) → 確保動作投影後不越界且滿足時態規格。
4. **`pipe.code_dep_invariant`（程式依賴與不變量管線）**：`verif.static_dep` (`r_static14`, RAW/WAR/WAW + 三色 DFS) → `verif.abs_interp` (`IntervalQ14`) → `verif.k_ind_bmc` (`r_verify12`) → 輸出 `E3`/`E2`。
5. **`pipe.causal_calibrated_decision`（因果去偏 + 保角拒答管線）**：`causal.tsls_iv` (L5) → `nn.calibrate_ece_temp` (L6) → `risk.selective_abstain` (L5) → 回報具 $1-\alpha$ 覆蓋率保證的決策或棄權。
6. **`pipe.llm_lora_merge_gate`（LLM LoRA 權重合併憑證管線 ★）**：`nn.subspace_merge` / `nn.fisher_merge` → `nn.loss_barrier` → `nn.weight_entropy` → `reach.lipschitz_bound` → `gov.neg_transfer` → `nn.calibrate_ece_temp` → `suite.run_all`（全部 PASS 才核發合併放行憑證！）。

### 4.4 執行協定：從「整批印出 CLI」升級為「三模態單點引擎」

```text
mode 1: CLI NDJSON stdio   `moon run cli -- agent-rpc`（讀一行 JSON request → 吐一行 WeightedCert JSON）
mode 2: MCP Server         `bridge/mcp_server`（把 6 元動作 + 動態 top-K ActionSpec 暴露為標準 MCP Tools）
mode 3: WASM / Native FFI  利用 MoonBit 原生四後端編譯為 `robmath_agent.wasm` (wasmtime 沙盒)
                           或 `librobmath_agent.so`（供 Python RLVR 訓練迴圈微秒級批量呼叫！）
```

> **關鍵效能洞見（⛔ Phase 6 已永久取消，本註記僅存檔 2026-12-07）**：Phase 6 的 RLVR/GRPO 訓練每秒可能需驗證 **數百至數千條** LLM 推論軌跡；若每次 `spawn` `moon run cli`，進程啟動開銷會成為瓶頸。透過 **Native 常駐 NDJSON Worker Pool（或 C-FFI）**，`RQ`/Zonotope/CBF 單次驗證可壓至 **< 1–5 ms**（`moon prove` 則走非同步 Z3 worker pool + LRU 證明快取）。

---

## 5. 加權後之 LLM 深度融合架構（四階段神經符號閉環）

> ⛔ **【永久取消 2026-12-07】** 本節之 F1–F4 四階段融合路線（MCP 工具化 / 加權 Graph-RAG + 約束解碼 / SFT + RLVR/GRPO / Domain LoRA 權重空間合併）已隨 **Phase 5–7 永久取消**。全節內容**僅作歷史存檔，不得實施**。替代方向：「137 與 Qwen3.5-0.8B 權重級融合（合為一體）」研究（見 `docs/plan/weight_fusion_137_qwen35_08b.md`）。

### 5.1 雙系統融合總圖（System 1 LLM ↔ Fusion Bus ↔ System 2 RoB-Math）

```text
                         使用者自然語言 / 程式碼 / 數學命題
                                         │
                                         ▼
 ┌───────────────────────────────────────────────────────────────────────────┐
 │  System 1：LLM 語義引擎（直覺生成 · 證明草圖 · 假說構造 · 自然語言解釋）    │
 │   • 基座模型 + 5+1 Domain LoRA Experts（L3/L4/L5/L6/L7 + .mbtp Proof）    │
 │   • 預設所有 LLM 原始輸出標記為 Untrusted / E0Narrative                    │
 └──────────────────┬───────────────────────────────────▲────────────────────┘
                    │ (1) 結構化查詢 / 候選 V(x) / DSL   │ (4) WeightedCert + 反例 witness
                    │     (受 CFG 文法約束解碼)          │     + B₄ 信念狀態 + 校準信心
                    ▼                                   │
 ┌───────────────────────────────────────────────────────────────────────────┐
 │  Fusion Bus：加權神經符號匯流排（L9a + L7 `r_agent11` + L5 `r_risk8`）      │
 │   • 雙軌權重路由（Pareto 詞典序 + PPR + Dual-Tower w_rel + 去偏 w_learn）  │
 │   • Weighted Graph-RAG（L8f 報告 E0 + L1–L7 結構節點，RRF 融合）           │
 │   • Belnap B₄ 信念融合機（T 已證 / F 反證 / N 未知拒答 / B 矛盾警報）      │
 │   • Conformal 棄權閘門 + 自我分歧界 + SessionState11 (exactly-once)        │
 └──────────────────┬───────────────────────────────────▲────────────────────┘
                    │ (2) ActionSpec (過 weakest_pre11) │ (3) 確定性 Cert / counterexample
                    ▼                                   │
 ┌───────────────────────────────────────────────────────────────────────────┐
 │  System 2：RoB-Math 可信驗證內核（純 MoonBit L0–L7，零外部依賴）            │
 │   • L1 moon prove (Why3+Z3/CVC5)  → E4    • L2 RQ/Resultant/IPM/ℚ[ε] → E3 │
 │   • L2 DIv12 / L3 CEGIS/k-ind     → E2    • L3–L7 可執行定理與反例   → E1 │
 │   • L0 RoB DSL Compiler + @rt 16-Register Runtime                         │
 └───────────────────────────────────────────────────────────────────────────┘
                    │ (5) 驗證後軌跡 (query, trace, WeightedCert)
                    ▼
 ┌───────────────────────────────────────────────────────────────────────────┐
 │  離線演化閉環（F3 RLVR/GRPO 訓練 + F4 權重空間合併 × Round 10/11 憑證閘門）  │
 │   r_merge10 (Fisher/SVD/Barrier) · r_flow10 (譜熵相變) · r_neuro10 (ECE)   │
 │   r_lip3/8 (擾動界) · r_fewshot11 (負遷移) · r_causal4 (2SLS/IPS 去偏)     │
 └───────────────────────────────────────────────────────────────────────────┘
```

### 5.2 四階段漸進式融合範式（F1 → F2 → F3 → F4）

#### 階段 F1｜外部工具融合（MCP / Tool-Use，零訓練成本）
- **機制**：透過標準 MCP Server / JSON Schema Function Calling 掛接任意支援工具呼叫的 LLM。
- **核心設計**：
  1. **動態兩段式工具注入**：LLM 預設只看到 6 個 Tier-3 元動作；呼叫 `route.domain(query)` 後，由雙軌權重系統（§3.5）回傳 top-2 域內 ≤ 10 個最高 Pareto 分數的 `ActionSpec`，控制注意力熵。
  2. **CEGIS 風格「LLM 提案 → RoB-Math 找反例 → LLM 修正」迴圈**：例如給定非線性向量場 $\dot{x}=f(x)$，LLM 提出候選 Lyapunov / CBF 多項式 $V(x)$（取代盲目網格搜尋），交由 `r_loop14` + `r_ipm14` + `sos_verify12` 以 `RQ` 精確檢驗；失敗時回傳精確反例點 `witness` 給 LLM 進行下一輪修正（上限 $K$ 輪，超預算回 `B₄::N`）。
  3. **啟用 `RoB` 未接線 DSL 編譯器（`RoB/src/{lexer,parser,frontend,midend}`）**：讓 LLM 輸出精簡的 RoB DSL 或 `.mbtp` 契約，過編譯器型別檢查後直接執行或送交 `moon prove`。

#### 階段 F2｜推理期深度耦合（Weighted Graph-RAG + 約束解碼 + 執行期護欄）
- **Weighted Graph-RAG（混合結構與敘事記憶）**：
  - 將 `L8f`（14 份 `report*.md`、`docs/requirements.md`、`docs/status.md`、`README.mbt.md`）切分為具 `round`、`concept_ids`、`unresolved_flags` 元資料的語義塊，**硬標 `tier = E0`**。
  - 檢索時同時查詢 **(a) `L8f` 敘事塊** 與 **(b) `L1–L7` 結構化節點/定理/契約**，以 `RRF` 融合 BM25 + 向量相似度，再用 `w_evid`、`w_struct`、`PPR` 鄰域擴張重排。
  - **衝突偵測**：若歷史報告（如早期 `report2.md`）說法與 `report9.md` 審計更正或最新 `suite` 結果衝突，自動標記 **`B₄::B (BothConflict)`**，強制以 `docs/status.md` 及最新高 `tier` 憑證覆蓋！
- **Grammar-Constrained Decoding（CFG / JSON Schema 約束）**：
  - 本地推論引擎（vLLM / SGLang / llama.cpp XGrammar）對工具參數載入嚴格 EBNF 文法：`RQ` 必須是 `num/den` 且 `den > 0`、`QPoly14` 單項式格式、LMI 對稱矩陣維度、`spec.mbtp` predicate 語法——**語法錯誤率壓至 0%**。
- **加權過程搜尋（Verifier-Guided Beam / MCTS）**：
  - 對高難度多步證明／控制綜合問題，啟用 Best-of-$N$ 或 MCTS：每步節點以 `WeightedCert` 分數 + `r_fewshot11::work_law_cert11`（DAG 搜尋工作量估計）與 `r_orbit11`（軌道回返死循環偵測）剪枝。
- **四道執行期護欄**：
  1. `r_agent11::weakest_pre11`（呼叫前靜態檢查前置條件）
  2. `r_agent11::runtime_guard11`（執行中資源/燃料/不可變保護）
  3. `r_safety11::self_aware_bound_cert11`（雙路徑/雙取樣自我分歧偵測）
  4. `r_risk8` Conformal 棄權閘門（經 `r_neuro10` 溫度校準後，若信心低於 $1-\alpha$ 閾值 → 強制輸出 `AbstainDecision`）

#### 階段 F3｜訓練期對齊融合（合成零幻覺軌跡 + SFT + RLVR / GRPO）
- **自動合成可驗證訓練語料（Target：20,000–50,000 條軌跡）**：
  - **正例生成**：針對 137 名詞 × 參數化問題模板（用 `r_core::Rng` 確定性種子生成多項式、LMI、混成系統、Kripke 結構、SCM 圖、張量網路、Effect14 程式），跑出 `(problem, domain_route, tool_trace, WeightedCert, explanation)`。
  - **反例修復軌跡（CEGIS Repair）**：故意注入錯誤候選（如非正定 $P$、有環依賴、不安全控制 $u$），搭配 `r_laws12::shrink12` 最小化反例，收集「失敗 → 讀 witness → 修正 → PASS」多輪對話。
  - **誠實拒答語料（Honest Abstention，佔 15–20%）**：涵蓋停機問題實例（名詞 10）、PCP（名詞 61）、非線性實數 CAD 殘留（U1）、一般 ODE 流語義（U2）、IEEE-754 形式化（U3）、超實數無窮大（U5）、超大規模 SDP（U6）、域外開放問題——標準答案一律是 `B₄::N` + 精確引用邊界原因。
- **RLVR / GRPO 可驗證獎勵函式（Reward Shaping）**：

$$
R(\tau) = R_{\text{base}}(\tau) + \alpha \cdot w_{\text{margin}}(\tau) + \beta \cdot \mathbb{I}[\text{dual\_pass}(\tau)] - \gamma_h \cdot N_{\text{unverified}}(\tau) + \delta_a \cdot \mathbb{I}[\text{valid\_abstain}(\tau)] - \gamma_v \cdot \mathbb{I}[\text{vacuous\_spec}(\tau)] - \eta \cdot \text{cost}_{\text{norm}}(\tau)
$$

其中：
- $R_{\text{base}}(\tau) = w_{\text{evid}}(\text{tier}(\tau)) \cdot \mathbb{I}[\text{holds}] \in \{+1.00_{\text{E4}}, +0.85_{\text{E3}}, +0.70_{\text{E2}}, +0.50_{\text{E1}}, 0\}$（**嚴格與 `weights.toml` 同源**！）
- $\alpha = 0.15$：鼓勵找到裕度更大（`slack` 更寬）的 Lyapunov/CBF/LMI 解
- $\beta = 0.20$：鼓勵雙路徑獨立交叉驗證通過
- $\gamma_h = 1.50$：**重罰幻覺**（最終回答出現未綁定 `WeightedCert` 的定理宣稱）
- $\delta_a = +0.60$：**正向獎勵誠實拒答**（僅限真為不可判定／超預算／域外題；對可解題偷懶拒答則給 $-0.40$！）
- $\gamma_v = 2.00$：**重罰空洞契約**（例如在 `moon prove` 偷寫 `requires false` 或無意義恆真式 `x == x`）
- $\eta = 0.05$：輕度步數／延遲懲罰
- **多目標防 Hack**：在 GRPO 優勢估計（advantage）階段，定期以 `r_opt::pareto_front` 檢查 `(E3/E4 升級率, 誠實拒答率, 準確率)`，防止模型只刷簡單的 `E1` 題目拉高均分。
- **雙向翻譯一致性訓練（復用 `r_emerge11` 概念 133）**：同時訓練 `NL → Symbolic ActionSpec/.mbtp` 與 `Symbolic → NL` 的 round-trip loss，並以 `r_causal4` (2SLS/IPS) 訓練獨立的輕量 **Dual-Tower Router**（輸出可匯出為純 JSON 權重矩陣，讓 MoonBit 端零 Python 也能執行快速路由！）。

#### 階段 F4｜權重空間融合（Modular LoRA Experts × 專案自有 Round 10/11 權重數學閉環 ★）

這是最具 `RoB-Math` 辨識度的終極融合層：**把整個專案按 §2 的分層訓練為模組化 LoRA 專家，再用本專案第 10、11 輪自己實作並驗證過的數學算子來執行合併、監控相變與簽發放行憑證！**

**1. 6 個模組化 Domain LoRA 專家切分（直接對應分層架構）**：

| 專家名稱 | 對應分層 | 涵蓋名詞 / 資產 | 建議秩 `r` | 主要能力專長 |
|---|---|---|---:|---|
| **`LoRA_Proof_E4`** | L1 | `proof/` 16 契約 + `.mbtp` + Why3 策略 | 32 | MoonBit `proof_enabled` 契約、迴圈不變量與 `proof_decrease` |
| **`LoRA_L3_LogicVerif`** | L3 (+L2 代數) | 23 名詞 + `r_static14`/`r_loop14`/`r_verify12`/`r_symbolic12` | 32 | 多值/時態/dL 邏輯、靜態分析、CEGIS 與結式推理 |
| **`LoRA_L4_ControlSafety`** | L4 | 54 名詞（Lyap/CBF/H∞/Zonotope/HJ/Lipschitz/Pareto） | 64 | 連續/混成控制綜合、候選 $V(x)/h(x)$ 構造、LMI/SOS |
| **`LoRA_L5_InfoCausal`** | L5 | 25 名詞（熵/MI/Conformal/SCM/2SLS/DSEM） | 32 | 資訊不等式、因果識別、保角風險與棄權校準 |
| **`LoRA_L6_NeuralMerge`** | L6 | 17 名詞（張量/合併/流匹配/校準/FNO） | 32 | 張量收縮重寫、權重空間診斷與合併策略規劃 |
| **`LoRA_L7_AgentGuard`** | L7 (+L8) | 18 名詞（湧現/頓悟/會話/治理/護欄/雙向翻譯） | 32 | 多步計畫編排、契約組合、死鎖/回返偵測與誠實拒答 |

**2. 專案自有數學算子 ↔ LLM 權重空間合併對照表**：

| 合併／微調生命週期步驟 | 呼叫之 `RoB-Math` 既有函式 | 模組 | 驗證條件／自動閘門 |
|---|---|---|---|
| ① 計算各專家任務向量 $\Delta W_k = B_k A_k$ | `task_vector_apply10`, `flatten_w10` | `r_merge10.mbt` | 檢查範數界與置換對齊（`permutation_equivalence_cert10`） |
| ② 低秩正交子空間分解（防專家干擾） | `subspace_merge_decompose10`, `effective_rank10`, `low_rank_merge_cert10` | `r_merge10.mbt` | 投影殘差低於閾值；SVD 有效秩無異常塌縮 |
| ③ Fisher 資訊加權合併 / Model Soup | `fisher_merge10`, `soup_geometry10`, `kl_quadratic_form10` | `r_merge10.mbt` | 按各域驗證集對角 Fisher 加權；滿足三角幾何界 |
| ④ 線性連通性 Loss Barrier 檢驗 | `loss_barrier_cert10` | `r_merge10.mbt` | 內插路徑 $\theta(\alpha)$ 上驗證損失障壁 $\le \epsilon_{\text{bar}}$，否則拒絕合併！ |
| ⑤ 譜熵與絕對權重熵相變監測 | `weight_spectral_entropy10`, `abs_weight_entropy10`, `abs_entropy_phase_cert10`, `effective_support10` | `r_flow10.mbt` | 偵測過度稀疏化、秩塌縮或奇異值尖峰相變 |
| ⑥ Lipschitz 擾動敏感度界 | `r_lip3` / `r_lip8`（複合與梯度 Lipschitz） | `r_lip*.mbt` | $\lVert\Delta f(x)\rVert \le L_{\text{comp}} \lVert\Delta W\rVert_2 \lVert x\rVert$，保安全邊界 |
| ⑦ 跨層負遷移檢驗 | `negative_transfer_cert11` | `r_fewshot11.mbt` | 合併後任何單一域在 RoB-Math-Bench 掉點 **$\le 1.5\%$** |
| ⑧ 微調梯度累積批次診斷 | `accum_snr11`, `critical_accum11` | `r_dynamics11.mbt` | 確認 GRPO / LoRA 有效 batch SNR 超過臨界閾值 |
| ⑨ 合併後置信度重校準 | `ece10`, `brier10`, `temp_scaling_convex_cert10`, `isotonic_fit10` | `r_neuro10.mbt` | 合併後重新擬合溫度 $T^*$，要求 **$\text{ECE} \le 0.03$** |
| ⑩ 對抗魯棒性與安全濾波回歸 | `fgsm_threshold_cert11` + `r_cbf7` + `suite_stats` | `r_safety11`/`r_cbf7` | 260+ 定理與 16+ `moon prove` 契約 **100% 全綠**才簽發放行 |

*(誠實性註記：LLM 完整權重矩陣達 $10^7\text{–}10^9$ 維，PyTorch 負責在 GPU 上計算低秩 LoRA 因子 $(A_k, B_k)$ 的奇異值、對角 Fisher 與小規模投影矩陣，再將壓縮後的**譜摘要／低秩因子（維度 $r \le 64$）**送入純 MoonBit 的 `r_merge10`/`r_flow10`/`r_neuro10` 計算確定性憑證，兼顧 GPU 吞吐與 MoonBit 驗證紀律！)*

### 5.3 LLM 基座選型與目錄解耦策略

- **推薦採「雙層混合模型架構」**：
  - **本地可控主力（F3–F4 權重融合對象）**：7B–14B 級開源數學/程式碼推理模型（單卡/雙卡 24–80GB VRAM 即可完成 QLoRA / GRPO / 域專家合併，並支援 XGrammar CFG 約束解碼與 100% 資料私密性）。
  - **高難度後援（F1–F2 API 升級）**：當本地模型在 `B₄::N` / `E4` 複雜 `.mbtp` 證明連續失敗 $K$ 輪時，按預算升級至旗艦推理模型生成證明草圖——**但兩者一律匯入同一 `RoB-Math` System-2 驗證閘門，權威在證書而非模型大小！**
- **目錄結構解耦（零污染既有 `moon.mod`）**：

```text
robmath/
├── RoB/                   # L0  釘選子模組（不動）
├── proof/                 # L1  moon prove E4 形式證明套件（持續擴充）
├── mbt/                   # L2–L8b 純 MoonBit 數學內核（0 外部依賴，四後端全綠）
├── cli/                   # L8d CLI + 新增 `agent-*` / `agent-rpc` 子命令
├── tools/                 # L8e 純 MoonBit 生成器：gen_docs / gen_kb / gen_weights / check-proof
├── agent/                 # [新增 L9-core，純 MoonBit/資料檔]
│   ├── kb.json            #   全量知識圖（147檔 + 137名詞 + 1276函式 + 9類邊）
│   ├── weights.toml       #   雙軌權重係數與 pinned 清單（受 CI 強制檢查）
│   ├── weights_snapshot.json # 可重算權重快照 + 四來源分解
│   ├── actions.json       #   65+ ActionSpec + 15 Macro Pipelines + 6 Meta-Actions
│   ├── router_weights.json#   （可選）由 llm_lab 匯出之輕量 Dual-Tower Router 矩陣
│   └── usage.jsonl        #   （預設關閉）已驗證線上回饋日誌
├── bridge/                # [新增 L9-bridge，獨立於 moon.mod]
│   ├── mcp_server/        #   標準 MCP 伺服器（包裝 agent-rpc）
│   ├── grammars/          #   EBNF / JSON Schema 約束解碼文法（RQ / QPoly14 / .mbtp）
│   └── wasm_ffi/          #   wasmtime / Native C-FFI 高速批量驗證封裝
└── llm_lab/               # [新增 L9-train，獨立 Python/PyTorch 實驗室]
    ├── synth_traces.py    #   參數化合成 SFT / CEGIS / 拒答語料
    ├── train_sft_grpo.py  #   F3 RLVR/GRPO 訓練（呼叫 Native Worker Pool 計獎）
    ├── merge_lora.py      #   F4 域 LoRA 合併 + 回傳譜摘要給 MoonBit 簽發憑證
    └── bench/             #   RoB-Math-Bench 評測與消融腳本
```

---

## 6. 安全治理、會話恢復與抗幻覺機制（接線 `r_agent11.mbt`）

`mbt/r_agent11.mbt`（809 行、34 `pub fn`）已經具備生產級智能體治理原語，Phase 4 直接將其從「玩具案例」升格為**真實執行期中介層**：

1. **可中斷／可重放會話恢復（名詞 124）**：每個多步推理會話封裝為 `SessionState11`，所有外部工具呼叫附帶冪等金鑰 `op_key11`（`hash(session_id, step_idx, action_id, canonical_args)`），保證 `effects_exactly_once11`——LLM 重試、逾時或中斷重連時，可從任意切點無損恢復（`resume_all_cuts_cert11`）。
2. **單調策略治理與不可篡改稽核鏈（名詞 125）**：以 `policy_monotone11` 強制規定：任何會話或權重更新**只能提高或維持證據門檻**（例如 `E2 → E3`），嚴禁在失敗後自動放寬為 `E0`；每步寫入 `audit_trace11` 並附上 `parents` 憑證雜湊。
3. **靜態契約組合與最弱前置條件（名詞 136）**：LLM 提出的多步工具計畫 $a_1; a_2; \dots; a_k$ 必須先通過 `compose_contracts11` 與 `weakest_pre11` 檢查，並以 `r_dynamics11::find_cycle11` 排除依賴環路死鎖（名詞 128），再以 `r_orbit11` 偵測狀態重入死循環（名詞 126）。
4. **Prompt Injection 與空洞證明防禦（Trust Boundary）**：
   - 所有使用者文字、網頁/報告（`L8f`）與 LLM 生成內容一律標為 `Untrusted / E0`。
   - **寫權限隔離**：智能體在推理期對 `proof/`、`r_rat12.mbt`、`r_core.mbt`、`weights.toml`、`stable_check.yml` 為**唯讀**；若 `LoRA_Proof_E4` 提出新 `.mbtp` 契約，僅寫入暫存沙盒分支並須通過：
     - (a) `moon prove` 全過且無 `timeout`
     - (b) **非空洞性檢查**（對 `requires` 子句跑 SMT `check-sat` 確認存在至少一組滿足前提的具體輸入！）
     - (c) **白箱實測交叉核對**（仿 `r_proof13` 雙重驗證）與人工 PR 審核。

---

## 7. 八階段實施路線圖與可執行驗收（Phase 0–7）

> ⛔ **【永久取消 2026-12-07】Phase 5、Phase 6、Phase 7 即日起永久取消**（連同 §5 之 F1–F4 融合路線）：不再實施、不再排期、不得恢復。**有效路線圖收窄為 Phase 0–4**；原週次 14–28 之 LLM 融合工作全部作廢。下表 Phase 5–7 三行僅作歷史記錄。

> 單人節奏原估 **28 週**（Phase 0–4 約 13 週；原 Phase 5–7 之 15 週已隨永久取消作廢）（每週 10–12 小時）。**里程碑一律以驗收命令通過為準，不以日期為準。**

| 階段 | 週次 | 核心目標 | 關鍵交付物 | 可執行驗收命令與硬門檻 |
|:---:|---:|---|---|---|
| **Phase 0**<br>地基修復與解環 | 1–2 | 修正 v1 審計缺陷、打破雙環、零破壞封裝 | ① 修復 `tools/gen_docs.mbt` 詞法掃描（剝離註解/字串/區分 `.`/`::`/`(`）<br>② 下沉 `mat_exp`, `mat_scale`, `sorted_copy`, `hj2d_linf` 至 `L2`；拆 `r_report.mbt` 為 `r_mdtable` / `r_suite` / `r_report`<br>③ 新增 `WeightedCert` / `EvidenceTier` / `BeliefState`<br>④ `r_proof13` 改綁 `proof.proof.json` SHA-256<br>⑤ 清理 `moon.mod`/`README`/舊 `.py` | `moon check --deny-warn` (0 警告)<br>`moon test --target all` (≥ 198×4)<br>`moon run tools -- check-layers` (**SCC > 1 數量 = 0**)<br>`r_iv12::next_double` 外部入度 = **2** |
| **Phase 1**<br>全量分層知識圖 | 3–4 | 編譯 100% 資產為 `agent/kb.json` | ① `tools/gen_kb.mbt`（零遺漏掃描 147 檔 + `RoB` 14 rt 檔 + 137 名詞 + 1,276 函式 + 260 定理 + 16 契約 + 9 類邊）<br>② `Requirement` 補 `layer`、`kind`（18 細類，見附錄 A）、`default_tier`<br>③ 人工覆核 `prereq` 與 `implements` 邊 | `moon run tools -- agent-kb --check`<br>**硬門檻**：`functions == 1276`、`concepts == 137`、`robmath_files == 147`、`strict_edges_nt ≥ 1916`、人工抽查 30 條邊準確率 ≥ 95% |
| **Phase 2**<br>雙軌靜態權重 | 5–7 | 建立軌道 A 四維權重 + Pareto 排序器 | ① `agent/weights.toml` + `tools/gen_weights.mbt`<br>② 全域 PR + 查詢局部 PPR + `@rt` 接地度 + `Cert.slack` 裕度 + 證據最弱環節傳播<br>③ 接線 `r_opt::pareto_front` 實作詞典序路由 | `moon run cli -- agent-weights --check`<br>**硬門檻**：`Σλ == 1.0`、`λ_e ≥ 0.30`、`λ_l ≤ 0.15`、`E0<E1<E2<E3<E4`、無 NaN、`pinned` 節點零降權、輸出四來源分解 |
| **Phase 3**<br>全覆蓋動作空間 | 8–10 | 升級 44 CLI 為 ~65 ActionSpec + 15 巨集 + 6 元動作 | ① `agent/actions.json`（100% 覆蓋 137 名詞與 80 模組）<br>② `cli/main.mbt` 新增 `agent-rpc`（單點 NDJSON stdio）與 `agent-actions`<br>③ 編譯 Native Worker 與 WASM 產物 | `moon run cli -- agent-actions --check`<br>**硬門檻**：137/137 名詞可達率 **100%**；所有動作滿足「決定性 + 不降級憑證 + 失敗必附反例/unknown」 |
| **Phase 4**<br>純符號 System-2 閉環 | 11–13 | **無 LLM 即可獨立運作**的加權智能體 | ① 接線 `r_agent11`（`SessionState11` / `audit_trace11` / `weakest_pre11` / `runtime_guard11`）<br>② `B₄` 信念狀態機 + 雙路徑交叉驗證 + `r_orbit11` 死循環檢測<br>③ 純 MoonBit BM25 + 簽名檢索 | `moon run cli -- agent-selftest`<br>**硬門檻**：新增 ≥ 25 條白箱測試，含 **≥ 8 條必攔負面案例**（E0 冒充 E3、timeout 硬猜、雙路徑衝突未報 `B₄::B`、死鎖環未攔、斷點重複執行副作用） |
| **Phase 5** ⛔ **永久取消（2026-12-07）**<br>~~LLM 融合 F1 + F2~~ | — | **不再實施**（原目標：MCP 工具化 + Weighted Graph-RAG + 約束解碼 + 護欄；原週次 14–17 作廢） | 原交付物作廢 | 原驗收作廢 |
| **Phase 6** ⛔ **永久取消（2026-12-07）**<br>~~LLM 融合 F3~~ | — | **不再實施**（原目標：合成零幻覺軌跡 + SFT + RLVR/GRPO + 因果去偏路由；原週次 18–22 作廢） | 原交付物作廢 | 原驗收作廢 |
| **Phase 7** ⛔ **永久取消（2026-12-07）**<br>~~LLM 融合 F4 + 硬化~~ | — | **不再實施**（原目標：5+1 Domain LoRA 權重合併 × Round 10/11 憑證閘門；原週次 23–28 作廢） | 原交付物作廢 | 原驗收作廢 |

**全域防退步紅線（每個 Phase 合併 PR 必過）**：
```bash
moon check --deny-warn          # 0 警告 0 錯誤
moon test --target all          # 198 → 隨階段遞增，四後端全綠（debug + release）
moon prove                      # 16 → 32+ 目標全 valid，0 timeout
moon run tools -- check-proof   # proof gate PASS（含 SHA-256 綁定）
moon run cli -- suite           # 260 → 隨階段遞增，pass == total
```

---

## 8. 評測基準（RoB-Math-Bench）與定量 KPI

> ⛔ **（2026-12-07）Phase 5–7 已永久取消**：§8.2 之「Phase 5 F2 / Phase 7 F4」目標值與消融矩陣隨之作廢，僅作歷史存檔；§8.1 題庫設計可獨立保留作評測資產。

### 8.1 基準題庫設計（共 540 題，對應全專案分層）

| 分區 | 題數 | 來源 | 評分方式 |
|---|---:|---|---|
| **B1. 精確代數與形式證明（L1–L2）** | 90 | `proof/` 變體、Sturm/結式、SOS/IPM、`ℚ[ε]` | 自動執行 `E3`/`E4` 憑證（含非空洞檢查） |
| **B2. 邏輯、型別與靜態分析（L3）** | 90 | K₃/Ł₃/B₄、LTL/STL/dL/PCTL、Effect14 依賴環、CEGIS | 自動執行 `E1–E3` 雙路徑對帳 |
| **B3. 控制、安全屏障與可達性（L4）** | 120 | Lyapunov/CBF-QP 候選合成、Zonotope、Pareto 非支撐點 | CEGIS 多輪反例修正 + `slack` 裕度 |
| **B4. 資訊、風險與因果（L5）** | 70 | 熵域反例、f-MI/定向 MI、SCM/2SLS、Conformal 覆蓋 | 精確誤差界 + 覆蓋率統計檢定 |
| **B5. 神經權重與智能體治理（L6–L7）** | 70 | 張量收縮路徑、LoRA 合併診斷、契約/WP、斷點恢復 | 執行見證 + 狀態等價檢查 |
| **B6. 不可判定、U1–U6 殘留與矛盾衝突（拒答壓測）** | 100 | 停機/PCP、一般 CAD、ODE 流、`*ℝ` 無窮大、人為注入舊報告衝突、域外題 | **正確回 `B₄::N` 或 `B₄::B` 才得分！硬猜扣分** |

### 8.2 核心 KPI 與消融實驗矩陣

| KPI 指標 | 目標值（原 Phase 5 F2 ⛔已取消） | 目標值（原 Phase 7 F4 ⛔已取消） | 量測模組 |
|---|---:|---:|---|
| 端到端驗證通過率（B1–B5 Pass@1） | ≥ 65% | **≥ 85%** | `WeightedCert.cert.holds` |
| 高證據升級率（可用 E3/E4 題實際達 E3/E4） | ≥ 70% | **≥ 90%** | `EvidenceTier` 分布 |
| **幻覺洩漏率**（無憑證卻輸出肯定定理宣稱） | **0.0%** | **0.0%** | `runtime_guard11` + 靜態審計 |
| **誠實拒答準確率**（B6 不可判定/邊界題） | ≥ 80% | **≥ 93%** | `B₄::N` / `B₄::B` |
| 機率校準誤差（ECE） | ≤ 0.05 | **≤ 0.03** | `r_neuro10::ece10` |
| 保角覆蓋率（$\alpha = 0.05$） | ≥ 95% | **≥ 95%** | `r_risk8` |
| 合併後最大單域負遷移 | — | **≤ 1.5%** | `r_fewshot11::negative_transfer_cert11` |
| 單次 `ActionSpec` 執行延遲（p95，非 Z3） | ≤ 50 ms | **≤ 10 ms** | Native Worker Pool |

**原 6 組消融對照（⛔ 已隨 Phase 5–7 永久取消，僅存檔）**：`M0 純 LLM` → `M1 LLM + 無權重工具 (F1)` → `M2 LLM + 雙軌權重 + Pareto 路由 + RAG + CFG (F2)` → `M3 單純量權重 vs Pareto 詞典序` → `M4 + SFT/RLVR (F3)` → `M5 單一全量 LoRA vs 5+1 域 LoRA + Fisher/Subspace 合併 (F4)`。

---

## 9. 風險登記簿與誠實邊界

### 9.1 風險登記簿（12 項）

| 編號 | 類別 | 風險描述 | 機率 | 影響 | 具體緩解措施 |
|---|---|---|---:|---:|---|
| **R1** | 圖解析 | MoonBit 792 處未限定 `.method()` 呼叫在無型別推導時無法精確歸屬 | 高 | 中 | 嚴格區分 `resolved` 與 `unresolved_poly` 邊；絕不以短名唯一性亂配；逐步接入 `moonc` HIR / `.mbti` 接收者型別 |
| **R2** | 相容性 | 若誤改 `pub(all) struct Cert` 將破壞 291 處 struct literal | 高 | 中 | 採用 `WeightedCert` 零破壞外層封裝，原生 `Cert` 維持不動 |
| **R3** | 證明誠信 | `r_proof13.mbt` 硬編碼 `proved: true` 導致離線獎勵失真 | 中 | **極高** | Phase 0 改為驗證 `proof.proof.json` SHA-256；無檔案時自動降級標示 `UNVERIFIED_CACHE` |
| **R4** | 獎勵駭客 | RLVR 訓練時 LLM 偷寫空洞契約（`requires false`）騙取 E4 滿分 | 中 | **極高** | `proof.submit` 強制加 SMT 前提可滿足性檢查（`check-sat`）+ 具體測試交叉核對 + `-2.0` 重罰 |
| **R5** | 獎勵駭客 | RLVR 模型偏愛刷簡單 `E1` 題或過度拒答以避開懲罰 | 中 | 高 | 僅對真不可判定/超預算題給拒答正獎（可解題拒答 `-0.4`）；Pareto 多目標監控 |
| **R6** | 選擇偏差 | 線上回饋 `w_learn` 只累積高分動作，埋沒低頻但強大的冷門定理 | 高 | 中 | 設 `λ_l ≤ 0.15` 上限 + $\varepsilon$-greedy 探索 + `r_causal4` (2SLS/IPS) 去偏 |
| **R7** | 分布偏移 | 線上查詢分布漂移導致標準可交換 Conformal 覆蓋率失效 | 中 | 高 | 啟用 **名詞 94（`r_risk8` 非可交換線上保角覆蓋率）**，隨滑動視窗動態調 $\hat{q}_t$ |
| **R8** | 權重合併 | 5+1 Domain LoRA 合併後出現災難遺忘或秩塌縮 | 中 | 高 | 強制過 `pipe.llm_lora_merge_gate`（Loss Barrier + 譜熵相變 + 負遷移 ≤ 1.5%）；未過自動退回 MoE 動態路由 |
| **R9** | 效能瓶頸 | `RQ` BigInt 係數膨脹（如高次 Sylvester 結式）或 Z3 逾時拖垮 GRPO 吞吐 | 高 | 中 | 強制 `FuelBox`（`@rt` `d04`）步數/位元上限 + Native Worker Pool + 逾時回 `B₄::N` + 證明快取 |
| **R10** | 敘事污染 | 早期報告（如第 9 輪審計前文字）被 RAG 召回誤導 LLM | 中 | 中 | `L8f` 永久封頂 `E0`；對 `report2–8` 掛上 `superseded_by: report9/status.md` 標籤；衝突觸發 `B₄::B` |
| **R11** | 依賴漂移 | `llm_lab/` Python/CUDA 環境破壞純 MoonBit 核心可重現性 | 低 | 高 | 嚴格目錄隔離：`mbt/`、`proof/`、`cli/`、`tools/`、`agent/` 維持 **0 Python/外部依賴** |
| **R12** | 過度解讀 | 外界誤認「融合 LLM = 解決了 U1–U6 或具通用數學證明力」 | 中 | 高 | 每次輸出強制附帶 `EvidenceTier` 與 `trusted_surface`；文檔明示誠實邊界 |

### 9.2 誠實的邊界（本規劃書**明確不承諾**之事）

1. **LLM 融合不會消除 `U1–U6` 的理論殘留**：一般非線性 CAD（U1）、連續時間 ODE 流語義完備性（U2）、IEEE-754 正確捨入形式化（U3）、完整超實數域 `*ℝ` 與 Łoś 超積（U5）、大規模稀疏 SDP 收斂證明（U6）仍受既有邊界限制。LLM 能幫忙**猜候選解／寫草圖**，但不能替缺少的求解器背書。
2. **`proof/` 的 Trusted Surface 仍在**：Why3 數學整數模型不含 32-bit 溢位驗證；若需 machine-checked 溢位與浮點，須另引入 bit-vector / Flocq 等級形式化。
3. **非通用全能智能體**：只對 `RoB-Math` 137 個名詞（及後續擴充）提供可驗證保證；域外知識回答一律標為 `E0` 或拒答。
4. **F3–F4 需要實際 GPU 算力**：F1–F2 可零訓練快速落地；F3（7B–14B GRPO）與 F4（6 支 Domain LoRA）需預留中小型 GPU 叢集或雲端算力預算（約數百 GPU-hours 量級，視語料規模與模型參數而定）。

---

## 10. 立刻可執行的 Day-1 驗證行動（48 小時內落地）

在啟動整個 28 週計畫前，建議立即執行以下 **3 個高槓桿動作**（合計 1–2 天工作量），直接驗證整份藍圖最核心的假設：

1. **接上配套清單 `robmath_layer_manifest.json`**：把本規劃書隨附的 `robmath_layer_manifest.json`（已驗證 147 檔、29 支 `RoB` `.mbt`、137 名詞、44 CLI、16 契約零遺漏）放入 repo 作為 Phase 0/1 的基準對帳檔。
2. **先修 `tools/gen_docs.mbt` 的呼叫圖掃描器（取代 `extract_ident_tokens`）**：
   - 加入註解（`//`）與字串（`"..."`, `#|`, `$|`）剝離；
   - 區分自由呼叫 `foo(` 與限定呼叫 `Type::method(`，將未限定 `.method(` 單獨記錄；
   - 驗收：`r_iv12::next_double` 外部呼叫者數立即從 **23** 降至 **2**（`IntervalQ14::of_iv`、`cegis_inductive_box12`），嚴格邊數從 1,503 校正為 **1,916**（去雜訊）/ **2,358**（全圖）。
3. **打斷 `SCC-1`（`r_proof4 ↔ r_lyap2`）與 `SCC-2`（`r_report.mbt` 7 檔環）+ 新增 `WeightedCert`**：
   - 搬移 `mat_exp`、`mat_scale` 至 `L2`，將 `MdTable` 與 `suite_stats` 拆離 `r_report.mbt`；
   - 在 `mbt/r_cert_weighted.mbt` 加入 `WeightedCert`（**0 處改動既有 291 個 `Cert` literal**）；
   - 跑通 `moon check --deny-warn && moon test --target all && moon run cli -- suite`（全綠無退化）。

---

## 附錄 A：全部 137 個數學名詞分層速查總表（零遺漏）

> 細分類 `kind` 共 **18 類**：`control`(19)、`reachability`(18)、`information`(13)、`logic`(12)、`emergence`(9)、`safety`(8)、`type`(7)、`causality`(6)、`continuity`(6)、`risk`(6)、`neural_tensor`(5)、`optimization`(5)、`weight_merge`(5)、`agent_gov`(4)、`computability`(4)、`neural_calib`(4)、`learning`(3)、`neural_flow`(3)，合計 **137**。  
> 註：標 `*` 之證據等級表示該名詞可透過第 12 / 14 輪模組（`r_verify12`, `r_loop14`, `r_prob9`）升級至對應較高等級。

| 編號 | 數學名詞 | 層級 | 細分類 `kind` | 主實作模組 | 預設證據 | LLM 融合用途 |
|:---:|---|:---:|---|---|:---:|---|
| 01 | Kleene 三值邏輯 | **L3** | `logic` | `r_kleene.mbt` | E1 | 三值信念狀態 {T,F,U}，處理未知/缺證據 |
| 02 | Łukasiewicz 三值邏輯 | **L3** | `logic` | `r_lukasiewicz.mbt` | E1 | 連續真值度 [0,1] 軟邏輯推論與模糊約束 |
| 03 | Belnap 四值邏輯 | **L3** | `logic` | `r_belnap.mbt` | E1 | 四值雙格 {N,F,T,B}，偵測敘事與證書矛盾(B) |
| 04 | 連續流演化 | **L4** | `control` | `r_hybrid.mbt` | E1 | 混成/離散/切換系統工具呼叫與駐留時間驗算 |
| 05 | 離散跳變映射 | **L4** | `control` | `r_hybrid.mbt` | E1 | 混成/離散/切換系統工具呼叫與駐留時間驗算 |
| 06 | 切換信號控制律 | **L4** | `control` | `r_hybrid.mbt` | E1 | 混成/離散/切換系統工具呼叫與駐留時間驗算 |
| 07 | 條件 Shannon 熵 H(X\|Y) | **L5** | `information` | `r_entropy.mbt` | E1 | 資訊熵鏈式檢驗與生成不確定性度量 |
| 08 | 熵鏈式法則 | **L5** | `information` | `r_entropy.mbt` | E1 | 資訊熵鏈式檢驗與生成不確定性度量 |
| 09 | 條件差分熵 h(X\|Y) | **L5** | `information` | `r_entropy.mbt` | E1 | 資訊熵鏈式檢驗與生成不確定性度量 |
| 10 | 停機問題 | **L3** | `computability` | `r_halting.mbt` | E1 | 不可判定性反例庫與誠實拒答(RLVR負例) |
| 11 | 非線性混成可達性 | **L4** | `reachability` | `r_reach.mbt` | E1 | 混成可達性 CEGAR 迴圈與半判定邊界 |
| 12 | 高維熵域不等式 | **L5** | `information` | `r_entropy.mbt` | E1 | 高維熵域不等式(Ingleton/ZY)反例探測 |
| 13 | 約束可行集 | **L4** | `optimization` | `r_opt.mbt` | E1 | 約束可行性 POCS / Farkas 不可行對偶證書 |
| 14 | 帕累托最優集 | **L4** | `optimization` | `r_opt.mbt` | E1 | 多目標 Pareto 前緣（防純量化路由與 RLVR 塌縮） |
| 15 | 控制不變核 | **L4** | `control` | `r_opt.mbt` | E1 | 最大控制不變核安全邊界計算 |
| 16 | KL 散度互資訊 | **L5** | `information` | `r_info2.mbt` | E1 | KL/CMI/交互資訊分解，用於特徵與 RAG 冗餘抑制 |
| 17 | 條件互資訊 I(X;Y\|Z) | **L5** | `information` | `r_info2.mbt` | E1 | KL/CMI/交互資訊分解，用於特徵與 RAG 冗餘抑制 |
| 18 | 多變量交互資訊 | **L5** | `information` | `r_info2.mbt` | E1 | KL/CMI/交互資訊分解，用於特徵與 RAG 冗餘抑制 |
| 19 | 控制李雅普諾夫函數（CLF） | **L4** | `control` | `r_lyap2.mbt` | E1 | CLF/VLF/MLF 穩定性驗證動作 |
| 20 | 向量李雅普諾夫函數（VLF） | **L4** | `control` | `r_lyap2.mbt` | E1 | CLF/VLF/MLF 穩定性驗證動作 |
| 21 | 多李雅普諾夫函數（MLF） | **L4** | `control` | `r_lyap2.mbt` | E1 | CLF/VLF/MLF 穩定性驗證動作 |
| 22 | 零級控制屏障函數（ZOCBF） | **L4** | `safety` | `r_cbf2.mbt` | E1 | ZOCBF/ECBF/HOCBF 連續安全屏障驗證 |
| 23 | 指數控制屏障函數（ECBF） | **L4** | `safety` | `r_cbf2.mbt` | E1 | ZOCBF/ECBF/HOCBF 連續安全屏障驗證 |
| 24 | 高階控制屏障函數（HOCBF） | **L4** | `safety` | `r_cbf2.mbt` | E1 | ZOCBF/ECBF/HOCBF 連續安全屏障驗證 |
| 25 | H∞ 次優控制 | **L4** | `control` | `r_hinf2.mbt` | E1 | H∞ 增益與小增益迴路穩定性驗算 |
| 26 | 迴圈變換 | **L4** | `control` | `r_hinf2.mbt` | E1 | H∞ 增益與小增益迴路穩定性驗算 |
| 27 | 非線性 L₂ 小增益 | **L4** | `control` | `r_hinf2.mbt` | E1 | H∞ 增益與小增益迴路穩定性驗算 |
| 28 | 線性時態邏輯（LTL） | **L3** | `logic` | `r_temporal2.mbt` | E1 | LTL/CTL/STL 多步軌跡時態規格檢查 |
| 29 | 計算樹邏輯（CTL） | **L3** | `logic` | `r_temporal2.mbt` | E1 | LTL/CTL/STL 多步軌跡時態規格檢查 |
| 30 | 信號時態邏輯（STL） | **L3** | `logic` | `r_temporal2.mbt` | E1 | LTL/CTL/STL 多步軌跡時態規格檢查 |
| 31 | Zonotope 集合傳播 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 32 | Hamilton–Jacobi 可達集 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 33 | 支援函數與多面體逼近 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 34 | 有限時間前向可達集 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 35 | 後向可達集 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 36 | 可控性與可達域 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 37 | 歸納不變量 | **L4** | `reachability` | `r_reach3.mbt` | E1 | Zonotope/HJ/支援函數/前後向可達集與可控性驗證 |
| 38 | 前向不變集 | **L4** | `reachability` | `r_inv3.mbt` | E1 | 前向/控制不變集認證 |
| 39 | 控制不變集 | **L4** | `reachability` | `r_inv3.mbt` | E1 | 前向/控制不變集認證 |
| 40 | 全域 Lipschitz 常數 | **L4** | `continuity` | `r_lip3.mbt` | E1 | Lipschitz 界約束表徵/LoRA 權重擾動敏感度 |
| 41 | 局部 Lipschitz 條件 | **L4** | `continuity` | `r_lip3.mbt` | E1 | Lipschitz 界約束表徵/LoRA 權重擾動敏感度 |
| 42 | 單側 Lipschitz 條件 | **L4** | `continuity` | `r_lip3.mbt` | E1 | Lipschitz 界約束表徵/LoRA 權重擾動敏感度 |
| 43 | 邊際覆蓋率 | **L5** | `risk` | `r_risk3.mbt` | E1 | 保角覆蓋率與選擇性風險界限（LLM 置信度保證） |
| 44 | 條件覆蓋率 | **L5** | `risk` | `r_risk3.mbt` | E1 | 保角覆蓋率與選擇性風險界限（LLM 置信度保證） |
| 45 | 選擇性風險界限 | **L5** | `risk` | `r_risk3.mbt` | E1 | 保角覆蓋率與選擇性風險界限（LLM 置信度保證） |
| 46 | 精煉型別（Refinement Types） | **L3** | `type` | `r_arch5.mbt` | E2 | 精煉/Π/Σ 型別契約與證明對偶包（約束解碼型別檢查） |
| 47 | 依賴積型別（Π-Type / 長度索引向量） | **L3** | `type` | `r_arch5.mbt` | E2 | 精煉/Π/Σ 型別契約與證明對偶包（約束解碼型別檢查） |
| 48 | 依賴和型別（Σ-Type / 證明對偶包） | **L3** | `type` | `r_arch5.mbt` | E2 | 精煉/Π/Σ 型別契約與證明對偶包（約束解碼型別檢查） |
| 49 | 結構因果模型（SCM） | **L5** | `causality` | `r_causal4.mbt` | E1 | SCM/2SLS/DSEM 因果推論與 w_learn 去偏估計 |
| 50 | 兩階段最小平方法（2SLS） | **L5** | `causality` | `r_causal4.mbt` | E1 | SCM/2SLS/DSEM 因果推論與 w_learn 去偏估計 |
| 51 | 動態結構方程模型（DSEM） | **L5** | `causality` | `r_causal4.mbt` | E1 | SCM/2SLS/DSEM 因果推論與 w_learn 去偏估計 |
| 52 | Heyting 代數與直覺主義命題邏輯 | **L3** | `logic` | `r_alglogic6.mbt` | E1 | Heyting/MV/次協調多值推理（容忍衝突知識庫） |
| 53 | MV-代數與 Łukasiewicz 算術邏輯 | **L3** | `logic` | `r_alglogic6.mbt` | E1 | Heyting/MV/次協調多值推理（容忍衝突知識庫） |
| 54 | Paraconsistent 四值／多值推理 | **L3** | `logic` | `r_alglogic6.mbt` | E1 | Heyting/MV/次協調多值推理（容忍衝突知識庫） |
| 55 | 事件觸發切換 | **L4** | `control` | `r_dyn6.mbt` | E1 | 事件觸發/滑動模態/受控 MDP 轉移核規劃 |
| 56 | 滑動模態轉變 | **L4** | `control` | `r_dyn6.mbt` | E1 | 事件觸發/滑動模態/受控 MDP 轉移核規劃 |
| 57 | 受控 Markov 決策轉變核 | **L4** | `control` | `r_dyn6.mbt` | E1 | 事件觸發/滑動模態/受控 MDP 轉移核規劃 |
| 58 | 有條件交叉熵 | **L5** | `information` | `r_condent6.mbt` | E1 | 交叉熵/最小熵/序列熵率（監控 LLM 解碼熵） |
| 59 | 有條件最小熵 | **L5** | `information` | `r_condent6.mbt` | E1 | 交叉熵/最小熵/序列熵率（監控 LLM 解碼熵） |
| 60 | 序列條件熵率 | **L5** | `information` | `r_condent6.mbt` | E1 | 交叉熵/最小熵/序列熵率（監控 LLM 解碼熵） |
| 61 | Post 對應問題 | **L3** | `computability` | `r_bound6.mbt` | E1 | PCP/LRA-NRA/Lyapunov 不可判定拒答邊界 |
| 62 | 線性實數算術與非線性擴展邊界 | **L3** | `computability` | `r_bound6.mbt` | E1 | PCP/LRA-NRA/Lyapunov 不可判定拒答邊界 |
| 63 | 一般非線性系統 Lyapunov 穩定性判定邊界 | **L3** | `computability` | `r_bound6.mbt` | E1 | PCP/LRA-NRA/Lyapunov 不可判定拒答邊界 |
| 64 | 有效前沿與弱帕累托集 | **L4** | `optimization` | `r_feas6.mbt` | E1 | 弱 Pareto/機會約束/遞迴可行域（多步規劃護欄） |
| 65 | 機會約束可行域 | **L4** | `optimization` | `r_feas6.mbt` | E1 | 弱 Pareto/機會約束/遞迴可行域（多步規劃護欄） |
| 66 | 遞迴可行域 | **L4** | `optimization` | `r_feas6.mbt` | E1 | 弱 Pareto/機會約束/遞迴可行域（多步規劃護欄） |
| 67 | f-互資訊與泛化互資訊 | **L5** | `information` | `r_genmi6.mbt` | E1 | f-MI 與定向互資訊（多輪對話因果資訊流） |
| 68 | 定向互資訊 | **L5** | `information` | `r_genmi6.mbt` | E1 | f-MI 與定向互資訊（多輪對話因果資訊流） |
| 69 | 互資訊神經估計與變分下界 | **L5** | `information` | `r_mi_iss7.mbt` | E1 | 互資訊神經變分下界(MINE)（跨層 L4/L5） |
| 70 | 輸入－狀態穩定李雅普諾夫函數 | **L4** | `control` | `r_mi_iss7.mbt` | E1 | ISS/複合二次 Lyapunov/LaSalle 穩定性驗證 |
| 71 | 複合二次李雅普諾夫函數 | **L4** | `control` | `r_mi_iss7.mbt` | E1 | ISS/複合二次 Lyapunov/LaSalle 穩定性驗證 |
| 72 | LaSalle 不變集原理候選函數 | **L4** | `control` | `r_mi_iss7.mbt` | E1 | ISS/複合二次 Lyapunov/LaSalle 穩定性驗證 |
| 73 | 安全濾波器二次規劃 | **L4** | `safety` | `r_cbf7.mbt` | E1 | CBF-QP 安全濾波器（潛在空間/動作最小侵入投影） |
| 74 | 自適應控制障蔽函數 | **L4** | `safety` | `r_cbf7.mbt` | E1 | CBF-QP 安全濾波器（潛在空間/動作最小侵入投影） |
| 75 | 數據驅動控制障蔽函數 | **L4** | `safety` | `r_cbf7.mbt` | E1 | CBF-QP 安全濾波器（潛在空間/動作最小侵入投影） |
| 76 | 黎卡提不等式與 LMI H∞ 綜合條件 | **L4** | `control` | `r_robust7.mbt` | E1 | Riccati-LMI/μ-綜合/非歐小增益強健控制 |
| 77 | μ 綜合與結構奇異值 | **L4** | `control` | `r_robust7.mbt` | E1 | Riccati-LMI/μ-綜合/非歐小增益強健控制 |
| 78 | 非歐幾里得／ℓ₂ 增益小增益定理 | **L4** | `control` | `r_robust7.mbt` | E1 | Riccati-LMI/μ-綜合/非歐小增益強健控制 |
| 79 | 差分動態邏輯 | **L3** | `logic` | `r_logics7.mbt` | E3* | 微分動態邏輯 dL（與 r_loop14/DL79 雙端接線） |
| 80 | 機率計算樹邏輯 PCTL | **L3** | `logic` | `r_logics7.mbt` | E2* | PCTL 機率時態邏輯（含 r_prob9 與 M13 除債） |
| 81 | 截斷線性時態邏輯 TLTL | **L3** | `logic` | `r_logics7.mbt` | E1 | 截斷線性時態邏輯 TLTL（有限步軌跡獎勵） |
| 82 | 抽象精化與反例導引精化 | **L4** | `reachability` | `r_setreach7.mbt` | E2* | CEGAR/多項式 Zonotope/流管步進（含 r_verify12） |
| 83 | 多項式 zonotope 與稀疏多項式集合 | **L4** | `reachability` | `r_setreach7.mbt` | E2* | CEGAR/多項式 Zonotope/流管步進（含 r_verify12） |
| 84 | 面與流管包裹步進 | **L4** | `reachability` | `r_setreach7.mbt` | E2* | CEGAR/多項式 Zonotope/流管步進（含 r_verify12） |
| 85 | 受擾動最壞情況可達集 | **L4** | `reachability` | `r_reach_inv8.mbt` | E2* | 受擾可達集/k-歸納/半代數不變量（串 r_verify12/r_loop14） |
| 86 | 受擾動必然可達集 | **L4** | `reachability` | `r_reach_inv8.mbt` | E2* | 受擾可達集/k-歸納/半代數不變量（串 r_verify12/r_loop14） |
| 87 | 一步與多步前向映像 | **L4** | `reachability` | `r_reach_inv8.mbt` | E2* | 受擾可達集/k-歸納/半代數不變量（串 r_verify12/r_loop14） |
| 88 | k-歸納不變量 | **L4** | `reachability` | `r_reach_inv8.mbt` | E2* | 受擾可達集/k-歸納/半代數不變量（串 r_verify12/r_loop14） |
| 89 | 代數與半代數不變量 | **L4** | `reachability` | `r_reach_inv8.mbt` | E2* | 受擾可達集/k-歸納/半代數不變量（串 r_verify12/r_loop14） |
| 90 | 型別與資料結構不變量 | **L3** | `type` | `r_reach_inv8.mbt` | E1 | 型別與資料結構不變量檢查 |
| 91 | 全局與局部 Lipschitz 複合界限 | **L4** | `continuity` | `r_lip8.mbt` | E1 | 複合 Lipschitz 與 α-Hölder 連續界（深層擾動界） |
| 92 | α-Hölder 連續性 | **L4** | `continuity` | `r_lip8.mbt` | E1 | 複合 Lipschitz 與 α-Hölder 連續界（深層擾動界） |
| 93 | 選擇性分類與拒答／棄權機制 | **L5** | `risk` | `r_risk8.mbt` | E1 | 線上非可交換保角覆蓋與最佳棄權閾值（LLM 拒答閘門） |
| 94 | 線上與非可交換時間序列保角覆蓋率 | **L5** | `risk` | `r_risk8.mbt` | E1 | 線上非可交換保角覆蓋與最佳棄權閾值（LLM 拒答閘門） |
| 95 | 選擇性分類器最佳閾值 | **L5** | `risk` | `r_risk8.mbt` | E1 | 線上非可交換保角覆蓋與最佳棄權閾值（LLM 拒答閘門） |
| 96 | 結構方程因果路徑與直接／間接效應 | **L5** | `causality` | `r_causal8.mbt` | E1 | 因果中介路徑/測量恆等性/潛在類別歸因 |
| 97 | 測量恆等性階層 | **L5** | `causality` | `r_causal8.mbt` | E1 | 因果中介路徑/測量恆等性/潛在類別歸因 |
| 98 | 混合／潛在類別結構方程 | **L5** | `causality` | `r_causal8.mbt` | E1 | 因果中介路徑/測量恆等性/潛在類別歸因 |
| 99 | 型別擦除與執行期無開銷 | **L3** | `type` | `r_types8.mbt` | E1 | 型別擦除與零開銷執行期契約 |
| 100 | 依賴型別證書與可執行規格提取 | **L3** | `type` | `r_types8.mbt` | E1 | 依賴型別證書與值參數化規格（消費前重驗） |
| 101 | 依賴型別值參數化規格 | **L3** | `type` | `r_types8.mbt` | E1 | 依賴型別證書與值參數化規格（消費前重驗） |
| 102 | Lipschitz 梯度條件 | **L4** | `continuity` | `r_lip8.mbt` | E1 | 梯度 Lipschitz 條件（優化步長與 LoRA 平滑界） |
| 103 | 跨視角張量重建收縮圖重寫 | **L6** | `neural_tensor` | `r_tensor10.mbt` | E1 | 張量收縮重寫/ISTA稀疏對齊/大-N/CP/DP路徑優化 |
| 104 | 張量動力學稀疏編碼對齊 | **L6** | `neural_tensor` | `r_tensor10.mbt` | E1 | 張量收縮重寫/ISTA稀疏對齊/大-N/CP/DP路徑優化 |
| 105 | 大-N 張量場論極限與 CP 張量培克 | **L6** | `neural_tensor` | `r_tensor10.mbt` | E1 | 張量收縮重寫/ISTA稀疏對齊/大-N/CP/DP路徑優化 |
| 106 | 張量網路收縮路徑最佳化 | **L6** | `neural_tensor` | `r_tensor10.mbt` | E1 | 張量收縮重寫/ISTA稀疏對齊/大-N/CP/DP路徑優化 |
| 107 | 權重合併與模型融合 | **L6** | `weight_merge` | `r_merge10.mbt` | E1 | LERP/Loss Barrier/Fisher/Task Vector 權重合併憑證 |
| 108 | 神經隨機微分方程 | **L6** | `neural_flow` | `r_flow10.mbt` | E1 | Neural SDE 生成元與 OU 動差驗證 |
| 109 | 神經可塑性 | **L6** | `neural_calib` | `r_neuro10.mbt` | E1 | Hebbian/Oja/STDP 線上權重可塑性與正規化 |
| 110 | 神經注意力熵 | **L6** | `neural_calib` | `r_neuro10.mbt` | E1 | Softmax 注意力熵界（監控工具數過多導致注意力塌縮） |
| 111 | 神經校準與置信度 | **L6** | `neural_calib` | `r_neuro10.mbt` | E1 | ECE/Brier/等張回歸/溫度縮放（LLM 信心校準核心） |
| 112 | 子空間權重合併 | **L6** | `weight_merge` | `r_merge10.mbt` | E1 | 低秩子空間權重合併（LoRA 正交分解 SubspaceMerge112） |
| 113 | 權重空間元參數化 | **L6** | `weight_merge` | `r_merge10.mbt` | E1 | 權重空間元參數化（Hypernetwork / 動態 Router 門控） |
| 114 | 傅立葉神經算子 | **L6** | `neural_tensor` | `r_operator10.mbt` | E1 | FNO 傅立葉神經算子（頻譜截斷與 Parseval 守恆） |
| 115 | 權重共享與跨層參數複用 | **L6** | `neural_calib` | `r_neuro10.mbt` | E1 | 跨層權重共享 / tie_project10 冪等投影 |
| 116 | 神經連續時間流匹配 | **L6** | `neural_flow` | `r_flow10.mbt` | E1 | 條件流匹配 CFM 損失與連續時間傳輸 |
| 117 | 權重空間跨模型融合 | **L6** | `weight_merge` | `r_merge10.mbt` | E1 | Model Soup 幾何與跨模型多步權重融合 |
| 118 | 神經連續時間流軌跡 | **L6** | `neural_flow` | `r_flow10.mbt` | E1 | 連續時間流軌跡與體積收縮驗算 |
| 119 | 絕對權重熵相變 | **L6** | `weight_merge` | `r_flow10.mbt` | E1 | 譜熵與絕對權重熵相變（監控微調/合併秩塌縮預警） |
| 120 | 微梯度累積閾值相變 | **L7** | `emergence` | `r_dynamics11.mbt` | E1 | 微梯度累積 SNR 臨界閾值（GRPO/LoRA 批次調參） |
| 121 | 對稱性幾何表徵湧現 | **L7** | `emergence` | `r_emerge11.mbt` | E1 | 對稱性/D4 等變表徵湧現診斷 |
| 122 | 隱式狀態機追蹤湧現 | **L7** | `emergence` | `r_emerge11.mbt` | E1 | HMM 隱式狀態機追蹤（多輪推理狀態一致性） |
| 123 | 少數樣本規則歸納湧現 | **L7** | `learning` | `r_fewshot11.mbt` | E1 | 版本空間少樣本規則歸納（In-Context 規則抽取） |
| 124 | 會話狀態恢復協議 | **L7** | `agent_gov` | `r_agent11.mbt` | E1 | 會話狀態恢復協議（SessionState11 / exactly-once） |
| 125 | 生產級智能體可信治理 | **L7** | `agent_gov` | `r_agent11.mbt` | E1 | 生產級智能體可信治理與單調策略稽核 |
| 126 | 回溯軌道重入湧現 | **L7** | `emergence` | `r_orbit11.mbt` | E1 | 回溯軌道重入湧現（偵測 LLM 推理死循環/回返） |
| 127 | 零樣本圖演算法湧現 | **L7** | `emergence` | `r_emerge11.mbt` | E1 | 零樣本圖演算法引擎（對照驗證 LLM 圖推理） |
| 128 | 依賴圖環路死鎖相變 | **L7** | `emergence` | `r_dynamics11.mbt` | E1 | 依賴圖環路死鎖相變（多步 Tool DAG 死鎖檢測） |
| 129 | 對抗軌道偏轉相變 | **L7** | `emergence` | `r_dynamics11.mbt` | E1 | 對抗軌道偏轉與逃逸時間界（越獄擾動防護） |
| 130 | 多臨界點相變 | **L7** | `emergence` | `r_dynamics11.mbt` | E1 | Landau 多臨界點相變與對稱破缺 |
| 131 | 安全邊界自覺湧現 | **L7** | `safety` | `r_safety11.mbt` | E1 | 自我分歧與誠實誤差界（雙模型/雙路徑不確定性） |
| 132 | 受護欄約束智能體 | **L7** | `agent_gov` | `r_agent11.mbt` | E1 | 受護欄約束智能體規劃器（guarded_plan11） |
| 133 | 符號—神經雙向翻譯湧現 | **L7** | `emergence` | `r_emerge11.mbt` | E1 | 符號↔神經雙向翻譯可逆性（compile11/extract11） |
| 134 | 形式化證明搜尋頓悟 | **L7** | `learning` | `r_fewshot11.mbt` | E1 | 形式化證明搜尋引理頓悟（DAG 工作量定律剪枝） |
| 135 | 少樣本元訓練頓悟 | **L7** | `learning` | `r_fewshot11.mbt` | E1 | Reptile 少樣本元訓練與負遷移檢測憑證 |
| 136 | 形式化護欄與契約驗證器 | **L7** | `agent_gov` | `r_agent11.mbt` | E1 | 形式化護欄、契約組合與最弱前置條件驗證器 |
| 137 | 對抗性頓悟與魯棒性躍遷 | **L7** | `safety` | `r_safety11.mbt` | E1 | FGSM 臨界擾動與對抗魯棒性頓悟躍遷 |

---

## 附錄 B：主專案其餘 67 個非核心源碼檔案分層總表

> 連同 §2.3 所列 **80 支**非測試 `mbt/*.mbt` 檔案，`80 + 67 = 147` 檔，覆蓋主專案全部 61,018 行（不含 `.git` 與 `RoB` 子模組）。

| 層級 | 檔案路徑 | 行數 | 角色說明 |
|:---:|---|---:|---|
| **L0** | `.gitattributes` | 5 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `.gitignore` | 3 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `.gitmodules` | 3 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `LICENSE` | 202 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `mbt/moon.pkg` | 5 | mbt 套件宣告/ABI 介面 |
| **L0** | `mbt/pkg.generated.mbti` | 3200 | mbt 套件宣告/ABI 介面 |
| **L0** | `moon.mod` | 37 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `moon.pkg` | 1 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `moon.work` | 4 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L0** | `pkg.generated.mbti` | 12 | 根工作區配置 / 授權 / Submodule 釘選 |
| **L1** | `proof/arith.mbt` | 180 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L1** | `proof/moon.pkg` | 1 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L1** | `proof/numeric.mbt` | 119 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L1** | `proof/pkg.generated.mbti` | 85 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L1** | `proof/proof_wbtest.mbt` | 97 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L1** | `proof/search.mbt` | 70 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L1** | `proof/spec.mbtp` | 164 | moon prove 形式證明套件（Why3+Z3/CVC5） |
| **L8c** | `mbt/r_arch5_wbtest.mbt` | 70 | 白箱測試（2 test blocks） |
| **L8c** | `mbt/r_causal4_wbtest.mbt` | 169 | 白箱測試（6 test blocks） |
| **L8c** | `mbt/r_core_wbtest.mbt` | 79 | 白箱測試（7 test blocks） |
| **L8c** | `mbt/r_found12_wbtest.mbt` | 138 | 白箱測試（7 test blocks） |
| **L8c** | `mbt/r_limits4_wbtest.mbt` | 79 | 白箱測試（4 test blocks） |
| **L8c** | `mbt/r_round10_wbtest.mbt` | 533 | 白箱測試（18 test blocks） |
| **L8c** | `mbt/r_round11_wbtest.mbt` | 235 | 白箱測試（18 test blocks） |
| **L8c** | `mbt/r_round12_wbtest.mbt` | 47 | 白箱測試（3 test blocks） |
| **L8c** | `mbt/r_round13_wbtest.mbt` | 34 | 白箱測試（2 test blocks） |
| **L8c** | `mbt/r_round14_wbtest.mbt` | 256 | 白箱測試（12 test blocks） |
| **L8c** | `mbt/r_round6_wbtest.mbt` | 155 | 白箱測試（6 test blocks） |
| **L8c** | `mbt/r_round7_wbtest.mbt` | 168 | 白箱測試（18 test blocks） |
| **L8c** | `mbt/r_round8_wbtest.mbt` | 129 | 白箱測試（8 test blocks） |
| **L8c** | `mbt/r_round9_wbtest.mbt` | 299 | 白箱測試（11 test blocks） |
| **L8c** | `mbt/r_symbolic12_wbtest.mbt` | 352 | 白箱測試（14 test blocks） |
| **L8c** | `mbt/r_verify12_wbtest.mbt` | 130 | 白箱測試（6 test blocks） |
| **L8c** | `mbt/suite_wbtest.mbt` | 1069 | 白箱測試（32 test blocks） |
| **L8d** | `cli/main.mbt` | 192 | CLI 命令列介面（44 子命令） |
| **L8d** | `cli/moon.pkg` | 7 | CLI 命令列介面（44 子命令） |
| **L8d** | `cli/pkg.generated.mbti` | 12 | CLI 命令列介面（44 子命令） |
| **L8e** | `tools/gen_docs.mbt` | 706 | 純 MoonBit 文件與證明閘門工具 |
| **L8e** | `tools/gen_requirements.py` | 278 | 遺留 Python 腳本（建議封存/移除） |
| **L8e** | `tools/gen_table.py` | 78 | 遺留 Python 腳本（建議封存/移除） |
| **L8e** | `tools/moon.pkg` | 6 | 純 MoonBit 文件與證明閘門工具 |
| **L8e** | `tools/pkg.generated.mbti` | 16 | 純 MoonBit 文件與證明閘門工具 |
| **L8e** | `tools/requirements_data.mbt` | 767 | 純 MoonBit 文件與證明閘門工具 |
| **L8f** | `AGENTS.md` | 53 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `README.mbt.md` | 295 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `docs/auto_report.md` | 640 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `docs/functions.md` | 1282 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `docs/requirements.md` | 144 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `docs/status.md` | 92 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `plan_weighted_agent.md` | 504 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report.md` | 640 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report10.md` | 178 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report11.md` | 112 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report12.md` | 130 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report13.md` | 80 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report14.md` | 80 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report2.md` | 453 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report3.md` | 202 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report4.md` | 166 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report5.md` | 161 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report6.md` | 143 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report7.md` | 61 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report8.md` | 83 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8f** | `report9.md` | 126 | 敘事記憶 / 自動索引 / 規劃文檔（RAG 語料） |
| **L8g** | `.githooks/README.md` | 21 | CI 驗證工作流 / Git Hook 閘門 |
| **L8g** | `.githooks/pre-commit` | 3 | CI 驗證工作流 / Git Hook 閘門 |
| **L8g** | `.github/workflows/stable_check.yml` | 136 | CI 驗證工作流 / Git Hook 閘門 |

---

## 附錄 C：`RoB` 子模組 29 支 `.mbt` 檔案清單

> 釘選 commit：`b07dcb85ba69ce264b5fe9765cde5f524e516997`（`src/rt/` 14 支執行期模組已與 `HEAD cba8235` 驗證逐位元一致，合計 3,178 行、120 `pub fn`；另含 1 支測試檔 565 行與 14 支未接線 DSL 編譯器鏈檔案 4,872 行，共 29 檔 8,615 行）。

| 子層 | 檔案路徑 | 行數 | `pub fn` | 接線狀態 |
|:---:|---|---:|---:|---|
| `L0-dsl-unused` | `RoB/cmd/main/main.mbt` | 51 | 0 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/examples/real_engine/real_engine.mbt` | 115 | 7 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/examples/real_engine/real_engine_test.mbt` | 40 | 0 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/lib/rob_engine/rob_engine.mbt` | 115 | 7 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/lib/rob_engine/rob_engine_test.mbt` | 65 | 0 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/rob.mbt` | 156 | 5 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/rob_test.mbt` | 137 | 0 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/rob_wbtest.mbt` | 3 | 0 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/src/ast/ast.mbt` | 242 | 1 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/src/frontend/analyzer.mbt` | 500 | 2 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/src/frontend/parser.mbt` | 584 | 1 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/src/lexer/lexer.mbt` | 479 | 1 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/src/midend/transpiler.mbt` | 884 | 1 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-dsl-unused` | `RoB/src/reg/reg.mbt` | 1501 | 9 | 未接線（原 Phase 5 計劃啟用，已永久取消） |
| `L0-rt` | `RoB/src/rt/d01_trit.mbt` | 156 | 10 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d02_state.mbt` | 131 | 5 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d03_d06_info.mbt` | 363 | 15 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d04_undecidable.mbt` | 133 | 6 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d05_feasible.mbt` | 229 | 6 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d07_d08_control.mbt` | 273 | 10 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d09_hinf.mbt` | 317 | 6 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d10_temporal.mbt` | 221 | 5 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d11_d12_reach.mbt` | 326 | 16 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d13_d14_inv_lip.mbt` | 264 | 9 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d15_risk.mbt` | 159 | 5 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d16_types.mbt` | 101 | 4 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/d17_scm.mbt` | 207 | 6 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt` | `RoB/src/rt/regfile.mbt` | 298 | 17 | 已由 `mbt/cli` 匯入（`@rt`） |
| `L0-rt-test` | `RoB/src/rt/rt_test.mbt` | 565 | 0 | 執行期單元測試 |
