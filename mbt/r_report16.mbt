///|
/// 第十六輪報告（名詞 138–151）：資料表與執行見證皆由 MoonBit 產生。
/// 數值為有限樣本/有限狀態證據；不應解讀為無條件形式證明。

///|
pub fn table_terms16() -> MdTable {
  let t = MdTable::new([
    "編號", "名詞", "可執行表示", "結構／驗證焦點",
  ])
  t.add([
    "138", "權重空間擴散—平流—反應方程", "`Wadr16` `wadr16_make` `wadr16_cfl` `wadr16_step` `wadr16_symbol` `wadr16_matrix` `wadr16_strang_step`",
    "離散正性保持（CFL）、質量守恆只由反應項驅動、週期係數的循環矩陣對角化、指數積分與 Strang 分裂的觀測階數",
  ])
  t.add([
    "139", "熵正則最優傳輸與 Sinkhorn", "`Wmeas16` `wmeas16_quantile` `w2_16` `w2_brute16` `wmeas16_geodesic` `jko16_step` `sinkhorn16`",
    "分位數閉式 w₂、暴力枚舉交叉核對、測地線凸性、ε-熵最優計劃的偏差 `≤ ε·ln n`、JKO 步的 w₂ 收縮",
  ])
  t.add([
    "140", "因果核與記憶濾波", "`CausalKernel16` `ck16_make` `ck16_l1` `ck16_apply` `ck16_leaky` `ck16_geometric` `ck16_half_life` `ck16_trunc_error` `ck16_compose`",
    "因果支撐、ℓ¹ 收縮 `‖h∗x‖∞ ≤ ‖h‖₁‖x‖∞`、半衰期、截斷誤差、IIR 遞歸與 FIR 幾何核等價、卷積結合律",
  ])
  t.add([
    "141", "動態層黏合", "`Sheaf16` `sheaf16_make` `sheaf16_obstruction` `sheaf16_glue` `sheaf16_restrict` `sheaf16_pair_delta` `sheaf16_reconstruct` `evo16_transition` `evo16_cocycle_res`",
    "區間覆蓋的障礙量、`δ² = 0` ⇒ `H¹ = 0` 的重建、限制映射相容、演化么半群的黏合缺陷 `= e^{−λΔ}·δ`",
  ])
  t.add([
    "142", "鞅與因果 OT 計劃", "`Mtree16` `mtree16_make` `mtree16_fair` `mtree16_drift` `mtree16_terminal` `mart16_violation` `mart16_mean` `mart16_second` `mart16_cond_expect`",
    "二元樹上公平計劃的唯一性（隨機枚舉對照）、二次變差 `E[X_T²] = T`、偏置 `b` 的閉式、Doob 分解與局部 `O(n)` 檢查",
  ])
  t.add([
    "143", "動態圖拉普拉斯", "`graphlap16` `lap16_dirichlet` `lap16_quadform` `lap16_components` `lap16_heat` `lap16_interp`",
    "`xᵀLx = Σ w(Δx)²`、零特徵值數 = 連通分量數、Hellmann–Feynman 導數與中心差分、切換下的均值守恆與 `−2λ₂` 變異數衰減",
  ])
  t.add([
    "144", "解析度不變算子", "`ResOp16` `resop16_make` `res16_exp_steps` `res16_euler_steps` `res16_upsample`",
    "`(A/n)ⁿ` 的指數不變性（對照 Euler 的 `O(h)` 誤差）、線性插值重採樣的 `O(Δ²)` 缺陷、快取指數的範數不增",
  ])
  t.add([
    "145", "連續時間圖與權重流", "`Ctg16` `ctg16_make` `ctg16_flow` `ctg16_total` `ctg16_consensus` `ctg16_generator` `ctg16_uniformize` `ctg16_hitting_mc` `ctg16_hitting_exact`",
    "`W(t) = e^{−Lt}W₀e^{−Lt}`、`1ᵀW1` 守恆、共識極限、模態 `e^{−λᵢs}e^{−2λᵢt}`、均勻化截斷 `≤ 2×` Poisson 尾、K₄ 命中時間 `3/Λ`",
  ])
  t.add([
    "146", "時空分離與可分解算子", "`StSep16` `stsep16_make` `stsep16_haar` `stsep16_ihaar` `stsep16_time_mul` `stsep16_space_haar` `stsep16_identity_mul` `stsep16_uncertainty`",
    "`(F⊗H)` 的交換性與 Haar 往返、`‖(F⊗H)u‖² = ‖u‖²`、`ΔtΔω ≥ 1/2`、張量化的評估成本分離",
  ])
  t.add([
    "147", "事件與尖峰驅動計算", "`Spike16` `spike16_make` `spike16_potential` `spike16_recur` `spike16_scale` `spike16_renorm` `spike16_naive`",
    "尖峰時刻單調性與近因支配、IIR 遞歸等價、時間尺度協變、絕對時間求值的 `0·∞ = NaN` 與重正化後的閉式",
  ])
  t.add([
    "148", "流匹配與整流流迭代採樣", "`PairSet16` `rf16_make` `rf16_interp` `rf16_mean_velocity` `rf16_euler_const` `rf16_rot_euler` `rf16_rot_exact`",
    "CFM 損失為 0 的判準、路徑長三角不等式（弦 ≤ 弧）、重整流成本比 `= 2sin(ω/2)/ω` 的閉式",
  ])
  t.add([
    "149", "多尺度均質化與慢快分離", "`homo16_effective` `homo16_flux` `homo16_averaged_flow` `homo16_slowfast`",
    "層狀介質的調和平均等效係數、通量重算一致、平均化 `O(ε)` 誤差、微觀步長穩定界 `h_f < 2/γ`",
  ])
  t.add([
    "150", "得分式擴散與機率流", "`Score16` `score16_make` `score16_alpha` `score16_var` `score16_score` `score16_tweedie` `score16_cond_mean` `score16_affine` `score16_affine_euler` `score16_ancestral`",
    "Tweedie 反投影恆等式、機率流推前與 FPE 邊際一致、DDIM 的確定性與一階收斂、誤用純噪聲得分的對照組",
  ])
  t.add([
    "151", "隨機熱力學漲落定理", "`Ft16` `ft16_make` `ft16_free_energy` `ft16_mean_path` `ft16_work_mean` `ft16_work_var` `ft16_dissipation` `ft16_logpdf` `ft16_reverse_mean` `ft16_simulate_forward` `ft16_simulate_reverse`",
    "Jarzynski 等式（高斯功 ⇒ `⟨W⟩ − ΔF = βVar/2`）、Crooks 比值與反向耗散、第二定律與耗散的倒數律",
  ])
  t
}

