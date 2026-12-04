///|
/// 93：依信心分數棄權；返回（選擇風險、覆蓋率）。全棄權時風險未定義而回傳 Err。
pub fn selective_eval8(
  rf : RegFile16,
  confidences : Array[Double],
  losses : Array[Double],
  tau : Double,
) -> Result[(Double, Double), String] {
  if confidences.length() == 0 ||
    confidences.length() != losses.length() ||
    !is_finite(tau) {
    return Err("資料或閾值無效")
  }
  let gates : Array[Bool] = []
  for c in confidences {
    if !is_finite(c) || c < 0.0 || c > 1.0 {
      return Err("信心值必須位於 [0,1]")
    }
    gates.push(c >= tau)
  }
  for loss in losses {
    if !is_finite(loss) || loss < 0.0 || loss > 1.0 {
      return Err("損失須位於 [0,1]")
    }
  }
  @rt.selective_risk(rf, losses, gates)
}

///|
/// 95：所有不同信心分數與全棄權策略上最小化經驗成本
/// (接受損失 + 棄權次數×成本)/n；返回閾值、成本、接受比例。
/// 這是訓練集上的經驗最優，並非母體最佳或信賴保證。
pub fn selective_optimal_threshold8(
  confidences : Array[Double],
  losses : Array[Double],
  reject_cost : Double,
) -> Result[(Double, Double, Double), String] {
  let n = confidences.length()
  if n == 0 ||
    n != losses.length() ||
    !is_finite(reject_cost) ||
    reject_cost < 0.0 ||
    reject_cost > 1.0 {
    return Err("成本或資料無效")
  }
  for i = 0; i < n; i = i + 1 {
    if !is_finite(confidences[i]) ||
      !is_finite(losses[i]) ||
      confidences[i] < 0.0 ||
      confidences[i] > 1.0 ||
      losses[i] < 0.0 ||
      losses[i] > 1.0 {
      return Err("信心與損失須位於 [0,1]")
    }
  }
  // 1.5 是全拒絕閾值；其餘不同分數足以遍歷所有閾值決策。
  let mut best_tau = 1.5
  let mut best_cost = reject_cost
  let mut best_cov = 0.0
  for tau in confidences {
    let mut cost = 0.0
    let mut count = 0
    for i = 0; i < n; i = i + 1 {
      if confidences[i] >= tau {
        cost = cost + losses[i]
        count = count + 1
      } else {
        cost = cost + reject_cost
      }
    }
    cost = cost / n.to_double()
    let coverage = count.to_double() / n.to_double()
    if cost < best_cost || (cost == best_cost && coverage > best_cov) {
      best_tau = tau
      best_cost = cost
      best_cov = coverage
    }
  }
  Ok((best_tau, best_cost, best_cov))
}

///|
/// 94：線上校準半徑狀態。預測時先取 max(q,0)，觀測分數後以
/// q_{t+1}=q_t+η(1{score>max(q_t,0)}−α) 更新；次序不可顛倒。
/// 不假設可交換性；恆等式只在 q_T 有界時推出長期平均誤差收斂。
pub(all) struct OnlineRadius8 {
  mut q : Double
  alpha : Double
  eta : Double
  mut rounds : Int32
  mut misses : Int32
  q0 : Double
}

///|
/// 建立線上狀態。
pub fn online_radius_new8(
  q0 : Double,
  alpha : Double,
  eta : Double,
) -> Result[OnlineRadius8, String] {
  if !is_finite(q0) ||
    !is_finite(alpha) ||
    !is_finite(eta) ||
    q0 < 0.0 ||
    alpha <= 0.0 ||
    alpha >= 1.0 ||
    eta <= 0.0 {
    return Err("線上校準參數無效")
  }
  Ok({ q: q0, alpha, eta, rounds: 0, misses: 0, q0, })
}

///|
/// 消耗新分數之前的半徑；記錄覆蓋，再更新狀態。
pub fn online_radius_observe8(
  st : OnlineRadius8,
  score : Double,
) -> Result[(Double, Bool), String] {
  if !is_finite(score) || score < 0.0 {
    return Err("分數須為有限非負數")
  }
  if !is_finite(st.q) ||
    !is_finite(st.q0) ||
    !is_finite(st.eta) ||
    !is_finite(st.alpha) ||
    st.eta <= 0.0 ||
    st.alpha <= 0.0 ||
    st.alpha >= 1.0 ||
    st.rounds < 0 ||
    st.misses < 0 ||
    st.misses > st.rounds {
    return Err("線上校準狀態無效")
  }
  let radius = if st.q > 0.0 { st.q } else { 0.0 }
  let covered = score <= radius
  let e = if covered { 0.0 } else { 1.0 }
  let next_q = st.q + st.eta * (e - st.alpha)
  if !is_finite(next_q) {
    return Err("線上校準溢出")
  }
  if !covered {
    st.misses = st.misses + 1
  }
  st.q = next_q
  st.rounds = st.rounds + 1
  Ok((radius, covered))
}

///|
/// 線上更新望遠鏡恆等式殘差；非機率覆蓋保證。
pub fn online_telescope_error8(st : OnlineRadius8) -> Double {
  (st.q -
  st.q0 -
  st.eta * (st.misses.to_double() - st.alpha * st.rounds.to_double())).abs()
}

///|
/// 固定長度滾動 split-conformal 校準：僅使用目前以前提供的分數。
/// 呼叫者先用此門檻預測，再在觀察到結果後將新分數加入歷史。
/// 僅在預測器獨立固定且校準分數與下次分數可交換時，標準邊際覆蓋結論才可引用；
/// 非可交換時間序列僅是啟發式。排名超過樣本數時直接回傳 Err。
pub fn rolling_conformal8(
  rf : RegFile16,
  history : Array[Double],
  window : Int32,
  alpha : Double,
) -> Result[Double, String] {
  if window <= 0 ||
    history.length() == 0 ||
    !is_finite(alpha) ||
    alpha <= 0.0 ||
    alpha >= 1.0 {
    return Err("視窗、歷史或 alpha 無效")
  }
  let start = if history.length() > window {
    history.length() - window
  } else {
    0
  }
  let scores : Array[Double] = []
  for i = start; i < history.length(); i = i + 1 {
    if !is_finite(history[i]) || history[i] < 0.0 {
      return Err("歷史分數須為非負有限值")
    }
    scores.push(history[i])
  }
  @rt.conformal_quantile(rf, scores, alpha)
}
