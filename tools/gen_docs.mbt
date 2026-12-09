///|
/// 純 MoonBit 文件與程式碼自動生成器（取代舊 Python 腳本 `gen_requirements.py` 與 `gen_table.py`）。
///
/// 執行方式：
/// * `moon run tools` 或 `moon run tools -- all`：同時生成 `mbt/r_requirements.mbt`、`docs/requirements.md`、`docs/functions.md`
/// * `moon run tools -- requirements`：僅生成需求表模組與 Markdown
/// * `moon run tools -- functions`：僅掃描 `mbt/*.mbt` 並生成函式與依賴總表
/// * `moon run tools -- agent-graph`：生成 `agent/kb.json` 全量知識圖與
///   `agent/graph_stats.json`（Phase 1；純 MoonBit、零外部依賴）
/// * `moon run tools -- proof-hash [out]`：計算第 13 輪證明來源（現位於 `mbt/`）的
///   SHA-256 摘要，寫入 `proof/proof_source.sha256`（供 `r_proof13` 綁定）

///|
struct FnEntry {
  name : String
  short_name : String
  file : String
  req : String
  doc : String
  body : String
}

///|
fn is_ident_char(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') ||
  (ch >= 'A' && ch <= 'Z') ||
  (ch >= '0' && ch <= '9') ||
  ch == '_'
}

///|
fn split_lines(s : String) -> Array[String] {
  let out : Array[String] = []
  let buf = StringBuilder()
  for ch in s {
    if ch == '\n' {
      out.push(buf.to_string())
      buf.reset()
    } else if ch != '\r' {
      buf.write_char(ch)
    }
  }
  let tail = buf.to_string()
  if tail.length() > 0 || out.length() == 0 {
    out.push(tail)
  }
  out
}

///|
fn trim_spaces(s : String) -> String {
  let chars : Array[Char] = []
  for ch in s {
    chars.push(ch)
  }
  let n = chars.length()
  let mut start = 0
  while start < n &&
        (chars[start] == ' ' || chars[start] == '\t' || chars[start] == '\r') {
    start = start + 1
  }
  let mut end = n
  while end > start &&
        (
          chars[end - 1] == ' ' ||
          chars[end - 1] == '\t' ||
          chars[end - 1] == '\r'
        ) {
    end = end - 1
  }
  let buf = StringBuilder()
  for i = start; i < end; i = i + 1 {
    buf.write_char(chars[i])
  }
  buf.to_string()
}

///|
fn slice_chars(chars : Array[Char], start : Int32, end : Int32) -> String {
  let buf = StringBuilder()
  let hi = if end < chars.length() { end } else { chars.length() }
  for i = start; i < hi; i = i + 1 {
    buf.write_char(chars[i])
  }
  buf.to_string()
}

///|
fn strip_doc_prefix(line : String) -> String {
  let t = trim_spaces(line)
  let chars : Array[Char] = []
  for ch in t {
    chars.push(ch)
  }
  if chars.length() >= 3 &&
    chars[0] == '/' &&
    chars[1] == '/' &&
    chars[2] == '/' {
    if chars.length() >= 4 && chars[3] == '|' {
      return trim_spaces(slice_chars(chars, 4, chars.length()))
    }
    return trim_spaces(slice_chars(chars, 3, chars.length()))
  }
  ""
}

///|
fn clean_doc_summary(raw_lines : Array[String]) -> String {
  let picked : Array[String] = []
  for line in raw_lines {
    if line.length() == 0 {
      continue
    }
    if line.has_prefix("```") ||
      line.has_prefix("## ") ||
      line.has_prefix("* ") ||
      line.has_prefix("| ") ||
      line.has_prefix("|---") {
      continue
    }
    picked.push(line)
  }
  if picked.length() == 0 {
    return "（見同檔定理或型別說明）"
  }
  let first = picked[0]
  // 移除 ** 並將 | 轉為全形 ｜ 以免破壞 Markdown 表格
  let chars : Array[Char] = []
  for ch in first {
    chars.push(ch)
  }
  let cleaned = StringBuilder()
  let mut i = 0
  let mut count = 0
  while i < chars.length() && count < 76 {
    if i + 1 < chars.length() && chars[i] == '*' && chars[i + 1] == '*' {
      i = i + 2
      continue
    }
    if chars[i] == '|' {
      cleaned.write_char('｜')
    } else {
      cleaned.write_char(chars[i])
    }
    i = i + 1
    count = count + 1
  }
  cleaned.to_string()
}

