///|
/// L2 核心：**多功效計時器**（取代第九輪之後遺留的假時鐘 `now_ms()`）。
///
/// 舊 `now_ms()` 是固定回傳 `499500` 的迴圈，與時間無關（`r_report12.mbt`
/// 曾把它列為「死碼但保留 API 相容」）。本模組把它換成真正讀取主機時鐘的
/// 計時器，並補齊量測所需的多種功能：
///
/// 1. **來源可切換**：`RealClock` 讀 `@env.now()`（毫秒、經單調夾鉗）；
///    `VirtualClock` 完全確定，供測試與重播，可手動 `advance` 或 `rewind`。
/// 2. **單調性保證**：主機時鐘可能倒退（NTP 校正、VM 遷移）。每次讀取都與
///    上次讀數比較，倒退時回報上次值並累計 `regressions`（不隱藏）。
/// 3. **碼錶／分段／圈時**：`start`/`stop`/`reset` 可累計多段；
///    `enter`/`exit` 支援任意巢狀具名段落；`lap` 記錄自上一個圈時起的距離。
/// 4. **統計**：每個標籤的樣本都可取 `count`/`total`/`min`/`max`/`mean`/
///    `p50`/`p90`/`p99`（nearest-rank，無插值，故與樣本完全可對帳）。
/// 5. **自適應重複量測**：時鐘解析度是毫秒，單次微操作量不到。`bench` 會
///    倍增重複次數直到總耗時超過 `min_ms`，再回報「每次」估計值。
/// 6. **預算檢查**：`budget` 回報某標籤的總耗時是否落在給定預算內。
/// 7. **匯出**：`report_md`（Markdown 表格）與 `json`（CI 日誌可 grep）。
///
/// 解析度誠實聲明：真實時鐘只有毫秒級，本模組不會捏造奈秒精度；
/// 需要次毫秒數字時一律走 `bench` 的自適應重複，並在報告中標明解析度。

///|
/// 時鐘來源。
#derive(Debug, Eq)
pub(all) enum Clock16 {
  /// 主機時鐘（`@env.now()`，毫秒）
  RealClock
  /// 虛擬時鐘（測試與重播用，可前進／倒退）
  VirtualClock
}

///|
/// 單一標籤的統計量（全部以奈秒為單位）。
#derive(Debug)
pub(all) struct TimerStat16 {
  /// 樣本數
  count : Int32
  /// 總和
  total_ns : UInt64
  /// 最小值
  min_ns : UInt64
  /// 最大值
  max_ns : UInt64
  /// 平均值（四捨五入到整數奈秒）
  mean_ns : UInt64
  /// 中位數（nearest-rank）
  p50_ns : UInt64
  /// 第 90 百分位（nearest-rank）
  p90_ns : UInt64
  /// 第 99 百分位（nearest-rank）
  p99_ns : UInt64
}

///|
/// 多功效計時器本體。
///
/// 樣本以「標籤→樣本陣列」平行陣列保存（不用 `Map`，保持插入順序與
/// 完全確定性，讓報告可逐字 diff）。
#derive(Debug)
pub(all) struct Timer16 {
  clock : Clock16
  /// 上次讀數（奈秒，單調夾鉗用；虛擬與真實時鐘共用）
  mut last_ns : UInt64
  /// 虛擬時鐘目前讀數（毫秒）
  mut virt_ms : UInt64
  /// 觀測到的時鐘倒退次數
  mut regressions : Int32
  /// 讀取次數（含被夾鉗的）
  mut reads : Int32
  /// 標籤（插入順序）
  mut labels : Array[String]
  /// 與 `labels` 對齊的樣本（奈秒）
  mut samples : Array[Array[UInt64]]
  /// 碼錶起點（奈秒）
  mut start_ns : UInt64
  /// 碼錶累計（奈秒）
  mut acc_ns : UInt64
  /// 碼錶是否在跑
  mut running : Bool
  /// 圈時基準（奈秒）
  mut lap_mark_ns : UInt64
  /// 巢狀段落堆疊（標籤、進入時的奈秒）
  mut stack : Array[(String, UInt64)]
}

///|
/// 建立真實時鐘計時器。
pub fn timer16_new() -> Timer16 {
  {
    clock: RealClock,
    last_ns: 0UL,
    virt_ms: 0UL,
    regressions: 0,
    reads: 0,
    labels: [],
    samples: [],
    start_ns: 0UL,
    acc_ns: 0UL,
    running: false,
    lap_mark_ns: 0UL,
    stack: [],
  }
}

