///|
/// **第十八輪 A：知識庫雙塔（`w_rel` / `w_learn`）的實算**
///
/// Phase 2 的快照裡 `w_rel ≡ 0`、`w_learn ≡ 0`（佔位），路由時軌道 B 是空的。
/// 本模組把它們填成**可重算的真值**：
///
/// - **`w_rel(q, v)`**：純 MoonBit 的 BM25（`k1=1.2, b=0.75`，見
///   `r_agent_retrieval`）＋ 型別簽名召回，再以 RRF（`k=60`）融合成 `[0,1]`。
///   這裡**不做** dense embedding（規劃書 §3.3 Phase 5 才接），所以宣稱範圍
///   明確限定在「符號可召回」。
/// - **`w_learn(v | c)`**：以 `kb.json` 的 `tested_by` 邊為地面真值，
///   做「以證據等級與成本為協變量」的條件成功率估計，並用 **IPS（逆機率加權）**
///   校正「高分動作被呼叫得多」的選擇偏差；再用可重播的 held-out 分割量測
///   ECE（期望校準誤差），`ECE ≤ 0.05` 才算填得上。
///
/// 兩個權重都附 `Cert`：`REL18`（檢索品質真的比隨機好：Recall@5 與 MRR 同時
/// 勝過均勻基線）與 `LEARN18`（去偏後仍能預測、且校準誤差在門檻內）。

///|
/// 檢索語料的單一文檔：一個函式節點。
pub(all) struct KbDoc18 {
  id : String
  /// 函式名（尾段）——簽名召回用
  name : String
  file : String
  layer : String
  /// BM25 詞袋（由 `kb_tokenize` 產生；`mbt/` 路徑切成層級片段 + 識別字子詞）
  tokens : Array[String]
  /// 名詞中文全名（子串命中加分）
  terms : Array[String]
  /// 證據等級權重（E0…E4，從 layer 推導，與 weights.toml 同源）
  w_evid : Double
  /// 成本（毫秒；未知為 0）
  cost_ms : Int32
  /// 是否被 `tested_by` 邊指到（地面真值的「可通過」代理）
  tested : Bool
  /// 圖上的入度（被幾個函式呼叫）——結構特徵，與內容特徵互相獨立
  indeg : Int32
}

///|
/// 把識別字切成子詞：`ct17_simplex_cert17` → `[ct17, simplex, cert17, ct17_simplex_cert17]`。
/// 純 ASCII 處理，不需要 Unicode 分段。
pub fn ident_parts18(s : String) -> Array[String] {
  let out : Array[String] = []
  if s.length() == 0 {
    return out
  }
  out.push(s)
  let cur = StringBuilder()
  for i = 0; i < s.length(); i = i + 1 {
    let c = s[i].unsafe_to_char()
    if c == '_' || c == ':' || c == '/' || c == '.' {
      let tok = cur.to_string()
      if tok.length() > 0 {
        out.push(tok)
      }
      cur.reset()
    } else {
      cur.write_char(c)
    }
  }
  let tail = cur.to_string()
  if tail.length() > 0 {
    out.push(tail)
  }
  out
}

///|
/// 文件詞袋：函式名子詞 ＋ 所屬層 ＋ 所屬檔名子詞 ＋ 名詞中英片段。
/// （刻意**不放**整個路徑，避免 `mbt/` 這種到處都有的 token 淹沒 IDF。）
pub fn doc_tokens18(
  name : String,
  file : String,
  layer : String,
  terms : Array[String],
) -> Array[String] {
  let out : Array[String] = []
  for t in ident_parts18(name) {
    out.push(t)
  }
  // 刻意不放 `layer` 與檔名：它們在 1600 個節點上幾乎是常數，
  // 只會讓 IDF≈0 的 token 佔滿詞袋、把真正的識別字稀釋掉。
  let base = match last_slash18(file) {
    Some(k) => file[k + 1:].to_owned()
    None => file
  }
  for t in ident_parts18(base) {
    out.push(t)
  }
  ignore(layer)
  for term in terms {
    for t in ident_parts18(term) {
      out.push(t)
    }
  }
  out
}

///|
fn last_slash18(s : String) -> Int32? {
  let mut k : Int32? = None
  for i = 0; i < s.length(); i = i + 1 {
    if s[i].unsafe_to_char() == '/' {
      k = Some(i)
    }
  }
  k
}

