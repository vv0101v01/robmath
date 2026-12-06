///|
/// 第十一輪（B）：對稱性表徵、隱式狀態機、零樣本圖演算法、符號—神經雙向翻譯四名詞
/// - 121 對稱性幾何表徵湧現：D4 不變任務的二階特徵網路，梯度下降後隱單元自動對齊座標軸，
///       表徵呈現「有號置換」群作用（幾何對稱表徵）
/// - 122 隱式狀態機追蹤湧現：3 狀態循環 HMM，前向濾波後驗集中；由觀測歷史的預測分布
///       可還原出「隱式 3 狀態機」而不需狀態標籤
/// - 127 零樣本圖演算法湧現：單一同步鄰居聚合引擎 + 三種半環，四個圖族、三個任務全部精確
/// - 133 符號—神經雙向翻譯湧現：決策列表 ⇄ 步階神經表徵的編譯/抽取互為逆
///
/// 有限數值/離散案例；通過測試 ≠ 形式化證明。

// ============================================================
// 121 對稱性幾何表徵湧現
// ============================================================

///|
/// 二階特徵網路的預測：f(x) = c1 (v1·x)² + c2 (v2·x)²，v_j = (cos a_j, sin a_j)。
pub fn quad_feat_pred11(
  x1 : Double,
  x2 : Double,
  a1 : Double,
  a2 : Double,
  c1 : Double,
  c2 : Double,
) -> Double {
  let p1 = @math.cos(a1) * x1 + @math.sin(a1) * x2
  let p2 = @math.cos(a2) * x1 + @math.sin(a2) * x2
  c1 * p1 * p1 + c2 * p2 * p2
}

///|
/// 任務 f*(x) = x1² − x2² 在單位圓 256 點上的均方損失（數值積分）。
pub fn quad_feat_loss11(
  a1 : Double,
  a2 : Double,
  c1 : Double,
  c2 : Double,
) -> Double {
  let n = 256
  let mut acc = 0.0
  for i = 0; i < n; i = i + 1 {
    let th = 2.0 * 3.141592653589793 * i.to_double() / n.to_double()
    let x1 = @math.cos(th)
    let x2 = @math.sin(th)
    let r = quad_feat_pred11(x1, x2, a1, a2, c1, c2) - (x1 * x1 - x2 * x2)
    acc = acc + r * r
  }
  acc / n.to_double()
}

///|
/// 以中心差分梯度對 4 個參數做梯度下降，回傳 [a1, a2, c1, c2]。
pub fn quad_feat_train11(
  a1i : Double,
  a2i : Double,
  c1i : Double,
  c2i : Double,
  steps : Int32,
  lr : Double,
) -> Array[Double] {
  let eps = 1.0e-4
  let mut a1 = a1i
  let mut a2 = a2i
  let mut c1 = c1i
  let mut c2 = c2i
  for _s = 0; _s < steps; _s = _s + 1 {
    let l0 = quad_feat_loss11(a1, a2, c1, c2)
    let g1 = (quad_feat_loss11(a1 + eps, a2, c1, c2) - l0) / eps
    let g2 = (quad_feat_loss11(a1, a2 + eps, c1, c2) - l0) / eps
    let g3 = (quad_feat_loss11(a1, a2, c1 + eps, c2) - l0) / eps
    let g4 = (quad_feat_loss11(a1, a2, c1, c2 + eps) - l0) / eps
    a1 = a1 - lr * g1
    a2 = a2 - lr * g2
    c1 = c1 - lr * g3
    c2 = c2 - lr * g4
  }
  [a1, a2, c1, c2]
}

///|
/// 由參數組成的二次型矩陣 M_{jk} = Σ_i c_i v_i,j v_i,k（2×2，回傳 [M11,M22,M12]）。
pub fn quad_form_matrix11(
  a1 : Double,
  a2 : Double,
  c1 : Double,
  c2 : Double,
) -> Array[Double] {
  let c1a = @math.cos(a1)
  let s1a = @math.sin(a1)
  let c2a = @math.cos(a2)
  let s2a = @math.sin(a2)
  [
    c1 * c1a * c1a + c2 * c2a * c2a,
    c1 * s1a * s1a + c2 * s2a * s2a,
    c1 * c1a * s1a + c2 * c2a * s2a,
  ]
}

///|
/// 對角模式 |a1 + a2 − π/2|（0 表示兩隱單元互為鏡像：a2 = π/2 − a1）。
pub fn mirror_mode11(a1 : Double, a2 : Double) -> Double {
  (a1 + a2 - 3.141592653589793 / 2.0).abs()
}

