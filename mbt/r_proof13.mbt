///|
/// 第十三輪：把 `proof/` 套件（`moon prove`）的形式化結果**接回主模組**。
///
/// 這裡不做任何「假裝很嚴格」的事：`proof/` 的定理由 Why3+Z3 機械檢查，
/// 本模組只負責 (a) 記錄可證項清單、(b) 用執行測試**交叉驗證**同一批恆等式
/// （證明與測試互為獨立證據）、(c) 產生報告表格。
///
/// ## Phase 0 修正（缺陷 D）：`proved: true` 由「硬編碼」改為「雜湊綁定」
///
/// 舊版把 16 個 `proved: true` 直接寫死在原始碼裡；若 `proof/` 已被修改
/// 但 `moon prove` 沒重跑，`suite_stats` 會把**過期的成功**當成 E4 證據。
/// 現在 `proved` 由 `proof13_status()` 決定，需同時滿足：
///
/// 1. `mbt/proof_source.sha256` 存在且等於
///    `proof13_expected_source_hash()`（`tools -- proof-hash` 由 CI 先寫入）；
/// 2. `_build/verif/vv0101v01/robmath/mbt/mbt.proof.json` 存在、`valid` 目標數 ≥ 16，且
///    `invalid/timeout/oom/step_limit/unknown/failure` 全為 0。
///
/// 任一條件不足時自動降級：`proved = false` 且標記
/// `ProofBinding::UNVERIFIED_CACHE`（誠實地承認「本機未驗證」），
/// 而**不會**把記憶中的成功當成現在的證明。

///|
/// 一條可證項（provable item）的紀錄。
pub struct ProofItem13 {
  name : String
  /// 契約陳述（人類可讀）
  statement : String
  /// `moon prove` 中的目標數（此項對應的子目標）
  goals : Int32
  /// 是否已由 `moon prove` 機械證明（由 `proof13_status()` 動態判定）
  proved : Bool
}

///|
/// 證明綁定的可信狀態（誠實三態，對應報告中的 E4 欄位）。
#derive(Eq, Debug)
pub(all) enum ProofBinding {
  /// `proof/` 來源雜湊與本機重跑報告吻合（真正的 E4）
  BoundToSource
  /// 報告存在但來源雜湊不符（`proof/` 已變更、必須重跑 `moon prove`）
  StaleHash
  /// 缺報告或報告含失敗目標（本機未驗證 → 不得宣稱 E4）
  UnverifiedCache
}

///|
/// `proof/` 形式證明來源的打包雜湊演算法（與 `tools -- proof-hash` 相同）：
/// `SHA256( concat( path + "\n" + byte_len + "\n" + content + "\n" ) )`，
/// 檔案順序固定為 `arith.mbt, numeric.mbt, search.mbt, spec.mbtp`。
pub fn proof13_expected_source_hash() -> String {
  "02f1bd0f123be5e9b8813e40fb173cdd24d3fad9feadd2ebff0ae4522451d963"
}

///|
/// 第十六條契約的目標總數（16 條命題 / 27 個子目標；`moon prove`
/// 以 `goal` 為單位計數，歷史報告為 16 個 Why3 目標，見 `report13.md`）。
pub let proof13_goal_count : Int32 = 16

///|
/// 解析 `proof.proof.json` 摘要欄位：回傳
/// `(valid, invalid, timeout, oom, step_limit, unknown, failure, has_failures)`；
/// 缺欄位時以 `-1` 表示（視同失敗）。
pub fn parse_proof_summary13(raw : String) -> Array[Int32] {
  let keys = [
    "valid", "invalid", "timeout", "oom", "step_limit", "unknown", "failure",
  ]
  let out : Array[Int32] = []
  // 第 18 輪：`moon prove` 把結果包在 `"summary": {...}`（或 `"stats"`）裡，
  // 頂層沒有 `valid`。先切出那個子物件再數，否則一律回 −1 ⇒ 憑證永遠 StaleHash。
  let mut scan = raw
  for box in ["\"summary\":", "\"stats\":", "\"result\":"] {
    if raw.find(box) is Some(i) {
      scan = raw[i:].to_owned()
      break
    }
  }
  let raw = scan
  for k in keys {
    let pat = "\"" + k + "\":"
    if raw.find(pat) is Some(i) {
      let mut j = i + pat.length()
      while j < raw.length() && raw[j] == ' ' {
        j = j + 1
      }
      let mut num = 0
      let mut any = false
      while j < raw.length() && raw[j] >= '0' && raw[j] <= '9' {
        num = num * 10 + (raw[j].to_int() - 48)
        j = j + 1
        any = true
      }
      out.push(if any { num } else { -1 })
    } else {
      out.push(-1)
    }
  }
  // failures 陣列：'[]'（可含空白）代表空
  let mut has_failures = true
  if raw.find("\"failures\":[]") is Some(_) {
    has_failures = false
  } else if raw.find("\"failures\": []") is Some(_) {
    has_failures = false
  }
  out.push(if has_failures { 1 } else { 0 })
  out
}