///|
/// 建立虛擬時鐘計時器（完全確定；供測試、重播與 CI 對帳）。
pub fn timer16_virtual() -> Timer16 {
  let t = timer16_new()
  { ..t, clock: VirtualClock, }
}

///|
/// 真實時鐘是否可用：以已知工作量探測（倍增到最多 4 輪）。
/// 主機若沒有提供時間（或回傳常數），這裡會誠實回 `false`。
pub fn timer16_clock_available() -> Bool {
  let probe = timer16_new()
  let mut work = 200_000
  for _attempt = 0; _attempt < 4; _attempt = _attempt + 1 {
    let t0 = timer16_now_ns(probe)
    let mut acc = 0
    for i = 0; i < work; i = i + 1 {
      acc = acc + i % 7
    }
    let t1 = timer16_now_ns(probe)
    if acc >= 0 && t1 > t0 {
      return true
    }
    work = work * 5
  }
  false
}

///|
/// 目前時間（奈秒）。真實時鐘為毫秒 × 10⁶，並套用單調夾鉗：
/// 讀數若倒退，回報上次值並累計 `regressions`。
pub fn timer16_now_ns(t : Timer16) -> UInt64 {
  t.reads = t.reads + 1
  let raw = match t.clock {
    VirtualClock => t.virt_ms * 1_000_000UL
    RealClock => @env.now() * 1_000_000UL
  }
  if raw < t.last_ns {
    t.regressions = t.regressions + 1
    t.last_ns
  } else {
    t.last_ns = raw
    raw
  }
}

///|
/// 推進虛擬時鐘（僅 `VirtualClock`；真實時鐘忽略）。
pub fn timer16_advance(t : Timer16, ms : UInt64) -> Unit {
  match t.clock {
    VirtualClock => t.virt_ms = t.virt_ms + ms
    RealClock => ()
  }
}

///|
/// 把虛擬時鐘**倒退**（僅 `VirtualClock`；用於驗證單調夾鉗）。
/// 真實時鐘不可回捲，回傳 `false`。
pub fn timer16_rewind(t : Timer16, ms : UInt64) -> Bool {
  match t.clock {
    VirtualClock => {
      t.virt_ms = if ms > t.virt_ms { 0UL } else { t.virt_ms - ms }
      true
    }
    RealClock => false
  }
}

///|
/// 啟動碼錶（已在跑則不重設）。
pub fn timer16_start(t : Timer16) -> Unit {
  if !t.running {
    t.start_ns = timer16_now_ns(t)
    t.running = true
  }
}

///|
/// 停止碼錶，把本段時間累加到 `acc_ns`。
pub fn timer16_stop(t : Timer16) -> Unit {
  if t.running {
    let now = timer16_now_ns(t)
    t.acc_ns = t.acc_ns + (now - t.start_ns)
    t.running = false
  }
}

///|
/// 重設碼錶（保留已收集的樣本與統計）。
pub fn timer16_reset(t : Timer16) -> Unit {
  t.acc_ns = 0UL
  t.running = false
  t.start_ns = timer16_now_ns(t)
  t.lap_mark_ns = t.start_ns
}

///|
/// 目前已累計的時間（奈秒；含正在跑的一段）。
pub fn timer16_elapsed_ns(t : Timer16) -> UInt64 {
  if t.running {
    t.acc_ns + (timer16_now_ns(t) - t.start_ns)
  } else {
    t.acc_ns
  }
}

///|
/// 目前已累計的時間（毫秒，浮點）。
pub fn timer16_elapsed_ms(t : Timer16) -> Double {
  timer16_elapsed_ns(t).to_double() / 1_000_000.0
}

///|
/// 記錄一個樣本（奈秒）到指定標籤（標籤首次出現時建立）。
pub fn timer16_record(t : Timer16, label : String, ns : UInt64) -> Unit {
  let mut idx = -1
  for i = 0; i < t.labels.length(); i = i + 1 {
    if t.labels[i] == label {
      idx = i
    }
  }
  if idx < 0 {
    t.labels.push(label)
    t.samples.push([ns])
  } else {
    t.samples[idx].push(ns)
  }
}

///|
/// 進入具名段落（可任意巢狀；段落結束時 `exit` 會自動記錄耗時）。
pub fn timer16_enter(t : Timer16, label : String) -> Unit {
  t.stack.push((label, timer16_now_ns(t)))
}