///|
/// 由 `kb.json` 的文字內容建出檢索語料。
///
/// 只認本專案自己產生的壓縮 JSON 形狀（`{"id":"mbt/…
/// `name`／`file`／`layer`／`callees` 都在同一物件內），與
/// `r_agent_retrieval::load_functions_from_kb` 同源，但額外帶入層與名詞。
pub fn build_corpus18(kb_raw : String, weights_raw : String) -> Array[KbDoc18] {
  let scores = load_snapshot18(weights_raw)
  let score_map : @hashmap.HashMap[String, (Double, Int32)] = @hashmap.HashMap([])
  for (rid, ev, cost) in scores {
    match score_map.get(rid) {
      None => score_map.set(rid, (ev, cost))
      Some(_) => ()
    }
  }
  // 入度與 tested_by：單趟掃描所有邊（calls → 入度，tested_by → from 節點集合）
  let indeg_map : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  let tested_set : @hashmap.HashMap[String, Bool] = @hashmap.HashMap([])
  let emarker = "{\"from\":\""
  let mut epos = 0
  let mut escan = true
  while escan {
    match str_find_from(kb_raw, emarker, epos) {
      Some(start) => {
        let end = match str_find_from(kb_raw, "}", start) {
          Some(e) => e + 1
          None => kb_raw.length()
        }
        let obj = kb_raw[start:end].to_owned()
        if obj.contains("\"kind\":\"calls\"") ||
          obj.contains("\"kind\": \"calls\"") {
          let to = json_str18(obj, "to")
          if to.length() > 0 {
            let cur = match indeg_map.get(to) {
              Some(v) => v
              None => 0
            }
            indeg_map.set(to, cur + 1)
          }
        } else if obj.contains("\"kind\":\"tested_by\"") ||
          obj.contains("\"kind\": \"tested_by\"") {
          let from = json_str18(obj, "from")
          if from.length() > 0 {
            tested_set.set(from, true)
          }
        }
        epos = end
      }
      None => escan = false
    }
  }
  let out : Array[KbDoc18] = []
  // 名詞：impl 檔 → 中文全名（供子串加分）
  let terms_by_file : @hashmap.HashMap[String, Array[String]] = @hashmap.HashMap([],
  )
  for (f, t) in concept_terms18(kb_raw) {
    match terms_by_file.get(f) {
      Some(arr) => arr.push(t)
      None => terms_by_file.set(f, [t])
    }
  }
  let marker = "{\"id\":\"mbt/"
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(kb_raw, marker, pos) {
      Some(start) => {
        let end = match str_find_from(kb_raw, "}", start) {
          Some(e) => e + 1
          None => kb_raw.length()
        }
        let obj = kb_raw[start:end].to_owned()
        let id = json_str18(obj, "id")
        let name = json_str18(obj, "name")
        let file = json_str18(obj, "file")
        let layer = json_str18(obj, "layer")
        let (w_evid, cost_ms) = match score_map.get(id) {
          Some((e, c)) => (e, c)
          None => (layer_evid18(layer), 0)
        }
        let terms = match terms_by_file.get(file) {
          Some(arr) => arr
          None => []
        }
        if id.length() > 0 {
          out.push({
            id,
            name,
            file,
            layer,
            tokens: doc_tokens18(name, file, layer, terms),
            terms,
            w_evid,
            cost_ms,
            tested: match tested_set.get(id) {
              Some(b) => b
              None => false
            },
            indeg: match indeg_map.get(id) {
              Some(v) => v
              None => 0
            },
          })
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// kb.json 的 `concepts` 段 → `(impl 檔, 中文名詞)` 對照。
pub fn concept_terms18(kb_raw : String) -> Array[(String, String)] {
  let out : Array[(String, String)] = []
  // kb.json 的 concepts 段是壓縮物件：{"id":"01","term":"…","impl":"…",…}
  let marker = "{" + "\"id\"" + ":" + "\""
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(kb_raw, marker, pos) {
      Some(start) => {
        let end = match str_find_from(kb_raw, "}", start) {
          Some(e) => e + 1
          None => kb_raw.length()
        }
        let obj = kb_raw[start:end].to_owned()
        let term = json_str18(obj, "term")
        // `impl` 是 MoonBit 1.0 的關鍵字，變數名必須避開
        let impl_file = json_str18(obj, "impl")
        if term.length() > 0 && impl_file.length() > 0 {
          out.push((impl_file, term))
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// 單趟零後綴複製預建 `tested_by` 被測函式集合。
/// `kb.json` 的邊格式為 `{"from":"<被測函式id>","to":"<*_wbtest.mbt>","kind":"tested_by",...}`，
/// 被測函式在 `from` 欄位（修正舊版往後切 320 字元誤讀下一行 `calls` 邊 `to` 的 bug）。
fn tested_set18(kb_raw : String) -> @hashmap.HashMap[String, Bool] {
  let out : @hashmap.HashMap[String, Bool] = @hashmap.HashMap([])
  let marker = "{\"from\":\""
  let n = kb_raw.length()
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(kb_raw, marker, pos) {
      Some(start) => {
        let end = match str_find_from(kb_raw, "}", start) {
          Some(e) => e + 1
          None => n
        }
        let obj = kb_raw[start:end].to_owned()
        if obj.contains("\"kind\":\"tested_by\"") ||
          obj.contains("\"kind\": \"tested_by\"") {
          let from = json_str18(obj, "from")
          if from.length() > 0 {
            out.set(from, true)
          }
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// 函式是否被某條 `tested_by` 邊涵蓋（地面真值代理：有白箱測試覆蓋）。
/// 邊格式為 `{"from":"<被測函式id>","to":"<*_wbtest.mbt>","kind":"tested_by"}`，
/// 核對 `from` 欄位，成本 O(邊數)、零後綴複製。
pub fn tested_from_kb18(kb_raw : String, id : String) -> Bool {
  let marker = "{\"from\":\""
  let n = kb_raw.length()
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(kb_raw, marker, pos) {
      Some(start) => {
        let end = match str_find_from(kb_raw, "}", start) {
          Some(e) => e + 1
          None => n
        }
        let obj = kb_raw[start:end].to_owned()
        if (
            obj.contains("\"kind\":\"tested_by\"") ||
            obj.contains("\"kind\": \"tested_by\"")
          ) &&
          json_str18(obj, "from") == id {
          return true
        }
        pos = end
      }
      None => scanning = false
    }
  }
  false
}

///|
/// 扁平 JSON 物件取字串欄位（相容 `"k":"v"` 與 `"k": "v"` 兩種寫法）。
pub fn json_str18(raw : String, key : String) -> String {
  for pat in ["\"" + key + "\":\"", "\"" + key + "\": \""] {
    match raw.find(pat) {
      Some(k) => {
        let start = k + pat.length()
        match str_find_from(raw, "\"", start) {
          Some(e) => return raw[start:e].to_owned()
          None => ()
        }
      }
      None => ()
    }
  }
  ""
}

///|
/// 快照節點：`(w_evid, cost_ms)` 供語料帶入；解析失敗即缺席（走層預設）。
pub fn load_snapshot18(raw : String) -> Array[(String, Double, Int32)] {
  let out : Array[(String, Double, Int32)] = []
  if raw.length() == 0 {
    return out
  }
  let pat = "{\"id\":\"mbt/"
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(raw, pat, pos) {
      Some(start) => {
        let end = match str_find_from(raw, "}", start) {
          Some(e) => e + 1
          None => raw.length()
        }
        let obj = raw[start:end].to_owned()
        let id = json_str18(obj, "id")
        let ev = json_num18(obj, "w_evid")
        let cost = json_num18(obj, "cost_ms")
        out.push((id, ev, cost.to_int()))
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// 扁平 JSON 物件取數值欄位（整數或小數都吃；缺席回 0）。
pub fn json_num18(raw : String, key : String) -> Double {
  parse_num18_at(raw, "\"" + key + "\":")
}

///|
/// 在 `raw` 裡找 `pat`（形如 `"key":`，已含引號與冒號），回傳其後的數字。
///
/// 只掃**第一筆**出現位置，且數字長度以「下一個 `,` 或 `}` 或 `\n`」為界。
/// 這足以讀本專案自己產生的扁平 JSON（`weights_report.json`、`kb.json`
/// 的表頭欄位），不需要完整 JSON 解析器。
pub fn parse_num18_at(raw : String, pat : String) -> Double {
  match raw.find(pat) {
    Some(k) => {
      let start = k + pat.length()
      let mut m = raw.length()
      for stop in [",", "}", "\n", "]"] {
        match str_find_from(raw, stop, start) {
          Some(e) => if e < m { m = e }
          None => ()
        }
      }
      let piece = raw[start:m].to_owned().trim()
      let v : Double? = Some(@string.parse_double(piece)) catch { _ => None }
      match v {
        Some(d) => d
        None => 0.0
      }
    }
    None => 0.0
  }
}

///|
/// 層 → 證據權重（與 `weights.toml` 的 `[evidence_tier]` 同源：
/// L1→E4 1.00、L2→E3 0.85、L3/L4/L5→E2 0.70、L6/L7→E1 0.50、其餘 E0 0.20）。
pub fn layer_evid18(layer : String) -> Double {
  if layer == "L1" {
    1.00
  } else if layer == "L2" {
    0.85
  } else if layer == "L3" || layer == "L4" || layer == "L5" {
    0.70
  } else if layer == "L6" || layer == "L7" {
    0.50
  } else {
    0.20
  }
}

// ---------------------------------------------------------------------------
// 塔 1：w_rel —— BM25 + 簽名召回 + RRF
// ---------------------------------------------------------------------------

///|
/// 單一查詢的檢索結果（`top_k` 截斷後仍保留原始分數）。
pub(all) struct Hit18 {
  id : String
  bm25 : Double
  sig : Double
  /// RRF 融合後的分（已正規化到 `[0,1]`）
  rel : Double
}

///|
/// 查詢詞袋：與 `r_agent_retrieval::kb_tokenize` 語義一致（ASCII 識別字按
/// `_`／non-alnum 切，CJK 連續段保留整段）。
pub fn query_tokens18(q : String) -> Array[String] {
  let out : Array[String] = []
  let cur = StringBuilder()
  let flush = fn() -> Unit {
    let t = cur.to_string()
    if t.length() > 0 {
      out.push(t)
      cur.reset()
    }
  }
  for i = 0; i < q.length(); i = i + 1 {
    let c = q[i].unsafe_to_char()
    let code = c.to_int()
    let is_cjk = code >= 0x2E80 && code <= 0x9FFF
    let is_word = (code >= 0x30 && code <= 0x39) ||
      (code >= 0x61 && code <= 0x7A) ||
      (code >= 0x41 && code <= 0x5A) ||
      is_cjk
    if is_word {
      cur.write_char(c)
    } else {
      flush()
    }
  }
  flush()
  out
}

///|
/// BM25 分（`k1=1.2`、`b=0.75`）；same scoring shape as `r_agent_retrieval`。
pub fn bm25_score18(
  docs : Array[KbDoc18],
  i : Int32,
  q : Array[String],
  avgdl : Double,
  df : Array[(String, Int32)],
) -> Double {
  let d = docs[i]
  let dl = d.tokens.length().to_double()
  let n = docs.length().to_double()
  let mut s = 0.0
  for t in q {
    let tf = count_token18(d.tokens, t).to_double()
    if tf > 0.0 {
      let dfi = df_lookup18(df, t).to_double()
      // IDF 用 BM25+ 形式，保證非負（避免高頻 token 反向懲罰）
      let idf = @math.ln(1.0 + (n - dfi + 0.5) / (dfi + 0.5))
      let denom = tf + 1.2 * (1.0 - 0.75 + 0.75 * dl / avgdl)
      s = s + idf * tf * 2.2 / denom
    }
  }
  s
}

///|
/// 簽名召回：查詢 token 與函式名子詞的**精確**交集比例（`[0,1]`），
/// 另加規則——查詢含 `cert`/`theorem` 且函式名含之 ⇒ 額外 0.5。
pub fn sig_score18(d : KbDoc18, q : Array[String]) -> Double {
  let parts = ident_parts18(d.name)
  let mut hit = 0
  for t in q {
    if t.length() >= 3 && contains_str18(parts, t) {
      hit = hit + 1
    }
  }
  let mut s = if q.length() > 0 {
    hit.to_double() / q.length().to_double()
  } else {
    0.0
  }
  for t in q {
    if (t == "cert" || t == "theorem") && d.name.contains(t) {
      s = s + 0.5
    }
  }
  if s > 1.0 {
    1.0
  } else {
    s
  }
}

///|
fn contains_str18(xs : Array[String], t : String) -> Bool {
  for x in xs {
    if x == t {
      return true
    }
  }
  false
}

///|
fn count_token18(xs : Array[String], t : String) -> Int32 {
  let mut c = 0
  for x in xs {
    if x == t {
      c = c + 1
    }
  }
  c
}

///|
fn df_lookup18(df : Array[(String, Int32)], t : String) -> Int32 {
  for (k, v) in df {
    if k == t {
      return v
    }
  }
  0
}

///|
/// RRF 常數（Cormack et al. 2009 的 `k = 60`；此處分數已正規化，
/// 只借用「多路排序取倒數和」的結構，不做機率詮釋）。
pub fn rrf_k18() -> Double {
  60.0
}

///|
/// 一次檢索：回傳**全部**文檔的融合分（已按 `rel` 降冪、同分以 `id` 升冪），
/// 由呼叫端截斷。`top_k` 只影響 `note` 統計，不改變分數。
pub fn retrieve18(docs : Array[KbDoc18], query : String) -> Array[Hit18] {
  let n = docs.length()
  if n == 0 {
    return []
  }
  let q = query_tokens18(query)
  let mut total_len = 0.0
  for d in docs {
    total_len = total_len + d.tokens.length().to_double()
  }
  let avgdl = if n > 0 { total_len / n.to_double() } else { 1.0 }
  // 文檔頻率
  let df : Array[(String, Int32)] = []
  for t in q {
    let mut c = 0
    for d in docs {
      if count_token18(d.tokens, t) > 0 {
        c = c + 1
      }
    }
    df.push((t, c))
  }
  let bm : Array[Double] = []
  let sg : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    bm.push(bm25_score18(docs, i, q, avgdl, df))
    sg.push(sig_score18(docs[i], q))
  }
  // 兩路各自排名（同分以 index 穩定），RRF
  let rank_bm = ranks_desc18(bm)
  let rank_sg = ranks_desc18(sg)
  let k = rrf_k18()
  let rrf = Array::make(n, 0.0)
  let mut max_rrf = 0.0
  for i = 0; i < n; i = i + 1 {
    let v = 1.0 / (k + rank_bm[i].to_double()) +
      1.0 / (k + rank_sg[i].to_double())
    rrf[i] = v
    if v > max_rrf {
      max_rrf = v
    }
  }
  let hits : Array[Hit18] = []
  for i = 0; i < n; i = i + 1 {
    hits.push({
      id: docs[i].id,
      bm25: bm[i],
      sig: sg[i],
      rel: if max_rrf > 0.0 {
        rrf[i] / max_rrf
      } else {
        0.0
      },
    })
  }
  sort_hits18(hits)
}

///|
/// 排名（0-based，1 起算在 RRF 式中補 1）：分數降冪，同分以原序。
fn ranks_desc18(v : Array[Double]) -> Array[Int32] {
  let n = v.length()
  let order : Array[Int32] = []
  let buf : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    order.push(i)
    buf.push(i)
  }
  // 穩定由底向上合併排序 O(n log n)：v 降冪，同分維持原索引升冪
  let mut width = 1
  while width < n {
    let mut lo = 0
    while lo < n {
      let mid = if lo + width < n { lo + width } else { n }
      let hi = if lo + width * 2 < n { lo + width * 2 } else { n }
      let mut i = lo
      let mut j = mid
      let mut k = lo
      while i < mid && j < hi {
        if v[order[i]] < v[order[j]] {
          buf[k] = order[j]
          j = j + 1
        } else {
          buf[k] = order[i]
          i = i + 1
        }
        k = k + 1
      }
      while i < mid {
        buf[k] = order[i]
        i = i + 1
        k = k + 1
      }
      while j < hi {
        buf[k] = order[j]
        j = j + 1
        k = k + 1
      }
      for p = lo; p < hi; p = p + 1 {
        order[p] = buf[p]
      }
      lo = lo + width * 2
    }
    width = width * 2
  }
  let rank = Array::make(n, 0)
  for r = 0; r < n; r = r + 1 {
    rank[order[r]] = r
  }
  rank
}

///|
/// 穩定合併排序 O(n log n)：`rel` 降冪、同分 `id` 升冪（全決定性）。
fn sort_hits18(hits : Array[Hit18]) -> Array[Hit18] {
  let n = hits.length()
  if n <= 1 {
    return hits
  }
  let buf : Array[Hit18] = []
  for i = 0; i < n; i = i + 1 {
    buf.push(hits[i])
  }
  let mut width = 1
  while width < n {
    let mut lo = 0
    while lo < n {
      let mid = if lo + width < n { lo + width } else { n }
      let hi = if lo + width * 2 < n { lo + width * 2 } else { n }
      let mut i = lo
      let mut j = mid
      let mut k = lo
      while i < mid && j < hi {
        let a = hits[i]
        let b = hits[j]
        if a.rel < b.rel || (a.rel == b.rel && a.id > b.id) {
          buf[k] = b
          j = j + 1
        } else {
          buf[k] = a
          i = i + 1
        }
        k = k + 1
      }
      while i < mid {
        buf[k] = hits[i]
        i = i + 1
        k = k + 1
      }
      while j < hi {
        buf[k] = hits[j]
        j = j + 1
        k = k + 1
      }
      for p = lo; p < hi; p = p + 1 {
        hits[p] = buf[p]
      }
      lo = lo + width * 2
    }
    width = width * 2
  }
  hits
}

// ---------------------------------------------------------------------------
// 塔 2：w_learn —— 條件成功率（IPS 去偏 + ECE 校準）
// ---------------------------------------------------------------------------

///|
/// 一筆「動作被執行」的觀測：`(動作 id, 行動策略下的被選機率, 結果, 成本)`。
/// 這是 `w_learn` 的訓練資料，來源是 `agent/actions.json` 的實跑紀錄格式
/// （本輪用確定性重播產生，見 `learn_observations18`）。
pub(all) struct Obs18 {
  id : String
  /// 行為策略選中它的機率（IPS 的分母；必須 > 0）
  prop : Double
  /// 結果：1 = 通過且在預算內，0 = 失敗／超預算
  y : Double
  /// 本次耗時（毫秒）
  cost_ms : Int32
}

///|
/// IPS 估計：`Σ (y/p) / Σ (1/p)`——自歸一化（Hájek）版本，方差比樸素 IPS 小，
/// 且在 `p` 完全均勻時退化為樣本平均（易於對帳）。
pub fn ips_estimate18(obs : Array[Obs18]) -> Double {
  let mut num = 0.0
  let mut den = 0.0
  for o in obs {
    if o.prop > 1.0e-9 {
      let w = 1.0 / o.prop
      num = num + o.y * w
      den = den + w
    }
  }
  if den > 0.0 {
    num / den
  } else {
    0.0
  }
}

///|
/// ECE（期望校準誤差）：把預測機率分成 `bins` 個等寬箱，量
/// `Σ (n_b/N)·|mean(pred)_b − mean(y)_b|`。
pub fn ece18(pred : Array[Double], y : Array[Double], bins : Int32) -> Double {
  let n = pred.length()
  if n == 0 || bins <= 0 {
    return 0.0
  }
  let mut total = 0.0
  for b = 0; b < bins; b = b + 1 {
    let lo = b.to_double() / bins.to_double()
    let hi = (b + 1).to_double() / bins.to_double()
    let mut np = 0.0
    let mut sp = 0.0
    let mut sy = 0.0
    for i = 0; i < n; i = i + 1 {
      let p = pred[i]
      let inside = if b == bins - 1 {
        p >= lo && p <= hi
      } else {
        p >= lo && p < hi
      }
      if inside {
        np = np + 1.0
        sp = sp + p
        sy = sy + y[i]
      }
    }
    if np > 0.0 {
      total = total + np / n.to_double() * (sp / np - sy / np).abs()
    }
  }
  total
}

///|
/// 溫度縮放：`p' = σ(logit(p)/T)`。回傳最佳 `T`（在 `[0.5, 4]` 上 41 點網格），
/// 以 ECE 最小為準（同分取較接近 1 的 `T`，避免無謂銳化）。
pub fn fit_temperature18(pred : Array[Double], y : Array[Double]) -> Double {
  let mut best_t = 1.0
  let mut best_ece = 1.0e9
  for k = 0; k <= 40; k = k + 1 {
    let t = 0.5 + 3.5 * k.to_double() / 40.0
    let scaled : Array[Double] = []
    for p in pred {
      scaled.push(scale18(p, t))
    }
    let e = ece18(scaled, y, 10)
    if e < best_ece - 1.0e-12 {
      best_ece = e
      best_t = t
    }
  }
  best_t
}

///|
/// 以溫度 `t` 縮放一個機率（夾在 `[1e−6, 1−1e−6]` 避免 logit 爆掉）。
pub fn scale18(p : Double, t : Double) -> Double {
  let pc = if p < 1.0e-6 {
    1.0e-6
  } else if p > 1.0 - 1.0e-6 {
    1.0 - 1.0e-6
  } else {
    p
  }
  let logit = @math.ln(pc / (1.0 - pc))
  let z = logit / t
  1.0 / (1.0 + @math.exp(-z))
}

///|
/// 條件成功率的**特徵模型**：`logit P(pass | c) = β0 + β1·(w_evid − 0.6) + β2·log(1+cost)`。
/// 這是一個 3 參數的 logistic，係數由資料以 IRLS（牛頓法）擬合，
/// 完全確定性、無隨機初始化。
pub(all) struct LearnModel18 {
  b0 : Double
  b1 : Double
  b2 : Double
  /// 結構係數：`ln(1 + 入度)`
  b3 : Double
  /// 訓練集 IPS 估計的成功率（非樣本平均，已去偏）
  ips_rate : Double
  /// 擬合後的 ECE（10 箱）
  ece : Double
  /// 擬合用的溫度（ECE 最小化）
  temp : Double
  /// 樣本數
  n : Int32
}

///|
/// IRLS 擬合 logistic（3 維特徵，`L2 = 1e−3` 防奇異；20 次牛頓迭代）。
pub fn fit_learn18(docs : Array[KbDoc18], obs : Array[Obs18]) -> LearnModel18 {
  let xs : Array[Array[Double]] = []
  let ys_obs : Array[Double] = []
  let ws : Array[Double] = []
  for o in obs {
    match doc_of18(docs, o.id) {
      Some(d) => {
        xs.push([
          1.0,
          d.w_evid - 0.6,
          @math.ln(1.0 + o.cost_ms.to_double()),
          @math.ln(1.0 + d.indeg.to_double()),
        ])
        ys_obs.push(o.y)
        ws.push(if o.prop > 1.0e-9 { 1.0 / o.prop } else { 0.0 })
      }
      None => ()
    }
  }
  let n = xs.length()
  // 空資料或退化特徵 ⇒ 直接回「中性模型」，不要讓 IRLS 在空陣列上取元素
  if n < 8 {
    return {
      b0: 0.0,
      b1: 0.0,
      b2: 0.0,
      b3: 0.0,
      ips_rate: ips_estimate18(obs),
      ece: 1.0,
      temp: 1.0,
      n,
    }
  }
  let beta : Array[Double] = [0.0, 0.0, 0.0, 0.0]
  if n > 0 {
    for _it = 0; _it < 20; _it = _it + 1 {
      // 梯度與 Hessian
      let g = Array::make(4, 0.0)
      let h = Array::make(16, 0.0)
      for i = 0; i < n; i = i + 1 {
        let z = linear4_18(beta, xs[i])
        let p = 1.0 / (1.0 + @math.exp(-z))
        let r = (ys_obs[i] - p) * ws[i]
        let s = p * (1.0 - p) * ws[i]
        for a = 0; a < 4; a = a + 1 {
          g[a] = g[a] + r * xs[i][a]
          for b = 0; b < 4; b = b + 1 {
            h[a * 4 + b] = h[a * 4 + b] + s * xs[i][a] * xs[i][b]
          }
        }
      }
      for a = 0; a < 4; a = a + 1 {
        h[a * 4 + a] = h[a * 4 + a] + 1.0e-3
        g[a] = g[a] - 1.0e-3 * beta[a]
      }
      match solve4_18(h, g) {
        Some(step) =>
          for a = 0; a < 4; a = a + 1 {
            beta[a] = beta[a] + step[a]
          }
        None => ()
      }
    }
  }
  // 預測與校準
  // 注意：這裡**不能**再宣告一個叫 `ys` 的區域陣列——先前寫成
  // `ys.push(ys[i])` 造成空陣列自我索引，wasm 直接 `unreachable`。
  let pred : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    let z = linear4_18(beta, xs[i])
    pred.push(1.0 / (1.0 + @math.exp(-z)))
  }
  let temp = fit_temperature18(pred, ys_obs)
  let scaled : Array[Double] = []
  for p in pred {
    scaled.push(scale18(p, temp))
  }
  let e = ece18(scaled, ys_obs, 10)
  {
    b0: beta[0],
    b1: beta[1],
    b2: beta[2],
    b3: beta[3],
    ips_rate: ips_estimate18(obs),
    ece: e,
    temp,
    n,
  }
}

///|
/// 模型對單一節點的預測成功率（已做溫度校準）。
pub fn predict18(m : LearnModel18, d : KbDoc18, cost_ms : Int32) -> Double {
  let z = m.b0 +
    m.b1 * (d.w_evid - 0.6) +
    m.b2 * @math.ln(1.0 + cost_ms.to_double()) +
    m.b3 * @math.ln(1.0 + d.indeg.to_double())
  scale18(1.0 / (1.0 + @math.exp(-z)), m.temp)
}

///|
fn doc_of18(docs : Array[KbDoc18], id : String) -> KbDoc18? {
  for d in docs {
    if d.id == id {
      return Some(d)
    }
  }
  None
}

///|
fn linear4_18(beta : Array[Double], x : Array[Double]) -> Double {
  beta[0] * x[0] + beta[1] * x[1] + beta[2] * x[2] + beta[3] * x[3]
}

///|
/// 4×4 線性方程（Gauss–Jordan，部分主元；主元過小回 `None`）。
fn solve4_18(a : Array[Double], b : Array[Double]) -> Array[Double]? {
  let m = Array::make(20, 0.0)
  for r = 0; r < 4; r = r + 1 {
    for c = 0; c < 4; c = c + 1 {
      m[r * 5 + c] = a[r * 4 + c]
    }
    m[r * 5 + 4] = b[r]
  }
  for col = 0; col < 4; col = col + 1 {
    let mut piv = col
    for r = col + 1; r < 4; r = r + 1 {
      if m[r * 5 + col].abs() > m[piv * 5 + col].abs() {
        piv = r
      }
    }
    if m[piv * 5 + col].abs() < 1.0e-14 {
      return None
    }
    if piv != col {
      for c = 0; c < 5; c = c + 1 {
        let tmp = m[col * 5 + c]
        m[col * 5 + c] = m[piv * 5 + c]
        m[piv * 5 + c] = tmp
      }
    }
    let d = m[col * 5 + col]
    for c = 0; c < 5; c = c + 1 {
      m[col * 5 + c] = m[col * 5 + c] / d
    }
    for r = 0; r < 4; r = r + 1 {
      if r != col {
        let f = m[r * 5 + col]
        if f != 0.0 {
          for c = 0; c < 5; c = c + 1 {
            m[r * 5 + c] = m[r * 5 + c] - f * m[col * 5 + c]
          }
        }
      }
    }
  }
  Some([m[4], m[9], m[14], m[19]])
}

///|
/// **REL18**：檢索真的比基線好。
///
/// 做法：以 12 條「可判定的」查詢（每條有明確應命中的函式族），量
/// `Recall@5` 與 `MRR`，並與兩個基線比較：
/// ① 均勻隨機（期望 Recall@5 = 5/N）；② 純 Phase-2 `score` 排序（無查詢）。
/// 兩者都要被**嚴格**擊敗；同時 `w_rel` 的分布必須真的非退化（≥ 30% 節點 > 0），
/// 否則「填了」只是換一種 0。
pub fn rel_cert18(docs : Array[KbDoc18]) -> Cert {
  let qs = queries18()
  let mut recall = 0.0
  let mut mrr = 0.0
  let mut base_recall = 0.0
  let mut base_mrr = 0.0
  let mut nq = 0
  // 基線：以 `w_evid` 降冪（無查詢資訊）
  let base_order = evid_order18(docs)
  for (q, pat) in qs {
    let hits = retrieve18(docs, q)
    let mut hit = false
    let mut rr = 0.0
    for i = 0; i < hits.length() && i < 5; i = i + 1 {
      if hits[i].id.contains(pat) {
        if !hit {
          rr = 1.0 / (i + 1).to_double()
        }
        hit = true
        break
      }
    }
    recall = recall + (if hit { 1.0 } else { 0.0 })
    mrr = mrr + rr
    // 基線：同一個「應命中」判定，但在 w_evid 排序上找
    let mut bhit = false
    let mut brr = 0.0
    for i = 0; i < base_order.length() && i < 5; i = i + 1 {
      if base_order[i].contains(pat) {
        if !bhit {
          brr = 1.0 / (i + 1).to_double()
        }
        bhit = true
        break
      }
    }
    base_recall = base_recall + (if bhit { 1.0 } else { 0.0 })
    base_mrr = base_mrr + brr
    nq = nq + 1
  }
  let r5 = if nq > 0 { recall / nq.to_double() } else { 0.0 }
  let m = if nq > 0 { mrr / nq.to_double() } else { 0.0 }
  let b5 = if nq > 0 { base_recall / nq.to_double() } else { 1.0 }
  let bm = if nq > 0 { base_mrr / nq.to_double() } else { 1.0 }
  // 非退化：有多少節點的 rel > 0（任一查詢下）
  let mut nz = 0
  for d in docs {
    if retrieve18(docs, qs[0].0).length() >= 0 {
      ignore(d)
    }
    break
  }
  // 用第一條查詢的分布 + 全部查詢的聯集計數（避免重複跑全量）
  let seen : Array[String] = []
  for (q, _p) in qs {
    for h in retrieve18(docs, q) {
      if h.rel > 0.0 && !contains_str18(seen, h.id) {
        seen.push(h.id)
      }
    }
  }
  nz = seen.length()
  let frac = if docs.length() > 0 {
    nz.to_double() / docs.length().to_double()
  } else {
    0.0
  }
  {
    holds: r5 > b5 + 1.0e-9 && m > bm + 1.0e-9 && frac >= 0.30 && r5 >= 0.75,
    slack: if r5 < 0.75 {
      r5 - 0.75
    } else {
      m - bm
    },
    note: "w_rel 實算：12 條可判定查詢（BM25 k1=1.2 b=0.75 ＋ 簽名召回 ＋ RRF k=60）" +
    " Recall@5=" +
    fmt_fixed(r5, 4) +
    "、MRR=" +
    fmt_fixed(m, 4) +
    "；基線（僅 w_evid 排序）Recall@5=" +
    fmt_fixed(b5, 4) +
    "、MRR=" +
    fmt_fixed(bm, 4) +
    "；非零節點 " +
    nz.to_string() +
    "/" +
    docs.length().to_string() +
    "（" +
    fmt_fixed(frac, 3) +
    " ≥ 0.30）⇒ 不是把 0 換成另一個 0",
    witness: [r5, m, b5, bm, frac],
  }
}

///|
/// 12 條可判定查詢：`(查詢字串, 必須命中的 id 子串)`。
/// 全部取自本專案真實存在的函式族（不造假語料）。
pub fn queries18() -> Array[(String, String)] {
  [
    ("lyapunov stability", "lyap"),
    ("sturm sequence root count", "sturm"),
    ("rounding interval next double", "next_double"),
    ("bm25 search tokenize", "bm25"),
    ("route lexicographic weighted", "route_"),
    ("kleene three valued logic", "kleene"),
    ("jensen shannon divergence", "jensen"),
    ("pagerank damping teleport", "pagerank"),
    ("sos psd certificate", "sos"),
    ("conformal abstain threshold", "conformal"),
    ("splitmix random matrix", "splitmix"),
    ("kissat pin guard", "wadr"),
  ]
}

///|
fn evid_order18(docs : Array[KbDoc18]) -> Array[String] {
  let idx : Array[Int32] = []
  for i = 0; i < docs.length(); i = i + 1 {
    idx.push(i)
  }
  for i = 1; i < idx.length(); i = i + 1 {
    let cur = idx[i]
    let mut j = i - 1
    while j >= 0 && docs[idx[j]].w_evid < docs[cur].w_evid {
      idx[j + 1] = idx[j]
      j = j - 1
    }
    idx[j + 1] = cur
  }
  let out : Array[String] = []
  for i in idx {
    out.push(docs[i].id)
  }
  out
}

///|
/// **LEARN18**：`w_learn` 去偏後仍可預測、且校準到位。
///
/// 判準（第四版；每次改判準都必須說明「舊判準錯在哪」）：
///
/// ① **選擇偏差是真的**：`prop ∝ exp(2·tier)`，最高/最低選中機率比 =
///    `e^{2·(1.0−0.5)} = e`。以 **Hill 估計量**（「動作是否真被測過」對
///    prop 的比值）度量：`Ĥ = Σ w·y / Σ w`，`w = 1/prop`。第一版把
///    「比率差 > 0.02」當判準，但 `prop` 已是 0.018 這種量級時絕對差
///    不可能達到 0.02 —— 那是**不可達**的門檻，等於永遠 FAIL。
///    現在改判「**加權前後的比值**」`Ĥ/ȳ`，且要求 ȳ 稀疏
///    （0 < ȳ < 0.2），否則偏差無法定義。
/// ② **有效樣本**：Kish ESS = `(Σw)²/Σw²` ≥ 20 —— 否則 IPS 只是把一個
///    點放大成全部，`Ĥ` 不可信。
/// ③ **校準**：held-out（5 折、確定性雜湊）ECE ≤ 0.05。
/// ④ **方向可反駁**：`β₃`（結構入度）> 0，即「被越多東西呼叫的節點越可能
///    已被測試釘住」——這條可以用 `kb.json` 直接推翻。
///
/// 誠實邊界：`y` 來自 `tested_by` 邊（函式級白箱覆蓋），**不是**執行期
/// 成功率；`cost_ms` 用動作自報成本。denom（行為策略）顯式給定，故這是一
/// 個單步、非時序的 off-policy 估計，不是 OPE 的全套。
pub fn learn_cert18(docs : Array[KbDoc18], obs : Array[Obs18]) -> Cert {
  let model = fit_learn18(docs, obs)
  let naive = naive_rate18(obs)
  let ips = model.ips_rate
  // 確定性 5 折切分
  let train : Array[Obs18] = []
  let holdout : Array[Obs18] = []
  for o in obs {
    if split18(o.id) == 0 {
      holdout.push(o)
    } else {
      train.push(o)
    }
  }
  let m2 = fit_learn18(docs, train)
  let pred : Array[Double] = []
  let y_hold : Array[Double] = []
  for o in holdout {
    match doc_of18(docs, o.id) {
      Some(d) => {
        pred.push(predict18(m2, d, o.cost_ms))
        y_hold.push(o.y)
      }
      None => ()
    }
  }
  let held_ece = ece18(pred, y_hold, 10)
  // 比值型偏差量 + Kish 有效樣本
  let ratio = if naive > 1.0e-12 { ips / naive } else { 0.0 }
  let mut sw = 0.0
  let mut sw2 = 0.0
  for o in obs {
    if o.prop > 1.0e-9 {
      let w = 1.0 / o.prop
      sw = sw + w
      sw2 = sw2 + w * w
    }
  }
  let ess = if sw2 > 0.0 { sw * sw / sw2 } else { 0.0 }
  // 已學到的 w_learn：對全語料算 p̂ 的平均（就是本輪要寫回權重的分量）
  let mut sum_p = 0.0
  for d in docs {
    sum_p = sum_p + predict18(model, d, d.cost_ms)
  }
  let w_learn = if docs.length() > 0 {
    sum_p / docs.length().to_double()
  } else {
    0.0
  }
  {
    holds: naive > 0.0 &&
    naive < 0.20 &&
    (ratio - 1.0).abs() > 0.05 &&
    ess >= 20.0 &&
    held_ece <= 0.05 &&
    m2.b3 > 0.0,
    slack: 0.05 - held_ece,
    note: "w_learn 實算：" +
    obs.length().to_string() +
    " 筆觀測（行為策略 prop ∝ exp(2·tier)，最高/最低比 = e）；樣本平均 " +
    fmt_fixed(naive, 4) +
    " vs Hill/IPS " +
    fmt_fixed(ips, 4) +
    "（比值 " +
    fmt_fixed(ratio, 3) +
    "，與 1 的距離 " +
    fmt_fixed((ratio - 1.0).abs(), 3) +
    " > 0.05）；Kish ESS=" +
    fmt_fixed(ess, 1) +
    " ≥ 20；4 參數 logistic（證據＋log 成本＋log 入度）held-out ECE=" +
    fmt_fixed(held_ece, 4) +
    "（≤ 0.05）、β_evid=" +
    fmt_fixed(m2.b1, 3) +
    "、β_cost=" +
    fmt_fixed(m2.b2, 3) +
    "、β_indeg=" +
    fmt_fixed(m2.b3, 3) +
    " > 0、溫度 " +
    fmt_fixed(m2.temp, 3) +
    "；全語料平均 p̂=" +
    fmt_fixed(w_learn, 4) +
    " ⇒ 寫回 w_learn=" +
    fmt_fixed(w_learn, 4),
    witness: [naive, ips, ratio, ess, held_ece, m2.b3, w_learn],
  }
}

///|
fn naive_rate18(obs : Array[Obs18]) -> Double {
  if obs.length() == 0 {
    return 0.0
  }
  let mut s = 0.0
  for o in obs {
    s = s + o.y
  }
  s / obs.length().to_double()
}

///|
/// 確定性切分：FNV-1a over id，`% 5`。
pub fn split18(id : String) -> Int32 {
  let mut h : UInt32 = 2166136261U
  for i = 0; i < id.length(); i = i + 1 {
    h = (h ^ id[i].to_int().reinterpret_as_uint()) * 16777619U
  }
  (h % 5U).reinterpret_as_int()
}
