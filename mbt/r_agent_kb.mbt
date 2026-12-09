///|
/// **L7 知識圖載入器**（Phase 1→2 的接縫）。
///
/// `tools/gen_agent.mbt` 產生 `agent/kb.json` 與 `agent/weights_snapshot.json`；
/// 本模組把它們載入成執行期可查詢的結構（路由、RAG、Phase 3 動作空間共用）。
///
/// JSON 掃描策略：`.json` 由本專案工具生成，欄位順序穩定、無巢狀物件，
/// 因此以「定位鍵 → 取到對應分隔符」的字串掃描解析；遇格式異常即回空集合，
/// **不猜測**（由 `agent-kb --check` 在 CI 端把關）。

///|
/// 知識圖中的一個函式節點（含權重快照欄位）。
pub(all) struct FnRecord {
  id : String
  file : String
  layer : String
  tier : String
  w_struct : Double
  w_evid : Double
  w_concept : Double
  w_margin : Double
  w_rel : Double
  w_learn : Double
  score : Double
  indeg : Int32
  xmod_indeg : Int32
  rt_calls : Int32
}

///|
/// 名詞記錄（kb.json 的 concepts 段）
pub(all) struct ConceptRecord {
  id : String
  term : String
  layer : String
  kind : String
  impl_file : String
  default_tier : String
}

///|
/// 從 `from` 起零配置搜尋子字串 `pat`，回傳絕對 UTF-16 索引；找不到回 `None`。
/// 避免在掃描迴圈中呼叫 `raw[pos:].to_owned()` 造成 O(N²) 後綴複製。
fn str_find_from(s : String, pat : String, from : Int32) -> Int32? {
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
/// 從扁平 JSON 物件取字串欄位 `"key":"value"`。
pub fn json_field_str(raw : String, key : String) -> String {
  let pat = "\"" + key + "\":\""
  match raw.find(pat) {
    Some(i) => {
      let start = i + pat.length()
      match str_find_from(raw, "\"", start) {
        Some(end) => raw[start:end].to_owned()
        None => ""
      }
    }
    None => ""
  }
}

///|
/// 從扁平 JSON 物件取整數欄位 `"key": <n>`。
fn json_field_int(raw : String, key : String) -> Int32 {
  let pat = "\"" + key + "\":"
  match raw.find(pat) {
    Some(i) => {
      let mut j = i + pat.length()
      while j < raw.length() && (raw[j] == ' ' || raw[j] == '\t') {
        j = j + 1
      }
      let mut num = 0
      let mut any = false
      let mut neg = false
      if j < raw.length() && raw[j] == '-' && !any {
        neg = true
        j = j + 1
      }
      while j < raw.length() && raw[j] >= '0' && raw[j] <= '9' {
        num = num * 10 + (raw[j].to_int() - 48)
        j = j + 1
        any = true
      }
      if !any {
        return 0
      }
      if neg {
        -num
      } else {
        num
      }
    }
    None => 0
  }
}

///|
/// 從扁平 JSON 取浮點欄位（允許小數）。
fn json_field_double(raw : String, key : String) -> Double {
  let pat = "\"" + key + "\":"
  match raw.find(pat) {
    Some(i) => {
      let mut j = i + pat.length()
      while j < raw.length() && (raw[j] == ' ' || raw[j] == '\t') {
        j = j + 1
      }
      let sb = StringBuilder()
      let mut any = false
      while j < raw.length() {
        let c = raw[j]
        if c == 45 ||
          c == 43 ||
          c == 46 ||
          (c >= 48 && c <= 57) ||
          c == 101 ||
          c == 69 {
          sb.write_char(c.unsafe_to_char())
          j = j + 1
          any = true
        } else {
          break
        }
      }
      if !any {
        0.0
      } else {
        @toml.parse_simple_double(sb.to_string())
      }
    }
    None => 0.0
  }
}

///|
/// 載入 `agent/weights_snapshot.json` 為 `FnRecord` 清單。
pub fn load_weights_snapshot(raw : String) -> Array[FnRecord] {
  let out : Array[FnRecord] = []
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(raw, "{\"id\":\"mbt/", pos) {
      Some(obj_start) => {
        let obj_end = match str_find_from(raw, "}", obj_start) {
          Some(oe) => oe + 1
          None => raw.length()
        }
        let obj = raw[obj_start:obj_end].to_owned()
        let id = json_field_str(obj, "id")
        let file_raw = json_field_str(obj, "file")
        out.push({
          id,
          file: if file_raw.length() > 0 {
            file_raw
          } else {
            "mbt/" + file_of_id(id)
          },
          layer: json_field_str(obj, "layer"),
          tier: json_field_str(obj, "tier"),
          w_struct: json_field_double(obj, "w_struct"),
          w_evid: json_field_double(obj, "w_evid"),
          w_concept: json_field_double(obj, "w_concept"),
          w_margin: json_field_double(obj, "w_margin"),
          w_rel: json_field_double(obj, "w_rel"),
          w_learn: json_field_double(obj, "w_learn"),
          score: json_field_double(obj, "score"),
          indeg: json_field_int(obj, "indeg"),
          xmod_indeg: json_field_int(obj, "xmod_indeg"),
          rt_calls: json_field_int(obj, "rt_calls"),
        })
        pos = obj_end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// `mbt/xxx.mbt::Name` → `mbt/xxx.mbt`
fn file_of_id(id : String) -> String {
  match id.find("::") {
    Some(i) => id[0:i].to_owned()
    None => id
  }
}

///|
/// 載入 `agent/kb.json` 的概念段。
pub fn load_concepts(raw : String) -> Array[ConceptRecord] {
  let out : Array[ConceptRecord] = []
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(raw, "{\"id\":\"", pos) {
      Some(obj_start) => {
        let obj_end = match str_find_from(raw, "}", obj_start) {
          Some(oe) => oe + 1
          None => raw.length()
        }
        let obj = raw[obj_start:obj_end].to_owned()
        let term = json_field_str(obj, "term")
        if term.length() > 0 {
          out.push({
            id: json_field_str(obj, "id"),
            term,
            layer: json_field_str(obj, "layer"),
            kind: json_field_str(obj, "kind"),
            impl_file: json_field_str(obj, "impl"),
            default_tier: json_field_str(obj, "default_tier"),
          })
        }
        pos = obj_end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// 由 `FnRecord` 轉成路由候選。
pub fn FnRecord::to_candidate(self : FnRecord) -> ActionCandidate {
  {
    id: self.id,
    tier: evidence_tier_of_rank(
      if self.tier == "E4" {
        4
      } else if self.tier == "E3" {
        3
      } else if self.tier == "E2" {
        2
      } else if self.tier == "E1" {
        1
      } else {
        0
      },
    ),
    w_margin: self.w_margin,
    w_rel: self.w_rel,
    w_struct: self.w_struct,
    w_concept: self.w_concept,
    w_learn: self.w_learn,
    cost_ms: 0,
    pinned: self.file == "mbt/r_core.mbt" ||
    self.file == "mbt/r_rat12.mbt" ||
    self.file == "mbt/r_iv12.mbt" ||
    self.file == "mbt/r_proof13.mbt" ||
    self.file == "mbt/r_linalg_core.mbt",
  }
}