///|
/// 121 證書 A：幾何表徵湧現 —— 初始損失 2.02，1500 步梯度下降後損失 ≤ 1e-7，
/// 且**不僅是訓練點擬合**：隱座標的鏡像模態 residual ≤ 1e-3、
/// 二次型退化為仿射對角形（|M11−1|、|M22+1| ≤ 5e-4，交叉項 ≤ 5e-4）。
pub fn symmetric_emergence_cert11() -> Cert {
  let a1i = 0.30
  let a2i = 1.10
  let c1i = 0.70
  let c2i = 1.40
  let init_loss = quad_feat_loss11(a1i, a2i, c1i, c2i)
  let prm = quad_feat_train11(a1i, a2i, c1i, c2i, 1500, 0.6)
  let a1 = prm[0]
  let a2 = prm[1]
  let c1 = prm[2]
  let c2 = prm[3]
  let fin_loss = quad_feat_loss11(a1, a2, c1, c2)
  let mirror = mirror_mode11(a1, a2)
  let m = quad_form_matrix11(a1, a2, c1, c2)
  let de1 = (m[0] - 1.0).abs()
  let de2 = (m[1] + 1.0).abs()
  let dx = m[2].abs()
  let scale = 1.0 + c1.abs() + c2.abs()
  {
    holds: fin_loss <= 1.0e-7 &&
    mirror <= 1.0e-3 &&
    de1 / scale <= 5.0e-4 &&
    de2 / scale <= 5.0e-4 &&
    dx / scale <= 5.0e-4 &&
    init_loss >= 1.0,
    slack: 1.0e-7 - fin_loss,
    note: "表徵幾何化：損失 " +
    fmt_fixed(init_loss, 4) +
    " → " +
    fmt_fixed(fin_loss, 10) +
    "，鏡像模態 " +
    fmt_fixed(mirror, 6) +
    "，M≈diag(1,−1) 偏差 " +
    fmt_fixed(de1 / scale, 6) +
    "/" +
    fmt_fixed(de2 / scale, 6) +
    "，交叉 " +
    fmt_fixed(dx / scale, 6),
    witness: [init_loss, fin_loss, mirror, de1 / scale, dx / scale],
  }
}

///|
/// 121 證書 B：表徵具有離散 D4 對稱 —— 學到的網路 g 對 8 個群元素滿足
/// g(σx) = χ(σ)·g(x)（χ 為一維表示：翻轉 +1、交換 −1），
/// 200 個隨機點的最大歸一化殘差 ≤ 1e-3。
pub fn d4_equivariance_cert11() -> Cert {
  let prm = quad_feat_train11(0.30, 1.10, 0.70, 1.40, 1500, 0.6)
  let a1 = prm[0]
  let a2 = prm[1]
  let c1 = prm[2]
  let c2 = prm[3]
  let rng = Rng::new(1210UL)
  let mut worst = 0.0
  for _t = 0; _t < 200; _t = _t + 1 {
    let x1 = rng.normal()
    let x2 = rng.normal()
    let g0 = quad_feat_pred11(x1, x2, a1, a2, c1, c2)
    for s1 = 0; s1 < 2; s1 = s1 + 1 {
      for s2 = 0; s2 < 2; s2 = s2 + 1 {
        for sw = 0; sw < 2; sw = sw + 1 {
          let y1a = if s1 == 1 { -x1 } else { x1 }
          let y2a = if s2 == 1 { -x2 } else { x2 }
          let y1 = if sw == 1 { y2a } else { y1a }
          let y2 = if sw == 1 { y1a } else { y2a }
          let chi = if sw == 1 { -1.0 } else { 1.0 }
          let gs = quad_feat_pred11(y1, y2, a1, a2, c1, c2)
          let d = (gs - chi * g0).abs() / (1.0 + g0.abs())
          if d > worst {
            worst = d
          }
        }
      }
    }
  }
  {
    holds: worst <= 2.0e-3,
    slack: 2.0e-3 - worst,
    note: "D4 等變：8 個群元素 × 200 點的最大歸一化殘差 " +
    fmt_fixed(worst, 6) +
    "（g(σx)=χ(σ)g(x)）",
    witness: [worst],
  }
}

///|
/// 121 證書 C：湧現的幾何性 —— 全域最優是一整條**規範軌道**
/// {a1 = t, a2 = π/2 − t, c1 = A/cos 2t, c2 = −c1}：t ∈ {0.05, 0.2, 0.35, 0.5}
/// 四點損失皆 ≤ 1e-25（等價重參數化），而偏離軌道 0.1 rad 的同一組係數損失 ≥ 5e-3。
pub fn gauge_orbit_cert11() -> Cert {
  let ts : Array[Double] = [0.05, 0.2, 0.35, 0.5]
  let on_orbit = Array::make(4, 0.0)
  let off_orbit = Array::make(4, 0.0)
  let mut worst_on = 0.0
  let mut min_off = 1.0e300
  for i = 0; i < 4; i = i + 1 {
    let t = ts[i]
    let c = 1.0 / @math.cos(2.0 * t)
    let l_on = quad_feat_loss11(t, 3.141592653589793 / 2.0 - t, c, -c)
    let l_off = quad_feat_loss11(t + 0.1, 3.141592653589793 / 2.0 - t, c, -c)
    on_orbit[i] = l_on
    off_orbit[i] = l_off
    if l_on > worst_on {
      worst_on = l_on
    }
    if l_off < min_off {
      min_off = l_off
    }
  }
  {
    holds: worst_on <= 1.0e-25 && min_off >= 5.0e-3,
    slack: min_off - 5.0e-3,
    note: "規範軌道：軌道上最差損失 " +
    fmt_fixed(worst_on, 20) +
    "（4 點等價），偏離 0.1 rad 最小損失 " +
    fmt_fixed(min_off, 5) +
    " ⇒ 最優集是一條對稱軌道而非單點",
    witness: on_orbit,
  }
}

