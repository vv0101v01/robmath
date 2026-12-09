# RoB-Math：以 RoB 執行期為核心的可驗證數學

> **第九輪審計更正：** 本文件保留當時結果；下文「全部解除」「精確／健全證書」等字樣不能解讀為一般性或浮點舍入認證。各項仍有的前提、限制和修正請以 [report9.md](report9.md) 為準。
>
> **目前數字一律以 [`docs/status.md`](docs/status.md) 為準**（各輪報告內文數字為該輪歷史快照）。
>
> **第十二輪更新（2026-12-06）：** 新增 [report12.md](report12.md)：以 13 種方法（抽象解譯／CEGIS、k‑歸納／BMC、**對外舍入區間算術**、Sturm／o‑極小性、SOS 與正性定理、符號執行／concolic、契約與變量、精化／餘歸納、耦合／Lovász 局部引理、屬性測試與模型測試、比較原理、非標準分析轉移原理片段、第二動差法）逐條處理第 2–11 回合的已知限制，並明確列出 **6 項仍未打通**（U1–U6）。定理套件由 226 增至 **239/239**，白箱測試四後端 **177/177**。

> **第十三輪更新（2026-12-06）：** 新增 [report13.md](report13.md)：把 MoonBit 的 `moon prove`（Why3 + Z3/CVC5）**接成 CI 閘門**。新套件 `proof/`（`proof_enabled = true`）以 `.mbtp` 邏輯語彙 + `.mbt` 契約，機械證明 **16 條契約命題**（等差／三次封閉式、幾何級數非負、伯努利不等式、AM–GM、柯西–施瓦茨、三角不等式、歐幾里得除法重組、二分查找、線性查找、陣列最大值、區間中點與誤差界、二分收縮）。定理套件 239 → **255/255**，白箱測試 177 → **186/186**（四後端）。仍未打通者為 U1、U2、U3（部分）、U4、U5、U6，見 report13 §5。

> **第十七輪（續）攻法 A：變質量／自適應場（2026-12-07）：** 名詞 **155**（`mbt/r_adapt17.mbt`）把 153 的「佔用」與 154 的「殘差」接起來——當 `e=‖F(x)−x*‖` 變細時，把質量由探索型時間帶（Z3）搬去驗證型（E4）：`m_i ∝ exp(β·(−ln ρ_i(e))/cost_i)`。**兩個要求都用數值見證回答**：① 三種分配（靜態／自適應／反置）的全程 `q_max` 0.7725／0.6857／0.8425 全 < 1 ⇒ 不變球存在、**吸引域同為 (0,∞)**，200 個起點（1e−6…1e3）全收斂；② **收斂更快**：`e0=2` 時 68 步／算力 58.14 → **12 步／9.41**（3.9×／4.5×），尾段 1e−3→1e−9 由 **54 步降到 8 步**，`prove` 份額 0.067→0.900；③ 負向對照（反置分配）慢 **5.79×** ⇒ 加速來自調度方向。在 27 帶佔用場上「租借」：`ρ(J)` 0.9503→**0.0825**、`λmax` 2.1645→**1.1481**（CFL 上限 0.884→1.602）、每十倍誤差 45.2→**0.9 步**。定理套件 282→**289/289**、名詞 154→**155**、wasm 測試 315→**320/320**。
>
> **第十七輪（續 2）硬契約與求解器覆核（2026-12-07）：** `massflow/` 把 cvc5 1.4.2、Clarabel 0.11.1、HiGHS 1.16.1、Kissat 4.0.4、SymEngine 0.15.0、Boost.Multiprecision 1.89.0（Z3 5.5.0）以**極簡 C FFI**（`dlopen` + 15 個 C ABI 符號，缺席即誠實回報 `UNAVAILABLE`）接進 MoonBit。在此之上完成三條硬契約並全部數值見證（`moon run cli -- sched17`，**6/6 PASS**）：
> ① **質量守恆** `P(m)_i = m_min + (1−n·m_min)·softmax_i(β·m_i)`，`m_min=0.02`；61 個殘差尺度量得 `|Σm−1|` 最大 **0**、`min m` 最小 **0.183663**，整數量化 `Σw=1000` 誤差 **0**，Z3 覆核 `max=250` 模型、Kissat 覆核 40 單位質量 → SAT。
> ② **全局 CFL 包絡** `λmax = 1+4·max m`：`θ=0→1` 時 **2.0000→5.0000** 嚴格上升、`h_cfl = 2/(λmax+g)` **0.9524→0.3922** 單調收窄；`h_cfl` 走 200 步範數比 **0.000115**、`2·h_cfl` → **4.44e+92**。
> ③ **變質量調度＋單步殘差觀測＋CFL 自適應步長**：同一個 `h=0.9048` 在均攤下收斂、在質量集中後**溢位**；切到自適應後 **35 步**收斂到 `8.7e−10`，質量漂移 **2.2e−16**，夾鉗後越界 **0** 次。
> 跨求解器覆核：HiGHS 與 Clarabel 的 `m_0` 皆 **0.9**（`|差| ≤ 1e−6`），cvc5 在 `0.939999/0.941000` 判 SAT/UNSAT，解析上限 `1−(n−1)m_min = 0.94` 卡在中間。定理套件 289 → **295/295**、wasm/native 白箱 **335/335**、名詞 **155**。

> **第十七輪更新（2026-12-07）：** 新增 [report17.md](report17.md)：名詞 **152–154**（編號續 151，不覆蓋既有名詞），主題是「把 Transformer 的層拆成連續時間，並把整個專案放進 0.8B 的權重空間」——**152 連續深度**（`r_cont17`：殘差堆疊 `x_{l+1}=x_l+f(x_l,l)` 就是 `ẋ=f(x,s)` 的 Euler 取樣（h=1），κ=0 時整數點與該層**逐位相等**；階梯場只剩 1 階、平滑場 `w_k(s)=softmax(−((s−k)/τ)²)` 用 RK4 取回 4 階）；**153 權重空間佔用**（Qwen3.5-0.8B 的 **873,438,784** 參數分解為 27 個佔用分量：嵌入 254,279,680 ＋ 18×GDN 21,555,360 ＋ 6×全注意力 18,352,640 ＋ MTP 20,452,864 ＋ 視覺塔 100,592,896，**逐位等於官方 safetensors**；專案全體以 `u'=L(u)` 共用同一條軌跡，CFL 門檻 `h·λmax ≤ 2` 可判定）；**154 不動點**（壓縮比 0.941049 < 1 ⇒ E4 半徑球不變，綁定三態與宣稱一致）。定理套件 274 → **282/282**，名詞 151 → **154/154**，wasm 白箱測試 304 → **315/315**，公開函式 1610 → **1648**。

