///|
/// **Phase 3：`agent-rpc` 單點 NDJSON stdio 協定**（規劃書 §7 Phase 3）。
///
/// 每一行 = 一個 JSON 請求 `{"q": "...", "k": 5}`（`k` 為選填檢索數），
/// 回應一行 JSON。協定**無狀態**（除 `query` 外不記住任何東西），
/// 因此任何客户端都可用 `printf | moon run cli -- agent-rpc` 驅動。
///
/// 這是 Phase 4 `agent-selftest` 與未來 IDE 橋（§5.3 `agent/bridge`）的
/// 唯一通訊面；不含 LLM 呼叫、不含網路 I/O。
///
/// **限制**：wasm 後端沒有 stdio，`agent-rpc` 只在原生/JS 有效；
/// wasm 上以 `agent-selftest`（無 stdin）與白箱測試覆蓋同一邏輯核心。

///|
/// 處理單行請求 → 單行回應。
pub fn rpc_handle_line(
  specs : Array[ActionSpec],
  rf : RegFile16,
  line : String,
) -> String {
  let q = json_field_str(line, "q")
  if q.length() == 0 {
    // 允許無鍵裸字串（REPL 友善）
    let cmd = trim_space(line)
    if cmd.length() == 0 {
      return "{\"ok\": false, \"error\": \"empty request\"}"
    }
    return rpc_answer_json(specs, rf, cmd)
  }
  rpc_answer_json(specs, rf, q)
}

///|
fn trim_space(s : String) -> String {
  let mut a = 0
  let mut b = s.length()
  while a < b && is_space_b(s[a].unsafe_to_char()) {
    a = a + 1
  }
  while b > a && is_space_b(s[b - 1].unsafe_to_char()) {
    b = b - 1
  }
  s[a:b].to_owned()
}

///|
fn is_space_b(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r' || c == '\n'
}

///|
pub fn rpc_answer_json(
  specs : Array[ActionSpec],
  rf : RegFile16,
  q : String,
) -> String {
  let a = ask(specs, q, rf)
  let acc = StringBuilder()
  acc.write_string("{\"ok\": true")
  acc.write_string(", \"q\": " + esc(q))
  acc.write_string(", \"intent\": " + esc(intent_name(a.intent)))
  acc.write_string(", \"belief\": " + esc(b4_name(a.belief)))
  acc.write_string(", \"tier\": " + esc(a.tier.to_label()))
  acc.write_string(", \"claimed\": " + esc(a.claimed.to_label()))
  acc.write_string(", \"accepted\": " + a.accepted.to_string())
  acc.write_string(", \"path_a\": " + esc(a.path_a))
  acc.write_string(", \"path_b\": " + esc(a.path_b))
  acc.write_string(", \"note\": " + esc(a.note))
  acc.write_string("}")
  acc.to_string()
}

///|
pub fn intent_name(i : Intent4) -> String {
  match i {
    Prove => "prove"
    Search => "search"
    Explain => "explain"
    Unknown => "unknown"
  }
}

///|
fn esc(s : String) -> String {
  let acc = StringBuilder()
  acc.write_char('"')
  for i = 0; i < s.length(); i = i + 1 {
    let c = s[i].unsafe_to_char()
    if c == '"' {
      acc.write_string("\\\"")
    } else if c == '\\' {
      acc.write_string("\\\\")
    } else if c == '\n' {
      acc.write_string("\\n")
    } else if c == '\r' {
      acc.write_string("\\r")
    } else {
      acc.write_char(c)
    }
  }
  acc.write_char('"')
  acc.to_string()
}

///|
/// 把多行輸入切行（略過空行）。
pub fn split_lines(raw : String) -> Array[String] {
  let out : Array[String] = []
  let acc = StringBuilder()
  for i = 0; i < raw.length(); i = i + 1 {
    let c = raw[i].unsafe_to_char()
    if c == '\n' {
      let line = trim_space(acc.to_string())
      if line.length() > 0 {
        out.push(line)
      }
      acc.reset()
    } else if c != '\r' {
      acc.write_char(c)
    }
  }
  let last = trim_space(acc.to_string())
  if last.length() > 0 {
    out.push(last)
  }
  out
}

///|
/// 批次處理（`agent-rpc --batch` 與測試共用）。
pub fn rpc_batch(
  specs : Array[ActionSpec],
  rf : RegFile16,
  raw : String,
) -> Array[String] {
  let out : Array[String] = []
  for line in split_lines(raw) {
    out.push(rpc_handle_line(specs, rf, line))
  }
  out
}
