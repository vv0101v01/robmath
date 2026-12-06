///|
/// 第十四輪報告：把 U1–U6 的「靜態分析器 / 原對偶內點法 / Sylvester 結式與判別式 /
/// 自動化不變量迴圈 / 截斷多項式代數」五條路線落成程式，並由執行結果產生報告。
///
/// 報告中的每個數字都取自 `round14_methods()` 的執行結果，因此不會與行為漂移。

///|
/// 第十四輪的五條方法憑證。
pub fn round14_methods() -> Array[(String, Cert)] {
  [
    ("M14 靜態分析器（U4）", static_analysis_cert14()),
    ("M15 Sylvester 結式／判別式（U1 局部）", resultant_cert14()),
    (
      "M16 自動化不變量推導迴圈（U2 局部）",
      invariant_loop_cert14(),
    ),
    ("M17 截斷多項式代數 ℚ[ε]/(εᵏ)（U5 取代）", rho_cert14()),
    ("M18 原對偶內點法／SOS 搜尋端（U6）", ipm_cert14()),
  ]
}

///|
/// 第十四輪方法數。
pub fn round14_method_count() -> Int32 {
  round14_methods().length()
}

///|
/// U1–U6 在第十四輪之後的狀態矩陣。
///
/// 第四欄是**本輪誠實的結論**（不是「已全部打通」）：
/// `打通` / `局部打通` / `取代` / `未動`。
pub fn table_unresolved14() -> MdTable {
  let t = MdTable::new([
    "編號", "原始問題（report12 §4）", "本輪做法", "狀態", "殘留",
  ])
  t.add([
    "U1", "非線性實數量詞消去（完整 CAD／虛代換）", "`sylvester_matrix14` / `bareiss_det14` / `resultant14` / `discriminant14`：在 `RQ` 上精確判定共同根與重根，並以 Bézout 恆等式與 Sturm 交叉核對",
    "局部打通", "一般半代數集的柱狀分解、代數數算術、扇區細分仍未實作",
  ])
  t.add([
    "U2", "連續時間微分動態邏輯（dL）證明", "`derive_invariant14`：模板×係數網格產生候選 → 精確李導數 → M5 平方見證 → 反例導引；`dl79_link14` 與 DL79 盒模態雙端驗收",
    "局部打通", "ODE 流語義與連續時間完備性未形式化；僅二次型模板族",
  ])
  t.add([
    "U3", "浮點全面形式化（捨入認證）", "第十三輪已證整數區間的 `midpoint` / `midpoint_error`；本輪沿用 `DIv12`→`IntervalQ14` 精確嵌入",
    "局部（沿用十三輪）", "IEEE‑754 正確捨入本身仍未形式化",
  ])
  t.add([
    "U4", "LLL／耦合的依賴結構自動生成", "`dependence_from_effects14`（RAW/WAR/WAW 自動推導 + 迴圈攜帶邊）、`has_bad_cycle14`（三色 DFS 找環）、`abstract_interpret14`（精確有理區間抽象解譯）、`coupled_events_auto14`、`state_space_bound14`",
    "打通", "依賴圖的來源仍是「每個區塊的讀／寫集合」；不解析 MoonBit 原始碼本體",
  ])
  t.add([
    "U5", "非標準分析的完整超實數域", "**取代**：`ℚ[ε]/(εᵏ)` 截斷多項式代數——無窮小冪零、精確有理、可判定；`derivative_via_eps14` 與符號求導逐點核對，`transfer_principle14` 給出轉移原理的有限形式",
    "取代", "`ℚ[ε]/(εᵏ)` 不是 `*ℝ`：`ε` 冪零不可逆，故「`1/ε` 為無窮大」不在模型內；Łoś 超積仍未實作",
  ])
  t.add([
    "U6", "SOS 搜尋端（SDP）", "`solve_lmi_center14`（原對偶牛頓路徑跟隨，`RQ` 精確）、`ldl_pivots14` / `mat_pos_def14`、`sos_search14` / `sos_search_homog2_14`：**搜尋** Gram 矩陣並交回 `rq_psd12` 重驗",
    "打通（小規模）", "不是完整 SDP 求解器：無無窮步收斂證明、無稀疏大規模化；規模上限見 §3",
  ])
  t
}

///|
/// 第十四輪的 trusted surface（誠實列出的假設邊界）。
pub fn trusted_surface14() -> Array[(String, String)] {
  [
    (
      "依賴圖的輸入", "`Effect14` 的讀／寫集合由呼叫者提供；本模組不解析 MoonBit 原始碼，故「效應清單是否完備」仍是人工責任",
    ),
    (
      "抽象解譯", "只有 `+ − ×` 與護衛式；無除法、無函式呼叫、無迴圈不動點迭代（`join` 已提供但未自動迭代）",
    ),
    (
      "內點法", "有限步牛頓路徑跟隨 + 精確有理算術；回傳的可行點**一定**被 `mat_pos_def14` 再驗一次，但「找到」不等於「最優」",
    ),
    (
      "SOS 搜尋", "只處理 1–2 變數、二次齊次與一維二次款；一般 Gram 矩陣的 SDP 不在範圍",
    ),
    (
      "ℚ[ε]/(εᵏ)", "冪零無窮小模型：`ε` 不可逆，故沒有無窮大元素；`is_unlimited` 恆為 false 是**模型事實**而非缺陷",
    ),
    (
      "結式", "Bareiss 消去在有理數上精確；但「結式=0 ⇔ 有共同根」依賴代數閉包，實根個數仍需 Sturm（已交叉核對）",
    ),
  ]
}

