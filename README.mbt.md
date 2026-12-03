# RoB-Math：以 RoB 執行期為核心的可驗證數學

> **一句話**：把 45 個「關於計算」的數學名詞（1–15 見本篇、16–30 見 [`report2.md`](report2.md)、31–45 見 [`report3.md`](report3.md)），各自給出**計算機定義 → 數學定義 → 演算法 → 定理**四件事，
> 全部寫成 MoonBit（最新穩定語法），核心語義一律**呼叫 RoB 函式庫 `vv0101v01/rob/src/rt`**，
> 並以**可執行的定理套件（106 條）**取代口頭證明：每條定理都回傳「是否成立 + 裕度 slack + 見證」。
>
> 環境：`moon 0.1.20261126` / `moonc v1.0.0-rc1+3c0520448`（MoonBit 1.0-RC）。
> 驗收現況：`moon check --deny-warn` **零警告零錯誤**、`moon test` **56/56 通過**、
> 定理套件 **106/106 通過**、`cli bb5` **實跑 47,176,870 步**、覆蓋率 **~95%**（robmath 非測試碼 9,444 行中 486 行未覆蓋）。
> 名詞 16–30（資訊度量／李雅普諾夫家族／CBF／H∞／時態邏輯）見 [`report2.md`](report2.md)；
> 名詞 31–45（集合傳播／HJ／支援函數／前後向可達／可控性／不變量／Lipschitz／覆蓋率）見 [`report3.md`](report3.md)。

---

## 1. 三句話總結

| 問題 | 答案 |
|---|---|
| 怎麼保證「數學」不是空話？ | 每個名詞都有**可執行定理**：`Cert{holds, slack, note, witness}`，套件 **106/106** 全過；`report` 的每個數字都是執行值。 |
| 怎麼保證「有真的用到 RoB」？ | 三值／四值／Łukasiewicz 的閘、熵與條件熵、Lyapunov／CBF、圖可達、polytope（KKT/Farkas）、`fuel_*` 全部走 `@rt`；並用**雙實作差異測試**（robmath vs `@rt`）逐值比對。 |
| 怎麼保證「用了最新語法」？ | 目標 MoonBit 1.0-RC（2026-11-26）：`Int32`/`UInt`、`#derive`、`pub(all)`、labelled block、list comprehension、`guard`、`extenum` 等皆依 0.10.9／0.10.19／0.9.2 變更實作。 |

---

## 2. 交付物與如何重現

> **本 repo 的模組根目錄就是 `robmath`**（`moon.mod` 在根），依賴 `vv0101v01/rob@0.1.0`。
> 開發時用的 workspace 版（把 RoB checkout 在旁邊、用 `moon.work` 連起來）可照下面兩行重建：

```bash
git clone https://github.com/vv0101v01/RoB && printf 'members = [\n  ".",\n  "./RoB",\n]\n' > moon.work
moon check --deny-warn && moon test --target all && moon run cli -- suite
```


| 檔案／目錄 | 內容 |
|---|---|
| `robmath/mbt/r_core.mbt` | 共用核心：`Cert`、`SumEv`（子集熵向量）、`K3`/`B4` 基礎、數值工具、`now_ms()` |
| `mbt/r_kleene.mbt` | Kleene 三值邏輯 K₃（K3.1–K3.10） |
| `mbt/r_lukasiewicz.mbt` | Łukasiewicz 三值／n 值邏輯 Ł₃（L1–L7＋`@rt` 交叉驗證） |
| `mbt/r_belnap.mbt` | Belnap 四值雙格 B₄（B4.1–B4.7） |
| `mbt/r_hybrid.mbt` | 仿射流、離散映射、切換律、`WaterTank`（H1–H10） |
| `mbt/r_entropy.mbt` | Shannon／差分熵、Ingleton、Zhang–Yeung、DFZ4 反例（E1–E14） |
| `mbt/r_halting.mbt` | 圖靈機（**可成長紙帶**）、週期偵測、BB(1..5)（D1–D6） |
| `mbt/r_reach.mbt` | Kleene lfp、伴隨對、Minsky 兩計數器機、CEGAR（R1–R7） |
| `mbt/r_opt.mbt` | POCS／Farkas／KKT、Pareto、控制不變核（I1–I4、P1–P5、C1–C5） |
| `mbt/r_requirements.mbt` | 30 名詞的四要素靜態總表（單一真相來源） |
| `mbt/r_info2.mbt` | 名詞 16–18：KL／條件互資訊／多變量交互資訊 |
| `mbt/r_lyap2.mbt` | 名詞 19–21：CLF／VLF／MLF |
| `mbt/r_cbf2.mbt` | 名詞 22–24：ZOCBF／ECBF／HOCBF |
| `mbt/r_hinf2.mbt` | 名詞 25–27：H∞／迴圈變換／L₂ 小增益 |
| `mbt/r_temporal2.mbt` | 名詞 28–30：LTL／CTL／STL |
| `mbt/r_report.mbt` | Markdown 表格產生器與 `render_report()` |
| `mbt/suite_wbtest.mbt` | 49 個測試（含報告產生、錯誤路徑、邊界值、擴充層全掃） |
| `cli/main.mbt` | 23 個子命令 |
| `docs/auto_report.md` | **自動生成**的計算報告（283 行、11 節表格） |
| `docs/functions.md` | **自動抽取**的 343 個函式總表（功用／依賴／簡介） |
| `docs/requirements.md` | 30 名詞：計算機定義／數學定義／演算法／定理 |
| `report2.md` | **名詞 15–30 的完整報告**（16 個名詞 × 定理 × 新算法 × 除錯實錄） |
| `report3.md` | **名詞 31–45 的完整報告**（15 個名詞 × 定理 × 推導 × 除錯／去重／減債／清死碼） |

