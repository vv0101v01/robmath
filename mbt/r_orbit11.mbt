///|
/// 第十一輪（F）：回溯軌道重入湧現（有限模映射的週期入口、回返與反向纖維）。
/// 對 x ↦ (a·x+c) mod m：有限狀態軌道必重複；首重複時刻分解為尾長 μ 與週期 λ。
/// 以獨立逐狀態表記錄軌道、反向掃描前像、週期盆地，並掃描可逆/不可逆映射的重入差異。
/// 這是有限例子的計算證據，不是一般動力系統或連續時間流的證明。

///|
pub struct OrbitTrace11 {
  states : Array[Int32]
  entry : Int32
  period : Int32
  reentry : Int32
  reentry_state : Int32
}

///|
/// 有限狀態仿射映射：f(x)=(a·x+c) mod m；負值以非負剩餘表示。
pub fn orbit_step11(a : Int32, c : Int32, m : Int32, x : Int32) -> Int32 {
  if m <= 0 {
    -1
  } else {
    let y = (a * x + c) % m
    if y < 0 {
      y + m
    } else {
      y
    }
  }
}

///|
/// 從 start 迭代至首次重入。states 只存首次出現的各狀態；
/// entry=μ（週期入口的首次索引）、period=λ、reentry=μ+λ（首次重複時刻）。
/// 非正模數回傳 entry=-1 的空軌跡。
pub fn orbit_trace11(
  a : Int32,
  c : Int32,
  m : Int32,
  start : Int32,
) -> OrbitTrace11 {
  if m <= 0 {
    { states: [], entry: -1, period: 0, reentry: -1, reentry_state: -1, }
  } else {
    let first = Array::make(m, -1)
    let states : Array[Int32] = []
    let mut x = start % m
    if x < 0 {
      x = x + m
    }
    let mut steps = 0
    while steps <= m && first[x] < 0 {
      first[x] = states.length()
      states.push(x)
      x = orbit_step11(a, c, m, x)
      steps = steps + 1
    }
    let entry = first[x]
    {
      states,
      entry,
      period: states.length() - entry,
      reentry: states.length(),
      reentry_state: x,
    }
  }
}

///|
/// 從週期入口沿原軌跡反向回溯至起點，輸出 [入口, …, 起點]。
pub fn orbit_backtrack11(trace : OrbitTrace11) -> Array[Int32] {
  let path : Array[Int32] = []
  if trace.entry >= 0 {
    for i = trace.entry; i >= 0; i = i - 1 {
      path.push(trace.states[i])
    }
  }
  path
}

///|
/// 反向纖維：列舉有限狀態中所有滿足 f(x)=target 的前像（遞增順序）。
pub fn orbit_preimages11(
  a : Int32,
  c : Int32,
  m : Int32,
  target : Int32,
) -> Array[Int32] {
  let out : Array[Int32] = []
  if m > 0 {
    let y = if target % m < 0 { target % m + m } else { target % m }
    for x = 0; x < m; x = x + 1 {
      if orbit_step11(a, c, m, x) == y {
        out.push(x)
      }
    }
  }
  out
}

///|
/// 所選週期的吸引盆地大小：從週期節點出發，沿反向前像圖做 BFS 閉包。
pub fn orbit_basin_size11(
  a : Int32,
  c : Int32,
  m : Int32,
  seed : Int32,
) -> Int32 {
  if m <= 0 {
    0
  } else {
    let tr = orbit_trace11(a, c, m, seed)
    let seen = Array::make(m, false)
    let q : Array[Int32] = []
    if tr.entry >= 0 {
      for i = tr.entry; i < tr.states.length(); i = i + 1 {
        let x = tr.states[i]
        if !seen[x] {
          seen[x] = true
          q.push(x)
        }
      }
    }
    let mut head = 0
    while head < q.length() {
      let x = q[head]
      head = head + 1
      for p in orbit_preimages11(a, c, m, x) {
        if !seen[p] {
          seen[p] = true
          q.push(p)
        }
      }
    }
    q.length()
  }
}

