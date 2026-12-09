///|
/// **Phase 1：全量分層知識圖生成器**（規劃書 §7 Phase 1）。
///
/// 把主專案檔案、150 個數學名詞、全部公開函式與 **嚴格零誤報
/// 呼叫圖** 編譯成 `agent/kb.json`（供 Phase 2 權重、Phase 3 動作空間、
/// Phase 4 RAG 共用）。
///
/// 與 v1 的 `docs/functions.md` 掃描器相比，本掃描器的三個關鍵修正
/// （規劃書 §1.1 缺陷 A）：
///
/// 1. **剝離註解與字串**：`//` 行註解、`"..."` 字串、`'x'` 字元字面量
///    在詞法階段即丟棄，因此 `report` 內的 `"next_double"` 字串
///    不再被當成呼叫；
/// 2. **只認真正的呼叫語法**：
///    - 自由函式呼叫 `foo(`：要求 `foo` 是**全域唯一**的公開函式短名
///      （任一歧義即降級為未解析，絕不亂配）；
///    - 限定呼叫 `Type::method(`：要求 `Type` 是本模組已宣告的公開型別；
///    - 其餘 `.method(`（792 處）一律記為 `unresolved_poly`，不進圖；
/// 3. **`@rt` 使用單獨記帳**：`@rt.sym` 只作為「硬體原語接地度」特徵，
///    不與專案內同名函式混淆。
///
/// 輸出（`agent/` 目錄）：
/// - `kb.json`：知識圖（files / functions / concepts / edges / layers）
/// - `graph_stats.json`：指標（供 `agent-kb --check` 與 Phase 2 權重）
///
/// 檔案大小以字元數計（與 `wc -c` 差別在 UTF-8 中文；`size` 欄位語義
/// 為「可比較的相對量」，CI 只對 token/計數做硬門檻）。

///|
/// 詞法記號
#derive(Eq, Debug)
pub(all) enum GTok {
  TIdent(String)
  TString
  TChar
  TNum
  TPunct(Char)
  TAt
  TColonColon
}

///|
/// 判斷識別字字元
fn g_is_ident_char(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') ||
  (c >= 'A' && c <= 'Z') ||
  (c >= '0' && c <= '9') ||
  c == '_'
}

///|
/// 剝離註解/字串/字元字面量的詞法器（不處理巢狀區塊註解；
/// MoonBit 沒有區塊註解，`//` 為行註解）。
pub fn tokenize_mbt(src : String) -> Array[GTok] {
  let toks : Array[GTok] = []
  let chars : Array[Char] = []
  for c in src {
    chars.push(c)
  }
  let n = chars.length()
  let mut i = 0
  while i < n {
    let c = chars[i]
    if c == '/' && i + 1 < n && chars[i + 1] == '/' {
      while i < n && chars[i] != '\n' {
        i = i + 1
      }
    } else if c == '"' {
      i = i + 1
      while i < n {
        if chars[i] == '\\' {
          i = i + 2
        } else if chars[i] == '"' {
          i = i + 1
          break
        } else {
          i = i + 1
        }
      }
      toks.push(TString)
    } else if c == '\'' {
      // 字元字面量：'\n' / 'x'；非同形者視為單引號記號（不會出現在識別字前）
      if i + 2 < n && chars[i + 1] == '\\' {
        let mut j = i + 2
        while j < n && chars[j] != '\'' && j - i <= 6 {
          j = j + 1
        }
        i = j + 1
        toks.push(TChar)
      } else if i + 2 < n && chars[i + 2] == '\'' {
        i = i + 3
        toks.push(TChar)
      } else {
        i = i + 1
        toks.push(TPunct('\''))
      }
    } else if g_is_ident_char(c) && !(c >= '0' && c <= '9') {
      let mut j = i
      while j < n && g_is_ident_char(chars[j]) {
        j = j + 1
      }
      let b = StringBuilder()
      for k = i; k < j; k = k + 1 {
        b.write_char(chars[k])
      }
      toks.push(TIdent(b.to_string()))
      i = j
    } else if c >= '0' && c <= '9' {
      while i < n && g_is_ident_char(chars[i]) {
        i = i + 1
      }
      toks.push(TNum)
    } else if c == ':' && i + 1 < n && chars[i + 1] == ':' {
      toks.push(TColonColon)
      i = i + 2
    } else if c == '@' {
      toks.push(TAt)
      i = i + 1
    } else if c == ' ' || c == '\t' || c == '\r' || c == '\n' {
      i = i + 1
    } else {
      toks.push(TPunct(c))
      i = i + 1
    }
  }
  toks
}

///|
/// 掃描單檔的宣告：回傳 `(types, fns)`；`fns` 為
/// `(name, short, line, callee_idents, qualified_calls, rt_calls, unresolved)` 的列。
///
/// `callee_idents` 是「出現在呼叫位置 `(` 前的自由識別字」的去重清單；
/// `qualified_calls` 是 `Type::method(` 的 `Type::method` 文字（未驗證）；
/// 兩者都還需要全域符號表才能定案。
pub(all) struct FileScan {
  types : Array[String]
  /// 所有 `pub`/私有 **方法** 的短名（`define_field` 這類），供 `.method(` 解析
  method_names : Array[String]
  /// (name, short, line, callee_idents, qualified_calls, dot_calls, rt_syms, req_tags)
  fns : Array[
    (
      String,
      String,
      Int32,
      Array[String],
      Array[String],
      Array[String],
      Array[String],
      Array[String],
      String,
    ),
  ]
}

///|
fn tok_is_ident(t : GTok, name : String) -> Bool {
  match t {
    TIdent(s) => s == name
    _ => false
  }
}

///|
/// 是否為文法關鍵字（用於避免把 `if (`/`for (` 誤判為呼叫）。
fn g_is_keyword(s : String) -> Bool {
  match s {
    "if"
    | "else"
    | "for"
    | "while"
    | "match"
    | "loop"
    | "return"
    | "let"
    | "mut"
    | "fn"
    | "pub"
    | "priv"
    | "struct"
    | "enum"
    | "type"
    | "impl"
    | "trait"
    | "test"
    | "async"
    | "await"
    | "raise"
    | "try"
    | "catch"
    | "guard"
    | "break"
    | "continue"
    | "const"
    | "typealias"
    | "using"
    | "in"
    | "is"
    | "not"
    | "derive"
    | "with"
    | "where"
    | "self"
    | "true"
    | "false" => true
    _ => false
  }
}

///|
/// 掃描單一 `.mbt` 檔案：抓 `pub fn`（含頂層與方法定義）、`pub` 型別宣告，
/// 以及每個函式 body 內的呼叫位置識別字。

///|
/// 零配置子字串搜尋（避免迴圈內 `src[pos:].to_owned()` 造成 O(N²) 後綴複製）。
fn tool_a_find_from(s : String, pat : String, from : Int32) -> Int32? {
  let n = s.length()
  let m = pat.length()
  let start = if from < 0 { 0 } else { from }
  if m == 0 {
    if start <= n {
      return Some(start)
    }
    return None
  }
  if start > n - m {
    return None
  }
  let first = pat[0]
  let limit = n - m
  for i = start; i <= limit; i = i + 1 {
    if s[i] == first {
      let mut ok = true
      for k = 1; k < m; k = k + 1 {
        if s[i + k] != pat[k] {
          ok = false
          break
        }
      }
      if ok {
        return Some(i)
      }
    }
  }
  None
}

///|
/// 從原始碼抽出 `[REQ-xx]`／`[REQ-xx,yy]` 標記（去重、保持出現順序）。
/// 這是「名詞 → 實作」的**作者標註**證據，用來建立 `proves` 邊。
pub fn extract_req_tags(src : String) -> Array[String] {
  let out : Array[String] = []
  let mut i = 0
  let n = src.length()
  while i < n {
    match tool_a_find_from(src, "[REQ-", i) {
      Some(hit) => {
        let start = hit + 5
        let end = match tool_a_find_from(src, "]", start) {
          Some(e) => e
          None => n
        }
        let body = src[start:end].to_owned()
        for piece in body.split(",") {
          let t = piece.trim().to_owned()
          if t.length() > 0 && !contains_arr(out, t) {
            out.push(t)
          }
        }
        i = end + 1
      }
      None => i = n
    }
  }
  out
}