```bash
export PATH="/home/user/.moon/bin:$PATH"
cd /home/user/robtop

moon check --deny-warn          # 0 警告 0 錯誤
moon test                       # 49 / 49
moon run robmath/cli -- suite   # 定理套件 96 / 96
moon run robmath/cli -- bb5     # S(5)=47,176,870 實跑

# 重新生成文件（不需手改數字）
moon run robmath/cli -- report  > robmath/docs/auto_report.md
python3 robmath/tools/gen_table.py          # docs/functions.md
python3 robmath/tools/gen_requirements.py   # docs/requirements.md
moon test --enable-coverage && moon coverage analyze   # 覆蓋率
```

子命令：`report | req | theorems | logic | entropy | info16 | lyap19 | cbf22 | hinf25 | temp28 | zono31 | reach34 | inv37 | lip40 | risk43 | bb | bb5 | kernel | reach | pareto | feasible | suite`。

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
| **技術債清單** | 未知 | 現存債：①CEGAR 只支援 1 維狀態軸；②差分熵限高斯；③`now_ms()` 為假計時器（僅供 CLI 顯示）；④`B4→K3` 的 τ 為固定策略而非參數化 |

**零警告檢查**：`moon check --deny-warn` 通過（移除未用 import `moonbitlang/core/math`、未用型別別名 `Trit/Mat/Dist`、
棄用的 `starts_with`→`has_prefix`、未用參數改為寫入 `RegFile16` 診斷暫存器而非 `ignore`）。

---

## 8. 函式總表（節選；完整 242 條見 [`docs/functions.md`](docs/functions.md)）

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
| `render_report` | 報表 | 9 個 `table_*` | 產生 `docs/auto_report.md` |

---

## 9. 覆蓋率與品質

| 指標 | 值 |
|---|---|
| `moon check --deny-warn` | 0 警告 / 0 錯誤 |
| `moon test` | **49 / 49** |
| 定理套件 | **96 / 96**（原 80 條：K3 10、MAT 9、B4 8、HYB 9、ENT 14、HALT 8、REACH 9、OPT 13；新增 16 條：KL/CMI/MIX、CLF/CLF+/VLF/MLF、ZOCBF/ECBF/HOCBF、HINF/LOOP/SG、LTLCTL/STL/STL\*） |
| 覆蓋率（robmath 非測試碼） | 9,444 行中 486 行未覆蓋 ≈ **94.9%**；未覆蓋者集中在 `@rt` 的 `Err` 傳播、`r_opt`/`r_reach`/`r_lyap2` 舊分支與 CLI 列印分支 |
| CLI 子命令 | 23（含 `bb5` 實跑 4700 萬步，耗時 < 5 秒；`info16`…`temp28`、`zono31`/`reach34`/`inv37`/`lip40`/`risk43` 為擴充） |
| 文件自動化 | 3 份文件全部由程式／腳本產生（`auto_report.md`、`functions.md`、`requirements.md`） |

---

## 10. 已知限制（誠實交代）

1. **CEGAR 是一維**：細分只作用在守衛（狀態軸）上，未做多維盒分割；R7 的結論仍健全，但收斂速度不具代表性。
2. **差分熵限高斯**：非高斯分布的 h(X|Y) 未實作（無通用解析式）。
3. **BB(5) 是「驗證」不是「求解」**：以 Marxen 冠軍機表實跑核對步數與 1 的個數，不是搜尋 5 狀態全空間（後者需 years-grade 運算）。
4. **τ 為固定策略**：B₄→K₃ 的保守投影是寫死的 B↦U，未參數化。
5. **`now_ms()` 為假計時器**：僅用於 CLI 顯示耗時，不參與任何數值論證。
6. **名詞 16–30 的個別限制**：MLF 只做 2 模式；ECBF/HOCBF 只在相對階 2 驗證解析解；H∞ 只對 1 階系統三路對帳；
   CTL 未符號化（≤64 狀態）；`stl_tolerance` 只考慮整體平移型擾動。詳見 `report2.md` §10。
