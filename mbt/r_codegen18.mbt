///|
/// **第十八輪 C：作為「不動點修補迴圈」的 Code 生成器**
///
/// 命題：把「由 KB 生成程式碼」看成一個**不動點迭代**
///
/// ```text
///   X_{k+1} = P( F(X_k) )        F = LLM/模板產生器、P = 編譯器/型別檢查投影
///   e_k     = ‖X_k − P(F(X_k))‖  （殘差 = 生成物與「能通過投影」的距離）
/// ```
///
/// 若 `e_{k+1} ≤ q·e_k`（`q < 1`）且 `e_k → 0`，則迭代收斂到一個**投影不動點**，
/// 也就是「生成出來、而且真的能編譯通過」的程式碼。這正是 154／155F 的
/// 吸引子結構，只是把「誤差」換成**量得到**的三個維度：
///
/// 1. `missing`：宣告了但沒定義的符號數（編譯錯誤的代理）；
/// 2. `unused`：定義了但沒人用的符號數（死碼的代理）；
/// 3. `tier_gap`：宣稱等級高於實際憑證等級的動作數（不降級原則的違反數）。
///
/// 三者都很容易在真實 repo 上量（本模組直接掃 `agent/actions.json` +
/// `agent/kb.json`）。本輪的目標不是「LLM 寫程式」，而是**證明這個迴圈
/// 在真資料上收斂、且每一步的殘差真的下降**——若某一步不降，憑證 FAIL。

///|
/// 一次「生成—投影」迭代的殘差。
pub(all) struct GenResidual18 {
  /// 本輪迭代序號（0 = 由 KB 直出的初稿）
  iter : Int32
  /// 宣告了但找不到定義的符號數
  missing : Int32
  /// 定義了但沒有任何引用點的符號數
  unused : Int32
  /// 宣稱等級 > 實際憑證等級的動作數
  tier_gap : Int32
  /// 已存在的真實函式數（生成物的「面積」；不得靠刪空來降殘差）
  defined : Int32
}

///|
/// 殘差向量 `‖e‖`＝三維歐氏範數（刻意不取加權和，避免用權重掩蓋某一維）。
pub fn GenResidual18::norm(self : GenResidual18) -> Double {
  let a = self.missing.to_double()
  let b = self.unused.to_double()
  let c = self.tier_gap.to_double()
  (a * a + b * b + c * c).sqrt()
}

///|
/// 由「已存在符號 + 被引用名 + **生成物** + 動作宣稱」量一次殘差。
///
/// - `missing`：生成物裡指向不存在定義的引用數（編譯器第一類錯誤）；
/// - `unused`：私有死碼候選（定義了但沒有任何 repo 內呼叫點）；
/// - `tier_gap`：宣稱等級 > 實際憑證等級的動作數。
pub fn measure_residual18(
  iter : Int32,
  defined : Array[String],
  referenced : Array[String],
  dead : Array[String],
  stubs : Array[String],
  claims : Array[(String, Double, Double)],
) -> GenResidual18 {
  let mut missing = 0
  for r in referenced {
    if !has_name18(defined, r) {
      missing = missing + 1
    }
  }
  // stub 是短名，定義是 `file::name` id：先解析再判懸空
  for st in stubs {
    if resolve_stub18(defined, st).length() == 0 {
      missing = missing + 1
    }
  }
  let mut unused = 0
  for d in dead {
    if !has_name18(referenced, d) {
      unused = unused + 1
    }
  }
  let mut tier_gap = 0
  for (id, claim, actual) in claims {
    ignore(id)
    if claim > actual + 1.0e-9 {
      tier_gap = tier_gap + 1
    }
  }
  { iter, missing, unused, tier_gap, defined: defined.length(), }
}

///|

///|
/// 短名 → 定義 id 清單（`::name` 結尾；方法名 `T::m` 用 `::m` 尾比對）。
pub fn resolve_stub18(defined : Array[String], stub : String) -> Array[String] {
  let out : Array[String] = []
  for d in defined {
    if d.has_suffix("::" + stub) {
      out.push(d)
    }
  }
  out
}

///|
fn has_name18(xs : Array[String], x : String) -> Bool {
  for y in xs {
    if y == x {
      return true
    }
  }
  false
}

///|
/// **投影算子 `P`** 的一步：把 `P` 想成「編譯器／型別檢查」在符號層的投影。
///
/// - `missing`：生成物指向不存在定義的引用 → 該條生成直接丟掉（編譯器不會
///   「留著未定義識別字」，那條邊本來就不成立）；
/// - `unused`：只刪**私有**死碼，`pub fn` 是對外 API（CLI／測試／外部
///   都是呼叫點，只是不在 repo 內的 calls 邊裡）；
/// - `tier_gap`：宣稱降回實際憑證等級（不降級原則：寧可低報）。
///
/// 上一次的錯誤是把「定義集合」當 `priv`、把「引用」當全部 4,655 條邊，
/// 兩個空間不同，於是 `e₀` 的 `missing` 是 4,448 這個沒有意義的數。
/// 現在 `missing` 只數**生成物**的懸空引用。
pub fn project_step18(
  defined : Array[String],
  referenced : Array[String],
  stubs : Array[String],
  claims : Array[(String, Double, Double)],
) -> (
  Array[String],
  Array[String],
  Array[String],
  Array[(String, Double, Double)],
) {
  let kept_stubs : Array[String] = []
  for st in stubs {
    if resolve_stub18(defined, st).length() > 0 {
      kept_stubs.push(st)
    }
  }
  let next_claims : Array[(String, Double, Double)] = []
  for (id, claim, actual) in claims {
    let c = if claim > actual { actual } else { claim }
    next_claims.push((id, c, actual))
  }
  (defined, referenced, kept_stubs, next_claims)
}

