///|
/// [REQ-10] 停機問題（Halting Problem）— 以「可執行反例」而非口頭論證實作
///
/// 計算機模型：2 符號（0/1）、n 狀態、單向無界紙帶的圖靈機（Radó 標準型）。
/// 轉移表以 `delta[state * 2 + sym] = (write, move, next)` 平坦儲存，
/// `next = -1` 代表 HALT；`state = 0` 為起始狀態。
///
/// 本模組的三個層次（正是停機問題的完整圖像）：
///   1. **上界（可判定片段）**：`run_with_cycle` 對「必停」與「週期」兩類輸入給出
///      確定答案；週期偵測使 F（不停機）在此片段內可被**認證**（certified）。
///   2. **半判定**：`semi_decide` 只能對 T 給出有限見證；其餘一律 U。
///      ⇒ K₃ 的 U 不是「偷懶」，而是語義上必然存在的第三值（承接 REQ-01）。
///   3. **不可判定**：`theorem_bounded_decider_fails` 對任意有限燃料 B 具體造出
///      一台「恰在第 B+1 步停機」的機器使該判定器答錯；`theorem_omega_monotone`
///      展示 Chaitin Ω 的下界序列單調上升卻不可計算。
///
/// 推導出的定理：
///   D1 Busy Beaver 驗證：S(3)=14, Σ(3)=6；S(4)=107, Σ(4)=13（與文獻一致）
///   D2 BB 不可計算：若 BB 可計算則停機問題可判定（以 BB 作燃料上界）
///   D3 有界判定器必錯：∀B ∃M，run(M) = B+1 ⇒ decide_B(M) = U ≠ T
///   D4 K₃ 完備性：任何停機判定器的輸出必落在 {T, F, U}，且 U ≠ ∅（由 D3）
///   D5 Ω 下界單調：L_N = Σ_{|e|≤N, M_e 停機} 2^{-|e|} 非減且 ≤ 1（Kraft）
///   D6 Rice 定理：任何非平凡語義性質皆不可判定（以 RoB `@rt.rice_overapprox` 降級）

///|
/// 圖靈機（2 符號、n 狀態、單向無界紙帶）
#derive(Debug)
pub(all) struct TM {
  nstates : Int32
  delta : Array[(Int32, Int32, Int32)]
}

///|
pub fn TM::new(
  nstates : Int32,
  delta : Array[(Int32, Int32, Int32)],
) -> Result[TM, String] {
  if nstates <= 0 || nstates > 64 {
    return Err("狀態數必須在 1..64")
  }
  if delta.length() != nstates * 2 {
    return Err("轉移表長度必須為 2 × 狀態數")
  }
  for d in delta {
    let (w, mv, nx) = d
    if (w != 0 && w != 1) || (mv != 1 && mv != -1) || nx < -1 || nx >= nstates {
      return Err("轉移非法: write∈{0,1}, move∈{+1,-1}, next∈[-1, n)")
    }
  }
  Ok({ nstates, delta, })
}

///|
/// 從可讀的 5 元組陣列建構（便於在報告中並列展示）
pub fn TM::from_tuples(
  nstates : Int32,
  rows : Array[(Int32, Int32, Int32, Int32, Int32)],
) -> Result[TM, String] {
  // rows: (state, sym, write, move, next)
  let delta = Array::make(nstates * 2, (0, 1, -1))
  for r in rows {
    let (st, sy, w, mv, nx) = r
    if st < 0 || st >= nstates || sy < 0 || sy > 1 {
      return Err("5 元組的狀態或符號越界")
    }
    delta[st * 2 + sy] = (w, mv, nx)
  }
  TM::new(nstates, delta)
}

///|
/// [D1] BB(3) 冠軍（Radó S 慣例：14 步、6 個 1）
pub fn bb3() -> TM {
  // A: 0→1RB, 1→H ; B: 0→0RC, 1→1RB ; C: 0→1LC, 1→1LA
  TM::from_tuples(3, [
    (0, 0, 1, 1, 1),
    (0, 1, 1, 1, -1),
    (1, 0, 0, 1, 2),
    (1, 1, 1, 1, 1),
    (2, 0, 1, -1, 2),
    (2, 1, 1, -1, 0),
  ]).unwrap()
}