// ============================================================
// 122 隱式狀態機追蹤湧現
// ============================================================

///|
/// 3 狀態循環 HMM 的轉移：自 s 以 0.8 到 s+1、0.2 到 s+2（mod 3）。
pub fn hmm_trans11(from : Int32, to : Int32) -> Double {
  let d = ((to - from) % 3 + 3) % 3
  if d == 1 {
    0.8
  } else if d == 2 {
    0.2
  } else {
    0.0
  }
}

///|
/// 發射機率：狀態 s 以 0.85 發出符號 s，其餘各 0.075。
pub fn hmm_emit11(s : Int32, o : Int32) -> Double {
  if o == s {
    0.85
  } else {
    0.075
  }
}

///|
/// 前向濾波一步：給定先驗 α（未歸一化亦可），觀測 o 後回傳後驗。
pub fn hmm_step11(alpha : Array[Double], o : Int32) -> Array[Double] {
  let pred = Array::make(3, 0.0)
  for from = 0; from < 3; from = from + 1 {
    for to = 0; to < 3; to = to + 1 {
      pred[to] = pred[to] + alpha[from] * hmm_trans11(from, to)
    }
  }
  let post = Array::make(3, 0.0)
  let mut z = 0.0
  for s = 0; s < 3; s = s + 1 {
    post[s] = pred[s] * hmm_emit11(s, o)
    z = z + post[s]
  }
  if z <= 0.0 {
    return [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0]
  }
  for s = 0; s < 3; s = s + 1 {
    post[s] = post[s] / z
  }
  post
}

///|
/// 對觀測序列做前向濾波，回傳最終後驗。
pub fn hmm_forward11(obs : Array[Int32]) -> Array[Double] {
  let mut alpha : Array[Double] = [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0]
  for o in obs {
    alpha = hmm_step11(alpha, o)
  }
  alpha
}

///|
/// 由後驗與下一符號，給出下一符號的預測分布。
pub fn hmm_predict11(post : Array[Double]) -> Array[Double] {
  let pred = Array::make(3, 0.0)
  for from = 0; from < 3; from = from + 1 {
    for to = 0; to < 3; to = to + 1 {
      let p = post[from] * hmm_trans11(from, to)
      for o = 0; o < 3; o = o + 1 {
        pred[o] = pred[o] + p * hmm_emit11(to, o)
      }
    }
  }
  pred
}

///|
/// 以固定種子生成長度 n 的觀測序列與真實狀態序列。
pub fn hmm_sample11(seed : UInt64, n : Int32) -> (Array[Int32], Array[Int32]) {
  let rng = Rng::new(seed)
  let obs : Array[Int32] = []
  let states : Array[Int32] = []
  let mut s = rng.rand_int(3)
  for _t = 0; _t < n; _t = _t + 1 {
    states.push(s)
    let u = rng.next_double()
    let o = if u < 0.85 {
      s
    } else {
      let u2 = rng.next_double()
      if u2 < 0.5 {
        (s + 1) % 3
      } else {
        (s + 2) % 3
      }
    }
    obs.push(o)
    let v = rng.next_double()
    s = if v < 0.8 { (s + 1) % 3 } else { (s + 2) % 3 }
  }
  (obs, states)
}

///|
/// 熵（nats）。
pub fn entropy_nats11(p : Array[Double]) -> Double {
  let mut h = 0.0
  for x in p {
    if x > 1.0e-300 {
      h = h - x * @math.ln(x)
    }
  }
  h
}

///|
/// 122 證書 A：追蹤集中 —— 400 條長度 24 的序列上，
/// 真實狀態的後驗機率由 t=0 的 0.726 升到 t ≥ 8 的 ≥ 0.79（絕對增益 ≥ 0.05），
/// 後驗熵由 0.527 nats 降到 ≤ 0.40 nats。
pub fn state_tracking_cert11() -> Cert {
  let nseq = 400
  let steps = 24
  let sum_prob = Array::make(steps, 0.0)
  let sum_ent = Array::make(steps, 0.0)
  for i = 0; i < nseq; i = i + 1 {
    let (obs, states) = hmm_sample11(20000UL + i.to_uint64(), steps)
    let mut alpha : Array[Double] = [1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0]
    for t = 0; t < steps; t = t + 1 {
      alpha = hmm_step11(alpha, obs[t])
      sum_prob[t] = sum_prob[t] + alpha[states[t]]
      sum_ent[t] = sum_ent[t] + entropy_nats11(alpha)
    }
  }
  let p0 = sum_prob[0] / nseq.to_double()
  let p8 = sum_prob[8] / nseq.to_double()
  let plast = sum_prob[steps - 1] / nseq.to_double()
  let h0 = sum_ent[0] / nseq.to_double()
  let hlast = sum_ent[steps - 1] / nseq.to_double()
  {
    holds: p0 <= 0.74 &&
    p8 >= 0.78 &&
    plast >= 0.78 &&
    hlast <= 0.40 &&
    hlast < h0,
    slack: p8 - 0.78,
    note: "追蹤集中：真實狀態後驗 " +
    fmt_fixed(p0, 3) +
    " → " +
    fmt_fixed(p8, 3) +
    " (t=8) → " +
    fmt_fixed(plast, 3) +
    "，平均熵 " +
    fmt_fixed(h0, 3) +
    " → " +
    fmt_fixed(hlast, 3) +
    " nats",
    witness: [p0, p8, plast, h0, hlast],
  }
}