///|
/// 離開最內層段落：計算耗時並以該段落的標籤記錄；
/// 回傳耗時（奈秒）。堆疊為空時回傳 `None`。
pub fn timer16_exit(t : Timer16) -> UInt64? {
  let n = t.stack.length()
  if n == 0 {
    return None
  }
  let (label, t0) = t.stack[n - 1]
  t.stack.pop() |> ignore
  let dt = timer16_now_ns(t) - t0
  timer16_record(t, label, dt)
  Some(dt)
}

///|
/// 圈時：記錄自上一個圈時基準（或上次 `start`/`reset`）起的耗時。
pub fn timer16_lap(t : Timer16, label : String) -> UInt64 {
  let now = timer16_now_ns(t)
  let dt = now - t.lap_mark_ns
  t.lap_mark_ns = now
  timer16_record(t, label, dt)
  dt
}

///|
/// 取某標籤的全部樣本（未出現則空陣列）。
pub fn timer16_samples(t : Timer16, label : String) -> Array[UInt64] {
  for i = 0; i < t.labels.length(); i = i + 1 {
    if t.labels[i] == label {
      return t.samples[i]
    }
  }
  []
}

///|
/// 插入排序（`UInt64` 遞增）；樣本數很小（量測標籤通常 < 數百），
/// 故用最簡單且完全確定的實作。
fn sort_u64(a : Array[UInt64]) -> Array[UInt64] {
  let out = Array::make(a.length(), 0UL)
  for i = 0; i < a.length(); i = i + 1 {
    out[i] = a[i]
  }
  for i = 1; i < out.length(); i = i + 1 {
    let v = out[i]
    let mut j = i - 1
    let mut go = true
    while go && j >= 0 {
      if out[j] > v {
        out[j + 1] = out[j]
        j = j - 1
      } else {
        go = false
      }
    }
    out[j + 1] = v
  }
  out
}

///|
/// nearest-rank 百分位：`idx = ceil(p/100·n) − 1`，夾在 `[0, n−1]`。
fn rank_u64(sorted : Array[UInt64], p : Int32) -> UInt64 {
  let n = sorted.length()
  if n == 0 {
    return 0UL
  }
  let raw = (p.to_int64() * n.to_int64() + 99L) / 100L - 1L
  let idx = if raw < 0L {
    0
  } else if raw >= n.to_int64() {
    n - 1
  } else {
    raw.to_int()
  }
  sorted[idx]
}

///|
/// 某標籤的統計量（`count = 0` 時全為 0，不捏造數字）。
pub fn timer16_stat(t : Timer16, label : String) -> TimerStat16 {
  let raw = timer16_samples(t, label)
  let n = raw.length()
  if n == 0 {
    return {
      count: 0,
      total_ns: 0UL,
      min_ns: 0UL,
      max_ns: 0UL,
      mean_ns: 0UL,
      p50_ns: 0UL,
      p90_ns: 0UL,
      p99_ns: 0UL,
    }
  }
  let sorted = sort_u64(raw)
  let mut total = 0UL
  for v in raw {
    total = total + v
  }
  let mean = (total + (n / 2).to_uint64()) / n.to_uint64()
  {
    count: n,
    total_ns: total,
    min_ns: sorted[0],
    max_ns: sorted[n - 1],
    mean_ns: mean,
    p50_ns: rank_u64(sorted, 50),
    p90_ns: rank_u64(sorted, 90),
    p99_ns: rank_u64(sorted, 99),
  }
}

///|
/// 預算檢查：標籤總耗時是否 ≤ `budget_ns`（無樣本時視為通過）。
pub fn timer16_budget(t : Timer16, label : String, budget_ns : UInt64) -> Bool {
  timer16_stat(t, label).total_ns <= budget_ns
}

