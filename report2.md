# Report 2 — 名詞 15–30：由數學結構、計算機抽象與計算推論導出的定理與算法

> **第九輪審計更正：** 本文件保留當時結果；下文「全部解除」「精確／健全證書」等字樣不能解讀為一般性或浮點舍入認證。各項仍有的前提、限制和修正請以 [report9.md](report9.md) 為準。

> 承接 `README.md`（名詞 1–15）。本篇只處理 **15–30** 這 16 個名詞，但對每個名詞都做三層工作：
> **(A) 用數學結構寫成計算機定義 → (B) 從計算機抽象導出定理 → (C) 從計算/推論參透出新算法**。
>
> **驗收狀態（全部可重跑）**
> | 檢查 | 結果 |
> |---|---|
> | `moon check --deny-warn` | **0 警告 0 錯誤** |
> | `moon test` | **49 / 49 通過** |
> | 定理套件 `cli suite` | **96 / 96**（原 80 + 新增 16 條擴充定理） |
> | `cli bb5` | S(5)=47,176,870、Σ(5)=4,098（實跑） |
> | 覆蓋率（robmath 非測試碼 9,292 行） | 410 行未覆蓋 ≈ **95.6%** |
> | 工具鏈 | `moon 0.1.20261126` / `moonc v1.0.0-rc1+3c0520448` |
>
> 新增程式：`mbt/r_info2.mbt`（436 行）、`r_lyap2.mbt`（904）、`r_cbf2.mbt`（434）、
> `r_hinf2.mbt`（348）、`r_temporal2.mbt`（651）＝ **2,773 行**；全部核心語義呼叫 RoB `@rt`。

---

## 0. 一頁總覽：16 個名詞 × 定理 × 新算法

| # | 名詞 | 計算機定義（核心函式） | 導出的定理 | 導出的算法 |
|---|---|---|---|---|
| 16 | KL 散度互資訊 | `kl_vs_mi` → `@rt.kl_divergence` | **KL1** `D_KL(P_XY‖P_X⊗P_Y)=I(X;Y)`（差 2.2e−16）；非對稱（差 1.319）、三角不等式反例 8/64 | 以「雙實作差值」判斷資訊量是否一致 |
| 17 | 條件互資訊 I(X;Y\|Z) | `SumEv::cond_mutual_info` + `@rt.cond_mutual_info` | **CMI1** 鏈式 `I(X;Y\|Z)=I(X;YZ)−I(X;Z)`（殘差 0）；**CMI2** `I(X;Y\|Z)` 可大可小於 `I(X;Y)`（51↑/9↓） | 條件化「資訊增益」判準（比互資訊更細） |
| 18 | 多變量交互資訊 | `SumEv::multivar_interaction`（容斥）＋`total_correlation` | **MIX1** XOR ⇒ −1 bit（可負）；**MIX2** 獨立 ⇒ 0；**MIX3** 排列對稱；**MIX4** `I(X;Y;Z)=I(X;Y)−I(X;Y\|Z)` | `interaction_greedy_select`：以交互資訊最小化的貪心特徵選擇 |
| 19 | 控制李雅普諾夫 CLF | `clf_decompose`、`clf_sontag_control`、`@rt.lyap_quad` | **CLF1** Sontag 律的恆等式 `V̇=−λV−√(a²+‖b‖⁴)`（殘差 1e−12）；**CLF2** Lyapunov 定理（Hurwitz⟺P≻0）；**CLF3** 取樣臨界週期 h\*=0.2048 | Sontag 閉式控制器；`clf_closed_loop` 降階模擬 |
| 20 | 向量李雅普諾夫 VLF | `vlf_comparison_bound`、`mat_exp`（縮放平方法） | **VLF1** Metzler ⇒ `e^{Wt}≥0`；**VLF2** 比較界 100 軌跡不被擾動破壞；**VLF3** 任一 c≥0 加權和仍衰減 | 去中心化穩定判準：局部 `V_i` 下降 ⇒ 全域 |
| 21 | 多李雅普諾夫 MLF | `SwitchedLyap::simulate`（min-switching）、`lyap_solve_ct` | **MLF1** 模式內衰減；**MLF2** min-switching 單步增量 ≤ 0；**MLF3** 凸包穿越虛軸（最大實部 49.9）⇒ 無 CQLF 但 MLF 存在 | min-switching 控制律（626 次切換仍單調） |
| 22 | 零級 CBF | `@rt.cbf_eval_ball/lie_f/lie_g/class_k/qp_project`、`zocbf_filter` | **CB1** QP 閉式投影：`ψ≥0` 恆成立、不干預 1053 例、修正 947 例皆恰推到 ψ=0 | 最小範數安全濾波（CBF-QP） |
| 23 | 指數 CBF | `theorem_ecbf`（h 的解析解） | **CB3** 閉環精確解 `h(t)=(h₀+(ḣ₀+ωh₀)t)e^{−ωt}`，數值–解析最大偏差 7.9e−5 | 以「指數收斂率」而非「單調」設計安全層 |
| 24 | 高階 CBF | `hocbf_u_max`、`theorem_hocbf` | **CB4** 線性 α ⇒ HOCBF ≡ ECBF(k₁+k₂, k₁k₂)（差 3e−9）；**CB5** k₃↑ ⇒ h(T)↑（貼邊可調） | 相對階 m 的 admissible 控制上界遞推式 |
| 25 | H∞ 次優 | `@rt.hinf_norm_sweep`、`solve_dare` | **H1** `‖G‖∞=2.000000=|cb|/a`（ω=0 峰值）；**H2** BRL 1 階解析解；**H3** 可行域 `[‖G‖∞,∞)` | 頻率掃描 + BRL 雙路徑交叉驗證 |
| 26 | 迴圈變換 | `loop_transform_shift` | **LT1** `‖γM‖=γ‖M‖`（6×5 組，差 1e−15）；**LT2** 穩定判定在 γ 縮放下不變 | 把 γ 從「未知」變成「通道座標」 |
| 27 | 非線性 L₂ 小增益 | `l2_interconnect_gain`、`@rt.small_gain_verify` | **SG1** γ₁γ₂<1 ⇒ 壓縮（實測 0.151/0.268/0.451 ≤ 界）；**SG2** γ₁γ₂>1 ⇒ 發散（inf） | 定點迭代求互連訊號（不需線性化） |
| 28 | LTL | `Ltl`、`ltl_eval_at` | **LTL1** 與 CTL 全稱片段一致 21/21 | 有界視域（fuel）求值，與 STL 對齊 |
| 29 | CTL | `Ctl`、`ctl_sat`、`ctl_sat_forall`、`pre_∃/pre_∀` | **CTL1** `AG EF p` 為真但 `G F p` 為假 ⇒ CTL ⊄ LTL；`E X p` 真 / `A X p` 假 | 標記算法：lfp（EF/EU）+ gfp（AG）+ pre_∀（AF/AU） |
| 30 | STL | `@rt.stl_eval_formula`、`stl_tolerance` | **STL1** 布林一致 6/6、組合律殘差 0；**STL2** `ε*=ρ`（平移不變） | **新算法**：`ε*` = 最大可容忍擾動 = 安全裕度 |

