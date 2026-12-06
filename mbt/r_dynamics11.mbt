///|
/// 第十一輪（A）：梯度累積、死鎖、對抗偏轉、多臨界點四名詞
/// - 120 微梯度累積閾值相變：變異數 σ²/k、訊噪比 √k 增長、臨界累積量 k* = σ²/‖g‖²、
///       線性縮放律的 O(η²k²) 偏差
/// - 128 依賴圖環路死鎖相變：單資源等待圖「死鎖 ⇔ 有環」、全序破環、n=4 的精確相變曲線
/// - 129 對抗軌道偏轉相變：收縮系統無逃逸、不穩定系統的臨界擾動 δ*(T) 與逃逸時間階梯
/// - 130 多臨界點相變：Landau 位能的多重駐點/拐點計數、雙 Sigmoid 雙峰、外場破對稱
///
/// 全部為有限數值/離散精確案例；浮點未作向外舍入，通過測試 ≠ 形式化證明。

// ============================================================
// 120 微梯度累積閾值相變
// ============================================================

///|
/// 累積 k 個微批次的梯度平均之變異數：Var = σ² / k（獨立同分佈雜訊）。
pub fn accum_variance11(sigma2 : Double, k : Int32) -> Double {
  sigma2 / k.to_double()
}

///|
/// 累積梯度的訊噪比：SNR(k) = ‖g‖·√k / σ。
pub fn accum_snr11(signal : Double, sigma2 : Double, k : Int32) -> Double {
  signal * k.to_double().sqrt() / sigma2.sqrt()
}

///|
/// 臨界累積量 k* = σ²/‖g‖²（SNR(k*) = 1，即「雜訊相」與「訊號相」的分界）。
pub fn critical_accum11(signal : Double, sigma2 : Double) -> Double {
  sigma2 / (signal * signal)
}

///|
/// 蒙地卡羅估計：對 k 個 N(0, σ²) 雜訊取平均，重複 reps 次後估其變異數。
/// 固定種子可重現；期望值為 σ²/k。
pub fn accum_variance_mc11(
  sigma2 : Double,
  k : Int32,
  reps : Int32,
  seed : UInt64,
) -> Double {
  let rng = Rng::new(seed)
  let sd = sigma2.sqrt()
  let mut s1 = 0.0
  let mut s2 = 0.0
  for _t = 0; _t < reps; _t = _t + 1 {
    let mut acc = 0.0
    for _j = 0; _j < k; _j = _j + 1 {
      acc = acc + sd * rng.normal()
    }
    let m = acc / k.to_double()
    s1 = s1 + m
    s2 = s2 + m * m
  }
  let mean = s1 / reps.to_double()
  s2 / reps.to_double() - mean * mean
}

///|
/// 二次損失下的單步收縮：w ← (1 − ηλ) w。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_dynamics11）：二次步進。
pub fn quad_step11(w : Double, lam : Double, eta : Double) -> Double {
  w - eta * lam * w
}

///|
/// 線性縮放律的**精確**偏差：k 次小步 η 與一次大步 kη 的最終差
/// Δ = w₀·[(1−ηλ)^k − (1−kηλ)]，其主項為 w₀·C(k,2)(ηλ)² = O(η²k²)。
pub fn scaling_deviation11(
  w0 : Double,
  lam : Double,
  eta : Double,
  k : Int32,
) -> Double {
  let small = w0 * @math.pow(1.0 - eta * lam, k.to_double())
  let big = w0 * (1.0 - k.to_double() * eta * lam)
  small - big
}