///|
/// 自適應重複量測：反覆執行 `body`，每次倍增工作量，直到累計耗時
/// 達到 `min_ms`（或 `max_rounds` 用盡），再把總耗時平均到每次執行並
/// 以 `label` 記錄；找到合適重複數後再補量兩批，使統計有 3 個樣本
/// （`count` 為樣本批數，`total_ns` 為每批「每次執行」的估計值）。
///
/// 這是把毫秒級時鐘「借」給微操作的方法：時間只量一次，誤差被
/// 重複次數攤平；報告中一律標明解析度，不宣稱奈秒精度。
pub fn timer16_bench(
  t : Timer16,
  label : String,
  min_ms : UInt64,
  max_rounds : Int32,
  body : () -> Unit,
) -> TimerStat16 {
  let mut reps = 1UL
  let mut chosen = 0UL
  for _round = 0; _round < max_rounds; _round = _round + 1 {
    let dt = bench_batch(t, reps, body)
    if dt >= min_ms * 1_000_000UL {
      chosen = reps
      timer16_record(t, label, dt / reps)
      break
    }
    reps = reps * 2UL
  }
  if chosen == 0UL {
    // 未能量到（工作量太小或時鐘不可用）：保持 `count = 0`，不捏造數字。
    return timer16_stat(t, label)
  }
  // 補量兩批，讓中位數／P90 有意義。若某批在毫秒解析度下量到 0
  // （暖機後變快、時鐘沒跳動），就加倍重複再量，不把 0 記成樣本。
  for _extra = 0; _extra < 2; _extra = _extra + 1 {
    let mut r = chosen
    let mut dt = bench_batch(t, r, body)
    let mut tries = 0
    while dt < 1_000_000UL && tries < 8 {
      r = r * 2UL
      dt = bench_batch(t, r, body)
      tries = tries + 1
    }
    timer16_record(t, label, dt / r)
  }
  timer16_stat(t, label)
}

///|
/// 執行 `reps` 次 `body` 並回傳總耗時（奈秒）。內部的空迴圈避免最佳化。
pub fn bench_batch(t : Timer16, reps : UInt64, body : () -> Unit) -> UInt64 {
  let t0 = timer16_now_ns(t)
  for _i = 0; _i < reps.to_int(); _i = _i + 1 {
    body()
  }
  let dt = timer16_now_ns(t) - t0
  dt
}

///|
/// 把一段時間印成人可讀字串（保留 3 位小數，單位自動選擇）。
pub fn timer16_fmt_ns(ns : UInt64) -> String {
  let v = ns.to_double()
  if v >= 1.0e9 {
    fmt_fixed(v / 1.0e9, 3) + " s"
  } else if v >= 1.0e6 {
    fmt_fixed(v / 1.0e6, 3) + " ms"
  } else if v >= 1.0e3 {
    fmt_fixed(v / 1.0e3, 3) + " µs"
  } else {
    fmt_fixed(v, 0) + " ns"
  }
}

///|
/// 時鐘來源名稱。
pub fn timer16_clock_name(t : Timer16) -> String {
  match t.clock {
    RealClock => "real(@env.now, 1 ms)"
    VirtualClock => "virtual"
  }
}

///|
/// Markdown 表格：每個標籤一列（`count`/`total`/`min`/`p50`/`p90`/`max`）。
pub fn timer16_report_md(t : Timer16) -> String {
  let tbl = MdTable::new([
    "標籤", "樣本數", "總計", "最小", "中位數", "P90", "最大",
  ])
  for label in t.labels {
    let s = timer16_stat(t, label)
    tbl.add([
      "`" + label + "`",
      s.count.to_string(),
      timer16_fmt_ns(s.total_ns),
      timer16_fmt_ns(s.min_ns),
      timer16_fmt_ns(s.p50_ns),
      timer16_fmt_ns(s.p90_ns),
      timer16_fmt_ns(s.max_ns),
    ])
  }
  tbl.render()
}

///|
/// 單行 JSON（CI 可 `grep`；欄位順序固定，故完全確定）。
pub fn timer16_json(t : Timer16) -> String {
  let sb = StringBuilder()
  sb.write_string("{\"clock\":\"" + timer16_clock_name(t) + "\"")
  sb.write_string(
    ",\"reads\":" +
    t.reads.to_string() +
    ",\"regressions\":" +
    t.regressions.to_string(),
  )
  sb.write_string(",\"samples\":[")
  let mut first = true
  for label in t.labels {
    let s = timer16_stat(t, label)
    if !first {
      sb.write_string(",")
    }
    first = false
    sb.write_string(
      "{\"label\":\"" +
      label +
      "\",\"count\":" +
      s.count.to_string() +
      ",\"total_ns\":" +
      s.total_ns.to_string() +
      ",\"p50_ns\":" +
      s.p50_ns.to_string() +
      ",\"p90_ns\":" +
      s.p90_ns.to_string() +
      ",\"max_ns\":" +
      s.max_ns.to_string() +
      "}",
    )
  }
  sb.write_string("]}")
  sb.to_string()
}

// ---------------------------------------------------------------------------
// 憑證：計時器自身的正確性
// ---------------------------------------------------------------------------