---

## 1. 名詞 16–18：資訊度量（KL / 條件互資訊 / 交互資訊）

### 1.1 計算機定義（數學結構 → 程式）

三者共用一個骨架「**子集熵向量** `SumEv.h[mask] = H(X_mask)`」：
一旦把熵向量化，`I(X;Y|Z)`、`I(X₁;X₂;X₃)` 都變成**整數索引的加減**，定理即可**列舉驗證**。

| 名詞 | 結構 | RoB 呼叫 |
|---|---|---|
| KL | `@rt.Dist`（機率向量）、`@rt.JointDist`（聯合分布） | `dist_new`、`joint_marginal_x/y`、`kl_divergence`、`mutual_info` |
| 條件互資訊 | `SumEv`（2ⁿ 遮罩表）+ RoB `JointDist3D` | `cond_mutual_info`、`cond_entropy` |
| 交互資訊 | `SumEv` + 容斥展開 | `entropy`（遮罩查表） |

### 1.2 定理（從計算機抽象導出）

**KL1｜`D_KL(P_XY ‖ P_X⊗P_Y) = I(X;Y)`**
計算機上的「證明」＝兩條完全獨立的程式路徑給出同一個數：
* 左邊：`joint.probs` 攤平 → `Dist`；`P_X⊗P_Y` 由邊際外積造 `Dist`；交 `@rt.kl_divergence`；
* 右邊：`@rt.mutual_info(joint)`。
實測 `kl=0.2927744539878083`、`mi=0.2927744539878081`、**gap = 2.2e−16**（機器精度）。

**KL 的三個「反直覺」性質（同一支程式一起證）**：非負（min=0）、**不對稱**（`D(P‖Q)−D(Q‖P)` 最大 1.319）、
**三角不等式失效**（64 個三元組中 8 個反例）⇒ KL **不是距離**，這是「用散度做度量學習」時必須先承認的事實。

**CMI1／CMI2｜條件互資訊的兩條恆等式與一個「無序性」**
* `I(X;Y|Z) = I(X;YZ) − I(X;Z)`（鏈式）：60 組隨機 3 變數分布，殘差 **0.000000000**；
* `I(X;Y|Z) = H(X|Z) − H(X|YZ)`：同樣殘差 **0**；
* **無序性**：`I(X;Y|Z)` 比 `I(X;Y)` 大的有 **51** 例、小的有 **9** 例 ⇒
  「條件化」既可能**增加**也可能**減少**互資訊（解釋了 Simpson 悖論的資訊版本）。

**MIX1–MIX4｜多變量交互資訊（McGill 容斥定義）**
```text
I(X₁;…;Xₙ) = Σ_{∅≠S⊆[n]} (−1)^{|S|+1} H(X_S)
```
* **MIX1**：XOR 型分布（3 變數、4 原子）⇒ `I = −1.000000`（**負值 = 冗餘**）；
* **MIX2**：獨立 3 變數 ⇒ `I = 0.000000000`；
* **MIX3**：6 種排列的差 = **0**（定義良定）；
* **MIX4**：`I(X;Y;Z) = I(X;Y) − I(X;Y|Z)`，且 `Σ H(X_i) = H(全部) + 總相關`，兩條殘差皆 **0**。

> **這裡特別區分兩個常被混用的量**：交互資訊（可負）與總相關 `ΣH−H`（恆非負）。
> XOR 下兩者分別是 **−1** 與 **+1**，程式同時算出、表格同時列出，避免「名詞漂移」。

### 1.3 算法（從計算推論出來）

`SumEv::interaction_greedy_select`：把 `I(X_i ; 已選集合)` 當作**冗餘成本**做貪心最小化，
得到「低冗餘、高熵」的特徵排序（實測選出 `[1,4,2]`、總冗餘 0.2009）。
> 這不是事先設計的演算法，而是**從 MIX 的容斥結構看出**「交互資訊＝冗餘」後自然推出的做法。

---

## 2. 名詞 19–21：李雅普諾夫家族（CLF / VLF / MLF）

### 2.1 三個名詞的結構關係

```text
   標量 V(x)=xᵀPx ──(取分量)──▶ VLF V=(V₁,…,V_k) ──(比較原理)──▶ 標量界 ‖V(t)‖≤‖e^{Wt}‖‖V₀‖
        │
        └─(依模式切換)──▶ MLF V_σ = xᵀP_σx ──(min-switching)──▶ 公共 Lyapunov V=min_i V_i
```

