# 第十七輪施工說明（handoff）

> 本檔記錄本輪**實際做了什麼、怎麼驗、改了哪些舊檔**，方便下一個人接續。
> 語言：專案內文件一律繁體中文；程式碼區塊為 MoonBit。

## 0. 環境（2026-12-07 實測）

| 項目 | 版本／值 |
|---|---|
| 工具鏈 | `moon 0.1.20261126 (ccd306a)`、`moonc v1.0.0-rc1+3c0520448`（2026-11-26）、`moonrun 0.1.20261126` |
| 安裝 | `curl -fsSL https://cli.moonbitlang.com/install/unix.sh \| bash`（裝到 `~/.moon`） |
| 依賴 | `moonbitlang/x@0.5.10`、子模組 `vv0101v01/rob`（`RoB/`，commit `b07dcb8`） |
| 指令 | `moon update` → `moon check --deny-warn` → `moon run cli -- round17` → `moon test --target wasm` |

工具鏈狀態：**MoonBit 1.0 RC**。編譯器已凍結（只修 bug），正式 1.0 目標 2027-02-18。
最新語法重點（本輪實際驗證相容）：

- `#derive(...)` 用 `#[...]` 屬性而非 `derive(...)` 尾註（`moon fmt` 會自動改寫）。
- `Int`/`UInt` 名稱已改為 `Int32`/`UInt32`（舊名仍可編譯）；本輪新碼全部用 `Int32`。
- `impl` 不再隱式提升為方法，需顯式 `extend`／`impl`；本輪只用 `pub fn T::m(...)` 形式。
- `match` 的 `if` 守衛（pattern guard）、`guard`/`guard!` 區分窮盡性檢查。
- `moon fix` 可自動修 pending deprecation；本輪對 repo 跑過，**無需修正**。

## 1. 新增檔案

| 檔案 | 行數 | 內容 |
|---|---|---|
| `mbt/r_cont17.mbt` | ~700 | 名詞 152–154 的型別、場、積分器與 8 條憑證 |
| `mbt/r_report17.mbt` | ~180 | `table_terms17`／`table_qwen17`／`render_report17` |
| `mbt/r_round17_wbtest.mbt` | ~180 | 10 條白箱測試（含 4 條負向斷言） |
| `docs/qwen35_0_8b_decomposition.md` | — | 參數分解的可核對表（來源：config.json + safetensors 形狀） |
| `report17.md` | — | `moon run cli -- report17` 的產物（自動生成，勿手改） |

## 2. 修改的舊檔（全部必要）

| 檔案 | 改動 | 原因 |
|---|---|---|
| `mbt/r_suite.mbt` | `extension_items` 加 `round17_examples(rf, binding)` | 新案例要進定理套件（274 → 282） |
| `cli/main.mbt` | 新增 `round17`、`report17` 子命令 | CLI 入口 |
| `tools/requirements_data.mbt` | 追加 152–154 三列 | 名詞表由 `moon run tools` 自動生成（151 → 154） |
| `mbt/r_requirements.mbt`、`docs/requirements.md` | **自動生成**（`moon run tools -- requirements`） | 同上 |
| `docs/functions.md` | **自動生成**（`moon run tools -- functions`，1610 → 1648 個公開函式） | 同上 |
| `mbt/*_wbtest.mbt`（12、13、14、15、16、6、suite） | 套件總數 `274 → 282`、名詞數 `151 → 154` | 這些測試硬斷言總數；不改就紅燈 |

## 3. 三條名詞與八條憑證

| 名詞 | 憑證 | 量到的東西 |
|---|---|---|
| 152 連續深度 | `CT152` | 平滑場 RK4 自收斂比 10.510/20.905（觀測階數 4.39）；階梯場 Euler(h=1) 誤差比 2.042/2.070（1 階） |
| | `LAYER152` | κ=0 時 `f(x,k)` 與第 k 層漂移**逐位相等**（差 = 0）；κ=5 時跨層散度 0.040992 ≤ γ·max|Δb| = 0.060 |
| | `SEMI152` | 帶起始時刻的半群拼接差 0；錯用起始時刻的對照差 0.213666 |
| | `CONTR152` | ‖Φ(x)−Φ(y)‖ 0.089443 → 0.058562；Lipschitz 上界 0.198405 < 1 |
| 153 權重佔用 | `CFL153` | λmax = 2.164499；h=1/λmax 收斂（2.358 → 0），h=2.5/λmax 發散（→ 12.666） |
| | `MASS153` | 文字塔+MTP 772,845,888 ＋ 視覺塔 100,592,896 = 873,438,784（逐位等於官方）；Σmass = 1 |
| 154 不動點 | `BASIN154` | 12 個隨機點壓縮比最大 0.941049 < 1（E4 半徑球不變） |
| | `BIND154` | `BoundToSource`／`StaleHash`／`UnverifiedCache` 三態與「是否宣稱 E4」一致；殘差 0 |

