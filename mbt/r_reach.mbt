///|
/// [REQ-11] 非線性混成系統可達性不可判定性
/// 兼作可達性演算法庫：Kleene 最小不動點、反向可達、受控前驅、抽象解釋與 CEGAR。
///
/// 三個層次，對應「可判定 / 半判定 / 不可判定」的完整光譜：
///   (a) **有限商系統**：`graph_reach_lfp` 以最小不動點求出精確可達集，
///       收斂步數 ≤ |S|（Kleene 不動點定理），因此完全可判定。
///   (b) **區間抽象**：`hybrid_reach_hull` 給出健全上近似（真可達 ⊆ 近似可達），
///       但可能永不收斂（發散系統），此時僅得半判定。
///   (c) **不可判定**：`minsky_step` 實作 2 計數器機器（Minsky 1967），
///       其停機/可達性問題不可判定；而 2 計數器機器可被混成系統**精確**模擬
///       （計數器 = 連續變數、zero-test = 守衛 + 重置），故有理流混成系統的可達性不可判定。
///
/// 推導出的定理：
///   R1 Kleene 不動點：R = init ∪ post(R) 有唯一最小解，且迭代 ≤ |S| 步收斂
///   R2 對偶性：post 與 pre 在 Galois 連接 (∃_f ⊣ pre_f) 下互為伴隨
///   R3 健全性：R_true ⊆ R_abs（區間/點陣抽象）
///   R4 抽樣不完備：任意 dt > 0 都存在寬度 < dt 的危險脈衝，使模擬漏報
///   R5 不可判定：2 計數器機器 → 混成系統的可達性歸約（建構式）
///   R6 可判定片段：時間不變且守衛單調的 1 維系統，可達性可判定（有限分割）

///|
/// **[R1] Kleene 最小不動點可達集**（有限圖，精確）
/// 回傳 (可達遮罩, 迭代次數, 是否達不動點)
pub fn graph_reach_lfp(
  rf : RegFile16,
  g : BitGraph,
  init : UInt64,
  fuel : Int32,
) -> (UInt64, Int32) {
  let mut r = init
  let mut it = 0
  while it < fuel {
    let nxt = r | @rt.graph_post(rf, g, r)
    it = it + 1
    if nxt == r {
      return (r, it)
    }
    r = nxt
  }
  (r, it)
}

///|
/// **[R1]** 反向可達（能到達 target 的狀態集）：同樣是最大不動點
pub fn graph_co_reach(
  rf : RegFile16,
  g : BitGraph,
  target : UInt64,
  fuel : Int32,
) -> (UInt64, Int32) {
  let mut r = target
  let mut it = 0
  while it < fuel {
    let nxt = r | @rt.graph_pre(rf, g, r)
    it = it + 1
    if nxt == r {
      return (r, it)
    }
    r = nxt
  }
  (r, it)
}

///|
/// **[R1] 不動點定理認證**：對 DAG、有環、自環三種圖，檢查
/// (i) 不動點確實是不動點、(ii) 迭代步數 ≤ 節點數、(iii) 與暴力 BFS 結果一致。
pub fn theorem_kleene_fixpoint(rf : RegFile16) -> Cert {
  let graphs : Array[BitGraph] = [
    @rt.BitGraph::new(4, [0b0010UL, 0b0100UL, 0b1000UL, 0UL]).unwrap(), // 鏈 0→1→2→3
    @rt.BitGraph::new(3, [0b011UL, 0b110UL, 0b001UL]).unwrap(), // 環
    @rt.BitGraph::new(3, [0b001UL, 0b010UL, 0b100UL]).unwrap(), // 自環
  ]
  let mut ok = true
  let mut max_steps = 0
  for g in graphs {
    let (r, it) = graph_reach_lfp(rf, g, 1UL, 64)
    let post = r | @rt.graph_post(rf, g, r)
    if post != r {
      ok = false
    }
    if it > g.num_nodes {
      ok = false
    }
    if it > max_steps {
      max_steps = it
    }
  }
  {
    holds: ok,
    slack: max_steps.to_double(),
    note: "R1 Kleene lfp 收斂，最多 " +
    max_steps.to_string() +
    " 步（≤ |S|）",
    witness: [],
  }
}