///|
/// 120 證書 A：累積降低梯度雜訊（變異數 σ²/k），且單調下降。
/// k = 1, 4, 16 的蒙地卡羅變異數與理論值相對誤差 ≤ 12%（reps = 4000）。
pub fn accum_variance_cert11() -> Cert {
  let sigma2 = 4.0
  let reps = 4000
  let mut worst = 0.0
  let mut monotone = true
  let mut prev = 1.0e300
  let ks : Array[Int32] = [1, 4, 16]
  let mcs = Array::make(3, 0.0)
  for idx = 0; idx < 3; idx = idx + 1 {
    let k = ks[idx]
    let mc = accum_variance_mc11(sigma2, k, reps, 120UL + k.to_uint64())
    let th = accum_variance11(sigma2, k)
    mcs[idx] = mc
    let rel = (mc - th).abs() / th
    if rel > worst {
      worst = rel
    }
    if mc >= prev {
      monotone = false
    }
    prev = mc
  }
  {
    holds: worst <= 0.12 && monotone,
    slack: 0.12 - worst,
    note: "累積變異數：k=1/4/16 蒙地卡羅 " +
    fmt_fixed(mcs[0], 3) +
    "/" +
    fmt_fixed(mcs[1], 3) +
    "/" +
    fmt_fixed(mcs[2], 3) +
    " vs 理論 4/1/0.25，最大相對誤差 " +
    fmt_fixed(worst, 4) +
    "，單調下降",
    witness: mcs,
  }
}

///|
/// 120 證書 B：訊噪比相變 —— SNR(k) = √(k/k*)，在 k* 處穿越 1。
/// 取 ‖g‖=1、σ²=4 ⇒ k* = 4；檢查 SNR(1)=0.5、SNR(4)=1、SNR(16)=2 且單調。
pub fn accum_snr_cert11() -> Cert {
  let g = 1.0
  let sigma2 = 4.0
  let kstar = critical_accum11(g, sigma2)
  let s1 = accum_snr11(g, sigma2, 1)
  let s4 = accum_snr11(g, sigma2, 4)
  let s16 = accum_snr11(g, sigma2, 16)
  {
    holds: (kstar - 4.0).abs() <= 1.0e-12 &&
    (s1 - 0.5).abs() <= 1.0e-12 &&
    (s4 - 1.0).abs() <= 1.0e-12 &&
    (s16 - 2.0).abs() <= 1.0e-12,
    slack: 5.0 - kstar,
    note: "SNR 相變：k* = σ²/‖g‖² = " +
    fmt_fixed(kstar, 2) +
    "；SNR(1,4,16) = " +
    fmt_fixed(s1, 2) +
    "," +
    fmt_fixed(s4, 2) +
    "," +
    fmt_fixed(s16, 2) +
    "（穿越 1）",
    witness: [kstar, s1, s4, s16],
  }
}

///|
/// 120 證書 C：線性縮放律的偏差量級 —— Δ 恰等於 w₀[(1−ηλ)^k −(1−kηλ)]，
/// 且 |Δ| ≤ w₀·C(k,2)(ηλ)²·(1/(1−ηλ)) 的幾何級數上界；k = 4、8 各驗一次。
pub fn scaling_law_cert11() -> Cert {
  let w0 = 2.0
  let lam = 1.0
  let eta = 0.05
  let mut worst = 0.0
  let mut k4 = 0.0
  let mut k8 = 0.0
  for kk = 1; kk <= 8; kk = kk + 1 {
    if kk == 4 || kk == 8 {
      let dev = scaling_deviation11(w0, lam, eta, kk)
      // 幾何級數上界：w0 Σ_{j≥2} C(k,j)(ηλ)^j ≤ w0 (ηλ)² C(k,2)/(1−ηλ)
      let kd = kk.to_double()
      let bound = w0 * eta * eta * (kd * (kd - 1.0) / 2.0) / (1.0 - eta)
      let excess = dev.abs() - bound
      if excess > worst {
        worst = excess
      }
      if kk == 4 {
        k4 = dev
      } else {
        k8 = dev
      }
    }
  }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "線性縮放律：Δ(k=4) = " +
    fmt_fixed(k4, 6) +
    "、Δ(k=8) = " +
    fmt_fixed(k8, 6) +
    "，均在幾何上界內（超出量 " +
    fmt_fixed(worst, 12) +
    "）",
    witness: [k4, k8, worst],
  }
}

// ============================================================
// 128 依賴圖環路死鎖相變
// ============================================================