> **第十六輪更新（2026-12-07）：** 新增 [report16.md](report16.md)：名詞 **138–151**，主題是「權重空間的偏微分、幾何與隨機分析」——權重測度下的擴散—平流—反應方程（`r_wadr16`，正性／守恆／循環對角化／分裂階數）、熵正則最優傳輸與 Sinkhorn（`r_wadr16`，分位數 w₂ 與 ε-偏差 `≤ ε·ln n`）、因果核與記憶濾波（`r_wmem16`，ℓ¹ 收縮與 IIR≡FIR）、動態層黏合（`r_wmem16`，`δ²=0 ⇒ H¹=0` 重建）、鞅與因果 OT 計劃（`r_wcausal16`，公平計劃唯一性）、動態圖拉普拉斯（`r_wcausal16`，`xᵀLx=Σw(Δx)²` 與 Hellmann–Feynman）、解析度不變算子（`r_wres16`，`(A/n)ⁿ` 不變性）、連續時間圖與權重流（`r_wres16`，`e^{−Lt}W₀e^{−Lt}` 與均勻化）、時空分離算子（`r_wspacetime16`，交換性與不確定關係）、尖峰驅動計算（`r_wspacetime16`，重正化避免 `0·∞`）、流匹配與整流流（`r_wflowmatch16`，弦 ≤ 弧與閉式成本比）、多尺度均質化（`r_wflowmatch16`，調和平均與 `h_f < 2/γ`）、得分式擴散與機率流（`r_wsde16`，Tweedie 與 FPE 邊際一致）、隨機熱力學漲落定理（`r_wsde16`，Jarzynski／Crooks／耗散倒數律）。定理套件 260 → **274/274**，名詞 137 → **151/151**，動作空間 117 → **131（Tier-1 110）**。
>
> **第十四輪更新（2026-12-06）：** 新增 [report14.md](report14.md)：以五條路線處理 U1–U6——**靜態分析器**（`r_static14`：精確有理區間抽象解譯、效應→依賴自動推導、三色 DFS 找環、狀態空間上界，**打通 U4**）、**原對偶內點法／SOS 搜尋端**（`r_ipm14`，**打通 U6 小規模**）、**Sylvester 結式與判別式**（`r_resultant14`，Bareiss 精確行列式 + Bézout 交叉核對，**局部打通 U1**）、**自動化不變量推導迴圈**（`r_loop14`，串起 DL79 + RQ 精確算術 + M5 `sos_verify`，**局部打通 U2**）、**截斷多項式代數 `ℚ[ε]/(εᵏ)`**（`r_rho14`，**取代 U5**）。定理套件 255 → **260/260**，白箱測試 186 → **198/198**。

> **Phase 3–4 落地（2026-12-07）：** 依規劃書 §7 完成「動作空間」與「無 LLM 的符號 System-2 智能體」：
> ③ **Phase 3**：[`agent/actions.json`](agent/actions.json) 動作空間——**96 Tier-1（10 域）＋ 15 巨集管線 ＋ 6 元動作 = 117 個動作**，
> 覆蓋 **151/151 個數學名詞（100%）**；`mbt/r_action_run.mbt` 把每個動作 dispatch 到既有定理憑證並包成 `WeightedCert`
> （未知動作 ⇒ `B₄::N`；巨集取子動作最弱環節；E4 一律經 `proof.proof.json` 雜湊綁定，未綁定自動降 E1）。
> CLI 新增 `agent-actions [--check|--list|--run <id>]` 與單點 **NDJSON stdio** 協定 `agent-rpc`。
> ④ **Phase 4**：`mbt/r_agent_s2.mbt` 雙路徑交叉驗證（一方成立一方失敗 **必報 `B₄::B`**、E0 不構成證據）＋ B₄ 信念機
> （衝突不得洗白）＋ `op_key11` 冪等會話與 SHA-256 審計鏈 ＋ `find_cycle11` 迴圈偵測；`mbt/r_agent_retrieval.mbt`
> 純 MoonBit **BM25**（k₁=1.2、b=0.75）+ 簽名匹配（零外部依賴）。
> 驗收：`moon run cli -- agent-actions --check` → `reach=100% concepts=151/151 executed=110/110 nondeterministic=0`；
> `moon run cli -- agent-selftest` → **19/19 PASS**（含 8 條必攔負向：E0 冒充 E3、未綁定 E4、雙路徑衝突隱瞞、
> 死鎖未偵測、斷點重放副作用、超時硬猜、未知意圖硬答）；白箱測試 **251/251**（新增 34 條，含 ≥8 條負向），
> `agent-kb`/`check-layers`/`agent-weights`/`suite 295/295` 全數不回歸。詳見 [`docs/status.md`](docs/status.md)、[`agent/README.md`](agent/README.md)。