///|
fn parse_pub_fn_name(line : String) -> (String, String)? {
  if !line.has_prefix("pub fn ") {
    return None
  }
  let chars : Array[Char] = []
  for ch in line {
    chars.push(ch)
  }
  let mut idx = 7
  // 若有泛型參數如 pub fn[T] foo(...)，跳過 [...]
  if idx < chars.length() && chars[idx] == '[' {
    while idx < chars.length() && chars[idx] != ']' {
      idx = idx + 1
    }
    if idx < chars.length() {
      idx = idx + 1
    }
    while idx < chars.length() && chars[idx] == ' ' {
      idx = idx + 1
    }
  }
  let name_buf = StringBuilder()
  while idx < chars.length() {
    let ch = chars[idx]
    if is_ident_char(ch) || ch == ':' {
      name_buf.write_char(ch)
      idx = idx + 1
    } else {
      break
    }
  }
  let full_name = name_buf.to_string()
  if full_name.length() == 0 {
    return None
  }
  // 取 :: 之後的短名稱以供方法呼叫匹配
  let nchars : Array[Char] = []
  for ch in full_name {
    nchars.push(ch)
  }
  let mut sep = -1
  for i = 0; i + 1 < nchars.length(); i = i + 1 {
    if nchars[i] == ':' && nchars[i + 1] == ':' {
      sep = i + 2
    }
  }
  let short_name = if sep >= 0 {
    slice_chars(nchars, sep, nchars.length())
  } else {
    full_name
  }
  Some((full_name, short_name))
}

///|
fn contains_str(arr : Array[String], target : String) -> Bool {
  for s in arr {
    if s == target {
      return true
    }
  }
  false
}

///|
fn is_trivial_helper(name : String) -> Bool {
  name == "fmt_fixed" ||
  name == "pad" ||
  name == "pad_left" ||
  name == "near" ||
  name == "is_finite" ||
  name == "is_nan" ||
  name == "safe_log2" ||
  name == "clamp" ||
  name == "new"
}