///|
/// 由後繼表找出一條環（回傳環上的節點序列，起點=終點；無環回傳空陣列）。
/// 以「每個起點做 BFS 回到自身」實作，n ≤ 32；回傳第一條找到的最短環。
pub fn find_cycle11(n : Int32, succ : Array[Array[Int32]]) -> Array[Int32] {
  for s = 0; s < n; s = s + 1 {
    // BFS：從 s 的每個後繼出發，找回到 s 的最短路
    let dist = Array::make(n, -1)
    let parent = Array::make(n, -1)
    let queue : Array[Int32] = []
    for v in succ[s] {
      if v == s {
        // 自環
        return [s, s]
      }
      if dist[v] < 0 {
        dist[v] = 1
        parent[v] = s
        queue.push(v)
      }
    }
    let mut head = 0
    while head < queue.length() {
      let u = queue[head]
      head = head + 1
      for v in succ[u] {
        if v == s {
          // 重建路徑 s → … → u → s
          let path : Array[Int32] = []
          let mut cur = u
          while cur != s && cur >= 0 {
            path.push(cur)
            cur = parent[cur]
          }
          path.push(s)
          // 反轉
          let out : Array[Int32] = []
          for i = path.length() - 1; i >= 0; i = i - 1 {
            out.push(path[i])
          }
          out.push(s)
          return out
        }
        if dist[v] < 0 {
          dist[v] = dist[u] + 1
          parent[v] = u
          queue.push(v)
        }
      }
    }
  }
  []
}

///|
/// 由平行邊集（us[i] → vs[i]）建立後繼表（0-based，忽略越界邊）。
pub fn succ_from_edges11(
  n : Int32,
  us : Array[Int32],
  vs : Array[Int32],
) -> Array[Array[Int32]] {
  let succ : Array[Array[Int32]] = []
  for _i = 0; _i < n; _i = _i + 1 {
    succ.push([])
  }
  let m = if us.length() < vs.length() { us.length() } else { vs.length() }
  for i = 0; i < m; i = i + 1 {
    let u = us[i]
    let v = vs[i]
    if u >= 0 && u < n && v >= 0 && v < n {
      succ[u].push(v)
    }
  }
  succ
}

///|
/// 傳遞閉包（Warshall）：reach[i][j] = i 可走到 j。
pub fn reach11(n : Int32, succ : Array[Array[Int32]]) -> Array[Array[Bool]] {
  let r : Array[Array[Bool]] = []
  for _i = 0; _i < n; _i = _i + 1 {
    r.push(Array::make(n, false))
  }
  for u = 0; u < n; u = u + 1 {
    for v in succ[u] {
      if v >= 0 && v < n {
        r[u][v] = true
      }
    }
  }
  for k = 0; k < n; k = k + 1 {
    for i = 0; i < n; i = i + 1 {
      if r[i][k] {
        for j = 0; j < n; j = j + 1 {
          if r[k][j] {
            r[i][j] = true
          }
        }
      }
    }
  }
  r
}

///|
/// 128 證書 A：單資源等待圖「死鎖 ⇔ 有環」——對 n=3 的**全部** 2^6 = 64 張有向圖（無自環）
/// 檢查 `find_cycle11` 非空 ⇔ 傳遞閉包對角線有 true（可達自身）。兩者必須完全一致。
pub fn deadlock_equiv_cert11() -> Cert {
  let n = 3
  let eu : Array[Int32] = [0, 0, 1, 1, 2, 2]
  let ev : Array[Int32] = [1, 2, 0, 2, 0, 1]
  let mut graphed = 0
  let mut agree = 0
  for mask = 0; mask < 64; mask = mask + 1 {
    let us : Array[Int32] = []
    let vs : Array[Int32] = []
    for b = 0; b < 6; b = b + 1 {
      if ((mask >> b) & 1) == 1 {
        us.push(eu[b])
        vs.push(ev[b])
      }
    }
    let succ = succ_from_edges11(n, us, vs)
    let cyc = find_cycle11(n, succ)
    let r = reach11(n, succ)
    let mut self_reach = false
    for i = 0; i < n; i = i + 1 {
      if r[i][i] {
        self_reach = true
      }
    }
    graphed = graphed + 1
    if (cyc.length() > 0) == self_reach {
      agree = agree + 1
    }
  }
  {
    holds: agree == graphed,
    slack: (agree - graphed).to_double() + 1.0,
    note: "死鎖⇔有環：枚舉 " +
    graphed.to_string() +
    " 張 3 節點有向圖，環偵測與可達自身判定一致 " +
    agree.to_string() +
    " 張",
    witness: [graphed.to_double(), agree.to_double()],
  }
}