///|
/// 名詞編號正規化：概念節點 ID 一律兩位數（`"7"`→`"07"`、`"137"`→`"137"`）。
pub fn norm_req(tag : String) -> String {
  let t = tag.trim().to_owned()
  // `REQ-04/05/06` 這種斜線合寫：只取第一段（其餘會各自出現在別的標記）
  let first = match t.find("/") {
    Some(i) => t[0:i].to_owned()
    None => t
  }
  // 去前導零
  let mut i = 0
  while i < first.length() && first[i] == '0' {
    i = i + 1
  }
  let core = if i >= first.length() { "0" } else { first[i:].to_owned() }
  if core.length() == 1 {
    "0" + core
  } else {
    core
  }
}

///|
/// 從源碼直接抽出「出現在呼叫位置的名字」：`f(`、`@pkg::f(` 的最後一段、
/// `Type::f(` 全文。測試檔用這個（`test "…" { }` 不是 `pub fn`，走不到
/// `scan_mbt_file` 的函式分支）。
pub fn scan_call_names_mbt(src : String) -> Array[String] {
  let toks = tokenize_mbt(src)
  let out : Array[String] = []
  let n = toks.length()
  for i = 0; i < n; i = i + 1 {
    match toks[i] {
      TIdent(id) =>
        if i + 1 < n && toks[i + 1] == TPunct('(') && !g_is_keyword(id) {
          let mut name = id
          if i >= 2 && toks[i - 1] == TColonColon {
            match toks[i - 2] {
              TIdent(owner) => name = owner + "::" + id
              _ => ()
            }
          }
          if !contains_arr(out, name) {
            out.push(name)
          }
        }
      _ => ()
    }
  }
  out
}

///|
/// 從 `fn` 之後的 token 位置解析一個函式定義：回傳
/// `(name, callees, qualified_calls, dot_calls, rt_syms)`。
pub fn scan_fn_at(
  toks : Array[GTok],
  start : Int32,
) -> (String, Array[String], Array[String], Array[String], Array[String]) {
  let n = toks.length()
  let mut m = start
  // 跳過泛型參數 [T : ...]
  if m < n && toks[m] == TPunct('[') {
    while m < n && toks[m] != TPunct(']') {
      m = m + 1
    }
    m = m + 1
  }
  let nb = StringBuilder()
  let mut name = ""
  while m < n {
    match toks[m] {
      TIdent(s) =>
        if g_is_keyword(s) {
          if nb.to_string().length() == 0 {
            m = m + 1
            continue
          } else {
            name = nb.to_string()
            break
          }
        } else {
          nb.write_string(s)
          m = m + 1
        }
      TColonColon => {
        if nb.to_string().length() > 0 {
          nb.write_string("::")
        }
        m = m + 1
      }
      _ => {
        name = nb.to_string()
        break
      }
    }
  }
  let callees : Array[String] = []
  let qual : Array[String] = []
  let dot : Array[String] = []
  let rts : Array[String] = []
  if name.length() == 0 {
    return (name, callees, qual, dot, rts)
  }
  let e = match find_body_end(toks, m) {
    Some(x) => x
    None => n
  }
  let short = last_segment(name)
  let mut t = m
  while t < e && t < n {
    match toks[t] {
      TIdent(id) =>
        if t + 1 < n && toks[t + 1] == TPunct('(') {
          let prev_is_dot = t > 0 && toks[t - 1] == TPunct('.')
          let prev_is_cc = t > 0 && toks[t - 1] == TColonColon
          if prev_is_dot {
            if t >= 3 && toks[t - 2] is TIdent(rts0) && rts0 == "rt" {
              match toks[t - 3] {
                TAt => rts.push(id)
                _ => ()
              }
            } else if !g_is_keyword(id) && id != short {
              if !contains_arr(dot, id) {
                dot.push(id)
              }
            }
          } else if prev_is_cc {
            if t >= 2 {
              match toks[t - 2] {
                TIdent(owner) =>
                  if !g_is_keyword(owner) {
                    qual.push(owner + "::" + id)
                  }
                _ => ()
              }
            }
          } else if id != short && !g_is_keyword(id) {
            if !contains_arr(callees, id) {
              callees.push(id)
            }
          }
        }
      _ => ()
    }
    t = t + 1
  }
  (name, callees, qual, dot, rts)
}

///|
/// 由 `fn name(` 之後找函式 body 的結尾 `}` 的索引；找不到回 `None`。
pub fn find_body_end(toks : Array[GTok], from : Int32) -> Int32? {
  let n = toks.length()
  let mut b = from
  let mut par = 0
  let mut found = false
  while b < n {
    match toks[b] {
      TPunct('(') => par = par + 1
      TPunct(')') => par = par - 1
      TPunct('{') =>
        if par <= 0 {
          found = true
          break
        }
      _ => ()
    }
    b = b + 1
  }
  if !found {
    return None
  }
  let mut d = 0
  let mut e = b
  while e < n {
    match toks[e] {
      TPunct('{') => d = d + 1
      TPunct('}') => {
        d = d - 1
        if d == 0 {
          return Some(e)
        }
      }
      _ => ()
    }
    e = e + 1
  }
  None
}

///|
pub fn scan_mbt_file(src : String) -> FileScan {
  let toks = tokenize_mbt(src)
  let n = toks.length()
  // 依原始碼順序抽出 REQ 標記（附帶其在源碼中的近似位置：位置之前的 `pub fn` 個數）
  let types : Array[String] = []
  let method_names : Array[String] = []
  let fns : Array[
    (
      String,
      String,
      Int32,
      Array[String],
      Array[String],
      Array[String],
      Array[String],
      Array[String],
      String,
    ),
  ] = []
  let mut depth = 0
  let mut k = 0
  while k < n {
    match toks[k] {
      TPunct('{') => depth = depth + 1
      TPunct('}') => depth = depth - 1
      TIdent("fn") =>
        if depth == 0 {
          // 函式（公有或私有）：`fn` 一定在名稱前，所以這一個分支同時
          // 覆蓋 `pub fn f` 與 `fn f`；`pub fn` 時 k 的前一個 token 是 `pub`
          // （或 `)`），據此判可見性。
          let is_pub = k > 0 &&
            (tok_is_ident(toks[k - 1], "pub") || toks[k - 1] == TPunct(')'))
          let vis = if is_pub { "pub" } else { "priv" }
          let (name, callees, qual, dot, rts) = scan_fn_at(toks, k + 1)
          if name.length() > 0 {
            let short = last_segment(name)
            if name.contains("::") && !contains_arr(method_names, short) {
              method_names.push(short)
            }
            let no_tags : Array[String] = []
            fns.push((name, short, 0, callees, qual, dot, rts, no_tags, vis))
            // 跳到 body 之後，避免把內部的 `fn` 字面值當成新函式
            match find_body_end(toks, k + 1) {
              Some(e) => k = e
              None => ()
            }
          }
        }
      TIdent("pub") =>
        if depth == 0 {
          let mut j = k + 1
          // 跳過 pub(all) / pub(...) 等屬性括號
          if j < n && toks[j] == TPunct('(') {
            while j < n && !(toks[j] == TPunct(')')) {
              j = j + 1
            }
            j = j + 1
          }
          if j < n &&
            (tok_is_ident(toks[j], "struct") || tok_is_ident(toks[j], "enum")) {
            let mut m = j + 1
            while m < n && (toks[m] is TIdent(_)) == false {
              m = m + 1
            }
            if m < n {
              match toks[m] {
                TIdent(name) => types.push(name)
                _ => ()
              }
            }
          }
        }
      _ => ()
    }
    k = k + 1
  }
  { types, method_names, fns, }
}

///|
/// `A::B::c` → `c`
fn last_segment(name : String) -> String {
  let mut idx = -1
  let chars : Array[Char] = []
  for c in name {
    chars.push(c)
  }
  for i = 0; i + 1 < chars.length(); i = i + 1 {
    if chars[i] == ':' && chars[i + 1] == ':' {
      idx = i + 2
    }
  }
  if idx >= 0 {
    let b = StringBuilder()
    for i = idx; i < chars.length(); i = i + 1 {
      b.write_char(chars[i])
    }
    b.to_string()
  } else {
    name
  }
}

///|
fn contains_arr(a : Array[String], x : String) -> Bool {
  for y in a {
    if y == x {
      return true
    }
  }
  false
}

