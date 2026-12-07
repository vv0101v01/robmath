# 專案現況

> 最後更新：**第十七輪（2026-12-07）**，工具鏈 `moon 0.1.20261126`、`moonc v1.0.0-rc1+3c0520448`（MoonBit 1.0-RC）、Why3 1.8.0、Z3 4.13.3。
> 本輪重新測過的數字列在「第十七輪增量與驗證」；其餘統計為歷史快照，未經重算不得視為現況。

## 第十七輪增量與驗證（2026-12-07）

- `moon test --target wasm`：本輪 **335/335**、`--target native` **335/335**（第十六輪為 304/304）；`moon check --deny-warn`：0 警告 0 錯誤。
- `moon run cli -- suite`：定理套件 **295/295**（第十六輪 274/274）。
- `moon run cli -- round17`：**8/8 PASS**（名詞 152–154）；`moon run cli -- adapt17`：**7/7 PASS**（155 變質量／自適應場）；`moon run cli -- sched17`：**6/6 PASS**（155D–155G：質量守恆／全局 CFL 包絡／CFL 自適應步長／跨求解器覆核／符號路徑）。
- 名詞 **151 → 155**（`docs/requirements.md` 由 `moon run tools -- requirements` 重生成）；公開函式 **1662**（`docs/functions.md`，`moon run tools` 實測）。
- 死碼清理：以「定義存在但無呼叫點」的掃描逐條確認後，刪除 **29** 個無引用函式（如 `box12_new`/`box12_width`/`box12_hull`、`timer16_enter`/`exit`/`lap`、`round14_method_count`、`concept_impl_file`），`moon check --deny-warn` 仍為 0 警告。
- 新增：`mbt/r_cont17.mbt`（連續深度／權重佔用／不動點）、`mbt/r_adapt17.mbt`（155 變質量／自適應場）、`mbt/r_report17.mbt`、`mbt/r_round17_wbtest.mbt`、
  `report17.md`、[`docs/qwen35_0_8b_decomposition.md`](qwen35_0_8b_decomposition.md)、[`docs/round17_handoff.md`](round17_handoff.md)。
- Qwen3.5-0.8B 參數分解**逐位等於**官方 safetensors 總數 873,438,784（文字塔+MTP 772,845,888 ＋ 視覺塔 100,592,896）。
- 範圍限制：本輪**不訓練、不載入權重**；連續場是替代模型（splitmix64 權重），憑證為有限維數值見證。
  agent 動作空間已覆蓋名詞 01–155（`agent/actions.json`：135 動作、concepts 155/155、可達性 100%）。

## 第十五輪增量與驗證（2026-12-07）

- `moon test --target wasm`：本輪 288/288（見重現命令）；`moon check --deny-warn`：0 警告。
- `bash scripts/verify_clarabel.sh`：五個內建 SOS 個案及一個自訂問題通過；Motzkin 浮點候選被精確驗證器拒絕（不構成不可行證明）。
- U1–U6 均有範圍限制：本輪不等於完成完整 CAD、dL、IEEE 形式化或超實數理論；詳見 [report15.md](../report15.md)。
- 以下 Phase 3–4 的函式數、知識圖及套件等為**歷史快照**，本輪未重新產生，不應視為最新統計。

## 1. 指標（Phase 3–4 歷史快照）