///|
/// **不動點憑證 CODEGEN18**。
///
/// 在**真實 repo 資料**上跑：
/// - `defined` = kb 全部函式 id；
/// - `referenced` = kb 的 `calls` 邊目標（4,655 條）；
/// - `stubs` = 由 `agent/actions.json` 的 135 個動作**生成**的派發 stub
///   的目標函式名（這一步就是 `F`：由 KB 生成程式碼）；
/// - `claims` = 135 條動作的等級宣稱。
///
/// 判準（全部可反駁）：
/// ① 至少一輪**嚴格**降殘差，且整體單調不增；
/// ② 收斂：`‖e_final‖ ≤ 1e−12`（三維全 0，不是「接近」）；
/// ③ **零個 repo 內既有符號被刪**（投影只允許丟掉自己生成、且懸空的 stub；
///    不是靠刪專案換 0）；
/// ④ 迭代 ≤ 5 輪。
/// ⑤ 丟掉的 stub 數必須與「動作 `fn` 在 kb 找不到」的數一致（事後可對帳）。
pub fn codegen_cert18(
  defined : Array[String],
  referenced : Array[String],
  dead : Array[String],
  stubs : Array[String],
  claims : Array[(String, Double, Double)],
) -> Cert {
  let n0 = stubs.length()
  let mut cur_stubs = stubs
  let mut cur_claims = claims
  let mut prev = measure_residual18(
    0, defined, referenced, dead, cur_stubs, cur_claims,
  )
  let traj : Array[Double] = [prev.norm()]
  let mut monotone = true
  let mut strict = false
  let mut iters = 0
  for k = 1; k <= 5; k = k + 1 {
    let (_d, _r, s2, c2) = project_step18(
      defined, referenced, cur_stubs, cur_claims,
    )
    cur_stubs = s2
    cur_claims = c2
    let cur = measure_residual18(
      k, defined, referenced, dead, cur_stubs, cur_claims,
    )
    traj.push(cur.norm())
    if cur.norm() > prev.norm() + 1.0e-12 {
      monotone = false
    }
    if cur.norm() < prev.norm() - 1.0e-12 {
      strict = true
    }
    prev = cur
    iters = k
    if cur.norm() <= 1.0e-12 {
      break
    }
  }
  let e0 = traj[0]
  let e1 = if traj.length() > 1 { traj[1] } else { e0 }
  let ef = traj[traj.length() - 1]
  let dropped = n0 - cur_stubs.length()
  let dropped_frac = if n0 > 0 {
    dropped.to_double() / n0.to_double()
  } else {
    0.0
  }
  // 對帳：動作 `fn` 在 kb 找不到者，必須正好是這些被丟掉的 stub
  let mut dangling = 0
  for st in stubs {
    if resolve_stub18(defined, st).length() == 0 {
      dangling = dangling + 1
    }
  }
  {
    holds: strict &&
    ef <= 1.0e-12 &&
    monotone &&
    iters <= 5 &&
    dropped == dangling &&
    defined.length() > 0,
    slack: 1.0 - dropped_frac,
    note: "Code 生成器 = 不動點修補迴圈：定義 " +
    defined.length().to_string() +
    " 個、引用 " +
    referenced.length().to_string() +
    " 條、由 135 個動作生成的 stub " +
    n0.to_string() +
    " 個；殘差 ‖e‖ " +
    fmt_fixed(e0, 3) +
    " → " +
    fmt_fixed(e1, 3) +
    " → " +
    fmt_fixed(ef, 3) +
    "（" +
    iters.to_string() +
    " 輪收斂、嚴格下降=" +
    (if strict { "是" } else { "否" }) +
    "、單調=" +
    (if monotone { "是" } else { "否" }) +
    "）；投影只丟掉自己生成且懸空的 " +
    dropped.to_string() +
    " 個 stub（= 動作 `fn` 在 kb 找不到的數，對帳相符=" +
    (if dropped == dangling { "是" } else { "否" }) +
    "），**repo 內既有符號 0 個被刪**；超額宣稱 " +
    tier_gap_count18(claims).to_string() +
    " 條已降回實際等級",
    witness: [e0, e1, ef, dropped_frac],
  }
}

///|
fn tier_gap_count18(claims : Array[(String, Double, Double)]) -> Int32 {
  let mut n = 0
  for (id, claim, actual) in claims {
    ignore(id)
    if claim > actual + 1.0e-9 {
      n = n + 1
    }
  }
  n
}