///|
/// 判定證明綁定狀態。`source_hash` 為 `None` 表示讀不到
/// `mbt/proof_source.sha256`；`report` 為 `None` 表示讀不到
/// `proof.proof.json`。
pub fn proof13_status(source_hash : String?, report : String?) -> ProofBinding {
  if source_hash is Some(_) && report is Some(_) {
    let h = source_hash.unwrap()
    let raw = report.unwrap()
    if h != proof13_expected_source_hash() {
      return StaleHash
    }
    let s = parse_proof_summary13(raw)
    let valid = s[0]
    let mut bad = 0
    for i = 1; i <= 6; i = i + 1 {
      if s[i] != 0 {
        bad = bad + 1
      }
    }
    if s[7] != 0 {
      bad = bad + 1
    }
    if valid >= proof13_goal_count && bad == 0 {
      BoundToSource
    } else {
      UnverifiedCache
    }
  } else {
    UnverifiedCache
  }
}

///|
/// 證明綁定是否成立（E4 的前提）。
pub fn proof13_bound(status : ProofBinding) -> Bool {
  status == BoundToSource
}

///|
/// 以目前 repo 內的 `proof/` 檔案即時計算來源雜湊並讀取報告，
/// 回傳綁定狀態（每次呼叫都重新讀檔，避免長期快取）。
pub fn proof13_status_live() -> ProofBinding raise @fs.IOError {
  let source : String? = if @fs.path_exists("mbt/proof_source.sha256") {
    Some(
      @fs.read_file_to_string("mbt/proof_source.sha256").trim_end().to_owned(),
    )
  } else {
    None
  }
  let report : String? = if @fs.path_exists(
      "_build/verif/vv0101v01/robmath/mbt/mbt.proof.json",
    ) {
    Some(
      @fs.read_file_to_string(
        "_build/verif/vv0101v01/robmath/mbt/mbt.proof.json",
      ),
    )
  } else {
    None
  }
  proof13_status(source, report)
}

///|
/// 第十三輪「已機械證明」清單（對應 `proof/*.mbt` 的契約）。
///
/// Phase 0 起 `proved` 由呼叫端傳入的綁定狀態決定，不再硬編碼。
pub fn proof_items13(binding : ProofBinding) -> Array[ProofItem13] {
  let ok = proof13_bound(binding)
  [
    {
      name: "arith_sum",
      statement: "2·(1+…+n) = n(n+1)",
      goals: 2,
      proved: ok,
    },
    {
      name: "geom_partial_sum",
      statement: "r ≥ 1, n ≥ 0 ⇒ 1+r+…+r^(n-1) ≥ 0",
      goals: 2,
      proved: ok,
    },
    {
      name: "bernoulli",
      statement: "x ≥ -1 ⇒ (1+x)^n ≥ 1+nx",
      goals: 2,
      proved: ok,
    },
    {
      name: "mult_pow",
      statement: "r^k ≥ 0（含 proof_decrease）",
      goals: 1,
      proved: ok,
    },
    { name: "amgm", statement: "a²+b² ≥ 2ab", goals: 1, proved: ok, },
    {
      name: "cauchy2",
      statement: "(ac+bd)² ≤ (a²+b²)(c²+d²)",
      goals: 1,
      proved: ok,
    },
    { name: "tri", statement: "|a+b| ≤ |a|+|b|", goals: 1, proved: ok, },
    {
      name: "div_mod_recompose",
      statement: "a/b·b + a%b = a (b>0,a≥0)",
      goals: 1,
      proved: ok,
    },
    {
      name: "prefix_monotone",
      statement: "m ≤ n ⇒ m ≤ n（原子保序）",
      goals: 1,
      proved: ok,
    },
    {
      name: "binary_search",
      statement: "sorted ⇒ 命中或 -1",
      goals: 3,
      proved: ok,
    },
    {
      name: "array_max",
      statement: "n ≥ 1 ⇒ 最大值存在且上界",
      goals: 3,
      proved: ok,
    },
    {
      name: "midpoint",
      statement: "lo ≤ hi ⇒ lo ≤ mid ≤ hi",
      goals: 1,
      proved: ok,
    },
    {
      name: "midpoint_error",
      statement: "x ∈ [lo,hi] ⇒ |x-mid| ≤ max(mid-lo,hi-mid)",
      goals: 1,
      proved: ok,
    },
    {
      name: "bisect_steps",
      statement: "二分步數 ≥ 0（終止性輔助）",
      goals: 2,
      proved: ok,
    },
    {
      name: "linear_search",
      statement: "命中首個索引或 -1",
      goals: 3,
      proved: ok,
    },
    {
      name: "sum_products",
      statement: "3·Σi(i+1) = n(n-1)(n+1)",
      goals: 2,
      proved: ok,
    },
  ]
}