| 指標 | 目前值 | 產生方式 |
|---|---|---|
| 數學名詞 | **155**（編號 01–155；152–155 見 report17） | `moon run tools` → `docs/requirements.md`、`mbt/r_requirements.mbt` |
| 可執行定理套件 | **295 / 295** | `moon run cli -- suite`（`suite_stats`） |
| 白箱測試（wasm） | **251 / 251**（Phase 3/4 新增 34 條，含 8 條必攔負向） | `moon test --target wasm`（成本約束：不再跑四後端矩陣） |
| 公開函式 | **1662**（`mbt`；含 Phase 0–4 新增 `r_cert_weighted`/`r_evidence`/`r_actions`/`r_action_run`/`r_agent_s2`/`r_agent_retrieval` 等） | `moon run tools` → `docs/functions.md` |
| 知識圖節點 | **170 檔案 / 1,610 函式 / 151 名詞**（歷史快照，未含 152–155） | `moon run tools -- agent-kb` → `agent/kb.json` |
| 知識圖邊（12 類） | **4,013 條**（calls 2,897、uses_rt 697、implements 151、proves 50、tested_by 230、contracts 16、specifies 6、refines 4、dual_checks 4、prereq 5、cites 3、constrains 2） | `agent/graph_stats.json` |
| 嚴格呼叫邊 | **2,328**（去 `::new` 與單字母雜訊） | `agent-kb --check` 硬門檻 ≥1900 |
| 模組級 SCC | **0** | `moon run tools -- check-layers` |
| 雙軌權重硬斷言 | **PASS**（Σλ=1.00、λ_e=0.32、λ_l=0.10） | `moon run cli -- agent-weights --check` |
| `r_iv12::next_double` 外部入度 | **2** | `agent-kb`（規劃書 Phase 0 門檻） |
| `moon check --deny-warn` | 0 警告 0 錯誤 | CI |
| CLI 子命令 | 50（44 舊 + `agent-actions`/`agent-selftest`/`agent-ask`/`agent-rpc`/`agent-weights`/`proof-status`） | `cli/main.mbt` |
| 動作空間 | **117**（96 Tier-1 + 15 巨集 + 6 元動作） | `moon run cli -- agent-actions --check` |
| 名詞可達率 | **151 / 151 = 100%** | `agent-actions --check` 硬門檻 |
| 動作執行成功 | **96 / 96**（決定性、不降級） | `agent-actions --check` |
| System-2 端到端自檢 | **22 / 22 PASS**（含 8 條必攔負向） | `moon run cli -- agent-selftest` |
| BM25 檢索索引 | **1,374 文檔**（零外部依賴） | `agent-selftest` R1/R2 |
| 第十二輪方法憑證 | **13 / 13** | `moon run cli -- round12` |
| 第十三輪機械證明目標 | **16 / 16 proved** | `moon prove` + `moon run tools -- check-proof` |
| 第十四輪方法憑證 | **5 / 5** | `moon run cli -- round14` |

## 1.5 Phase 0–4 逐階段複審（2026-12-07 第二輪）

本輪由 Phase 0 起重審全部五個階段，逐項修復下列落差（全部已入 repo）：

| # | 發現 | 修復 |
|---|---|---|
| 1 | `suite_cert` 以「動作 id 雜湊取模」從域憑證池**任意挑**證書，7 個無名動作（`logic.k3_eval`、`info.entropy_cone`…）可能拿到不相關憑證 | 改為**具名憑證解析**（`named_cert` + `suite:<KEY>`）；變更 7 個動作指向真實定理（`theorem_involution`、`theorem_ingleton_not_shannon`、`theorem_risk_coverage`、`theorem_forward_backward`、`theorem_refinement_subtyping`、`theorem_f_mutual_info`、`theorem_lipschitz_interval`）；無名即 **fail-closed** |
| 2 | `ActionSpec.int_arg` 全為 0 且無任何讀取端（死資料，118 處） | 從型別與全部規格移除 |
| 3 | 死碼：`BeliefMachine::eq`、`action_count`、`stable_hash`、`domain_certs`、`round12_pairs`、`round6_pairs`、`json_get_str`（與 `json_field_str` 重複） | 刪除，`json_field_str` 改為公開並共用 |
| 4 | `weights_report.json` 缺 Phase 2 要求的**四來源分解**，`repo_commit` 硬寫 `c8bda6a` | 新增 `sources{global_pr, query_ppr, rt_grounding, cert_margin}`；`repo_commit` 改讀 `graph_stats.json` |
| 5 | Phase 4 只間接用 `r_agent11` 憑證，`compose_contracts11`／`weakest_pre11`／`runtime_guard11` 未直測 | `agent-selftest` 增 G4/G5/G6 三條（19→**22**） |
| 6 | `docs/status.md` 標題含「單一真實來源」，README 兩處同步 | 全數移除該六字，改為中性描述 |
| 7 | Phase 3 驗收 ③「編譯 WASM 產物」未進 CI | CI 加 `moon build --target wasm` + 產物檢查 |
| 8 | README Phase 1 段數字過時（162 檔/1315 函式/2127 邊） | 更新為 170 檔/1610 函式/2887 嚴格邊 |
| 9 | 規劃書未入 repo | 收錄為 `docs/plan/robmath_weighted_agent_llm_plan.md` 並納入知識圖（L8f） |

