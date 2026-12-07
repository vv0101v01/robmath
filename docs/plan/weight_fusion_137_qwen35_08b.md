# 137 × Qwen3.5-0.8B 權重級融合研究：把 RoB-Math 與 LLM 真正合為一體

> **立項日期**：2026-12-07　｜　**狀態**：研究文檔（替代已永久取消之 Phase 5–7 / F1–F4）
> **題目**：如何把「137」（RoB-Math 全專案：137 名詞、1,374 函式、3,457 條加權邊、16 形式契約、260 定理套件、`weights.toml` 雙軌權重）與 **Qwen3.5-0.8B** 做**權重融合**，使兩者**合為一個個體**——不是工具掛接、不是檢索增強，而是**真正溶合到一齊**。
> **大小約束**：不設限；容量利弊見 §6。
> **續篇（通用化）**：[137 通用 δ 開發方案：免蒸餾、與大多數模型直接權重融合](weight_fusion_137_universal_delta.md)——把 137 開發成「δ 資產 + 遷移器 + 認證閘門」，融合當下零蒸餾、零再訓練。

---

## 0. 結論先行（TL;DR）

1. **「137 的權重」與「Qwen 的權重」在數學上不可通約**（137 個標量知識圖權重 vs 8.73 億個張量浮點數，沒有典範映射），**不能直接相加、平均或 TIES 合併**。要合為一體，唯一真路是：**先把 137 編譯成訓練資料 → 訓練進一個與 Qwen3.5-0.8B 同架構的 checkpoint（137 專家任務向量）→ 再做權重級合併**。融合是兩步：**知識入權重** + **權重合併**。
2. **推薦主線（路線 A）**：137 知識編譯語料 → LoRA SFT（可選先 CPT）→ **LoRA 原位合併** `W' = W₀ + (α/r)·B·A`（這一步就是字面意義的權重融合）→ 單一 `safetensors` 產出。全程可用 robmath 自有第 10/11 輪數學（`r_merge10` Fisher/SVD/Barrier、`r_flow10` 譜熵、`r_neuro10` ECE、`r_fewshot11` 負遷移）做**合併閘門**——以己之矛治己之盾。
3. **兩個捐贈者（基座 + 137 專家）→ SLERP 或 Task Arithmetic；三個以上 → TIES；DARE 只做小 delta 的預處理**。2026 年共識：兩個模型的融合**不要**用 DARE-TIES（稀疏化只會丟信號）。
4. **Qwen3.5-0.8B 官方就是為 LoRA-PEFT 設計的**（控制 token 已訓練、大詞表 248,320 免調 embedding），合併路線有官方背書；且已有研究在這顆模型上用**1,398 個權重的稀疏編輯**改變推理行為——證明權重級注入在 0.8B 上既強效又敏感。
5. **誠實邊界**：合體模型能內化 137 的**知識與程序**，但**不能內化 E4 形式保證**。神經網路沒有 soundness——「合為一」的代價是接受行為級驗收（高準確 + 誠實拒答），而非證明級驗收。0.8B 對 137 名詞 + 1,374 函式是**滿載容量**：核心可吸收，深層定理推理有限（§6 給出 0.8B/4B/8B 權衡與升級路線）。

---

## 1. 題目界定：「137」與「合為一」的嚴格定義

### 1.1 「137」= RoB-Math 整個專案

| 資產 | 數量 | 在融合中的角色 |
|---|---:|---|
| 數學名詞（概念卡） | **137** | 事實性知識：定義、定理、例子 |
| 公開函式 | **1,374** | 程序性知識：簽名、語義、呼叫關係 |
| 知識圖邊（12 類） | **3,457** | 結構知識：prereq / implements / proves / tested_by |
| 可執行定理套件 | **260 / 260** | 已驗證軌跡來源（問題→解→憑證） |
| 形式契約 | **16（27 子目標）** | 高價值邊界案例與拒答素材 |
| 動作空間 | **117**（96 Tier-1 全數決定性可執行） | 行為示範：輸入→動作→輸出→憑證 |
| `weights.toml` 雙軌權重 | 137 概念權重 + 6 維係數 + E0–E4 證據階 | **融合的指揮棒**（§5.1：課程加權、取樣配比、合併係數、驗收門檻） |
| 自有合併數學 | `r_merge10` / `r_flow10` / `r_neuro10` / `r_fewshot11` | **融合認證閘門**（§5.3） |