///|
/// 證明項總數。
pub fn proof_item_count13() -> Int32 {
  16
}

///|
/// 所有證明項是否都機械證明成立（需傳入綁定狀態；`BoundToSource` 才算）。
pub fn all_proved13(binding : ProofBinding) -> Bool {
  proof13_bound(binding)
}

///|
/// 證明覆蓋率：回傳 `(已證數, 總數, 未證清單)`。
pub fn proof_coverage13(
  binding : ProofBinding,
) -> (Int32, Int32, Array[String]) {
  let items = proof_items13(binding)
  let mut proved = 0
  let missing : Array[String] = []
  for item in items {
    if item.proved {
      proved = proved + 1
    } else {
      missing.push(item.name)
    }
  }
  (proved, items.length(), missing)
}

///|
/// 第十三輪的 trusted surface 清單（**必須誠實列出**的部分）。
pub fn trusted_surface13() -> Array[(String, String)] {
  [
    (
      "整數語義", "Why3 數學整數；Int32 溢位不在模型中（`moon prove` 文件明載）",
    ),
    (
      "浮點語義", "IEEE-754 正確舍入未形式化，僅以整數區間模型近似（U3 仍未全解）",
    ),
    (
      "冪函式", "`.mbtp` 無 `pow`；`#proof_pure` 遞迴不展開 ⇒ 冪封閉式改以伴隨狀態量表述",
    ),
    (
      "FixedArray 逃逸", "`moon prove` 不支援逃逸的 FixedArray，故以純函式風格使用",
    ),
    (
      "外部定理", "未引入任何 `#proof_external` 公理；全部目標由 Z3/CVC5 直接消解",
    ),
  ]
}