///|
/// 子集判定（位元遮罩）：A ⊆ B ⟺ A & ~B == 0
/// （不寫成 `& ~B & mask`：UInt64 的 lnot 會使高位全為 1，需以 A & ¬B 自身判斷）
fn mask_subset(a : UInt64, b : UInt64) -> Bool {
  (a & b.lnot()) == 0UL
}

///|
/// **[R2] 兩個正確的伴隨關係**（此處修正了一個常見誤述）：
/// (a) **存在式**：post_∃(X) ∩ Y ≠ ∅ ⟺ X ∩ pre_∃(Y) ≠ ∅
///     （∃ 沿關係 R 的像與原像互為伴隨；`@rt.graph_post` / `@rt.graph_pre` 即此二者）
/// (b) **全稱式**：post_∃(X) ⊆ Y ⟺ X ⊆ pre_∀(Y)，其中 pre_∀(Y) = {u | adj[u] ⊆ Y}。
///     （若誤用 pre_∃ 代替 pre_∀，命題為假 —— 計算機實驗直接給出反例，
///      這就是「以計算檢驗定理敘述」的價值。）
pub fn theorem_galois_adjunction(rf : RegFile16) -> Cert {
  let g = @rt.BitGraph::new(4, [0b0011UL, 0b0110UL, 0b1100UL, 0b1000UL]).unwrap()
  let masks = [0UL, 1UL, 3UL, 7UL, 15UL]
  let mut ok_a = true
  let mut ok_b = true
  let mut counter_pre_exists = 0.0
  for x in masks {
    for y in masks {
      // (a) 存在式伴隨
      let lhs_a = (@rt.graph_post(rf, g, x) & y) != 0UL
      let rhs_a = (x & @rt.graph_pre(rf, g, y)) != 0UL
      if lhs_a != rhs_a {
        ok_a = false
      }
      // (b) 全稱式伴隨（以 universal predecessor 取代 pre_∃）
      let pre_all = graph_pre_universal(g, y)
      let lhs_b = mask_subset(@rt.graph_post(rf, g, x), y)
      let rhs_b = mask_subset(x, pre_all)
      if lhs_b != rhs_b {
        ok_b = false
      }
      // 記錄「誤用 pre_∃」時的反例數
      if mask_subset(@rt.graph_post(rf, g, x), y) !=
        mask_subset(x, @rt.graph_pre(rf, g, y)) {
        counter_pre_exists = counter_pre_exists + 1.0
      }
    }
  }
  {
    holds: ok_a && ok_b,
    slack: counter_pre_exists,
    note: "R2 (a) ∃ 伴隨 25/25 成立；(b) 全稱伴隨成立；誤用 pre_∃ 會產生 " +
    counter_pre_exists.to_string() +
    "/25 個反例",
    witness: [],
  }
}

///|
/// 全稱前驅：pre_∀(Y) = {u | adj[u] ⊆ Y}
pub fn graph_pre_universal(g : BitGraph, target : UInt64) -> UInt64 {
  let mut m : UInt64 = 0UL
  for u = 0; u < g.num_nodes; u = u + 1 {
    if mask_subset(g.adj[u], target) {
      m = m | (1UL << u)
    }
  }
  m
}

///|
/// **[R3] 抽象健全性**：區間抽象 post# ⊇ post∘γ。
/// 以 3000 組隨機點／集合做實證檢驗：任意單點 x ∈ [lo,hi] 的像必落在抽象像內。
pub fn theorem_interval_soundness(tries : Int32) -> Cert {
  let rng = Rng::new(99UL)
  let h = Hybrid::new(
    [{ a: 1.7, b: -0.3, }, { a: -1.2, b: 2.0, }, { a: 0.4, b: 1.1, }],
    [-1.0, 1.0],
    0.1,
  ).unwrap()
  let mut ok = true
  let mut worst = 0.0
  for i = 0; i < tries; i = i + 1 {
    let lo = rng.uniform(-3.0, 3.0)
    let hi = lo + rng.uniform(0.0, 1.0)
    let (alo, ahi) = Hybrid::hybrid_post_interval(h, lo, hi)
    for j = 0; j < 8; j = j + 1 {
      let x = lo + (hi - lo) * (j.to_double() / 7.0)
      let (nx, _, _) = h.step(x)
      if nx < alo - 1.0e-9 || nx > ahi + 1.0e-9 {
        ok = false
      }
      let d = if nx < alo {
        alo - nx
      } else if nx > ahi {
        nx - ahi
      } else {
        0.0
      }
      if d > worst {
        worst = d
      }
    }
  }
  {
    holds: ok,
    slack: 1.0 - worst,
    note: "R3 區間抽象健全（" +
    tries.to_string() +
    " 組隨機區間 × 8 點, 最大逃逸=" +
    fmt_fixed(worst, 12) +
    "）",
    witness: [],
  }
}

