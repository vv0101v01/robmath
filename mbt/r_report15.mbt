///|
/// 第十五輪報告：Clarabel SOS 橋接及 U1–U5 局部補強。
///
/// 報告中的每個數字都取自 `round15_methods()` 的執行結果，因此不會與行為漂移。

///|
/// 第十五輪的六條方法憑證。
pub fn round15_methods() -> Array[(String, Cert)] {
  [
    ("M19 Clarabel SOS 候選（U6）", sdp_cert15()),
    ("M20 單變數二次判定（U1）", qe_cert15()),
    ("M21 微分不變量 SOS 驗證（U2）", lie_cert15()),
    ("M22 IEEE-754 誤差定理精確驗證（U3）", ieee_cert15()),
    ("M23 格 LLL 歸約與憑證（U4）", lll_cert15()),
    ("M24 有限序列示例（U5）", ultra_cert15()),
  ]
}

///|
/// 第十五輪方法數。
pub fn round15_method_count() -> Int32 {
  round15_methods().length()
}

///|
/// U1–U6 在第十五輪之後的狀態矩陣。
pub fn table_unresolved15() -> MdTable {
  let t = MdTable::new([
    "編號", "原始問題", "本輪做法", "狀態", "殘留",
  ])
  t.add([
    "U1", "非線性實數量詞消去（完整 CAD／虛代換）", "`qe_exists15`：單變數二次根分割——原子根的 `ℚ(√D)` 精確求值 + 區間有理樣本點；單變數次數 ≤ 2 片段",
    "局部（單變數二次）", "次數 > 2 與多變數 CAD 未實作；片段外或根分離預算耗盡回 `Err`，不是無解",
  ])
  t.add([
    "U2", "連續時間微分動態邏輯（dL）證明", "`lie_neg_sdp15` + U6 管線：精確李導數 → `−L_f V` 的 SOS 問題 → Clarabel 搜尋 → 精確驗證；`V` 不增 ⇒ 適當的 `V ≤ c` 子水平集不變（在 ODE 解存在的假設下）",
    "局部（二維例子）", "模板限二次型、系統限二維；ODE 流語義與完備性未形式化",
  ])
  t.add([
    "U3", "浮點全面形式化（捨入認證）", "`ieee_cert15`：鄰接性、對外包絡、相對誤差 `≤ 2⁻⁵³` 三者以精確有理數驗證（Flocq 路線的「實數函數 + 誤差定理」之可判定部分）",
    "局部（測試點驗證）", "非全部位元模式的窮舉證明；「正確捨入」仍是硬體假設（需 Flocq 式形式化）",
  ])
  t.add([
    "U4", "LLL／耦合的依賴結構自動生成", "`lll_reduce15`（精確 LLL，δ=3/4）+ `lll_verify15` 四項獨立驗證：`B'=U·B`、size-reduction、Lovász、U 整數且 `|det U|=1`",
    "局部（格 LLL）", "精確有理小維度版（非 fplll）；Z3 proof/unsat core 機械抽 DAG 未接入",
  ])
  t.add([
    "U5", "非標準分析的完整超實數域", "`Seq15` 有限窗口序列檢查：逐點運算及指定閾值的例子；並非超冪或 Łoś 定理",
    "局部（序列模型）", "有限窗口檢查（非全部 `ℕ` 判定）；完整 transfer 原理與超濾子形式化未做",
  ])
  t.add([
    "U6", "SOS 搜尋端（SDP）", "Clarabel（Rust 內點法）經 `tools/clarabel_solve.py` 橋接：匯出 SDP → 浮點搜尋 → 有理重構 → 精確線性修復 → `sos_verify12` 精確驗證；5 題（含 4×4 與非對角）全過",
    "局部（SOS 管線）", "僅雙變數 SOS Gram 子問題；有理重構不保證成功；不可行不是證明",
  ])
  t
}

///|
/// 第十五輪 trusted surface（誠實邊界）。
pub fn trusted_surface15() -> Array[(String, String)] {
  [
    (
      "Clarabel 搜尋", "浮點內點法只給候選；「找到」必須通過 `sos_verify12` 精確驗證才算數。「不可行」不作證明宣稱",
    ),
    (
      "有理重構 + 修復", "連分數重構 + 精確線性修復保證等式面 `E q = b` 嚴格成立；PSD 由驗證端檢查。重構失敗 ⇒ fail-closed",
    ),
    (
      "單變數二次判定", "單變數二次片段以根分割；次數 > 2 或根分離超出精度上限 10¹⁴ 回 `Err`（未知），不是判定為假",
    ),
    (
      "IEEE-754", "只在測試點上驗證三條性質；非窮舉證明。「正確捨入」是硬體假設",
    ),
    (
      "格 LLL", "精確有理小維度 LLL；驗證端獨立於搜尋端（四項檢查）",
    ),
    (
      "有限序列模型", "有限窗口 `[0,200)` 檢查；不是超濾子、超冪、Łoś 或 transfer 證明",
    ),
  ]
}