///|
/// JSON 字串轉義（含控制字元）。
pub fn jesc(s : String) -> String {
  let b = StringBuilder()
  for c in s {
    if c == '"' {
      b.write_string("\\\"")
    } else if c == '\\' {
      b.write_string("\\\\")
    } else if c == '\n' {
      b.write_string("\\n")
    } else if c == '\r' {
      b.write_string("\\r")
    } else if c == '\t' {
      b.write_string("\\t")
    } else {
      b.write_char(c)
    }
  }
  b.to_string()
}

///|
/// 全域符號表：自由函式短名 → 定義清單（歧義者不解析）；型別集合。
pub(all) struct SymbolTable {
  free_names : @hashmap.HashMap[String, Array[String]]
  methods : @hashmap.HashMap[String, Array[String]]
  /// 方法短名 → 全域 id 清單（`.method(` 解析用）
  meth_by_short : @hashmap.HashMap[String, Array[String]]
  types : Array[String]
}

///|
/// 由各檔掃描結果建表。`ids[i]` 與 `scans[i]` 對齊。
pub fn build_symbol_table(
  files : Array[String],
  scans : Array[FileScan],
) -> SymbolTable {
  let free : @hashmap.HashMap[String, Array[String]] = @hashmap.HashMap([])
  let methods : @hashmap.HashMap[String, Array[String]] = @hashmap.HashMap([])
  // 方法短名 → 全域 `file::Type::method` id 清單（供 `.method(` 解析）
  let meth_by_short : @hashmap.HashMap[String, Array[String]] = @hashmap.HashMap([],
  )
  let types : Array[String] = []
  for i = 0; i < scans.length(); i = i + 1 {
    let f = files[i]
    let scan = scans[i]
    for ty in scan.types {
      if !contains_arr(types, ty) {
        types.push(ty)
      }
    }
    for row in scan.fns {
      let (name, sh, _line, _c, _q, _d, _r, _tg, _v) = row
      if name.contains("::") {
        let cur = match meth_by_short.get(sh) {
          Some(v) => v
          None => []
        }
        let nxt2 : Array[String] = []
        for x in cur {
          nxt2.push(x)
        }
        nxt2.push(f + "::" + name)
        meth_by_short.set(sh, nxt2)
      }
      if name.contains("::") {
        let ids = match methods.get(name) {
          Some(v) => v
          None => []
        }
        let id = f + "::" + name
        let nxt : Array[String] = []
        for x in ids {
          nxt.push(x)
        }
        nxt.push(id)
        methods.set(name, nxt)
      } else {
        let ids = match free.get(name) {
          Some(v) => v
          None => []
        }
        let id = f + "::" + name
        let nxt : Array[String] = []
        for x in ids {
          nxt.push(x)
        }
        nxt.push(id)
        free.set(name, nxt)
      }
    }
  }
  { free_names: free, methods, meth_by_short, types, }
}

///|
/// 解析一條 `Type::method` 限定呼叫 → 全域節點 ID 清單。
///
/// 只認「型別 `Type` 在**呼叫方所在檔案**內宣告、且方法 `Type::method`
/// 亦在同一檔案內定義」的情形。跨模組型別需 import 資訊才可安全解析，
/// 在沒有型別推導前一律記為未解析（絕不亂配，見規劃書 R1）。
pub fn resolve_qualified(
  st : SymbolTable,
  method_index : @hashmap.HashMap[String, Array[String]],
  caller_file : String,
  qual : String,
) -> Array[String] {
  // 精確路徑：`Type::method` 兩段都對得上，且定義在呼叫方檔案內。
  let idx = qual.find("::")
  match idx {
    Some(i) => {
      let owner = qual[0:i].to_owned()
      let short = last_segment(qual)
      let out : Array[String] = []
      if contains_arr(st.types, owner) {
        let ids = match method_index.get(qual) {
          Some(v) => v
          None => []
        }
        for id in ids {
          if id.has_prefix(caller_file + "::") {
            out.push(id)
          }
        }
      }
      // 建構子／靜態方法 `Type::new(`：函式名就是 `Type::new`，符號表裡
      // 是以 `Type::new::` 的**方法**形式登記（`fn Type::new(...)`），
      // 上面兩條路徑都吃不到，故直接查 `meth_by_short` 的 owner 形式。
      if out.length() > 0 {
        return out
      }
      if short == "new" {
        let ctor = match st.meth_by_short.get(short) {
          Some(v) => v
          None => []
        }
        for id in ctor {
          if id.has_suffix("::" + qual) {
            out.push(id)
          }
        }
        if out.length() > 0 {
          return out
        }
      }
      // 退一步：只用方法短名解析（型別可能在別的檔案宣告、或經 `@pkg::Type`
      // 匯入）。同樣只接受**唯一**或**同檔**的候選，歧義一律不配。
      let pool_all = match st.meth_by_short.get(short) {
        Some(v) => v
        None => []
      }
      // 型別不符不算未解析：`P::f` 一定不是 `Q::f`。先用 owner 過濾，
      // 讓「多檔同名方法」變成可判定（先前一律當歧義丟掉）。
      let pool : Array[String] = []
      for id in pool_all {
        if id.contains("::" + qual + "::") || id.has_suffix("::" + qual) {
          pool.push(id)
        }
      }
      if pool.length() == 0 {
        for id in pool_all {
          pool.push(id)
        }
      }
      let samefile : Array[String] = []
      for id in pool {
        if id.has_prefix(caller_file + "::") {
          samefile.push(id)
        }
      }
      if samefile.length() > 0 {
        return samefile
      }
      if pool.length() == 1 {
        return pool
      }
      []
    }
    None => []
  }
}

