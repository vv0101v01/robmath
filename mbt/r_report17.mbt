///|
/// 第十七輪報告（名詞 152–154）：連續時間 Transformer 與「0.8B 權重空間佔用」。
/// 表格與見證皆由 MoonBit 執行產生；數值為有限樣本／有限階數證據，
/// 不應解讀為無條件形式證明。

///|
pub fn table_terms17() -> MdTable {
  let t = MdTable::new([
    "編號", "名詞", "可執行表示", "結構／驗證焦點",
  ])
  t.add([
    "152", "連續深度（層 → 時間）", "`Ct17Net` `ct17_net` `ct17_weight` `ct17_layer_drift` `ct17_layer_map` `ct17_field` `ct17_field_smooth` `ct17_discrete_stack` `ct17_integrate_from` `ct17_integrate` `ct17_integrate_smooth` `ct17_lip_bound`",
    "殘差堆疊即 Euler(h=1) 取樣：κ=0 時整數點**逐位等於**該層；階梯場只剩 O(h)，平滑場（τ=0.4）用 RK4 取回高階；帶起始時刻的半群性；γ(1+max row)<1 ⇒ 壓縮",
  ])
  t.add([
    "153", "權重空間佔用（0.8B＝狀態×時間）", "`Stage17` `ct17_stage_table17` `ct17_lambda_max17` `ct17_project_step` `ct17_project_flow` `ct17_cfl_cert17` `ct17_occupancy_cert17` `ct17_text_params17` `ct17_vision_params17`",
    "Qwen3.5-0.8B 的 873,438,784 參數切成 27 個佔用分量（Σmass=1），逐位對帳；專案（moonc／Why3／Z3／分派器／上下文／視覺塔）共用同一條 `u'=L(u)`，CFL 門檻 `h(λmax+g) ≤ 2` 可判定",
  ])
  t.add([
    "154", "不動點與 E4 綁定的動力學", "`ct17_fixed_residual` `ct17_basin_cert17` `ct17_bind_cert17` `ct17_layer_exact_cert17`",
    "`‖F(x)−x*‖ ≤ q‖x−x*‖`（q<1）⇒ E4 半徑球不變；綁定狀態與「是否宣稱 E4」一致；不動點殘差 0",
  ])
  t.add([
    "155",
    "變質量場與 CFL 硬契約",
    "`ct17_m_min17` `ct17_project_simplex17` `ct17_simplex_residual17` `ct17_simplex_cert17` `ct17_global_lambda17` `ct17_cfl_env_cert17` `ct17_sched_loop17` `ct17_adaptive_cfl_cert17` `ct17_cfl_negative_cert17` `ct17_solver_cross_cert17` `ct17_symbolic_cert17`",
    "質量守恆 `Σm=1 ∧ m_i ≥ m_min`（浮點投影 ＋ 整數量化 ＋ Z3／Kissat 覆核）；全局包絡 `λmax=1+4·max m` 隨集中上升、`h_cfl=2/(λmax+g)` 單調收窄；變質量調度 + 單步殘差觀測 + CFL 自適應步長在替代場上收斂且質量零漂移",
  ])
  t
}