///|
/// 第十四輪報告（Markdown）。所有數字來自執行結果。
pub fn render_report14() -> String {
  let sb = StringBuilder()
  sb.write_string(
    "# 第十四輪報告：五條路線打通／局部打通／取代 U1–U6\n\n",
  )
  sb.write_string(
    "> 本報告由 `moon run cli -- report14` 直接產生，所有數字取自執行結果。\n" +
    "> 本輪**不**宣稱 U1–U6 全部解除：§4 逐條列出「打通／局部打通／取代／未動」與殘留。\n\n",
  )
  sb.write_string("## 1. 本輪做了什麼\n\n")
  sb.write_string(
    "| 新增模組 | 內容 | 對應 |\n|---|---|---|\n" +
    "| `mbt/r_static14.mbt` | 精確有理區間抽象解譯、效應→依賴自動推導、三色 DFS 找環、Lovász 自動化、狀態空間上界 | U4 |\n" +
    "| `mbt/r_resultant14.mbt` | Sylvester 矩陣、Bareiss 無分數行列式、結式、判別式、Bézout 交叉核對 | U1（局部） |\n" +
    "| `mbt/r_loop14.mbt` | 精確有理多項式、李導數、模板×網格候選產生、反例導引、DL79 接線 | U2（局部） |\n" +
    "| `mbt/r_rho14.mbt` | `ℚ[ε]/(εᵏ)` 截斷多項式代數、ε-求導、轉移原理有限形式 | U5（取代） |\n" +
    "| `mbt/r_ipm14.mbt` | LDLᵀ 精確主元、原對偶牛頓路徑跟隨、SOS 搜尋端 | U6 |\n\n",
  )
  sb.write_string("## 2. 五條方法憑證（執行見證）\n\n")
  let rows = MdTable::new([
    "案例", "狀態", "裕度／指標", "執行見證",
  ])
  for item in round14_methods() {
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
  sb.write_string("\n\n")
  sb.write_string("## 3. U1–U6 逐條對照\n\n")
  sb.write_string(table_unresolved14().render())
  sb.write_string("\n\n")
  sb.write_string("## 4. trusted surface（誠實邊界）\n\n")
  let ts = MdTable::new(["項目", "界線"])
  for pair in trusted_surface14() {
    ts.add([pair.0, pair.1])
  }
  sb.write_string(ts.render())
  sb.write_string("\n\n")
  sb.write_string("## 5. 為什麼這樣分割 U1/U2/U5\n\n")
  sb.write_string(
    "U1 的完整 CAD 需要多項式結式 + 代數數算術 + 扇區細分三件套。本輪把**最硬的算術核心**\n" +
    "（結式／判別式，Bareiss 精確、Bézout 交叉核對）落地並接上既有 Sturm（M4）：\n" +
    "因此「兩多項式是否有共同實根」「多項式是否有重根」現在是可判定的。剩下的\n" +
    "「一般半代數集投影」才需要 CAD 本體。\n\n" +
    "U2 的完整 dL 需要 ODE 流語義。本輪改把「找不變量」自動化：候選產生 → 精確李導數 →\n" +
    "M5 驗證 → 反例導引，並要求 DL79 的盒模態也同時通過。這證的是「`V` 沿 `f` 不增」這個\n" +
    "**充分條件**，不是「ODE 解不出界」。\n\n" +
    "U5 的完整 `*ℝ` 需要超濾子與 Łoś 定理。本輪以 `ℚ[ε]/(εᵏ)` **取代**其中的計算內容：\n" +
    "無窮小、標準部分、`f'(x)` 取 `f(x+ε)` 的 `ε` 係數、轉移原理的有限形式都在這個環裡\n" +
    "完全嚴格且可判定。代價是「無窮大元素不存在」（`ε` 冪零不可逆）——這條界線寫在 §4。\n\n",
  )
  sb.write_string("## 6. 除債與清死碼\n\n")
  sb.write_string(
    "見 [docs/status.md](docs/status.md) 的「本輪除債」段落：本輪移除死表格函式、\n" +
    "統一字串建構子、把重複的「精確有理多項式」宣告拆到共用別名，並補齊註解。\n\n",
  )
  sb.write_string("## 7. 重現\n\n")
  sb.write_string("```bash\n")
  sb.write_string("moon check --deny-warn          # 0 警告 0 錯誤\n")
  sb.write_string(
    "moon run cli -- round14         # 五條方法憑證逐條輸出\n",
  )
  sb.write_string("moon run cli -- suite           # 定理套件總數\n")
  sb.write_string("moon test --target all          # 四後端白箱測試\n")
  sb.write_string(
    "moon prove                      # 第十三輪的形式證明仍須全過\n",
  )
  sb.write_string("```\n")
  sb.to_string()
}