///|
fn file_to_req_label(fname : String) -> String {
  match fname {
    "r_core.mbt" => "核心"
    "r_kleene.mbt" => "01 Kleene"
    "r_lukasiewicz.mbt" => "02 Łukasiewicz"
    "r_belnap.mbt" => "03 Belnap"
    "r_hybrid.mbt" => "04-06 混成/跳變/切換"
    "r_entropy.mbt" => "07-09 條件熵/鏈式/差分熵"
    "r_halting.mbt" => "10 停機問題"
    "r_reach.mbt" => "11 混成可達性"
    "r_opt.mbt" => "13-14 可行集/帕累托"
    "r_info2.mbt" => "16-18 KL/CMI/交互資訊"
    "r_lyap2.mbt" => "19-21 CLF/VLF/MLF"
    "r_cbf2.mbt" => "22-24 ZOCBF/ECBF/HOCBF"
    "r_hinf2.mbt" => "25-27 H∞/迴圈/小增益"
    "r_temporal2.mbt" => "28-30 LTL/CTL/STL"
    "r_reach3.mbt" => "31-36 Zonotope/HJ/支援/前後向/可控"
    "r_inv3.mbt" => "37-39 歸納/前向/控制不變"
    "r_lip3.mbt" => "40-42 全域/局部/單側 Lipschitz"
    "r_risk3.mbt" => "43-45 邊際/條件覆蓋/選擇性風險"
    "r_proof4.mbt" => "證明基礎（區間/SOS/統計/比較）"
    "r_limits4.mbt" => "限制消解（R1–R3 通用化）"
    "r_causal4.mbt" => "49-51 SCM/2SLS/DSEM"
    "r_arch5.mbt" => "46-48 精煉/Π/Σ 型別與跨輪結構編排"
    "r_alglogic6.mbt" => "52-54 Heyting/MV-代數/Paraconsistent"
    "r_dyn6.mbt" => "55-57 事件觸發/滑動模態/受控 Markov 核"
    "r_condent6.mbt" =>
      "58-60 條件交叉熵/條件最小熵/序列條件熵率"
    "r_bound6.mbt" => "61-63 PCP/LRA-NRA 邊界/非線性 Lyapunov 邊界"
    "r_feas6.mbt" => "64-66 弱帕累托/機會約束/遞迴可行域"
    "r_genmi6.mbt" => "67-68 f-互資訊/定向互資訊"
    "r_mi_iss7.mbt" => "69-72 互資訊、ISS、複合 Lyapunov、LaSalle"
    "r_cbf7.mbt" => "73-75 安全濾波與障蔽函數"
    "r_robust7.mbt" => "76-78 魯棒控制與小增益"
    "r_logics7.mbt" => "79-81 差分、機率及截斷時態邏輯"
    "r_setreach7.mbt" => "82-84 抽象精化、多項式 zonotope 與流管"
    "r_report7.mbt" => "第 7 回合報表"
    "r_linalg10.mbt" => "第十輪線代基座"
    "r_tensor10.mbt" => "103-106 張量網路/稀疏編碼/CP/收縮路徑"
    "r_merge10.mbt" => "107、112、113、117 權重融合與元參數化"
    "r_flow10.mbt" => "108、116、118、119 SDE/流匹配/流軌跡/熵相變"
    "r_neuro10.mbt" =>
      "109-111、115 可塑性/注意力熵/校準/權重共享"
    "r_operator10.mbt" => "114 傅立葉神經算子"
    "r_examples10.mbt" => "第十輪案例"
    "r_report10.mbt" => "第十輪報告"
    "r_dynamics11.mbt" =>
      "120、128–130 梯度累積/死鎖/對抗動力/多臨界點"
    "r_emerge11.mbt" =>
      "121、122、127、133 對稱表徵/HMM/圖算法/符號神經翻譯"
    "r_agent11.mbt" =>
      "124、125、132、136 會話恢復/治理/護欄智能體/契約"
    "r_fewshot11.mbt" =>
      "123、134、135 少樣本歸納/證明搜尋/元訓練"
    "r_safety11.mbt" => "131、137 安全自覺/對抗魯棒性"
    "r_orbit11.mbt" => "126 回溯軌道重入"
    "r_examples11.mbt" => "第十一輪案例"
    "r_report11.mbt" => "第十一輪報告"
    "r_round11_wbtest.mbt" => "第十一輪白箱測試"
    "r_reach_inv8.mbt" => "85-90 擾動可達與不變量"
    "r_lip8.mbt" => "91-92、102 連續性和梯度"
    "r_risk8.mbt" => "93-95 選擇分類與線上覆蓋"
    "r_causal8.mbt" => "96-98 中介與測量、混合模型"
    "r_types8.mbt" => "99-101 值參數化契約"
    "r_examples8.mbt" => "第八輪案例"
    "r_report8.mbt" => "第八輪報告"
    "r_timer.mbt" =>
      "多功效計時器（真實／虛擬時鐘、統計、自適應量測）"
    "r_requirements.mbt" => "需求表"
    "r_report.mbt" => "報表"
    "r_report4.mbt" => "第 4 回合報表"
    "r_report5.mbt" => "第 5 回合報表"
    "r_report6.mbt" => "第 6 回合報表"
    _ => fname
  }
}

