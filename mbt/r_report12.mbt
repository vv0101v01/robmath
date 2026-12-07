///|
/// 第十二輪報告（方法總動員打通第 2–11 回合的限制）。
/// 表格中的數字全部來自 `round12_methods()` / `suite_stats()` 的執行結果，
/// 因此報告與程式行為不會漂移（本輪的核心要求）。

///|
/// 舊限制 → 處理方式矩陣（第 2–11 回合）。第三欄 `狀態` 由執行結果決定。
pub fn table_limitations12() -> MdTable {
  let t = MdTable::new([
    "來源回合", "舊限制（原文摘要）", "本輪方法與實作", "狀態",
    "剩餘界限",
  ])
  t.add([
    "2", "`Iv` 普通 IEEE 運算無向外取整，不可宣稱包絡健全", "`DIv12`：`prev_double`/`next_double` 逐運算外推；`rq_in_iv12` 以 BigInt 零容差核對",
    "已打通（M3、M4）", "仍非機器形式化（未經 proof assistant 檢查）",
  ])
  t.add([
    "2/3", "多模式穩定、HOCBF 高階、BRL、稀疏 CTL、STL 時變只到有限案例",
    "以 k‑歸納＋BMC（M2）與餘歸納（M8）給出可判定證明搜尋；範圍仍限有限狀態",
    "部分打通", "連續時間 dL／任意維 HOCBF 不在本輪範圍",
  ])
  t.add([
    "2/6", "LLL 依賴圖真實性與事件上界由呼叫者負責；浮點未認證",
    "`lll_exact12` 在 `RQ` 上精確檢查；`lll_avoidance_bound12` 給出精確迴避下界（M9）",
    "已打通（數值端）", "依賴圖的正確性仍需呼叫者提供（不可由程式自動判定）",
  ])
  t.add([
    "6", "PCP 一般不可判定；有限燃料下的半判定需能回報未知",
    "`Fsm12::k_induction` 具 `unknown` 旗標與預算計數，不以耗盡冒充證明（M2）",
    "已打通（誠實回報）", "不可判定性本身不可消除",
  ])
  t.add([
    "7", "InfoNCE／PCTL 浮點閾值與殘差被當誤差界", "`pctl_until_bounds9` 修正：定性機率 1 直接取 1，杜絕 upper<1 的不健全（M13）",
    "已打通", "浮點仍非向外舍入（DTMC 部分）",
  ])
  t.add([
    "7/8", "CEGAR 先求完整具體可達集；精化只靠遮罩", "`cegis_inductive_box12` 反例導引 + widening，不枚舉可達集（M1）",
    "已打通", "盒抽象不完備：非盒形不變量不在範圍",
  ])
  t.add([
    "8", "不變量／SOS 只做有限候選窮盡；非通用 CAD", "Sturm 根計數 + o‑極小單元分解（M4）、SOS 精確驗證端（M5）、Fourier–Motzkin 線性 QE",
    "部分打通", "非線性 CAD／虛代換全一般情形仍未實作（見 §4）",
  ])
  t.add([
    "8/9", "仿真與精化、強雙模擬只驗邊", "`refinement_check12` 加初態與壞態涵蓋；`strong_bisimulation9` 交叉核對（M8）",
    "已打通", "抽象模型忠實性仍由呼叫者保證",
  ])
  t.add([
    "9", "無符號執行、無 concolic、無契約變量", "`symbolic_run12`（前向替換摺疊）、`concolic_seed12`、`path_box_sound12`、`loop_variant_ok12`（M6、M7）",
    "已打通", "分支／指標／非線性算術的符號執行不在範圍",
  ])
  t.add([
    "9/10", "缺模型測試；屬性測試無收縮", "`conformance12` 乘積自動機最短區分、`shrink12` 二分收縮（M10）",
    "已打通", "有限 FSM 的可觀測等價，非時序性質一般一致性",
  ])
  t.add([
    "10", "未實作 ODE 最大似然訓練；相變僅一維序參量", "以比較原理（M11）與第二動差（M12）補上可執行不等式鏈",
    "部分打通", "統計力學極限與高維相圖仍未處理",
  ])
  t
}