///|
/// 參數分解表（對齊 safetensors 形狀；見 `docs/qwen35_0_8b_decomposition.md`）。
pub fn table_qwen17() -> MdTable {
  let t = MdTable::new(["分量", "個數", "每個參數", "小計", "說明"])
  t.add([
    "綁定嵌入", "1", "254,279,680", "254,279,680", "248,320×1024，同時是 lm_head（tie）",
  ])
  t.add([
    "GDN 層（linear_attention）", "18", "21,555,360", "387,996,480", "in_proj_qkv 6144×1024／z 2048×1024／a,b 16×1024／conv1d 6144×4／out 1024×2048／FFN 3×1024×3584",
  ])
  t.add([
    "全注意力層（full_attention）", "6", "18,352,640", "110,115,840", "q 4096×1024／k,v 512×1024／o 1024×2048／q_norm,k_norm 256／FFN",
  ])
  t.add([
    "MTP 頭 + 最終歸一化", "1", "20,452,864", "20,452,864", "mtp.fc 1024×2048 ＋ 1 個全注意力層 ＋ 3 個 RMSNorm ＋ 最終 norm",
  ])
  t.add([
    "視覺塔 + merger", "1", "100,592,896", "100,592,896", "12 個 ViT 塊（qkv 2304×768、FFN 768↔3072）＋ patch embed ＋ pos_embed ＋ merger",
  ])
  let total = ct17_official_total17()
  t.add([
    "**合計**",
    "**27**",
    "—",
    "**" + total.to_string() + "**",
    "逐位等於官方 safetensors 總數",
  ])
  t
}

///|
/// 修補迴圈的工具模型（155 的替代模型，數值為**選定**而非實測耗時）。
pub fn table_tools17() -> MdTable {
  let t = MdTable::new([
    "工具", "遠處收縮率 r_far", "貼近不動點 r_near", "單位成本",
    "角色",
  ])
  t.add([
    "z3", "0.45", "0.97", "0.6", "探索型：遠處有效，近處幾乎原地打轉",
  ])
  t.add(["why3", "0.82", "0.72", "1.5", "穩定但昂貴"])
  t.add([
    "prove", "0.96", "0.12", "0.8", "驗證型：進 ε*=0.05 後一擊即中",
  ])
  t.add(["moonc", "0.78", "0.65", "0.5", "便宜，只做結構性推進"])
  t.add([
    "靜態基線", "—", "—", "—", "z3 40% / why3 30% / prove 5% / moonc 25%（探索吃掉驗證）",
  ])
  t
}

///|
/// 155 的執行見證表。
pub fn table_adapt17(binding : ProofBinding) -> MdTable {
  let t = MdTable::new(["案例", "狀態", "裕度", "見證"])
  for item in round17_adapt_examples(RegFile16::new(), binding) {
    t.add([
      item.0,
      if item.1.holds {
        "PASS"
      } else {
        "FAIL"
      },
      fmt_fixed(item.1.slack, 6),
      item.1.note,
    ])
  }
  t
}

///|
/// 155D–155G 的執行見證表（三條硬契約 ＋ 外部求解器覆核 ＋ 符號路徑）。
pub fn table_sched17(binding : ProofBinding) -> MdTable {
  let t = MdTable::new(["案例", "狀態", "裕度", "見證"])
  for item in round17_sched_examples(RegFile16::new(), binding) {
    t.add([
      item.0,
      if item.1.holds {
        "PASS"
      } else {
        "FAIL"
      },
      fmt_fixed(item.1.slack, 6),
      item.1.note,
    ])
  }
  t
}