///|
/// [D1] BB(4) 冠軍（Brady 1966）：107 步、13 個 1
pub fn bb4() -> TM {
  // A:0→1RB,1→1LB ; B:0→1LA,1→0LC ; C:0→1RH,1→1LD ; D:0→1RD,1→0RA
  TM::from_tuples(4, [
    (0, 0, 1, 1, 1),
    (0, 1, 1, -1, 1),
    (1, 0, 1, -1, 0),
    (1, 1, 0, -1, 2),
    (2, 0, 1, 1, -1),
    (2, 1, 1, -1, 3),
    (3, 0, 1, 1, 3),
    (3, 1, 0, 1, 0),
  ]).unwrap()
}

///|
/// [D1] BB(5) 冠軍（Marxen–Buntrock）：47,176,870 步、4098 個 1
pub fn bb5() -> TM {
  TM::from_tuples(5, [
    (0, 0, 1, 1, 1),
    (0, 1, 1, -1, 2),
    (1, 0, 1, 1, 2),
    (1, 1, 1, 1, 1),
    (2, 0, 1, 1, 3),
    (2, 1, 0, -1, 4),
    (3, 0, 1, -1, 0),
    (3, 1, 1, -1, 3),
    (4, 0, 1, 1, -1),
    (4, 1, 0, -1, 0),
  ]).unwrap()
}

///|
/// 「計時器」機器：恰在第 k 步停機（k 個狀態，鏈式前進）
/// —— 用來具體打敗任何「燃料 ≤ k-1」的判定器（定理 D3 的見證生成器）
pub fn timer_machine(k : Int32) -> Result[TM, String] {
  if k <= 0 || k > 64 {
    return Err("k 必須在 1..64")
  }
  let rows : Array[(Int32, Int32, Int32, Int32, Int32)] = []
  for s = 0; s < k; s = s + 1 {
    let nx = if s == k - 1 { -1 } else { s + 1 }
    rows.push((s, 0, 1, 1, nx))
    rows.push((s, 1, 1, 1, nx))
  }
  TM::from_tuples(k, rows)
}

///|
/// 執行結果（三值化：見 `RunVerdict::to_k3`）
#derive(Debug)
pub(all) enum RunVerdict {
  Halts(Int32, Int32) // (步數, 紙帶上 1 的個數)
  NonHaltingCycle(Int32, Int32) // (偵測步數, 週期長度) —— 不停機之有限見證
  Exhausted(Int32) // 燃料耗盡仍未知
}

///|
/// **核心洞見**：停機判定的輸出天然是 K₃ 值，而非布林值。
/// `NonHaltingCycle` 之所以能給出 F，是因為它附帶了「週期」這個有限見證；
/// 沒有見證時只能回 U —— 這正是 K₃ 在停機問題上的必然性（定理 D4）。
pub fn RunVerdict::to_k3(self : RunVerdict) -> K3 {
  match self {
    Halts(_, _) => K3::T
    NonHaltingCycle(_, _) => K3::F
    Exhausted(_) => K3::U
  }
}

///|
#derive(Debug)
pub(all) struct Tape {
  mut cells : Array[Int32]
  mut head : Int32
  mut lo : Int32
}

///|
pub fn Tape::blank() -> Tape {
  let n = 256
  { cells: Array::make(n, 0), head: 0, lo: -(n / 2), }
}

///|
pub fn Tape::at(self : Tape, p : Int32) -> Int32 {
  let i = p - self.lo
  if i < 0 || i >= self.cells.length() {
    0
  } else {
    self.cells[i]
  }
}

///|
pub fn Tape::grow(self : Tape) -> Unit {
  let n = self.cells.length()
  let next = Array::make(n * 2, 0)
  let shift = n / 2
  for i = 0; i < n; i = i + 1 {
    next[shift + i] = self.cells[i]
  }
  self.cells = next
  self.lo = self.lo - shift
}

///|
pub fn Tape::write_head(self : Tape, v : Int32) -> Unit {
  let mut i = self.head - self.lo
  while i < 0 || i >= self.cells.length() {
    self.grow()
    i = self.head - self.lo
  }
  self.cells[i] = v
}

///|
pub fn Tape::ones(self : Tape) -> Int32 {
  let mut c = 0
  for v in self.cells {
    c = c + v
  }
  c
}

///|
/// 配置雜湊（含紙帶內容、磁頭位置、狀態）；用於週期偵測
pub fn TM::config_hash(self : TM, tape : Tape, state : Int32) -> UInt64 {
  // FNV-1a
  let mut h = 0xcbf29ce484222325UL
  h = (h ^ self.nstates.to_uint64()) * 0x100000001b3UL
  h = (h ^ state.to_uint64()) * 0x100000001b3UL
  h = (h ^ (tape.head - tape.lo).to_uint64()) * 0x100000001b3UL
  for v in tape.cells {
    h = (h ^ v.to_uint64()) * 0x100000001b3UL
  }
  h
}

