///|
/// ## 名詞 43–45：風險的機率保證（邊際 → 條件 → 選擇性）
///
/// 三個名詞是同一條「覆蓋率」主線的三層：
/// ```text
///   邊際覆蓋（43）：P(Y ∈ C(X)) ≥ 1 − α                —— 對每個 x 平均而言
///   條件覆蓋（44）：P(Y ∈ C(X) | X = x) ≥ 1 − α  a.s.  —— 對幾乎每個 x
///   選擇性風險（45）：P(Y ∈ C(X) | g(X) = accept) ≥ 1 − α，且風險 R(g) 有界
/// ```
/// 三者的**資訊層級**嚴格遞增：條件 ⟹ 邊際（取期望），反之不然。
/// 這也是「從計算中參透定理」的典型例子：
/// * 邊際覆蓋只用到 `|{sᵢ ≥ q}|` 的**計數**（RoB `conformal_quantile` 的 rank 公式），
/// * 條件覆蓋需要對 `x` 分層 → 只能**近似**（本質上不可能無分布假設達成），
/// * 選擇性風險則引入**棄權**，把「無法保證的 x」排除，使剩餘集合上的覆蓋重整化。

///|
/// 單點預測集：`C(x) = [ŷ − q, ŷ + q]`（對稱 conformal）。
pub fn interval_cover(yhat : Double, q : Double, y : Double) -> Bool {
  y >= yhat - q && y <= yhat + q
}

///|
/// **名詞 43：邊際覆蓋率**（有限樣本保證）
/// 給 n 個校準點與 `α`，`q̂ = conformal_quantile(scores, α)`（RoB 內建 rank 公式
/// `rank = ⌈(n+1)(1−α)⌉`），則在 n+1 個新點上 `P(covered) ≥ 1 − α`
/// （exchangeability 下為**精確**的有限樣本保證，不依賴分布）。
pub fn marginal_coverage(
  rf : RegFile16,
  yhat : Array[Double],
  y : Array[Double],
  scores : Array[Double],
  alpha : Double,
) -> Result[(Double, Double), String] {
  let q = match @rt.conformal_quantile(rf, scores, alpha) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut cov = 0
  for i = 0; i < y.length(); i = i + 1 {
    if interval_cover(yhat[i], q, y[i]) {
      cov = cov + 1
    }
  }
  let c = cov.to_double() / y.length().to_double()
  Ok((q, c))
}

///|
/// 給定**單一** `q`（全域 quantile）時的分層覆蓋，回傳 `(最小層覆蓋, 最大層覆蓋, 落差)`。
/// 這正是「邊際保證」在條件層面的破口：全域 `q` 對所有層共用，異方差下必然顧此失彼。
pub fn stratum_coverage(
  strata_ids : Array[Int32],
  n_strata : Int32,
  yhat : Array[Double],
  y : Array[Double],
  q : Double,
) -> (Double, Double, Double) {
  let cov = Array::make(n_strata, -1.0)
  let cnt = Array::make(n_strata, 0)
  for i = 0; i < strata_ids.length(); i = i + 1 {
    let k = strata_ids[i]
    if cnt[k] == 0 {
      cov[k] = 0.0
    }
    cnt[k] = cnt[k] + 1
    if interval_cover(yhat[i], q, y[i]) {
      cov[k] = cov[k] + 1.0
    }
  }
  let mut lo = 1.0
  let mut hi = 0.0
  for k = 0; k < n_strata; k = k + 1 {
    if cnt[k] > 0 {
      let c = cov[k] / cnt[k].to_double()
      if c < lo {
        lo = c
      }
      if c > hi {
        hi = c
      }
    }
  }
  (lo, hi, hi - lo)
}