> **Phase 0–2 落地（2026-12-07）：** 依《Rob-Math 加權智能體規劃書 v2.0》完成三個地基階段：
> ① **Phase 0**：詞法掃描器重寫（剝離註解/字串、區分 `.`/`::`）、`r_report.mbt` 拆為
> `r_mdtable`/`r_suite`/`r_report`、新增 `WeightedCert`/`EvidenceTier`/`BeliefState`、
> `r_proof13` 改綁 `proof.proof.json` 的 SHA-256（未綁定即誠實降級為
> `UnverifiedCache`），並新增 `check-layers` 閘門——**模組級 SCC = 0**、
> `r_iv12::next_double` 外部入度 = **2**。
> ② **Phase 1**：[`agent/kb.json`](agent/kb.json) 覆蓋 162 個檔案節點、1,315 個函式、
> 151 個名詞與 **12 類有向邊**（calls/uses_rt/implements/proves/tested_by/contracts/
> specifies/refines/dual_checks/constrains/prereq/cites），嚴格呼叫邊 2,127 條。
> ③ **Phase 2**：[`agent/weights.toml`](agent/weights.toml) 雙軌六維權重
> （Σλ=1.00、λ_e=0.32≥0.30、λ_l=0.10≤0.15、E0<…<E4）＋ Pareto 詞典序路由
> （`r_weights::route_lexicographic`，接線 `r_opt::pareto_front`）。
> 驗收：`moon check --deny-warn` 零警告、`moon test --target wasm` **217/217**（Phase 3–4 後為 251/251）、
> `agent-kb`/`check-layers`/`agent-weights` 三閘門全 PASS。詳見
> [`agent/README.md`](agent/README.md)。

> **一句話**：本專案目前整理 **155 個**「關於計算」的數學名詞（152–154 見 [report17.md](report17.md)；01–68 的基礎專題見 [`report2.md`](report2.md)–[`report6.md`](report6.md)，69–102 見 [`report7.md`](report7.md)/[`report8.md`](report8.md)，103–119 見 [`report10.md`](report10.md)，120–137 見 [`report11.md`](report11.md)，138–151 見 [`report16.md`](report16.md)），逐項給出**計算機表示 → 數學定義 → 演算法 → 可執行案例**，
> 以 MoonBit 實作並使用 RoB 執行期 `vv0101v01/rob/src/rt`；數值證書有明確前提，測試通過不等於一般形式化證明。
> 定理案例套件 **295/295**（其中 **16 條**由 `moon prove` 機械證明、**5 條**為第十四輪方法憑證）；`moon check --deny-warn` 零警告零錯誤；wasm 後端測試 **335/335**；文件抽取 **1662 個公開函式**（[`docs/functions.md`](docs/functions.md)）；智能體動作空間 **135 動作 / 155 名詞 100% 可達**（[`agent/actions.json`](agent/actions.json)）。
>
> 環境：`moon 0.1.20261126` / `moonc v1.0.0-rc1+3c0520448`（MoonBit 1.0-RC）。`cli bb5` 仍可重跑 S(5)=47,176,870 步；完整總報告由 `moon run cli -- report` 產生。

---

## 1. 三句話總結

| 問題 | 答案 |
|---|---|
| 怎麼保證「數學」不是空話？ | 每個名詞都有**可執行定理**：`Cert{holds, slack, note, witness}`，套件 **295/295** 案例通過；精確算術層（`RQ`/BigInt）與對外舍入區間層（`DIv12`）見 [report12.md](report12.md)。 |
| 怎麼保證「有真的用到 RoB」？ | 三值／四值／Łukasiewicz 的閘、狀態轉變／零越守衛、熵與條件熵／互資訊、Lyapunov／CBF、圖可達、polytope（PGD/KKT/Farkas）、`fuel_*`／`semi_decide`、SCM、精煉／Π／Σ 型別全部走 `@rt`；並用**雙實作差異測試**（robmath vs `@rt`）逐值比對。 |
| 怎麼保證「用了最新語法」？ | 目標 MoonBit 1.0-RC（2026-11-26）：`Int32`/`UInt`、`#derive`、`pub(all)`、labelled block、list comprehension、`guard`、`extenum` 等皆依最新穩定規範實作。 |

---

## 2. 交付物與如何重現

> **本 repo 的模組根目錄就是 `robmath`**（`moon.mod` 在根），依賴 `vv0101v01/rob@0.1.0`。
> 開發時用的 workspace 版（把 RoB checkout 在旁邊、用 `moon.work` 連起來）可照下面兩行重建：

```bash
git clone https://github.com/vv0101v01/RoB && printf 'members = [\n  ".",\n  "./RoB",\n]\n' > moon.work
moon run tools && moon check --deny-warn && moon test --target all && moon run cli -- suite
```