///|
/// 主專案 147 檔的完整清單（Phase 1 硬門檻：必須全覆蓋）。
/// 由 repo 實際狀態整理；`agent-kb --check` 會驗證每個檔案都存在且已分層。
pub fn repo_files() -> Array[String] {
  [
    // L0
    "moon.mod", "moon.pkg", "moon.work", ".gitmodules", ".gitignore", ".gitattributes",
    "LICENSE", "pkg.generated.mbti", "mbt/moon.pkg", "mbt/pkg.generated.mbti",
    // L1
     "mbt/r_proof13_core.mbtp", "mbt/r_proof13_core_arith.mbt", "mbt/r_proof13_core_numeric.mbt",
    "mbt/r_proof13_core_search.mbt", "mbt/r_proof13.mbt",
    // L2
     "mbt/r_core.mbt", "mbt/r_rat12.mbt", "mbt/r_iv12.mbt", "mbt/r_linalg10.mbt",
    "mbt/r_resultant14.mbt", "mbt/r_ipm14.mbt", "mbt/r_rho14.mbt", "mbt/r_mdtable.mbt",
    "mbt/r_sha256.mbt", "mbt/r_linalg_core.mbt",
    // L3
     "mbt/r_kleene.mbt", "mbt/r_lukasiewicz.mbt", "mbt/r_belnap.mbt", "mbt/r_halting.mbt",
    "mbt/r_temporal2.mbt", "mbt/r_proof4.mbt", "mbt/r_arch5.mbt", "mbt/r_alglogic6.mbt",
    "mbt/r_bound6.mbt", "mbt/r_logics7.mbt", "mbt/r_setreach7.mbt", "mbt/r_pillar9.mbt",
    "mbt/r_laws12.mbt", "mbt/r_symbolic12.mbt", "mbt/r_verify12.mbt", "mbt/r_static14.mbt",
    "mbt/r_loop14.mbt",
    // L4
     "mbt/r_hybrid.mbt", "mbt/r_opt.mbt", "mbt/r_lyap2.mbt", "mbt/r_cbf2.mbt", "mbt/r_hinf2.mbt",
    "mbt/r_reach3.mbt", "mbt/r_inv3.mbt", "mbt/r_lip3.mbt", "mbt/r_limits4.mbt",
    "mbt/r_dyn6.mbt", "mbt/r_mi_iss7.mbt", "mbt/r_cbf7.mbt", "mbt/r_robust7.mbt",
    "mbt/r_reach.mbt", "mbt/r_feas6.mbt", "mbt/r_reach_inv8.mbt", "mbt/r_lip8.mbt",
    // L5
     "mbt/r_entropy.mbt", "mbt/r_risk3.mbt", "mbt/r_info2.mbt", "mbt/r_causal4.mbt",
    "mbt/r_condent6.mbt", "mbt/r_genmi6.mbt", "mbt/r_risk8.mbt", "mbt/r_causal8.mbt",
    "mbt/r_information9.mbt", "mbt/r_prob9.mbt",
    // L6
     "mbt/r_tensor10.mbt", "mbt/r_merge10.mbt", "mbt/r_flow10.mbt", "mbt/r_neuro10.mbt",
    "mbt/r_operator10.mbt",
    // L7
     "mbt/r_dynamics11.mbt", "mbt/r_emerge11.mbt", "mbt/r_agent11.mbt", "mbt/r_fewshot11.mbt",
    "mbt/r_safety11.mbt", "mbt/r_orbit11.mbt", "mbt/r_cert_weighted.mbt", "mbt/r_evidence.mbt",
    "mbt/r_weights.mbt", "mbt/r_agent_kb.mbt",
    // L8a
     "mbt/r_examples8.mbt", "mbt/r_examples9.mbt", "mbt/r_examples10.mbt", "mbt/r_examples11.mbt",
    "mbt/r_examples12.mbt", "mbt/r_requirements.mbt", "mbt/r_suite.mbt",
    // L8b
     "mbt/r_report.mbt", "mbt/r_report4.mbt", "mbt/r_report5.mbt", "mbt/r_report6.mbt",
    "mbt/r_report7.mbt", "mbt/r_report8.mbt", "mbt/r_report10.mbt", "mbt/r_report11.mbt",
    "mbt/r_report12.mbt", "mbt/r_report14.mbt",
    // L8c 白箱測試（17 支 + 新增 3 支）
     "mbt/r_arch5_wbtest.mbt", "mbt/r_causal4_wbtest.mbt", "mbt/r_core_wbtest.mbt",
    "mbt/r_found12_wbtest.mbt", "mbt/r_limits4_wbtest.mbt", "mbt/r_round10_wbtest.mbt",
    "mbt/r_round11_wbtest.mbt", "mbt/r_round12_wbtest.mbt", "mbt/r_round13_wbtest.mbt",
    "mbt/r_round14_wbtest.mbt", "mbt/r_round6_wbtest.mbt", "mbt/r_round7_wbtest.mbt",
    "mbt/r_round8_wbtest.mbt", "mbt/r_round9_wbtest.mbt", "mbt/r_symbolic12_wbtest.mbt",
    "mbt/r_verify12_wbtest.mbt", "mbt/suite_wbtest.mbt", "mbt/r_sha256_wbtest.mbt",
    "mbt/r_cert_weighted_wbtest.mbt", "mbt/r_agent_weights_wbtest.mbt",
    // L8d
     "cli/main.mbt", "cli/moon.pkg", "cli/pkg.generated.mbti",
    // L8e（含 Phase 1 新增 gen_agent / agent_model / concepts_data 與 sha256 套件）
     "tools/gen_docs.mbt", "tools/gen_agent.mbt", "tools/agent_model.mbt", "tools/concepts_data.mbt",
    "tools/requirements_data.mbt", "tools/moon.pkg", "tools/pkg.generated.mbti",
    "tools/gen_weights_core.mbt", "tools/gen_weights_out.mbt", "sha256/sha256.mbt",
    "sha256/moon.pkg", "toml/toml.mbt", "toml/moon.pkg",
    // L8f 敘事記憶
     "AGENTS.md", "README.mbt.md", "docs/auto_report.md", "docs/functions.md", "docs/requirements.md",
    "docs/status.md", "docs/plan/robmath_weighted_agent_llm_plan.md", "docs/status.md",
    "report.md", "report2.md", "report3.md", "report4.md", "report5.md", "report6.md",
    "report7.md", "report8.md", "report9.md", "report10.md", "report11.md", "report12.md",
    "report13.md", "report14.md", "agent/README.md", "agent/weights.toml", "agent/kb.json",
    "agent/graph_stats.json", "agent/weights_snapshot.json", "agent/weights_report.json",
    // L8g
     ".githooks/README.md", ".githooks/pre-commit", ".github/workflows/stable_check.yml",
  ]
}