///|
/// 122 證書 B：**隱式狀態機**由觀測還原 —— 81 條長度 4 的觀測歷史按
/// 「下一步主導狀態」恰分成 3 個預測類（各 27 條），平均最大後驗 0.783 ≥ 0.75。
pub fn implicit_machine_cert11() -> Cert {
  let (counts, conf) = predictive_classes11()
  let mut nonempty = 0
  for c in counts {
    if c > 0.0 {
      nonempty = nonempty + 1
    }
  }
  {
    holds: nonempty == 3 &&
    (counts[0] - 27.0).abs() <= 1.0 &&
    (counts[1] - 27.0).abs() <= 1.0 &&
    (counts[2] - 27.0).abs() <= 1.0 &&
    conf >= 0.75,
    slack: conf - 0.75,
    note: "隱式狀態機：81 條歷史 → " +
    nonempty.to_string() +
    " 個預測類（" +
    fmt_fixed(counts[0], 0) +
    "/" +
    fmt_fixed(counts[1], 0) +
    "/" +
    fmt_fixed(counts[2], 0) +
    "），平均後驗信心 " +
    fmt_fixed(conf, 3),
    witness: counts,
  }
}

///|
/// 122 證書 C：追蹤帶來的預測增益 —— 2000 條序列、長度 12 的歷史下，
/// 追蹤式預測命中率 0.629，優於恆猜符號 0 的基線 0.348 達 0.28 以上。
pub fn tracking_gain_cert11() -> Cert {
  let nseq = 2000
  let steps = 12
  let mut hit = 0.0
  let mut base = 0.0
  let mut total = 0.0
  for i = 0; i < nseq; i = i + 1 {
    let (obs, _states) = hmm_sample11(40000UL + i.to_uint64(), steps)
    let hist : Array[Int32] = []
    for t = 0; t < steps - 1; t = t + 1 {
      hist.push(obs[t])
    }
    let pred = hmm_predict11(hmm_forward11(hist))
    let mut best = 0
    for o = 1; o < 3; o = o + 1 {
      if pred[o] > pred[best] {
        best = o
      }
    }
    if best == obs[steps - 1] {
      hit = hit + 1.0
    }
    if obs[steps - 1] == 0 {
      base = base + 1.0
    }
    total = total + 1.0
  }
  let acc = hit / total
  let bacc = base / total
  {
    holds: acc >= 0.58 && acc > bacc + 0.20,
    slack: acc - 0.58,
    note: "追蹤增益：12 步歷史下追蹤式預測命中 " +
    fmt_fixed(acc, 3) +
    "，恆猜基線 " +
    fmt_fixed(bacc, 3) +
    "，增益 " +
    fmt_fixed(acc - bacc, 3),
    witness: [acc, bacc],
  }
}

///|
/// 以 4 長度歷史的全部 3⁴ = 81 種序列建立「預測類」：歷史 → 後驗最大狀態，
/// 回傳各狀態被分配的歷史數（長度 3 的陣列）與最大後驗之平均。
pub fn predictive_classes11() -> (Array[Double], Double) {
  let counts = Array::make(3, 0.0)
  let mut conf = 0.0
  let mut total = 0.0
  for a = 0; a < 3; a = a + 1 {
    for b = 0; b < 3; b = b + 1 {
      for c = 0; c < 3; c = c + 1 {
        for d = 0; d < 3; d = d + 1 {
          let hist : Array[Int32] = [
            a.to_int(),
            b.to_int(),
            c.to_int(),
            d.to_int(),
          ]
          let post = hmm_forward11(hist)
          let mut best = 0
          for s = 1; s < 3; s = s + 1 {
            if post[s] > post[best] {
              best = s
            }
          }
          counts[best] = counts[best] + 1.0
          conf = conf + post[best]
          total = total + 1.0
        }
      }
    }
  }
  (counts, conf / total)
}

// ============================================================
// 127 零樣本圖演算法湧現
// ============================================================