| 名詞 | 新寫的函式 | RoB 呼叫 |
|---|---|---|
| 19 CLF | `lyap_solve_ct`、`lyap_residual`、`clf_decompose`、`clf_sontag_control`、`clf_closed_loop` | `lyap_quad`、`lyap_dot_quad`、`lyap_posdef_cholesky`、`mat_*`、`vec_dot` |
| 20 VLF | `mat_exp`、`ln_positive`、`vlf_comparison_bound` | `mat_mul`、`mat_vec_mul`、`vec_norm2` |
| 21 MLF | `SwitchedLyap::{new,values,simulate}` | `lyap_quad`、`lyap_dot_quad`、`lyap_posdef_cholesky`、`solve_dare` |

### 2.2 定理

**CLF1｜Sontag 通用公式的恆等式（不是「大概下降」，而是精確等式）**
```text
a = L_f V + λV,  b = L_g Vᵀ,  u = −(a + √(a²+‖b‖⁴))/‖b‖² · b
⇒  V̇ = a + bᵀu = −λV − √(a²+‖b‖⁴)  ≤ 0
```
60 組隨機 `(x, f, G)` 上，`V̇` 與右式的**最大偏差 0.000000000**，且 `max V̇ = −0.3436 < 0`。
> 這個定理在實作時抓出一個真 bug：一開始忘了減 `λV`，殘差正好是 `λV`（1.0）。
> 「把定理寫成斷言」的好處就是：公式抄錯會**立刻**被數字抓到。

**CLF2｜Lyapunov 定理（可執行的版本）**：三個 2×2 系統 → `Hurwitz: P≻0`、
`虛軸 ±j: 無解/非正定`、`不穩定: 無解/非正定`（殘差 2.5e−15）。
配合 `lyap_solve_ct`（Kronecker 展平 `I⊗Aᵀ + Aᵀ⊗I` 直接求解）取代「猜 P」。

**CLF3｜取樣保持的臨界週期（由計算導出的新定理）**
連續時間 `V̇<0` 不代表離散實現仍下降。系統 `ẋ=[[0,1],[1,0]]x+[0,1]ᵀu`，ZOH 控制器：
| 取樣週期 h | 0.01 | 0.05 | 0.1 | **0.2048** | 0.4 |
|---|---|---|---|---|---|
| 最大單步 ΔV | < 0 | < 0 | < 0 | **> 0（首次上升）** | > 0 |

⇒ **h\* = 0.2048**（h ≤ 0.1024 保證單調；h ≥ h\* 失效）。
「連續 CLF 保證不能無條件離散實現」變成一個**可量測的數**，可直接當取樣率設計準則。

**VLF1–VLF3｜比較原理的成立條件**
* **VLF1**：`W` 為 Metzler（非對角元 ≥0）⇒ `min(e^{Wt}) = 0.096733093 ≥ 0`
  （這是「不等式可以乘過去」的代數根）；
* **VLF2**：100 條含負向擾動的軌跡，`V_i(t) ≤ (e^{Wt}V₀)_i` 的最大違反 = **−1.37e−4（即從未違反）**；
* **VLF3**：`c=(1,1),(2,0.5),(0.3,3)` 三組加權和全部單調衰減 ⇒ **局部穩定 ⇒ 全域穩定**
  （去中心化控制的正當性來源）。

**MLF1–MLF3｜min-switching 與「MLF 嚴格強於 CQLF」**
* **MLF1**：`A₁=[[−0.1,100],[0,−0.1]]`、`A₂=[[−0.1,0],[100,−0.1]]`，各自解 Lyapunov 方程得 `P_i≻0`；
* **MLF2**：min-switching 2000 步、切換 626 次，**最大單步增量 −0.00169 ≤ 0**，`V` 由 1,219,763 降到 517,265；
* **MLF3**：凸包 `λA₁+(1−λ)A₂` 在 `λ*=0.001` 起最大實部特徵值達 **49.9 ≥ 0**
  ⇒ 依 Liberzon 必要條件**不存在**共同二次 Lyapunov 函數；
  而 400 個隨機 `P` 的命中數 = **0**，形成交叉印證。
> 這就是「從計算中參透」：**同一組系統，單一 Lyapunov 函數必然失敗，但切換式的可以成功**。

### 2.3 算法

| 算法 | 來源 | 說明 |
|---|---|---|
| `lyap_solve_ct` | Lyapunov 定理的代數化 | Kronecker 展平 → 一次 `mat_inv` 求解，取代迭代猜測 |
| `mat_exp` | 比較原理需要 `e^{Wt}` | 縮放平方法（Taylor 12 階 + k 次平方），殘差 1e−15 級 |
| `clf_closed_loop` | CLF1 的推論 | Sontag 律 + 前向 Euler，直接量測經驗收斂率 |
| min-switching | MLF 結構 | 每步 `argmin_i V_i`，不需事先指定駐留時間 |

---

## 3. 名詞 22–24：控制屏障函數（零級 / 指數 / 高階）

### 3.1 結構：同一個條件的三種「時間預算」

```text
ZOCBF : ψ̇₁ + α₁(ψ₁) ≥ 0           相對階 1、α 線性 ⇒ h 不變（但只保證「不惡化」）
ECBF  : ψ̈  + k₁ψ̇ + k₂ψ ≥ 0        相對階 2、固定特徵多項式 ⇒ h 指數不變（有收斂率）
HOCBF : ψ_{i+1} = ψ̇_i + α_i(ψ_i)    任意相對階、任意 class-K ⇒ 統一兩者
```