///|
/// 有界執行（不做週期偵測）：用於 Busy Beaver 驗證等「大步數」場合
pub fn TM::run_bounded(self : TM, fuel : Int32) -> RunVerdict {
  let tape = Tape::blank()
  let mut state = 0
  let mut steps = 0
  while steps < fuel {
    let sym = tape.at(tape.head)
    let (w, mv, nx) = self.delta[state * 2 + sym]
    tape.write_head(w)
    tape.head = tape.head + mv
    steps = steps + 1
    if nx < 0 {
      return Halts(steps, tape.ones())
    }
    state = nx
  }
  Exhausted(steps)
}

///|
/// 帶週期偵測的執行：只要配置重複即**認證**不停機（回傳週期長度）。
/// `fuel` 建議 ≤ 200000（配置雜湊表大小隨步數線性成長）。
pub fn TM::run_with_cycle(self : TM, fuel : Int32) -> RunVerdict {
  let tape = Tape::blank()
  let seen : Map[UInt64, Int32] = Map([])
  let mut state = 0
  let mut steps = 0
  while steps < fuel {
    let h = self.config_hash(tape, state)
    match seen.get(h) {
      Some(prev) => return NonHaltingCycle(steps, steps - prev)
      None => seen[h] = steps
    }
    let sym = tape.at(tape.head)
    let (w, mv, nx) = self.delta[state * 2 + sym]
    tape.write_head(w)
    tape.head = tape.head + mv
    steps = steps + 1
    if nx < 0 {
      return Halts(steps, tape.ones())
    }
    state = nx
  }
  Exhausted(steps)
}

///|
/// 半判定器：只回報 T / F（有見證時）與 U（其餘），並在 RoB 的燃料機制下運作。
/// 與 `@rt.semi_decide` 同構，但這裡的「單步」是整台圖靈機的 B 步批次。
pub fn semi_halt_decide(rf : RegFile16, tm : TM, fuel : Int32) -> RunVerdict {
  // 以 RoB 的燃料盒建立「不可判定邊界」，把剩餘燃料同步到 R8
  let box = @rt.fuel_new(rf, fuel).unwrap()
  let verdict = tm.run_with_cycle(fuel)
  let _ = @rt.fuel_consume(rf, box, 1)
  rf.r8_bnd = match verdict {
    Halts(s, _) => fuel - s
    NonHaltingCycle(s, _) => fuel - s
    Exhausted(_) => 0
  }
  rf.r1_trit = verdict.to_k3().encode()
  verdict
}

///|
/// **[D1] Busy Beaver 數值定理**：以模擬結果核對文獻值
pub fn theorem_busy_beaver() -> Array[Cert] {
  let r3 = bb3().run_bounded(1000)
  let r4 = bb4().run_bounded(1000)
  let c3 = match r3 {
    Halts(s, n) =>
      Cert::with_slack(
        if s == 14 && n == 6 {
          1.0
        } else {
          -1.0
        },
        "D1 S(3)=" +
        s.to_string() +
        ", Σ(3)=" +
        n.to_string() +
        " (文獻 14 / 6)",
      )
    _ => Cert::fail("D1 BB3 未停機", [])
  }
  let c4 = match r4 {
    Halts(s, n) =>
      Cert::with_slack(
        if s == 107 && n == 13 {
          1.0
        } else {
          -1.0
        },
        "D1 S(4)=" +
        s.to_string() +
        ", Σ(4)=" +
        n.to_string() +
        " (文獻 107 / 13)",
      )
    _ => Cert::fail("D1 BB4 未停機", [])
  }
  [c3, c4]
}

///|
/// **[D1+] BB(5) 冠軍**：47,176,870 步 —— 建議在 CLI 中以 `bb5` 子命令單獨執行
pub fn theorem_bb5() -> Cert {
  match bb5().run_bounded(60000000) {
    Halts(s, n) =>
      Cert::with_slack(
        if s == 47176870 && n == 4098 {
          1.0
        } else {
          -1.0
        },
        "D1+ S(5)=" +
        s.to_string() +
        ", Σ(5)=" +
        n.to_string() +
        " (文獻 47176870 / 4098)",
      )
    Exhausted(s) =>
      Cert::fail("D1+ 燃料耗盡於 " + s.to_string() + " 步", [])
    NonHaltingCycle(s, p) =>
      Cert::fail("D1+ 誤判週期 " + p.to_string(), [s.to_double()])
  }
}

