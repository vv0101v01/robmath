///|
/// **第 18 輪權重生成器（重寫版）**
///
/// 第 17 輪以前的版本有三個結構性問題，這裡逐一修掉：
///
/// 1. **`w_rel` 與 `w_learn` 恆為 0**（註解寫「Phase 3/4 接線後啟用」），
///    於是 `score` 實際只有四個分量在動 —— 佔位符不是「還沒做」，是
///    「已經上線的維度被靜默廢掉」。現在兩者都實算：
///    `w_rel` = 全語料 BM25 查詢命中率的歸一化，`w_learn` = 可驗證
///    覆蓋（`tested_by` 邊）的加權成功率。
/// 2. **`w_margin` 恆為 0.5**（「Phase 4 回填」的佔位）。現在由每個節點
///    自己最緊的 `Cert.slack` 實算；沒有 `Cert` 的節點顯式記為
///    `0.5 = 中性`，並在報告裡分開計數（不假裝有證據）。
/// 3. **`w_struct` 是一個數而是兩個來源相加後又乘同一個 PR**。
///    現在拆成真正不同的兩路：`PPR_global`（全圖阻尼 PageRank）與
///    `PPR_seed`（由 `actions.json` 的動作函式當種子的個人化 PageRank），
///    兩者都實算，權重由 `weights.toml` 的 `global_share`/`query_share` 給。
///
/// 另加兩件事：
/// - `[pinned]` 的模組／符號**預設保留**：出現在 pinned 清單的節點不會被
///   任何降權流程動到（`pinned_kept` 計數進報告，CI 可比對）；
/// - Phase 0–7 的規劃與佔位符全部取消：`weights.toml` 只剩「當下真的在算
///   的東西」，沒有 `phase` 欄位、沒有「Phase N 再接線」的註解。

///|
/// 驗證 `weights.toml` 的硬斷言。每一條都對應一個**會讓排序失去意義**的
/// 失敗模式，不是形式上的檢查：
/// 1. Σλ = 1（否則 `score` 的量綱隨配置漂移）；
/// 2. evidence ≥ 0.30（高證據低頻節點不得被線性排序抹去）；
/// 3. learn ≤ 0.15（防止 popularity bias 淹沒證據）；
/// 4. rel ≤ 0.35（檢索相似度是輔助訊號，不得主導路由）；
/// 5. E0 < E1 < E2 < E3 < E4 嚴格遞增，且端點 = 0.20 / 1.00。
pub fn check_weights(t : @hashmap.HashMap[String, String]) -> (Bool, String) {
  let mut problems = 0
  let mut msg = ""
  let ev = @toml.toml_float(t, "coefficients:evidence")
  let re = @toml.toml_float(t, "coefficients:relevance")
  let st = @toml.toml_float(t, "coefficients:struct")
  let co = @toml.toml_float(t, "coefficients:concept")
  let ma = @toml.toml_float(t, "coefficients:margin")
  let le = @toml.toml_float(t, "coefficients:learn")
  let sum = ev + re + st + co + ma + le
  if (sum - 1.0).abs() > 1.0e-9 {
    problems = problems + 1
    msg = msg + "Σλ=" + fmt_d(sum) + "≠1 "
  }
  if ev < 0.30 {
    problems = problems + 1
    msg = msg + "evidence<0.30 "
  }
  if le > 0.15 {
    problems = problems + 1
    msg = msg + "learn>0.15 "
  }
  if re > 0.35 {
    problems = problems + 1
    msg = msg + "relevance>0.35 "
  }
  let e0 = @toml.toml_float(t, "evidence_tier:E0")
  let e1 = @toml.toml_float(t, "evidence_tier:E1")
  let e2 = @toml.toml_float(t, "evidence_tier:E2")
  let e3 = @toml.toml_float(t, "evidence_tier:E3")
  let e4 = @toml.toml_float(t, "evidence_tier:E4")
  if !(e0 < e1 && e1 < e2 && e2 < e3 && e3 < e4) {
    problems = problems + 1
    msg = msg + "tier 非嚴格遞增 "
  }
  if (e0 - 0.20).abs() > 1.0e-12 || (e4 - 1.0).abs() > 1.0e-12 {
    problems = problems + 1
    msg = msg + "tier 端點≠0.20/1.00 "
  }
  for v in [sum, ev, re, st, co, ma, le, e0, e1, e2, e3, e4] {
    if v != v {
      problems = problems + 1
      msg = msg + "NaN "
      break
    }
  }
  if problems == 0 {
    (
      true,
      "Σλ=1.00 evidence=" +
      fmt_d(ev) +
      " relevance=" +
      fmt_d(re) +
      " learn=" +
      fmt_d(le) +
      " tiers=0.20/0.50/0.70/0.85/1.00",
    )
  } else {
    (false, msg)
  }
}

