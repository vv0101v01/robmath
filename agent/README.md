# `agent/`：可驗證智能體的地基層（Phase 0–4）

本目錄是「把 1,610 個函式、151 個數學名詞、16 條形式契約編譯成
**可路由、可審計的知識圖與動作空間**」的產出位置。全部檔案皆由純 MoonBit 工具
`moon run tools` 生成，**沒有一行手寫 JSON**。

## 檔案

| 檔案 | 生成器 | 內容 |
|---|---|---|
| `kb.json` | `moon run tools -- agent-kb` | 知識圖：170 個檔案節點（分 15 層）、1,610 個函式節點、151 個名詞節點、12 類有向邊 |
| `graph_stats.json` | 同上 | 對帳統計（檔案/函式/名詞/各類邊數/各層檔案數） |
| `weights.toml` | **手寫**（受 CI 驗證） | 雙軌係數、證據級距、pinned 清單、Conformal 參數 |
| `weights_snapshot.json` | `moon run tools -- agent-weights` | 1,374 個函式節點的 `(w_struct, w_evid, w_concept, w_margin, w_rel, w_learn, score)` 快照 |
| `weights_report.json` | 同上 | 四條硬斷言的驗證結果 |
| `actions.json` | `moon run tools -- agent-actions` | Phase 3 動作空間：131 動作（110 Tier-1 / 15 巨集 / 6 元動作）、151/151 名詞覆蓋、每動作的等級/簽名/實作函式 |

## 知識圖邊集（12 類）

| 邊 | 方向 | 權重 | 來源 |
|---|---|---|---|
| `calls` | fn → fn | 1/outdeg × 頻次 | 詞法掃描（去註解/字串）+ 唯一名解析 + `Type::method` 同檔解析 |
| `uses_rt` | fn → `rt/sym` | 呼叫次數 / 該函式 `@rt` 呼叫數 | 掃描 `@rt.sym(` |
| `implements` | concept → 檔案 | 1.0（E3/E4 主實作）/ 0.5 | 151 名詞資料表 |
| `proves` | fn → concept | 0.50 / 0.70 / 0.85（依層級） | 作者 `[REQ-xx]` 標註 |
| `tested_by` | fn → 測試檔 | 1.0 | `mbt/<stem>_wbtest.mbt` 對映 |
| `contracts` | `contract/*` → `r_proof13.mbt` | 1.0 | `proof_items13()` 的 16 條契約名 |
| `specifies` | concept → fn | 0.85 | 人工覆核的規範承載函式 |
| `refines` | fn(精確) → fn(近似) | Δw_evid（0.5/1.0） | 精確→區間→浮點階梯 |
| `dual_checks` | fn ↔ fn | 1.0 | 獨立演算法雙路徑（Sturm↔Sylvester 等） |
| `constrains` | fn(契約) → fn(動作) | 1.0 | 型別不動量前置條件 |
| `prereq` | concept → concept | 1.0 | 名詞定義前置（人工覆核） |
| `cites` | 文件 → concept | 0.20（永久封頂 E0） | Graph-RAG 敘事檢索 |

> 規劃書 §3.4 的 9 類邊全部落地；另加 3 類工程邊（`tested_by`／
> `contracts`／`specifies`）以讓「測試歸屬」與「契約歸屬」可查。

## 驗收命令（全部必過）

```bash
moon check --deny-warn                      # 0 警告
moon test --target wasm                    # 只用 wasm 後端（成本約束）
moon run tools -- agent-kb --check         # 知識圖自對帳
moon run tools -- check-layers             # 模組級 SCC = 0
moon run cli -- agent-weights --check      # 雙軌權重硬斷言
moon run tools -- agent-actions            # 動作空間 + 閘門（Phase 3）
moon run cli -- agent-actions --check      # 151/151 可達、110/110 執行、決定性
moon run cli -- agent-selftest             # System-2 端到端 22 條（Phase 4）
```

最新結果：

```
agent-kb check PASS: files=170 functions=1610 concepts=151 strict_edges=2887
check-layers PASS: files=94 cross_file_edges=1185 reverse_layer_edges=34 nontrivial_scc=0
agent-weights PASS: l_e=0.32 l_l=0.10 (Σλ=1.00)
agent-actions PASS: tier1=110 macros=15 meta=6 reach=100% concepts=151/151 executed=110/110 nondeterministic=0 uncovered=0
agent-selftest: 22 / 22 PASS
moon test --target wasm: 251/251
```

## 雙軌六維權重

```
w(v) = ( w_struct, w_evid, w_concept, w_margin | w_rel, w_learn )
         └──── 軌道 A：靜態可重算 ────┘   └─ 軌道 B：面向 LLM ─┘
```

硬斷言（`weights.toml` + `RouteConfig::validate`）：