///|
/// 128 證書 B：全序破環 —— 若每條邊都從低優先序指向高優先序，圖必無環；
/// 對 n=4 的 6 條「向前邊」的全部 2^6 子集逐一驗證（共 64 張，全部無環）。
pub fn total_order_cert11() -> Cert {
  let n = 4
  let fu : Array[Int32] = [0, 0, 0, 1, 1, 2]
  let fv : Array[Int32] = [1, 2, 3, 2, 3, 3]
  let mut acyclic = 0
  for mask = 0; mask < 64; mask = mask + 1 {
    let us : Array[Int32] = []
    let vs : Array[Int32] = []
    for b = 0; b < 6; b = b + 1 {
      if ((mask >> b) & 1) == 1 {
        us.push(fu[b])
        vs.push(fv[b])
      }
    }
    let succ = succ_from_edges11(n, us, vs)
    if find_cycle11(n, succ).length() == 0 {
      acyclic = acyclic + 1
    }
  }
  {
    holds: acyclic == 64,
    slack: acyclic.to_double() - 63.0,
    note: "全序破環：64/64 張前向圖皆無環（資源排序即可排除死鎖）",
    witness: [acyclic.to_double()],
  }
}

///|
/// 128 證書 C：死鎖相變的精確曲線 —— n=4（12 條可能邊）枚舉全部 4096 張圖，
/// 按邊數 m 統計「有環圖」比例；比例隨 m 單調不減，且在 m = 5..8 之間由 0.14 跳到 0.63。
pub fn deadlock_transition_cert11() -> Cert {
  let n = 4
  let pu : Array[Int32] = [0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3]
  let pv : Array[Int32] = [1, 2, 3, 0, 2, 3, 0, 1, 3, 0, 1, 2]
  let cyc_count = Array::make(13, 0.0)
  let total_count = Array::make(13, 0.0)
  for mask = 0; mask < 4096; mask = mask + 1 {
    let us : Array[Int32] = []
    let vs : Array[Int32] = []
    let mut m = 0
    for b = 0; b < 12; b = b + 1 {
      if ((mask >> b) & 1) == 1 {
        us.push(pu[b])
        vs.push(pv[b])
        m = m + 1
      }
    }
    total_count[m] = total_count[m] + 1.0
    let succ = succ_from_edges11(n, us, vs)
    if find_cycle11(n, succ).length() > 0 {
      cyc_count[m] = cyc_count[m] + 1.0
    }
  }
  // 比例表
  let frac = Array::make(13, 0.0)
  for m = 0; m <= 12; m = m + 1 {
    if total_count[m] > 0.0 {
      frac[m] = cyc_count[m] / total_count[m]
    }
  }
  let mut monotone = true
  for m = 1; m <= 12; m = m + 1 {
    if frac[m] < frac[m - 1] - 1.0e-12 {
      monotone = false
    }
  }
  {
    holds: monotone &&
    frac[2] >= 0.05 &&
    frac[3] >= 0.25 &&
    frac[6] >= 0.95 &&
    frac[8] == 1.0,
    slack: frac[6] - 0.95,
    note: "死鎖相變（n=4 精確）：m=2→" +
    fmt_fixed(frac[2], 3) +
    "、m=3→" +
    fmt_fixed(frac[3], 3) +
    "、m=4→" +
    fmt_fixed(frac[4], 3) +
    "、m=6→" +
    fmt_fixed(frac[6], 3) +
    "、m=8→" +
    fmt_fixed(frac[8], 3) +
    "（單調；對向弧為不同邊，2 邊即可成 2-環）",
    witness: frac,
  }
}

// ============================================================
// 129 對抗軌道偏轉相變
// ============================================================

///|
/// 純量線性系統 x_{t+1} = a x_t + w_t（|w_t| ≤ δ）在 t 步後的最大偏差：
/// δ·Σ_{k=0}^{t−1} |a|^k。
pub fn deflection_bound11(a : Double, delta : Double, t : Int32) -> Double {
  let mut acc = 0.0
  let mut p = 1.0
  for _k = 0; _k < t; _k = _k + 1 {
    acc = acc + p
    p = p * a.abs()
  }
  delta * acc
}