///|
fn parse_mbt_source(fname : String, src : String) -> Array[FnEntry] {
  let lines = split_lines(src)
  let entries : Array[FnEntry] = []
  let req = file_to_req_label(fname)
  let mut doc_buf : Array[String] = []
  let mut i = 0
  while i < lines.length() {
    let line = lines[i]
    let trimmed = trim_spaces(line)
    if trimmed.has_prefix("///") {
      let d = strip_doc_prefix(trimmed)
      if d.length() > 0 {
        doc_buf.push(d)
      }
      i = i + 1
      continue
    }
    if trimmed.has_prefix("#derive") || trimmed.has_prefix("#") {
      i = i + 1
      continue
    }
    match parse_pub_fn_name(trimmed) {
      Some((full_name, short_name)) => {
        let doc = clean_doc_summary(doc_buf)
        doc_buf = []
        let body_buf = StringBuilder()
        let mut j = i + 1
        while j < lines.length() {
          let bline = lines[j]
          body_buf.write_string(bline)
          body_buf.write_char('\n')
          if bline.has_prefix("}") {
            break
          }
          j = j + 1
        }
        entries.push({
          name: full_name,
          short_name,
          file: fname,
          req,
          doc,
          body: body_buf.to_string(),
        })
        i = j + 1
      }
      None => {
        if trimmed.length() > 0 {
          doc_buf = []
        }
        i = i + 1
      }
    }
  }
  entries
}