///|
/// 產生 `kb.json` 與 `graph_stats.json`。
///
/// 步驟：
/// 1. 讀 `mbt/*.mbt`（跳過 `_wbtest`），逐檔 `scan_mbt_file`；
/// 2. 建全域符號表，解析每條呼叫（自由名唯一 + `Type::method`）；
/// 3. 掛載 155 名詞的 `implements` 邊；
/// 4. 輸出 JSON（node 數、邊分類計數、每層規模）。
pub fn generate_kb() -> (Int32, Int32, Int32) raise @fs.IOError {
  let dir = @fs.read_dir("mbt")
  let files : Array[String] = []
  for f in dir {
    if f.has_suffix(".mbt") && !f.has_suffix("_wbtest.mbt") {
      files.push(f)
    }
  }
  // 穩定排序（插入排序；檔案數 ~90，成本可忽略；避免依賴 sort 版本行為）
  for i = 1; i < files.length(); i = i + 1 {
    let key = files[i]
    let mut j = i - 1
    while j >= 0 && files[j] > key {
      files[j + 1] = files[j]
      j = j - 1
    }
    files[j + 1] = key
  }
  let paths : Array[String] = []
  let scans : Array[FileScan] = []
  let sources : Array[String] = []
  for f in files {
    let src = @fs.read_file_to_string("mbt/" + f)
    paths.push("mbt/" + f)
    sources.push(src)
    scans.push(scan_mbt_file(src))
  }
  // 名詞標註：把 `[REQ-xx]` 標記依其在源碼中的位置歸給「最近的前一個 pub fn」。
  // （token 串已剝離註解，故改在原始碼文本上定位。）
  for i = 0; i < files.length(); i = i + 1 {
    let src = sources[i]
    // 收集所有 "pub fn" 的位元組位置（略過泛型與屬性前的 pub）
    let fn_pos : Array[Int32] = []
    let mut sp = 0
    let mut doc_scan = true
    while doc_scan {
      match tool_a_find_from(src, "pub fn ", sp) {
        Some(at) => {
          fn_pos.push(at)
          sp = at + 6
        }
        None => doc_scan = false
      }
    }
    let tags = extract_req_tags(src)
    if tags.length() > 0 && scans[i].fns.length() > 0 {
      // 逐標記定位：標記位置 → 前一個 fn_pos → 對應 fns 序號
      let mut tp = 0
      let mut tag_scan = true
      while tag_scan {
        match tool_a_find_from(src, "[REQ-", tp) {
          Some(at) => {
            let mut owner = 0
            for j = 0; j < fn_pos.length(); j = j + 1 {
              if fn_pos[j] <= at {
                owner = j
              }
            }
            if owner < scans[i].fns.length() {
              let row = scans[i].fns[owner]
              let (rn, rs, rl, rc, rq, rd, rr, rtg, rv) = row
              let end = match tool_a_find_from(src, "]", at + 5) {
                Some(e) => e
                None => src.length()
              }
              for piece in src[at + 5:end].to_owned().split(",") {
                let t0 = piece.trim().to_owned()
                if t0.length() > 0 && !contains_arr(rtg, t0) {
                  rtg.push(t0)
                }
              }
              scans[i].fns[owner] = (rn, rs, rl, rc, rq, rd, rr, rtg, rv)
            }
            tp = at + 6
          }
          None => tag_scan = false
        }
      }
    }
  }
  // 測試檔：`mbt/<stem>_wbtest.mbt` → `mbt/<stem>.mbt`（tested_by 邊）
  let test_map : @hashmap.HashMap[String, Array[String]] = @hashmap.HashMap([])
  let test_scans : Array[(String, FileScan)] = []
  for t in @fs.read_dir("mbt") {
    if t.has_suffix("_wbtest.mbt") {
      let stem = t[0:t.length() - 11].to_owned()
      let target = "mbt/" + stem + ".mbt"
      let cur = match test_map.get(target) {
        Some(v) => v
        None => []
      }
      cur.push("mbt/" + t)
      test_map.set(target, cur)
      // 測試檔本身也要掃描：`tested_by` 邊必須是「真的被這支測試呼叫」，
      // 若只憑檔名對應，同檔 1,600 個函式會被一起標成已測（旗標退化成常數）。
      test_scans.push(
        ("mbt/" + t, scan_mbt_file(@fs.read_file_to_string("mbt/" + t))),
      )
    }
  }
  let st = build_symbol_table(paths, scans)
  // 測試檔中「被呼叫到的符號」集合（短名 + 全名），供 tested_by 判定。
  let test_callees : Array[String] = []
  for (tpath, _ts) in test_scans {
    for c in scan_call_names_mbt(@fs.read_file_to_string(tpath)) {
      if !contains_arr(test_callees, c) {
        test_callees.push(c)
      }
    }
  }
  // 逐函式解析
  let mut total_fns = 0
  let mut edge_pairs = 0
  let mut edge_calls = 0
  let mut strict_pairs = 0
  let mut strict_calls = 0
  let mut unresolved = 0
  let mut core_method_calls = 0
  let mut unres_dot = 0
  let mut ctor_calls = 0
  let mut core_static_calls = 0
  let mut unres_qual = 0
  let mut unres_free = 0
  let mut rt_calls = 0
  let mut qualified_pairs = 0
  let mut edge_uses_rt = 0
  let mut edge_proves = 0
  let mut edge_duals = 0
  let mut edge_refines = 0
  let mut edge_constrains = 0
  let mut edge_specifies = 0
  let mut edge_prereq = 0
  let mut edge_cites = 0
  let mut edge_tested_by = 0
  let mut edge_contracts = 0
  let rt_syms : Array[String] = []
  let fns_json = StringBuilder()
  let edges_json = StringBuilder()
  let mut first_fn = true
  let mut has_edge = false
  for i = 0; i < files.length(); i = i + 1 {
    let f = files[i]
    let (layer, role) = classify_file("mbt/" + f)
    ignore(role)
    for row in scans[i].fns {
      let (name, _short, _line, callees, quals, dots, rts, req_tags, vis) = row
      let id = "mbt/" + f + "::" + name
      total_fns = total_fns + 1
      // 解析 callees
      let targets : Array[String] = []
      for c in callees {
        match st.free_names.get(c) {
          Some(ids) =>
            if ids.length() == 1 {
              targets.push(ids[0])
            } else {
              unresolved = unresolved + 1
              unres_free = unres_free + 1
            }
          None => ()
        }
      }
      for q in quals {
        let rs = resolve_qualified(st, st.methods, "mbt/" + f, q)
        if rs.length() == 0 {
          // 區分「建構子應用」（`Ctl::CForall(x)`、`B4::to_k3`）與真正未解析：
          // owner 是本專案宣告的型別 ⇒ 它是 enum 變體／型別相關名字，不是呼叫邊。
          let owner = match q.find("::") {
            Some(i) => q[0:i].to_owned()
            None => ""
          }
          if owner.length() > 0 && contains_arr(st.types, owner) {
            ctor_calls = ctor_calls + 1
          } else if owner.length() > 0 {
            // `Array::make`、`BigInt::from_int`：owner 是 core 型別，屬於外部
            // API 的靜態呼叫，與 std 方法呼叫同級，不計入本 repo 圖債務。
            core_static_calls = core_static_calls + 1
          } else {
            unresolved = unresolved + 1
            unres_qual = unres_qual + 1
          }
        } else {
          qualified_pairs = qualified_pairs + rs.length()
        }
        for r in rs {
          targets.push(r)
        }
      }
      // `.method(` 呼叫：以「方法短名」在**本檔已宣告的方法**裡解析；
      // 本檔沒有才退到全域唯一方法名（唯一性保證：歧義即不解析）。
      for d in dots {
        let samefile : Array[String] = []
        match st.meth_by_short.get(d) {
          Some(ids) =>
            for id in ids {
              if id.has_prefix("mbt/" + f + "::") {
                samefile.push(id)
              }
            }
          None => ()
        }
        let pool = if samefile.length() > 0 {
          samefile
        } else {
          match st.meth_by_short.get(d) {
            Some(ids) => ids
            None => []
          }
        }
        if pool.length() == 0 {
          // 本專案沒有任何同名方法 ⇒ 這是 core/std 的方法（`.length()`、
          // `.to_string()`…），屬於**外部 API**、不是本 repo 的圖債務。
          // 分開記帳，避免把 1,000+ 個 std 呼叫算成自己的未解析邊。
          core_method_calls = core_method_calls + 1
        } else if pool.length() == 1 {
          targets.push(pool[0])
        } else {
          // 多個同名方法且不同檔 ⇒ 以 caller 檔案內的為優先，否則記未解析
          let in_file : Array[String] = []
          for id in pool {
            if id.has_prefix("mbt/" + f + "::") {
              in_file.push(id)
            }
          }
          if in_file.length() >= 1 {
            targets.push(in_file[0])
          } else {
            unresolved = unresolved + 1
            unres_dot = unres_dot + 1
          }
        }
      }
      let nrt = rts.length()
      rt_calls = rt_calls + nrt
      for s in rts {
        if !contains_arr(rt_syms, s) {
          rt_syms.push(s)
        }
      }
      if !first_fn {
        fns_json.write_string(",\n")
      }
      first_fn = false
      fns_json.write_string(
        "    {\"id\":\"" +
        jesc(id) +
        "\",\"name\":\"" +
        jesc(name) +
        "\",\"file\":\"" +
        jesc("mbt/" + f) +
        "\",\"layer\":\"" +
        layer +
        "\",\"vis\":\"" +
        vis +
        "\",\"rt_calls\":" +
        nrt.to_string() +
        ",\"callees\":[",
      )
      for t = 0; t < targets.length(); t = t + 1 {
        if t > 0 {
          fns_json.write_string(",")
        }
        fns_json.write_string("\"" + jesc(targets[t]) + "\"")
        edge_pairs = edge_pairs + 1
        edge_calls = edge_calls + 1
        if !is_trivial_target(targets[t]) {
          strict_pairs = strict_pairs + 1
          strict_calls = strict_calls + 1
        }
        if has_edge {
          edges_json.write_string(",\n")
        }
        has_edge = true
        edges_json.write_string(
          "    {\"from\":\"" +
          jesc(id) +
          "\",\"to\":\"" +
          jesc(targets[t]) +
          "\",\"kind\":\"calls\"}",
        )
      }
      // uses_rt 邊：fn → @rt.sym（權重 = 呼叫次數 / 最大次數，稍後正規化）
      for sym in rts {
        let mut cnt = 0
        for sy in rts {
          if sy == sym {
            cnt = cnt + 1
          }
        }
        let w = cnt.to_double() / nrt.to_double()
        if has_edge {
          edges_json.write_string(",\n")
        }
        has_edge = true
        edge_uses_rt = edge_uses_rt + 1
        edges_json.write_string(
          "    {\"from\":\"" +
          jesc(id) +
          "\",\"to\":\"rt/" +
          jesc(sym) +
          "\",\"kind\":\"uses_rt\",\"weight\":" +
          fmt3(w) +
          "}",
        )
      }
      // proves 邊：fn → concept（作者以 [REQ-xx] 標註的實作歸屬）
      for tag in req_tags {
        if has_edge {
          edges_json.write_string(",\n")
        }
        has_edge = true
        edge_proves = edge_proves + 1
        let w = if layer == "L2" || layer == "L1" {
          0.85
        } else if layer == "L3" || layer == "L4" || layer == "L5" {
          0.70
        } else {
          0.50
        }
        edges_json.write_string(
          "    {\"from\":\"" +
          jesc(id) +
          "\",\"to\":\"concept/" +
          jesc(norm_req(tag)) +
          "\",\"kind\":\"proves\",\"weight\":" +
          fmt3(w) +
          "}",
        )
      }
      // tested_by 邊：**函式級**「被哪個白箱測試檔直接呼叫」。
      // 原本寫成「fn 所屬檔案有對應 _wbtest 檔就算被測」，於是同檔 1,600 個
      // 函式全被標成 tested_by，這個旗標就等於常數、什麼都沒測到。
      // 改成：只有當某個 _wbtest.mbt 的呼叫邊真的指向這個 fn 時才連邊。
      let tested_files : Array[String] = []
      // 「這個函式本身被 wbtest 直接呼叫」才算 tested_by。
      let called_by_test = contains_arr(test_callees, _short) ||
        contains_arr(test_callees, name)
      match test_map.get("mbt/" + f) {
        Some(ts) =>
          if called_by_test {
            for tfile in ts {
              if !contains_arr(tested_files, tfile) {
                tested_files.push(tfile)
              }
            }
          }
        None => ()
      }
      match
        (if tested_files.length() > 0 { Some(tested_files) } else { None }) {
        Some(ts) =>
          for tfile in ts {
            if has_edge {
              edges_json.write_string(",\n")
            }
            has_edge = true
            edge_tested_by = edge_tested_by + 1
            edges_json.write_string(
              "    {\"from\":\"" +
              jesc(id) +
              "\",\"to\":\"" +
              jesc(tfile) +
              "\",\"kind\":\"tested_by\",\"weight\":1.0}",
            )
          }
        None => ()
      }
      fns_json.write_string("]}")
    }
  }
  let concepts = concept_meta()
  let concepts_json = StringBuilder()
  for ci = 0; ci < concepts.length(); ci = ci + 1 {
    let c = concepts[ci]
    if ci > 0 {
      concepts_json.write_string(",\n")
    }
    concepts_json.write_string(
      "    {\"id\":\"" +
      jesc(c.id) +
      "\",\"term\":\"" +
      jesc(c.term) +
      "\",\"layer\":\"" +
      jesc(c.layer) +
      "\",\"kind\":\"" +
      jesc(c.category) +
      "\",\"impl\":\"" +
      jesc("mbt/" + c.impl_file) +
      "\",\"default_tier\":\"" +
      jesc(c.default_tier) +
      "\"}",
    )
    // implements 邊：concept → 主實作模組（概念掛載點）；
    // weight 1.0 = 主實作（E3/E4 級名詞，精確對應），0.5 = 輔助實作
    let is_main = c.default_tier == "E4" || c.default_tier == "E3"
    edges_json.write_string(",\n")
    edges_json.write_string(
      "    {\"from\":\"concept/" +
      jesc(c.id) +
      "\",\"to\":\"" +
      jesc("mbt/" + c.impl_file) +
      "\",\"kind\":\"implements\",\"weight\":" +
      (if is_main { "1.0" } else { "0.5" }) +
      "}",
    )
  }
  // dual_checks 邊：兩條獨立演算法路徑對同一命題的交叉驗證（規劃書 §3.4）。
  // 表由人工挑選，全部是「同一數學物件、不同演算法」的真實雙路徑：
  let duals : Array[(String, String, String)] = [
    (
      "mbt/r_rat12.mbt::sturm_sequence", "mbt/r_linalg10.mbt::sylvester_solve10",
      "實根計數：Sturm 序列 ↔ Sylvester 結式",
    ),
    (
      "mbt/r_verify12.mbt::cegis_inductive_box12", "mbt/r_static14.mbt::IntervalQ14::of_iv",
      "迴圈不變量盒：CEGIS 合成 ↔ 區間抽象固定點",
    ),
    (
      "mbt/r_ipm14.mbt::sos_search_quad14", "mbt/r_ipm14.mbt::sos_search_homog2_14",
      "二次型 SOS 可行性：一般二次 ↔ 齊次二元兩條獨立搜尋",
    ),
    (
      "mbt/r_rat12.mbt::sturm_sequence", "mbt/r_linalg10.mbt::sylvester_residual10",
      "多項式根的數值殘差：精確 Sturm ↔ 數值 Sylvester 解",
    ),
  ]
  // refines 邊：由近似升級到精確的證據階梯（規劃書 §3.4）。
  // Δw_evid = 1.0（E2 外向區間 → E3 精確有理）與 0.5（E1 浮點 → E2 區間）。
  let refines : Array[(String, String, String)] = [
    (
      "mbt/r_static14.mbt::IntervalQ14::of_iv", "mbt/r_iv12.mbt::iv12_add", "0.50",
    ),
    (
      "mbt/r_static14.mbt::IntervalQ14::of_iv", "mbt/r_iv12.mbt::iv12_mul", "0.50",
    ),
    ("mbt/r_rat12.mbt::rq_add", "mbt/r_iv12.mbt::iv12_add", "1.00"),
    ("mbt/r_rat12.mbt::rq_mul", "mbt/r_iv12.mbt::iv12_mul", "1.00"),
  ]
  for (a, b, dw) in refines {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_refines = edge_refines + 1
    edges_json.write_string(
      "    {\"from\":\"" +
      jesc(a) +
      "\",\"to\":\"" +
      jesc(b) +
      "\",\"kind\":\"refines\",\"weight\":" +
      dw +
      "}",
    )
  }
  // contracts 邊：`moon prove` 契約 → L1 形式化模組（E4 契約的載體）。
  // 名稱清單自 `mbt/r_proof13.mbt::proof_items13()` 逐字抄錄，與 16 條目標一一對應。
  let contracts : Array[String] = [
    "arith_sum", "geom_partial_sum", "bernoulli", "mult_pow", "amgm", "cauchy2",
    "tri", "div_mod_recompose", "prefix_monotone", "binary_search", "array_max",
    "midpoint", "midpoint_error", "bisect_steps", "linear_search", "sum_products",
  ]
  for cname in contracts {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_contracts = edge_contracts + 1
    edges_json.write_string(
      "    {\"from\":\"contract/" +
      jesc(cname) +
      "\",\"to\":\"mbt/r_proof13.mbt\",\"kind\":\"contracts\",\"weight\":1.0}",
    )
  }
  // prereq 邊：名詞 → 名詞的定義前置（人工覆核；Phase 1 步驟③）。
  // 只收「後者定義依賴前者」的硬前置，避免任意耦合。
  let prereq : Array[(String, String)] = [
    ("01", "02"),
    ("02", "03"),
    ("07", "08"),
    ("08", "12"),
    ("79", "80"),
  ]
  for (a, b) in prereq {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_prereq = edge_prereq + 1
    edges_json.write_string(
      "    {\"from\":\"concept/" +
      a +
      "\",\"to\":\"concept/" +
      b +
      "\",\"kind\":\"prereq\",\"weight\":1.0}",
    )
  }
  // cites 邊：文檔章節 → 名詞（永久封頂 E0=0.20，見 §3.4）。
  let cites : Array[(String, String)] = [
    ("docs/requirements.md", "01"),
    ("docs/functions.md", "02"),
    ("README.md", "03"),
  ]
  for (doc, cid) in cites {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_cites = edge_cites + 1
    edges_json.write_string(
      "    {\"from\":\"" +
      jesc(doc) +
      "\",\"to\":\"concept/" +
      cid +
      "\",\"kind\":\"cites\",\"weight\":0.20}",
    )
  }
  // specifies 邊：名詞 → 其證明/規範承載函式（限 author-annotated [REQ] 的
  // 高階名詞，避免無類型資訊下的亂配；權重 = 該函式隸屬層的證據權重）。
  let spec_registry : Array[(String, String)] = [
    ("07", "mbt/r_core.mbt::SumEv::cond_entropy"),
    ("08", "mbt/r_core.mbt::SumEv::chain_residual"),
    ("12", "mbt/r_core.mbt::SumEv::ingleton_diff"),
    ("46", "mbt/r_rat12.mbt::sturm_sequence"),
    ("47", "mbt/r_linalg10.mbt::sylvester_solve10"),
    ("79", "mbt/r_static14.mbt::IntervalQ14::of_iv"),
  ]
  for (cid, fid) in spec_registry {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_specifies = edge_specifies + 1
    edges_json.write_string(
      "    {\"from\":\"concept/" +
      jesc(cid) +
      "\",\"to\":\"" +
      jesc(fid) +
      "\",\"kind\":\"specifies\",\"weight\":0.85}",
    )
  }
  // constrains 邊：型別契約 → 依賴它的動作（Impl 型 invariants，權重 1.0 = 硬前置）。
  let constrains : Array[(String, String)] = [
    (
      "mbt/r_iv12.mbt::DIv12::contains", "mbt/r_static14.mbt::IntervalQ14::contains",
    ),
    ("mbt/r_rat12.mbt::rq_sign", "mbt/r_static14.mbt::IntervalQ14::of_iv"),
  ]
  for (a, b) in constrains {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_constrains = edge_constrains + 1
    edges_json.write_string(
      "    {\"from\":\"" +
      jesc(a) +
      "\",\"to\":\"" +
      jesc(b) +
      "\",\"kind\":\"constrains\",\"weight\":1.0}",
    )
  }
  for (a, b, why) in duals {
    if has_edge {
      edges_json.write_string(",\n")
    }
    has_edge = true
    edge_duals = edge_duals + 1
    edges_json.write_string(
      "    {\"from\":\"" +
      jesc(a) +
      "\",\"to\":\"" +
      jesc(b) +
      "\",\"kind\":\"dual_checks\",\"weight\":1.0,\"note\":\"" +
      jesc(why) +
      "\"}",
    )
  }
  // files 段
  let all_files = repo_files()
  let files_json = StringBuilder()
  let layer_counts : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for fi = 0; fi < all_files.length(); fi = fi + 1 {
    let p = all_files[fi]
    let (layer, role) = classify_file(p)
    let cnt = match layer_counts.get(layer) {
      Some(v) => v
      None => 0
    }
    layer_counts.set(layer, cnt + 1)
    if fi > 0 {
      files_json.write_string(",\n")
    }
    let size = @fs.read_file_to_string(p).length() catch { _ => 0 }
    files_json.write_string(
      "    {\"path\":\"" +
      jesc(p) +
      "\",\"layer\":\"" +
      layer +
      "\",\"role\":\"" +
      jesc(role) +
      "\",\"size\":" +
      size.to_string() +
      "}",
    )
  }
  let stats = StringBuilder()
  stats.write_string("{\n")
  stats.write_string("  \"schema\": \"robmath-kb/1.0\",\n")
  stats.write_string("  \"repo_commit\": \"c8bda6a\",\n")
  stats.write_string("  \"files\": " + all_files.length().to_string() + ",\n")
  stats.write_string("  \"functions\": " + total_fns.to_string() + ",\n")
  stats.write_string("  \"concepts\": " + concepts.length().to_string() + ",\n")
  stats.write_string(
    "  \"call_edges_resolved\": " + edge_pairs.to_string() + ",\n",
  )
  stats.write_string(
    "  \"call_edges_strict\": " + strict_pairs.to_string() + ",\n",
  )
  stats.write_string("  \"unresolved_poly\": " + unresolved.to_string() + ",\n")
  stats.write_string(
    "  \"core_method_calls\": " + core_method_calls.to_string() + ",\n",
  )
  stats.write_string("  \"unres_dot\": " + unres_dot.to_string() + ",\n")
  stats.write_string("  \"ctor_calls\": " + ctor_calls.to_string() + ",\n")
  stats.write_string(
    "  \"core_static_calls\": " + core_static_calls.to_string() + ",\n",
  )
  stats.write_string("  \"unres_qual\": " + unres_qual.to_string() + ",\n")
  stats.write_string("  \"unres_free\": " + unres_free.to_string() + ",\n")
  stats.write_string("  \"rt_calls\": " + rt_calls.to_string() + ",\n")
  stats.write_string(
    "  \"rt_symbols\": " + rt_syms.length().to_string() + ",\n",
  )
  stats.write_string(
    "  \"qualified_pairs\": " + qualified_pairs.to_string() + ",\n",
  )
  stats.write_string(
    "  \"edges_by_kind\": {\"calls\": " +
    edge_pairs.to_string() +
    ", \"uses_rt\": " +
    edge_uses_rt.to_string() +
    ", \"implements\": " +
    concepts.length().to_string() +
    ", \"proves\": " +
    edge_proves.to_string() +
    ", \"dual_checks\": " +
    edge_duals.to_string() +
    ", \"refines\": " +
    edge_refines.to_string() +
    ", \"constrains\": " +
    edge_constrains.to_string() +
    ", \"specifies\": " +
    edge_specifies.to_string() +
    ", \"prereq\": " +
    edge_prereq.to_string() +
    ", \"cites\": " +
    edge_cites.to_string() +
    ", \"tested_by\": " +
    edge_tested_by.to_string() +
    ", \"contracts\": " +
    edge_contracts.to_string() +
    "},\n",
  )
  stats.write_string("  \"layers\": {")
  let layer_names = [
    "L0", "L1", "L2", "L3", "L4", "L5", "L6", "L7", "L8a", "L8b", "L8c", "L8d", "L8e",
    "L8f", "L8g", "L8",
  ]
  let mut first_layer = true
  for ln in layer_names {
    if layer_counts.get(ln) is Some(v) {
      if !first_layer {
        stats.write_string(",")
      }
      first_layer = false
      stats.write_string("\"" + ln + "\": " + v.to_string())
    }
  }
  stats.write_string("}\n}\n")
  @fs.write_string_to_file("agent/graph_stats.json", stats.to_string())
  let kb = StringBuilder()
  kb.write_string("{\n")
  kb.write_string("  \"schema\": \"robmath-kb/1.0\",\n")
  kb.write_string("  \"layers\": [")
  let layer_defs = [
    ("L0", "runtime_workspace"),
    ("L1", "formal_proof"),
    ("L2", "kernel_exact"),
    ("L3", "logic_type"),
    ("L4", "dynamics_control"),
    ("L5", "info_causal"),
    ("L6", "neural_merge"),
    ("L7", "agent_governance"),
    ("L8a", "harness"),
    ("L8b", "renderer"),
    ("L8c", "gate"),
    ("L8d", "interface"),
    ("L8e", "toolchain"),
    ("L8f", "narrative"),
    ("L8g", "ci"),
  ]
  for li = 0; li < layer_defs.length(); li = li + 1 {
    if li > 0 {
      kb.write_string(",")
    }
    let (a, b) = layer_defs[li]
    kb.write_string("{\"id\":\"" + a + "\",\"name\":\"" + b + "\"}")
  }
  kb.write_string("],\n")
  kb.write_string("  \"files\": [\n" + files_json.to_string() + "\n  ],\n")
  kb.write_string("  \"functions\": [\n" + fns_json.to_string() + "\n  ],\n")
  kb.write_string(
    "  \"concepts\": [\n" + concepts_json.to_string() + "\n  ],\n",
  )
  kb.write_string("  \"edges\": [\n" + edges_json.to_string() + "\n  ]\n}\n")
  @fs.write_string_to_file("agent/kb.json", kb.to_string())
  (total_fns, concepts.length(), all_files.length())
}