///|
/// 全域重入剖面：[有正尾長的起點數, 最大尾長, 最大週期長]。
pub fn orbit_reentry_profile11(a : Int32, c : Int32, m : Int32) -> Array[Int32] {
  let transient = Array::make(3, 0)
  if m > 0 {
    for start = 0; start < m; start = start + 1 {
      let tr = orbit_trace11(a, c, m, start)
      if tr.entry > 0 {
        transient[0] = transient[0] + 1
      }
      if tr.entry > transient[1] {
        transient[1] = tr.entry
      }
      if tr.period > transient[2] {
        transient[2] = tr.period
      }
    }
  }
  transient
}

///|
/// 126 證書 A：重入時刻與回溯 —— x↦2x mod 64、x₀=48：48→32→0→0。
/// 首次重複在 t=3，週期入口 μ=2、週期 λ=1；反向回溯得到 0←32←48。
pub fn orbit_reentry_cert11() -> Cert {
  let tr = orbit_trace11(2, 0, 64, 48)
  let back = orbit_backtrack11(tr)
  let exact = tr.states.length() == 3 &&
    tr.states[0] == 48 &&
    tr.states[1] == 32 &&
    tr.states[2] == 0 &&
    tr.entry == 2 &&
    tr.period == 1 &&
    tr.reentry == 3 &&
    tr.reentry_state == 0
  let reverse = back.length() == 3 &&
    back[0] == 0 &&
    back[1] == 32 &&
    back[2] == 48 &&
    orbit_step11(2, 0, 64, back[2]) == back[1] &&
    orbit_step11(2, 0, 64, back[1]) == back[0]
  {
    holds: exact && reverse,
    slack: if exact && reverse {
      1.0
    } else {
      -1.0
    },
    note: "軌道重入：48→32→0→0；首次重複 t=3，μ=2、λ=1；回溯 0←32←48",
    witness: [
      tr.reentry.to_double(),
      tr.entry.to_double(),
      tr.period.to_double(),
    ],
  }
}

///|
/// 126 證書 B：前像樹與整個盆地 —— 0 的直接前像恰為 {0,32}；
/// 對所有 64 個起點，正向軌道皆終將進入 0 這個週期，反向閉包覆蓋全狀態空間。
pub fn orbit_backtrack_basin_cert11() -> Cert {
  let pre = orbit_preimages11(2, 0, 64, 0)
  let basin = orbit_basin_size11(2, 0, 64, 48)
  let tr = orbit_trace11(2, 0, 64, 48)
  let back = orbit_backtrack11(tr)
  {
    holds: pre.length() == 2 &&
    pre[0] == 0 &&
    pre[1] == 32 &&
    basin == 64 &&
    back.length() == 3,
    slack: basin.to_double() - 63.0,
    note: "反向盆地：f⁻¹(0)={0,32}；週期 {0} 的吸引盆地 " +
    basin.to_string() +
    "/64；回溯鏈長 " +
    back.length().to_string(),
    witness: [
      pre.length().to_double(),
      basin.to_double(),
      back.length().to_double(),
    ],
  }
}

///|
/// 126 證書 C：可逆性分岔的重入剖面 —— 模 64 下，3x+1 是置換，
/// 全部軌道無暫態（μ=0）；2x 非單射，63/64 個起點有正尾長，最大尾長 6。
/// 代表軌道 0 在前者為 32 週期，在後者進入固定點 0。
pub fn orbit_reentry_transition_cert11() -> Cert {
  let perm = orbit_reentry_profile11(3, 1, 64)
  let merge = orbit_reentry_profile11(2, 0, 64)
  let tp = orbit_trace11(3, 1, 64, 0)
  let tm = orbit_trace11(2, 0, 64, 48)
  {
    holds: perm[0] == 0 &&
    perm[1] == 0 &&
    tp.entry == 0 &&
    tp.period == 32 &&
    merge[0] == 63 &&
    merge[1] == 6 &&
    tm.entry == 2 &&
    tm.period == 1,
    slack: merge[0].to_double() - perm[0].to_double(),
    note: "重入剖面：置換 3x+1 的 (暫態起點,最大 μ,最大 λ)=" +
    perm[0].to_string() +
    "," +
    perm[1].to_string() +
    "," +
    perm[2].to_string() +
    "；非單射 2x 為 " +
    merge[0].to_string() +
    "," +
    merge[1].to_string() +
    "," +
    merge[2].to_string(),
    witness: [
      perm[0].to_double(),
      merge[0].to_double(),
      merge[1].to_double(),
      tp.period.to_double(),
    ],
  }
}