| 檔案／目錄 | 內容 |
|---|---|
| `robmath/mbt/r_core.mbt` | 共用核心：`Cert`、`SumEv`（子集熵向量）、`K3`/`B4` 基礎、數值工具 |
| `robmath/mbt/r_timer.mbt` | **多功效計時器**（`Timer16`）：真實時鐘＋虛擬時鐘、單調夾鉗、碼錶／巢狀段落／圈時、nearest-rank 統計、自適應重複量測、預算檢查、Markdown／JSON 匯出（取代舊 `now_ms()`） |
| `mbt/r_kleene.mbt` | Kleene 三值邏輯 K₃（K3.1–K3.10） |
| `mbt/r_lukasiewicz.mbt` | Łukasiewicz 三值／n 值邏輯 Ł₃（L1–L7＋`@rt` 交叉驗證） |
| `mbt/r_belnap.mbt` | Belnap 四值雙格 B₄（B4.1–B4.7） |
| `mbt/r_hybrid.mbt` | 仿射流、離散映射、切換律、`WaterTank`（H1–H10） |
| `mbt/r_entropy.mbt` | Shannon／差分熵、Ingleton、Zhang–Yeung、DFZ4 反例（E1–E14） |
| `mbt/r_halting.mbt` | 圖靈機（**可成長紙帶**）、週期偵測、BB(1..5)（D1–D6） |
| `mbt/r_reach.mbt` | Kleene lfp、伴隨對、Minsky 兩計數器機、CEGAR（R1–R7） |
| `mbt/r_opt.mbt` | POCS／Farkas／KKT、Pareto、控制不變核（I1–I4、P1–P5、C1–C5） |
| `mbt/r_requirements.mbt` | **151 名詞**的四要素靜態總表（由 `moon run tools` 自 `tools/requirements_data.mbt` 自動生成） |
| `mbt/r_info2.mbt` | 名詞 16–18：KL／條件互資訊／多變量交互資訊 |
| `mbt/r_lyap2.mbt` | 名詞 19–21：CLF／VLF／MLF |
| `mbt/r_cbf2.mbt` | 名詞 22–24：ZOCBF／ECBF／HOCBF |
| `mbt/r_hinf2.mbt` | 名詞 25–27：H∞／迴圈變換／L₂ 小增益 |
| `mbt/r_temporal2.mbt` | 名詞 28–30：LTL／CTL／STL |
| `mbt/r_reach3.mbt` | 名詞 31–36：Zonotope／HJ／支援函數／前後向可達／可控性 |
| `mbt/r_inv3.mbt` | 名詞 37–39：歸納不變量／Nagumo 前向不變／控制不變核 |
| `mbt/r_lip3.mbt` | 名詞 40–42：全域／局部／單側 Lipschitz 與矩陣測度 |
| `mbt/r_risk3.mbt` | 名詞 43–45：邊際／條件覆蓋率與選擇性風險控制 |
| `mbt/r_proof4.mbt` | 第 4 輪形式證明工具箱：區間算術與 CEGAR、多變數多項式與 SOS/Psatz、有限樣本集中界、Metzler 比較原理、布林格不動點 |
| `mbt/r_limits4.mbt` | 第 1–3 輪 18 項已知限制打通（`R1-01..04`、`R2-01..05`、`R3-01..09`） |
| `mbt/r_causal4.mbt` | 名詞 49–51：結構因果模型（SCM）／兩階段最小平方（2SLS）／動態結構方程模型（DSEM） |
| `mbt/r_arch5.mbt` | 名詞 46–48（精煉／Π／Σ 型別）與第 5 輪五大跨回合結構支柱（`ARCH1`–`ARCH5`） |
| `mbt/r_alglogic6.mbt` | 名詞 52–54：Heyting 代數與直覺主義邏輯／MV-代數與 Łukasiewicz 算術／Paraconsistent 四值推理 |
| `mbt/r_dyn6.mbt` | 名詞 55–57：事件觸發切換／滑動模態轉變／受控 Markov 決策轉變核 |
| `mbt/r_condent6.mbt` | 名詞 58–60：有條件交叉熵／有條件最小熵／序列條件熵率 |
| `mbt/r_bound6.mbt` | 名詞 61–63：Post 對應問題／LRA 與非線性擴展邊界／非線性 Lyapunov 判定邊界 |
| `mbt/r_feas6.mbt` | 名詞 64–66：有效前沿與弱帕累托集／機會約束可行域／遞迴可行域 |
| `mbt/r_genmi6.mbt` | 名詞 67–68：f-互資訊與泛化互資訊／定向互資訊 |
| `mbt/r_dynamics11.mbt` | 名詞 120、128–130：微梯度相變、死鎖、軌道偏轉、多臨界點 |
| `mbt/r_emerge11.mbt` | 名詞 121、122、127、133：對稱表徵、隱式 HMM、零樣本圖算法、符號—神經翻譯 |
| `mbt/r_agent11.mbt` | 名詞 124、125、132、136：會話恢復、治理、受護欄智能體與契約 |
| `mbt/r_fewshot11.mbt` | 名詞 123、134–135：少樣本規則歸納、證明搜尋、元訓練 |
| `mbt/r_orbit11.mbt` | 名詞 126：有限狀態仿射映射的軌道重入與回溯 |
| `mbt/r_safety11.mbt` | 名詞 131、137：誤差界自覺、FGSM 與魯棒性躍遷 |
| `mbt/r_actions.mbt` | **Phase 3**：動作空間登錄（110 Tier-1 + 15 巨集 + 6 元動作，151/151 名詞覆蓋） |
| `mbt/r_action_run.mbt` | **Phase 3**：動作 dispatch 引擎（包 `WeightedCert`、巨集 `meet`、未知動作 ⇒ `B₄::N`） |
| `mbt/r_agent_s2.mbt` | **Phase 4**：B₄ 信念機、雙路徑仲裁、冪等會話、SHA-256 審計鏈、迴圈偵測 |
| `mbt/r_agent_retrieval.mbt` | **Phase 4**：純 MoonBit BM25 + 簽名匹配檢索（零外部依賴） |
| `mbt/r_agent_selftest.mbt` / `r_agent_rpc.mbt` | **Phase 3–4**：22 條端到端自檢電池、NDJSON stdio 協定 |
| `mbt/r_agent_phase34_wbtest.mbt` | **Phase 3–4**：34 條白箱測試（含 8 條必攔負向） |
| `agent/actions.json` | **Phase 3** 產物：117 個動作的完整規格（id/域/層/等級/簽名/實作函式/名詞/子動作） |
| `mbt/r_examples11.mbt` / `r_report11.mbt` | 第十一輪 18 個案例與 Markdown 報告 |
| `mbt/r_round11_wbtest.mbt` | 第十一輪 18 項白箱測試 |
| `mbt/r_report.mbt` / `r_report4.mbt` / `r_report5.mbt` / `r_report6.mbt` | Markdown 表格產生器與各輪報告渲染器 |
| `mbt/suite_wbtest.mbt` / `r_arch5_wbtest.mbt` / `r_round6_wbtest.mbt` | 原第六輪 74 個白箱測試；第七輪 18 項、第八輪 8 項測試 |
| `tools/gen_docs.mbt` / `tools/requirements_data.mbt` | **純 MoonBit** 文件與需求碼生成器（`moon run tools`） |
| `cli/main.mbt` | 50 個子命令（含 round10–14、對應報告，以及 Phase 3–4 的 `agent-actions`/`agent-selftest`/`agent-ask`/`agent-rpc`） |
| `docs/status.md` | **目前指標出處**（名詞／套件／測試／函式數與證據等級） |
| `docs/plan/robmath_weighted_agent_llm_plan.md` | **規劃書本體**（Phase 0–7 路線圖、八階段驗收、治理機制），Phase 0–4 已完成 |
| `report12.md` | 第十二輪：13 種方法打通第 2–11 回合限制，含未打通清單 U1–U6 |
| `proof/` | 第十三輪：`proof_enabled = true` 的形式證明套件（`spec.mbtp` 語彙 + `arith`/`search`/`numeric` 契約），`moon prove` → Why3 → Z3/CVC5 |
| `report13.md` | 第十三輪：`moon prove` 接成 CI 閘門，16 條機械證明命題與 trusted surface |
| `mbt/r_static14.mbt` | 第十四輪：靜態分析器（精確有理抽象解譯、效應自依賴、找環、狀態空間上界）→ **U4** |
| `mbt/r_resultant14.mbt` | 第十四輪：Sylvester 結式／Bareiss 行列式／判別式／Bézout 交叉核對 → **U1 局部** |
| `mbt/r_loop14.mbt` | 第十四輪：自動化不變量推導迴圈（DL79 + RQ + M5 `sos_verify`）→ **U2 局部** |
| `mbt/r_rho14.mbt` | 第十四輪：`ℚ[ε]/(εᵏ)` 截斷多項式代數（ε-求導、轉移原理有限形式）→ **U5 取代** |
| `mbt/r_ipm14.mbt` | 第十四輪：原對偶內點法 + Gram 搜尋（SOS 搜尋端）→ **U6** |
| `report14.md` | 第十四輪：U1–U6 逐條對照（打通／局部／取代）與 trusted surface |
| `report15.md` | 第十五輪：Clarabel SOS、U1–U6 局限、效能量度及除債 |
| `report16.md` | 第十六輪：名詞 138–151，權重空間的偏微分、幾何與隨機分析 |
| `docs/auto_report.md` / `report.md` | **自動生成**的完整計算報告（含 151 個名詞與 274 個數值案例）；第十二輪方法論見 `report12.md` |
| `docs/functions.md` | **純 MoonBit 自動抽取**的 **1662 個公開函式**總表（功用／依賴／簡介） |
| `docs/requirements.md` | **151 名詞**：計算機表示／數學定義／演算法／定理 |
| `report2.md` / `report3.md` / `report4.md` / `report5.md` / `report6.md` | 第 2–6 輪專題報告（含已知限制解除對照表） |
| `report7.md` / `report8.md` / `report9.md` / `report10.md` / `report11.md` | 第 7–11 輪專題報告；`report11.md` 覆蓋名詞 120–137；`report16.md` 覆蓋 138–151 |
| `report3.md` | **名詞 31–45 的完整報告**（15 個名詞 × 定理 × 推導 × 除錯／去重／減債／清死碼） |