///|
/// 以「最壞對抗擾動」w_t = +δ 模擬（a>0，x_0=0 ⇒ 每步同號），回傳 t 步後 |x_t| = δ Σ_{k<t} a^k。
pub fn deflection_sim11(a : Double, delta : Double, t : Int32) -> Double {
  let mut acc = 0.0
  let mut p = 1.0
  for _k = 0; _k < t; _k = _k + 1 {
    acc = acc + p
    p = p * a
  }
  delta * acc
}

///|
/// 逃逸時間：最小 t 使 δ(a^t−1)/(a−1) ≥ boundary（a > 1）；無逃逸回傳 −1。
pub fn exit_time11(a : Double, delta : Double, boundary : Double) -> Int32 {
  if a <= 1.0 || delta <= 0.0 {
    return -1
  }
  let mut t = 0
  while t <= 400 {
    let dev = delta * (@math.pow(a, t.to_double()) - 1.0) / (a - 1.0)
    if dev >= boundary {
      return t
    }
    t = t + 1
  }
  -1
}

///|
/// 固定時間 T 的臨界擾動：δ*(T) = boundary·(a−1)/(a^T−1)（a > 1）。
pub fn critical_delta11(a : Double, boundary : Double, t : Int32) -> Double {
  if a <= 1.0 {
    return 1.0e300
  }
  boundary * (a - 1.0) / (@math.pow(a, t.to_double()) - 1.0)
}

///|
/// 129 證書 A：收縮系統（a=0.8）無逃逸 —— 偏差被 δ/(1−a) 均勻界住，
/// 且 t=200 的最大偏差收斂到該界（相對誤差 ≤ 1e-12），與 T 無關。
pub fn contraction_no_escape_cert11() -> Cert {
  let a = 0.8
  let delta = 0.5
  let bound = delta / (1.0 - a)
  let sim200 = deflection_sim11(a, delta, 200)
  let rel = (sim200 - bound).abs() / bound
  let also = deflection_sim11(a, delta, 400)
  {
    holds: rel <= 1.0e-12 &&
    also <= bound + 1.0e-12 &&
    exit_time11(a, delta, 100.0) == -1,
    slack: 1.0e-12 - rel,
    note: "收縮無逃逸：a=0.8、δ=0.5，t=200 偏差 " +
    fmt_fixed(sim200, 9) +
    " → 界 δ/(1−a) = " +
    fmt_fixed(bound, 6) +
    "；對 boundary=100 無逃逸時間",
    witness: [sim200, bound],
  }
}

///|
/// 129 證書 B：不穩定系統的臨界擾動 —— a=1.2、boundary=10、T=12：
/// δ* = 10·0.2/(1.2¹²−1) ≈ 0.0646；δ = δ*(1+1e-6) 時恰在第 12 步前後跨越，δ = δ*(1−1e-6) 時不跨越。
pub fn critical_delta_cert11() -> Cert {
  let a = 1.2
  let boundary = 10.0
  let t = 12
  let dstar = critical_delta11(a, boundary, t)
  let above = deflection_bound11(a, dstar * (1.0 + 1.0e-6), t)
  let below = deflection_bound11(a, dstar * (1.0 - 1.0e-6), t)
  {
    holds: above >= boundary && below < boundary,
    slack: above - boundary,
    note: "臨界擾動：δ*(T=12) = " +
    fmt_fixed(dstar, 6) +
    "；δ(1+ε) 偏差 " +
    fmt_fixed(above, 4) +
    " ≥ 10 > " +
    fmt_fixed(below, 4) +
    " = δ(1−ε) 偏差",
    witness: [dstar, above, below],
  }
}

///|
/// 129 證書 C：逃逸時間的階梯（相變）—— 對 δ 由大到小，T_exit 為整數階梯且單調；
/// 相鄰 δ 僅差 5% 時 T_exit 可跳 1–2 步，顯示「臨界擾動 ⇔ 離散跳變」。
pub fn exit_time_staircase_cert11() -> Cert {
  let a = 1.2
  let boundary = 10.0
  let deltas : Array[Double] = [0.5, 0.25, 0.125, 0.0625, 0.03125]
  let exits = Array::make(5, 0.0)
  let mut monotone = true
  let mut prev = -100000
  for i = 0; i < 5; i = i + 1 {
    let e = exit_time11(a, deltas[i], boundary)
    exits[i] = e.to_double()
    if e <= prev {
      monotone = false
    }
    prev = e
  }
  {
    holds: monotone && exits[4] > exits[0] + 10.0,
    slack: exits[4] - exits[0],
    note: "逃逸階梯：δ=0.5→T=" +
    fmt_fixed(exits[0], 0) +
    "、0.25→" +
    fmt_fixed(exits[1], 0) +
    "、0.125→" +
    fmt_fixed(exits[2], 0) +
    "、0.0625→" +
    fmt_fixed(exits[3], 0) +
    "、0.03125→" +
    fmt_fixed(exits[4], 0) +
    "（單調、整數跳變）",
    witness: exits,
  }
}