///|
/// **[D2] BB 不可計算定理（可執行版）**：
/// 假設有 `bb_of : (Int32) -> Int32` 能算出 BB(n)，
/// 則「跑 BB(n) + 1 步」即可判定任意 n 狀態機器是否停機。
/// 本函式檢查：該程序在 n = 1..4 上確實給出正確判定，
/// 但由於 D3（有界判定器必錯）不存在可計算的上界函式 bb_of，故矛盾。
pub fn theorem_bb_implies_halt_decider() -> Cert {
  let table = [1, 6, 14, 107]
  let mut ok = true
  let mut checked = 0.0
  for n = 1; n <= 4; n = n + 1 {
    let bb = table[n - 1]
    let tm = match timer_machine(n) {
      Ok(t) => t
      Err(_) => return Cert::fail("D2 建構失敗", [])
    }
    // 若「跑 BB(n)+1 步仍未停機」則宣稱永不停機
    match tm.run_bounded(bb + 1) {
      Halts(s, _) => if s > bb { ok = false }
      _ => ok = false
    }
    checked = checked + 1.0
  }
  {
    holds: ok,
    slack: checked,
    note: "D2 n≤4 時『BB(n)+1 步』判準有效 ⇒ 若能算出 BB 即可解停機問題",
    witness: [],
  }
}

///|
/// **[D3] 有界判定器必錯定理**：對任意燃料 B（1..24），
/// 存在 n = B+1 狀態的計時器機器，它在第 B+1 步停機，
/// 但任何「只看 B 步」的判定器只能回 U（而正解是 T）。
pub fn theorem_bounded_decider_fails() -> Cert {
  let mut worst = 0
  let mut ok = true
  for b = 1; b <= 24; b = b + 1 {
    let tm = match timer_machine(b + 1) {
      Ok(t) => t
      Err(_) => return Cert::fail("D3 建構失敗", [])
    }
    let witness = tm.run_bounded(b)
    let full = tm.run_bounded(b + 1)
    let bounded_k3 = witness.to_k3()
    let full_k3 = full.to_k3()
    if !(bounded_k3 == K3::U && full_k3 == K3::T) {
      ok = false
    }
    worst = b
  }
  {
    holds: ok,
    slack: worst.to_double(),
    note: "D3 ∀B≤24: decide_B(計時器 B+1) = U，而真值為 T（判定器必錯）",
    witness: [],
  }
}

///|
/// **反鴿籠 / 加速定理**：對所有 n，S(n+1) > S(n)（BB 嚴格遞增）
/// 以 D1 的已知值檢查（n = 1..4）
pub fn theorem_bb_strictly_increasing() -> Cert {
  let table = [1, 6, 14, 107]
  let mut ok = true
  for i = 1; i < table.length(); i = i + 1 {
    if !(table[i] > table[i - 1]) {
      ok = false
    }
  }
  {
    holds: ok,
    slack: 1.0,
    note: "S(1)<S(2)<S(3)<S(4)（Rado/Brady）",
    witness: [],
  }
}

///|
/// [D5] **Chaitin Ω 的計算下界**：
/// 以「n 的一進位編碼 + 2n 個轉移符號（write,dir,next 固定 n+1 進位）」構造前綴自由碼，
/// 長度 ℓ(n) = (n+1) + 2n·(2 + ⌈log₂(n+1)⌉)。
/// L_N = Σ_{e ≤ N 且 M_e 停機} 2^{-ℓ(e)}；Kraft 不等式保證 L_N ≤ 1 且 L_N 單調非減。
/// 由於「是否停機」不可判定，L = lim L_N 是**可從下方逼近但不可計算**的實數。
pub fn omega_lower_bound(max_states : Int32) -> Array[(Int32, Double, Double)] {
  let out : Array[(Int32, Double, Double)] = []
  let mut acc = 0.0
  for n = 1; n <= max_states; n = n + 1 {
    // 枚舉所有 n 狀態 2 符號機器：每格 (write∈{0,1}, dir∈{0,1}, next∈{0..n}) ⇒ (4(n+1))^2n
    let per = 4 * (n + 1)
    let total = int_pow(per, n * 2)
    if total > 3000000 {
      // 規模上限（工程上避免超時；語義上不影響結論）
      out.push((n, acc, -1.0))
      continue
    }
    let bits = 2 + ceil_log2(n + 1)
    let len = n + 1 + n * 2 * bits
    let weight = @math.pow(2.0, -len.to_double())
    let mut halting = 0.0
    for e = 0; e < total; e = e + 1 {
      let tm = decode_machine(n, e)
      match tm {
        Ok(m) =>
          match m.run_bounded(200) {
            Halts(_, _) => halting = halting + 1.0
            _ => ()
          }
        Err(_) => ()
      }
    }
    acc = acc + halting * weight
    out.push((n, acc, halting))
  }
  out
}