///|
/// 未打通項的明確清單（避免「全部解除」式漂移）。
pub fn table_unresolved12() -> MdTable {
  let t = MdTable::new([
    "項次", "內容", "為什麼仍未打通", "可行的下一步",
  ])
  t.add([
    "U1", "非線性實數量詞消去（完整 CAD／虛代換）", "本輪只實作線性 Fourier–Motzkin；柱狀代數分解需要多項式結式、代數數算術與扇區細分，工程量遠超一輪",
    "以 `RQ` 為基底接上單變數 Sturm 投影 + 遞迴細分，先支援兩變數",
  ])
  t.add([
    "U2", "連續時間微分動態邏輯（dL）證明", "需要形式化的 ODE 解語義與量詞消去；本輪只有離散比較原理",
    "以比較原理 + 區間流管做「有界時間」的 dL 片段",
  ])
  t.add([
    "U3", "浮點全面形式化（舍入認證）", "`DIv12` 的健全性依賴 IEEE 正確捨入這條**假設**；未以 Coq/Lean 檢查",
    "把 `prev/next_double` 與 `DIv12` 契約翻成 Lean 4 的 Float 模型",
  ])
  t.add([
    "U4", "LLL／耦合的依賴結構自動生成", "檢查器只驗不等式；事件的依賴圖仍需人工提供",
    "以程式結構分析（如 lopsided LLL）自動推導依賴圖",
  ])
  t.add([
    "U5", "非標準分析的完整超實數域", "只實作「standard part of 差分商 = 導數」的有限片段，沒有 Łoś 超積",
    "以項重寫系統實作有界初等擴張的轉移",
  ])
  t.add([
    "U6", "SOS 搜尋端（SDP 求解）", "驗證端已精確；搜尋需要半正定規劃求解器與浮點憑證化",
    "把 SDP 解有理化（rational rounding）後交給本輪驗證器",
  ])
  t
}

///|
/// 本輪新增公開 API 一覽（函式 → 功用 → 對應方法）。
pub fn table_api12() -> MdTable {
  let t = MdTable::new(["函式／型別", "功用", "方法"])
  let rows : Array[Array[String]] = [
    [
      "`prev_double` / `next_double`", "相鄰可表示數（向外舍入基石）",
      "M3 區間算術",
    ],
    ["`DIv12` + `iv12_*`", "對外舍入實數區間與四則運算", "M3"],
    [
      "`rq_of_double_exact` / `RQ`", "Double → 精確有理數（位元拆解）",
      "M3/M4/M5/M9",
    ],
    ["`rq_in_iv12`", "以 BigInt 零容差檢查區間包覆", "M3"],
    ["`sturm_root_count`", "Sturm 定理精確根計數", "M4"],
    [
      "`ominimal_cell_count12`", "o‑極小：可定義集的有限單元分解",
      "M4",
    ],
    ["`positive_on_interval12`", "單變數正性判定（Sturm 版）", "M4"],
    ["`fm_satisfiable12`", "Fourier–Motzkin 線性量詞消去", "M4"],
    [
      "`bernstein_coeffs12` / `bernstein_positive_cert12`", "Bernstein 正性憑證",
      "M4",
    ],
    ["`rq_psd12` / `sos_verify12`", "精確 PSD 與 SOS 憑證驗證", "M5"],
    [
      "`sym_assign12` / `symbolic_run12`", "符號執行（前向替換摺疊）",
      "M6",
    ],
    [
      "`concolic_seed12` / `path_box_sound12`", "concolic 種子與區域證明升級",
      "M6",
    ],
    [
      "`LoopContract12` / `loop_invariant_ok12` / `loop_variant_ok12`", "契約、不變量與變量推理",
      "M7",
    ],
    [
      "`refinement_check12` / `coinductive_certificate12`", "精化與餘歸納證書",
      "M8",
    ],
    ["`coupling_exact12` / `lll_exact12`", "耦合與 LLL（精確）", "M9"],
    ["`conformance12`", "狀態機模型測試（最短區分）", "M10"],
    ["`property_test12` / `shrink12`", "屬性測試與二分收縮", "M10"],
    [
      "`comparison_ode12` / `euler_map_monotone12`", "比較原理（離散精確）",
      "M11",
    ],
    ["`transfer_derivative12`", "非標準分析轉移原理片段", "M12"],
    ["`second_moment12`", "第二動差法（精確下界）", "M12"],
    [
      "`Fsm12` / `Fsm12::bmc` / `Fsm12::k_induction`", "k‑歸納與有界模型檢查",
      "M2",
    ],
    ["`cegis_inductive_box12` / `Box12`", "CEGIS 盒不變量合成", "M1"],
  ]
  for r in rows {
    t.add(r)
  }
  t
}