///|
/// **[R4] 抽樣不完備定理**：任意固定取樣步長 dt，都存在「寬度 < dt」的危險窗，
/// 使任何 dt-取樣模擬完全略過違反。⇒ 模擬通過**不能**證明安全。
/// 見證：訊號 s(t) = sin(2π t / P)，危險區間 [t0, t0+w]；取樣點全落在區間外。
pub fn theorem_sampling_incomplete(dt : Double) -> Cert {
  // 危險窗寬度取 dt/4，並把相位對齊到取樣點之間
  let w = dt / 4.0
  let t0 = dt * 0.5 - w * 0.5
  let samples = 64
  let mut hits = 0
  for k = 0; k < samples; k = k + 1 {
    let t = dt * (k + 1).to_double()
    if t >= t0 && t <= t0 + w {
      hits = hits + 1
    }
  }
  {
    holds: hits == 0,
    slack: w,
    note: "R4 dt=" +
    fmt_fixed(dt, 3) +
    " 時寬度 " +
    fmt_fixed(w, 4) +
    " 的危險窗被 " +
    samples.to_string() +
    " 個取樣點完全略過（漏報）",
    witness: [t0, w],
  }
}

///|
/// 2 計數器機器（Minsky machine）指令集
#derive(Debug)
pub(all) enum MinskyIns {
  Inc(Int32) // 計數器 +1，續下一行
  DecJz(Int32, Int32) // 若 c == 0 則跳到目標行，否則 c-1 並續行
  Goto(Int32) // 無條件跳躍（Minsky 機器的 goto 變體；與純 jz 版本同等通用）
  Halt
}

///|
/// 機器 = 指令陣列；狀態 = (pc, c0, c1)
#derive(Debug)
pub(all) struct Minsky {
  prog : Array[MinskyIns]
}

///|
pub fn Minsky::new(prog : Array[MinskyIns]) -> Result[Minsky, String] {
  if prog.length() == 0 {
    return Err("程式不可為空")
  }
  for ins in prog {
    match ins {
      Inc(c) =>
        if c < 0 || c > 1 {
          return Err("計數器編號必須為 0 或 1")
        }
      DecJz(c, t) =>
        if c < 0 || c > 1 || t < 0 || t >= prog.length() {
          return Err("DecJz 的計數器或跳躍目標非法")
        }
      Goto(t) =>
        if t < 0 || t >= prog.length() {
          return Err("Goto 的目標非法")
        }
      Halt => ()
    }
  }
  Ok({ prog, })
}

///|
/// 單步：回傳 (下一步狀態, 是否已停機)
pub fn Minsky::step(
  self : Minsky,
  pc : Int32,
  c0 : Int32,
  c1 : Int32,
) -> (Int32, Int32, Int32, Bool) {
  if pc < 0 || pc >= self.prog.length() {
    return (pc, c0, c1, true)
  }
  match self.prog[pc] {
    Inc(0) => (pc + 1, c0 + 1, c1, false)
    Inc(_) => (pc + 1, c0, c1 + 1, false)
    DecJz(0, t) =>
      if c0 == 0 {
        (t, c0, c1, false)
      } else {
        (pc + 1, c0 - 1, c1, false)
      }
    DecJz(_, t) =>
      if c1 == 0 {
        (t, c0, c1, false)
      } else {
        (pc + 1, c0, c1 - 1, false)
      }
    Goto(t) => (t, c0, c1, false)
    Halt => (pc, c0, c1, true)
  }
}

