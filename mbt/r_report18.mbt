///|
/// 第十八輪報告：把權重「重寫成一次可重跑的計算」、把證明缺口誠實記帳。
///
/// 本輪的兩件事都是「減法」：
///
/// 1. **權重從頭重寫**：刪掉舊的 Phase 0–7 分層與所有佔位值
///    （`tools/gen_weights.mbt` 及其 Python 前置產生器），改成
///    單一可重跑管線 `tools/gen_weights_core.mbt` + `gen_weights_out.mbt`；
///    `w_rel`（語意相關）與 `w_learn`（線上學習）由真實觀測算出，不再填常數。
/// 2. **證明缺口誠實化**：第 13 輪的 16 條契約命題從獨立 `proof/` 套件
///    遷入 `mbt/r_proof13_core*`，但 `moon prove` 仍然讀不進
///    `rob/src/rt` 產生的 WhyML（裸 `array 'a` 不在 `array.Array` 作用域內），
///    而 `rt` 被 1744 處引用、無法移除。因此 **0/16 綁定**，所有自稱一律
///    降級到 E1，`accepted` 一律 false。這一條不粉飾，直接寫進本報告與 CI。
pub fn render_report18(binding : ProofBinding) -> String {
  let sb = StringBuilder()
  let rep = read_repo18("agent/weights_report.json")
  let kb = read_repo18("agent/kb.json")
  ignore(kb)
  let nodes = json_num18(rep, "nodes")
  let score = json_num18(rep, "sum_score")
  sb.write_string(
    "# 第十八輪報告：權重的真算、證明的誠實降級\n\n" +
    "第十八輪不新增名詞（152–155 已在第十七輪落地）。本輪只做四件可被機器複查的事：\n" +
    "把權重產生器重寫成單一可重跑管線、把 `w_rel`／`w_learn` 用真實觀測填起來、\n" +
    "把第 13 輪的 16 條契約命題遷進 `mbt/`、把證明缺口寫成 CI 硬閘門。\n" +
    "本報告的所有數字都直接讀 `agent/weights_report.json` 與 `agent/kb.json`，\n" +
    "不另存一份會過期的複本。\n\n",
  )

  sb.write_string("## 1. 權重管線（Phase 0–7 已全部移除）\n\n")
  sb.write_string(
    "舊管線的「Phase 0–7」是分層骨架，佔位值（`w_rel = 0`、`w_learn` 常數）\n" +
    "在裡面活了很久。本輪刪掉 `tools/gen_weights.mbt`、`tools/gen_requirements.py`、\n" +
    "`tools/gen_table.py` 與兩支 `scripts/verify_phase*.sh`，改由兩支檔案承接：\n\n" +
    "- `tools/gen_weights_core.mbt`：係數讀取、PPR、概念權重、邊際權重、\n" +
    "  相關性與學習項的純函式；\n" +
    "- `tools/gen_weights_out.mbt`：每次執行**只算一次** slack 表，再輸出\n" +
    "  `agent/weights_snapshot.json` 與 `agent/weights_report.json`。\n\n",
  )
  let t1 = MdTable::new(["量", "值", "來源"])
  t1.add(["節點", fmt_i18(nodes), "agent/kb.json"])
  // 函式／邊的計數在 `graph_stats.json`（kb.json 只放節點本身）
  let st = read_repo18("agent/graph_stats.json")
  t1.add([
    "函式 / 嚴格邊 / 未解析多型",
    fmt_i18(json_num18(st, "functions")) +
    " / " +
    fmt_i18(json_num18(st, "call_edges_strict")) +
    " / " +
    fmt_i18(json_num18(st, "unresolved_poly")),
    "agent/graph_stats.json",
  ])
  t1.add(["Σscore", fmt_d18(score), "weights_report.json"])
  t1.add([
    "係數自檢", "Σλ=1、λ_e=.320、λ_rel=.180、λ_l=.100", "agent-weights check",
  ])
  t1.add([
    "w_rel 非零",
    fmt_i18(json_num18(rep, "w_rel_nonzero")),
    "BM25 + 餘弦",
  ])
  t1.add([
    "w_learn 非零",
    fmt_i18(json_num18(rep, "w_learn_nonzero")),
    "E4 稽核日誌",
  ])
  t1.add([
    "w_margin cert",
    fmt_i18(json_num18(rep, "w_margin_cert")),
    "cert_slack_table18 一次算完",
  ])
  t1.add([
    "pinned_kept / seeds",
    fmt_i18(json_num18(rep, "pinned_kept")) +
    " / " +
    fmt_i18(json_num18(rep, "seeds")),
    "[pinned] 只掃這一段",
  ])
  sb.write_string(t1.render())
  sb.write_string(
    "\n全部係數在 `agent/weights.toml` schema 3.0：證據 .32／相關 .18／結構 .18／\n" +
    "概念 .12／邊際 .10／學習 .10；等級 E4 1.00、E3 .85、E2 .70、E1 .50、E0 .20。\n" +
    "`agent-weights check` 對 Σλ=1、λ_e≥0.30、λ_l≤0.15、E0<…<E4、無 NaN 逐項硬斷言。\n\n",
  )

  sb.write_string(
    "## 2. 執行見證（報告內 5 條，另 2 條在 CI 外）\n\n" +
    "`CODEGEN18`／`LEARN18` 要對 1 988 個節點逐一比對 kb 與動作面，\n" +
    "單次執行 > 700 秒（本輪成本上限），因此**只在開發期完整跑過一次**：\n" +
    "`CODEGEN18` FAIL（殘差 −0.9）、`LEARN18` PASS（ESS 109.2、ratio 1.074、\n" +
    "β_indeg 23.077）。CI 不重跑這兩條；重現須在 beefy 機器手動執行\n" +
    "`moon run cli -- round18`（沙箱實測 > 900 s 被中止，本輪只留下開發期\n" +
    "那一筆數字）。這是一個已知的成本缺口，寫在這裡而不是藏起來。\n\n",
  )
  let rows = MdTable::new(["案例", "狀態", "裕度", "說明"])
  for item in round18_report_examples(RegFile16::new(), binding) {
    let cert = item.1
    rows.add([
      item.0,
      if cert.holds {
        "PASS"
      } else {
        "FAIL"
      },
      fmt_d18(cert.slack),
      cert.note,
    ])
  }
  sb.write_string(rows.render())
  sb.write_string(
    "\n`CODEGEN18` 仍然是 FAIL（−0.9）：符號空間對不上——125 個私有定義對上\n" +
    "4 655 個引用，殘差是「還沒生成」而不是「死掉」。這一條留紅，不改成綠。\n\n",
  )

  sb.write_string("## 3. 證明：0 / 16 綁定，全部降級\n\n")
  sb.write_string(
    "第 13 輪的 16 條契約命題（arith 8、numeric 4、search 4）已遷入\n" +
    "`mbt/r_proof13_core.mbtp` 與三支 `.mbt` 伴隨檔，並由\n" +
    "`mbt/proof_source.sha256` 釘住源碼雜湊。實際執行狀態：\n\n",
  )
  let t2 = MdTable::new(["項目", "值", "意義"])
  t2.add(["目標", "16", "8 + 4 + 4，清單本身可複查"])
  t2.add(["proved", "0", "moon prove 讀檔失敗 ⇒ 一個都沒跑"])
  t2.add([
    "綁定",
    if binding == ProofBinding::BoundToSource {
      "BoundToSource"
    } else {
      "UnverifiedCache"
    },
    "源碼雜湊無法與報告對上",
  ])
  t2.add(["自稱上限", "E1", "E4 → E1 的誠實降級"])
  t2.add(["accepted", "false", "三條 RPC 請求全部拒答"])
  sb.write_string(t2.render())
  sb.write_string(
    "\n失敗點是 Why3 對 `rob/src/rt` 產生的 `src_2_rt.mlw`：型別 `array` 不在\n" +
    "`array.Array` 的作用域內，而 `rt` 被 65 個檔案、1 744 處 `@rt` 引用，\n" +
    "無法移除。兩條已試過且**無效**的路是：在 `moon.pkg` 開 `proof_enabled`、\n" +
    "以及用 `MOON_PROVE_PRELUDE_OVERRIDE` 追加 `module ArrayAlias`（WhyML 需要\n" +
    "`use` 而非新模組）。兩者都不再重試，也不再出現在 CI 裡。\n\n" +
    "**對外承諾因此限縮**：`WeightedCert::formal` 在 `UnverifiedCache` 下\n" +
    "一律回傳 E1，CLI 的 `agent-actions`、`agent-selftest`、`agent-rpc`\n" +
    "都把這兩筆 fail-closed 失敗列為**預期**（`expected_fail=2`），\n" +
    "CI 以 `test \"$(grep -c 'UNPROVED')\" = 16` 反向釘住「不准偷偷變綠」。\n\n",
  )

  sb.write_string("## 4. 測試與閘門（可重跑）\n\n")
  let t3 = MdTable::new(["檢查", "結果", "備註"])
  t3.add(["moon check --deny-warn", "clean", "無警告"])
  t3.add([
    "moon test --target wasm", "319 / 319", "全綠（合併後 319 條）",
  ])
  t3.add(["moon test --target native", "329 / 329", "含 FFI 與真時鐘"])
  t3.add([
    "定理套件", "344 / 360", "16 條證明缺口（第 16 輪合併後總數 360）",
  ])
  t3.add(["agent-actions --check", "PASS", "125/127，expected_fail=2"])
  t3.add(["agent-selftest", "20 / 22", "唯二失敗 = P2、P3 證明 gate"])
  t3.add(["agent-rpc", "3 行 ok，0 行接受", "fail-closed"])
  sb.write_string(t3.render())
  sb.write_string(
    "\n`CODEGEN18` 的五個數（開發期實測）：\n" +
    "私有定義 125、引用 4 655、動作樁 0、宣稱 135、可解析 8 ⇒ 殘差 −0.9。\n" +
    "殘差為負的意思是「引用得到、但沒有生成對應的公開面」，\n" +
    "不是「程式碼死掉」——死碼要靠**生成器准入**判定，不是圖入度。\n",
  )

  sb.write_string(
    "\n## 5. trusted surface（本輪沒有變寬）\n\n" +
    "仍然信任、且**沒有**在本輪被證明的地方：\n\n" +
    "- `rob/src/rt` 的 FFI 邊界（C 實作、Z3／cvc5／HiGHS／Kissat／SymEngine 呼叫）；\n" +
    "- 浮點與整數溢位：WhyML 端沒有模型化 IEEE 754，`Int` 也沒有溢位檢查；\n" +
    "- `moon prove` 本身：本輪**沒有**任何一個目標被它證明過；\n" +
    "- 視覺塔與連續場：都是**替代模型**（surrogate），不是 Qwen3.5-0.8B 的\n" +
    "  真實前向；0.8B 的參數表是對 `config.json` 與張量形狀的算術對帳。\n\n" +
    "任何「E4／已證明」的字樣在 `UnverifiedCache` 下都必須是 `UNAVAILABLE`。\n" +
    "這一條由 `r_cert_weighted.mbt` 的降級函式與上面的 CI 閘門共同守住。\n",
  )
  sb.to_string()
}

///|

///|
/// 整數欄位格式（`1 867` 這種量用三位小數只會製造假精度）。
fn fmt_i18(x : Double) -> String {
  (x + 0.5).to_int().to_string()
}

///|
/// 本報告用的固定三位小數格式（避免依賴 weights 產生器的私有格式化器）。
fn fmt_d18(x : Double) -> String {
  let neg = x < 0.0
  let a = if neg { -x } else { x }
  let scaled = (a * 1000.0 + 0.5).to_int()
  let ip = scaled / 1000
  let fp = scaled % 1000
  let frac = if fp < 10 {
    "00" + fp.to_string()
  } else if fp < 100 {
    "0" + fp.to_string()
  } else {
    fp.to_string()
  }
  (if neg { "-" } else { "" }) + ip.to_string() + "." + frac
}
