///|
/// 極簡 TOML 子集解析（獨立套件，供 `mbt/` 路由庫與 `tools/` 生成器共用，
/// 避免兩份重複實作）。
///
/// 支援範圍（刻意最小化，夠用於 `agent/weights.toml`）：
/// - `[section]` 標題；
/// - `key = value`；
/// - value：整數／浮點（含 `e` 指數）／`true`/`false`／`"字串"`／
///   `["a", "b"]` 字串陣列；
/// - `#` 行註解與行尾註解（非字串內）。
///
/// 不支援：多行字串、日期、內聯表、巢狀表。超出範圍的輸入會退化为
/// 空值而不是猜測——`agent-weights --check` 是唯一的格式閘門。

///|
/// 解析結果：`"section:key"` → 原始字串值（已去引號與註解）。
pub fn parse_toml(raw : String) -> @hashmap.HashMap[String, String] {
  let out : @hashmap.HashMap[String, String] = @hashmap.HashMap([])
  let mut section = ""
  for line0 in raw.split("\n") {
    let line = line0.trim().to_owned()
    if line.length() == 0 || line.has_prefix("#") {
      continue
    }
    if line.has_prefix("[") && line.has_suffix("]") {
      section = line[1:line.length() - 1].to_owned()
      continue
    }
    match line.find("=") {
      Some(eq) => {
        let key = line[0:eq].trim().to_owned()
        let mut val = line[eq + 1:].trim().to_owned()
        if !val.has_prefix("\"") {
          match val.find("#") {
            Some(ci) => val = val[0:ci].trim().to_owned()
            None => ()
          }
        }
        out.set(section + ":" + key, val)
      }
      None => ()
    }
  }
  out
}

///|
/// 十進位浮點解析（`-1.5e-9`、`0.20`、`40`）。
pub fn parse_simple_double(s0 : String) -> Double {
  let s = s0.trim().to_owned()
  let chars : Array[Char] = []
  for c in s {
    chars.push(c)
  }
  let mut i = 0
  let n = chars.length()
  let mut neg = false
  if i < n && chars[i] == '-' {
    neg = true
    i = i + 1
  }
  let mut mant = 0.0
  while i < n && chars[i] >= '0' && chars[i] <= '9' {
    mant = mant * 10.0 + (chars[i].to_int() - 48).to_double()
    i = i + 1
  }
  let mut frac_scale = 1.0
  if i < n && chars[i] == '.' {
    i = i + 1
    while i < n && chars[i] >= '0' && chars[i] <= '9' {
      mant = mant * 10.0 + (chars[i].to_int() - 48).to_double()
      frac_scale = frac_scale * 10.0
      i = i + 1
    }
  }
  let mut exp = 0
  if i < n && (chars[i] == 'e' || chars[i] == 'E') {
    i = i + 1
    let mut eneg = false
    if i < n && chars[i] == '-' {
      eneg = true
      i = i + 1
    } else if i < n && chars[i] == '+' {
      i = i + 1
    }
    while i < n && chars[i] >= '0' && chars[i] <= '9' {
      exp = exp * 10 + (chars[i].to_int() - 48)
      i = i + 1
    }
    if eneg {
      exp = -exp
    }
  }
  let mut v = mant / frac_scale
  if exp > 0 {
    for _e = 0; _e < exp; _e = _e + 1 {
      v = v * 10.0
    }
  } else {
    for _e = 0; _e < -exp; _e = _e + 1 {
      v = v / 10.0
    }
  }
  if neg {
    -v
  } else {
    v
  }
}

///|
/// 浮點欄位（缺鍵 → 0.0）
pub fn toml_float(t : @hashmap.HashMap[String, String], k : String) -> Double {
  match t.get(k) {
    Some(v) => parse_simple_double(v)
    None => 0.0
  }
}

///|
/// 整數欄位（缺鍵 → 0）
pub fn toml_int(t : @hashmap.HashMap[String, String], k : String) -> Int32 {
  toml_float(t, k).to_int()
}

///|
/// 布林欄位（缺鍵 → false）
pub fn toml_bool(t : @hashmap.HashMap[String, String], k : String) -> Bool {
  match t.get(k) {
    Some(v) => v.trim() == "true"
    None => false
  }
}

///|
/// 字串欄位（去引號；缺鍵 → ""）
pub fn toml_string(t : @hashmap.HashMap[String, String], k : String) -> String {
  match t.get(k) {
    Some(v) =>
      if v.length() >= 2 && v.has_prefix("\"") && v.has_suffix("\"") {
        v[1:v.length() - 1].to_owned()
      } else {
        v
      }
    None => ""
  }
}

///|
/// 字串陣列欄位：解析 `["a", "b"]`（缺鍵 → 空陣列）。
pub fn toml_str_array(
  t : @hashmap.HashMap[String, String],
  k : String,
) -> Array[String] {
  let out : Array[String] = []
  match t.get(k) {
    Some(v) => {
      if !v.has_prefix("[") {
        return out
      }
      let body = v[1:].to_owned()
      // 以逗號切分再逐段去引號
      for piece in body.split(",") {
        let mut p = piece.trim().to_owned()
        if p.has_prefix("]") {
          p = p[1:].to_owned()
        }
        if p.has_suffix("]") {
          p = p[0:p.length() - 1].to_owned()
        }
        let q = p.trim().to_owned()
        if q.length() >= 2 && q.has_prefix("\"") && q.has_suffix("\"") {
          out.push(q[1:q.length() - 1].to_owned())
        } else if q.length() > 0 && !q.has_prefix("]") {
          out.push(q)
        }
      }
    }
    None => ()
  }
  out
}