| 名詞 | 新函式 | RoB 呼叫 |
|---|---|---|
| 22 | `zocbf_filter`、`theorem_zocbf` | `cbf_eval_ball`、`cbf_lie_f`、`cbf_lie_g`、`cbf_class_k`、`cbf_qp_project` |
| 23 | `theorem_ecbf` | （解析 + `hocbf_u_max` 的線性特例） |
| 24 | `hocbf_u_max`、`small_h_u`、`theorem_hocbf` | — |

### 3.2 定理

**CB1｜CBF-QP 的閉式解是「剛剛好」的**
`min ½‖u−u_nom‖² s.t. L_f h + L_g h·u + α(h) ≥ 0` 的解 2000 組隨機驗證：
* `ψ ≥ −1e−12`（**永不放寬安全**），實測 `min ψ = 0.000000000`；
* 原本就安全（`ψ₀ ≥ 0`）的 **1053 例**中 `u_safe = u_nom`（**不干預**）；
* 需要修正的 **947 例**全部被推到 `ψ = 0`（**最小修正**，最大偏差 1e−12）。

**CB2｜α 是「性能 ↔ 保證」旋鈕，不是「越大越保守」**
在邊界層 `h ∈ (0,0.1)` 的固定網格上，平均修正量隨 α **單調遞減**：

| α | 0.5 | 1.0 | 2.0 | 4.0 | 8.0 |
|---|---|---|---|---|---|
| 平均 ‖u_safe − u_nom‖ | 0.570 | 0.563 | 0.552 | 0.528 | **0.481** |

> α↑ ⇒ 約束 `ḣ ≥ −α(h)` 右側更負 ⇒ 更寬鬆 ⇒ 干預更少；但保證 `h(t) ≥ h(0)e^{−αt}` 卻更強。
> 「保守」與「性能」在這裡方向一致，是初學者最常搞反的一條。

**CB3｜ECBF 的閉環有精確解析解**
`ẍ=u`、`h=x_max−x₁`，`k₁=2ω, k₂=ω²`（臨界阻尼），約束活躍時閉環為線性
`ẍ + 2ωẋ + ω²(x−x_max)=0` ⇒
```text
h(t) = ( h₀ + (ḣ₀ + ωh₀)·t ) · e^{−ωt}
```
1 萬步積分（dt=1e−4）與解析解在 5 個時刻的**最大偏差 7.9e−5**，`min h = 0.338 ≥ 0`。
⇒ 「指數不變性」不是模擬觀察，而是**可與公式對帳的等式**。

**CB4｜線性 HOCBF ≡ 特定 ECBF（兩派理論其實是同一條）**
線性 `α₁(s)=k₁s`、`α₂(s)=k₂s` ⇒ `ψ₂ = ψ̈ + (k₁+k₂)ψ̇ + k₁k₂ψ`，
而 `s²+(k₁+k₂)s+k₁k₂ = (s+k₁)(s+k₂)`。故 admissible 上界
`u ≤ −(k₁+k₂)x₂ + k₁k₂h` 與 `ECBF(k₁'=k₁+k₂, k₂'=k₁k₂)` **逐點相等**：
500 組隨機狀態，最大差 **3e−9**。
> 進一步：任給 `(k₁',k₂')` 的 ECBF 只有在 `k₁'² ≥ 4k₂'` 時才有實分解 ⇒ **ECBF ⊂ 線性 HOCBF 的閉包**。

**CB5｜非線性 `α₁` 的「貼邊程度」可調且安全不失**
| k₃ | 0 | 5 | 50 |
|---|---|---|---|
| min h | 0.002672 | 0.005032 | **0.018509** |
| h(T) | 0.00266696 | 0.00502320 | **0.01848112** |
| 平均 u | −0.245 | −0.241 | −0.222 |

⇒ `k₃` 越大越「貼近牆」（h 更大、控制更省），且 `min h ≥ 0` 全程成立。

### 3.3 算法（衍生）

* **最小範數安全濾波器**（CB1）：閉式投影，O(dim u) 無需 QP 求解器；
* **相對階 m 的 admissible 上界遞推**（CB4/CB5）：`ψ_{i+1} = ψ̇_i + α_i(ψ_i)` 展開成 `u` 的線性上界；
* **取樣安全檢查**（CLF3 的同型思路）：把 `h` 的解析解當「一步預測器」，判斷某個 `h` 是否安全。

---

## 4. 名詞 25–27：H∞ 次優、迴圈變換、非線性 L₂ 小增益

### 4.1 結構鏈

```text
H∞ 次優: ‖T_zw‖∞ < γ  ⟺  ∃P≻0: AᵀP+PA+γ⁻²PBBᵀP+CᵀC ≺ 0   （BRL）
      │  γ 是「未知常數」→ 難以直接求解
      ▼
迴圈變換: w̃=γ⁻¹w, z̃=γz ⇒ 把 γ 吸收進通道，檢驗變成「歸一化增益 < 1」
      │
      ▼
非線性版: ‖G‖₂‖Δ‖₂ < 1 ⇒ 互連 L₂ 穩定（Banach 壓縮，與 Δ 的形式無關）
```

| 名詞 | 新函式 | RoB 呼叫 |
|---|---|---|
| 25 | `theorem_hinf` | `hinf_norm_sweep`、`solve_dare`、`mat_*` |
| 26 | `loop_transform_shift`、`theorem_loop_transform` | `spectral_norm`、`mat_frob_norm` |
| 27 | `l2_interconnect_gain`、`theorem_small_gain` | `small_gain_verify`、`l2_gain_verify`、`vec_norm2` |

### 4.2 定理