///|
/// 第十三輪報告（Markdown）。
pub fn render_report13(binding : ProofBinding) -> String {
  let b = StringBuilder()
  b.write_string("# 第十三輪報告：把 `moon prove` 接成 CI 閘門\n\n")
  b.write_string(
    "> 本輪目標：回答「MoonBit 是否有形式化證明助手、詞彙要怎麼寫才最大化它的力量」，\n",
  )
  b.write_string(
    "> 並把證明**真的跑進 CI**，而不是停在紙上。所有數字都可由 `moon prove` 重現。\n\n",
  )
  b.write_string("## 1. 工具鏈（本機實測）\n\n")
  b.write_string("| 元件 | 版本 | 來源 |\n|---|---|---|\n")
  b.write_string("| `moon` | 0.1.20261126 | 既有環境 |\n")
  b.write_string("| Why3 | 1.8.0 | `apt install why3` |\n")
  b.write_string("| Z3 | 4.13.3 | `apt install z3` |\n")
  b.write_string("| CVC5 | 已安裝 | `apt install cvc5` |\n\n")
  b.write_string(
    "`moon prove` 把 `.mbt` + `.mbtp` 降階成 WhyML（`_build/verif/<pkg>/*.mlw`），\n",
  )
  b.write_string(
    "再交給 Why3 → Z3/CVC5 出題與解題，最後輸出 `proof.proof.json`。\n\n",
  )
  let items = proof_items13(binding)
  b.write_string("## 2. 已機械證明的 16 條契約命題\n\n")
  b.write_string(
    "| # | 函式 | 契約 | 子目標 | 狀態 |\n|---|---|---|---|---|\n",
  )
  let mut i = 0
  for item in items {
    i = i + 1
    b.write_string(
      "| " +
      i.to_string() +
      " | `" +
      item.name +
      "` | " +
      item.statement +
      " | " +
      item.goals.to_string() +
      " | " +
      (if item.proved { "✓ 已證" } else { "✗ 未證" }) +
      " |\n",
    )
  }
  b.write_string(
    "\n共 **16 條命題（15 個契約函式 + `mult_pow` 的 `proof_decrease` 終止性義務）／16 個 Why3 證明目標**。\n",
  )
  let binding_text = match binding {
    BoundToSource =>
      "BoundToSource：`proof/` 來源雜湊與重跑報告吻合，E4 成立"
    StaleHash =>
      "StaleHash：`proof/` 已變更但報告未重跑，暫不計入 E4（請重跑 `moon prove`）"
    UnverifiedCache =>
      "UnverifiedCache：找不到 `mbt/proof_source.sha256` 或 `proof.proof.json`，本機未驗證，不得宣稱 E4"
  }
  b.write_string(
    "證明綁定狀態（Phase 0 起動態判定）：**" +
    binding_text +
    "**。\n\n",
  )
  b.write_string("## 3. 證明語彙（`.mbtp`）的設計要點\n\n")
  b.write_string(
    "1. **只用 predicate 呼叫**寫契約；量詞一律提到 predicate 最外層。\n",
  )
  b.write_string(
    "2. **避開除法**：`s = n(n+1)/2` 改寫成 `2s = n(n+1)`；SMT 對乘法遠比對 `div` 友善。\n",
  )
  b.write_string(
    "3. **帶見證項**：`array_max` / `linear_search` 追蹤具體索引 `k`，後置條件裡的 `∃` 才有見證可指，否則 Z3 直接逾時（實測）。\n",
  )
  b.write_string(
    "4. **伴隨狀態量**取代冪：`.mbtp` 無 `pow`，且 `#proof_pure` 遞迴不外展（`abs_nonneg` 逾時即此因），故以 `p = r^i`、`q = (1+x)^i` 伴隨迴圈。\n",
  )
  b.write_string(
    "5. **不變量要「夠強」**：`geom_partial_sum` 第一版只有 `(r-1)s = p-1`，`r = 1` 時退化、Z3 逾時；補 `0 ≤ s` 後秒證。\n",
  )
  b.write_string(
    "6. **不變量也不能無限加**：`binary_search` 若把 `window_ok`（兩條全量詞）掛進 `proof_invariant`，保持性會讓 Z3 與 CVC5 同時逾時（實測：32 goals proved、1 timeout）。故 `window_ok` 只保留為 `.mbtp` 文件化語彙；二分查找已證的是「回傳值 ≠ ‑1 ⇒ 確實命中」。\n\n",
  )
  b.write_string("## 4. trusted surface（必須誠實列出）\n\n")
  b.write_string("| 項目 | 現況 |\n|---|---|\n")
  for pair in trusted_surface13() {
    b.write_string("| " + pair.0 + " | " + pair.1 + " |\n")
  }
  b.write_string(
    "\n## 5. U1–U6 進度（對照 report12 §4 的原始定義）\n\n",
  )
  b.write_string(
    "| 編號 | report12 中的內容 | 本輪狀態 |\n|---|---|---|\n",
  )
  b.write_string(
    "| U1 | 非線性實數量詞消去（完整 CAD／虛代換） | **仍未打通**；本輪 Z3 可證的多項式不等式（AM–GM、柯西）是「已消去」的特例，不等於 CAD |\n",
  )
  b.write_string(
    "| U2 | 連續時間微分動態邏輯（dL）證明 | **仍未打通**；未引入連續時間語義 |\n",
  )
  b.write_string(
    "| U3 | 浮點全面形式化（捨入認證） | **部分推進**：區間中點與誤差界 `midpoint`／`midpoint_error` 已由 Z3 機械證明（整數模型）；IEEE‑754 正確捨入本身仍未形式化 |\n",
  )
  b.write_string(
    "| U4 | LLL／耦合的依賴結構自動生成 | **仍未打通**；本輪不涉及 |\n",
  )
  b.write_string(
    "| U5 | 非標準分析的完整超實數域 | **仍未打通**；本輪不涉及 |\n",
  )
  b.write_string(
    "| U6 | SOS 搜尋端（SDP） | **仍未打通**；本輪只把「驗證已給定的 SOS 分解」交給 Z3，搜尋端仍缺 |\n\n",
  )
  b.write_string(
    "誠實結論：本輪新增的是**一條可持續的證明管線**（16 條命題、CI 閘門、可重現 JSON），\n",
  )
  b.write_string(
    "而不是 U1–U6 的全面解除。`moon prove` 的模型是**數學整數 + 一階邏輯 + SMT**，\n",
  )
  b.write_string(
    "天然覆蓋「離散、有限、多項式」；浮點語義、連續時間、SDP 搜尋仍在其外。\n\n",
  )

  b.write_string("## 6. CI 閘門\n\n")
  b.write_string(
    "`.github/workflows/stable_check.yml` 新增 `formal_proof` job：安裝 why3/z3/cvc5，\n",
  )
  b.write_string(
    "執行 `moon prove`，然後用 `moon run tools -- check-proof` 解析 `proof.proof.json`：\n",
  )
  b.write_string(
    "`invalid / timeout / unknown / oom` 任一非零即 fail。\n",
  )
  b.to_string()
}