### 1.2 「合為一個個體」的嚴格定義（驗收口徑）

| # | 判據 | 說明 |
|---|---|---|
| A1 | **單一產物** | 一個 `safetensors`（或 GGUF）檔案；載入後**離線獨立推論** |
| A2 | **零外部依賴** | 推論時不需要 `kb.json` / `weights.toml` / MoonBit CLI / MCP / RAG / 檢索索引 |
| A3 | **行為內化** | 137 概念問答、函式語義、路由常識、拒答紀律都由權重直接給出 |
| A4 | **能力保留** | 基座通用能力（對話、程式、視覺）退化在預算內（§8） |
| A5 | **可復現** | 融合配方（係數、種子、資料版本）完整記錄，逐步可重算 |

> **對照**：已取消的 Phase 5–7（MCP / Graph-RAG / SFT 管線 / LoRA 專家掛載）全部是**兩個系統的鬆耦合**——不滿足 A1/A2。本研究的目標就是跨過 A1–A5 這條線。

---

## 2. 為什麼不能「直接」融合：兩種權重的數學空間不可通約

```
   137 的權重                                Qwen3.5-0.8B 的權重
┌─────────────────────┐                ┌──────────────────────────────┐
│ weights.toml:       │                │ 24 層 × (Gated DeltaNet/     │
│  137 個概念標量      │   無法相加     │   Gated Attention + FFN)     │
│  6 維係數 λ          │ ─────────────► │ hidden 1024 · FFN 3584       │
│  E0–E4 證據階        │   無法平均     │ vocab 248,320 (tied)         │
│  邊權重（3,457 條）  │   無法 TIES    │ 873M 參數（LM 752M + 視覺）  │
│ ≈ 10³ 個自由標量     │                │ 8.73×10⁸ 個浮點張量          │
└─────────────────────┘                └──────────────────────────────┘
     符號空間：精確、可證明                 平滑空間：可微、統計
```