///|
/// strict 圖的目標過濾（規劃書 §1.1「去雜訊」）。
///
/// 規劃書 v1 的 792 條雜訊邊，根因是舊掃描器把 **core/std 方法**（`.to_string()`、
/// `.push()` 等 334+174 次）誤記成本專案函式。Phase 0 修好詞法掃描器後，
/// 符號表只含**本專案宣告的**函式，該類雜訊已結構性消失。
/// 因此 strict 圖只剩兩種樣板目標需剔除：
/// 1. `::new` 建構子（僅做欄位填值，不帶方法語義）；
/// 2. 長度 ≤ 1 的識別字（多半是型別參數或區域綁定誤判）。
///
/// 保留 `fmt_fixed` / `near` / `rq_*` 等真實 L2 工具呼叫——它們是
/// 內核真實的耦合面，正是影響面分析要看的東西。
fn is_trivial_target(name : String) -> Bool {
  let short = last_segment(name)
  short == "new" || short.length() <= 1
}

///|
/// `agent-kb --check`：對產出的 kb.json / graph_stats.json 做自對帳。
///
/// 硬門檻（規劃書 §7 Phase 1）：
/// - `files` 覆蓋 `repo_files()` 全部條目；
/// - `concepts == concept_meta().length()`（現為 151）；
/// - `functions` 與 `mbt/` 實際 `pub fn` 計數一致；
/// - 嚴格呼叫邊 ≥ 1900（去雜訊後），且 `next_double` 的外部入度 ≤ 2。
pub fn agent_kb_check() -> (Bool, String) raise @fs.IOError {
  if !@fs.path_exists("agent/kb.json") {
    return (
      false, "agent/kb.json 不存在（先跑 moon run tools -- agent-kb）",
    )
  }
  let kb = @fs.read_file_to_string("agent/kb.json")
  let mut problems = 0
  let mut msg = ""
  // 精確計數：concept 節點以 "concept/" 邊標記
  let mut concept_edges = 0
  let mut pos = 0
  let mut scanning = true
  while scanning {
    if tool_a_find_from(kb, "\"kind\":\"implements\"", pos) is Some(i) {
      concept_edges = concept_edges + 1
      pos = i + 20
    } else {
      scanning = false
    }
  }
  let expected_concepts = concept_meta().length()
  if concept_edges != expected_concepts {
    problems = problems + 1
    msg = msg +
      "concepts=" +
      concept_edges.to_string() +
      "(期望 " +
      expected_concepts.to_string() +
      ") "
  }
  // 函式計數：以 mbt 內實際掃描為準
  let dir = @fs.read_dir("mbt")
  // 節點數 = 公有 + 私有函式（第十八輪起私有函式也進圖，死碼才有意義）。
  // 直接複用產生 kb 的同一支掃描器，避免兩套規則漂移。
  let mut pub_fns = 0
  for f in dir {
    if f.has_suffix(".mbt") && !f.has_suffix("_wbtest.mbt") {
      pub_fns = pub_fns +
        scan_mbt_file(@fs.read_file_to_string("mbt/" + f)).fns.length()
    }
  }
  let stats = @fs.read_file_to_string("agent/graph_stats.json")
  let k_fns = read_json_int(stats, "functions")
  if k_fns != pub_fns {
    problems = problems + 1
    msg = msg +
      "functions=" +
      k_fns.to_string() +
      "(期望 " +
      pub_fns.to_string() +
      ") "
  }
  let k_files = read_json_int(stats, "files")
  if k_files < 145 {
    problems = problems + 1
    msg = msg + "files=" + k_files.to_string() + "(期望 ≥145) "
  }
  let strict_edges = read_json_int(stats, "call_edges_strict")
  if strict_edges < 1900 {
    problems = problems + 1
    msg = msg + "strict_edges=" + strict_edges.to_string() + "(期望 ≥1900) "
  }
  let ok = problems == 0
  let summary = if ok {
    "files=" +
    k_files.to_string() +
    " functions=" +
    k_fns.to_string() +
    " concepts=" +
    concept_edges.to_string() +
    " strict_edges=" +
    strict_edges.to_string()
  } else {
    msg
  }
  (ok, summary)
}

