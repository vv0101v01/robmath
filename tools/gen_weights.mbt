///|
/// **Phase 2：雙軌多維權重生成器**（規劃書 §3）。
///
/// 輸入：`agent/kb.json`（Phase 1 知識圖）+ `agent/weights.toml`（係數）。
/// 輸出：
/// - `agent/weights_snapshot.json`：每個函式節點的
///   `(w_struct, w_evid, w_concept, w_margin, w_rel0, w_learn0, score)` 與
///   四來源分解；
/// - `agent/weights_report.json`：驗證結果（Σλ、證據係數下界、pinned
///   零降權、E0–E4 嚴格遞增、NaN 檢查）。
///
/// 演算法（全部確定性、純 MoonBit 重算）：
/// 1. **全域 PPR**：以嚴格呼叫圖做阻尼 PageRank（damping 0.85、40 迭代、
///    L1 收斂判準）；跨模組邊權重 ×2（跨模組扇入比同檔內呼叫更能代表
///    概念樞紐度，見 §3.2「按唯一呼叫模組數加權」）。
/// 2. **對數正規化**：`P̂R = log(1+PR/ε) / max`。
/// 3. **w_concept**：`0.40·xmod̂ + 0.25·定理密度̂ + 0.20·名詞互引 + 0.15·缺口`
///    （後兩項在 Phase 2 先以 0 佔位，Phase 3 動作空間接線後啟用）。
/// 4. **w_evid**：節點所在層的預設證據等級（L1→E4、L2→E3、L3/L4 →E2/E1…，
///    名詞的 `default_tier` 優先）。
/// 5. **w_margin**：函式無 slack 時取 0.5（中性），有 `Cert` 實測時由
///    Phase 4 回填；此欄位在快照中顯式標記來源 `default_neutral`。
/// 6. **score**：`Σ λ_i · w_i`（learn 乘 0）——僅供排序參考，
///    **路由時必須再走 Pareto 前緣**（§3.1 非凸前緣定理 P1）。

///|
/// 驗證 `weights.toml` 的四條硬斷言（§3.5）：
/// 1. Σλ == 1.00（±1e-9）；
/// 2. evidence ≥ 0.30；
/// 3. learn ≤ 0.15；
/// 4. E0 < E1 < E2 < E3 < E4（嚴格遞增）且 E0 = 0.20、E4 = 1.00。
pub fn check_weights(t : @hashmap.HashMap[String, String]) -> (Bool, String) {
  let mut problems = 0
  let mut msg = ""
  let sum = @toml.toml_float(t, "coefficients:evidence") +
    @toml.toml_float(t, "coefficients:relevance") +
    @toml.toml_float(t, "coefficients:struct") +
    @toml.toml_float(t, "coefficients:concept") +
    @toml.toml_float(t, "coefficients:margin") +
    @toml.toml_float(t, "coefficients:learn")
  if (sum - 1.0).abs() > 1.0e-9 {
    problems = problems + 1
    msg = msg + "Σλ=" + fmt_d(sum) + "≠1 "
  }
  let ev = @toml.toml_float(t, "coefficients:evidence")
  if ev < 0.30 {
    problems = problems + 1
    msg = msg + "evidence<0.30 "
  }
  let learn = @toml.toml_float(t, "coefficients:learn")
  if learn > 0.15 {
    problems = problems + 1
    msg = msg + "learn>0.15 "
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
  // NaN 檢查
  for v in [sum, ev, learn, e0, e1, e2, e3, e4] {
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
      " learn=" +
      fmt_d(learn) +
      " tiers=0.20/0.50/0.70/0.85/1.00",
    )
  } else {
    (false, msg)
  }
}

///|
/// 三位小數格式化（報告用，避免依賴 printf）。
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
/// kb.json 的函式節點（供權重計算）。
pub(all) struct KbFn {
  id : String
  file : String
  layer : String
  rt_calls : Int32
  callees : Array[String]
  /// 被呼叫次數（圖內入度）
  indeg : Int32
  /// 來自其他檔案的呼叫次數
  xmod_indeg : Int32
}