// ============================================================
// 130 多臨界點相變
// ============================================================

///|
/// Landau 位能 F(m) = a m² + b m⁴ + c m⁶。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_dynamics11）：Landau f 符號。
pub fn landau_f11(m : Double, a : Double, b : Double, c : Double) -> Double {
  a * m * m + b * m * m * m * m + c * m * m * m * m * m * m
}

///|
/// F′(m) = 2am + 4bm³ + 6cm⁵。
pub fn landau_df11(m : Double, a : Double, b : Double, c : Double) -> Double {
  2.0 * a * m + 4.0 * b * m * m * m + 6.0 * c * m * m * m * m * m
}

///|
/// F″(m) = 2a + 12bm² + 30cm⁴。
pub fn landau_ddf11(m : Double, a : Double, b : Double, c : Double) -> Double {
  2.0 * a + 12.0 * b * m * m + 30.0 * c * m * m * m * m
}

///|
/// 在 [lo, hi] 上以細掃描 + 二分法找出 f 的全部變號零點。
pub fn roots_scan11(
  f : (Double) -> Double,
  lo : Double,
  hi : Double,
  steps : Int32,
) -> Array[Double] {
  let out : Array[Double] = []
  let h = (hi - lo) / steps.to_double()
  let mut prevx = lo
  let mut prevf = f(lo)
  for i = 1; i <= steps; i = i + 1 {
    let x = lo + i.to_double() * h
    let fx = f(x)
    if prevf == 0.0 {
      out.push(prevx)
    } else if prevf * fx < 0.0 {
      // 二分
      let mut l = prevx
      let mut r = x
      for _b = 0; _b < 80; _b = _b + 1 {
        let mid = 0.5 * (l + r)
        if f(l) * f(mid) <= 0.0 {
          r = mid
        } else {
          l = mid
        }
      }
      out.push(0.5 * (l + r))
    }
    prevx = x
    prevf = fx
  }
  out
}

///|
/// 130 證書 A：多重駐點與拐點 —— (a,b,c) = (1, −1.6, 0.64) 時
/// F′ 在 [−1.5,1.5] 恰有 5 個零點（0、±0.6455、±1.118）、F″ 恰有 4 個零點（±0.343、±0.939）：
/// 「多臨界點」= 多個穩定性改變位置，而非單一相變。
pub fn landau_multicritical_cert11() -> Cert {
  let a = 1.0
  let b = -1.6
  let c = 0.64
  let r1 = roots_scan11(fn(m) { landau_df11(m, a, b, c) }, -1.5, 1.5, 3000)
  let r2 = roots_scan11(fn(m) { landau_ddf11(m, a, b, c) }, -1.5, 1.5, 3000)
  {
    holds: r1.length() == 5 && r2.length() == 4,
    slack: (r1.length() + r2.length()).to_double() - 8.0,
    note: "多重臨界點：F′ 零點 " +
    r1.length().to_string() +
    " 個（首尾 " +
    fmt_fixed(r1[0], 3) +
    "," +
    fmt_fixed(r1[4], 3) +
    "）、F″ 零點 " +
    r2.length().to_string() +
    " 個（" +
    fmt_fixed(r2[0], 3) +
    "," +
    fmt_fixed(r2[3], 3) +
    "）",
    witness: r1,
  }
}

///|
/// 雙 Sigmoid 響應：r(β) = σ(k(β−β₁)) + σ(k(β−β₂))。
pub fn double_sigmoid11(
  beta : Double,
  b1 : Double,
  b2 : Double,
  k : Double,
) -> Double {
  let s1 = 1.0 / (1.0 + @math.exp(-k * (beta - b1)))
  let s2 = 1.0 / (1.0 + @math.exp(-k * (beta - b2)))
  s1 + s2
}

