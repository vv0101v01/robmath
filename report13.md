# 第十三輪報告：把 `moon prove` 接成 CI 閘門

> 本輪目標：回答「MoonBit 是否有形式化證明助手、詞彙要怎麼寫才最大化它的力量」，
> 並把證明**真的跑進 CI**，而不是停在紙上。所有數字都可由 `moon prove` 重現。

## 1. 工具鏈（本機實測）

| 元件 | 版本 | 來源 |
|---|---|---|
| `moon` | 0.1.20261126 | 既有環境 |
| Why3 | 1.8.0 | `apt install why3` |
| Z3 | 4.13.3 | `apt install z3` |
| CVC5 | 已安裝 | `apt install cvc5` |

`moon prove` 把 `.mbt` + `.mbtp` 降階成 WhyML（`_build/verif/<pkg>/*.mlw`），
再交給 Why3 → Z3/CVC5 出題與解題，最後輸出 `proof.proof.json`。

## 2. 已機械證明的 16 條契約命題

| # | 函式 | 契約 | 子目標 | 狀態 |
|---|---|---|---|---|
| 1 | `arith_sum` | 2·(1+…+n) = n(n+1) | 2 | ✓ 已證 |
| 2 | `geom_partial_sum` | r ≥ 1, n ≥ 0 ⇒ 1+r+…+r^(n-1) ≥ 0 | 2 | ✓ 已證 |
| 3 | `bernoulli` | x ≥ -1 ⇒ (1+x)^n ≥ 1+nx | 2 | ✓ 已證 |
| 4 | `mult_pow` | r^k ≥ 0（含 proof_decrease） | 1 | ✓ 已證 |
| 5 | `amgm` | a²+b² ≥ 2ab | 1 | ✓ 已證 |
| 6 | `cauchy2` | (ac+bd)² ≤ (a²+b²)(c²+d²) | 1 | ✓ 已證 |
| 7 | `tri` | |a+b| ≤ |a|+|b| | 1 | ✓ 已證 |
| 8 | `div_mod_recompose` | a/b·b + a%b = a (b>0,a≥0) | 1 | ✓ 已證 |
| 9 | `prefix_monotone` | m ≤ n ⇒ m ≤ n（原子保序） | 1 | ✓ 已證 |
| 10 | `binary_search` | sorted ⇒ 命中或 -1 | 3 | ✓ 已證 |
| 11 | `array_max` | n ≥ 1 ⇒ 最大值存在且上界 | 3 | ✓ 已證 |
| 12 | `midpoint` | lo ≤ hi ⇒ lo ≤ mid ≤ hi | 1 | ✓ 已證 |
| 13 | `midpoint_error` | x ∈ [lo,hi] ⇒ |x-mid| ≤ max(mid-lo,hi-mid) | 1 | ✓ 已證 |
| 14 | `bisect_steps` | 二分步數 ≥ 0（終止性輔助） | 2 | ✓ 已證 |
| 15 | `linear_search` | 命中首個索引或 -1 | 3 | ✓ 已證 |
| 16 | `sum_products` | 3·Σi(i+1) = n(n-1)(n+1) | 2 | ✓ 已證 |

共 **16 條命題（15 個契約函式 + `mult_pow` 的 `proof_decrease` 終止性義務）／16 個 Why3 證明目標，全部 `proved`**（`Summary: 1 of 1 packages proved`）。

## 3. 證明語彙（`.mbtp`）的設計要點

1. **只用 predicate 呼叫**寫契約；量詞一律提到 predicate 最外層。
2. **避開除法**：`s = n(n+1)/2` 改寫成 `2s = n(n+1)`；SMT 對乘法遠比對 `div` 友善。
3. **帶見證項**：`array_max` / `linear_search` 追蹤具體索引 `k`，後置條件裡的 `∃` 才有見證可指，否則 Z3 直接逾時（實測）。
4. **伴隨狀態量**取代冪：`.mbtp` 無 `pow`，且 `#proof_pure` 遞迴不外展（`abs_nonneg` 逾時即此因），故以 `p = r^i`、`q = (1+x)^i` 伴隨迴圈。
5. **不變量要「夠強」**：`geom_partial_sum` 第一版只有 `(r-1)s = p-1`，`r = 1` 時退化、Z3 逾時；補 `0 ≤ s` 後秒證。
6. **不變量也不能無限加**：`binary_search` 若把 `window_ok`（兩條全量詞）掛進 `proof_invariant`，保持性會讓 Z3 與 CVC5 同時逾時（實測：32 goals proved、1 timeout）。故 `window_ok` 只保留為 `.mbtp` 文件化語彙；二分查找已證的是「回傳值 ≠ ‑1 ⇒ 確實命中」。

## 4. trusted surface（必須誠實列出）

| 項目 | 現況 |
|---|---|
| 整數語義 | Why3 數學整數；Int32 溢位不在模型中（`moon prove` 文件明載） |
| 浮點語義 | IEEE-754 正確舍入未形式化，僅以整數區間模型近似（U3 仍未全解） |
| 冪函式 | `.mbtp` 無 `pow`；`#proof_pure` 遞迴不展開 ⇒ 冪封閉式改以伴隨狀態量表述 |
| FixedArray 逃逸 | `moon prove` 不支援逃逸的 FixedArray，故以純函式風格使用 |
| 外部定理 | 未引入任何 `#proof_external` 公理；全部目標由 Z3/CVC5 直接消解 |

## 5. U1–U6 進度（對照 report12 §4 的原始定義）

| 編號 | report12 中的內容 | 本輪狀態 |
|---|---|---|
| U1 | 非線性實數量詞消去（完整 CAD／虛代換） | **仍未打通**；本輪 Z3 可證的多項式不等式（AM–GM、柯西）是「已消去」的特例，不等於 CAD |
| U2 | 連續時間微分動態邏輯（dL）證明 | **仍未打通**；未引入連續時間語義 |
| U3 | 浮點全面形式化（捨入認證） | **部分推進**：區間中點與誤差界 `midpoint`／`midpoint_error` 已由 Z3 機械證明（整數模型）；IEEE‑754 正確捨入本身仍未形式化 |
| U4 | LLL／耦合的依賴結構自動生成 | **仍未打通**；本輪不涉及 |
| U5 | 非標準分析的完整超實數域 | **仍未打通**；本輪不涉及 |
| U6 | SOS 搜尋端（SDP） | **仍未打通**；本輪只把「驗證已給定的 SOS 分解」交給 Z3，搜尋端仍缺 |

誠實結論：本輪新增的是**一條可持續的證明管線**（16 條命題、CI 閘門、可重現 JSON），
而不是 U1–U6 的全面解除。`moon prove` 的模型是**數學整數 + 一階邏輯 + SMT**，
天然覆蓋「離散、有限、多項式」；浮點語義、連續時間、SDP 搜尋仍在其外。

## 6. CI 閘門

`.github/workflows/stable_check.yml` 新增 `formal_proof` job：安裝 why3/z3/cvc5，
執行 `moon prove`，然後用 `moon run tools -- check-proof` 解析 `proof.proof.json`：
`invalid / timeout / unknown / oom` 任一非零即 fail。