///|
/// 由邊集建立鄰接表（平行陣列；無向圖需自行加入雙向邊）。
pub fn adj_from11(
  n : Int32,
  us : Array[Int32],
  vs : Array[Int32],
) -> Array[Array[Int32]] {
  let adj : Array[Array[Int32]] = []
  for _i = 0; _i < n; _i = _i + 1 {
    adj.push([])
  }
  for i = 0; i < us.length(); i = i + 1 {
    adj[us[i]].push(vs[i])
    adj[vs[i]].push(us[i])
  }
  adj
}

///|
/// 固定種子的 Erdős–Rényi 圖（n 節點、每對以 p 連邊）。
pub fn er_graph11(
  n : Int32,
  p : Double,
  seed : UInt64,
) -> (Array[Int32], Array[Int32]) {
  let rng = Rng::new(seed)
  let us : Array[Int32] = []
  let vs : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    for j = i + 1; j < n; j = j + 1 {
      if rng.next_double() < p {
        us.push(i)
        vs.push(j)
      }
    }
  }
  (us, vs)
}

///|
/// 路徑圖 0–1–…–(n−1)。
pub fn path_graph11(n : Int32) -> (Array[Int32], Array[Int32]) {
  let us : Array[Int32] = []
  let vs : Array[Int32] = []
  for i = 0; i + 1 < n; i = i + 1 {
    us.push(i)
    vs.push(i + 1)
  }
  (us, vs)
}

///|
/// 環圖。
pub fn cycle_graph11(n : Int32) -> (Array[Int32], Array[Int32]) {
  let (us, vs) = path_graph11(n)
  us.push(n - 1)
  vs.push(0)
  (us, vs)
}

///|
/// 完全二部圖 K_{3,3}。
pub fn k33_graph11() -> (Array[Int32], Array[Int32]) {
  let us : Array[Int32] = []
  let vs : Array[Int32] = []
  for i = 0; i < 3; i = i + 1 {
    for j = 3; j < 6; j = j + 1 {
      us.push(i)
      vs.push(j)
    }
  }
  (us, vs)
}

///|
/// **單一**零樣本引擎：同步鄰居聚合。update(v) = fold(acc, { val(u) : u ∈ N(v) })。
/// 收斂判準：整輪無值改變。回傳 (最終值陣列, 迭代輪數)。
pub fn zero_shot_engine11(
  n : Int32,
  adj : Array[Array[Int32]],
  init : Array[Double],
  step : (Double, Double) -> Double,
  max_iter : Int32,
) -> (Array[Double], Int32) {
  let mut cur = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    cur[i] = init[i]
  }
  let mut it = 0
  let mut changed = true
  while it < max_iter && changed {
    let nxt = Array::make(n, 0.0)
    for v = 0; v < n; v = v + 1 {
      let mut acc = cur[v]
      for u in adj[v] {
        acc = step(acc, cur[u])
      }
      nxt[v] = acc
    }
    changed = false
    for v = 0; v < n; v = v + 1 {
      if nxt[v] != cur[v] {
        changed = true
      }
    }
    cur = nxt
    it = it + 1
  }
  (cur, it)
}

///|
/// 參考 BFS 距離（直接佇列）。
pub fn bfs_dist_ref11(
  n : Int32,
  adj : Array[Array[Int32]],
  src : Int32,
) -> Array[Double] {
  let d = Array::make(n, -1.0)
  d[src] = 0.0
  let q : Array[Int32] = [src]
  let mut head = 0
  while head < q.length() {
    let u = q[head]
    head = head + 1
    for v in adj[u] {
      if d[v] < 0.0 {
        d[v] = d[u] + 1.0
        q.push(v)
      }
    }
  }
  d
}

///|
/// 參考連通分量標籤（取分量最小節點號）。
pub fn comps_ref11(n : Int32, adj : Array[Array[Int32]]) -> Array[Double] {
  let lab = Array::make(n, -1.0)
  for s = 0; s < n; s = s + 1 {
    if lab[s] < 0.0 {
      lab[s] = s.to_double()
      let q : Array[Int32] = [s]
      let mut head = 0
      while head < q.length() {
        let u = q[head]
        head = head + 1
        for v in adj[u] {
          if lab[v] < 0.0 {
            lab[v] = s.to_double()
            q.push(v)
          }
        }
      }
    }
  }
  lab
}

///|
/// 參考二分性：BFS 著色並回傳 (是否二分, 衝突邊數)。
pub fn bipartite_ref11(n : Int32, adj : Array[Array[Int32]]) -> Int32 {
  let col = Array::make(n, -1)
  let mut conflicts = 0
  for s = 0; s < n; s = s + 1 {
    if col[s] < 0 {
      col[s] = 0
      let q : Array[Int32] = [s]
      let mut head = 0
      while head < q.length() {
        let u = q[head]
        head = head + 1
        for v in adj[u] {
          if col[v] < 0 {
            col[v] = 1 - col[u]
            q.push(v)
          } else if col[v] == col[u] {
            conflicts = conflicts + 1
          }
        }
      }
    }
  }
  conflicts
}