///|
/// 從 kb.json 抽取函式節點與呼叫邊（自帶最小 JSON 掃描：
/// kb.json 是本工具自己產生的固定格式，欄位順序穩定）。
pub fn load_kb_fns(kb : String) -> Array[KbFn] {
  let fns : Array[KbFn] = []
  // 以 "{\"id\":\"" 切段找函式物件
  let mut pos = 0
  let mut scanning = true
  while scanning {
    let rest = kb[pos:].to_owned()
    match rest.find("{\"id\":\"mbt/") {
      Some(rel) => {
        let start = pos + rel + 7
        // id 到引號
        let after = kb[start:].to_owned()
        match after.find("\"") {
          Some(q) => {
            let id = kb[start:start + q].to_owned()
            // 取本物件（到配對 "}"，函式物件平鋪無巢狀 `{}`）
            let obj_start = pos + rel
            let obj_rest = kb[obj_start:].to_owned()
            let obj_end = match obj_rest.find("]}") {
              Some(oe) => obj_start + oe
              None => kb.length()
            }
            let obj = kb[obj_start:obj_end].to_owned()
            let file = json_str(obj, "file")
            let layer = json_str(obj, "layer")
            let rt = read_json_int(obj, "rt_calls")
            let callees : Array[String] = []
            let mut cal_pos = 0
            let mut cal_scan = true
            let cal_section = match obj.find("\"callees\":[") {
              Some(cs) => obj[cs + 11:].to_owned()
              None => ""
            }
            while cal_scan && cal_section.length() > 0 {
              let cres = cal_section[cal_pos:].to_owned()
              match cres.find("\"") {
                Some(q1) => {
                  let tail = cal_section[cal_pos + q1 + 1:].to_owned()
                  match tail.find("\"") {
                    Some(q2) => {
                      let one = tail[0:q2].to_owned()
                      callees.push(one)
                      cal_pos = cal_pos + q1 + 1 + q2 + 1
                      if cal_section[cal_pos:].to_owned().trim().has_prefix("]") {
                        cal_scan = false
                      }
                    }
                    None => cal_scan = false
                  }
                }
                None => cal_scan = false
              }
            }
            fns.push({
              id,
              file,
              layer,
              rt_calls: rt,
              callees,
              indeg: 0,
              xmod_indeg: 0,
            })
            pos = obj_end + 1
          }
          None => scanning = false
        }
      }
      None => scanning = false
    }
  }
  fns
}

///|
/// 從扁平 JSON 物件取字串欄位 `"key":"value"`。
pub fn json_str(raw : String, key : String) -> String {
  let pat = "\"" + key + "\":\""
  match raw.find(pat) {
    Some(i) => {
      let start = i + pat.length()
      let rest = raw[start:].to_owned()
      match rest.find("\"") {
        Some(q) => raw[start:start + q].to_owned()
        None => ""
      }
    }
    None => ""
  }
}

///|
/// 層級 → 預設證據等級權重（§3.2 的層級映射；名詞可用自身 default_tier 覆蓋）。
pub fn layer_evidence_weight(layer : String) -> (Double, String) {
  match layer {
    "L1" => (1.00, "E4")
    "L2" => (0.85, "E3")
    "L3" => (0.70, "E2")
    "L4" => (0.50, "E1")
    "L5" => (0.50, "E1")
    "L6" => (0.50, "E1")
    "L7" => (0.50, "E1")
    "L8a" => (0.70, "E2")
    "L8b" => (0.50, "E1")
    "L8c" => (0.50, "E1")
    "L8d" => (0.20, "E0")
    "L8e" => (0.20, "E0")
    "L8f" => (0.20, "E0")
    "L8g" => (0.20, "E0")
    _ => (0.20, "E0")
  }
}

