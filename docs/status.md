# 專案現況（單一真實來源）

> 本檔是**唯一**的「目前數字」出處。各輪報告（`report*.md`）內文的測試數、套件數、
> 函式數都是**該輪當時的歷史快照**，不隨程式演進更新；若與本檔衝突，以本檔為準。
>
> 最後更新：第十四輪（2026-12-06），工具鏈 `moon 0.1.20261126`、Why3 1.8.0、Z3 4.13.3。

## 1. 指標

| 指標 | 目前值 | 產生方式 |
|---|---|---|
| 數學名詞 | **137**（編號 01–137） | `moon run tools` → `docs/requirements.md`、`mbt/r_requirements.mbt` |
| 可執行定理套件 | **260 / 260** | `moon run cli -- suite`（`suite_stats`） |
| 白箱測試（四後端） | **198 / 198** | `moon test --target all`（wasm、wasm-gc、js、native） |
| 公開函式 | **1276**（`mbt`；含第十四輪 5 個新模組，不含 `proof/` 的 25 條 predicate/邏輯函式） | `moon run tools` → `docs/functions.md` |
| `moon check --deny-warn` | 0 警告 0 錯誤 | CI |
| CLI 子命令 | 44 | `cli/main.mbt` |
| 第十二輪方法憑證 | **13 / 13** | `moon run cli -- round12` |
| 第十三輪機械證明目標 | **16 / 16 proved** | `moon prove` + `moon run tools -- check-proof` |
| 第十四輪方法憑證 | **5 / 5** | `moon run cli -- round14` |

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
| **第 14 輪（現在）** | **260 / 260** | **198** |

## 3. 證據等級（勿混用）

0. **機械形式證明**：`proof/` 套件（`proof_enabled = true`）的 16 條契約，由 `moon prove`
   降階為 WhyML 後交 Why3 + Z3/CVC5 消解（`Summary: 1 of 1 packages proved`）。
   這是本專案**唯一**的機器檢查證明層；其 trusted surface 為 Why3 數學整數語義（無溢位模型）。

1. **精確算術證書**：`RQ`（BigInt 分子分母）、Sturm、SOS/PSD、LLL、耦合、比較原理、第二動差、轉移原理片段。
   這些沒有浮點誤差，但仍是「執行檢查」而非機器形式化證明。
2. **對外舍入區間證書**：`DIv12` + `rq_in_iv12`。健全性依賴 IEEE‑754 正確捨入這條**假設**（未以 Lean/Coq 檢查）。
3. **可判定枚舉證書**：k‑歸納／BMC／模型測試／CEGIS。有限狀態完備；超出預算回報 `unknown`，不冒充證明。

## 4. U1–U6 現況（第十四輪之後）

| 編號 | 問題 | 狀態 | 殘留 |
|---|---|---|---|
| U1 | 非線性實數量詞消去（CAD） | **局部打通** | `sylvester_matrix14`／`resultant14`／`discriminant14` 精確判定共同根與重根（Bézout + Sturm 交叉核對）；一般柱狀分解與代數數算術未做 |
| U2 | 連續時間 dL | **局部打通** | `derive_invariant14` 自動推導不變量並交 M5 的 `sos_verify`；DL79 盒模態雙端驗收；ODE 流語義未形式化，模板限二次型 |
| U3 | 浮點形式化 | **局部（第 13 輪）** | 整數中點／誤差界已由 Z3 證明；IEEE‑754 正確捨入未形式化 |
| U4 | 依賴結構自動生成 | **打通** | 由讀／寫效應自動推導 RAW/WAR/WAW + 迴圈攜帶邊、三色 DFS 找環、精確有理抽象解譯；不解析 MoonBit 原始碼 |
| U5 | 完整超實數域 `*ℝ` | **取代** | 以 `ℚ[ε]/(εᵏ)` 承載非標準分析的計算內容（冪零無窮小、ε-求導、轉移原理有限形式）；`ε` 不可逆 ⇒ 模型內無無窮大 |
| U6 | SOS 搜尋端（SDP） | **打通（小規模）** | 原對偶牛頓路徑跟隨 + 精確 LDLᵀ + Gram 搜尋並交 `rq_psd12`／`sos_verify12` 重驗；非完整 SDP 求解器 |

逐條原文與理由見 `report14.md` §3、§5。

## 5. 重現

```bash
export PATH="$HOME/.moon/bin:$PATH"
git submodule update --init --recursive
moon update
moon check --deny-warn
moon fmt && moon info
moon run tools                      # 重建 docs/requirements.md、docs/functions.md
moon run cli -- suite               # 260 / 260
moon run cli -- round12             # 13 條方法憑證
moon run cli -- report12 > report12.md
moon run cli -- report > report.md && cp report.md docs/auto_report.md
moon test --target all              # 198 × 4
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