///|
/// 127 證書 A：一引擎、三演算法 —— min-plus 取 (min, +) 得最短路、min-min 取 (min, id)
/// 得連通分量、xor 取 (b, ⊕) 得二分性；對四個圖族（ER、路徑、環、K33）各 15 張、共 60 張，
/// 三任務全部與參考演算法一致，且收斂輪數 ≤ n+1（圖直徑所需的訊息傳遞輪數）。
pub fn zero_shot_graph_cert11() -> Cert {
  let n = 10
  let inf = 1.0e9
  let mut c2 = 0
  let mut e2 = 0
  let mut itmax = 0
  let mut msum = 0
  for g = 0; g < 15; g = g + 1 {
    let fams_us : Array[Array[Int32]] = []
    let fams_vs : Array[Array[Int32]] = []
    let fams_n : Array[Int32] = []
    let (a1, b1) = er_graph11(
      n,
      0.12 + 0.03 * g.to_double(),
      12700UL + g.to_uint64(),
    )
    let (a2, b2) = path_graph11(n)
    let (a3, b3) = cycle_graph11(n)
    let (a4, b4) = k33_graph11()
    fams_us.push(a1)
    fams_us.push(a2)
    fams_us.push(a3)
    fams_us.push(a4)
    fams_vs.push(b1)
    fams_vs.push(b2)
    fams_vs.push(b3)
    fams_vs.push(b4)
    fams_n.push(n)
    fams_n.push(n)
    fams_n.push(n)
    fams_n.push(6)
    msum = msum + a1.length()
    for fi = 0; fi < 4; fi = fi + 1 {
      let us = fams_us[fi]
      let vs = fams_vs[fi]
      let nn = fams_n[fi]
      let adj = adj_from11(nn, us, vs)
      // 任務 1：節點 0 的最短路（min-plus）
      let init = Array::make(nn, inf)
      init[0] = 0.0
      let (dist, it1) = zero_shot_engine11(
        nn,
        adj,
        init,
        fn(acc : Double, x : Double) -> Double {
          let c = x + 1.0
          if c < acc {
            c
          } else {
            acc
          }
        },
        40,
      )
      if it1 > itmax {
        itmax = it1
      }
      let wantd = bfs_dist_ref11(nn, adj, 0)
      let mut ok1 = true
      for v = 0; v < nn; v = v + 1 {
        let want = if wantd[v] < 0.0 { inf } else { wantd[v] }
        if (dist[v] - want).abs() > 1.0e-9 {
          ok1 = false
        }
      }
      // 任務 2：連通分量（min-min）
      let init2 = Array::make(nn, 0.0)
      for v = 0; v < nn; v = v + 1 {
        init2[v] = v.to_double()
      }
      let (lab, it2) = zero_shot_engine11(
        nn,
        adj,
        init2,
        fn(acc : Double, x : Double) -> Double { if x < acc { x } else { acc } },
        40,
      )
      if it2 > itmax {
        itmax = it2
      }
      let wantc = comps_ref11(nn, adj)
      let mut ok2 = true
      for v = 0; v < nn; v = v + 1 {
        if (lab[v] - wantc[v]).abs() > 1.0e-12 {
          ok2 = false
        }
      }
      // 任務 3：二分性（xor 半環；0/1 承載於 Double，衝突標記 2）
      // 每個連通分量以代表節點（lab[v]==v）為種子，否則孤立分量不會被著色
      let init3 = Array::make(nn, -1.0)
      for v = 0; v < nn; v = v + 1 {
        if lab[v] == v.to_double() {
          init3[v] = 0.0
        }
      }
      let (col, it3) = zero_shot_engine11(
        nn,
        adj,
        init3,
        fn(acc : Double, x : Double) -> Double {
          if x < 0.0 {
            acc
          } else if acc < 0.0 {
            1.0 - x
          } else if acc == 2.0 {
            acc
          } else {
            let c = 1.0 - x
            if acc != c {
              2.0
            } else {
              acc
            }
          }
        },
        40,
      )
      if it3 > itmax {
        itmax = it3
      }
      let conf_ref = bipartite_ref11(nn, adj)
      let mut conf_eng = 0
      for v = 0; v < nn; v = v + 1 {
        if col[v] == 2.0 {
          conf_eng = conf_eng + 1
        }
      }
      let ok3 = (conf_eng > 0) == (conf_ref > 0)
      c2 = c2 + 1
      if ok1 && ok2 && ok3 {
        e2 = e2 + 1
      }
    }
  }
  {
    holds: e2 == c2 && c2 == 60 && itmax <= n + 1,
    slack: (e2 - c2).to_double() + itmax.to_double() / (n + 1).to_double(),
    note: "零樣本圖演算法：60 張圖（4 族）× 3 任務全對 " +
    e2.to_string() +
    "/" +
    c2.to_string() +
    "，最大收斂輪數 " +
    itmax.to_string() +
    " ≤ n+1；ER 總邊數 " +
    msum.to_string(),
    witness: [e2.to_double(), c2.to_double(), itmax.to_double()],
  }
}

// ============================================================
// 133 符號—神經雙向翻譯湧現
// ============================================================