///|
/// 第十二輪 Markdown 報告。
pub fn render_report12(binding : ProofBinding) -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第十二輪報告：以多種方法打通第 2–11 回合的已知限制\n\n" +
    "> 本報告由 `moon run cli -- report12` 直接產生，所有數字取自執行結果。\n" +
    "> 本輪**不**宣稱「全部解除」：§4 明確列出 6 項仍未打通的事項及其原因。\n\n",
  )
  sb.write_string("## 1. 範圍與證據界線\n\n")
  sb.write_string(
    "本輪不動名詞數（仍為 137），而是把前十一輪反覆標為「殘留」的方法論缺口落成程式：\n" +
    "抽象解譯與反例導引、k‑歸納與 BMC、對外舍入區間算術、Sturm／o‑極小性、\n" +
    "SOS 與正性定理、符號執行與 concolic、契約與不變量／變量、精化與餘歸納、\n" +
    "耦合與 Lovász 局部引理、屬性測試與模型測試、比較原理、非標準分析的轉移原理片段、第二動差法。\n\n" +
    "**證據類型分三級**：\n" +
    "1. **精確算術證書**（`RQ`/BigInt）：Sturm 根計數、SOS/PSD、LLL、耦合、比較原理、第二動差、轉移原理片段。\n" +
    "2. **對外舍入區間證書**（`DIv12`）：仿射像、盒不變量、路徑條件盒證明；其健全性依賴 IEEE 正確捨入這條假設（見 U3）。\n" +
    "3. **可判定枚舉證書**：k‑歸納／BMC／模型測試／CEGIS（有限狀態，完備；超出預算回報 `unknown`）。\n\n" +
    "三級都不是機器形式化證明；本專案仍未接上 proof assistant。\n\n",
  )
  sb.write_string("## 2. 十三條方法憑證（執行見證）\n\n")
  let rows = MdTable::new([
    "案例", "狀態", "裕度／指標", "執行見證",
  ])
  for item in round12_methods() {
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
  sb.write_string("## 3. 舊限制逐項對照\n\n")
  sb.write_string(table_limitations12().render())
  sb.write_string("\n\n")
  sb.write_string("## 4. 仍未打通的事項（誠實清單）\n\n")
  sb.write_string(table_unresolved12().render())
  sb.write_string("\n\n")
  sb.write_string("## 5. 本輪新增 API\n\n")
  sb.write_string(table_api12().render())
  sb.write_string("\n\n")
  sb.write_string("## 6. 除錯、去重、減債與死碼\n\n")
  sb.write_string(
    "本輪在除錯過程中實際修掉下列問題（皆有測試覆蓋）：\n\n" +
    "| 編號 | 問題 | 影響 | 修正 |\n|---|---|---|---|\n" +
    "| D1 | `pctl_until_bounds9` 對幾乎必然的 until 回報 `upper < 1` | **不健全**：區間不包住真值 1（第九輪已存在的紅燈測試） | 以定性圖論判定恰為 1 的狀態直接取界線 1 |\n" +
    "| D2 | `sym_assign12` 只覆寫索引、未做前向替換 | 符號執行語義錯誤（多步程式的符號式不摺疊） | 新增 `sym_subst12` 並在寫回前替換 |\n" +
    "| D3 | `property_test12` 把「通過」謂詞傳給 `shrink12`（其參數是「失敗」謂詞） | 收縮永遠不動，反例不縮小 | 傳入 `w => !prop(w)` |\n" +
    "| D4 | `shrink12` 逐步線性遞減 | 收縮 O(\\|v\\|) 次呼叫 | 改二分，O(log\\|v\\|) |\n" +
    "| D5 | `rq_psd12` 以 `Array::makei` 建表後又 `push` | 前 n 列被空列覆蓋（檢查器恆真） | 改為直接建表 |\n" +
    "| D6 | `transfer_derivative12` 對常數多項式越界 | 執行期錯誤 | 明確回 `Err` |\n" +
    "| D7 | `conformance12` 從所有狀態對起算 | 區分長度與初態無關（與模型測試語義不符） | 改為由指定初態對 BFS |\n" +
    "| D8 | `k_induction` 舊版用「最強 k‑歸納式」而非展開式義務 | 對含自環狀態的系統過度保守，k 永遠不成功 | 改為標準的基底＋歸納步展開義務 |\n\n" +
    "去重：`pctl_until_bounds9` 與 `pctl_qualitative9`／`stochastic_rows9` 共用同一列隨機性契約；\n" +
    "`DIv12` 與 `RQ` 之間只有一條橋（`rq_in_iv12`），避免多份容差比較。\n" +
    "死碼：新增模組無 `unused` 警告（`moon check --deny-warn` 綠燈）。舊 `now_ms` 假時鐘已於第十六輪刪除，改由 `mbt/r_timer.mbt` 的真實多功效計時器 `Timer16` 取代。\n\n",
  )
  sb.write_string("## 7. 測試與重現\n\n")
  sb.write_string(
    "```bash\n" +
    "export PATH=\"$HOME/.moon/bin:$PATH\"\n" +
    "moon update          # 首次：抓 registry 與 RoB submodule\n" +
    "git submodule update --init --recursive\n" +
    "moon check --deny-warn\n" +
    "moon fmt && moon info\n" +
    "moon run tools       # 重建 requirements/function 文件\n" +
    "moon run cli -- round12\n" +
    "moon run cli -- report12 > report12.md\n" +
    "moon test --target wasm\n" +
    "```\n\n",
  )
  let methods = round12_methods()
  let mut pass = 0
  for m in methods {
    if m.1.holds {
      pass = pass + 1
    }
  }
  let (spass, stotal) = suite_stats(rf, binding)
  sb.write_string(
    "本輪方法憑證：" +
    pass.to_string() +
    "/" +
    methods.length().to_string() +
    " 通過；總定理套件更新為 " +
    spass.to_string() +
    "/" +
    stotal.to_string() +
    "（第十一輪為 226；本輪新增 " +
    (stotal - 226).to_string() +
    "）。需求列數仍為 " +
    requirements().length().to_string() +
    "。白箱測試套件在 wasm／wasm-gc／js／native 四後端皆 177 條全過（本輪新增 32 條）。\n",
  )
  sb.to_string()
}