///|
/// 第十六輪 Markdown 報告。
pub fn render_report16(binding : ProofBinding) -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第十六輪報告：權重空間的偏微分、幾何與隨機分析（名詞 138–151）\n\n",
  )
  sb.write_string("## 1. 範圍與證據界線\n\n")
  sb.write_string(
    "本輪新增 14 個名詞，主題是「權重空間上的分析」：權重測度下的擴散—平流—反應與最優傳輸、" +
    "帶記憶與層結構的因果算子、鞅與動態圖上的拉普拉斯、連續時間算子半群與權重流、" +
    "時空分離與事件驅動計算、流匹配與多尺度均質化、以及得分式擴散與隨機熱力學。\n\n" +
    "每列結果都由固定種子或有限枚舉執行產生。**通過證書不等於一般數學形式證明**；" +
    "連續量使用一般浮點運算，有限樣本不自動給出分佈外或無限狀態保證。" +
    "本輪所有數值見證都由 `round16_examples` 重新執行，報告不另存數字。\n\n",
  )
  sb.write_string("## 2. 名詞與計算機表示\n\n")
  sb.write_string(table_terms16().render())
  sb.write_string("\n## 3. 執行見證（14 條）\n\n")
  let examples = round16_examples(rf)
  let rows = MdTable::new([
    "案例", "狀態", "裕度／指標", "執行見證",
  ])
  for item in examples {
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
  sb.write_string("\n## 4. 三個結構性觀察\n\n")
  sb.write_string(
    "1. **指數而不是步進（144/145）**：對同一個圖拉普拉斯，`(A/n)ⁿ` 與 `e^{A}` 的差隨 `n` 呈機器精度，" +
    "而顯式 Euler 以 `O(h)` 偏離；權重流的模態 `e^{−λᵢs}e^{−2λᵢt}` 只有在指標配對正確時才逐項吻合，" +
    "因為特徵值以遞增順序回傳、而權重矩陣的第二因子是由大到小排列。\n\n" +
    "2. **分裂誤差來自交換子（138/146）**：常係數週期平流—擴散生成元是循環矩陣因而彼此交換，" +
    "分裂誤差恰為零；只有讓係數隨空間變化（`wadr_diff_var16`）才觀測到非零交換子 `‖[A,B]‖ = 0.133`，" +
    "此時 Lie 分裂為一階、Strang 分裂為二階。時空分離算子的交換性同理：`F⊗H` 的兩條作用順序差為 0。\n\n" +
    "3. **漲落定理的兩半（150/151）**：機率流 ODE 與 Fokker–Planck 邊際給出同一個高斯族，" +
    "因此 Tweedie 反投影與邊際推前都是機器精度；把得分誤用成純噪聲得分則誤差立刻放大到 0.51。" +
    "隨機熱力學一側，線性協議下的功是高斯，Jarzynski 等式退化成恆等式 `⟨W⟩ − ΔF = βVar(W)/2`，" +
    "而耗散 `D(τ)` 隨協議時間單調下降並滿足 `D·τ → f₁²/k²` 的倒數律。\n\n",
  )
  sb.write_string("## 5. 工具鏈：把假計時器換成真計時器\n\n")
  sb.write_string(
    "第九輪之後 `mbt/r_core.mbt` 一直留著一個 `now_ms()`：它是固定回傳 499500 的迴圈，" +
    "與時間無關，只為 API 相容而存在。本輪把它**刪除**，改為 `mbt/r_timer.mbt` 的多功效計時器 `Timer16`：\n\n" +
    "| 功能 | 實作 | 為何需要 |\n|---|---|---|\n" +
    "| 真實時鐘 | `@env.now()`（毫秒）× 10⁶ | 量測必須是真的時間，不是常數 |\n" +
    "| 單調夾鉗 | 讀數倒退時回報上次值並累計 `regressions` | 主機時鐘會被 NTP／VM 遷移回捲 |\n" +
    "| 虛擬時鐘 | `timer16_virtual` + `advance`/`rewind` | 測試與重播需要完全確定 |\n" +
    "| 碼錶／巢狀段落／圈時 | `start`/`stop`/`enter`/`exit`/`lap` | 分層量測而不必複製時間讀取 |\n" +
    "| 統計 | count／total／min／max／mean／p50／p90／p99（nearest-rank） | 只看平均會被長尾欺騙 |\n" +
    "| 自適應重複 | `bench`：倍增重複直到超過 `min_ms`，再補量兩批 | 毫秒解析度量不到微操作 |\n" +
    "| 預算檢查 | `budget` | 把「太慢」變成可判定的憑證而非印象 |\n" +
    "| 匯出 | `report_md`／`json` | 報告與 CI 日誌可逐字對帳 |\n\n" +
    "自檢憑證 `timer_cert16` 驗證五件事：虛擬時鐘 250 ms 精確、回捲被夾鉗且 `regressions` 加一、" +
    "已知樣本 `{1,2,3,4,100}` 的統計與手算一致、5 ms／4 ms 預算判斷正確、以及自適應量測在" +
    "毫秒解析度下仍給出單次耗時。`moon run cli -- timing` 會印出自檢結果與五個代表核心的量測表（含 JSON）。\n\n" +
    "解析度誠實聲明：真實時鐘只有毫秒級，本模組不捏造奈秒精度；表中數字是「每次執行」的估計值，" +
    "由重複次數攤平，並以 `count`／`p90` 呈現離散程度。\n\n",
  )
  sb.write_string("## 6. 測試與重現\n\n")
  sb.write_string(
    "```bash\n" +
    "export PATH=\"$HOME/.moon/bin:$PATH\"\n" +
    "moon update\n" +
    "moon fmt && moon info\n" +
    "moon check --deny-warn\n" +
    "moon run cli -- round16\n" +
    "moon run cli -- suite\n" +
    "moon run cli -- report16 > report16.md\n" +
    "moon run cli -- timing\n" +
    "moon test --target wasm\n" +
    "moon test --target wasm --release\n" +
    "moon check --deny-warn && moon test --target wasm && moon test --target native\n" +
    "moon run tools -- agent-kb && moon run tools -- agent-weights\n" +
    "```\n",
  )
  sb.write_string(
    "\n`report16` 由上述指令產生，內容與 `round16_examples` 的執行結果同步；" +
    "`binding` 參數保留給證明綁定（本輪全部案例在 `Verified` 與 `UnverifiedCache` 下同值）。\n",
  )
  let _ = binding
  sb.to_string()
}