///|
/// 計時器憑證（`TimerC`）：
/// (i) **虛擬時鐘精確**：推進 250 ms ⇒ 經過時間恰為 250 ms；
/// (ii) **單調夾鉗**：虛擬時鐘倒退 100 ms 後仍不會讓經過時間減少，
///      且 `regressions` 計數增加；
/// (iii) **統計正確**：已知樣本 `{1,2,3,4,100}` 的 count/total/min/max/mean/p50/p90/p99
///       與手算一致（nearest-rank 完全可對帳）；
/// (iv) **預算判斷**：5 份 1 ms 樣本在 5 ms 預算內通過、在 4 ms 預算外失敗；
/// (v) **自適應重複**：`bench` 在毫秒解析度下仍能量到單次耗時（重複 ≥ 2 次），
///       且真實時鐘在已知工作量下確實前進（主機沒有時鐘時誠實回報 `false`）。
pub fn timer_cert16() -> Cert {
  let t = timer16_virtual()
  timer16_reset(t)
  timer16_start(t)
  timer16_advance(t, 250UL)
  let elapsed = timer16_elapsed_ns(t)
  timer16_stop(t)
  let exact_ok = elapsed == 250_000_000UL &&
    timer16_elapsed_ns(t) == 250_000_000UL
  // (ii) 單調夾鉗
  let regs_before = t.regressions
  let before = timer16_now_ns(t)
  let rewound = timer16_rewind(t, 100UL)
  let after = timer16_now_ns(t)
  // 倒退必須被夾鉗：讀數不前進、且 regressions 增加一次（不隱藏異常）
  let mono_ok = rewound && after == before && t.regressions == regs_before + 1
  let clamped = if after == before && t.regressions == regs_before + 1 {
    0
  } else {
    1
  }
  // (iii) 已知樣本統計
  let s = timer16_virtual()
  for v in [1UL, 2UL, 3UL, 4UL, 100UL] {
    timer16_record(s, "known", v)
  }
  let st = timer16_stat(s, "known")
  let stat_ok = st.count == 5 &&
    st.total_ns == 110UL &&
    st.min_ns == 1UL &&
    st.max_ns == 100UL &&
    st.mean_ns == 22UL &&
    st.p50_ns == 3UL &&
    st.p90_ns == 100UL &&
    st.p99_ns == 100UL
  // (iv) 預算
  let b = timer16_virtual()
  for _i = 0; _i < 5; _i = _i + 1 {
    timer16_record(b, "unit", 1_000_000UL)
  }
  let budget_ok = timer16_budget(b, "unit", 5_000_000UL) &&
    !timer16_budget(b, "unit", 4_000_000UL)
  // (v) 自適應重複 + 真實時鐘
  let real_ok = timer16_clock_available()
  let r = timer16_new()
  let bench_stat = timer16_bench(r, "spin", 2UL, 20, fn() {
    let mut acc = 0
    for i = 0; i < 1000; i = i + 1 {
      acc = acc + i % 13
    }
    if acc < 0 {
      println("unreachable")
    }
  })
  let bench_ok = bench_stat.count == 3 && bench_stat.p50_ns > 0UL
  {
    holds: exact_ok &&
    mono_ok &&
    clamped == 0 &&
    stat_ok &&
    budget_ok &&
    real_ok &&
    bench_ok,
    slack: if exact_ok && mono_ok && stat_ok && budget_ok && real_ok && bench_ok {
      1.0
    } else {
      -1.0
    },
    note: "虛擬時鐘 250 ms 精確=" +
    exact_ok.to_string() +
    "；單調夾鉗後 " +
    before.to_string() +
    "→" +
    after.to_string() +
    "（regressions " +
    regs_before.to_string() +
    "→" +
    t.regressions.to_string() +
    "）；統計 {1,2,3,4,100} → mean " +
    st.mean_ns.to_string() +
    " / p50 " +
    st.p50_ns.to_string() +
    " / p90 " +
    st.p90_ns.to_string() +
    "；預算 5/4 ms 判斷=" +
    budget_ok.to_string() +
    "；主機時鐘可用=" +
    real_ok.to_string() +
    "；自適應量測 " +
    timer16_fmt_ns(bench_stat.p50_ns) +
    "/次（3 批，P90 " +
    timer16_fmt_ns(bench_stat.p90_ns) +
    "）",
    witness: [
      if exact_ok {
        1.0
      } else {
        0.0
      },
      if stat_ok {
        1.0
      } else {
        0.0
      },
      if bench_ok {
        1.0
      } else {
        0.0
      },
    ],
  }
}