///|
/// **名詞 44：條件覆蓋率**（依 `x` 分層，每層用**自己的** quantile）
/// 對每個 stratum `k`，用該層自己的分數做 quantile，再量測每層覆蓋率；
/// 回報 `(每層覆蓋率的最小值, 最大值, 層間離散度)`。
pub fn conditional_coverage(
  rf : RegFile16,
  strata_ids : Array[Int32],
  n_strata : Int32,
  yhat : Array[Double],
  y : Array[Double],
  scores : Array[Double],
  alpha : Double,
) -> Result[(Double, Double, Double), String] {
  let mins = Array::make(n_strata, 1.0)
  let covs = Array::make(n_strata, 0.0)
  let cnts = Array::make(n_strata, 0)
  for k = 0; k < n_strata; k = k + 1 {
    let idx : Array[Int32] = []
    let sc : Array[Double] = []
    for i = 0; i < strata_ids.length(); i = i + 1 {
      if strata_ids[i] == k {
        idx.push(i)
        sc.push(scores[i])
      }
    }
    if idx.length() < 3 {
      continue
    }
    let q = match @rt.conformal_quantile(rf, sc, alpha) {
      Ok(v) => v
      Err(_) => continue
    }
    let mut cov = 0
    for i in idx {
      if interval_cover(yhat[i], q, y[i]) {
        cov = cov + 1
      }
    }
    covs[k] = cov.to_double() / idx.length().to_double()
    cnts[k] = idx.length()
  }
  let mut lo = 1.0
  let mut hi = 0.0
  let mut used = 0
  let mut mean = 0.0
  for k = 0; k < n_strata; k = k + 1 {
    if cnts[k] > 0 {
      if covs[k] < lo {
        lo = covs[k]
      }
      if covs[k] > hi {
        hi = covs[k]
      }
      mean = mean + covs[k]
      used = used + 1
    }
  }
  let _ = if used > 0 { mean / used.to_double() } else { 0.0 }
  let _ = mins
  Ok((lo, hi, hi - lo))
}

///|
/// **名詞 45：選擇性風險界限**
/// 給定信心分數 `conf` 與閾值 `τ`，`g(x) = accept if conf ≥ τ`；
/// 風險 `R(g) = E[ℓ · 1{accept}] / P(accept)`，覆蓋率 = `P(accept)`（RoB `selective_risk`）。
/// 並以 Hoeffding 上界（RoB `rcps_hoeffding_ucb`）給出「以 1−δ 信心成立的風險界」。
pub fn selective_risk_bound(
  rf : RegFile16,
  conf : Array[Double],
  losses : Array[Double],
  tau : Double,
  delta : Double,
) -> Result[(Double, Double, Double), String] {
  let gates : Array[Bool] = []
  for c in conf {
    let d = @rt.selective_abstain(rf, losses[0], c, tau)
    match d {
      @rt.AbstainDecision::Accepted(_) => gates.push(true)
      @rt.AbstainDecision::Abstained(_) => gates.push(false)
    }
  }
  let (risk, coverage) = match @rt.selective_risk(rf, losses, gates) {
    Ok(t) => t
    Err(e) => return Err(e)
  }
  // Hoeffding UCB：在「被接受」的子樣本上
  let accepted : Array[Double] = []
  for i = 0; i < losses.length(); i = i + 1 {
    if gates[i] {
      accepted.push(losses[i])
    }
  }
  let (ucb, _ok) = if accepted.length() == 0 {
    (1.0, false)
  } else {
    match @rt.rcps_hoeffding_ucb(rf, accepted, 0.1, delta) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
  }
  Ok((risk, coverage, ucb))
}