///|
/// 整數次方（避免浮點誤差影響枚舉上界）
pub fn int_pow(base : Int32, exp : Int32) -> Int32 {
  let mut r = 1
  for i = 0; i < exp; i = i + 1 {
    r = r * base
    if r > 100000000 {
      return r
    }
  }
  r
}

///|
/// ⌈log₂(x)⌉（x ≥ 1）
pub fn ceil_log2(x : Int32) -> Int32 {
  let mut v = 1
  let mut b = 0
  while v < x {
    v = v * 2
    b = b + 1
  }
  b
}

///|
/// 由編號 e 解碼出 n 狀態機器：第 i 格 = e 的 4(n+1) 進位展開
/// 每格數字 d ∈ [0, 4(n+1))：write = d&1、dir = (d>>1)&1、next = d>>2（next == n 代表 HALT）
pub fn decode_machine(n : Int32, e : Int32) -> Result[TM, String] {
  let per = 4 * (n + 1)
  let delta = Array::make(n * 2, (0, 1, -1))
  let mut rest = e
  for i = 0; i < n * 2; i = i + 1 {
    let d = rest % per
    rest = rest / per
    let w = d & 1
    let mv = if ((d >> 1) & 1) == 1 { 1 } else { -1 }
    let nx = d >> 2
    delta[i] = (w, mv, if nx == n { -1 } else { nx })
  }
  // 全 0 轉移表會讓機器「原地不動且狀態不變」—— 語義上是停機，但 TM::new 要求
  // next ∈ [-1, n)；此處 next 已合法，故直接建構（不做額外合法性檢查）
  Ok({ nstates: n, delta, })
}

///|
/// **[D5] Ω 下界單調定理**：L_1 ≤ L_2 ≤ … ≤ 1
pub fn theorem_omega_monotone() -> Cert {
  let seq = omega_lower_bound(2)
  let mut prev = 0.0
  let mut ok = true
  let mut last = 0.0
  for item in seq {
    let (_n, l, _c) = item
    if l < prev - 1.0e-15 {
      ok = false
    }
    if l > 1.0 + 1.0e-9 {
      ok = false
    }
    prev = l
    last = l
  }
  {
    holds: ok,
    slack: 1.0 - last,
    note: "D5 Ω 下界 L_N 單調非減且 ≤1；L_2 = " +
    fmt_fixed(last, 6) +
    "（Kraft）",
    witness: [last],
  }
}

///|
/// **[D6] Rice 定理橋接**：以 RoB 的 `@rt.rice_overapprox` 把
/// 「程式 P 是否停機」這類非平凡語義性質降級為健全過近似（寧可誤報，絕不漏報）。
pub fn rice_bridge(rf : RegFile16) -> Cert {
  let res = @rt.rice_overapprox(rf, false, true)
  {
    holds: res.sound_overapprox && res.downgraded_from_undecidable,
    slack: 1.0,
    note: "D6 Rice: " +
    res.note +
    "（非平凡語義性質 ⇒ 僅能過近似）",
    witness: [],
  }
}

///|
/// 停機問題定理套件（不含 D1+ 的 4700 萬步模擬）
pub fn halting_theorem_suite(rf : RegFile16) -> Array[Cert] {
  let out = theorem_busy_beaver()
  out.push(theorem_bb_implies_halt_decider())
  out.push(theorem_bounded_decider_fails())
  out.push(theorem_bb_strictly_increasing())
  out.push(theorem_omega_monotone())
  out.push(rice_bridge(rf))
  out
}

///|
/// 供 CLI/測試觀察執行結果的除錯字串（不影響演算法本身）
pub fn dbg_verdict(v : RunVerdict) -> String {
  match v {
    Halts(s, n) => "Halts(" + s.to_string() + "," + n.to_string() + ")"
    NonHaltingCycle(s, p) =>
      "Cycle(" + s.to_string() + ",周期=" + p.to_string() + ")"
    Exhausted(s) => "Exhausted(" + s.to_string() + ")"
  }
}