///|
fn escape_mbt_string(s : String) -> String {
  let buf = StringBuilder()
  for ch in s {
    if ch == '\\' {
      buf.write_string("\\\\")
    } else if ch == '"' {
      buf.write_string("\\\"")
    } else {
      buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
fn generate_requirements_files() -> Int32 raise @fs.IOError {
  let rows = requirement_rows()
  let cnt_str = rows.length().to_string()
  let mbt = StringBuilder()
  mbt.write_string(
    "///|\n/// " +
    cnt_str +
    " 個數學名詞總表（01–" +
    cnt_str +
    " 全覆蓋，由 `moon run tools` 自 `tools/requirements_data.mbt` 自動生成）。\n",
  )
  mbt.write_string(
    "/// 欄位順序：編號、數學名詞、計算機表示、數學定義、演算法實現、衍生定理及驗證結果。\n",
  )
  mbt.write_string("#derive(Debug)\npub(all) struct RequirementRow {\n")
  mbt.write_string("  index : String\n")
  mbt.write_string("  term : String\n")
  mbt.write_string("  representation : String\n")
  mbt.write_string("  definition : String\n")
  mbt.write_string("  algorithm : String\n")
  mbt.write_string("  theorem : String\n")
  mbt.write_string("}\n\n")
  mbt.write_string(
    "///|\n/// 全部 " +
    cnt_str +
    " 條需求（01–" +
    cnt_str +
    "），每條皆對應實際執行的 MoonBit 函式與定理。\n",
  )
  mbt.write_string("pub fn requirements() -> Array[RequirementRow] {\n  [\n")
  for r in rows {
    mbt.write_string("    {\n")
    mbt.write_string("      index: \"" + escape_mbt_string(r[0]) + "\",\n")
    mbt.write_string("      term: \"" + escape_mbt_string(r[1]) + "\",\n")
    mbt.write_string(
      "      representation: \"" + escape_mbt_string(r[2]) + "\",\n",
    )
    mbt.write_string("      definition: \"" + escape_mbt_string(r[3]) + "\",\n")
    mbt.write_string("      algorithm: \"" + escape_mbt_string(r[4]) + "\",\n")
    mbt.write_string("      theorem: \"" + escape_mbt_string(r[5]) + "\",\n")
    mbt.write_string("    },\n")
  }
  mbt.write_string("  ]\n}\n\n")
  mbt.write_string(
    "///|\n/// 輸出為 Markdown 表格（供 CLI 與報告共用）\n",
  )
  mbt.write_string("pub fn render_requirements_md() -> String {\n")
  mbt.write_string(
    "  let mut out = \"# " +
    cnt_str +
    " 個數學名詞：計算機化總表\\n\\n\"\n",
  )
  mbt.write_string(
    "  out = out +\n    \"| 編號 | 數學名詞 | 計算機表示 | 數學定義 | 演算法實現 | 衍生定理及驗證結果 |\\n\"\n",
  )
  mbt.write_string("  out = out + \"|---|---|---|---|---|---|\\n\"\n")
  mbt.write_string("  for r in requirements() {\n")
  mbt.write_string(
    "    out = out +\n      \"| \" +\n      r.index +\n      \" | \" +\n      r.term +\n      \" | \" +\n      r.representation +\n      \" | \" +\n      r.definition +\n      \" | \" +\n      r.algorithm +\n      \" | \" +\n      r.theorem +\n      \" |\\n\"\n",
  )
  mbt.write_string("  }\n  out\n}\n\n")
  mbt.write_string(
    "///|\n/// 輸出為 MdTable（供 CLI 與報告產生器共用）\n",
  )
  mbt.write_string("pub fn table_requirements() -> MdTable {\n")
  mbt.write_string(
    "  let t = MdTable::new([\n    \"#\", \"數學名詞\", \"計算機表示\", \"數學定義\", \"演算法實現\", \"衍生定理及驗證結果\",\n  ])\n",
  )
  mbt.write_string("  for r in requirements() {\n")
  mbt.write_string(
    "    t.add([\n      r.index,\n      r.term,\n      r.representation,\n      r.definition,\n      r.algorithm,\n      r.theorem,\n    ])\n",
  )
  mbt.write_string("  }\n  t\n}\n")
  @fs.write_string_to_file("mbt/r_requirements.mbt", mbt.to_string())

  let md = StringBuilder()
  md.write_string(
    "# " +
    cnt_str +
    " 個數學名詞：計算機表示 × 數學定義 × 演算法 × 定理總表\n\n",
  )
  md.write_string(
    "> 本檔由純 MoonBit 工具 `moon run tools` 自 `tools/requirements_data.mbt` 自動生成（與 `mbt/r_requirements.mbt` 同源）。\n",
  )
  md.write_string(
    "> 涵蓋編號 **01–" +
    cnt_str +
    "** 全部 " +
    cnt_str +
    " 個數學名詞；定理案例與適用前提請分別參看對應報告，案例通過不等於一般定理已獲形式證明。\n\n",
  )
  md.write_string(
    "| 編號 | 數學名詞 | 計算機表示 | 數學定義 | 演算法實現 | 衍生定理及驗證結果 |\n",
  )
  md.write_string("|---|---|---|---|---|---|\n")
  for r in rows {
    md.write_string("|")
    for cell in r {
      md.write_string(" " + cell.replace_all(old="|", new="&#124;") + " |")
    }
    md.write_string("\n")
  }
  @fs.write_string_to_file("docs/requirements.md", md.to_string())
  rows.length()
}

///|
fn ordered_mbt_files() -> Array[String] raise @fs.IOError {
  let preferred : Array[String] = [
    "r_core.mbt", "r_kleene.mbt", "r_lukasiewicz.mbt", "r_belnap.mbt", "r_hybrid.mbt",
    "r_entropy.mbt", "r_halting.mbt", "r_reach.mbt", "r_opt.mbt", "r_info2.mbt",
    "r_lyap2.mbt", "r_cbf2.mbt", "r_hinf2.mbt", "r_temporal2.mbt", "r_reach3.mbt",
    "r_inv3.mbt", "r_lip3.mbt", "r_risk3.mbt", "r_proof4.mbt", "r_limits4.mbt", "r_causal4.mbt",
    "r_arch5.mbt", "r_alglogic6.mbt", "r_dyn6.mbt", "r_condent6.mbt", "r_bound6.mbt",
    "r_feas6.mbt", "r_genmi6.mbt", "r_requirements.mbt", "r_report.mbt", "r_report4.mbt",
    "r_report5.mbt", "r_report6.mbt",
  ]
  let out : Array[String] = []
  for f in preferred {
    if @fs.path_exists("mbt/" + f) {
      out.push(f)
    }
  }
  let dir_entries = @fs.read_dir("mbt")
  for f in dir_entries {
    if f.has_suffix(".mbt") &&
      !f.has_suffix("_wbtest.mbt") &&
      !contains_str(out, f) {
      out.push(f)
    }
  }
  out
}

///|
fn generate_functions_file() -> Int32 raise @fs.IOError {
  let files = ordered_mbt_files()
  let all_fns : Array[FnEntry] = []
  for fname in files {
    let src = @fs.read_file_to_string("mbt/" + fname)
    let parsed = parse_mbt_source(fname, src)
    for e in parsed {
      all_fns.push(e)
    }
  }
  // 建立短名稱集合（用於內部呼叫偵測）
  let known_short : Array[String] = []
  for e in all_fns {
    if !is_trivial_helper(e.short_name) &&
      !contains_str(known_short, e.short_name) {
      known_short.push(e.short_name)
    }
  }
  let md = StringBuilder()
  md.write_string(
    "# 函式與方法總表（自動掃描自 `mbt/*.mbt`）\n\n",
  )
  md.write_string(
    "共 **" +
    all_fns.length().to_string() +
    "** 個公開函式／方法（由純 MoonBit 工具 `moon run tools` 自動生成）。\n\n",
  )
  md.write_string(
    "| # | 函式 / 方法 | 所屬模組 | 呼叫的本專案函式 | 用途摘要 |\n",
  )
  md.write_string("|---:|---|---|---|---|\n")
  for idx = 0; idx < all_fns.length(); idx = idx + 1 {
    let e = all_fns[idx]
    // Phase 0 缺陷①修正：舊版把「本專案函式短名出現在 body 任何位置（含
    // `.to_string()`/`.push()` 等 core 方法名）」都當成呼叫邊 → 792 條雜訊。
    // 現在只認三種**真正可能解析到本專案函式**的語法位置：
    //   ① 後接 `(` 的自由呼叫 `name(`；
    //   ② `Type::name(` 的限定呼叫；
    //   ③ `@pkg.name(` 的跨套件呼叫（只認本專案的 `mbt` 套件別名）。
    let called : Array[String] = []
    let n_body = e.body.length()
    let mut bpos = 0
    while bpos < n_body {
      // 找識別字起點
      if !is_ident_char(e.body[bpos].unsafe_to_char()) {
        bpos = bpos + 1
        continue
      }
      let mut epos2 = bpos + 1
      while epos2 < n_body && is_ident_char(e.body[epos2].unsafe_to_char()) {
        epos2 = epos2 + 1
      }
      let word = e.body[bpos:epos2].to_owned()
      // 往後找第一個非空白字元
      let mut after = epos2
      while after < n_body &&
            (
              e.body[after] == ' ' ||
              e.body[after] == '\t' ||
              e.body[after] == '\n' ||
              e.body[after] == '\r'
            ) {
        after = after + 1
      }
      let prev = if bpos > 0 {
        e.body[bpos - 1].unsafe_to_char()
      } else {
        Int32::unsafe_to_char(32)
      }
      let tail_ok = after < n_body &&
        e.body[after].unsafe_to_char() == Int32::unsafe_to_char(40)
      let is_free = tail_ok &&
        prev != Int32::unsafe_to_char(46) &&
        !(bpos > 1 &&
        e.body[bpos - 1].unsafe_to_char() == Int32::unsafe_to_char(58))
      let is_qualified = tail_ok &&
        bpos > 1 &&
        e.body[bpos - 1].unsafe_to_char() == Int32::unsafe_to_char(58) &&
        e.body[bpos - 2].unsafe_to_char() == Int32::unsafe_to_char(58)
      let is_pkg = prev == Int32::unsafe_to_char(46) &&
        bpos > 3 &&
        e.body[bpos - 2].unsafe_to_char() == Int32::unsafe_to_char(116) &&
        e.body[bpos - 3].unsafe_to_char() == Int32::unsafe_to_char(114) &&
        e.body[bpos - 4].unsafe_to_char() == Int32::unsafe_to_char(64)
      if (is_free || is_qualified || is_pkg) &&
        word != e.short_name &&
        word != e.name &&
        contains_str(known_short, word) &&
        !contains_str(called, word) {
        called.push(word)
      }
      bpos = epos2
    }
    let deps_buf = StringBuilder()
    if called.length() == 0 {
      deps_buf.write_string("—")
    } else {
      let limit = if called.length() < 6 { called.length() } else { 6 }
      for k = 0; k < limit; k = k + 1 {
        if k > 0 {
          deps_buf.write_string(", ")
        }
        deps_buf.write_string("`" + called[k] + "`")
      }
      if called.length() > 6 {
        deps_buf.write_string(" +…")
      }
    }
    md.write_string(
      "| " +
      (idx + 1).to_string() +
      " | `" +
      e.name +
      "` | " +
      e.req +
      " (`" +
      e.file +
      "`) | " +
      deps_buf.to_string() +
      " | " +
      e.doc +
      " |\n",
    )
  }
  @fs.write_string_to_file("docs/functions.md", md.to_string())
  all_fns.length()
}

///|
/// 形式證明的來源檔案（順序固定：雜湊對順序敏感，必須與 CI 相同）。
let proof_source_files : Array[String] = [
  "mbt/r_proof13_core_arith.mbt", "mbt/r_proof13_core_numeric.mbt", "mbt/r_proof13_core_search.mbt",
  "mbt/r_proof13_core.mbtp",
]

///|
/// 計算 `mbt/r_proof13_core*` 四個來源檔的 SHA-256 摘要：
/// `digest = SHA256( concat( name + "\n" + len + "\n" + content + "\n" ) )`。
/// 任何一行證明原始碼變動（含註解）都會使摘要改變；`r_proof13` 以它綁定
/// `proved: true` 的適用範圍，避免讀到過期或未重跑的證明快取。
fn compute_proof_source_hash() -> String raise @fs.IOError {
  let acc = StringBuilder()
  for f in proof_source_files {
    let data = @fs.read_file_to_bytes(f)
    acc.write_string(f)
    acc.write_char('\n')
    acc.write_string(data.length().to_string())
    acc.write_char('\n')
    acc.write_string(@utf8.decode_lossy(data))
    acc.write_char('\n')
  }
  @sha256.sha256_hex(acc.to_string())
}

///|
fn main {
  let args = @env.args()
  let cmd = if args.length() >= 2 { args[1] } else { "all" }
  try {
    match cmd {
      "requirements" => {
        let n = generate_requirements_files()
        println(
          "已生成 mbt/r_requirements.mbt 與 docs/requirements.md（" +
          n.to_string() +
          " 條需求）",
        )
      }
      "functions" => {
        let m = generate_functions_file()
        println(
          "已生成 docs/functions.md（" +
          m.to_string() +
          " 個公開函式）",
        )
      }
      "agent-kb" => {
        let check_only = args.length() >= 3 && args[2] == "--check"
        if check_only {
          let ok = agent_kb_check()
          if ok.0 {
            println("agent-kb check PASS: " + ok.1)
          } else {
            println("agent-kb check FAIL: " + ok.1)
            @env.exit(1)
          }
        } else {
          let (nf, nc, nfiles) = generate_kb()
          println(
            "已生成 agent/kb.json：檔案 " +
            nfiles.to_string() +
            "、函式 " +
            nf.to_string() +
            "、名詞 " +
            nc.to_string(),
          )
          let ok = agent_kb_check()
          if ok.0 {
            println("agent-kb check PASS: " + ok.1)
          } else {
            println("agent-kb check FAIL: " + ok.1)
            @env.exit(1)
          }
        }
      }
      "check-layers" => {
        let (ok, msg) = check_layers()
        if ok {
          println("check-layers PASS: " + msg)
        } else {
          println("check-layers FAIL: " + msg)
          @env.exit(1)
        }
      }
      "agent-weights" => {
        let check_only = args.length() >= 3 && args[2] == "--check"
        if check_only {
          let toml = @toml.parse_toml(
            @fs.read_file_to_string("agent/weights.toml"),
          )
          let (ok, msg) = check_weights(toml)
          if ok {
            println("agent-weights check PASS: " + msg)
          } else {
            println("agent-weights check FAIL: " + msg)
            @env.exit(1)
          }
        } else {
          let (n, sum, ok) = generate_weights()
          println(
            "已生成 agent/weights_snapshot.json：節點 " +
            n.to_string() +
            "、Σscore=" +
            fmt_d(sum),
          )
          if ok {
            println("agent-weights check PASS")
          } else {
            println("agent-weights check FAIL")
            @env.exit(1)
          }
        }
      }
      "agent-actions" => {
        let check_only = args.length() >= 3 && args[2] == "--check"
        let write_only = args.length() >= 3 && args[2] == "--write-only"
        if check_only {
          let (ok, msg) = actions_gate(@mbt.all_actions())
          if ok {
            println("agent-actions check PASS: " + msg)
          } else {
            println("agent-actions check FAIL: " + msg)
            @env.exit(1)
          }
        } else {
          let specs = @mbt.all_actions()
          let js = actions_json(specs)
          @fs.write_string_to_file("agent/actions.json", js)
          println(
            "已生成 agent/actions.json：動作 " +
            specs.length().to_string() +
            "（Tier-1 " +
            @mbt.domain_actions().length().to_string() +
            "、巨集 " +
            @mbt.macro_actions().length().to_string() +
            "、元 " +
            @mbt.meta_actions().length().to_string() +
            "）",
          )
          if !write_only {
            let (ok, msg) = actions_gate(specs)
            if ok {
              println("agent-actions check PASS: " + msg)
            } else {
              println("agent-actions check FAIL: " + msg)
              @env.exit(1)
            }
          }
        }
      }
      "proof-hash" => {
        let hash = compute_proof_source_hash()
        let out = if args.length() >= 3 {
          args[2]
        } else {
          "mbt/proof_source.sha256"
        }
        @fs.write_string_to_file(out, hash + "\n")
        println("proof source sha256: " + hash)
        println("written to: " + out)
      }
      "check-proof" => {
        // CI 閘門：解析 moon prove 的 JSON 報告；任何非 valid 的目標即失敗（exit 1）。
        let path = if args.length() >= 3 {
          args[2]
        } else {
          "_build/verif/vv0101v01/robmath/mbt/proof.proof.json"
        }
        let raw = @fs.read_file_to_string(path)
        let ok = proof_report_gate(raw)
        if ok.0 {
          println("proof gate PASS: " + ok.1)
        } else {
          println("proof gate FAIL: " + ok.1)
          @env.exit(1)
        }
      }
      _ => {
        let n = generate_requirements_files()
        let m = generate_functions_file()
        println(
          "純 MoonBit 生成完成：需求 " +
          n.to_string() +
          " 條（mbt/r_requirements.mbt、docs/requirements.md），公開函式 " +
          m.to_string() +
          " 個（docs/functions.md）",
        )
      }
    }
  } catch {
    _ => println("生成失敗：請在專案根目錄執行 moon run tools")
  }
}

///|
/// 解析 `moon prove` 的 `*.proof.json`，回傳 `(是否全數 valid, 一行摘要)`。
///
/// 只認 `"<key>": <n>` 形式的整數欄位；`failures` 陣列只看是否為空。
/// 這是刻意寫成「不依賴 JSON 套件」的字串掃描器，好處是可以在 CI 的最小環境跑。
pub fn proof_report_gate(raw : String) -> (Bool, String) {
  let keys = [
    "valid", "invalid", "timeout", "oom", "step_limit", "unknown", "failure",
  ]
  let mut ok = true
  let mut msg = ""
  for k in keys {
    let pat = "\"" + k + "\":"
    match raw.find(pat) {
      Some(i) => {
        let mut j = i + pat.length()
        while j < raw.length() && raw[j] == ' ' {
          j = j + 1
        }
        let mut num = 0
        while j < raw.length() && raw[j] >= '0' && raw[j] <= '9' {
          num = num * 10 + (raw[j].to_int() - 48)
          j = j + 1
        }
        if k != "valid" && num > 0 {
          ok = false
        }
        msg = msg + k + "=" + num.to_string() + " "
      }
      None => {
        ok = false
        msg = msg + k + "=MISSING "
      }
    }
  }
  // 沒有 failure 陣列內容才算乾淨
  if raw.find("\"failures\":[]") is None && raw.find("\"failures\": []") is None {
    ok = false
    msg = msg + "failures=present "
  }
  (ok, msg)
}