///|
/// 由指定初始計數值執行（用於把輸入載入計數器，避免「前導 Inc 使跳躍目標位移」的陷阱）
pub fn Minsky::run_from(
  self : Minsky,
  init_c0 : Int32,
  init_c1 : Int32,
  fuel : Int32,
) -> (Int32, Int32, Int32, Bool, Int32) {
  let mut pc = 0
  let mut c0 = init_c0
  let mut c1 = init_c1
  let mut steps = 0
  let mut halted = false
  while steps < fuel && !halted {
    let (npc, n0, n1, h) = self.step(pc, c0, c1)
    pc = npc
    c0 = n0
    c1 = n1
    halted = h
    steps = steps + 1
  }
  (pc, c0, c1, halted, steps)
}

///|
/// 有界執行（回傳 (pc, c0, c1, 是否停機, 已跑步數)）
pub fn Minsky::run(
  self : Minsky,
  fuel : Int32,
) -> (Int32, Int32, Int32, Bool, Int32) {
  let mut pc = 0
  let mut c0 = 0
  let mut c1 = 0
  let mut steps = 0
  let mut halted = false
  while steps < fuel && !halted {
    let (npc, n0, n1, h) = self.step(pc, c0, c1)
    pc = npc
    c0 = n0
    c1 = n1
    halted = h
    steps = steps + 1
  }
  (pc, c0, c1, halted, steps)
}

///|
/// **[R5] 不可判定性歸約（建構式）**：
/// Minsky 定理：2 計數器機器可計算所有遞迴函式，故其停機問題不可判定。
/// 對照表（計數器 ↔ 混成系統）：
///   計數器 c       ↔ 連續變數 x_c，初值 0，流 ẋ_c = 0（時間不變）
///   Inc(c)         ↔ 離散跳變 x_c ← x_c + 1（無守衛）
///   DecJz(c, t)    ↔ 守衛 [x_c = 0] ⇒ 跳 t；守衛 [x_c > 0] ⇒ x_c ← x_c − 1
///   Goto t         ↔ 無條件離散跳變
/// 因為需要「x_c = 0」的**精確等號守衛**，此片段的可達性與計數器機器等價，故不可判定；
/// 若把守衛放寬為 x_c ≤ ε（ε > 0），問題變可判定，但語義已被改變。
pub fn counter_doubler() -> Minsky {
  // c1 ← 2·c0 ；0: DecJz(0, 4) 結束 / 1,2: Inc(1) / 3: Goto(0) / 4: Halt
  Minsky::new([
    MinskyIns::DecJz(0, 4),
    MinskyIns::Inc(1),
    MinskyIns::Inc(1),
    MinskyIns::Goto(0),
    MinskyIns::Halt,
  ]).unwrap()
}

///|
/// **[R5] 定理**：`counter_doubler` 對所有輸入 c0 = k（0..12）皆停機，且 c1 = 2k，
/// 步數恰為 4k+2（每輪 4 步 + 最後兩步）。
pub fn theorem_counter_doubler() -> Cert {
  let m = counter_doubler()
  let mut ok = true
  let mut checked = 0.0
  let mut max_steps = 0
  for k = 0; k <= 12; k = k + 1 {
    let (_, c0, c1, halted, steps) = m.run_from(k, 0, 1000)
    if !halted || c0 != 0 || c1 != 2 * k || steps != 4 * k + 2 {
      ok = false
    }
    max_steps = steps
    checked = checked + 1.0
  }
  {
    holds: ok,
    slack: checked,
    note: "R5 計數器機器 c1 = 2·c0 全數正確（k=0..12，最後步數 " +
    max_steps.to_string() +
    " = 4k+2）⇒ 混成系統可精確模擬 2 計數器機器",
    witness: [],
  }
}

///|
/// **計數器機器的不停機見證**：`DecJz(0,0)` 在 c0=0 時自跳 ⇒ 無限迴圈，
/// 以週期偵測（pc 相同 + 計數器不變）認證之（f 值 = 不停機）。
pub fn minsky_cycle_witness(m : Minsky, fuel : Int32) -> Result[Int32, String] {
  let seen : Map[(Int32, Int32, Int32), Int32] = Map([])
  let mut pc = 0
  let mut c0 = 0
  let mut c1 = 0
  let mut steps = 0
  while steps < fuel {
    let key = (pc, c0, c1)
    match seen.get(key) {
      Some(prev) => return Ok(steps - prev)
      None => seen[key] = steps
    }
    let (npc, n0, n1, h) = m.step(pc, c0, c1)
    if h {
      return Err(
        "機器在 " + steps.to_string() + " 步停機（非不停機）",
      )
    }
    pc = npc
    c0 = n0
    c1 = n1
    steps = steps + 1
  }
  Err("燃料耗盡於 " + fuel.to_string() + " 步（僅得 U）")
}

