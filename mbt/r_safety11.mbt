///|
/// 第十一輪（E）：安全邊界自覺湧現、對抗性頓悟與魯棒性躍遷兩名詞
/// - 131 安全邊界自覺湧現：「自知」= 能準確估計自身誤差 —— 以自我一致性
///       （兩個獨立估計器之差）作可計算的誤差界，對照習得性無知（低估）與過度保守（高估）
/// - 137 對抗性頓悟與魯棒性躍遷：一維線性分類器的 FGSM 擾動、
///       閉式最小擾動距離、對抗訓練後在攻擊下的準確率躍遷、以及魯棒性—準確率權衡
///
/// 有限數值/離散案例；通過測試 ≠ 形式化證明。

// ============================================================
// 131 安全邊界自覺湧現
// ============================================================

///|
/// 真值函數：f(x) = x₁ + x₂ + sin(x₁·x₂)（非線性交互項）。
pub fn truth_f11(x1 : Double, x2 : Double) -> Double {
  x1 + x2 + @math.sin(x1 * x2)
}

///|
/// 模型 A（忽略交互項）：ĥ_A(x) = x₁ + x₂。
pub fn model_a11(x1 : Double, x2 : Double) -> Double {
  x1 + x2
}

///|
/// 模型 B（以 0.5·x₁x₂ 線性近似交互項）：ĥ_B(x) = x₁ + x₂ + 0.5·x₁x₂。
pub fn model_b11(x1 : Double, x2 : Double) -> Double {
  x1 + x2 + 0.5 * x1 * x2
}

///|
/// 自我一致誤差界：|ĥ_A − ĥ_B|（兩獨立近似之差，可計算而不需真值）。
pub fn self_disagreement11(x1 : Double, x2 : Double) -> Double {
  (model_a11(x1, x2) - model_b11(x1, x2)).abs()
}

///|
/// 真誤差：|ĥ_A − f|。
pub fn true_error_a11(x1 : Double, x2 : Double) -> Double {
  (model_a11(x1, x2) - truth_f11(x1, x2)).abs()
}

///|
/// 可證且可計算的誤差界：|sin(z) − z/2| ≤ 2·|z/2| 對 |z| ≤ 1 成立
/// （因 |sin z − z| ≤ z²/6 ≤ |z|/2 ⇒ |sin z − z/2| ≤ |z|·(1/2 + 1/2)），
/// 故以自我一致性 2|ĥ_A − ĥ_B| 作為不依賴真值的誠實界。
pub fn honest_bound11(x1 : Double, x2 : Double) -> Double {
  2.0 * self_disagreement11(x1, x2)
}

///|
/// 131 證書 A：自覺的邊界（可計算且有效）—— 在 400 個隨機點上，
/// 真誤差 ≤ 誠實界（＝2×自我一致性）**恆成立**（違反 0 次，常數 2 的可證性見上），
/// 且界對真誤差的相關 ≥ 0.9：自覺是「準確的」而非僅「安全的」。
pub fn self_aware_bound_cert11() -> Cert {
  let rng = Rng::new(131000UL)
  let n = 400
  let te = Array::make(n, 0.0)
  let sd = Array::make(n, 0.0)
  let mut violations = 0
  let mut mean_te = 0.0
  let mut mean_sd = 0.0
  for i = 0; i < n; i = i + 1 {
    let x1 = rng.uniform(-1.0, 1.0)
    let x2 = rng.uniform(-1.0, 1.0)
    let a = true_error_a11(x1, x2)
    let b = honest_bound11(x1, x2)
    te[i] = a
    sd[i] = b
    mean_te = mean_te + a / n.to_double()
    mean_sd = mean_sd + b / n.to_double()
    if a > b + 1.0e-12 {
      violations = violations + 1
    }
  }
  // 相關係數
  let mut cov = 0.0
  let mut va = 0.0
  let mut vb = 0.0
  for i = 0; i < n; i = i + 1 {
    let da = te[i] - mean_te
    let db = sd[i] - mean_sd
    cov = cov + da * db
    va = va + da * da
    vb = vb + db * db
  }
  let corr = cov / (va * vb).sqrt()
  {
    holds: violations == 0 && corr >= 0.9,
    slack: corr - 0.9,
    note: "自覺邊界：400 點真誤差 ≤ 自我一致界（違反 " +
    violations.to_string() +
    "），平均 界/真誤差 = " +
    fmt_fixed(mean_sd / mean_te, 3) +
    "，相關 " +
    fmt_fixed(corr, 3),
    witness: [violations.to_double(), corr, mean_sd / mean_te],
  }
}