```bash
export PATH="$HOME/.moon/bin:$PATH"
cd robmath

moon fmt && moon info
moon check --deny-warn
moon run tools                         # requirements.md、functions.md
moon run cli -- round11                # 第十一輪 18 個可執行案例
moon run cli -- round12                # 第十二輪 13 條方法憑證
moon run cli -- round13                # 第十三輪 16 條機械證明契約
moon run cli -- round14                # 第十四輪 5 條方法憑證（U1–U6）
moon run cli -- suite                  # 260 / 260
moon run cli -- report11 > report11.md
moon run cli -- report > report.md
moon test --target wasm                # 251 tests（成本約束：只跑 wasm）
moon run cli -- bb5                    # S(5)=47,176,870 實跑
moon run tools -- agent-actions        # Phase 3：重建 agent/actions.json
moon run cli -- agent-actions --check   # 151/151 可達、110/110 執行、決定性
moon run cli -- agent-selftest          # Phase 4：22 條端到端契約（含 8 條必攔負向）
printf '{"q":"證明 Lyapunov 穩定"}\n' | moon run cli -- agent-rpc   # NDJSON

# 形式證明（需 why3 / z3 / cvc5，apt 安裝即可）
moon prove                             # 16 goals proved, 1 of 1 packages
moon run tools -- check-proof          # proof gate PASS（解析 proof.proof.json）
moon run cli -- report13 > report13.md
moon run cli -- report14 > report14.md
moon run cli -- report15 > report15.md
moon run cli -- report16 > report16.md
```

子命令還包括各輪案例與報告：`round9 | round10 | report10 | round11 | report11 | round12 | report12 | round13 | report13 | round14 | report14`；完整可用清單見 `cli/main.mbt`。

---

## 3. 15 個名詞：需求對照表（16–30 見 [`report2.md`](report2.md)、31–45 見 [`report3.md`](report3.md)）

完整四要素表見 [`docs/requirements.md`](docs/requirements.md)；此處為驗收視角的一頁摘要（觀測值全部為實跑結果）。

| # | 名詞 | 計算機定義（函式） | 關鍵定理 | 實測 |
|---|---|---|---|---|
| 01 | Kleene 三值邏輯 | `K3::kand/kor/knot` | K3.1–K3.10 | 閉合域 27/27 與 `@rt.Trit` 全等 |
| 02 | Łukasiewicz 三值邏輯 | `luka_tnorm/luka_implies`（`@rt.trit_luka`） | L1–L7 | 伴隨律 343 組全成立 |
| 03 | Belnap 四值邏輯 | `B4::kand/kor/oplus/otimes` | B4.1–B4.7 | 分配性 64 組；τ(B)=U |
| 04 | 連續流演化 | `Hybrid::flow_step` | H1 | φ_{t+s}=φ_t∘φ_s，err=0 |
| 05 | 離散跳變映射 | `Hybrid::step`/`doubling_map` | H10 | λ=0.6931=ln2；收縮 −0.6931 |
| 06 | 切換信號控制律 | `switch_control_law`/`WaterTank::control` | H3 | 28 ≤ ⌈T/d⌉+1 = 41 |
| 07 | 條件 Shannon 熵 | `cond_entropy_xy` | E1–E4 | H(X\|Y)=1.2782 |
| 08 | 熵鏈式法則 | `chain_residual/chain_cert` | E2 | 殘差 0.000000000 |
| 09 | 條件差分熵 | `diff_chain_cert`（Schur 補） | E5/E6 | h(X)=2.762 ≥ h(X\|Y)=2.192 |
| 10 | 停機問題 | `TM::run_with_cycle`/`semi_halt_decide` | D1–D6 | S(3..5)=14/107/47,176,870 |
| 11 | 非線性混成可達性 | `graph_reach_lfp`/`minsky_step`/`cegar_loop` | R1–R7 | lfp 4 步；CEGAR 1/13 次收斂 |
| 12 | 高維熵域不等式 | `region_scan`/`ingleton_diff` | E9–E12 | DFZ4：d=−0.1681、score −0.0894 |
| 13 | 約束可行集 | `pocs_project`/`farkas_search`/`kkt_check` | I1–I4 | Farkas yᵀb=3.000、KKT 殘差 0 |
| 14 | 帕累托最優集 | `pareto_front`/`scalarization_scan` | P1–P5 | 前緣 41 點互不支配；漏 1 非支撐點 |
| 15 | 控制不變核 | `controlled_invariant_kernel`/CBF | C1–C5 | 核 64/64、1 步收斂、極大 |