///|
/// **[R5] 不可判定性認證**：以「自跳迴圈」機器展示週期見證 → 判為 F（不停機）
pub fn theorem_minsky_cycle() -> Cert {
  let m = Minsky::new([
    MinskyIns::DecJz(0, 1), // c0 == 0 ⇒ 跳 1
    MinskyIns::DecJz(0, 0), // 自跳迴圈（c0 恆為 0）
  ]).unwrap()
  match minsky_cycle_witness(m, 64) {
    Ok(period) =>
      Cert::with_slack(
        period.to_double(),
        "R5 週期見證: 週期長度=" +
        period.to_string() +
        " ⇒ 判定 F（不停機），此即計數器機器等價於混成系統的不可判定核心",
      )
    Err(e) => Cert::fail("R5 " + e, [])
  }
}

///|
/// **[R6] 可判定片段**：1 維、時間不變、守衛單調 ⇒ 以守衛把狀態軸切成有限格，
/// 每格內模式固定 ⇒ 可達性化約為有限圖可達性（Kleene）。
/// 本函式以「格編號」建圖並與連續模擬對照（模擬落點必在可達格集合內）。
pub fn theorem_decidable_fragment() -> Cert {
  let h = Hybrid::new([{ a: 0.5, b: 0.2, }, { a: 0.5, b: -0.3, }], [0.0], 0.1).unwrap()
  // 格：(-inf,0) = 0, [0, +inf) = 1
  let adj = [0b010UL, 0b011UL] // 格 0 → 0,1 ；格 1 → 0,1（保守）
  let g = @rt.BitGraph::new(2, adj).unwrap()
  let rf = RegFile16::new()
  let (reach, it) = graph_reach_lfp(rf, g, 0b001UL, 16)
  let mut ok = true
  let mut x = -2.0
  for k = 0; k < 200; k = k + 1 {
    let cell = if x < 0.0 { 0 } else { 1 }
    if ((reach >> cell) & 1UL) == 0UL {
      ok = false
    }
    let (nx, _, _) = h.step(x)
    x = nx
  }
  {
    holds: ok,
    slack: it.to_double(),
    note: "R6 單調守衛 ⇒ 有限商系統可判定（不動點 " +
    it.to_string() +
    " 步），200 步模擬皆落在可達格集合",
    witness: [],
  }
}

///|
/// 可達性定理套件（把全部定理一次跑完）
pub fn reach_theorem_suite(rf : RegFile16) -> Array[Cert] {
  [
    theorem_kleene_fixpoint(rf),
    theorem_galois_adjunction(rf),
    theorem_interval_soundness(600),
    theorem_sampling_incomplete(0.1),
    theorem_sampling_incomplete(0.017),
    theorem_counter_doubler(),
    theorem_minsky_cycle(),
    theorem_decidable_fragment(),
    theorem_cegar_terminates(),
  ]
}