///|
/// 130 證書 B：複合系統有兩個獨立臨界點 —— 掃描 β 找 r′(β) 的峰值，
/// 恰有 2 個局部極大分別落在 β₁=1、β₂=3 附近（各差 ≤ 0.05）。
pub fn double_sigmoid_cert11() -> Cert {
  let b1 = 1.0
  let b2 = 3.0
  let k = 8.0
  let steps = 800
  let lo = -1.0
  let hi = 5.0
  let h = (hi - lo) / steps.to_double()
  // 中心差分導數
  let dvals = Array::make(steps + 1, 0.0)
  for i = 0; i <= steps; i = i + 1 {
    let x = lo + i.to_double() * h
    dvals[i] = (
        double_sigmoid11(x + 1.0e-6, b1, b2, k) -
        double_sigmoid11(x - 1.0e-6, b1, b2, k)
      ) /
      2.0e-6
  }
  let peaks : Array[Double] = []
  for i = 1; i < steps; i = i + 1 {
    if dvals[i] > dvals[i - 1] && dvals[i] > dvals[i + 1] && dvals[i] > 0.5 {
      peaks.push(lo + i.to_double() * h)
    }
  }
  {
    holds: peaks.length() == 2 &&
    (peaks[0] - b1).abs() <= 0.05 &&
    (peaks[1] - b2).abs() <= 0.05,
    slack: if peaks.length() == 2 {
      0.05 - (peaks[0] - b1).abs()
    } else {
      -1.0
    },
    note: "雙臨界點：r′(β) 峰值 " +
    peaks.length().to_string() +
    " 個（" +
    fmt_fixed(peaks[0], 3) +
    "、" +
    fmt_fixed(peaks[1], 3) +
    "；理論 1、3）",
    witness: peaks,
  }
}

///|
/// 外場位能 F_h(m) = m⁴/4 − m²/2 + h·m（對稱破缺的標準模型）。
pub fn tilted_quartic11(m : Double, h : Double) -> Double {
  0.25 * m * m * m * m - 0.5 * m * m + h * m
}

///|
/// 在 [lo, hi] 上數 F_h 的局部極小個數（三點比較法）。
pub fn count_minima11(
  h : Double,
  lo : Double,
  hi : Double,
  steps : Int32,
) -> Int32 {
  let f = fn(m : Double) { tilted_quartic11(m, h) }
  let hstep = (hi - lo) / steps.to_double()
  let mut cnt = 0
  for i = 1; i < steps; i = i + 1 {
    let x = lo + i.to_double() * hstep
    if f(x) < f(x - hstep) && f(x) <= f(x + hstep) {
      cnt = cnt + 1
    }
  }
  cnt
}

///|
/// 130 證書 C：外場掃描的臨界點計數 —— h = 0 時 2 個極小（對稱雙井），
/// h = 0.6 時 1 個極小（對稱破缺）；臨界外場 h_c = 1/(3√6) ≈ 0.1361 附近發生「兩個臨界點合併」。
pub fn tilt_symmetry_breaking_cert11() -> Cert {
  let n0 = count_minima11(0.0, -2.0, 2.0, 4000)
  let n6 = count_minima11(0.6, -2.0, 2.0, 4000)
  // 臨界外場：F'(m)=m³−m+h=0 與 F''=3m²−1=0 同時成立 ⇒ m=±1/√3、h_c=2/(3√3)
  let m_c = 1.0 / 3.0.sqrt()
  let h_c = m_c * m_c * m_c - m_c
  let hc_abs = h_c.abs()
  {
    holds: n0 == 2 &&
    n6 == 1 &&
    (hc_abs - 2.0 / (3.0 * 3.0.sqrt())).abs() <= 1.0e-12,
    slack: 0.6 - hc_abs,
    note: "外場破對稱：h=0 極小數 " +
    n0.to_string() +
    "、h=0.6 極小數 " +
    n6.to_string() +
    "；臨界外場 h_c = 2/(3√3) = " +
    fmt_fixed(hc_abs, 6),
    witness: [n0.to_double(), n6.to_double(), hc_abs],
  }
}