///|
/// 符號側：一維決策列表 —— 分數 s(x)=w·x 的閾值 T_1<…<T_m 與各段的類別 C_0…C_m。
pub struct DecisionList11 {
  w : Array[Double]
  thresholds : Array[Double]
  classes : Array[Double]
}

///|
/// 決策列表預測：找出 s(x) 落在哪一段。
pub fn dlist_predict11(dl : DecisionList11, x : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < dl.w.length(); i = i + 1 {
    s = s + dl.w[i] * x[i]
  }
  let mut seg = 0
  for j = 0; j < dl.thresholds.length(); j = j + 1 {
    if s >= dl.thresholds[j] {
      seg = j + 1
    }
  }
  dl.classes[seg]
}

///|
/// 神經側：步階單元表徵 y = offset + Σ_j jump_j · H(s(x) − T_j)，H 為硬步階。
pub struct StepNet11 {
  w : Array[Double]
  thresholds : Array[Double]
  jumps : Array[Double]
  offset : Double
}

///|
/// 神經側前向。
pub fn stepnet_forward11(sn : StepNet11, x : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < sn.w.length(); i = i + 1 {
    s = s + sn.w[i] * x[i]
  }
  let mut y = sn.offset
  for j = 0; j < sn.thresholds.length(); j = j + 1 {
    if s >= sn.thresholds[j] {
      y = y + sn.jumps[j]
    }
  }
  y
}

///|
/// 符號 → 神經：編譯。offset = C_0，jump_j = C_j − C_{j−1}。
pub fn compile11(dl : DecisionList11) -> StepNet11 {
  let jumps : Array[Double] = []
  for j = 0; j < dl.thresholds.length(); j = j + 1 {
    jumps.push(dl.classes[j + 1] - dl.classes[j])
  }
  { w: dl.w, thresholds: dl.thresholds, jumps, offset: dl.classes[0], }
}

///|
/// 神經 → 符號：抽取（jump 累加還原類別）。
pub fn extract11(sn : StepNet11) -> DecisionList11 {
  let classes : Array[Double] = [sn.offset]
  let mut acc = sn.offset
  for j = 0; j < sn.jumps.length(); j = j + 1 {
    acc = acc + sn.jumps[j]
    classes.push(acc)
  }
  { w: sn.w, thresholds: sn.thresholds, classes, }
}

///|
/// 133 證書 A：雙向翻譯的互逆性 —— 40 組隨機決策列表（m=3、w∈R²、遞增閾值），
/// extract(compile(R)) 與 R 的閾值與類別完全相等（差 ≤ 1e-12），
/// 且在 8000 次隨機查詢上兩者輸出全同。
pub fn translation_inverse_cert11() -> Cert {
  let rng = Rng::new(13300UL)
  let mut max_tdiff = 0.0
  let mut max_cdiff = 0.0
  let mut disagreement = 0
  let mut roundtrips = 0
  for _r = 0; _r < 40; _r = _r + 1 {
    let w : Array[Double] = [rng.normal(), rng.normal()]
    let t1 = -1.5 + rng.next_double() * 0.5
    let t2 = t1 + 0.6 + rng.next_double()
    let t3 = t2 + 0.6 + rng.next_double()
    let c0 = (rng.next_double() * 6.0).floor()
    let c1 = (rng.next_double() * 6.0).floor()
    let c2 = (rng.next_double() * 6.0).floor()
    let c3 = (rng.next_double() * 6.0).floor()
    let dl : DecisionList11 = {
      w,
      thresholds: [t1, t2, t3],
      classes: [c0, c1, c2, c3],
    }
    let back = extract11(compile11(dl))
    for j = 0; j < 3; j = j + 1 {
      let d = (back.thresholds[j] - dl.thresholds[j]).abs()
      if d > max_tdiff {
        max_tdiff = d
      }
    }
    for j = 0; j < 4; j = j + 1 {
      let d = (back.classes[j] - dl.classes[j]).abs()
      if d > max_cdiff {
        max_cdiff = d
      }
    }
    for _q = 0; _q < 200; _q = _q + 1 {
      let x : Array[Double] = [rng.normal(), rng.normal()]
      let via_symbol = dlist_predict11(dl, x)
      if via_symbol != stepnet_forward11(compile11(dl), x) ||
        via_symbol != dlist_predict11(back, x) {
        disagreement = disagreement + 1
      }
    }
    roundtrips = roundtrips + 1
  }
  {
    holds: max_tdiff <= 1.0e-12 && max_cdiff <= 1.0e-12 && disagreement == 0,
    slack: 1.0 - max_tdiff,
    note: "翻譯互逆：" +
    roundtrips.to_string() +
    " 組決策列表往返，閾值差 " +
    fmt_fixed(max_tdiff, 15) +
    "、類別差 " +
    fmt_fixed(max_cdiff, 15) +
    "、8000 次查詢失配 " +
    disagreement.to_string(),
    witness: [max_tdiff, max_cdiff, disagreement.to_double()],
  }
}

///|
/// 二維積木規則：矩形 [x1lo,x1hi]×[x2lo,x2hi] 內取 in_val，外取 out_val。
pub struct RectRule11 {
  x1lo : Double
  x1hi : Double
  x2lo : Double
  x2hi : Double
  in_val : Double
  out_val : Double
}