---

## 4. 各名詞的「定理」怎麼被驗（節選）

| 定理 | 內容 | 驗法 | 結果 |
|---|---|---|---|
| **L1 伴隨律** | `x⊙y ≤ z ⟺ y ≤ (x→z)` | 7×7×7 = 343 組全枚舉 | 343/343 |
| **L3 前伴隨最大性** | `x→y = max{z : x⊙z ≤ y}` | 49 對 (x,y) 逐一比對候選集合 | 49/49 |
| **L5 排中失敗** | `min_x (x∨¬x) = ½` | 連續掃描 [0,1] | 0.5（Ł₃ 非布林代數的量化證據） |
| **K3.8 等價不可判等** | `(x↔y)=T ⟺ x=y∈{T,F}` | 9 組；`U↔U=U` | 2/9 ⇒ 含未知時不可當等式用 |
| **K3.9 雙實作差異** | K₃ 委派 B₄ 後 vs `@rt.Trit` | 64 個 (∧,\|,¬) 組合逐值比 | 差 7 個，**全部落在含 B 的組合** |
| **B4.7 保守投影代價** | τ 保 ¬，∧/∨ 僅在「矛盾消去」失真 | 32 組 | 4/32 ⇒ 這是抽象丟失的資訊量 |
| **H8 抽象間隙** | 逐點 step 非單調，但區間包絡 post# 單調 | step(1.0)=0.5 > step(2.5)=0.0；post#(窄)⊆post#(寬) | 同時成立（健全但抹平切換） |
| **H9 視域相依** | 可達集隨視域改變 | horizon 64 vs 256 | x_T 9.61 < x_4T 20.94 |
| **E9/E10 非 Shannon 型** | Ingleton 不等式並非 Shannon 推論 | DFZ4 分布族 | d=−0.1681 < 0 |
| **E12 互動資訊** | `I(A;B;C) = −1`（XOR） | 4 原子分布 | 互資訊不可天真推廣 |
| **D1+ BB(5)** | `S(5)=47,176,870`、`Σ(5)=4,098` | **真的跑完**（可成長紙帶＋週期偵測） | 與文獻一致 |
| **D3 有界判定器必錯** | ∀B≤24：`decide_B(計時器 B+1)=U` 而真值 T | 24 個 B 逐一構造反例 | 24/24 |
| **R1 lfp 收斂** | Kleene 迭代 ≤ \|S\| 步到不動點 | 3 節點圖 | 4 步 |
| **R5 混成≡兩計數器** | `c1 = 2·c0`，步數 `4k+2` | k=0..12，`run_from` 注入口 | 13/13 正確 |
| **R7 CEGAR 健全** | 終止且結論可辯護 | 收斂/發散/切換三系統 | 安全/不安全/安全，並附具體軌跡 |
| **I3 Farkas 憑證** | 不可行 ⟺ 存在 y≥0 使 yᵀA=0、yᵀb<0 | 對偶搜尋 | yᵀb=3.000 |
| **C1/C2 Tarski 最大核** | 最大受控不變集為 gfp | 由外而內剔除至穩定 | 64/64、1 步、極大 |

---

## 5. 怎麼「引用 RoB」而不是重寫

| 用途 | RoB API | 使用處 |
|---|---|---|
| 三值閘（含 Łukasiewicz 真值度） | `trit_kand/kor/knot`、`trit_luka`、`trit_tnorm` | K₃、Ł₃、`cross_check_rt*` |
| 熵 | `entropy`、`cond_entropy`、`joint_dist_new` | E1–E14、`chain_cert` |
| 線性代數 | `Mat::new/at/mat_vec_mul/det` | 差分熵、Lyapunov |
| 多面體 | `polytope_max_violation`、`KktReport{stationarity_norm}` | POCS、KKT、Farkas |
| 安全／控制 | `cbf_*` | C5 約束過濾 |
| 圖可達 | `graph_post/graph_pre/graph_cpre/graph_fixpoint_reach` | R1–R4 |
| 有界計算燃料 | `fuel_*` | 停機半判定 |

**雙實作檢查**（最關鍵的去風險手段）：robmath 自己算一次、`@rt` 算一次，逐值比對；
差異不是被藏起來，而是被**計數並解釋**（例：K3.9 的 7/64、`@rt` 在含 B 時回 B 的 10 組）。

---

## 6. 除錯過程（使用者要求逐項交代）