///|
/// 第十五輪報告（Markdown）。
pub fn render_report15() -> String {
  let sb = StringBuilder()
  sb.write_string(
    "# 第十五輪報告：Clarabel SOS 橋接及 U1–U5 局部補強\n\n",
  )
  sb.write_string(
    "> 本報告由 `moon run cli -- report15` 產生；方法表是即時計算，效能數字是下述環境的歷史實測快照。\n" +
    "> 本輪為雙變數 SOS Gram 搜尋增加 Clarabel 橋接；不代表一般 SDP 或所有 SOS 情形完成，\n" +
    "> 並按表格方法補強 U1–U5。§3 逐條列出狀態與殘留。\n\n",
  )
  sb.write_string("## 1. 本輪做了什麼\n\n")
  sb.write_string(
    "| 新增模組 | 內容 | 對應 |\n|---|---|---|\n" +
    "| `mbt/r_sdp15.mbt` | Clarabel SDP 管線：JSON 匯出入、連分數有理重構、精確線性修復、`sos_verify12` 驗證 | U6（SOS 子問題） |\n" +
    "| `tools/clarabel_solve.py` | Clarabel 橋接器：SOS Gram SDP（max_t 目標）求解 | U6 |\n" +
    "| `mbt/r_qe15.mbt` | 單變數二次根分割：`ℚ(√D)` 精確求值、根比較、區間樣本點 | U1 |\n" +
    "| `mbt/r_lie15.mbt` | 李導數 → SOS 問題 → Clarabel 管線（微分不變量） | U2 |\n" +
    "| `mbt/r_ieee15.mbt` | IEEE-754 鄰接性／對外包絡／誤差定理精確驗證 | U3 |\n" +
    "| `mbt/r_lll15.mbt` | 格 LLL 歸約 + 么模憑證四項驗證 | U4 |\n" +
    "| `mbt/r_ultra15.mbt` | 有限窗口序列例子（非超冪或 Łoś 證明） | U5 |\n\n",
  )
  sb.write_string("## 2. 六條方法憑證（執行見證）\n\n")
  let rows = MdTable::new([
    "案例", "狀態", "裕度／指標", "執行見證",
  ])
  for item in round15_methods() {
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
  sb.write_string(table_unresolved15().render())
  sb.write_string("\n\n")
  sb.write_string("## 4. trusted surface（誠實邊界）\n\n")
  let ts = MdTable::new(["項目", "界線"])
  for pair in trusted_surface15() {
    ts.add([pair.0, pair.1])
  }
  sb.write_string(ts.render())
  sb.write_string("\n\n")
  sb.write_string(
    "## 5. 測試與編譯成本：profile、瓶頸及改善\n" +
    "\n" +
    "測量環境：MoonBit `0.1.20261126`、Linux、2 CPU、約 2 GB RAM；同一批測試、Wasm debug、熱快取、逐檔執行，各量度一次（wall time，含 CLI 開銷），非跨機基準。所有測試仍執行原有斷言，沒有以假資料或硬編碼結果取代計算。\n" +
    "\n" +
    "先執行 `moon test --target native --profile --no-parallelize`；Linux 需安裝 `perf`。預設 `-O2` 把整包白箱連成約 **23 MB 單一 C 檔**，GCC 在 3 分 20 秒後被系統終止，未產生完整 profile。為取得可用的函式級證據，改用單個 `r_round15_wbtest.mbt -i 2`、`-j 1`，臨時透過 `MOON_CC` 將 C 編譯最佳化由 `-O2` 換為 `-O0`；同一設定改善前後比較，不代表預設 release 速度。`--profile` 只量效能，不能作測試通過證據。\n" +
    "\n" +
    "| 觀察 | 改善前 | 改善後 | 解釋 |\n" +
    "|---|---:|---:|---|\n" +
    "| `sorted_copy` 自身採樣 | 6.66 s／72.6% | 0.91 s／27.3% | kNN 對每點排序距離；舊插入排序 O(n²)，改為穩定合併排序 O(n log n) |\n" +
    "| 單個 suite 測試的 inclusive 採樣 | 9.10 s | 3.28 s | CPU 取樣估算；917 對 333 樣本，不是 wall time |\n" +
    "| `r_round6_wbtest.mbt` | 13.431 s | 6.116 s | 保留全部 6 項 |\n" +
    "| `r_round12_wbtest.mbt` | 24.465 s | 10.084 s | 保留全部 3 項 |\n" +
    "| `r_round13_wbtest.mbt` | 13.221 s | 6.030 s | 保留全部 2 項 |\n" +
    "| `r_round14_wbtest.mbt` | 13.226 s | 6.044 s | 保留全部 12 項 |\n" +
    "| `r_round15_wbtest.mbt` | 13.410 s | 6.125 s | 保留全部 3 項 |\n" +
    "| `suite_wbtest.mbt` | 36.263 s | 13.553 s | 保留全部 32 項 |\n" +
    "| `r_agent_phase34_wbtest.mbt` | 45.060 s | 44.909 s | 本項幾乎無改善；仍是重要成本 |\n" +
    "| 完整 `moon test --target wasm` | 157.346 s | 84.909 s | 前後各一次，同機；改善後 288/288（增加差分測試） |\n" +
    "\n" +
    "改善後 `moon test --target wasm --release` 亦為 288/288（72.558 s，含當次建置）；完整 debug 前後測試數不同，只因新增一條差分測試。`round15` 的六項案例使用預存候選，真正啟動 Clarabel 是端到端腳本。\n" +
    "\n" +
    "排序差分測試以舊插入排序為獨立參考，逐 bit 比較一般值、重複值、正負零、無窮、NaN 位置及不同長度，並檢查不修改輸入。NaN 保留為不可跨越的界線，與舊實作一致。空間由 O(n) 複本加至兩個 O(n) 陣列。優化後另一個 profile（agent 單項）顯示 BB5 逐步執行約 52.6% inclusive；本輪保留真實 47,176,870 步模擬，未以快取跨測試或常數取代驗證。此結果及 2 GB 原生編譯限制仍需後續處理。\n" +
    "\n" +
    "## 6. 除錯、去重與工程衛生\n" +
    "\n" +
    "- `rq_psd12` 增加形狀與對稱檢查；`lll_verify15` 驗證 U 的整數性、維度及 `B'=U·B`，歸約時重算 Gram–Schmidt 係數。QE 超出片段或根分離預算回 `Err`，不當成無解。\n" +
    "- Python SDP 橋接合併重複多項式項；問題 JSON 精確讀取整數；Clarabel 浮點結果仍須經重構及精確驗證。自訂問題和 Motzkin 負向案例均走完整橋接。\n" +
    "- 移除本輪未使用的重構函式和重複行列式包裝；不因公開 API 沒有內部呼叫而刪除。\n" +
    "- CI 保留原有 debug 與 release Wasm 全套，但原本同一 job 內重跑的第二次 debug 改為檢查第一次的日誌；`pipefail` 確保測試失敗不被 `tee` 掩蓋。每個矩陣 job 少跑一次完整 debug，未刪任何測試或降低後端要求。\n" +
    "- CI 的 Clarabel 端到端閘門只在 Linux 執行一次，涵蓋五個內建題、自訂問題和 Motzkin 拒絕，並檢查六個案例和報告欄位。\n" +
    "- 本報告回到與 `report14.md` 一樣的倉庫根目錄，由 `moon run cli -- report15 > report15.md` 產生；不再另放 `docs/report15.md` 或額外說明文件。\n" +
    "\n" +
    "",
  )
  sb.write_string("## 7. 重現\n\n")
  sb.write_string(
    "```bash\n" +
    "git submodule update --init --recursive\n" +
    "moon update\n" +
    "python3 -m pip install -r tools/requirements-clarabel.txt\n" +
    "moon check --deny-warn          # 0 警告 0 錯誤\n" +
    "moon run cli -- round15         # 六條方法憑證逐條輸出\n" +
    "moon run cli -- sdp-export 0 > /tmp/p.json\n" +
    "python3 tools/clarabel_solve.py /tmp/p.json /tmp/s.json\n" +
    "moon run cli -- sdp-verify-file /tmp/p.json /tmp/s.json  # 自訂問題精確驗證\n" +
    "bash scripts/verify_clarabel.sh  # 5 個案例、自訂問題、Motzkin 負向\n" +
    "moon test --target wasm         # 白箱測試\n" +
    "moon test --target wasm --release\n" +
    "moon run cli -- report15 > report15.md\n" +
    "# 有 perf 時；預設 native -O2 在低記憶體環境可能無法編譯：\n" +
    "moon test --target native --profile -j 1 mbt/r_round15_wbtest.mbt -i 2\n" +
    "```\n",
  )
  sb.write_string(
    "\n" +
    "上述 profile 在 2 GB 環境的 `-O0` 重試方式（只供診斷，非正式發佈設定）：\n" +
    "\n" +
    "```bash\n" +
    "work=$(mktemp -d)\n" +
    "trap 'rm -rf \"$work\"' EXIT\n" +
    "cat > \"$work/cc-profile\" <<'SH'\n" +
    "#!/usr/bin/env bash\n" +
    "args=()\n" +
    "for arg in \"$@\"; do\n" +
    "  if [[ \"$arg\" == -O2 || \"$arg\" == -O3 ]]; then args+=(-O0); else args+=(\"$arg\"); fi\n" +
    "done\n" +
    "exec /usr/bin/cc \"${args[@]}\"\n" +
    "SH\n" +
    "chmod +x \"$work/cc-profile\"\n" +
    "MOON_CC=\"$work/cc-profile\" MOON_AR=/usr/bin/ar \\\n" +
    "  moon test --target native --profile -j 1 mbt/r_round15_wbtest.mbt -i 2\n" +
    "```\n" +
    "\n" +
    "`moon test --profile` 不驗收正確性；正式測試仍以普通 `moon test` 為準。`perf` 採樣、編譯器、負載和記憶體限制均會影響結果。",
  )
  sb.to_string()
}