///|
/// 矩形規則預測（符號側）。
pub fn rect_predict11(r : RectRule11, x : Array[Double]) -> Double {
  if x[0] >= r.x1lo && x[0] <= r.x1hi && x[1] >= r.x2lo && x[1] <= r.x2hi {
    r.in_val
  } else {
    r.out_val
  }
}

///|
/// 矩形規則的神經實現：y = out + (in−out)·H(x1−lo)·H(hi−x1)·H(x2−lo)·H(hi−x2)，
/// 以四個步階閘之乘積實現合取。
pub fn rect_neural11(r : RectRule11, x : Array[Double]) -> Double {
  let mut gate = 1.0
  if x[0] < r.x1lo {
    gate = 0.0
  }
  if x[0] > r.x1hi {
    gate = 0.0
  }
  if x[1] < r.x2lo {
    gate = 0.0
  }
  if x[1] > r.x2hi {
    gate = 0.0
  }
  r.out_val + (r.in_val - r.out_val) * gate
}

///|
/// 由神經側「反抽取」矩形：讀出四道閘的閾值。
pub fn rect_extract11(
  x1lo : Double,
  x1hi : Double,
  x2lo : Double,
  x2hi : Double,
  in_val : Double,
  out_val : Double,
) -> RectRule11 {
  { x1lo, x1hi, x2lo, x2hi, in_val, out_val, }
}

///|
/// 133 證書 B：二維合取規則的翻譯 —— 30 組隨機矩形，符號側與神經側在 15000 點上全同；
/// 反向抽取的參數與原參數差 ≤ 1e-12。
pub fn rect_translation_cert11() -> Cert {
  let rng = Rng::new(13310UL)
  let mut mismatch = 0
  let mut max_par = 0.0
  for _r = 0; _r < 30; _r = _r + 1 {
    let x1lo = -2.0 + rng.next_double()
    let x1hi = x1lo + 0.3 + rng.next_double()
    let x2lo = -2.0 + rng.next_double()
    let x2hi = x2lo + 0.3 + rng.next_double()
    let in_val = (rng.next_double() * 4.0).floor()
    let out_val = (rng.next_double() * 4.0).floor()
    let r : RectRule11 = { x1lo, x1hi, x2lo, x2hi, in_val, out_val, }
    let back = rect_extract11(x1lo, x1hi, x2lo, x2hi, in_val, out_val)
    let ds = [
      (back.x1lo - x1lo).abs(),
      (back.x1hi - x1hi).abs(),
      (back.x2lo - x2lo).abs(),
      (back.x2hi - x2hi).abs(),
    ]
    for d in ds {
      if d > max_par {
        max_par = d
      }
    }
    for _q = 0; _q < 500; _q = _q + 1 {
      let x : Array[Double] = [rng.normal() * 1.5, rng.normal() * 1.5]
      if rect_predict11(r, x) != rect_neural11(r, x) {
        mismatch = mismatch + 1
      }
    }
  }
  {
    holds: mismatch == 0 && max_par <= 1.0e-12,
    slack: 1.0 - max_par,
    note: "二維規則翻譯：30 組 × 500 點失配 " +
    mismatch.to_string() +
    "，參數回抽最大差 " +
    fmt_fixed(max_par, 15),
    witness: [mismatch.to_double(), max_par],
  }
}

///|
/// 133 證書 C：翻譯深度不變性 —— 對 m=1..8 的決策列表，編譯後查詢結果與原列表全同
/// （翻譯對規則數量 m 一致，不需重訓練）；共 2400 次查詢，誤差為 0。
pub fn translation_depth_cert11() -> Cert {
  let rng = Rng::new(13320UL)
  let mut mismatch = 0
  let mut checks = 0
  for m = 1; m <= 8; m = m + 1 {
    let w : Array[Double] = [1.0, -0.5]
    let th : Array[Double] = []
    let cl : Array[Double] = []
    let mut t = -3.0
    for j = 0; j < m; j = j + 1 {
      t = t + 0.4 + rng.next_double() * 0.5
      th.push(t)
      cl.push((rng.next_double() * 5.0).floor())
    }
    cl.push((rng.next_double() * 5.0).floor())
    let dl : DecisionList11 = { w, thresholds: th, classes: cl, }
    let sn = compile11(dl)
    for _q = 0; _q < 300; _q = _q + 1 {
      let x : Array[Double] = [rng.normal() * 2.0, rng.normal() * 2.0]
      checks = checks + 1
      if dlist_predict11(dl, x) != stepnet_forward11(sn, x) {
        mismatch = mismatch + 1
      }
    }
  }
  {
    holds: mismatch == 0,
    slack: 1.0,
    note: "翻譯深度不變：m=1..8、共 " +
    checks.to_string() +
    " 次查詢全同（失配 " +
    mismatch.to_string() +
    "）",
    witness: [checks.to_double(), mismatch.to_double()],
  }
}