**H1–H3｜H∞ 次優的三個等價刻面**
對 1 階系統 `ẋ=−ax+bw, z=cx`（a=1,b=1,c=2）：
* **頻域**：RoB `hinf_norm_sweep` 掃 61 個頻率 ⇒ `‖G‖∞ = 2.000000`，峰值在 **ω = 0**；
* **解析**：`|cb|/a = 2.000000`（差 < 1e−6）；
* **時域**：3 個頻率的正弦能量比與 `|cb|/√(a²+ω²)` 的**最大偏差 1.809%**（含暫態誤差）；
* **BRL**：`−2aP + γ⁻²b²P² + c² = 0` 有正解 ⟺ `γ ≥ |bc|/a`，掃描得最小可行 **γ = 2.0000**
  ⇒ **次優可行域 = [‖G‖∞, ∞)**（γ 不可能小於 H∞ 範數，這是「次優」的定義邊界）。

**LT1–LT2｜迴圈變換只改座標，不改結構**
6 個 2×2 矩陣 × 5 個 γ（0.5…32）：
`‖γM‖_F / ‖M‖_F − γ` 的最大偏差 **0.000000000**，且 `ρ<1` 的判定在所有 γ 下一致
⇒ γ 是「增益座標」，這正是 H∞ 設計中「γ 迭代」可以收斂的代數基礎。

**SG1–SG3｜小增益的臨界性（不是保守假設）**
非線性 `Δ(x) = γ₂(x + 0.05x³)`（單調、全域斜率 ≥ γ₂），定點迭代 400 次：

| (γ₁,γ₂) | γ₁γ₂ | 實測 L₂ 增益 | 理論界 γ₁/(1−γ₁γ₂) | 判定 |
|---|---|---|---|---|
| (0.30,0.50) | 0.15 | 0.151 | 0.353 | ✓ 界成立 |
| (0.50,0.50) | 0.25 | 0.268 | 0.667 | ✓ |
| (0.80,0.40) | 0.32 | 0.451 | 1.176 | ✓ |
| (0.90,1.20) | 1.08 | **inf（發散）** | 無意義 | ✗ 界失效 |
| (1.05,0.98) | 1.03 | **inf（發散）** | 無意義 | ✗ |

⇒ `γ₁γ₂ < 1` 是**臨界**條件：跨過去就從「壓縮」變成「自激」。

### 4.3 算法

* **雙路徑 H∞ 計算**：頻域掃描（RoB 實數同構 + 幂迭代）與 BRL 解析解**互相對帳**；
* **γ 迭代**的合法性由 LT1/LT2 保證（相似變換下穩定結構不變）；
* **無線性化的互連增益量測**：定點迭代求 `w`，直接量 `‖Gw‖/‖d‖`（對非線性 Δ 也適用）。

---

## 5. 名詞 28–30：時態邏輯（LTL / CTL / STL）

### 5.1 三個軸向

| | 時間結構 | 量化 | 值域 | 本層實作 |
|---|---|---|---|---|
| LTL | 線性（單一軌跡） | 隱含全稱 | Boolean | `Ltl` 列舉 + `ltl_eval_at`（有界 fuel） |
| CTL | 分支（樹） | 顯式 E/A | Boolean | `Ctl` 列舉 + `ctl_sat` / `ctl_sat_forall`（lfp/gfp） |
| STL | 連續 + 定量 | 隱含全稱 | **實數 ρ** | RoB `StlFormula` + `stl_eval_formula` |

### 5.2 定理

**LTL1（LTL ⊆ CTL 的全稱片段）**：7 個 LTL 公式 × 3 個起始狀態 = **21/21 一致**
（含 `G p`、`F p`、`G F p`、`p U p`、`G p ∨ F p`、`X p ∧ F p`、`¬G p`）。

**CTL1（CTL ⊄ LTL）**：在 `0→{1,2}, 1→1, 2→{2,1}`（p 只在狀態 1）上
* `AG EF p` 從狀態 0 **成立**（無論怎麼走，都可再回到 p）；
* `G F p` 在軌跡 `0,2,2,2,…` 上 **不成立**；
* 且 `E X p` 真 / `A X p` 假（分支量化的本質）
⇒ `AG EF p` 不是任何 LTL 公式能表達 ⇒ **CTL 嚴格強於 LTL 的全稱片段**。

**STL1（ρ 是 Boolean 的可微嵌入）**：6 個 STL 公式（Always / Eventually / Until / Not / And）
布林化全一致；組合律 `ρ(φ∧ψ)=min(ρφ,ρψ)`、`ρ(¬φ)=−ρφ` 在 200 組隨機訊號上殘差 **0**。

**STL2（靈敏度＝裕度的代數）**：對「純閾值 + Always/Eventually」公式，
`ε* = max{ε : 訊號整體下沉 ε 仍滿足}` **恰等於 ρ**（100 組隨機訊號，最大差 0）；
合取公式 `ε*(φ∧ψ) = min(ε*(φ), ε*(ψ))`（實測 0.2 = 0.2）。

### 5.3 算法（從計算推論出的新工具）

`stl_tolerance`：以 **二分搜尋 + 平移最壞方向** 計算 `ε*`（60 次迭代）。
它把「STL 的 robustness ρ」轉換成**線上監控門檻**：
> 若感測器誤差 ≤ ε*，則 `ρ ≥ 0` 的判斷不會翻轉 ⇒ **監控器的容錯半徑**。
這是 Boolean 時態邏輯（LTL/CTL）**原理上做不到**的：它們沒有「距離」。

---

## 6. 函式總表（節選；完整 294 條見 [`docs/functions.md`](functions.md)）

> 由 `tools/gen_table.py` 靜態抽取（函式名／所屬需求／**依賴的本專案函式**／第一行說明），改程式重跑即更新。