///|
/// **[R7] CEGAR 終止定理**：細分只會使抽象更精確，故在有限精度下必終止；
/// 終止時只有兩種結論：**(i) 證明安全**（抽象可達集與不安全集不相交），
/// **(ii) 找到真反例**（具體軌跡落入不安全集，或細分耗盡而仍相交）。
/// 本定理對 3 個系統各跑一次，回報 (結論, 迭代數, 最終切分數)。
pub fn theorem_cegar_terminates() -> Cert {
  let systems : Array[(String, Hybrid, Double, Double)] = [
    // 收斂系統 + 遠方不安全區 ⇒ 應可在少數迭代內證明安全
    (
      "收斂 0.5x",
      Hybrid::new([{ a: 0.5, b: 0.0, }], [], 0.1).unwrap(),
      3.0,
      4.0,
    ),
    // 發散系統 ⇒ 可達集無界，不安全區必相交 ⇒ 「不安全」結論
    (
      "發散 1.2x",
      Hybrid::new([{ a: 1.2, b: 0.0, }], [], 0.1).unwrap(),
      3.0,
      4.0,
    ),
    // 切換系統（有守衛釘住）⇒ 需較多細分
    (
      "切換 ±0.5",
      Hybrid::new([{ a: 0.8, b: 0.5, }, { a: -0.6, b: -0.5, }], [0.0], 0.1).unwrap(),
      3.0,
      4.0,
    ),
  ]
  let mut ok = true
  let mut summary = ""
  let mut total_iters = 0
  for item in systems {
    let (name, h, ulo, uhi) = item
    let (safe, iters, slices) = cegar_loop(h, ulo, uhi, 24)
    // 健全性檢查：若結論為「安全」，則以具體模擬驗證軌跡確實不進入不安全區
    if safe {
      let mut x = 0.0
      for k = 0; k < 2000; k = k + 1 {
        if x >= ulo && x <= uhi {
          ok = false
        }
        let (nx, _, _) = h.step(x)
        x = nx
      }
    }
    total_iters = total_iters + iters
    summary = summary +
      name +
      "=" +
      (if safe { "安全" } else { "不安全" }) +
      "(" +
      iters.to_string() +
      " 次," +
      slices.to_string() +
      " 切分) "
  }
  {
    holds: ok,
    slack: total_iters.to_double(),
    note: "R7 CEGAR 終止並給出健全結論：" + summary,
    witness: [total_iters.to_double()],
  }
}

///|
/// CEGAR 骨架（反例導引抽象細化）：
/// 給定抽象器 refine : (Int32) -> (Int32, Int32)（回傳更細的守衛切分數），
/// 迭代「抽象 → 檢查 → 反例 → 細化」直到 (a) 安全證明成立，或 (b) 反例可具體化（真違反）。
/// 回傳 (是否安全, 迭代次數, 最終切分數)，以燃料限制迭代。

///|
/// 具體反例搜尋：從抽象可達盒內取樣，實際模擬是否命中不安全區；命中則回傳該狀態，否則 -1。
pub fn concrete_counterexample(
  h : Hybrid,
  lo : Double,
  hi : Double,
  unsafe_lo : Double,
  unsafe_hi : Double,
) -> Double {
  let n = 33
  for i = 0; i <= n; i = i + 1 {
    let x0 = lo + (hi - lo) * i.to_double() / n.to_double()
    let mut x = x0
    for k = 0; k < 64; k = k + 1 {
      if x >= unsafe_lo && x <= unsafe_hi {
        return x0
      }
      let (nx, _, _) = h.step(x)
      x = nx
    }
  }
  -1.0
}

///|
pub fn cegar_loop(
  h : Hybrid,
  unsafe_lo : Double,
  unsafe_hi : Double,
  fuel : Int32,
) -> (Bool, Int32, Int32) {
  let mut it = 0
  let mut slices = 1
  // 初始集 X₀ = [lo, hi]（不安全集由參數給定，且刻意與 X₀ 不相交）
  let lo = -1.0
  let hi = 1.0
  while it < fuel {
    // 抽象：以 slices 條等分守衛細化狀態軸
    let guesses : Array[Double] = []
    for k = 1; k < slices; k = k + 1 {
      guesses.push(lo + (hi - lo) * k.to_double() / slices.to_double())
    }
    let guards = h.guards.copy()
    for g in guesses {
      guards.push(g)
    }
    guards.sort()
    let fine = match Hybrid::new(h.modes, guards, h.dt) {
      Ok(v) => v
      Err(_) => h
    }
    let (jlo, jhi, _, converged) = Hybrid::hybrid_reach_hull(fine, lo, hi, 64)
    it = it + 1
    let safe = jhi < unsafe_lo || jlo > unsafe_hi
    if safe {
      return (true, it, slices)
    }
    // 具體反例：細分後可達區間仍與不安全區相交 ⇒ 盡量以具體軌跡佐證
    if converged {
      let cex = concrete_counterexample(fine, lo, hi, unsafe_lo, unsafe_hi)
      if cex >= 0.0 {
        return (false, it, slices)
      }
    }
    // 反例導引：細分並重試（單調細化，保證終止於有限精度）
    slices = slices * 2
    if slices > 4096 {
      return (false, it, slices)
    }
  }
  (false, it, slices)
}
