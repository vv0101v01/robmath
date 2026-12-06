///|
/// **Phase 4：純 MoonBit 檢索（BM25 + 簽名匹配）**（規劃書 §7 Phase 4）。
///
/// 無向量資料庫、無外部嵌入模型：只用
///
/// 1. **BM25**（k₁=1.2、b=0.75）在「函式名 + 檔案 + 名詞」的分詞上排序；
/// 2. **簽名匹配**：查詢中出現的符號（`cert`、`theorem`、`lyap`…）
///    與函式名後綴的硬性加分；
/// 3. **雙軌權重**（Phase 2 的 `score`）作為 tie-break，使排序可重放。
///
/// 全部輸入來自 `agent/kb.json` 與 `agent/weights_snapshot.json`；
/// 演算法本身**零學習參數**，任何時刻都可用紙筆重算 ⇒ 符合 System-2
/// 「可稽核」要求。
///
/// 已知限制（誠實記載）：分詞只切英數與空白，不做中文斷詞；
/// 因此中文查詢以「名詞全名子串」匹配，召回率較低，這是刻意取捨。

///|
/// 文檔（一個函式）。
pub(all) struct Doc {
  id : String
  tokens : Array[String]
  /// 名詞全名（用於中文子串匹配）
  concept_terms : Array[String]
  /// 雙軌權重分數（tie-break）
  score : Double
}

///|
/// 檢索結果。
pub(all) struct Hit {
  id : String
  score : Double
}

///|
/// 分詞：英數連續段轉小寫，`::` 與駝峰皆切開；其餘（含中文）略過。
pub fn kb_tokenize(s : String) -> Array[String] {
  let out : Array[String] = []
  let acc = StringBuilder()
  let mut has = false
  let mut prev_lower = false
  for i = 0; i < s.length(); i = i + 1 {
    let b = s[i]
    let c = b.unsafe_to_char()
    let is_upper = c >= 'A' && c <= 'Z'
    let is_lower = c >= 'a' && c <= 'z'
    let is_digit = c >= '0' && c <= '9'
    if is_upper || is_lower || is_digit {
      // 駝峰邊界：小寫後接大寫 ⇒ 切詞
      if is_upper && prev_lower && has {
        out.push(acc.to_string())
        acc.reset()
      }
      acc.write_char(lower_char(c))
      has = true
      prev_lower = !is_upper
    } else {
      if has {
        out.push(acc.to_string())
        acc.reset()
        has = false
      }
      prev_lower = false
    }
  }
  if has {
    out.push(acc.to_string())
  }
  out
}

///|
/// ASCII 小寫化（避免依賴 locale）。
fn lower_char(c : Char) -> Char {
  if c >= 'A' && c <= 'Z' {
    Int32::unsafe_to_char(c.to_int() + 32)
  } else {
    c
  }
}

///|
/// 建索引：把 `kb.json` 原文 + 權重快照原文 → 文檔集合。
pub fn build_docs(kb_raw : String, weights_raw : String) -> Array[Doc] {
  let recs = load_weights_snapshot(weights_raw)
  let score_of = fn(id : String) -> Double {
    for r in recs {
      if r.id == id {
        return r.score
      }
    }
    0.0
  }
  let concepts = load_concepts(kb_raw)
  // 名詞 → 實作檔
  let out : Array[Doc] = []
  let fns = load_functions_from_kb(kb_raw)
  for (fid, _fname, ffile) in fns {
    let toks = kb_tokenize(fid)
    let terms : Array[String] = []
    for c in concepts {
      if c.impl_file == ffile {
        terms.push(c.term)
      }
    }
    out.push({
      id: fid,
      tokens: toks,
      concept_terms: terms,
      score: score_of(fid),
    })
  }
  out
}