| 函式 | 需求 | 依賴（本專案內） | 簡介 |
|---|---|---|---|
| `kl_vs_mi` | R16 | `@rt.dist_new`、`@rt.kl_divergence`、`@rt.mutual_info` | 兩條獨立路徑算 `D_KL(P_XY‖P_X⊗P_Y)` 與 `I(X;Y)` 並比對 |
| `theorem_kl_properties` | R16 | `SumEv`（間接） | KL 非負／非對稱／三角不等式反例 |
| `theorem_cmi_identities` | R17 | `SumEv::cond_mutual_info`、`mutual_info`、`cond_entropy` | CMI 鏈式與熵差恆等式 + 無序性計數 |
| `SumEv::multivar_interaction` | R18 | `entropy` | 容斥形式的多變量交互資訊（可為負） |
| `SumEv::total_correlation` | R18 | `entropy` | 總相關（恆非負），與交互資訊成對照 |
| `SumEv::interaction_greedy_select` | R18 | `mutual_info`、`entropy` | 以交互資訊為冗餘成本的貪心特徵選擇 |
| `lyap_solve_ct` | R19 | `@rt.mat_inv`、`mat_vec_mul` | Kronecker 展平解 `AᵀP+PA=−Q` |
| `clf_decompose` | R19 | `@rt.lyap_quad`、`mat_vec_mul`、`vec_dot` | 回傳 `(V, L_f V, L_g V)` |
| `clf_sontag_control` | R19 | `clf_decompose`、`vec_dot` | Sontag 普遍公式控制器 + 精確 `V̇` |
| `theorem_clf_sampled` | R19 | `affine_step`、`clf_sontag_control` | 取樣保持的臨界週期 h\* |
| `mat_exp` | R20 | `mat_scale`、`@rt.mat_mul` | 縮放平方法矩陣指數 |
| `vlf_comparison_bound` | R20 | `mat_exp`、`mat_vec_mul` | 向量李雅普諾夫的比較界 `(e^{Wt}V₀)` |
| `SwitchedLyap::simulate` | R21 | `values`、`@rt.lyap_quad` | min-switching 閉環與切換計數 |
| `zocbf_filter` | R22 | `@rt.cbf_qp_project` | 一維 CBF-QP 濾波（回傳 `u_safe, ψ`） |
| `hocbf_u_max` | R23/24 | — | 相對階 2 的 admissible 上界 `(u_max, ψ₁)` |
| `theorem_ecbf` | R23 | `ln_positive` | 閉環解析解驗證（`h(t)` vs 數值） |
| `theorem_hinf` | R25 | `@rt.hinf_norm_sweep` | 頻域／時域／BRL 三路交叉驗證 |
| `loop_transform_shift` | R26 | `@rt.mat_frob_norm` | `γ`-縮放的譜半徑比例 |
| `l2_interconnect_gain` | R27 | `@rt.l2_gain_verify`、`vec_norm2` | 非線性互連的實測 L₂ 增益與殘差 |
| `ltl_eval_at` | R28 | — | 有界視域的 LTL 求值（U/F/G/X） |
| `ctl_sat` / `ctl_sat_forall` | R29 | `graph_pre_mask`、`graph_pre_universal_mask` | E/A 兩套不動點標記算法 |
| `stl_tolerance` | R30 | `@rt.stl_eval_formula` | 二分搜尋最大可容忍擾動 `ε*` |

---

## 7. 除錯實錄（這一輪抓到的 9 個真 bug）

| # | 症狀 | 根因 | 修法 |
|---|---|---|---|
| 1 | `theorem_clf` 的 CL1 殘差 = **1.000000** | Sontag 律的 `V̇` 忘了減 `λV`（`a = L_f V + λV` 但 `V̇ = a − λV − √…`） | 修正 `vdot = −λV − √(a²+‖b‖⁴)`，殘差歸 0 |
| 2 | CL2 的「虛軸」系統被判 `P≻0` | 用 `AᵀP+PA=−I` **奇異**（不是「非正定」），原判斷只看 `posdef` | 改成「殘差<1e−9 **且** P≻0」雙條件，奇異自然落榜 |
| 3 | CL3 全部 60 個半徑都「不滿足」 | 對穩定系統 `A=[[−1,1],[−2,−3]]`，`L_f V` 本來就負，CLF 條件到處成立 | 改成「取樣保持」問題，並改用不穩定系統 `[[0,1],[1,0]]` |
| 4 | `h*` 量不出來（恆為 0.0000） | 網格 h=1e−3·k 太粗，且 Sontag 律在 `b=0` 退化線上 `V̇=0` 造成偽上升 | 改二進位網格（1e−4·2ᵏ）+ 名義律 `λ=0` + 網格起點 `0.3` 避開退化線 ⇒ h\*=0.2048 |
| 5 | VL2 比較界最大違反 **0.00205** | 用「精確 `e^{Wt}`」當界，但模擬是 Euler 步進 ⇒ 界與離散化不匹配 | 改用**離散比較原理** `V_k ≤ (I+dtW)^k V₀`（Metzler ⇒ 傳播矩陣非負）⇒ 違反變負 |
| 6 | ML3「MLF 嚴格更強」的證據太弱（隨機搜尋只命中 3 次） | 隨機取樣 `P` 幾乎不可能找到共同二次 Lyapunov | 改用**凸包穿越虛軸**（`λ*=0.001` 時實部 49.9）⇒ 依 Liberzon 必要條件嚴格證明不存在 CQLF |
| 7 | ML2 的 `V` 顯示 `2.147483647`（Int32 溢位值！） | `fmt_fixed` 用 `to_int()`，但邊界設 `9.0e15 > Int32::max` ⇒ 溢位 | 邊界縮到 `4.0e8`（Int32 安全區） |
| 8 | CB2「α 越大越保守」的實測反向 | 條件 `ḣ ≥ −α(h)`：α↑ ⇒ 約束**更鬆** ⇒ 干預**更少**；原文敘述寫反 | 改敘述為「性能↔保證旋鈕」，斷言改單調遞減 |
| 9 | CB4「HOCBF ≡ ECBF」差 **30.28** | 原 λ 用單一 `α₁`，正確是 `u ≤ −(k₁+k₂)x₂ + k₁k₂h` | 推導正解後差降到 **3e−9** |
| 10 | CB3 收斂率 1.51 ≠ ω=2 | 名義律 `u_nom=3` 太小，約束未始終活躍 | 改 `u_nom=50`，並改用**帶初始速度的解析解** ⇒ 偏差 7.9e−5 |
| 11 | `affine_step` 對 `A=0` 回 `x(h)=0` | 用 `A⁻¹(e^{Ah}−I)`，A 奇異時退回單位矩陣 ⇒ 錯誤 | 改用級數 `∫₀^h e^{As}ds = h·Σ(Ah)^k/(k+1)!`，A=0 正確 |
| 12 | LTL↔CTL 有 2 處不一致（`F p`、`G p ∨ F p`） | `CForall` 最初用 `pre_∃`（存在式）語義；且 AF/AU 應為**最小**不動點 | 新增 `ctl_sat_forall`：AF/AU 用 `pre_∀`+lfp、AG 用 gfp ⇒ 21/21 |
| 13 | 交互資訊 XOR 給 **+1**（應該是 −1） | 原實作是 `ΣH−H(全部)`（那是**總相關**，恆非負） | 改為容斥 `Σ(−1)^{|S|+1}H(X_S)`；另保留 `total_correlation` 並在表格標明兩者差異 |
| 14 | `theorem_interaction_info` 的 I4 殘差 = 1.0 | 同一混淆（用交互資訊去對帳總相關） | 拆成兩條恆等式：總相關收支 + `I(X;Y;Z)=I(X;Y)−I(X;Y\|Z)` |