| # | 症狀 | 根因 | 修法 |
|---|---|---|---|
| 1 | `bb5` 崩潰：`unreachable at Array::set` | `Tape` 固定 1024 格、`head` 當絕對索引；BB(5) 需 4700 萬步 | 改**可成長視窗**：`Tape{cells, head, lo}`＋`at/grow/write_head`；`config_hash` 改用相對座標 `head−lo` |
| 2 | `report` 卡死 | `theorem_bb5()` 混進 `table_theorems`（47M 步） | 從套件表移除，BB(5) 只留獨立 `bb5` 子命令 |
| 3 | R2 命題證不出來 | 原命題 `post∃(X)⊆Y ⟺ X⊆pre∃(Y)` **是偽的**（反例 x=y=1） | 改成 (a) ∃-伴隨、(b) 全稱伴隨 `graph_pre_universal`；把「誤用 pre∃」的反例數 3/25 寫進 slack |
| 4 | `mask_subset` 恆假 | `a & ~b & 0xFUL` 因 UInt64 `lnot` 高位全 1 | 改 `(a & b.lnot()) == 0` |
| 5 | R5 步數全錯、k=1 不停機 | 用「前導 `Inc(0)` 載入輸入」位移了所有跳躍目標 | 改 `Minsky::run_from(c0,c1,fuel)`；步數 `4k+2` |
| 6 | P5 誤判支配 | 兩目標不在同一目標空間（用了倒數） | `f₂ = 0.5 + 6/(m+0.5)`，與 `design_pareto` 同空間 |
| 7 | `WaterTank` overshoot | 二層優先序不夠 | 改三層優先序（安全 > 目標 > 節能） |
| 8 | `lin_form` 測試 −3.568 vs −0.168 | 我把 Ingleton 的線性形式**寫錯**（2S_AC 而非 S_AC） | 更正係數（`H(A)−H(B)→−1`、二元素項 `+1`），現誤差 1e−15 |
| 9 | `R7` 三個系統全判「不安全」 | 初始集 `[−4,4]` 與不安全集 `[3,4]` 相交 ⇒ 平凡 | 初始集改 `[−1,1]`；並在判定不安全時**附具體反例軌跡** |
| 10 | `--deny-warn` 仍有警告 | 未用型別別名、`starts_with` 棄用、`table_requirements` 參數未用 | 逐一清掉（詳見 §7） |
| 11 | 覆蓋率 41% | 錯誤路徑與 `@rt` 交叉驗證函式沒測 | 新增 5 個測試（錯誤路徑、NaN/inf、報告產生器、`lin_form`、`cross_check_*`），未覆蓋行 858→246 |

---

## 7. 去重與減技術債

| 項目 | 之前 | 之後 |
|---|---|---|
| **熵向量單一真相** | 每個名詞各養一個 `mt_*` 型別與拆邊界函式 | 只剩 `SumEv`（子集熵向量）＋`entropy/cond_entropy/mutual_info`；差分熵由 `@rt` 的 `Mat` 算 |
| **K₃ 運算** | K₃ 與 B₄ 各寫一份位元運算 | K₃ 的 `kand/kor/knot` **委派 B₄**（一個實作），差異由 K3.9 量測 |
| **死碼** | `mt_flip/mt_meet/mt_join` 等無人呼叫 | 全數刪除；`docs/functions.md` 的依賴欄即為死碼檢查工具（無入邊者可即刻發現） |
| **`using` 重複** | `r_lukasiewicz.mbt` 又宣告一次 `type RegFile16` ⇒ 編譯錯誤 4051 | 定義集中在 `r_core.mbt`，其他檔只 import |
| **文件重複** | 名詞定義散在 md 與 mbt 兩處，數字手抄 | `r_requirements.mbt` 為唯一來源 → `docs/requirements.md`；報告數字 100% 由執行產生 |
| **表格骨架** | 每節手寫 Markdown 管線與對齊 | `MdTable`＋`render()`＋`render_plain()`；`fmt_fixed/pad` 統一格式 |
| **技術債清單** | 未知 | 原第 1–3 輪技術債（①CEGAR 1 維；②差分熵限高斯；③`B4→K3` 的 τ 為固定策略；④Python 生成腳本）已於第 4–6 輪全數消解（見 §10 與 `report4.md`～`report6.md`） |

**零警告檢查**：`moon check --deny-warn` 通過（移除未用 import `moonbitlang/core/math`、未用型別別名 `Trit/Mat/Dist`、
棄用的 `starts_with`→`has_prefix`、未用參數改為寫入 `RegFile16` 診斷暫存器而非 `ignore`）。

---

## 8. 函式總表（節選；完整 1054 條見 [`docs/functions.md`](docs/functions.md)）

| 函式 | 需求 | 依賴（本專案內） | 簡介 |
|---|---|---|---|
| `cert_and` | 核心 | — | 憑證串接：全部成立才算成立，slack 取最小（最緊瓶頸） |
| `SumEv::lin_form` | 核心 | — | 熵向量內積：所有線性資訊不等式都是此形式 |
| `K3::kand` | R01 | B4 實作 | Kleene ∧（委派 B₄，單一實作） |
| `theorem_adjunction` | R02 | `luka_tnorm`, `luka_implies` | L1 伴隨律（343 組） |
| `theorem_interlacing` | R03/05 | `B4::*` | B4.3 交錯性 |
| `theorem_flow_semigroup` | R04-06 | `with_slack` | H1 流么半群 |
| `theorem_diff_chain` | R07-09/12 | `@rt.Mat` | E5 差分熵鏈式法則 |
| `theorem_bb5` | R10 | `TM::run_with_cycle` | D1+ BB(5) 實跑驗證 |
| `cegar_loop` | R11 | `hybrid_reach_hull`, `concrete_counterexample` | R7 CEGAR 細化 |
| `farkas_search` | R13-15 | `polytope_*` | I3 不可行性憑證 |
| `pareto_front` | R13-15 | — | P2/P5 前緣計算 |
| `controlled_invariant_kernel` | R13-15 | `WaterTank` | C1/C2 最大受控不變核 |
| `MdTable::render` | 報表 | — | Markdown 表格渲染（含對齊） |
| `render_report` | 報表 | `table_*`、`extension_theorems*` | 產生 `report.md` / `docs/auto_report.md` |

---

## 9. 覆蓋率與品質