## 2. 套件數的演進（歷史，勿當現況引用）

| 輪次 | 套件數 | 白箱測試（wasm） |
|---|---|---|
| 第 2 輪 | 96 / 96 | — |
| 第 4–6 輪 | 151 / 151 | — |
| 第 8 輪 | 185 / 185 | 100 |
| 第 9 輪 | 191 / 191 | 110 |
| 第 10 輪 | 208 / 208 | — |
| 第 11 輪 | 226 / 226 | 145 |
| 第 12 輪 | 239 / 239 | 177 |
| 第 13 輪 | 255 / 255 | 186 |
| 第 14 輪 | 260 / 260 | 198 |
| 第 16 輪 | 274 / 274 | 304 |
| Phase 0–2 | 260 / 260 | 217 |
| **Phase 3–4（現在）** | **274 / 274** | **304** |

## 3. 證據等級（勿混用）

0. **機械形式證明**：`proof/` 套件（`proof_enabled = true`）的 16 條契約，由 `moon prove`
   降階為 WhyML 後交 Why3 + Z3/CVC5 消解（`Summary: 1 of 1 packages proved`）。
   這是本專案**唯一**的機器檢查證明層；其 trusted surface 為 Why3 數學整數語義（無溢位模型）。

1. **精確算術證書**：`RQ`（BigInt 分子分母）、Sturm、SOS/PSD、LLL、耦合、比較原理、第二動差、轉移原理片段。
   這些沒有浮點誤差，但仍是「執行檢查」而非機器形式化證明。
2. **對外舍入區間證書**：`DIv12` + `rq_in_iv12`。健全性依賴 IEEE‑754 正確捨入這條**假設**（未以 Lean/Coq 檢查）。
3. **可判定枚舉證書**：k‑歸納／BMC／模型測試／CEGIS。有限狀態完備；超出預算回報 `unknown`，不冒充證明。

## 4. U1–U6 歷史快照（第十四輪之後；本輪見 report15）

| 編號 | 問題 | 狀態 | 殘留 |
|---|---|---|---|
| U1 | 非線性實數量詞消去（CAD） | **局部打通** | `sylvester_matrix14`／`resultant14`／`discriminant14` 精確判定共同根與重根（Bézout + Sturm 交叉核對）；一般柱狀分解與代數數算術未做 |
| U2 | 連續時間 dL | **局部打通** | `derive_invariant14` 自動推導不變量並交 M5 的 `sos_verify`；DL79 盒模態雙端驗收；ODE 流語義未形式化，模板限二次型 |
| U3 | 浮點形式化 | **局部（第 13 輪）** | 整數中點／誤差界已由 Z3 證明；IEEE‑754 正確捨入未形式化 |
| U4 | 依賴結構自動生成 | **打通** | 由讀／寫效應自動推導 RAW/WAR/WAW + 迴圈攜帶邊、三色 DFS 找環、精確有理抽象解譯；不解析 MoonBit 原始碼 |
| U5 | 完整超實數域 `*ℝ` | **取代** | 以 `ℚ[ε]/(εᵏ)` 承載非標準分析的計算內容（冪零無窮小、ε-求導、轉移原理有限形式）；`ε` 不可逆 ⇒ 模型內無無窮大 |
| U6 | SOS 搜尋端（SDP） | **打通（小規模）** | 原對偶牛頓路徑跟隨 + 精確 LDLᵀ + Gram 搜尋並交 `rq_psd12`／`sos_verify12` 重驗；非完整 SDP 求解器 |

逐條原文與理由見 `report14.md` §3、§5。

## 4.5 Phase 3–4 落地摘要