- 模型合併的**硬前提**（2026 年共識，[MergeKit 實踐](https://jianyuh.github.io/training/systems/2026/09/15/MergeKit-Model-Merging-Toolkit.html)、[模型合併限制](https://mbrenndoerfer.com/writing/model-merging-weight-averaging-task-arithmetic-ties-dare/limitations-and-practical-considerations)）：**同架構、同詞表、同參數化、通常還要同基座譜系**。符號權重和神經權重一條都不滿足。
- 合併**不能產生兩個來源都沒有的知識**（[合併實踐綜述](https://www.ozercemkelahmet.com/tools/model-merging)）：所以「137」必須**先被寫進某個 checkpoint**，才有東西可融合。
- **推論**：唯一的真融合路徑是**編譯—訓練—合併**三部曲：把 137 編譯成資料、把資料訓練成任務向量、把任務向量合併進基座權重。中間每一步都發生在**同一個張量空間**內，最後一步（合併）就是字面的「權重融合」。

---

## 3. 三種耦合強度的階梯（定位本研究的目標）

| 強度 | 形態 | 代表 | 是否「一個個體」 |
|:---:|---|---|:---:|
| Lv.1 鬆耦合 | LLM ↔ 工具/檢索/管線 | MCP、Graph-RAG、約束解碼（已取消的 F1/F2） | ✗ 兩個系統 |
| Lv.2 訓練耦合 | 知識進權重，但推理仍靠外設 | SFT 後仍掛路由/驗證器（F3 殘留） | ✗ 半個體 |
| **Lv.3 權重合體** | **單一 checkpoint、離線、零外設** | **LoRA 合併 / Task Arithmetic / SLERP / TIES** | **✓ 本研究目標** |
| Lv.4 保證內化 | 形式 soundness 進權重 | 不存在（神經網路無證明保證） | — 不可能，見 §10 |

---

## 4. 三條融合路線深度分析

### 路線 A（主線推薦）：知識編譯 → 訓練 → LoRA 原位合併

**核心思想**：LoRA 適配器本身就是一個低秩任務向量。`peft.merge_and_unload()` 執行

$$W' = W_0 + \frac{\alpha}{r}\cdot B\cdot A$$

時，137 知識就以 `B·A` 的形態**溶進**基座矩陣——融合後沒有任何外掛組件，這就是「真正溶合到一齊」的第一種形態。

**優點**：
- 全程同一張量空間，無跨空間硬傷；
- LoRA 參數量小（0.8B 上 r=32 約 10–20M 可訓練參數），單卡可完成；
- 官方背書：Qwen3.5 的控制 token 專為 LoRA-PEFT 訓練，**大詞表免調 embedding**（[Qwen3.5-0.8B-Base 模型卡](https://huggingface.co/Qwen/Qwen3.5-0.8B-Base)）；
- 融合步驟可逆、可掃描（α/r 是現成旋鈕），天然配合 §5.3 的 robmath 合併閘門。

**缺點**：
- 低秩假設對「137 全量程序性知識」可能偏緊——若 r 太小，深層程序吸收不足（解法：r=64~128，或分域多個 LoRA 再二次合併，見路線 B）。

### 路線 B：checkpoint 級權重合併（兩個以上「專家」的溶合）

當 137 被訓練成一個（或多個）同架構 checkpoint 後，可用經典權重合併把多個能力**壓進單一組權重**：

| 方法 | 公式/機制 | 適用場景 | 關鍵參數（2026 實踐值） |
|---|---|---|---|
| **Task Arithmetic** | $\theta_{\text{merged}} = \theta_{\text{base}} + \lambda\,\tau,\ \tau = \theta_{\text{ft}} - \theta_{\text{base}}$ | 單一 137 專家 × 基座 | λ ∈ 0.3–0.8 |
| **SLERP**（球面插值） | 兩向量球面夾角逐點插值 | **恰好兩個捐贈者**（基座+專家，或兩專家） | t 掃 0.3–0.7 |
| **TIES** | Trim(保留 top-k%) → Elect(選主符號) → Merge(只融合同號) | **3+ 個**任務向量、有符號衝突時 | density 0.2–0.5 |
| **DARE** | 隨機丟棄 delta 的 p 比例、存留者 ×1/(1−p) | **僅**小 SFT delta 的預處理 | p 0.5–0.9 |
| **Fisher 合併** | $\theta = \sum_i F_i \theta_i / \sum_i F_i$（F=費雪資訊重要度） | 各專家重要度不均時 | 用 robmath `r_merge10` 計算 |
| **Checkpoint 平均/Model Soup** | 同任務多次訓練的均值 | 單任務穩定化 | — |

**2026 年實證共識**（[MergeKit 研究](https://jianyuh.github.io/training/systems/2026/09/15/MergeKit-Model-Merging-Toolkit.html)、[Model Soup 條件](https://ajing.github.io/posts/2026-09-02-when-does-model-souping-work-for-llms/)）：
- **兩個捐贈者 → SLERP 勝出，DARE-TIES 全面墊底**：稀疏化是為了解決多模型干涉，兩個模型沒有干涉可解，稀疏化只丟信號；
- **3–5 個衝突任務向量 → 才上 TIES/DARE-TIES**；
- **DARE 萬勿用在全量權重或 CPT delta 上**（會崩），只用在小 SFT delta；
- 所有任務向量必須相對**同一個正確基座**計算（用錯基座的 delta 可讓能力直接歸零）。

**對 137 的含義**：若按分域訓練多個 LoRA（例如「L1 證明」「L3 邏輯」「L4 控制」「L5 資訊」「L6 神經」+「總體」——注意這是**訓練內部的分域**，不是已取消 Phase 7 的外掛專家管線），最終產物仍是**一個合併後的 checkpoint**——分域只是為了訓練質量，合併後依然「一個個體」。

### 路線 C：架構級升維合體（容量不足時的升級路線）

- **蒸餾**：教師 = 大模型（4B–8B，或 robmath 系統 + 大模型混合），學生 = 目標模型。Phi-4-Mini-Reasoning（3.8B）以「蒸餾中訓 → SFT → DPO → RLVR」把 MATH-500 做到 94.6（[論文](https://arxiv.org/pdf/2504.21233)）；Feedback-Driven Distillation 用多輪迭代資料增強顯著提升 ≤1B 學生的數學推理（[arXiv:2411.14698](https://arxiv.org/abs/2411.14698)）。
- **Upcycling**：把 0.8B 層堆疊/加寬成 1–4B 再融合——工程量大，僅在 0.8B 驗收實在過不了時考慮。
- **MoE 專家化**：把多個專家做成路由專家——**不滿足「一個個體」**（MoE 是多位一體），除非最後再蒸餾回 dense。

**定位**：路線 C 不是首選，而是**容量保險**：配方與 §5 相同，只是把學生換大（§6）。

### 輔助路線 D：稀疏權重編輯（精確注入 + 微調修補）

- ROME/MEMIT 式事實注入、以及針對 Qwen3.5-0.8B 的**梯度量級稀疏編輯**：一篇 2026-11 論文（[arXiv:2611.33133](https://arxiv.org/html/2611.33133)）只改 **1,398 個權重**就讓 Qwen3.5-0.8B 停止思考死循環並在 MATH-500 上顯著提升；其中 888 個權重集中在前三層 `linear_attn.out_proj` 的四個「常數通道」。
- **含義**：（1）0.8B 的權重級知識注入**極高效**；（2）也**極敏感**——融合後必須跑回歸測試（§8）；（3）137 個概念定義這類事實性知識可考慮權重編輯作為 SFT 之外的精修手段。
- 定位：**輔助精修**，不作主線（編輯是點狀的，裝不下 1,374 個函式的程序性知識）。

---

## 5. 推薦配方：六步真融合管線（137 → 一個個體）

```
┌────────────────────────────────────────────────────────────────────────┐
│ S1 知識編譯        137 資產 ──► 融合語料（corpus v1）                    │
│                    kb.json · requirements.md · 260 套件 · 117 動作軌跡   │
│                    reports/ · 全部 .mbt 原始碼 · U1–U6 拒答案例          │
└──────────────┬─────────────────────────────────────────────────────────┘
               ▼
┌────────────────────────────────────────────────────────────────────────┐
│ S2 課程加權取樣    weights.toml 指揮：概念權重→取樣配比；                 │
│                    Pareto 優先動作→過取樣；E0<E1<…<E4→難度課程           │
└──────────────┬─────────────────────────────────────────────────────────┘
               ▼
┌────────────────────────────────────────────────────────────────────────┐
│ S3 訓練入權重      [可選] CPT（.mbt/報告語料，防災難遺忘混 10–30% 通用）  │
│   （知識→任務向量） LoRA SFT：r=32–128，α=2r，全投影，3–5 epoch           │
│                    + 10–20% 誠實拒答軌跡（B₄/N、B₄/B、U1–U6）           │
└──────────────┬─────────────────────────────────────────────────────────┘
               ▼
┌────────────────────────────────────────────────────────────────────────┐
│ S4 權重融合        ① LoRA 原位合併 W' = W₀ + (α/r)·B·A   ★核心融合★      │
│   （合為一體）     ② [若多分域] SLERP(2) / TIES(3+) / Fisher 合併        │
│                    ③ [可選] Task Arithmetic λ 掃描 + 基座插值回攏        │
└──────────────┬─────────────────────────────────────────────────────────┘
               ▼
┌────────────────────────────────────────────────────────────────────────┐
│ S5 融合認證閘門    r_merge10 fisher/subspace/loss_barrier ·             │
│   （以己之矛）     r_flow10 譜熵相變 · r_neuro10 ECE ·                   │
│                    r_fewshot11 負遷移 ≤ 1.5%                            │
└──────────────┬─────────────────────────────────────────────────────────┘
               ▼
┌────────────────────────────────────────────────────────────────────────┐
│ S6 驗收            137 概念探針 · 程序性任務 · 拒答壓測 · 對照組          │
│                    產物：robmath137-qwen35-08b.safetensors（單檔）       │
└────────────────────────────────────────────────────────────────────────┘
```

### 5.1 S1–S2：137 如何「變成」可訓練的東西（weights.toml 真正參與融合）

「137 的權重」不能寫進張量，但可以**指揮**整個融合過程——這是標量權重在真融合中的正確位置：

| weights.toml 資產 | 用法 |
|---|---|
| 137 個概念權重（w_struct/w_evid/w_concept/w_margin） | **取樣配比**：高權重概念的 QA/軌跡過取樣（配比 ∝ 權重^γ，γ≈0.5 防過擬合） |
| Pareto 詞典序 | **課程順序**：E1 基礎 → E3/E4 進階；優先動作的軌跡先學 |
| E0–E4 證據階 | **標註格式**：每條訓練答案附證據階標記，教模型「說 E3 的話要有 E3 的樣子」 |
| pinned 節點 | **不可降權**：對應語料標記「必學」，驗收必考 |

**語料編譯配方（corpus v1 預估 2–5M token、2–5 萬條軌跡）**：

1. **概念卡 ×137**（~1.4k 條 QA）：定義、定理、例子、常見誤解（出自 `docs/requirements.md` 全表）；
2. **函式卡 ×1,374**（~5k 條）：簽名→語義→範例輸出入（`docs/functions.md` + `mbt/*.mbt` 實際實作）；
3. **已驗證軌跡 ×260 定理套件 + 117 動作**（~3–5k 條）：`moon run cli -- suite` / `agent-actions` 的**決定性**輸出是現成的零幻覺 SFT 教材（問題→推理→答案→憑證）；
4. **程式語料**：全部 `.mbt`（MoonBit）+ 15 輪報告 + 規劃書（CPT 用，讓模型「說 robmath 的話」）；
5. **拒答語料 ×U1–U6 + B6**（10–20% 配比）：停機不可判定、矛盾衝突、域外題 → 正確輸出 `B₄::N` / `B₄::B` / unknown——這是 137 體系「誠實邊界」的內化。

### 5.2 S3–S4：訓練與合併的具體旋鈕（Qwen3.5-0.8B 適配）

**LoRA 配置建議**（參考 [實測配置](https://dev.to/kai-wen-the-parrot/fine-tuning-qwen35-08b-with-lora-for-local-receipt-to-json-extraction-1lnp) 並加大）：

```python
LoraConfig(
    r=64,                    # 程序性知識密集，r 從 32 起掃到 128
    lora_alpha=128,          # α = 2r
    target_modules=[         # 注意：Qwen3.5 是混合線性注意力架構！
        "q_proj","k_proj","v_proj","o_proj",        # 全注意力層（每 4 層 1 層）
        "gate_proj","up_proj","down_proj",          # FFN
        # + Gated DeltaNet 線性注意力投影（out_proj 等，需對照模型 config）
    ],
    lora_dropout=0.05, bias="none", task_type="CAUSAL_LM",
)
# 詞表 248,320 的 embedding/lm_head 凍結（官方控制 token 就是為此設計）
# 視覺編碼器凍結（數學融合純文字側，保住多模態能力）
```

**合併旋鈕**：
- 單一 LoRA → `merge_and_unload()`，α/r 即融合強度；
- 多分域 LoRA → 先算各任務向量，**2 個用 SLERP、3 個以上用 TIES（density 0.2–0.5）**，λ 網格 {0.3, 0.5, 0.7, 0.9} 小域掃描；
- 任何合併後跑一次基座插值回攏：$\theta \leftarrow (1-\beta)\theta_{\text{base}} + \beta\,\theta_{\text{merged}}$（β≈0.85–0.95）防通用能力漂移。

### 5.3 S5：用 robmath 自己的數學認證這次融合（以己之矛治己之盾）

把合併前後的權重矩陣匯出為 JSON，餵給本專案第 10/11 輪的合併數學——這正是原 Phase 7 想做、但以「外掛管線」形態做的事；在真融合路線裡，它退居**離線認證**角色，不破壞「一個個體」：

| 檢查 | 模組 | 門檻 |
|---|---|---|
| Fisher/Subspace 合併合理性 | `r_merge10`（fisher_merge / subspace_merge） | 合併損失壁壘 low-barrier |
| 損失屏障 | `r_merge10::loss_barrier` | barrier ≤ 閾值 |
| 譜熵相變（秩塌縮/奇異值尖峰） | `r_flow10`（spectral entropy） | 無相變警報 |
| 校準 | `r_neuro10::ece10` | ECE ≤ 0.05（目標 0.03） |
| 負遷移 | `r_fewshot11::negative_transfer_cert11` | 單域退化 ≤ 1.5% |

### 5.4 S6：驗收矩陣（證明「真的合為一」）

| 組別 | 內容 | 通過標準 |
|---|---|---|
| R1 概念探針 | 137 名詞定義/定理問答（含干擾項） | ≥ 90% 正確 |
| R2 程序探針 | 函式語義、動作選擇、常見計算流程 | ≥ 80% 一次通過 |
| R3 拒答壓測 | U1–U6、矛盾、域外、空洞契約 | 誠實拒答 ≥ 90%，硬猜扣分 |
| R4 零外設確認 | 斷網、無 kb.json/MoonBit/MCP 下回答 R1–R3 | 成績不變（A1/A2 達成） |
| R5 通用回歸 | 對話/程式/視覺基準 + 長上下文 | 退化 ≤ 5% |
| R6 對照 | 基座 vs 舊 RAG 路線 vs 融合體 | 融合體 ≥ RAG 路線 −2% 且零外設 |

---

## 6. 容量分析：0.8B 的極限與升級路線（大小不設限 → 權衡表）

**Qwen3.5-0.8B 實際負載**（[config](https://huggingface.co/Qwen/Qwen3.5-0.8B/blob/main/config.json)、[模型卡](https://huggingface.co/Qwen/Qwen3.5-0.8B-Base)）：總參數 873M（**LM 僅 752M** + 視覺 121M）；24 層、hidden 1024、FFN 3584；混合架構 6×(3×Gated DeltaNet + 1×全注意力)；詞表 248,320（tied）；上下文 262K。

| 學生 | 參數 | 137 吸收預期 | 訓練成本 | 定位 |
|---|---:|---|---|---|
| **Qwen3.5-0.8B** | 873M | 概念/定義/常用程序可內化；260 定理套件的深層推理**部分**吸收 | 單卡 LoRA 可行 | **端側一體首選**（本研究主角） |
| 3.8B 級（如 Phi-4-mini 級） | ~3.8B | 程序性推理顯著更強（蒸餾+RLVR 後 MATH-500 可達 90+） | 多卡/長時 | 升級選項、蒸餾教師 |
| 7–8B 級 | 7–8B | 全量吸收 137 無壓力 | 多卡 | 教師/雲端版 |

- **Sub-1B 的推理上限有實證**：MobileLLM-R1-950M（ICLR 2026）以 4.2T token 精調資料做到 MATH 57.8 / GSM8K 68.5，但 360M/140M 檔位急速掉落——**0.8B 是「能推理」的下限檔位**，137 的深度定理內容會觸及天花板（[筆記](https://en.papernotes.org/ICLR2026/model_compression/mobilellm-r1_exploring_the_limits_of_sub-billion_language_model_reasoners_with_open_training_recipes/)）。
- **建議策略**：**先跑 0.8B 全配方**（語料、LoRA、合併、驗收），R1/R2 達標即得「端側一體」；若 R2 < 60% 且無法靠資料迭代拉升，**同樣配方換 4B 學生重跑**（路線 C），教師可選 8B 或「robmath 系統 + 8B」混合產軌跡（FDD 式多輪迭代，[arXiv:2411.14698](https://arxiv.org/abs/2411.14698)）。
- **混合專家的教訓**：容量不足時不要急著上 MoE（不滿足「一個個體」）；優先「資料迭代 → 加大 r → 換大學生」三級跳。

---

## 7. Qwen3.5-0.8B 專項注意事項

1. **混合線性注意力**：24 層中 18 層是 Gated DeltaNet、僅 6 層全注意力。LoRA 目標要**覆蓋線性注意力投影**（如 `linear_attn.out_proj`——arXiv:2611.33133 證明該處通道是行為寫入點）；只掛全注意力層會漏掉 3/4 的容量。
2. **詞表 248,320（tied embedding）**：embedding 務必凍結；官方控制 token 已為 LoRA-PEFT 訓練好，走官方 chat template 即可。
3. **視覺編碼器（12 層、hidden 768）**：數學融合是純文字側；LoRA 只掛語言側模組即可**原樣保留多模態**。若做全參微調，視覺塔必須凍結。
4. **MTP（多 token 預測）層**：合併時確認 MTP 權重同步處理（mergekit/peft 對應配置），否則生成行為漂移。
5. **無 bias 項**：線性層無 bias——稀疏編輯/通道分析可利用「常數通道寫入」特性（arXiv:2611.33133）。
6. **許可證**：Qwen3.5-0.8B 與 RoB-Math 同為 **Apache-2.0**，合併產物無許可衝突，可閉源可商用。
7. **工具鏈**：`unsloth` 已官方支持 Qwen3.5-0.8B-Base（[HF](https://huggingface.co/unsloth/Qwen3.5-0.8B-Base)）；合併用 `peft merge_and_unload` 或 `mergekit`（TIES/SLERP/DARE/Fisher 全支持）；部署 llama.cpp → GGUF 4-bit（< 2GB，真·手機可跑）。

---

## 8. 與已取消 Phase 5–7 的關係（一頁說清）

| 原 Phase | 原內容（F1–F4，已永久取消） | 在真融合路線中的命運 |
|---|---|---|
| P5 | MCP 工具化 + Graph-RAG + 約束解碼 | **廢除**——鬆耦合違背「一個個體」；語料中吸收其**知識**，不吸收其**外設** |
| P6 | 合成軌跡 + SFT + RLVR/GRPO | **形式廢除、精神保留**——軌跡合成/驗證計分的思想進入 S1–S3（服務於融合，而非外掛管線）；RLVR 可選 |
| P7 | 5+1 Domain LoRA 外掛 + 合併閘門 | **形態轉換**——LoRA 分域只是訓練手段，最終**必須合併**；`pipe.llm_lora_merge_gate` 的數學（r_merge10 等）保留為 S5 離線認證 |

> 一句話：**Phase 5–7 造的是「LLM + robmath 兩個個體的聯盟」；本路線造的是「一個個體」。** 產物只有單一 checkpoint，推論時不需要 MoonBit、不需要 kb.json、不需要任何 bridge。

---

## 9. Day-1 可執行行動

```bash
# 1) 產語料骨架（純 Python，讀 kb.json / requirements.md / actions.json）
python tools/gen_fusion_corpus.py --out corpus_v1/          # 概念卡/函式卡/拒答卡
# 2) 跑決定性動作軌跡（117 動作 × 重放輸入，輸出即零幻覺 SFT 對）
moon run cli -- agent-actions --emit-traces > corpus_v1/traces.jsonl
# 3) LoRA SFT（單卡）
python train_lora.py --base Qwen/Qwen3.5-0.8B-Base --data corpus_v1/ --r 64 --epochs 4
# 4) 原位合併（★ 權重融合 ★）
python merge.py --method lora-merge   # → robmath137-qwen35-08b.safetensors
# 5) robmath 合併閘門 + 驗收矩陣 R1–R6
moon run cli -- round10 --merge-gate merged_weights.json
python eval_fusion.py --model robmath137-qwen35-08b.safetensors --suite R1 R2 R3 R4 R5 R6
```

---

## 10. 風險登記與誠實邊界

| # | 風險 | 說明 | 緩解 |
|---|---|---|---|
| K1 | **E4 聲明不可兌現** | 融合體會「說 E3/E4 的話」但無法真正證明——Lv.4 不可能（§3） | 驗收放在行為級；提示層保留「證據階語氣紀律」訓練；重要場景外掛驗證器是**部署選擇**而非融合的一部分 |
| K2 | **容量觸頂** | 0.8B LM 僅 752M，1,374 函式程序性知識超載 | §6 三級跳：資料迭代 → r 加大 → 換 4B |
| K3 | **災難性遺忘** | CPT/SFT 後通用能力塌 | 混 10–30% 通用回放；基座插值回攏；R5 回歸門檻 |
| K4 | **合併干擾** | 多 LoRA 符號衝突互相抵消 | 2 個用 SLERP、3+ 才用 TIES；Fisher 加權；譜熵監測 |
| K5 | **過度敏感** | 千級權重編輯即可大幅改變行為（arXiv:2611.33133）——反向看，融合也可能翻掉行為 | R5/R6 回歸 + ECE + 負遷移閘門全部跑滿 |
| K6 | **資料偏斜** | 軌跡全是 robmath 風格 → 語域窄化 | corpus v1 混入一般數學/程式對照組 |
| K7 | **拒答內化不足** | 硬猜代替 B₄/N | 拒答語料 10–20% + R3 硬門檻（硬猜扣分） |

**一句誠實話**：「真正溶合到一齊」在 **知識與行為層面**可以做到（單檔、離線、零外設）；在**形式保證層面**永遠做不到——這是神經網路的本性，不是配方缺陷。137 的 E4 證明體系在融合後退化為「高機率正確 + 誠實不確定」，而它的**機械證明內核（`proof/`、`moon prove`）仍是純 MoonBit 側的資產**，兩者以「同一個個體的兩面」共存：模型負責說，證明負責真——若需要真，用模型生成候選、用內核裁決，但那是部署模式，不再影響「權重已合為一」這個事實。

---

## 附：本研究引用

- [Qwen/Qwen3.5-0.8B-Base 模型卡（架構、LoRA-PEFT 設計）](https://huggingface.co/Qwen/Qwen3.5-0.8B-Base)；[config.json](https://huggingface.co/Qwen/Qwen3.5-0.8B/blob/main/config.json)
- [Fine-Tuning Qwen3.5-0.8B with LoRA（實測配置）](https://dev.to/kai-wen-the-parrot/fine-tuning-qwen35-08b-with-lora-for-local-receipt-to-json-extraction-1lnp)
- [MergeKit: Model Merging as a Memory-Bound Systems Problem（SLERP vs TIES/DARE 實證）](https://jianyuh.github.io/training/systems/2026/09/15/MergeKit-Model-Merging-Toolkit.html)
- [Model Merging in Practice（Task Arithmetic/TIES/DARE 參數域）](https://algorithmine.com/research/model-merging-weight-averaging-2026)、[模型合併限制與實務](https://mbrenndoerfer.com/writing/model-merging-weight-averaging-task-arithmetic-ties-dare/limitations-and-practical-considerations)、[When Does Model Souping Work for LLMs?](https://ajing.github.io/posts/2026-09-02-when-does-model-souping-work-for-llms/)
- [A Bias in Disguise: Tiny Gradient Edits…（Qwen3.5-0.8B 稀疏權重編輯）](https://arxiv.org/html/2611.33133)
- [Phi-4-Mini-Reasoning（小模型蒸餾配方）](https://arxiv.org/pdf/2504.21233)、[FDD 蒸餾（arXiv:2411.14698）](https://arxiv.org/abs/2411.14698)、[MobileLLM-R1（sub-1B 極限）](https://en.papernotes.org/ICLR2026/model_compression/mobilellm-r1_exploring_the_limits_of_sub-billion_language_model_reasoners_with_open_training_recipes/)