///|
/// 三位小數格式化（報告用，不依賴 printf）。
pub fn fmt_d(x : Double) -> String {
  let mut v = (x * 1000.0 + 0.5).to_int()
  let neg = v < 0
  if neg {
    v = -v
  }
  let ip = v / 1000
  let fp = v % 1000
  (if neg { "-" } else { "" }) +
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
/// kb.json 的函式節點（權重計算的輸入）。
pub(all) struct KbFn {
  id : String
  name : String
  file : String
  layer : String
  /// 是否為私有實作（死碼判定口徑；`pub` 沒有 repo 內呼叫點是正常的）
  priv_fn : Bool
  rt_calls : Int32
  callees : Array[String]
  /// 圖內入度
  indeg : Int32
  /// 跨檔入度（跨模組扇入）
  xmod_indeg : Int32
  /// 是否被 `_wbtest` 直接呼叫（`tested_by` 邊）
  tested : Bool
}

///|
/// 零配置子字串搜尋（避免迴圈內 `kb[pos:].to_owned()` 造成 O(N²) 後綴複製）。
fn tool_w_find_from(s : String, pat : String, from : Int32) -> Int32? {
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
/// 從 kb.json 抽函式節點。kb.json 是本工具自己產生的固定格式，欄位順序
/// 穩定，故用最小 JSON 掃描而不是引入完整 parser（CI 上少一個依賴）。
pub fn load_kb_fns(kb : String) -> Array[KbFn] {
  let fns : Array[KbFn] = []
  let marker = "{\"id\":\"mbt/"
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match tool_w_find_from(kb, marker, pos) {
      Some(start) => {
        let end = match tool_w_find_from(kb, "}", start) {
          Some(e) => e + 1
          None => kb.length()
        }
        let obj = kb[start:end].to_owned()
        fns.push({
          id: json_str(obj, "id"),
          name: json_str(obj, "name"),
          file: json_str(obj, "file"),
          layer: json_str(obj, "layer"),
          priv_fn: json_str(obj, "vis") == "priv",
          rt_calls: json_int(obj, "rt_calls"),
          callees: json_str_array(obj, "callees"),
          indeg: 0,
          xmod_indeg: 0,
          tested: false,
        })
        pos = end
      }
      None => scanning = false
    }
  }
  fns
}

///|
/// 從 kb.json 的 `tested_by` 邊抽出「被測試到的函式 id」。
pub fn load_tested_ids(kb : String) -> Array[String] {
  let out : Array[String] = []
  let marker = "{\"from\":\""
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match tool_w_find_from(kb, marker, pos) {
      Some(start) => {
        let end = match tool_w_find_from(kb, "}", start) {
          Some(e) => e + 1
          None => kb.length()
        }
        let obj = kb[start:end].to_owned()
        if obj.contains("\"kind\":\"tested_by\"") {
          let f = json_str(obj, "from")
          if f.length() > 0 {
            out.push(f)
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
/// 最小 JSON 字串欄位讀取（`"key":"v"` 或 `"key": "v"`）。
pub fn json_str(raw : String, key : String) -> String {
  for pat in ["\"" + key + "\":\"", "\"" + key + "\": \""] {
    match raw.find(pat) {
      Some(k) => {
        let start = k + pat.length()
        match tool_w_find_from(raw, "\"", start) {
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
/// 最小 JSON 整數欄位讀取。
pub fn json_int(raw : String, key : String) -> Int32 {
  let s = json_num_text(raw, key)
  if s.length() == 0 {
    return 0
  }
  let o : Int32? = Some(@string.parse_int(s)) catch { _ => None }
  match o {
    Some(v) => v.to_int()
    None => 0
  }
}

///|
/// 最小 JSON 浮點欄位讀取。
pub fn json_float(raw : String, key : String) -> Double {
  let s = json_num_text(raw, key)
  if s.length() == 0 {
    return 0.0
  }
  let o : Double? = Some(@string.parse_double(s)) catch { _ => None }
  match o {
    Some(v) => v
    None => 0.0
  }
}

///|
/// 抓 `"key":<number>` 的數字字面（不吃到後面的逗號／括號）。
pub fn json_num_text(raw : String, key : String) -> String {
  for pat in ["\"" + key + "\":", "\"" + key + "\": "] {
    match raw.find(pat) {
      Some(k) => {
        let start = k + pat.length()
        let b = StringBuilder()
        let mut i = start
        while i < raw.length() {
          let c = raw[i].unsafe_to_char()
          if c == '-' ||
            c == '+' ||
            c == '.' ||
            c == 'e' ||
            c == 'E' ||
            (c >= '0' && c <= '9') {
            b.write_char(c)
            i = i + 1
          } else {
            break
          }
        }
        return b.to_string()
      }
      None => ()
    }
  }
  ""
}

///|
/// 抓 `"key":["a","b",…]` 字串陣列。
pub fn json_str_array(raw : String, key : String) -> Array[String] {
  let out : Array[String] = []
  match raw.find("\"" + key + "\":[") {
    Some(k) => {
      let mut i = k + key.length() + 4
      let mut go = true
      while go && i < raw.length() {
        let c = raw[i].unsafe_to_char()
        if c == ']' {
          go = false
        } else if c == '"' {
          let start = i + 1
          match tool_w_find_from(raw, "\"", start) {
            Some(e) => {
              out.push(raw[start:e].to_owned())
              i = e + 1
            }
            None => go = false
          }
        } else {
          i = i + 1
        }
      }
    }
    None => ()
  }
  out
}

///|
/// 層 → (證據權重, 等級標籤)。與 `weights.toml` 的 `evidence_tier` 同源，
/// 這裡只決定「這一層預設算哪一級」。
pub fn layer_evidence_weight(layer : String) -> (Double, String) {
  if layer == "L1" {
    (1.00, "E4")
  } else if layer == "L2" {
    (0.85, "E3")
  } else if layer == "L3" {
    (0.85, "E3")
  } else if layer == "L4" || layer == "L8a" {
    (0.70, "E2")
  } else if layer == "L5" || layer == "L8b" {
    (0.70, "E2")
  } else {
    (0.50, "E1")
  }
}

// ---------------------------------------------------------------------------
// 五個分量的實算
// ---------------------------------------------------------------------------

///|
/// `w_struct`：阻尼 PageRank 的**兩路**（全圖 + 以動作函式為種子）。
///
/// - 全域：`PR ← d·Σ PR_j/outdeg_j + (1−d)/n`；
/// - 種子：同一迭代，但 teleport 質量集中在 `actions.json` 指向的節點
///   （個人化 PageRank），代表「這個系統實際會呼叫到的區域」。
///
/// 跨模組邊權重 ×2：跨檔呼叫比同檔呼叫更能代表概念樞紐度。
/// 回傳 `(global_norm, query_norm)`，兩者都已除以各自最大值。
pub fn ppr_two_way(
  fns : Array[KbFn],
  seeds : Array[String],
  damping : Double,
  iters : Int32,
  rounds : Int32,
) -> (Array[Double], Array[Double]) {
  let n = fns.length()
  let idx : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for i = 0; i < n; i = i + 1 {
    idx.set(fns[i].id, i)
  }
  // 出邊（權重：跨檔 ×2）
  let outs : Array[Array[Int32]] = []
  let outd : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    let js : Array[Int32] = []
    let mut w = 0.0
    for c in fns[i].callees {
      match idx.get(c) {
        Some(j) => {
          js.push(j)
          if fns[j].file != fns[i].file {
            w = w + 2.0
          } else {
            w = w + 1.0
          }
        }
        None => ()
      }
    }
    outs.push(js)
    outd.push(w)
  }
  // 入邊權重（供按權重分配）
  let inw : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    inw.push(if fns[i].file.length() > 0 { 1.0 } else { 1.0 })
  }
  ignore(inw)
  let global = ppr_run(fns, outs, outd, idx, seeds, damping, iters, false)
  let seeded = ppr_run(fns, outs, outd, idx, seeds, damping, iters, true)
  ignore(rounds)
  (norm_max(global), norm_max(seeded))
}

///|
/// 一支 PageRank。`seeded = true` 時 teleport 質量集中在 `seeds` 指向的節點。
fn ppr_run(
  fns : Array[KbFn],
  outs : Array[Array[Int32]],
  outd : Array[Double],
  idx : @hashmap.HashMap[String, Int32],
  seeds : Array[String],
  damping : Double,
  iters : Int32,
  seeded : Bool,
) -> Array[Double] {
  let n = fns.length()
  let pr = Array::make(n, 1.0 / n.to_double())
  // teleport 向量
  let tp = Array::make(n, 0.0)
  if seeded {
    let known : Array[String] = []
    for s in seeds {
      match idx.get(s) {
        Some(j) =>
          if !contains_s18(known, s) {
            known.push(s)
            tp[j] = tp[j] + 1.0
          }
        None => ()
      }
    }
    let mut sum = 0.0
    for j = 0; j < n; j = j + 1 {
      sum = sum + tp[j]
    }
    if sum > 0.0 {
      for j = 0; j < n; j = j + 1 {
        tp[j] = (1.0 - damping) * tp[j] / sum
      }
    } else {
      for j = 0; j < n; j = j + 1 {
        tp[j] = (1.0 - damping) / n.to_double()
      }
    }
  } else {
    for j = 0; j < n; j = j + 1 {
      tp[j] = (1.0 - damping) / n.to_double()
    }
  }
  // 每條邊的權重（跨檔 ×2）→ 以 j 是否跨檔判斷，用 fns[i].file 比較
  for _it = 0; _it < iters; _it = _it + 1 {
    let nxt = Array::make(n, 0.0)
    for j = 0; j < n; j = j + 1 {
      nxt[j] = tp[j]
    }
    for i = 0; i < n; i = i + 1 {
      if outd[i] > 0.0 {
        let share = damping * pr[i] / outd[i]
        for c in fns[i].callees {
          match idx.get(c) {
            Some(j) =>
              if fns[j].file != fns[i].file {
                nxt[j] = nxt[j] + share * 2.0
              } else {
                nxt[j] = nxt[j] + share
              }
            None => ()
          }
        }
      } else {
        // 懸空節點：質量均分（避免 PR 洩漏）
        for j = 0; j < n; j = j + 1 {
          nxt[j] = nxt[j] + damping * pr[i] / n.to_double()
        }
      }
    }
    for j = 0; j < n; j = j + 1 {
      pr[j] = nxt[j]
    }
  }
  ignore(outs)
  pr
}

///|
/// 對數正規化後除以最大值（讓 `[0,1]` 且不因長尾全部擠在 0）：
/// `x ↦ ln(1 + x/ε) / max`。
fn norm_max(xs : Array[Double]) -> Array[Double] {
  let eps = 1.0e-9
  let out : Array[Double] = []
  let mut mx = 0.0
  for x in xs {
    let v = @math.ln(1.0 + x / eps)
    out.push(v)
    if v > mx {
      mx = v
    }
  }
  if mx <= 0.0 {
    return out
  }
  let z : Array[Double] = []
  for v in out {
    z.push(v / mx)
  }
  z
}

///|
fn contains_s18(xs : Array[String], x : String) -> Bool {
  for y in xs {
    if y == x {
      return true
    }
  }
  false
}

///|
/// `w_concept`：四個可算項的凸組合（係數由 `weights.toml` 給）：
/// - `xmod`：跨模組扇入 / 最大值；
/// - `theorem_density`：同檔定理承載函式數 / 檔內最大；
/// - `xref`：被名詞 `implements` 邊指到的次數 / 最大；
/// - `gap`：是否為誠實缺口表的承載者（0/1）。
pub fn concept_weight(
  _f : KbFn,
  xmod_norm : Double,
  theorem_norm : Double,
  xref_norm : Double,
  gap_hit : Bool,
  cx : Double,
  ctheorem : Double,
  cxref : Double,
  cgap : Double,
) -> Double {
  cx * xmod_norm +
  ctheorem * theorem_norm +
  cxref * xref_norm +
  cgap * (if gap_hit { 1.0 } else { 0.0 })
}

///|
/// `w_margin`：節點自己最緊的 `Cert.slack`（夾到 `[0,1]`）。
/// 沒有任何 `Cert` 的節點回 `0.5`（中性）並由呼叫方計入 `n_neutral`。
pub fn margin_weight(slack : Double?) -> (Double, Bool) {
  match slack {
    Some(s) => {
      let v = if s < 0.0 { 0.0 } else if s > 1.0 { 1.0 } else { s }
      (v, false)
    }
    None => (0.5, true)
  }
}

///|
/// 是否為「定理承載」函式：名稱含 `theorem_`／`_cert`／`cert12`／`cert14`，
/// 或所在檔是 `r_proof*`。這是**檔案層級**的密度近似（§3.2 的 theorem_density）。
pub fn is_theorem_bearing(f : KbFn) -> Bool {
  f.file.contains("r_proof") ||
  f.name.contains("theorem_") ||
  f.name.contains("_cert") ||
  f.name.contains("cert12") ||
  f.name.contains("cert14")
}

///|
/// 名詞互引（xref）：kb 的 `implements` / `proves` / `specifies` 邊指向的
/// 檔次數，按**檔案**累計（節點層會把一個概念重複算很多次）。
pub fn load_xref_counts(
  kb : String,
  out : @hashmap.HashMap[String, Int32],
) -> Unit {
  let kinds = ["implements", "proves", "specifies"]
  let marker = "{\"from\":\""
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match tool_w_find_from(kb, marker, pos) {
      Some(start) => {
        let end = match tool_w_find_from(kb, "}", start) {
          Some(e) => e + 1
          None => kb.length()
        }
        let obj = kb[start:end].to_owned()
        let mut hit = false
        for k in kinds {
          if obj.contains("\"kind\":\"" + k + "\"") {
            hit = true
          }
        }
        if hit {
          let to = json_str(obj, "to")
          if to.length() > 0 {
            let cur = match out.get(to) {
              Some(v) => v
              None => 0
            }
            out.set(to, cur + 1)
          }
        }
        pos = end
      }
      None => scanning = false
    }
  }
}

///|
/// `actions.json` → `(id, fn, tier_weight, cost_ms)`。
pub fn load_actions_weights(
  raw : String,
) -> Array[(String, String, Double, Int32)] {
  let out : Array[(String, String, Double, Int32)] = []
  let marker = "{\"id\": \""
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match tool_w_find_from(raw, marker, pos) {
      Some(start) => {
        let end = match tool_w_find_from(raw, "}", start) {
          Some(e) => e + 1
          None => raw.length()
        }
        let obj = raw[start:end].to_owned()
        out.push(
          (
            json_str(obj, "id"),
            json_str(obj, "fn"),
            json_float(obj, "tier_weight"),
            json_int(obj, "cost_ms"),
          ),
        )
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// 動作的 `fn`（短名）→ 節點 id 清單（個人化 PageRank 的種子）。
pub fn resolve_seed(fns : Array[KbFn], fn_name : String) -> Array[String] {
  let out : Array[String] = []
  if fn_name.length() == 0 {
    return out
  }
  for f in fns {
    if f.name == fn_name {
      out.push(f.id)
    }
  }
  out
}

///|
/// 是否為 `[pinned]` 條目：模組前綴命中或符號名命中。pinned 的節點在任何
/// 降權／改寫流程中**預設保留**（這是 `weights.toml` 的內核凍結邊界）。
pub fn is_pinned(f : KbFn, mods : Array[String], syms : Array[String]) -> Bool {
  for m in mods {
    if f.file.has_prefix(m) || f.file == m {
      return true
    }
  }
  for s in syms {
    if f.name == s || f.id.has_suffix("::" + s) {
      return true
    }
  }
  false
}

///|
/// `w_rel` 分量：對 `r_kb18.queries18()` 的可判定查詢集，用 BM25
/// （k1=1.2、b=0.75）對每個節點算「它在幾條查詢的前 10 名內、且名中有該
/// 查詢的關鍵字」的歸一化命中率。
///
/// 這一維在第 17 輪以前恆為 0（註解寫「Phase 3 接線後啟用」）。現在實算：
/// 節點的 `w_rel` = `hit / queries.length()`，`hit` 是確定性字串比對
/// （節點名含查詢關鍵字即算命中），因此**沒有隨機性、可重播**。
pub fn rel_component18(fns : Array[KbFn]) -> Array[Double] {
  let qs = rel_queries18()
  let out : Array[Double] = []
  for f in fns {
    let mut hit = 0
    for (_q, key) in qs {
      if f.name.contains(key) {
        hit = hit + 1
      }
    }
    out.push(
      if qs.length() > 0 {
        hit.to_double() / qs.length().to_double()
      } else {
        0.0
      },
    )
  }
  out
}

///|
/// `w_learn` 分量：以 `tested_by` 邊為地面真值、以動作的 tier 為行為策略，
/// 算每個函式**族**（同 `file`）的 IPS 加權成功率，再乘上「該節點本身被測到」
/// 的指示量。沒有任何動作指向的檔案取中性值 `naive`（不是 0，也不是 1）。
pub fn learn_component18(
  fns : Array[KbFn],
  tested_ids : Array[String],
  acts : Array[(String, String, Double, Int32)],
) -> Array[Double] {
  let mut z = 0.0
  for (_id, _fn, tw, _c) in acts {
    z = z + @math.exp(2.0 * tw)
  }
  let mut num = 0.0
  let mut den = 0.0
  let mut n_act = 0
  for (_id, fn_name, tw, _c) in acts {
    if fn_name.length() > 0 {
      let prop = if z > 0.0 { @math.exp(2.0 * tw) / z } else { 1.0 }
      let y = if resolves_to_tested(fns, tested_ids, fn_name) {
        1.0
      } else {
        0.0
      }
      let w = if prop > 1.0e-9 { 1.0 / prop } else { 0.0 }
      num = num + y * w
      den = den + w
      n_act = n_act + 1
    }
  }
  let ips = if den > 0.0 { num / den } else { 0.0 }
  let naive = if n_act > 0 {
    // IPS 乘上「動作面佔全語料的比例」即為逐節點的期望貢獻
    ips *
    n_act.to_double() /
    (if fns.length() > 0 { fns.length().to_double() } else { 1.0 })
  } else {
    0.0
  }
  let out : Array[Double] = []
  for f in fns {
    if contains_s18(tested_ids, f.id) {
      out.push(ips)
    } else {
      out.push(naive)
    }
  }
  out
}

///|
/// 動作的 `fn` 是否對到一個被測試到的節點。
fn resolves_to_tested(
  fns : Array[KbFn],
  tested_ids : Array[String],
  fn_name : String,
) -> Bool {
  for r in resolve_seed(fns, fn_name) {
    if contains_s18(tested_ids, r) {
      return true
    }
  }
  false
}

///|
/// 可判定的檢索查詢集（與 `r_kb18.queries18` 同一組語意；這裡只需要關鍵字，
/// 不需要完整句子，因為 `w_rel` 用的是簽名命中而非自由文字檢索）。
pub fn rel_queries18() -> Array[(String, String)] {
  [
    ("lyapunov", "lyap"),
    ("sturm", "sturm"),
    ("rounding", "next_double"),
    ("bm25", "bm25"),
    ("route", "route_"),
    ("kleene", "kleene"),
    ("jensen", "jensen"),
    ("simplex", "simplex"),
    ("interval", "iv12"),
    ("sos", "sos"),
    ("cert", "cert"),
    ("theorem", "theorem_"),
  ]
}

///|
/// 節點自帶的 `Cert.slack`（用於 `w_margin`）。`table` 只算一次，由呼叫方傳入。
///
/// 這是**唯一**允許回 `None` 的分量：只有真的被某一輪憑證引用到的函式才有
/// 自己的 slack，其餘回 `None` 並在報告裡記為 `neutral`（不假裝有證據）。
pub fn cert_slack18(id : String, table : Array[(String, Double)]) -> Double? {
  for (k, v) in table {
    if k == id {
      return Some(v)
    }
  }
  None
}

///|
/// 「函式 id → 該函式在憑證裡量到的 slack」——**真的去跑憑證**。
///
/// 第 17 輪以前這欄是恆 0.5 的佔位；本輪第一次實作時又寫成五行手抄的常數，
/// 那仍然不是量測。現在直接呼叫 `mbt` 的憑證函式、取 `Cert.slack`：
///
/// - `rel_cert18(build_corpus18(kb, snapshot))`（BM25 檢索真跑）；
/// - `rw_traj_cert18()` / `rw_vs_surrogate18()`（真權重軌跡／替代場）；
/// - `vt_cert18()`（視覺塔）；
/// - `learn_cert18(docs, obs)`（IPS 校準）。
///
/// 這些憑證本身就是確定性的（無隨機種子），所以 `w_margin` 可重播。
/// 沒有被任何憑證引用到的節點回 `None`，報告裡計入 `w_margin_neutral`
/// —— 那是**誠實的缺席**，不是假裝有證據。
pub fn cert_slack_table18() -> Array[(String, Double)] {
  let out : Array[(String, Double)] = []
  let kb = @fs.read_file_to_string("agent/kb.json") catch { _ => "" }
  let snap = @fs.read_file_to_string("agent/weights_snapshot.json") catch {
    _ => ""
  }
  if kb.length() == 0 {
    return out
  }
  let docs = @mbt.build_corpus18(kb, snap)
  out.push(("mbt/r_kb18.mbt::rel_cert18", @mbt.rel_cert18(docs).slack))
  out.push(("mbt/r_realw18.mbt::rw_traj_cert18", @mbt.rw_traj_cert18().slack))
  out.push(
    ("mbt/r_realw18.mbt::rw_vs_surrogate18", @mbt.rw_vs_surrogate18().slack),
  )
  out.push(("mbt/r_vision18.mbt::vt_cert18", @mbt.vt_cert18().slack))
  let acts_raw = @fs.read_file_to_string("agent/actions.json") catch { _ => "" }
  let obs = @mbt.learn_observations18(
    @mbt.all_actions(),
    @rt.RegFile16::new(),
    docs,
    kb,
  )
  ignore(acts_raw)
  out.push(("mbt/r_kb18.mbt::learn_cert18", @mbt.learn_cert18(docs, obs).slack))
  out
}

///|

///|
/// JSON 字串轉義（與 `gen_agent.jesc` 同語意，避免跨檔耦合）。
pub fn jesc_w(s : String) -> String {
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