## 4. 測試與對帳（實測輸出）

```
moon check --deny-warn      → 0 警告 0 錯誤
moon test --target wasm     → Total tests: 315, passed: 315, failed: 0
moon run cli -- suite       → 定理套件：282 / 282（實測 15.305 s）
moon run cli -- round17     → 8/8 PASS
moon run tools -- requirements → 154 條需求
moon run tools -- functions    → 1648 個公開函式
```

## 5. 與既有 01–151 的關係

- **不動**既有名詞與案例；只把新案例**追加**到套件（`extension_items` 的尾端）。
- 名詞 04「連續流演化」與 118「連續時間流軌跡」是本輪的鄰居：04 給仿射流的解析半群，
  118 給 RK4 與矩陣指數，152 給的是**離散層堆疊 = Euler(h=1)** 這個更強的對應，
  以及「階梯場只剩一階、平滑場才恢復高階」的代價。三者互補，沒有覆蓋。
- 名詞 144「解析度不變算子」的 `(A/n)ⁿ → e^A` 支撐了 153 的 CFL 論證（顯式 Euler 的
  穩定性門檻），兩者的數值見證可互相對照。

## 5.5 攻法 A（名詞 155，`mbt/r_adapt17.mbt`）

| 憑證 | 量到的東西 |
|---|---|
| `ADAPT155` | `e0=2`：靜態 68 步／算力 58.14 → 自適應 12 步／9.41（≥3.9×／4.5×）；尾段 1e−3→1e−9：54 → 8 步 |
| `BASIN155` | 三種分配 `q_max` 0.7725／0.6857／0.8425 全 < 1（不變球 ⇒ 吸引域 (0,∞)）；200 起點全收斂；動態逐點不劣化（β=2） |
| `ROUTE155` | `prove` 份額 0.067→0.900（×13.4）、`z3` 0.705→0.016（−97.8%） |
| `ANTI155` | 反置分配 110 步 vs 自適應 19 步（慢 5.79×）⇒ 加速來自方向 |
| `LEASE155` | 27 帶佔用場：`ρ(J)` 0.9503→0.0825、`λmax` 2.1645→1.1481、每十倍誤差 45.2→0.9 步；`h=1.5` 時原始分配 ρ=2.251 發散、租借 0.7902 |
| `BALL155` | R=1／R=100 走 40 步，範數比 0.0228／0.0000 ≤ ρ ⇒ 同一個球不變 |
| `LINK155` | 04 半群差 0；108 OU-EM 偏差比 2.03（O(h)）；116 直線/P-D 偏差 0；118 RK4 比值 15.98/16.00 |

模型誠實註記：`z3 0.45→0.97`、`prove 0.96→0.12` 等是**選定的替代模型**（寫在 `ct17_tools17()` 裡，可改）；
本輪未實測真實 Z3／Why3 耗時。β=1 的純貪心會劣化靜態 +0.0015，故取 β=2（見 `ct17_beta17`）。

## 6. 下一步（未做）

1. 把 `ct17_field` 的隨機權重換成**真實 Qwen3.5-0.8B 的層權重投影**（例如隨機取 16 維子空間），
   量測真實模型的層—時間階數；需要先寫 safetensors 讀取器（BF16 → Double）。
2. GDN 的選擇性衰減 `S_t = α_t S_{t−1} + β_t k_t v_tᵀ` 本身就是**連續時間的狀態方程**，
   值得獨立成名詞 155；目前只計入參數量。
3. `ct17_project_step` 的 λ 縮放（`1 + 4·mass`）是選定的；若要用真實量測的
   各工具耗時（`r_timer.mbt` 的 `Timer16`）替換，CFL 門檻會變成可校準的實測值。