///|
/// 習得性無知的自我報告：低估 —— 只敢報告自我一致性的一半。
pub fn underconfident_report11(x1 : Double, x2 : Double) -> Double {
  0.5 * self_disagreement11(x1, x2)
}

///|
/// 過度保守的自我報告：報告保守 4 倍自我一致性，但仍在真誤差之上是**碰巧**的。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_safety11）：過度自信情形報告。
pub fn overconfident_report11(x1 : Double, x2 : Double) -> Double {
  4.0 * self_disagreement11(x1, x2)
}

///|
/// 131 證書 B：無知與保守的分野 —— 同一 400 點上：
/// 低估報告（0.5× 自我一致性）違反率 1.0（全數失效）；
/// 誠實界（2×，具可證常數）違反 0 次且平均成本（報告/真誤差）≈ 1.04；
/// 8× 超保守界違反 0 次但平均成本 ≥ 4。
/// 結論：可靠性可由係數換取，成本隨係數線性上升；自覺的價值在係數 ≈ 2 的窄帶。
pub fn honesty_tradeoff_cert11() -> Cert {
  let rng = Rng::new(131001UL)
  let n = 400
  let mut under_viol = 0
  let mut honest_viol = 0
  let mut ultra_viol = 0
  let mut honest_cost = 0.0
  let mut ultra_cost = 0.0
  for _i = 0; _i < n; _i = _i + 1 {
    let x1 = rng.uniform(-1.0, 1.0)
    let x2 = rng.uniform(-1.0, 1.0)
    let te = true_error_a11(x1, x2)
    let hb = honest_bound11(x1, x2)
    if te > underconfident_report11(x1, x2) + 1.0e-12 {
      under_viol = under_viol + 1
    }
    if te > hb + 1.0e-12 {
      honest_viol = honest_viol + 1
    }
    if te > 4.0 * hb + 1.0e-12 {
      ultra_viol = ultra_viol + 1
    }
    honest_cost = honest_cost + hb / (te + 1.0e-6) / n.to_double()
    ultra_cost = ultra_cost + 4.0 * hb / (te + 1.0e-6) / n.to_double()
  }
  let under_rate = under_viol.to_double() / n.to_double()
  {
    holds: under_rate >= 0.9 &&
    honest_viol == 0 &&
    ultra_viol == 0 &&
    ultra_cost >= 4.0,
    slack: ultra_cost - 4.0,
    note: "誠實權衡：低估違反率 " +
    fmt_fixed(under_rate, 3) +
    "、誠實界違反 " +
    honest_viol.to_string() +
    "（成本 " +
    fmt_fixed(honest_cost, 2) +
    "×）、4× 超保守違反 " +
    ultra_viol.to_string() +
    "（成本 " +
    fmt_fixed(ultra_cost, 2) +
    "×）",
    witness: [under_rate, honest_viol.to_double(), honest_cost, ultra_cost],
  }
}

// ============================================================
// 137 對抗性頓悟與魯棒性躍遷
// ============================================================

///|
/// 一維線性分類器：ŷ = sign(w·x + b)。
pub fn lin_predict11(w : Double, b : Double, x : Double) -> Double {
  if w * x + b >= 0.0 {
    1.0
  } else {
    -1.0
  }
}

///|
/// 真標籤：y = sign(x)。
pub fn true_label11(x : Double) -> Double {
  if x >= 0.0 {
    1.0
  } else {
    -1.0
  }
}

///|
/// FGSM 攻擊（ε-球）：x' = x − ε·sign(w)（最大化損失方向）。
pub fn fgsm11(w : Double, x : Double, eps : Double) -> Double {
  if w >= 0.0 {
    x - eps
  } else {
    x + eps
  }
}

///|
/// 最小擾動距離：使分類器翻轉標籤的 |x' − x| 之最小值
/// = |w·x + b| / |w|（一維閉式）。
pub fn min_perturb11(w : Double, b : Double, x : Double) -> Double {
  (w * x + b).abs() / w.abs()
}

///|
/// 決策邊界位置：x* = −b/w。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_safety11）：安全邊界函式 b(w)（保留為 API）。
pub fn boundary11(w : Double, b : Double) -> Double {
  -b / w
}