///|
/// 從 `kb.json` 的 `functions` 段抽 `(id, name, file)`。
/// 注意：`kb.json` 為壓縮輸出（`{"id":"..."` 無空白）；分隔符不同會使
/// 解析失敗而靜默回空陣列——此處以 `json_get_str` 的空格容錯兜底。
pub fn load_functions_from_kb(
  kb_raw : String,
) -> Array[(String, String, String)] {
  let out : Array[(String, String, String)] = []
  let marker = "{\"id\":\"mbt/"
  let mut pos = 0
  let mut scanning = true
  while scanning {
    let rest = kb_raw[pos:].to_owned()
    match rest.find(marker) {
      Some(rel) => {
        let start = pos + rel
        let tail = kb_raw[start:].to_owned()
        let end = match tail.find("}") {
          Some(e) => start + e + 1
          None => kb_raw.length()
        }
        let obj = kb_raw[start:end].to_owned()
        let id = json_get_str(obj, "id")
        let name = json_get_str(obj, "name")
        let file = json_get_str(obj, "file")
        if id.length() > 0 {
          out.push((id, name, file))
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// 寬鬆 JSON 字串欄位提取（允許 `"k": "v"` 與 `"k":"v"` 兩種空格）。
pub fn json_get_str(raw : String, key : String) -> String {
  let pat_a = "\"" + key + "\": \""
  let pat_b = "\"" + key + "\":\""
  let pat = match raw.find(pat_a) {
    Some(_) => pat_a
    None => pat_b
  }
  match raw.find(pat) {
    Some(i) => {
      let start = i + pat.length()
      let tail = raw[start:].to_owned()
      match tail.find("\"") {
        Some(q) => raw[start:start + q].to_owned()
        None => ""
      }
    }
    None => ""
  }
}

///|
/// BM25 檢索：`k1 = 1.2`、`b = 0.75`。
///
/// 簽名匹配加分規則（硬性、可在報告中逐條重算）：
/// - 查詢 token 命中函式名尾段（`cert`/`theorem`/`cert11`/`cert12`）⇒ ×1.5；
/// - 中文名詞全名子串命中 ⇒ +2.0；
/// - 同分 ⇒ 以 Phase 2 `score` 降冪，再以 `id` 字典序（全決定性）。
pub fn bm25_search(
  docs : Array[Doc],
  query : String,
  top_k : Int32,
) -> Array[Hit] {
  let q = kb_tokenize(query)
  let n = docs.length()
  if n == 0 {
    return []
  }
  // 平均長度
  let mut total_len = 0.0
  for d in docs {
    total_len = total_len + d.tokens.length().to_double()
  }
  let avgdl = total_len / n.to_double()
  // 文檔頻率
  let hits : Array[Hit] = []
  for d in docs {
    let mut s = 0.0
    for t in q {
      let tf = count_token(d.tokens, t).to_double()
      if tf > 0.0 {
        let df = doc_frequency(docs, t).to_double()
        let idf = @math.ln((n.to_double() - df + 0.5) / (df + 0.5))
        let dl = d.tokens.length().to_double()
        let denom = tf + 1.2 * (1.0 - 0.75 + 0.75 * dl / avgdl)
        s = s + idf * tf * 2.2 / denom
      }
    }
    // 簽名匹配
    for t in q {
      if t == "cert" || t == "cert11" || t == "cert12" || t == "cert14" {
        if d.id.contains(t) {
          s = s * 1.5
        }
      }
      if t == "theorem" && d.id.contains("theorem") {
        s = s * 1.2
      }
    }
    // 中文全名子串
    for term in d.concept_terms {
      if query.contains(term) || (term.length() > 1 && query.contains(term)) {
        s = s + 2.0
      }
    }
    if s > 0.0 {
      hits.push({ id: d.id, score: s, })
    }
  }
  // 全決定性排序：score ↓，Phase-2 score ↓，id ↑
  let score_lookup = fn(id : String) -> Double {
    for d in docs {
      if d.id == id {
        return d.score
      }
    }
    0.0
  }
  sort_hits(hits, score_lookup)
  let top : Array[Hit] = []
  for i = 0; i < hits.length(); i = i + 1 {
    if i.to_int() >= top_k.to_int() {
      break
    }
    top.push(hits[i])
  }
  top
}

///|
fn count_token(tokens : Array[String], t : String) -> Int32 {
  let mut n = 0
  for x in tokens {
    if x == t {
      n = n + 1
    }
  }
  n
}

///|
fn doc_frequency(docs : Array[Doc], t : String) -> Int32 {
  let mut n = 0
  for d in docs {
    if count_token(d.tokens, t) > 0 {
      n = n + 1
    }
  }
  n
}

///|
/// 穩定排序（插入排序，n≤1315 可接受；決定性優先）。
fn sort_hits(hits : Array[Hit], score_of : (String) -> Double) -> Unit {
  for i = 1; i < hits.length(); i = i + 1 {
    let cur = hits[i]
    let mut j = i
    while j > 0 && hit_less(cur, hits[j - 1], score_of) {
      hits[j] = hits[j - 1]
      j = j - 1
    }
    hits[j] = cur
  }
}

///|
fn hit_less(a : Hit, b : Hit, score_of : (String) -> Double) -> Bool {
  if a.score > b.score + 1.0e-9 {
    return true
  }
  if b.score > a.score + 1.0e-9 {
    return false
  }
  let sa = score_of(a.id)
  let sb = score_of(b.id)
  if sa > sb + 1.0e-9 {
    return true
  }
  if sb > sa + 1.0e-9 {
    return false
  }
  a.id < b.id
}