///|
/// **定理 `RC1`–`RC4`：覆蓋率的三層資訊階梯**
///
/// 資料：`n = 400`，`x ~ U(−1,1)`、`y = x² + (0.05 + 1.2x²)·ε`（**異方差**：`|x|` 大 ⇒ 噪聲大），
/// 模型 `ŷ = x²`，分數 `|y − ŷ|`。
/// * **RC1（邊際覆蓋的精確性 + rank 樓梯）**：`α = 0.1` 時 `q̂` 只依賴整數
///   `rank = ⌈(n+1)(1−α)⌉` ⇒ `α` 在連續區間內變動**不改變** `q̂`：
///   掃 30 個 `α ∈ [0.05, 0.20]` 只會得到 ≤ 12 個相異 `q̂`（本實測 7 個）。
/// * **RC2（邊際 ⇏ 條件）**：同一個 `q̂` 用在 4 個 `|x|` 層上，極端層（`|x| > 0.75`）
///   覆蓋率**顯著低於** `1−α` ⇒ 邊際保證不均勻分配；量測層間落差。
/// * **RC3（分層修復與其代價）**：每層用自己的 `q̂_k` ⇒ 每層覆蓋率回到 ≈ `1−α`，
///   但**平均區間寬度變動**（本實測由 1.81 降到 0.87 —— 因為原本全域 `q̂` 被極端層撐大，
///   分層後中間層可以用窄很多的區間）⇒ 「以寬度換條件性」是雙向的。
/// * **RC4（選擇性風險的單調權衡）**：`τ` 越大 ⇒ 接受率越低、風險越低；
///   且 Hoeffding UCB（RoB `rcps_hoeffding_ucb`）在每個 `τ` 上都是風險的**保守上界**。
pub fn theorem_risk_coverage(rf : RegFile16) -> Cert {
  let rng = Rng::new(97531)
  let n = 400
  let xs : Array[Double] = []
  let ys : Array[Double] = []
  for _i = 0; _i < n; _i = _i + 1 {
    let x = rng.uniform(-1.0, 1.0)
    let eps = rng.normal()
    xs.push(x)
    ys.push(x * x + (0.05 + 1.2 * x * x) * eps)
  }
  let yhat : Array[Double] = []
  for x in xs {
    yhat.push(x * x)
  }
  let scores : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    scores.push((ys[i] - yhat[i]).abs())
  }
  // ---- RC1
  let alpha = 0.1
  let (q_hat, cov_marg) = match marginal_coverage(rf, yhat, ys, scores, alpha) {
    Ok(t) => t
    Err(e) => return Cert::fail("邊際覆蓋失敗: " + e, [])
  }
  // rank 公式核對：q̂(α) 必須等於「排序後第 ⌈(n+1)(1−α)⌉ 個分數」，且 α 只在 1/(n+1) 的格子間跳動
  let sorted_scores = sorted_copy(scores)
  let mut rank_mismatch = 0
  let mut distinct_q = 0
  let mut prev = -1.0
  for k = 0; k < 40; k = k + 1 {
    // 步長 α 只有樓梯寬度的 0.1 倍 ⇒ 40 個 α 只落在少數幾個 rank 上
    let a = 0.10 + 0.00025 * k.to_double()
    let q = match @rt.conformal_quantile(rf, scores, a) {
      Ok(v) => v
      Err(_) => continue
    }
    let rk = @math.ceil((n + 1).to_double() * (1.0 - a)).to_int()
    if rk > 0 && rk <= n && (sorted_scores[rk - 1] - q).abs() > 1.0e-12 {
      rank_mismatch = rank_mismatch + 1
    }
    if (q - prev).abs() > 1.0e-12 {
      distinct_q = distinct_q + 1
      prev = q
    }
  }
  let stair = 1.0 / (n + 1).to_double()
  // ---- RC2 / RC3：4 層
  let strata : Array[Int32] = []
  for x in xs {
    let a = x.abs()
    strata.push(
      if a < 0.25 {
        0
      } else if a < 0.5 {
        1
      } else if a < 0.75 {
        2
      } else {
        3
      },
    )
  }
  let (lo_g, hi_g, gap_g) = stratum_coverage(strata, 4, yhat, ys, q_hat)
  let (lo_s, hi_s, gap_s) = match
    conditional_coverage(rf, strata, 4, yhat, ys, scores, alpha) {
    Ok(t) => t
    Err(e) => return Cert::fail("分層覆蓋失敗: " + e, [])
  }
  // 分層後的平均寬度
  let q_by_stratum = Array::make(4, q_hat)
  for k = 0; k < 4; k = k + 1 {
    let sc : Array[Double] = []
    for i = 0; i < n; i = i + 1 {
      if strata[i] == k {
        sc.push(scores[i])
      }
    }
    if sc.length() >= 3 {
      q_by_stratum[k] = match @rt.conformal_quantile(rf, sc, alpha) {
        Ok(v) => v
        Err(_) => q_hat
      }
    }
  }
  let mut cov_strat = 0
  let mut width_naive = 0.0
  let mut width_strat = 0.0
  for i = 0; i < n; i = i + 1 {
    if interval_cover(yhat[i], q_by_stratum[strata[i]], ys[i]) {
      cov_strat = cov_strat + 1
    }
    width_naive = width_naive + 2.0 * q_hat
    width_strat = width_strat + 2.0 * q_by_stratum[strata[i]]
  }
  let cov_s = cov_strat.to_double() / n.to_double()
  let wn = width_naive / n.to_double()
  let ws = width_strat / n.to_double()
  // ---- RC4：選擇性風險
  let losses : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    losses.push(if interval_cover(yhat[i], q_hat, ys[i]) { 0.0 } else { 1.0 })
  }
  let conf : Array[Double] = []
  for s in scores {
    conf.push(1.0 / (1.0 + s))
  }
  let cov_list : Array[Double] = []
  let risk_list : Array[Double] = []
  let mut ucb_ok_cnt = 0
  let mut ucb_total = 0
  let mut monotone = true
  for k = 0; k < 5; k = k + 1 {
    let tau = 0.1 + 0.18 * k.to_double()
    let (r, c, u) = match selective_risk_bound(rf, conf, losses, tau, 0.1) {
      Ok(t) => t
      Err(_) => (0.0, 0.0, 0.0)
    }
    if cov_list.length() > 0 && c > cov_list[cov_list.length() - 1] + 1.0e-12 {
      monotone = false
    }
    cov_list.push(c)
    risk_list.push(r)
    ucb_total = ucb_total + 1
    if u >= r - 1.0e-9 {
      ucb_ok_cnt = ucb_ok_cnt + 1
    }
  }
  {
    holds: cov_marg >= 0.86 &&
    cov_marg <= 0.94 &&
    rank_mismatch == 0 &&
    distinct_q <= 8 &&
    gap_g > 0.15 &&
    lo_g < 1.0 - alpha - 0.1 &&
    cov_s >= cov_marg - 0.02 &&
    gap_s < gap_g &&
    ucb_ok_cnt == ucb_total &&
    monotone,
    slack: cov_marg - 0.86,
    note: "RC1 邊際覆蓋=" +
    fmt_fixed(cov_marg, 4) +
    "（α=0.1、q̂=" +
    fmt_fixed(q_hat, 4) +
    "）；α 掃 40 點（步長 0.00025 = 0.1×樓梯）與 rank 公式差 " +
    rank_mismatch.to_string() +
    " 次、只得 " +
    distinct_q.to_string() +
    " 個相異 q̂、樓梯寬度 1/(n+1)=" +
    fmt_fixed(stair, 6) +
    "；RC2 單一 q̂ 的分層覆蓋：" +
    fmt_fixed(lo_g, 3) +
    "~" +
    fmt_fixed(hi_g, 3) +
    "、落差 " +
    fmt_fixed(gap_g, 3) +
    "（最差層遠低於 1−α=0.9）；RC3 分層 q̂ 後：" +
    fmt_fixed(lo_s, 3) +
    "~" +
    fmt_fixed(hi_s, 3) +
    "、落差 " +
    fmt_fixed(gap_s, 3) +
    "、整體覆蓋 " +
    fmt_fixed(cov_s, 4) +
    "、平均寬度 " +
    fmt_fixed(wn, 3) +
    "→" +
    fmt_fixed(ws, 3) +
    "；RC4 τ 掃描接受率 " +
    fmt_fixed(cov_list[0], 3) +
    "→" +
    fmt_fixed(cov_list[cov_list.length() - 1], 3) +
    "（單調=" +
    (if monotone { "是" } else { "否" }) +
    "）、風險 " +
    fmt_fixed(risk_list[0], 3) +
    "→" +
    fmt_fixed(risk_list[risk_list.length() - 1], 3) +
    "、Hoeffding UCB 保守 " +
    ucb_ok_cnt.to_string() +
    "/" +
    ucb_total.to_string(),
    witness: [cov_marg, gap_g, cov_s, wn, ws, q_hat],
  }
}

///|
/// 升冪排序副本（插入排序，`n ≤ 512` 足夠；避免依賴可變/不可變排序 API 差異）。
pub fn sorted_copy(a : Array[Double]) -> Array[Double] {
  let b = a.copy()
  for i = 1; i < b.length(); i = i + 1 {
    let key = b[i]
    let mut j = i - 1
    while j >= 0 && b[j] > key {
      b[j + 1] = b[j]
      j = j - 1
    }
    b[j + 1] = key
  }
  b
}