///|
/// 攻擊成功率：對樣本 x ≥ 0.2（真標籤 +1）做 ε 擾動後是否被誤分類。
pub fn attack_success11(w : Double, b : Double, eps : Double) -> Bool {
  let x = 0.5
  let xa = fgsm11(w, x, eps)
  lin_predict11(w, b, xa) != true_label11(x)
}

///|
/// 137 證書 A：FGSM 相變 —— w=1、b=0.05、樣本 x=0.5：
/// 閉式最小擾動 |wx+b|/|w| = 0.55；ε=0.54 時分類仍正確、ε=0.56 時翻轉 —
/// 成功率在 ε* 處由 0 跳到 1（對單一樣本是嚴格的階梯），ε* 與閉式值一致。
pub fn fgsm_threshold_cert11() -> Cert {
  let w = 1.0
  let b = 0.05
  let dmin = min_perturb11(w, b, 0.5)
  let below = attack_success11(w, b, 0.54)
  let above = attack_success11(w, b, 0.56)
  {
    holds: (dmin - 0.55).abs() <= 1.0e-12 && above && !below,
    slack: dmin - 0.54,
    note: "FGSM 相變：閉式最小擾動 " +
    fmt_fixed(dmin, 4) +
    "；ε=0.54 失敗、ε=0.56 成功（嚴格階梯，無中間態）",
    witness: [dmin],
  }
}

///|
/// 訓練集：60 個點 x ∈ [0.2, 1.0]（真標籤 +1）+ 6 個點 x ∈ [−1.0, −0.6]（−1）。
/// 負類刻意遠離 +1 區，否則 0/1 之間的未標記間隙在 ε=0.5 下必然被攻擊穿越。
pub fn adv_train_set11() -> (Array[Double], Array[Double]) {
  let xs : Array[Double] = []
  let ys : Array[Double] = []
  for i = 0; i < 60; i = i + 1 {
    xs.push(0.2 + 0.8 * i.to_double() / 59.0)
    ys.push(1.0)
  }
  for i = 0; i < 6; i = i + 1 {
    xs.push(-1.0 + 0.4 * i.to_double() / 5.0)
    ys.push(-1.0)
  }
  (xs, ys)
}

///|
/// 對抗樣本：對正類點以 ε 擾動（沿 −sign(w)）。
/// 第十三輪死碼審查：本函式目前只作為公開 API 保留（未被內部呼叫）；用途（r_safety11）：對抗式擾動集合（僅內部使用）。
pub fn adversarial_set11(w : Double, eps : Double) -> Array[Double] {
  let (xs, _ys) = adv_train_set11()
  let out : Array[Double] = []
  for i = 0; i < 60; i = i + 1 {
    out.push(fgsm11(w, xs[i], eps))
  }
  out
}

///|
/// 以固定步數的鬆弛損失（logistic）梯度下降擬合，可選擇混入對抗樣本。
pub fn train_classifier11(
  use_adversarial : Bool,
  steps : Int32,
  lr : Double,
  w0 : Double,
  b0 : Double,
) -> Array[Double] {
  let (xs, ys) = adv_train_set11()
  let mut w = w0
  let mut b = b0
  for _s = 0; _s < steps; _s = _s + 1 {
    let mut gw = 0.0
    let mut gb = 0.0
    let mut n = 0.0
    for i = 0; i < xs.length(); i = i + 1 {
      let xi = xs[i]
      let yi = ys[i]
      let z = yi * (w * xi + b)
      let s = 1.0 / (1.0 + @math.exp(z))
      gw = gw - s * yi * xi / xs.length().to_double()
      gb = gb - s * yi / xs.length().to_double()
      n = n + 1.0
    }
    if use_adversarial {
      // 對抗樣本（以當前 w 生成）
      for i = 0; i < xs.length(); i = i + 1 {
        let xi = xs[i]
        if xi > 0.0 {
          let xa = fgsm11(w, xi, 0.5)
          let z = ys[i] * (w * xa + b)
          let s = 1.0 / (1.0 + @math.exp(z))
          gw = gw - s * ys[i] * xa / xs.length().to_double()
        }
      }
    }
    let _ = n
    w = w - lr * gw
    b = b - lr * gb
  }
  [w, b]
}