| 指標 | 值 |
|---|---|
| `moon check --deny-warn` | 0 警告 / 0 錯誤 |
| `moon test --target all` | **198 / 198 × 4 後端**（debug；release 同樣全過） |
| 定理套件（`moon run cli -- suite`） | **260 / 260**（含第七輪 16、第八輪 18、第十輪 17、第十一輪 18、第十二輪 13、第十三輪 **16 條 `moon prove` 機械證明**、第十四輪 **5 條方法憑證**） |
| 數學名詞覆蓋（`docs/requirements.md`） | **151 / 151**（編號 `01`–`151`） |
| 公開函式數（`docs/functions.md`） | **1276 個**（由純 MoonBit `moon run tools` 靜態掃描產生） |
| CLI 子命令 | 44（含 `round12`/`report12`、`round13`/`report13`、`round14`/`report14`、`bb5`、`suite`） |
| 定理與文件生成 | MoonBit；舊 Python 生成器不在目前驗收路徑 |

---

## 10. 已知限制與第 4–6 輪解除狀態更新

1. **CEGAR 一維限制（`R1-01`，已解除 ✓）**：已在 `mbt/r_proof4.mbt` 實作任意維度區間盒二分 `iv_cegar` 與第 5 輪 `zono_cegar_reach`（Zonotope 消包裹效應 + 多維區間細分）。
2. **差分熵限高斯（`R1-02`，已解除 ✓）**：已在 `mbt/r_limits4.mbt` 實作 Kozachenko–Leonenko $k$NN 無母數差分熵與條件差分熵估計器 `knn_entropy`。
3. **停機不可判定邊界與 BB(5)（`R1-03` & 名詞 61 PCP，數學本質邊界 ✓）**：在 `mbt/r_limits4.mbt`（`bounded_halting_refutation`）與第 6 輪 `mbt/r_bound6.mbt`（`pcp_timer_instance`、`PCP61`）以對角化／計時器反證定理嚴格證明：對任意燃料預算 $B$ 恆存在 $B+1$（或 $B+2$）步才停機／匹配的實例，有限判定器必回傳 `U`（`UnknownExhausted`）。
4. **$\tau : B_4 \to K_3$ 固定策略（`R1-04` & 名詞 54，已解除 ✓）**：已在 `mbt/r_limits4.mbt` 實作 $\tau$-參數化單調證據投影 `evidence_project_k3` / `b4_evidence_project`，並於第 6 輪 `mbt/r_alglogic6.mbt` 實作次協調一致性算子 `b4_consistency_op` 與知識庫閉包 `paraconsistent_kb_closure`。
5. **假計時器（第九輪移除假耗時；第十六輪換成真時鐘）**：舊 `now_ms()` 固定回傳 499500、並非時鐘，已刪除；`mbt/r_timer.mbt` 的 `Timer16` 讀取主機時鐘（`@env.now()`，毫秒）並以自適應重複量測次毫秒操作，另附完全確定的虛擬時鐘供測試與重播。燃料步數仍不等於實際時間。
6. **名詞 16–30 與 31–45 的個別限制（`R2-01..05`、`R3-01..09`，已全數解除 ✓）**：詳見 [`report2.md` §10](report2.md)、[`report3.md` §7](report3.md) 與 [`report4.md`](report4.md)。

## 第七輪（69–84）

新增互資訊變分近似、Lyapunov／CBF、魯棒控制、邏輯與集合可達性案例。詳見 [report7.md](report7.md) 的函式及依賴表、結果和限制；數值案例通過不等於一般定理的形式化證明。執行 `moon run cli -- report7` 重生報告。

## 第八輪（85–102）

有限圖擾動可達與歸納、不變量、Hölder、時序保角與選擇風險、線性中介及值參數化契約；請參見 [report8.md](report8.md) 及其適用限制。

## 第九輪：跨輪審計與支柱

見 [report9.md](report9.md)：稀疏博弈、仿真安全、定性 PCTL、有限 CEGIS、有限批次 InfoNCE、最大耦合與餘歸納；舊版 Σ 證書及概率門檻的相容性改變亦列於報告。


## 第十輪（103–119）

張量收縮、權重融合、神經 SDE/流與絕對權重熵相變；詳見 [report10.md](report10.md)。

## 第十一輪（120–137）

18 個新增名詞包含微梯度閾值、對稱表徵、隱式狀態機、會話恢復、零樣本圖推理、回溯軌道重入、契約驗證與對抗魯棒性。`moon run cli -- round11` 可重現每個名詞的代表證書；完整定義與有限證據界線見 [report11.md](report11.md)。

## 第十五輪：Clarabel SOS 橋接與 U1–U6 進度

最新增量、局限與驗證結果見 [`report15.md`](report15.md) 及 [`docs/status.md`](docs/status.md)。這一輪提供雙變數 SOS Gram 矩陣的 Clarabel 搜尋和 MoonBit 精確驗證，**不是完整 CAD、dL、IEEE-754 或超實數的形式化**。

安裝 MoonBit 使用 [官方下載頁](https://www.moonbitlang.com/download/)；目前使用最新官方發行版（`moon 0.1.20261207` / `moonc v1.0.0-rc2`）。初始化子模組後執行（原 Python 橋接 `tools/clarabel_solve.py`、`tools/requirements-clarabel.txt`、`scripts/verify_clarabel.sh` 已移除，全 repo 為純 MoonBit）：

```bash
git submodule update --init --recursive
moon update
moon check --deny-warn
moon test --target wasm
moon run cli -- round15
```

自訂 SOS 問題使用以下 JSON 格式：`basis` 是二變數單項式指數 `[i,j]`；`p` 是各項 `[i,j,分子,分母]`。例子：

```json
{"basis":[[1,0],[0,1]],"p":[[2,0,1,1],[0,2,1,1]],"objective":"max_t"}
```

由任意外部 SDP 求解器輸出 `solution.json` 後，可用純 MoonBit 精確驗證：

```bash
moon run cli -- sdp-verify-file problem.json solution.json
```

求解器的浮點結果僅供搜尋；成功時 MoonBit 輸出通過精確有理數驗證的 Gram 矩陣。失敗或求解器判不可行只代表沒有得到證書，不是非 SOS 的證明；重構亦不保證對所有 SOS 問題成功。`moon run cli -- round15` 使用已儲存的候選例子，完全離線執行。