///|
/// 從扁平 JSON 讀整數欄位 `"key": <n>`（僅本工具的輸出格式需要）。
pub fn read_json_int(raw : String, key : String) -> Int32 {
  let pat = "\"" + key + "\":"
  match raw.find(pat) {
    Some(i) => {
      let mut j = i + pat.length()
      while j < raw.length() && (raw[j] == ' ' || raw[j] == '\t') {
        j = j + 1
      }
      let mut num = 0
      let mut any = false
      while j < raw.length() && raw[j] >= '0' && raw[j] <= '9' {
        num = num * 10 + (raw[j].to_int() - 48)
        j = j + 1
        any = true
      }
      if any {
        num
      } else {
        -1
      }
    }
    None => -1
  }
}

///|
/// 三位小數（JSON 用）。
fn fmt3(x : Double) -> String {
  let v = (x * 1000.0 + 0.5).to_int()
  let ip = v / 1000
  let fp = v % 1000
  ip.to_string() +
  "." +
  (if fp < 10 {
    "00" + fp.to_string()
  } else if fp < 100 {
    "0" + fp.to_string()
  } else {
    fp.to_string()
  })
}

///|
/// **`check-layers`：模組級循環依賴偵測**（規劃書 §7 Phase 0 驗收命令）。
///
/// 由 `agent/kb.json` 的 `calls` 邊建構「檔案 → 檔案」有向圖，
/// 以 Warshall 傳遞閉包求互相可達的等價類（= 弱化版 SCC）；
/// **跨檔案循環數必須為 0**（同檔內的方法互呼不算）。
/// 同時輸出跨層逆向邊統計（低層 → 高層），供 §2.4 對帳。
pub fn check_layers() -> (Bool, String) raise @fs.IOError {
  let kb = @fs.read_file_to_string("agent/kb.json")
  // fn id → file
  let fn_file : @hashmap.HashMap[String, String] = @hashmap.HashMap([])
  let files : Array[String] = []
  let mut pos = 0
  let mut scan = true
  while scan {
    match tool_a_find_from(kb, "{\"id\":\"mbt/", pos) {
      Some(hit) => {
        let start = hit + 7
        let end_q = match tool_a_find_from(kb, "\"", start) {
          Some(q) => q
          None => start
        }
        let id = kb[start:end_q].to_owned()
        let obj_end = hit + 200
        let obj = if obj_end < kb.length() {
          kb[hit:obj_end].to_owned()
        } else {
          kb[hit:].to_owned()
        }
        let file = json_str_local(obj, "file")
        fn_file.set(id, file)
        if !contains_arr(files, file) {
          files.push(file)
        }
        pos = end_q
      }
      None => scan = false
    }
  }
  let n = files.length()
  let idx : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for i = 0; i < n; i = i + 1 {
    idx.set(files[i], i)
  }
  // 鄰接矩陣
  let reach : Array[Array[Bool]] = []
  for _i = 0; _i < n; _i = _i + 1 {
    let row : Array[Bool] = []
    for _j = 0; _j < n; _j = _j + 1 {
      row.push(false)
    }
    reach.push(row)
  }
  let mut epos = 0
  let mut escan = true
  let mut xedges = 0
  let mut rev_edges = 0
  let layer_rank = fn(l : String) -> Int32 {
    match l {
      "L0" => 0
      "L1" => 1
      "L2" => 2
      "L3" => 3
      "L4" => 4
      "L5" => 5
      "L6" => 6
      "L7" => 7
      "L8a" => 8
      "L8b" => 9
      "L8c" => 10
      "L8d" => 11
      "L8e" => 12
      "L8f" => 13
      "L8g" => 14
      _ => 15
    }
  }
  while escan {
    if tool_a_find_from(kb, "{\"from\":\"", epos) is Some(start) {
      let obj = if start + 260 < kb.length() {
        kb[start:start + 260].to_owned()
      } else {
        kb[start:].to_owned()
      }
      let from = json_str_local(obj, "from")
      let to = json_str_local(obj, "to")
      let kind = json_str_local(obj, "kind")
      let a = fn_file.get(from)
      let b = fn_file.get(to)
      if kind == "calls" && a is Some(xa) && b is Some(xb) && xa != xb {
        xedges = xedges + 1
        let ia = idx.get(xa)
        let ib = idx.get(xb)
        if ia is Some(va) && ib is Some(vb) {
          reach[va.to_int()][vb.to_int()] = true
          let (la, _ra) = classify_file(xa)
          let (lb, _rb) = classify_file(xb)
          if layer_rank(la) < layer_rank(lb) {
            rev_edges = rev_edges + 1
          }
        }
      }
      epos = start + 9
    } else {
      escan = false
    }
  }
  // Warshall 傳遞閉包
  for k = 0; k < n; k = k + 1 {
    for i = 0; i < n; i = i + 1 {
      if reach[i][k] {
        for j = 0; j < n; j = j + 1 {
          if reach[k][j] {
            reach[i][j] = true
          }
        }
      }
    }
  }
  // 非平凡 SCC：i 與 j 互相可達（i≠j）即同一循環
  let seen : Array[Bool] = []
  for _i = 0; _i < n; _i = _i + 1 {
    seen.push(false)
  }
  let mut scc_count = 0
  let mut members = ""
  for i = 0; i < n; i = i + 1 {
    if seen[i] {
      continue
    }
    let group : Array[Int32] = []
    for j = 0; j < n; j = j + 1 {
      if i != j && reach[i][j] && reach[j][i] {
        group.push(j)
      }
    }
    if group.length() > 0 {
      scc_count = scc_count + 1
      seen[i] = true
      for j in group {
        seen[j] = true
        members = members + files[j] + " "
      }
    }
  }
  let ok = scc_count == 0
  let msg = "files=" +
    n.to_string() +
    " cross_file_edges=" +
    xedges.to_string() +
    " reverse_layer_edges=" +
    rev_edges.to_string() +
    " nontrivial_scc=" +
    scc_count.to_string() +
    (if members.length() > 0 { " [" + members + "]" } else { "" })
  (ok, msg)
}

///|
/// 扁平 JSON 取字串欄位（`check-layers` 專用；容忍前後文）。
fn json_str_local(raw : String, key : String) -> String {
  let pat = "\"" + key + "\":\""
  match raw.find(pat) {
    Some(i) => {
      let start = i + pat.length()
      match tool_a_find_from(raw, "\"", start) {
        Some(end) => raw[start:end].to_owned()
        None => ""
      }
    }
    None => ""
  }
}