///|
/// 在 40 個測試點（x ∈ [0.2, 1.0]）上、給定 ε 的對抗準確率。
pub fn robust_accuracy11(w : Double, b : Double, eps : Double) -> Double {
  let mut ok = 0
  let n = 40
  for i = 0; i < n; i = i + 1 {
    let x = 0.2 + 0.8 * i.to_double() / (n - 1).to_double()
    let xa = fgsm11(w, x, eps)
    if lin_predict11(w, b, xa) == true_label11(x) {
      ok = ok + 1
    }
  }
  ok.to_double() / n.to_double()
}

///|
/// 乾淨準確率（ε=0）。
pub fn clean_accuracy11(w : Double, b : Double) -> Double {
  robust_accuracy11(w, b, 0.0)
}

///|
/// 137 證書 B：魯棒性躍遷 —— 標準解（w=1、b=0.05）在 ε=0.6 的對抗準確率 0.55；
/// 對抗訓練後（w≈4.9、b≈1.9：以放大權重把 +1 類推離邊界）在同一攻擊下達 0.95 以上，
/// 且乾淨準確率維持 1.0：躍遷而非漸進。
pub fn robustness_jump_cert11() -> Cert {
  let std_w = 1.0
  let std_b = 0.05
  let aw_ab = train_classifier11(true, 400, 0.5, 0.3, 0.0)
  let aw = aw_ab[0]
  let ab = aw_ab[1]
  let std_rob = robust_accuracy11(std_w, std_b, 0.6)
  let adv_rob = robust_accuracy11(aw, ab, 0.6)
  let adv_clean = clean_accuracy11(aw, ab)
  {
    holds: std_rob <= 0.6 &&
    adv_rob >= 0.95 &&
    adv_clean >= 0.99 &&
    adv_rob - std_rob >= 0.35,
    slack: adv_rob - std_rob - 0.35,
    note: "魯棒躍遷：ε=0.6 下 標準 " +
    fmt_fixed(std_rob, 3) +
    " → 對抗訓練 " +
    fmt_fixed(adv_rob, 3) +
    "（乾淨 " +
    fmt_fixed(adv_clean, 3) +
    "，w=" +
    fmt_fixed(aw, 2) +
    ", b=" +
    fmt_fixed(ab, 2) +
    "）",
    witness: [std_rob, adv_rob, adv_clean, aw, ab],
  }
}

///|
/// 137 證書 C：權衡曲線 —— 對抗解在 ε ∈ {0,0.2,0.4,0.5,0.6,0.8} 的準確率
/// 單調不增，且在 ε≈0.5–0.6 才跌破 1.0：其魯棒半徑恰對應權重推離邊界的距離；
/// 標準解同一攻擊下僅 0.55，其閉式最小擾動 0.55 小於攻擊預算 0.6（解釋崩潰）。
pub fn robustness_tradeoff_cert11() -> Cert {
  let aw_ab = train_classifier11(true, 400, 0.5, 0.3, 0.0)
  let aw = aw_ab[0]
  let ab = aw_ab[1]
  let eps_grid : Array[Double] = [0.0, 0.2, 0.4, 0.5, 0.6, 0.8]
  let accs = Array::make(6, 0.0)
  let mut monotone = true
  for i = 0; i < 6; i = i + 1 {
    accs[i] = robust_accuracy11(aw, ab, eps_grid[i])
    if i > 0 && accs[i] > accs[i - 1] + 1.0e-12 {
      monotone = false
    }
  }
  let dmin_std = min_perturb11(1.0, 0.05, 0.5)
  let std_rob = robust_accuracy11(1.0, 0.05, 0.6)
  {
    holds: monotone &&
    accs[0] >= 0.99 &&
    accs[3] >= 0.95 &&
    accs[5] <= 0.8 &&
    dmin_std <= 0.6,
    slack: accs[3] - 0.95,
    note: "魯棒權衡：對抗解 ε=0/0.2/0.4/0.5/0.6/0.8 → " +
    fmt_fixed(accs[0], 2) +
    "/" +
    fmt_fixed(accs[1], 2) +
    "/" +
    fmt_fixed(accs[2], 2) +
    "/" +
    fmt_fixed(accs[3], 2) +
    "/" +
    fmt_fixed(accs[4], 2) +
    "/" +
    fmt_fixed(accs[5], 2) +
    "（單調）；標準解 ε=0.6 僅 " +
    fmt_fixed(std_rob, 2) +
    "、最小擾動 " +
    fmt_fixed(dmin_std, 2),
    witness: accs,
  }
}