| 項目 | 落地內容 | 閘門 |
|---|---|---|
| 動作空間 | `mbt/r_actions.mbt`：96 Tier-1（10 域）＋ 15 巨集管線 ＋ 6 元動作，全部帶 `ActionSpec{id,domain,layer,tier,kind,fn_name,concept_ids,sub_actions}` | `agent-actions --check` |
| 執行引擎 | `mbt/r_action_run.mbt`：dispatch 到既有定理函式並包 `WeightedCert`；未知動作 ⇒ `B₄::N`；巨集 = 子動作 `meet`（最弱環節）；E4 一律經 `WeightedCert::formal` | 96/96 成立、決定性 0 差異 |
| 產物 | `agent/actions.json`（131 動作、151/151 名詞），由 `moon run tools -- agent-actions` 生成 | CI `grep` 三斷言 |
| 單點協定 | `mbt/r_agent_rpc.mbt` + `cli agent-rpc`：每行一個 JSON 請求 → 一行 JSON 回應（stdio NDJSON） | CI 3 行 → 3 行、僅 1 行 `accepted` |
| B₄ 信念機 | `mbt/r_agent_s2.mbt`：Belnap 資訊序 `⊕`、衝突不得洗白、`dual_path_verdict`（E0 不構成證據） | 白箱 `wb4_*` |
| 雙路徑仲裁 | `proof.check_gate ∩ verif.cegis_box`、`alg.sturm_roots ∩ proof.list_contracts` 等；一方成立一方失敗 ⇒ **必報 `B`** | 白箱 `wb4n_dual_conflict_must_report_b` |
| 迴圈偵測 | `detect_repeat_cycle` → `find_cycle11`；重複查詢回非空 | 白箱 `wb4_cycle_detection_finds_repeats` |
| 會話/冪等/審計 | `AgentSession`：`op_key11` 冪等鍵、重複查詢不再套副作用、`sha256` 審計鏈可重算 | 白箱 `wb4_session_idempotent_and_audit` |
| 檢索 | `mbt/r_agent_retrieval.mbt`：純 MoonBit BM25（k₁=1.2、b=0.75）+ 簽名匹配 + 雙軌 tie-break | 白箱 `wb4r_*` |
| 自檢 | `mbt/r_agent_selftest.mbt`：22 條端到端（P1–P6 正向、N1–N8 必攔、G1–G6 治理、R1–R2 檢索） | `agent-selftest` 22/22 |

**誠實限制**：`agent-rpc` 的 stdin 目前在 wasm 目標下不可用（本專案以原生/JS 執行），
CI 只跑原生 `moon run cli`；wasm 端以 `agent-selftest` 與白箱測試覆蓋同一邏輯核心。
檢索分詞只切英數（中文查詢靠名詞全名子串），Recall 較低是刻意取捨。

## 5. 重現

```bash
export PATH="$HOME/.moon/bin:$PATH"
git submodule update --init --recursive
moon update
moon check --deny-warn
moon fmt && moon info
moon run tools                      # 重建 docs/requirements.md、docs/functions.md
moon run cli -- suite               # 274 / 274
moon run cli -- round12             # 13 條方法憑證
moon run cli -- report12 > report12.md
moon run cli -- report > report.md && cp report.md docs/auto_report.md
moon test --target wasm             # 251 / 251（成本約束：只跑 wasm）
```

Phase 3–4（新增）：

```bash
moon run tools -- agent-kb          # 重建 kb.json（170 檔案 / 1610 函式 / 151 名詞）
moon run tools -- agent-weights     # 重建 weights_snapshot.json
moon run tools -- agent-actions     # 重建 agent/actions.json（131 動作）+ 閘門
moon run cli -- agent-actions --check   # 151/151 可達、110/110 執行、決定性
moon run cli -- agent-selftest          # 19/19 端到端契約（含 8 條必攔負向）
moon run cli -- agent-ask 證明 Lyapunov 穩定
printf '{"q":"證明 Lyapunov 穩定"}\n' | moon run cli -- agent-rpc
bash scripts/verify_phase012.sh && bash scripts/verify_phase34.sh
```

形式證明（需要 why3 / z3 / cvc5，apt 即可）：

```bash
sudo apt-get install -y why3 z3 cvc5
moon prove                                   # 1 of 1 packages proved, 16 goals
moon run tools -- check-proof                # proof gate PASS
moon run cli -- round13                      # 16 條契約清單
moon run cli -- report13 > report13.md
moon run cli -- round14             # 第十四輪 5 條方法憑證
moon run cli -- report14 > report14.md
```