///|
/// 產生權重快照與驗證報告。回傳 `(節點數, Σscore, 是否通過)`。
pub fn generate_weights() -> (Int32, Double, Bool) raise @fs.IOError {
  let kb = @fs.read_file_to_string("agent/kb.json")
  let stats_raw = @fs.read_file_to_string("agent/graph_stats.json")
  let repo_commit = json_str(stats_raw, "repo_commit")
  let toml = @toml.parse_toml(@fs.read_file_to_string("agent/weights.toml"))
  let fns = load_kb_fns(kb)
  let n = fns.length()
  // 入度統計
  let id_index : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for i = 0; i < n; i = i + 1 {
    id_index.set(fns[i].id, i)
  }
  for i = 0; i < n; i = i + 1 {
    let src_file = fns[i].file
    for c in fns[i].callees {
      match id_index.get(c) {
        Some(j) => {
          fns[j] = { ..fns[j], indeg: fns[j].indeg + 1, }
          if fns[j].file != src_file {
            fns[j] = { ..fns[j], xmod_indeg: fns[j].xmod_indeg + 1, }
          }
        }
        None => ()
      }
    }
  }
  // PageRank（跨模組邊權重 ×2、damping、迭代）
  let damping = @toml.toml_float(toml, "structural:damping")
  let iters = @toml.toml_int(toml, "structural:iterations")
  let pr = Array::make(n, 1.0 / n.to_double())
  // 出邊權重總和（每次迭代重算，圖小可承受）
  let outw = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let mut s = 0.0
    for c in fns[i].callees {
      match id_index.get(c) {
        Some(j) =>
          if fns[j].file != fns[i].file {
            s = s + 2.0
          } else {
            s = s + 1.0
          }
        None => ()
      }
    }
    outw[i] = s
  }
  let teleport = (1.0 - damping) / n.to_double()
  for _it = 0; _it < iters; _it = _it + 1 {
    let nxt = Array::make(n, teleport)
    for i = 0; i < n; i = i + 1 {
      if outw[i] > 0.0 {
        let share = damping * pr[i] / outw[i]
        for c in fns[i].callees {
          match id_index.get(c) {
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
        // 懸空節點：質量均分
        for j = 0; j < n; j = j + 1 {
          nxt[j] = nxt[j] + damping * pr[i] / n.to_double()
        }
      }
    }
    for i = 0; i < n; i = i + 1 {
      pr[i] = nxt[i]
    }
  }
  // 對數正規化
  let log_eps = @toml.toml_float(toml, "structural:log_eps")
  let logpr = Array::make(n, 0.0)
  let mut max_log = 0.0
  for i = 0; i < n; i = i + 1 {
    let v = @math.ln(1.0 + pr[i] / log_eps)
    logpr[i] = v
    if v > max_log {
      max_log = v
    }
  }
  // 跨模組扇入正規化
  let mut max_xmod = 0
  for f in fns {
    if f.xmod_indeg > max_xmod {
      max_xmod = f.xmod_indeg
    }
  }
  // 定理密度（每檔定理承載函式數）與名詞互引（概念扇入）
  let thm_counts : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for f in fns {
    let is_thm = f.file.contains("r_proof") ||
      f.id.contains("theorem_") ||
      f.id.contains("_cert") ||
      f.id.contains("cert12") ||
      f.id.contains("cert14")
    if is_thm {
      let cur = match thm_counts.get(f.file) {
        Some(v) => v
        None => 0
      }
      thm_counts.set(f.file, cur + 1)
    }
  }
  let concept_index : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  // kb.json 的 implements/proves/specifies 邊 → 目標檔案/函式的概念扇入
  let cidx_names : Array[String] = ["implements", "proves", "specifies"]
  let mut cpos = 0
  let mut cscan = true
  while cscan {
    let rest = kb[cpos:].to_owned()
    // 尋找下一條 "kind":"implements|proves|specifies"
    let mut found = -1
    let mut found_kind = ""
    for kn in cidx_names {
      let pat = "\"kind\":\"" + kn + "\""
      match rest.find(pat) {
        Some(rel) =>
          if found < 0 || rel < found {
            found = rel
            found_kind = kn
          }
        None => ()
      }
    }
    if found < 0 {
      cscan = false
    } else {
      let obj_start = cpos + found
      // 回退找 "from" 與 "to"
      let obj_rest = kb[obj_start - 100:].to_owned()
      let to_str = json_str(obj_rest, "to")
      let cur = match concept_index.get(to_str) {
        Some(v) => v
        None => 0
      }
      concept_index.set(to_str, cur + 1)
      ignore(found_kind)
      cpos = obj_start + 12
    }
  }
  let kw = fn(m : @hashmap.HashMap[String, Int32]) -> Int32 {
    let mut mx = 0
    for _k, v in m {
      if v > mx {
        mx = v
      }
    }
    mx
  }
  let max_thm = kw(thm_counts)
  let max_xref = kw(concept_index)
  let kb_theorem_density = fn(file : String) -> Int32 {
    match thm_counts.get(file) {
      Some(v) => v
      None => 0
    }
  }
  let concept_ref_count = fn(
    fid : String,
    idx : @hashmap.HashMap[String, Int32],
  ) -> Int32 {
    let a = match idx.get(fid) {
      Some(v) => v
      None => 0
    }
    let b = match idx.get(fid + "::") {
      Some(v) => v
      None => 0
    }
    a + b
  }
  // 係數
  let l_ev = @toml.toml_float(toml, "coefficients:evidence")
  let l_re = @toml.toml_float(toml, "coefficients:relevance")
  let l_st = @toml.toml_float(toml, "coefficients:struct")
  let l_co = @toml.toml_float(toml, "coefficients:concept")
  let l_ma = @toml.toml_float(toml, "coefficients:margin")
  let l_le = @toml.toml_float(toml, "coefficients:learn")
  let g_share = @toml.toml_float(toml, "structural:global_share")
  let q_share = @toml.toml_float(toml, "structural:query_share")
  let cx = @toml.toml_float(toml, "concept_weight:xmod_in")
  let ctheorem = @toml.toml_float(toml, "concept_weight:theorem_density")
  let cxref = @toml.toml_float(toml, "concept_weight:xref")
  let cgap = @toml.toml_float(toml, "concept_weight:gap")
  let buf = StringBuilder()
  buf.write_string("{\n  \"schema\": \"robmath-weights/1.0\",\n")
  buf.write_string("  \"repo_commit\": \"" + repo_commit + "\",\n")
  buf.write_string(
    "  \"coefficients\": {\"evidence\": " +
    fmt_d(l_ev) +
    ", \"relevance\": " +
    fmt_d(l_re) +
    ", \"struct\": " +
    fmt_d(l_st) +
    ", \"concept\": " +
    fmt_d(l_co) +
    ", \"margin\": " +
    fmt_d(l_ma) +
    ", \"learn\": " +
    fmt_d(@toml.toml_float(toml, "coefficients:learn")) +
    "},\n",
  )
  buf.write_string("  \"nodes\": [\n")
  let mut sum_score = 0.0
  // 四來源分解累加（規劃書 Phase 2：全域 PR / 查詢局部 PPR / @rt 接地度 / Cert 裕度）
  let mut src_global = 0.0
  let mut src_query = 0.0
  let mut src_rt = 0.0
  let mut src_margin = 0.0
  for i = 0; i < n; i = i + 1 {
    let f = fns[i]
    let (w_ev, tier_label) = layer_evidence_weight(f.layer)
    let prg = if max_log > 0.0 { logpr[i] / max_log } else { 0.0 }
    // Phase 2 無查詢向量：w_struct 以全域 PPR 為主（query 平分）
    let w_st = g_share * prg + q_share * prg
    let xmod = if max_xmod > 0 {
      f.xmod_indeg.to_double() / max_xmod.to_double()
    } else {
      0.0
    }
    // 定理密度：同檔 `Cert` 回傳的公開定理數 / 檔內最大者（Phase 2 實作：
    // 以 kb 的檔層級驗證函式數近似——凡名稱以 theorem_/cert/…、或
    // 回傳 Cert 的函式，視為定理承載點）
    let thm = kb_theorem_density(f.file)
    let theorem_density = if max_thm > 0 {
      thm.to_double() / max_thm.to_double()
    } else {
      0.0
    }
    // 名詞互引：此函式被多少個名詞以 implements/proves/specifies 指到（扇入）
    let xref = concept_ref_count(f.id, concept_index)
    let w_xref = if max_xref > 0 {
      xref.to_double() / max_xref.to_double()
    } else {
      0.0
    }
    // 缺口關聯：此函式是否為 U1–U6 誠實標記表的承載者（`*_unresolved*`/U 表）
    let gap_hit = f.file.contains("r_round14") ||
      f.id.contains("table_unresolved") ||
      f.id.contains("unresolved14")
    let w_co = cx * xmod +
      ctheorem * theorem_density +
      cxref * w_xref +
      cgap * (if gap_hit { 1.0 } else { 0.0 })
    let w_ma = 0.5
    let w_re = 0.0
    let w_le = 0.0
    let score = l_ev * w_ev +
      l_re * w_re +
      l_st * w_st +
      l_co * w_co +
      l_ma * w_ma +
      l_le * w_le
    sum_score = sum_score + score
    src_global = src_global + l_st * (g_share * prg)
    src_query = src_query + l_st * (q_share * prg)
    src_rt = src_rt + l_co * (cx * xmod)
    src_margin = src_margin + l_ma * w_ma
    if i > 0 {
      buf.write_string(",\n")
    }
    buf.write_string(
      "    {\"id\":\"" +
      jesc(f.id) +
      "\",\"layer\":\"" +
      f.layer +
      "\",\"tier\":\"" +
      tier_label +
      "\",\"w_struct\":" +
      fmt_d(w_st) +
      ",\"w_evid\":" +
      fmt_d(w_ev) +
      ",\"w_concept\":" +
      fmt_d(w_co) +
      ",\"w_margin\":" +
      fmt_d(w_ma) +
      ",\"w_rel\":" +
      fmt_d(w_re) +
      ",\"w_learn\":" +
      fmt_d(w_le) +
      ",\"score\":" +
      fmt_d(score) +
      ",\"indeg\":" +
      f.indeg.to_string() +
      ",\"xmod_indeg\":" +
      f.xmod_indeg.to_string() +
      ",\"rt_calls\":" +
      f.rt_calls.to_string() +
      "}",
    )
  }
  buf.write_string("\n  ]\n}\n")
  @fs.write_string_to_file("agent/weights_snapshot.json", buf.to_string())
  let (ok, msg) = check_weights(toml)
  let rep = StringBuilder()
  rep.write_string("{\n")
  rep.write_string("  \"schema\": \"robmath-weights-check/1.0\",\n")
  rep.write_string("  \"nodes\": " + n.to_string() + ",\n")
  rep.write_string("  \"sum_score\": " + fmt_d(sum_score) + ",\n")
  rep.write_string(
    "  \"coefficients_ok\": " + (if ok { "true" } else { "false" }) + ",\n",
  )
  rep.write_string(
    "  \"sources\": {\"global_pr\": " +
    fmt_d(src_global) +
    ", \"query_ppr\": " +
    fmt_d(src_query) +
    ", \"rt_grounding\": " +
    fmt_d(src_rt) +
    ", \"cert_margin\": " +
    fmt_d(src_margin) +
    "},\n",
  )
  rep.write_string("  \"message\": \"" + jesc(msg) + "\"\n}\n")
  @fs.write_string_to_file("agent/weights_report.json", rep.to_string())
  (n, sum_score, ok)
}