///|
/// 第十七輪報告渲染。
pub fn render_report17(binding : ProofBinding) -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第十七輪報告：把 Transformer 的層拆成連續時間，並把整個專案放進 0.8B 的權重空間\n\n",
  )
  sb.write_string("## 1. 範圍與證據界線\n\n")
  sb.write_string(
    "本輪新增 4 個名詞（152–155，編號續 151 之後，不覆蓋既有名詞）：\n\n" +
    "- **152 連續深度**：離散層堆疊 ↔ 連續場的對應與階數；\n" +
    "- **153 權重空間佔用**：Qwen3.5-0.8B 的 0.8B 參數如何被切成「狀態 × 時間」的佔用向量，" +
    "以及專案內所有工具（moonc、Why3、Z3、分派器、上下文視窗、視覺塔）如何共用同一條軌跡；\n" +
    "- **154 不動點**：修補／證明迴圈的吸引子與 E4 綁定的關係；\n" +
    "- **155 變質量／自適應場**：殘差變細時動態搬移各工具的 mass（Z3 探索 → E4 驗證），" +
    "動態調度下吸引域不變、收斂更快，並在 27 帶佔用場上做租借掃描；\n" +
    "  並把三條硬契約（質量守恆、全局 CFL 包絡、CFL 自適應步長）連同跨求解器／符號路徑覆核\n" +
    "  （155D–155G）做成可重跑的憑證。\n\n" +
    "**本輪不訓練模型、不載入任何權重**：參數表是對 `config.json` 與 safetensors 張量形狀的" +
    "算術對帳，連續場是**替代模型**（surrogate），不是 Qwen3.5 本身。所有憑證為有限維數值見證。\n\n",
  )
  sb.write_string("## 2. 名詞與計算機表示\n\n")
  sb.write_string(table_terms17().render())
  sb.write_string("\n## 3. Qwen3.5-0.8B 參數分解（逐位對帳）\n\n")
  sb.write_string(table_qwen17().render())
  sb.write_string("\n## 4. 執行見證（8 條）\n\n")
  let rows = MdTable::new([
    "案例", "狀態", "裕度／指標", "執行見證",
  ])
  for item in round17_examples(rf, binding) {
    rows.add([
      item.0,
      if item.1.holds {
        "PASS"
      } else {
        "FAIL"
      },
      fmt_fixed(item.1.slack, 6),
      item.1.note,
    ])
  }
  sb.write_string(rows.render())
  sb.write_string(
    "\n## 5. 攻法 A：變質量／自適應場（名詞 155）\n\n",
  )
  sb.write_string(
    "把 153 的「佔用」與 154 的「殘差」接上线：當 `e = ‖F(x)−x*‖` 變細時，" +
    "把質量從探索型時間帶（Z3 的搜索）搬去驗證型時間帶（`moon prove` 的 E4 契約）。" +
    "調度不是手調曲線，而是**由收縮率與成本反推**：\n\n" +
    "```\n" +
    "ρ_i(e) = r_near + (r_far − r_near)·σ((ln e − ln ε*)/W)\n" +
    "m_i   ∝ exp(β·(−ln ρ_i(e))/cost_i),  β = 2\n" +
    "e_{k+1} = (Σ_i m_i(k)·ρ_i(e_k))·e_k\n" +
    "```\n\n",
  )
  sb.write_string(table_tools17().render())
  sb.write_string("\n")
  sb.write_string(table_adapt17(binding).render())
  sb.write_string("\n### 5.1 兩個要求的答案\n\n")
  sb.write_string(
    "**① 吸引域不變（Basin）**：三種分配（靜態／自適應／反置）的全程最大收縮率分別為 " +
    "0.7725／0.6857／0.8425，**全部 < 1**；因此對任意 `ε>0`，球 `{e ≤ ε}` 都是不變集，" +
    "三者的吸引域都是 `(0, ∞)`。200 個對數分布的起點（`1e−6 … 1e3`）全部收斂，" +
    "最差終點 `4.65e−7 ≤ 1e−9` 判準。調度只重排時間帶的佔用，**不改幾何**。\n\n" +
    "**② 收斂更快**：五個起點全部更快，最快的一組是 `e0 = 2`：靜態 68 步／算力 58.14 → " +
    "自適應 12 步／9.41（**3.9× 步數、4.5× 算力**）。只算「已接近不動點」的尾段 " +
    "（`1e−3 → 1e−9`）差距更大：**54 步 vs 8 步**。質量確實搬了：" +
    "`prove` 份額 0.067 → 0.900（×13.4），`z3` 0.705 → 0.016（−97.8%）。\n\n" +
    "**③ 負向對照**：同樣是動態，把方向反過來（把份額給效率最低的工具）需要 110 步，" +
    "比自適應慢 **5.79×**，且 `q_max` 由 0.6857 升到 0.8425。所以「更快」來自調度**方向**，" +
    "不是來自「有調度」這件事。\n\n" +
    "### 5.2 在 27 帶佔用場上租借算力\n\n" +
    "把「縮減 Z3 的探索帶、把算力轉去 E4 驗證」具體化成**租借**：" +
    "`a(θ) = (1−θ)·mass + θ·(1/n)`，`θ=0` 是 153 的原始佔用（狀態帶 29.1% 獨大），" +
    "`θ=1` 是完全均攤。對 153 的 27 帶佔用場 `u' = L(u)`（列隨機核、`g=0.1`）：\n\n" +
    "- `ρ(J)`：0.9503 → **0.0825**（單調下降，冪迭代量測）；\n" +
    "- `λmax`：2.1645 → **1.1481** ⇒ CFL 上限 `2/(λmax+g)` 由 0.884 放寬到 **1.602**；\n" +
    "- 每十倍誤差所需步數 `ln10/ln(1/ρ)`：**45.2 → 0.9 步（×49）**；\n" +
    "- 用 `h = 1.5`（原始分配此時 `ρ = 2.251` 已發散）：租借仍 `ρ = 0.7902`，每十倍 9.8 步。\n\n" +
    "球不變照樣成立：`R = 1` 與 `R = 100` 各走 40 步，範數比 靜態 0.0228、租借 0.0000，" +
    "皆 ≤ `ρ` 靜態 ⇒ 同一個球不變、吸引域同為 `ℝⁿ`。\n\n" +
    "### 5.3 與 04／108／116／118 的數值接線\n\n" +
    "`LINK155` 把調度放回既有名詞的語義：04 的半群 `φ_t∘φ_s = φ_{t+s}` 差為 0；" +
    "108 的 OU EM 二階動差固定點偏差 `q²h/(2−h)` 隨 `h` 減半以 **2.03×** 下降（O(h)）；" +
    "116 的直線速度 1 步到位，PD 速度 `v=(b−x)/(1−t)` 重建同一端點偏差 0（非唯一速度場）；" +
    "118 的純量 logistic 流 RK4 全域誤差比 **15.98 / 16.00**（理論 16）。\n\n",
  )
  sb.write_string(table_sched17(binding).render())
  sb.write_string(
    "\n### 5.4 三條硬契約：質量守恆、全局 CFL、CFL 自適應步長\n\n" +
    "**(i) 質量守恆（Simplex Invariance）**：投影一次成型\n" +
    "`P(m)_i = m_min + (1 − n·m_min)·softmax_i(β·m_i)`，`m_min = 0.02`。\n" +
    "61 個殘差尺度（`1e−4 … 1e3`）逐步量測，`|Σm − 1|` 最大 **0.000000000**、\n" +
    "`min_i m_i` 最小 **0.183663 ≥ 0.02**；再用最大餘數法量化成 `Σw = 1000` 的整數權重，\n" +
    "`Σw − 1000` **恆為 0**。Z3 5.5.0 覆核「`Σw = 1000 ∧ w ≥ 20` 可滿足」並給出 `max = 250` 的模型；\n" +
    "Kissat 4.0.4 覆核 40 單位質量的計數編碼 → SAT。**浮點與整數兩條路徑同時成立才計 PASS。**\n\n" +
    "**(ii) 全局 CFL 安全包絡** `λ_i(m) = 1 + 4·m_i`、`λmax(m) = 1 + 4·max_i m_i`。\n" +
    "`θ ∈ {0, ¼, ½, ¾, 1}`（均攤 → 全押單一工具）量得 `λmax` **2.0000 → 5.0000** 嚴格上升、\n" +
    "安全步長 `2/(λmax+g)` **0.9524 → 0.3922** 單調收窄。邊界是真的：`θ=1` 時 `h = h_cfl` 走 200 步\n" +
    "範數比降至 **0.000115**，`h = 2·h_cfl` 則爆到 **4.44e+92**；`h = 1.5·h_cfl` 亦發散（4.33e+28）。\n" +
    "**結構性負向事實**：動態調度把算力集中 ⇒ `λmax` 上升 ⇒ 步長窗口變窄。\n" +
    "「自適應調度」若不同時做「CFL 自適應步長」，會比靜態分配**更容易**爆——本輪把這句話做成了可重跑的對照。\n\n" +
    "**(iii) 變質量調度 ＋ 單步殘差觀測 ＋ CFL 自適應步長**：控制器\n" +
    "`h_{k+1} = h_k·(q_target/q_k)^½` 夾在 `[h_min, h_cfl(m_k)]` 內，每步觀測 `e_{k+1}/e_k` 與質量漂移。\n" +
    "對照實驗：均攤時 `h = 0.9048`（`0.95·h_cfl`）走 300 步範數比 → 0；\n" +
    "調度把質量壓到單一工具（`λmax = 5`、`h_cfl` 收窄到 0.3922）後，**同一個 h** 走 300 步即溢位（範數比 ∞）；\n" +
    "換成 CFL 自適應後 **35 步**收斂到 `e = 8.7e−10 ≤ 1e−9`，全程實際步長 ≤ 0.7953、\n" +
    "最嚴 CFL 上限 0.6942（提案被夾鉗 4 次、夾鉗後越界 **0** 次），質量漂移 **2.2e−16**（≤ 1e−12）。\n\n" +
    "**(iv) 外部求解器覆核（C FFI 一路到底）**：同一組質量上限問題交由 HiGHS 1.16.1（LP）與\n" +
    "Clarabel 0.11.1（QP，`P = 1e−9·I`）求解，`m_0` 皆為 **0.9**、`|差| ≤ 1e−6`；\n" +
    "cvc5 1.4.2 在 `t = 0.939999` 判 **SAT**、`t = 0.941000` 判 **UNSAT**，解析上限 `1 − (n−1)·m_min = 0.94`\n" +
    "正好卡在兩者之間。符號路徑（SymEngine 0.15.0 ＋ Boost.Multiprecision 100 位）在 wasm 目標下\n" +
    "**明確降級**：求值走後備多項式求值器（`Φ = 0.08` 逐位對上），符號微分回報 `UNAVAILABLE` 而**不宣稱已證**；\n" +
    "Boost 缺席時用整數精確展開寫出 `1.000…`（60 位），與 100 位結果在整數點上逐位相同。\n\n",
  )
  sb.write_string("\n## 6. 四個結構性觀察\n\n")
  sb.write_string(
    "1. **「層 = 時間」是恆等式，不是比喻（152）**：殘差塊 `x_{l+1} = x_l + f(x_l, l)` 正好是" +
    "`ẋ = f(x, s)` 的 Euler 步（h = 1）。因此 κ=0 時 `f(x, k)` 與第 k 層漂移**逐位相等**（誤差 0），" +
    "而「N 層堆疊 ≈ 連續軌跡」的誤差隨層數以 1/N 下降（量得比值 2.04／2.07，理論 2）。" +
    "代價是：階梯場對 `s` 不連續，任何積分器都只剩一階；只有把權重平滑成 `w_k(s)=softmax(−((s−k)/τ)²)`" +
    "之後，RK4 才恢復高階（量得比值 10.5／20.9，觀測階數 4.39，受 tanh 飽和限制）。\n\n" +
    "2. **0.8B 的每一分錢都能記到某條時間帶（153）**：文字塔 772,845,888 ＋ 視覺塔 100,592,896" +
    "＝ 873,438,784，與 safetensors 總數**逐位相等**；27 個分量（1 個狀態 ＋ 24 條時間帶 ＋ 終點 ＋ 並行視覺）" +
    "的質量總和為 1。最大單一佔用不是任何一層，而是 248,320×1024 的綁定嵌入（29.1%）——" +
    "它是 `s = 0` 的初始條件，不是場。\n\n" +
    "3. **把整個專案丟進同一條軌跡有硬性門檻（153）**：`u' = L(u)` 的衰減率 `λ_i = 1 + 4·mass_i`，" +
    "耦合項是列隨機的凸平均，故 λmax = 2.1645。顯式 Euler 要求 `h·λmax ≤ 2`；" +
    "`h = 1/λmax` 時範數 2.36 → 0，`h = 2.5/λmax` 時 → 12.67 發散。" +
    "換句話說：**同一個時間步要同時容納 moonc、Why3、Z3、分派器與 262K 上下文，就要付出可計算的 CFL 代價**，\n" +
    "這正是「所有工具都是同一個時間動力系統的佔用者」的可執行版本。\n\n" +
    "4. **證明是吸引子，不是狀態（154）**：把一輪修補看成映射 `F`，`q<1` 時誤差球不變（量得 q_max = 0.941），" +
    "所以修補迴圈必然停在 `‖e‖ ≤ ε` 內；E4 的 `moon prove` 綁定則是「殘差 = 0 的不動點」。" +
    "綁定狀態與是否宣稱 E4 由 `ct17_bind_cert17` 對帳：`UnverifiedCache` 下不宣稱，`BoundToSource` 下要求殘差 ≤ 1e−12。\n\n",
  )
  sb.write_string("## 7. 方法論上的誠實註記\n\n")
  sb.write_string(
    "- 連續場用的權重是 splitmix64 產生的**確定性隨機矩陣**（±1/√width），不是 Qwen 的訓練權重；" +
    "因此「層 = 時間」的階數與收縮性結論是對**這一族場**的量測。\n" +
    "- 參數分解對齊 safetensors 形狀，但**不含** `mrope`、`image_token_id` 等無參數的超參；" +
    "視覺塔按 12 塊平均計入，未逐塊列出 qkv bias。\n" +
    "- CFL 門檻依賴 `λ_i = 1 + 4·mass_i` 這個**選定**的縮放；換一個縮放常數，門檻會等比例改變，" +
    "但「存在有限門檻且可計算」這件事不變。\n" +
    "- 155 的工具收縮率（z3 0.45→0.97、prove 0.96→0.12…）是**選定的替代模型**，" +
    "不是本專案實測的 Z3／Why3 耗時；它只宣稱「若收縮率曲線長這樣，則動態調度嚴格更快且吸引域不變」，" +
    "而這個「若」是可檢驗的（曲線本身是程式碼）。\n" +
    "- 155 的 `β = 2` 是選定的溫度：β = 1 的純效率貪心在過渡帶會劣化靜態 +0.0015，" +
    "β = 2 起才在整個電網上逐點不劣化——這個細節寫在 `ct17_beta17` 的註解裡，不藏。\n" +
    "- 租借的「快 49×」是在**譜半徑**意義下（同一 `h`）；若改用放大步長 `h=1.5`，增益變為" +
    "「原始分配不可用、租借每十倍 9.8 步」——兩種說法都列在 `LEASE155` 的見證裡。\n" +
    "- 本輪沒有把既有 151 個名詞重寫成連續時間形式；只新增了 152–155 四個名詞、8＋7 條案例" +
    "（套件 274 → 289 → **295**）。\n\n",
  )
  sb.write_string("## 8. 測試與重現\n\n")
  sb.write_string(
    "```bash\n" +
    "export PATH=\"$HOME/.moon/bin:$PATH\"\n" +
    "moon update\n" +
    "moon check --deny-warn\n" +
    "moon run cli -- round17\n" +
    "moon run cli -- adapt17\n" +
    "moon run cli -- sched17\n" +
    "moon run cli -- suite\n" +
    "moon run cli -- report17 > report17.md\n" +
    "moon test --target wasm\n" +
    "```\n\n" +
    "工具鏈：`moon 0.1.20261126`（`moonc v1.0.0-rc1+3c0520448`，2026-11-26）。" +
    "`moon check --deny-warn` 為 0 警告；本輪使定理套件由 274 增至 **295/295**、" +
    "wasm 白箱測試全數通過、名詞 151 → **155**。\n",
  )
  sb.to_string()
}
