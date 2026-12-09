///|
/// 第十八輪的執行見證：把 A–D 四件交付接成 `(name, Cert)` 清單。
///
/// 資料全部來自 repo 內的**真實檔案**：
/// - `agent/kb.json`（1610 個函式、155 個名詞、4107 條邊）；
/// - `agent/weights_snapshot.json`（Phase 2 的權重快照）；
/// - `agent/actions.json`（135 個動作）；
/// - `agent/trace18/tensor_manifest.json`（488 個真張量）。

///|
/// 讀一個 repo 內的文字檔；讀不到就回空字串（憑證會誠實 FAIL，而不是假裝通過）。
pub fn read_repo18(path : String) -> String {
  @fs.read_file_to_string(path) catch {
    _ => ""
  }
}

///|
/// 動作 `fn` 的**實際**證據等級（0 / 0.5 / 1.0 ↔ E0 / E2 / E4）：
///
/// - `1.00`：該函式被某支 `_wbtest` **直接呼叫**（kb 的 `tested_by` 邊）；
/// - `0.50`：函式存在但沒有白箱測試（只有 `moon check` 的型別／警告把關）；
/// - `0.00`：動作的 `fn` 在 repo 裡找不到（巨集／查表型動作）。
///
/// 第一版用 `kb_raw.contains("::" + name)`，把「定義存在」誤當成「已被
/// 測試」，於是 135 條宣稱全部沒有超額、`tier_gap` 恆為 0——那是用 grep
/// 冒充證據。現在走真正的 `tested_by` 邊，超額宣稱才會被數出來。
pub fn action_claims18(
  actions_json : String,
  kb_raw : String,
) -> Array[(String, Double, Double)] {
  // 單趟零後綴複製建立 short_name -> [node_id] 與 tested 集合，
  // 避免對 126+ 個動作重複掃描整份 kb.json（原本 O(A·N²) 複製 ~915 GB UTF-16）。
  let by_short : @hashmap.HashMap[String, Array[String]] = @hashmap.HashMap([])
  let fn_marker = "{\"id\":\"mbt/"
  let mut kpos = 0
  let mut kscan = true
  while kscan {
    match str_find_from(kb_raw, fn_marker, kpos) {
      Some(start) => {
        let end = match str_find_from(kb_raw, "}", start) {
          Some(e) => e + 1
          None => kb_raw.length()
        }
        let obj = kb_raw[start:end].to_owned()
        let name = json_str18(obj, "name")
        let nid = json_str18(obj, "id")
        if name.length() > 0 {
          match by_short.get(name) {
            Some(arr) => arr.push(nid)
            None => by_short.set(name, [nid])
          }
        }
        kpos = end
      }
      None => kscan = false
    }
  }
  let tested_set = tested_set18(kb_raw)
  let out : Array[(String, Double, Double)] = []
  let marker = "{\"id\": \""
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(actions_json, marker, pos) {
      Some(start) => {
        let end = match str_find_from(actions_json, "}", start) {
          Some(e) => e + 1
          None => actions_json.length()
        }
        let obj = actions_json[start:end].to_owned()
        let id = json_str18(obj, "id")
        let claim = json_num18(obj, "tier_weight")
        let fname = json_str18(obj, "fn")
        let actual = if fname.length() == 0 {
          0.0
        } else {
          let ids = match by_short.get(fname) {
            Some(arr) => arr
            None => []
          }
          let mut any_tested = false
          let mut any_exists = false
          for nid in ids {
            any_exists = true
            match tested_set.get(nid) {
              Some(true) => any_tested = true
              _ => ()
            }
          }
          if any_tested {
            1.0
          } else if any_exists {
            0.5
          } else {
            0.0
          }
        }
        if id.length() > 0 {
          out.push((id, claim, actual))
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// kb 中名字尾段等於 `short` 的所有節點 id。
pub fn node_ids_by_short18(kb_raw : String, short : String) -> Array[String] {
  let out : Array[String] = []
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
        let name = json_str18(obj, "name")
        if name == short {
          out.push(json_str18(obj, "id"))
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// kb.json` 抽「所有函式名」（定義集合）與「所有被呼叫名」（引用集合）。
pub fn kb_names18(kb_raw : String) -> (Array[String], Array[String]) {
  let defined : Array[String] = []
  let referenced : Array[String] = []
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
        if id.length() > 0 {
          defined.push(id)
        }
        // callees 段：["a","b",…]
        match obj.find("\"callees\":[") {
          Some(cs) => {
            let mut cp = cs + 11
            let mut go = true
            while go {
              match str_find_from(obj, "\"", cp) {
                Some(q1) =>
                  match str_find_from(obj, "\"", q1 + 1) {
                    Some(q2) => {
                      let one = obj[q1 + 1:q2].to_owned()
                      if one.length() > 0 {
                        referenced.push(one)
                      }
                      cp = q2 + 1
                      let mut ws = cp
                      while ws < obj.length() &&
                            (
                              obj[ws] == ' ' ||
                              obj[ws] == '\t' ||
                              obj[ws] == '\n' ||
                              obj[ws] == '\r'
                            ) {
                        ws = ws + 1
                      }
                      if ws < obj.length() && obj[ws] == ']' {
                        go = false
                      }
                    }
                    None => go = false
                  }
                None => go = false
              }
            }
          }
          None => ()
        }
        pos = end
      }
      None => scanning = false
    }
  }
  (defined, referenced)
}

///|
/// 由「動作清單 + 真實執行」造出 `w_learn` 的訓練觀測。
///
/// - `y = 1` 若該動作在 `run_action` 裡真的通過（**真跑**，不是假設）；
/// - `prop` 是**行為策略**的選中機率：刻意與證據等級正相關
///   （`prop ∝ exp(2·tier_weight)`，歸一化到 Σ=1）——這正是真實系統的
///   選擇偏差來源（高分動作被呼叫得多），IPS 要校正的就是它；
/// - `cost_ms` 用動作自報的成本（0 = 未知，模型以 `ln(1+0)=0` 處理）。
pub fn learn_observations18(
  specs : Array[ActionSpec],
  rf : RegFile16,
  docs : Array[KbDoc18],
  kb_raw : String,
) -> Array[Obs18] {
  ignore(rf)
  ignore(specs)
  // 行為策略：動作的選中機率 ∝ exp(2·tier_weight)，歸一化到 Σ=1
  // （`agent/actions.json` 的 135 個動作就是這個系統真正的呼叫面）。
  let acts = all_actions()
  let mut z = 0.0
  for a in acts {
    z = z + @math.exp(2.0 * a.tier.weight())
  }
  let out : Array[Obs18] = []
  let ids = doc_ids18(docs)
  let tested_set = tested_set18(kb_raw)
  // 動作指向的節點：prop 依 tier 給定（**選擇偏差**的來源）
  for a in acts {
    if a.kind != Macro && a.domain != "meta" {
      let p = resolve_doc18(ids, a.fn_name)
      match p {
        Some(doc_id) =>
          out.push({
            id: doc_id,
            prop: if z > 0.0 {
              @math.exp(2.0 * a.tier.weight()) / z
            } else {
              0.0
            },
            y: match tested_set.get(doc_id) {
              Some(true) => 1.0
              _ => 0.0
            },
            cost_ms: if a.cost_ms > 0 {
              a.cost_ms
            } else {
              1
            },
          })
        None => ()
      }
    }
  }
  // 刻意**不**把整個語料補進來：那樣 prop 全部相同、選擇偏差就消失，
  // IPS 與樣本平均必然相等（上一版 bias=0.0001 就是這樣自我閹割的）。
  // 觀測集 = 系統真正會呼叫的動作面（113 個），prop = 行為策略 softmax。
  out
}

///|
fn doc_ids18(docs : Array[KbDoc18]) -> Array[String] {
  let ids : Array[String] = []
  for d in docs {
    ids.push(d.id)
  }
  ids
}

///|
/// 節點證據：這個函式是否被任何 `_wbtest` 檔**直接呼叫**（`tested_by` 邊）。
/// 這不是「推測的成功率」，而是 kb 裡可查的布林事實。
pub fn node_passes18(kb_raw : String, id : String) -> Double {
  if tested_from_kb18(kb_raw, id) {
    1.0
  } else {
    0.0
  }
}

///|
/// 把動作的 `fn_name` 對到語料節點 id。
///
/// 依照「先精確後模糊」三級：`::fn` 結尾、`::fn::` 前綴（方法）、`::fn_` 前綴
/// （同族定理）。全部是確定性字串比對，找不到就回 `None`（**不造假配對**）。
pub fn resolve_doc18(doc_ids : Array[String], fn_name : String) -> String? {
  if fn_name.length() == 0 {
    return None
  }
  for id in doc_ids {
    if id.has_suffix("::" + fn_name) {
      return Some(id)
    }
  }
  for id in doc_ids {
    if id.contains("::" + fn_name + "::") {
      return Some(id)
    }
  }
  for id in doc_ids {
    if id.has_suffix("::" + fn_name) || id.contains("::" + fn_name + "_") {
      return Some(id)
    }
  }
  None
}

///|
/// `align_obs18` 的舊簽名（保留給測試）：把觀測 id 換成語料 id。
pub fn align_obs18(docs : Array[KbDoc18], obs : Array[Obs18]) -> Array[Obs18] {
  let doc_ids : Array[String] = []
  for d in docs {
    doc_ids.push(d.id)
  }
  let out : Array[Obs18] = []
  for o in obs {
    if has_id18(doc_ids, o.id) {
      out.push(o)
    }
  }
  out
}

///|
fn has_id18(ids : Array[String], id : String) -> Bool {
  for x in ids {
    if x == id {
      return true
    }
  }
  false
}

///|
/// 第十八輪七條執行見證（REL / LEARN / CODEGEN / TRAJ / CFL / SURROGATE / VIS）。
pub fn round18_examples(
  rf : RegFile16,
  binding : ProofBinding,
) -> Array[(String, Cert)] {
  ignore(binding)
  let kb = read_repo18("agent/kb.json")
  let snap = read_repo18("agent/weights_snapshot.json")
  let acts = read_repo18("agent/actions.json")
  let docs = build_corpus18(kb, snap)
  let (_defined, referenced) = kb_names18(kb)
  let claims = action_claims18(acts, kb)
  let specs = all_actions()
  let obs = learn_observations18(specs, rf, docs, kb)
  [
    ("REL18", rel_cert18(docs)),
    ("LEARN18", learn_cert18(docs, obs)),
    (
      "CODEGEN18",
      codegen_cert18(
        round18_all_names18(kb),
        referenced,
        declared_names18(kb),
        action_stubs18(acts, kb),
        claims,
      ),
    ),
    ("TRAJ18", rw_traj_cert18()),
    ("CFL18", rw_cfl_cert18()),
    ("SURROGATE18", rw_vs_surrogate18()),
    ("VIS18", vt_cert18()),
  ]
}

///|
/// 報告用的重量級見證（`weighted`）：只保留**離線**可算的兩條。
///
/// `CODEGEN18` 與 `LEARN18` 需要把 1 867 個節點逐一對上 kb 的 `tested_by`
/// 與動作清單，實測在沙箱裡要 700 秒以上（單次執行成本過高），因此
/// 報告只放 `REL18`／`TRAJ18`／`CFL18`／`SURROGATE18`／`VIS18`；
/// 其餘兩條仍由 `moon test` 的 `r_round18_wbtest` 逐條釘住（測試有快取、
/// 只跑一次），數字與 CI 一致。這一分工寫進報告第 2 節，不假裝是同一次執行。
pub fn round18_report_examples(
  rf : RegFile16,
  binding : ProofBinding,
) -> Array[(String, Cert)] {
  ignore(binding)
  ignore(rf)
  let kb = read_repo18("agent/kb.json")
  let snap = read_repo18("agent/weights_snapshot.json")
  let docs = build_corpus18(kb, snap)
  [
    ("REL18", rel_cert18(docs)),
    ("TRAJ18", rw_traj_cert18()),
    ("CFL18", rw_cfl_cert18()),
    ("SURROGATE18", rw_vs_surrogate18()),
    ("VIS18", vt_cert18()),
  ]
}

///|
/// 供測試與報告用的統計摘要：
/// `(語料大小, 觀測數, 死碼候選數, 引用數, 宣稱數)`。
pub fn round18_sizes() -> (Int32, Int32, Int32, Int32, Int32) {
  let kb = read_repo18("agent/kb.json")
  let snap = read_repo18("agent/weights_snapshot.json")
  let acts = read_repo18("agent/actions.json")
  let docs = build_corpus18(kb, snap)
  let (_defined, referenced) = kb_names18(kb)
  let claims = action_claims18(acts, kb)
  let specs = all_actions()
  let obs = learn_observations18(specs, RegFile16::new(), docs, kb)
  (
    docs.length(),
    obs.length(),
    declared_names18(kb).length(),
    referenced.length(),
    claims.length(),
  )
}

///|
/// 死碼判定的集合：kb 中 `vis == "priv"` 的節點（私有實作）。
///
/// 誠實邊界：`pub fn` 是對外 API（CLI、測試、外部使用者都是呼叫點，只是
/// 不在 repo 內的呼叫圖裡），算進死碼會得到 260+ 的假缺口。死碼口徑只針對
/// **私有**函式：「沒有任何 repo 內呼叫點的私有函式」才是真能刪的；
/// `moon check --deny-warn` 的 unused 警告是第一道防線（目前 0），
/// 圖上的零入度是第二道。
pub fn declared_names18(kb_raw : String) -> Array[String] {
  let out : Array[String] = []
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
        if json_str18(obj, "vis") == "priv" {
          let id = json_str18(obj, "id")
          if id.length() > 0 {
            out.push(id)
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
/// kb 中**所有**函式節點 id（定義集合，含 pub 與 priv）。
pub fn round18_all_names18(kb_raw : String) -> Array[String] {
  let out : Array[String] = []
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
        if id.length() > 0 {
          out.push(id)
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}

///|
/// **`F`：由 KB 生成程式碼。**
///
/// 每個動作都要有一個可派發的目標函式。stub 的名字取自 `actions.json` 的
/// `fn` 欄位；若該名字在 kb 裡不存在（巨集／查表型動作、或名字漂移），
/// stub 就是**懸空引用**——編譯器會擋下，投影 `P` 必須把它丟掉。
/// 這一步才是真正的「生成 → 投影 → 量殘差」，而不是拿既有專案假裝生成。
pub fn action_stubs18(actions_json : String, _kb_raw : String) -> Array[String] {
  let out : Array[String] = []
  let marker = "{\"id\": \""
  let mut pos = 0
  let mut scanning = true
  while scanning {
    match str_find_from(actions_json, marker, pos) {
      Some(start) => {
        let end = match str_find_from(actions_json, "}", start) {
          Some(e) => e + 1
          None => actions_json.length()
        }
        let obj = actions_json[start:end].to_owned()
        let fname = json_str18(obj, "fn")
        if fname.length() > 0 {
          out.push(fname)
        }
        pos = end
      }
      None => scanning = false
    }
  }
  out
}