* `Σλ = 1.00`（λ = 0.32/0.25/0.16/0.10/0.07/0.10）
* `λ_evidence ≥ 0.30`（禁止用使用量淹沒證據）
* `λ_learn ≤ 0.15`（防 popularity bias；Phase 0–4 實際乘 0）
* `E0 < E1 < E2 < E3 < E4` = 0.20/0.50/0.70/0.85/1.00（嚴格遞增）
* `pinned` 節點（`proof/`、`r_core`、`r_rat12`、`r_iv12`、`r_linalg_core`、`r_proof13`）零降權

## 路由（Pareto 詞典序）

`mbt/r_weights.mbt::route_lexicographic` 實作規劃書 §3.5 四步：

1. **硬過濾**：證據 ≥ `tau_evid`（預設 E1=0.50）、成本 ≤ 預算；pinned 豁免；
2. **Pareto**：`r_opt::pareto_front` 求 `(1−w_evid, 1−w_margin, 1−w_rel, cost)` 四維非支配前緣
   ——**高證據低頻節點不會被線性加權抹掉**（定理 P1 的落地）；
3. **軟排序**：前緣內以 `Σλ·w` 排序（learn 未啟用時質量按比例回歸）；
4. **棄權**：空候選或最弱環節低於門檻 ⇒ `B₄::N`（附缺口說明）；
   `conformal_threshold` 以 `r_risk3::selective_risk_bound` 掃描閾值。

命令列：

```bash
moon run cli -- agent-weights --check   # 驗證係數（CI 閘門）
moon run cli -- agent-weights --top 12  # 以 Pareto 詞典序列出前 12 名節點
```

## Phase 3：動作空間（`actions.json`）

96 個 Tier-1 動作分屬 10 個域（proof 4、algebra 6、logic 10、verif 10、control 10、
reach 8、info_causal 10、neural_merge 10、agent_gov 11、meta 6，另加 13 個
名詞補覆蓋動作），15 條巨集管線（`pipe.*`）以子動作 `meet` 合取，
等級取**最弱環節**。每個動作都有：

* `id`（域前綴，如 `alg.sturm_roots`）、`tier`（宣稱等級）、`kind`
  （`theorems` / `theorem_rf` / `lookup` / `macro` / `meta`）、`fn`（實際呼叫的
  既有定理函式）、`concepts`（覆蓋的名詞 ID）、`sub_actions`（巨集專用）。

三條硬性契約由 `agent-actions --check` 逐條重驗：

1. **151/151 名詞可達**（`reach=100%`）；
2. **110/110 動作真的執行成功**（不是空殼；失敗必附反例或 `unknown`）；
3. **決定性與不降級**：同輸入連跑兩次位元相同；`tier` 宣稱不得高於實際憑證；
   E4 動作若 `proof.proof.json` 未綁定 ⇒ 自動降 E1 並在 note 標記。

## Phase 4：System-2 智能體（無 LLM）

* **B₄ 信念機**（`mbt/r_agent_s2.mbt`）：`B4::oplus` 資訊序融合，
  曾見衝突 ⇒ 終態不得為 T（不得洗白）；
* **雙路徑仲裁**：兩個來自**不同模組的獨立驗證器**；一方成立一方失敗 ⇒
  **必報 `B₄::B`**；任一側為 E0 ⇒ 整體 `U`（敘事不構成證據）；
* **迴圈偵測**：`detect_repeat_cycle` → `find_cycle11`，重複查詢回非空 ⇒ 拒答；
* **會話**：`op_key11` 冪等鍵 + 重複查詢不重複套副作用 + `sha256` 審計鏈可重算；
* **檢索**：純 MoonBit BM25（k₁=1.2、b=0.75）+ 簽名匹配 + 雙軌 tie-break，
  零外部依賴、零學習參數；
* **單點協定**：`moon run cli -- agent-rpc`，每行一個 JSON 請求 → 一行 JSON 回應。

## 現階段的誠實邊界（⛔ 原 Phase 5–7 補齊計劃已永久取消 2026-12-07）

* `w_rel`（查詢相關性）快照仍為 0：BM25 已於 Phase 4 實作
  （`r_agent_retrieval`），但尚未回填進權重快照；
* `w_learn` 恆 0：原計劃 Phase 5 之後啟用 Contextual Bandit（Phase 5 已永久取消，維持恆 0）；
* `w_margin` 在權重快照仍為中性值 0.5；Phase 3 執行引擎的 `WeightedCert.w_margin`
  已用實測 `Cert.slack` 計算（`σ(slack)`），但尚未回填權重快照；
* `w_concept` 的「缺口關聯」項以 U1–U6 誠實標記表的承載函式為代理；
* `proves` 邊只覆蓋**作者有標 `[REQ-xx]`** 的函式（32 條），不會無根據亂配。