> 全部 14 條都已修好並被測試鎖死（`moon test` 49/49）。

---

## 8. 去重、減技術債、清死碼

| 項目 | 之前 | 之後 |
|---|---|---|
| **矩陣工具重複** | 每個新模組各自寫 `mat_scale`／`mat_exp`／`mat_vec` | 集中在 `r_lyap2.mbt`，`r_cbf2`、`r_hinf2`、`r_temporal2` 全部複用 |
| **熵/互資訊雙實作** | `SumEv` 與 `@rt` 各算一份，可能不一致 | **刻意保留兩份**但**逐值比對**（`kl_vs_mi`、`theorem_cmi_identities`）：差異變成「可量測的證據」而非隱性 bug |
| **交互資訊 vs 總相關** | 名稱混用 | 拆成 `multivar_interaction` / `total_correlation`，並以 XOR（−1 vs +1）在表格中並列 |
| **CBF 三種形式的代碼** | 原本想各寫一套 QP | 統一成「`ψ` 的遞推 + `u` 上界」，ZOCBF/ECBF/HOCBF 共用 `hocbf_u_max` 的框架 |
| **CTL 的 E/A 兩套語義** | 混在一個 `ctl_sat` 裡（造成 LTL 不一致） | 拆成 `ctl_sat`（E 語義）與 `ctl_sat_forall`（A 語義），並公開 `pre_∃`/`pre_∀` |
| **死碼清除** | `x1_fallback`（無人呼叫）、`Ltl::LOr`/`Ctl::COr`/`CExists`（宣告未用） | 刪除 `x1_fallback`；`LOr`/`COr`/`CExists` 改為**真的用上**（新增對應定理案例），`--deny-warn` 驗證 0 警告 |
| **格式／警告債** | `Double::cos/sin/log/log2` 誤用、`let mut` 冗餘、`Cert {` 缺 `::`、`Array<Double>` 舊寫法 | 全部修正（`@math.cos/sin/ln/pow`、移除 `mut`、`{ … }` 推斷語法、`Array[Double]`） |
| **假參數問題** | `theorem_ecbf(rf)` 等 `rf` 未使用 | 改為寫入 `RegFile16` 診斷暫存器（`r11_cbf`、`r10_lyap`），與 RoB 語義一致 |
| **文件重複維護** | 名詞定義散在 md 與 mbt | `r_requirements.mbt` 為唯一來源 → `docs/requirements.md`（30 列）；函式表由 `tools/gen_table.py` 生成（294 條） |
| **一次執行全掃** | 新定理只能個別呼叫 | `extension_theorems(rf)` 一鍵回傳 16 條，`cli suite` = 96/96，測試自動全掃 |

**覆蓋率**：9,292 行非測試碼中 410 行未覆蓋（≈95.6%），未覆蓋者集中在
`@rt` 的 `Err` 傳播（`mat_*`、`vec_*` 的維度錯誤）、`r_opt`/`r_reach` 的舊分支與 CLI 的一些列印分支。

---

## 9. 新定理一覽（16 條，全部 `✓`）

| 標籤 | 定理 | 關鍵數字 |
|---|---|---|
| KL | KL 散度的三性質 + `D_KL(P_XY‖P_X⊗P_Y)=I` | 差 2.2e−16；非對稱 1.319；三角反例 8/64 |
| CMI | 鏈式／熵差恆等式 + 無序性 | 殘差 0；51↑ / 9↓ |
| MIX | 容斥交互資訊 | XOR −1；獨立 0；對稱殘差 0；橋接殘差 0 |
| CLF | Sontag 恆等式 + Lyapunov 定理 | 殘差 1e−12；`max V̇=−0.3436` |
| CLF+ | 取樣臨界週期 | **h\*=0.2048**（≤0.1024 保證單調） |
| VLF | Metzler／比較原理／加權和 | min(e^{Wt})=0.0967；違反 −1.37e−4 |
| MLF | min-switching + 無 CQLF 的嚴格見證 | 切換 626 次；凸包實部 49.9 |
| ZOCBF | CBF-QP 精確投影 + α 單調 | min ψ=0；1053/947；修正 0.570→0.481 |
| ECBF | 閉環解析解 | 偏差 7.9e−5；min h=0.338 |
| HOCBF | HOCBF ≡ ECBF + k₃ 貼邊 | 差 3e−9；h(T) 0.0027→0.0185 |
| HINF | 頻域／時域／BRL 三路一致 | 2.000000 = 2.000000；γ_min=2.0 |
| LOOP | 迴圈變換的相似不變性 | 6×5 組差 1e−15 |
| SG | 非線性 L₂ 小增益的臨界性 | 0.151≤0.353；γ₁γ₂>1 ⇒ inf |
| LTLCTL | LTL ⊆ CTL(A) 且 CTL ⊄ LTL | 21/21；`AG EF p` vs `G F p` |
| STL | 布林一致 + 組合律 | 6/6；殘差 0 |
| STL\* | 靈敏度＝裕度 | `\|ε*−ρ\|` = 0 |

---

## 10. 已知限制與第 4–6 輪解除狀態更新

> **更新說明（第 4–6 輪）**：本節原列之第 2 輪已知限制 1–5 已於 `mbt/r_limits4.mbt`、`mbt/r_proof4.mbt` 與 `mbt/r_arch5.mbt` 全數以代數／區間／稀疏格與比較原理打通並納入 `151 / 151` 定理套件。

| 原限制編號 | 第 2 輪原始限制 | 第 4–6 輪解除方案与實作函式 | 驗證定理與實測結果 | 狀態 |
|---|---|---|---|---|
| **1 (R2-01)** | MLF 只做 2 模式的凸組合（2×2 矩陣） | 實作 3 維 4 模式 `theorem_mlf_multimode`（對偶雙模式不穩定子系統 + min-switching 駐留時間界），並於第 6 輪擴充事件觸發切換 `theorem_event_triggered` (`ETS55`) | `R2-01`（4 模式切換穩定）、`ETS55`（MIET ≥ 2 步，節省 91.5% 通訊） | **已解除 ✓** |
| **2 (R2-02)** | ECBF/HOCBF 只在相對階 2 驗證解析解 | 以初等對稱多項式 `elementary_symmetric` 實作任意相對階 $m$ 之 `hocbf_chain_u_max` 與 `hocbf_chain_simulate`（驗證 $m=1\dots 5$），並於第 5 輪建立 `hocbf_comparison_matrix` 轉為 Metzler 比較系統 | `R2-02`（$m=1\dots 5$ 全程 $h(t)\ge 0$）、`ARCH3`（Metzler 比較下界零違規） | **已解除 ✓** |
| **3 (R2-03)** | $H_\infty$ 只對 1 階系統做三路對帳 | 實作任意維度連續有界實引理（BRL / KYP）負定性驗證器 `brl_verify` 與 $n$ 通道對角 Riccati 解析憑證 `diagonal_brl_certificate` | `R2-03`（3 維系統 BRL 嚴格負定且與頻域上確界一致） | **已解除 ✓** |
| **4 (R2-04)** | CTL 的 `AF`/`AU` 只支援 $\le 64$ 狀態位元遮罩 | 實作任意狀態數之稀疏圖 `SparseKripke`、`sparse_ctl_sat` 與通用布林格不動點組合子 `boolset_lfp` / `boolset_gfp`（第 5 輪 `ARCH2` 證明 Park 對偶 $\operatorname{gfp}(F)=\neg\operatorname{lfp}(F^\partial)$） | `R2-04`（100 狀態環與鏈之 `EU`/`AU`/`EG`/`AG` 精確標記）、`ARCH2` | **已解除 ✓** |
| **5 (R2-05)** | `stl_tolerance` 只考慮「整體平移」擾動 | 以區間算術實作任意時變有界擾動 $\|\delta_t\|_\infty \le \varepsilon$ 之健全語義區間 `stl_robust_bounds` 與二分搜尋器 `stl_tolerance_tv` | `R2-05`（時變擾動下界恒健全包絡最壞軌跡，誤差 $<10^{-9}$） | **已解除 ✓** |
| **6** | 覆蓋率與錯誤路徑 | 第 3–6 輪新增各模組錯誤路徑、精煉型別守衛（名詞 46–48）與 74 組白箱測試（四大後端 `wasm`/`wasm-gc`/`js`/`native` 全過） | `moon test --target all` **74 / 74** 全過 | **已強化 ✓** |
| **7** | `now_ms()` 為假計時器 | 維持純確定性常數 `0L`（確保跨後端 100% 可重現，所有數學定理與超時燃料均由確定性步數計數器 `@rt.fuel_new` / `@rt.timeout_check` 控制） | 跨四後端零非確定性差異 | **架構設計 ✓** |

---

## 11. 重現指令（純 MoonBit 工具鏈）

```bash
export PATH="$HOME/.moon/bin:$PATH"
cd /home/user/robmath

moon check --deny-warn           # 0 警告 0 錯誤
moon test --target all           # 四大後端 74 / 74 全過
moon run cli -- suite            # 151 / 151 定理全過
moon run cli -- info16           # 名詞 16–18
moon run cli -- lyap19           # 名詞 19–21
moon run cli -- cbf22            # 名詞 22–24
moon run cli -- hinf25           # 名詞 25–27
moon run cli -- temp28           # 名詞 28–30
moon run cli -- limits4          # 第 1–3 回合 18 項已知限制解除驗證

# 重新生成全部自動文件（100% 純 MoonBit，已停用並移除 Python）
moon run tools                   # 生成 mbt/r_requirements.mbt、docs/requirements.md（68 名詞）、docs/functions.md（604 函式）
moon run cli -- report > report.md && cp report.md docs/auto_report.md
```
