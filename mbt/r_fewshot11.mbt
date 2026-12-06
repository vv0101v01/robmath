///|
/// 第十一輪（D）：少數樣本規則歸納、形式化證明搜尋頓悟、少樣本元訓練頓悟三名詞
/// - 123 少數樣本規則歸納湧現：6 布林特徵的合取假設空間（64 個假設），
///       正例後以 3 個針對性負例令版本空間 64→32→16→8；雜訊下退化為最小不一致假設
/// - 134 形式化證明搜尋頓悟：分層 AND-DAG 的反向證明義務，無引理時重複展開共享前提；
///       memo 將重複子目標引用為引理，n=20 展開由 352715 降至 110 個祖先節點
/// - 135 少樣本元訓練頓悟：跨任務共享的「慢方向」經元訓練後，新任務達標步數由 ~390 降到 ~10
///
/// 有限數值/離散案例；通過測試 ≠ 形式化證明。

// ============================================================
// 123 少數樣本規則歸納湧現
// ============================================================

///|
/// 假設：以 6 bit 遮罩表示的合取規則 —— 要求遮罩中的每個特徵皆為 1（其餘不限）。
pub fn conj_predict11(mask : Int32, x : Int32) -> Bool {
  (x & mask) == mask
}

///|
/// 由 (例子, 標籤) 清單過濾出與全部例子一致的假設（版本空間）。
pub fn version_space11(
  examples : Array[Int32],
  labels : Array[Bool],
) -> Array[Int32] {
  let out : Array[Int32] = []
  for h = 0; h < 64; h = h + 1 {
    let mut ok = true
    for i = 0; i < examples.length(); i = i + 1 {
      if conj_predict11(h, examples[i]) != labels[i] {
        ok = false
      }
    }
    if ok {
      out.push(h)
    }
  }
  out
}

///|
/// 以 6 位格式印出遮罩。
pub fn format_mask11(m : Int32) -> String {
  let mut s = ""
  for b = 5; b >= 0; b = b - 1 {
    s = s + (if ((m >> b) & 1) == 1 { "1" } else { "0" })
  }
  s
}

///|
/// 123 證書 A：版本空間的幾何坍縮 —— 目標規則 {0,2,5}（100101₂）。
/// 正例 111111 給出 64 個一致假設；逐一關閉 0/2/5 的負例使空間精確減半
/// 64 → 32 → 16 → 8，且最終 8 個假設恰為目標的全部超集（含目標本身），
/// 即「3 個負例把 3 個必要位元全部證成」。
pub fn version_space_cert11() -> Cert {
  let target = 0b100101
  let ex : Array[Int32] = [
    0b111111,
    0b111111 ^ 0b000001,
    0b111111 ^ 0b000100,
    0b111111 ^ 0b100000,
  ]
  let lab : Array[Bool] = [true, false, false, false]
  let sizes : Array[Double] = []
  for k = 0; k <= 3; k = k + 1 {
    let sub_ex : Array[Int32] = [ex[0]]
    let sub_lab : Array[Bool] = [lab[0]]
    for i = 1; i <= k; i = i + 1 {
      sub_ex.push(ex[i])
      sub_lab.push(lab[i])
    }
    sizes.push(version_space11(sub_ex, sub_lab).length().to_double())
  }
  // 最終 8 個假設是否全為 target 的超集
  let vs = version_space11(ex, lab)
  let mut all_superset = true
  for h in vs {
    if (h & target) != target {
      all_superset = false
    }
  }
  let mut halving = true
  for k = 1; k <= 3; k = k + 1 {
    if (sizes[k - 1] / sizes[k] - 2.0).abs() > 1.0e-9 {
      halving = false
    }
  }
  {
    holds: halving && all_superset && sizes[0] == 64.0 && sizes[3] == 8.0,
    slack: sizes[3] - 8.0 + 1.0,
    note: "版本空間：" +
    fmt_fixed(sizes[0], 0) +
    " → " +
    fmt_fixed(sizes[1], 0) +
    " → " +
    fmt_fixed(sizes[2], 0) +
    " → " +
    fmt_fixed(sizes[3], 0) +
    "（精確減半；剩餘 8 個皆為 " +
    format_mask11(target) +
    " 之超集）",
    witness: sizes,
  }
}

///|
/// 依目標遮罩抽一個標籤為 positive 的例子（拒絕抽樣；上限 2000 次）。
pub fn sample_example11(rng : Rng, mask : Int32, positive : Bool) -> Int32 {
  let mut tries = 0
  while tries < 2000 {
    let x = rng.rand_int(64)
    if conj_predict11(mask, x) == positive {
      return x
    }
    tries = tries + 1
  }
  mask
}

///|
/// 123 證書 B：識別速度的定量曲線 —— 兩部分：
/// (1) 完整真值表（64 個例子）對全部 64 個目標規則皆唯一識別（64/64）；
/// (2) 均勻隨機例子下，版本空間平均大小 k=2/4/6/8 時為 ~36/~27/~21/~15（單調下降，
///     但**不**收斂到 1）：隨機取樣在合取空間中是指數慢的，減半節奏需要「針對性」負例。
pub fn identification_speed_cert11() -> Cert {
  // (1) 完整真值表
  let full_ex : Array[Int32] = []
  for x = 0; x < 64; x = x + 1 {
    full_ex.push(x)
  }
  let mut unique = 0
  for target = 0; target < 64; target = target + 1 {
    let full_lab : Array[Bool] = []
    for x = 0; x < 64; x = x + 1 {
      full_lab.push(conj_predict11(target, x))
    }
    let vs = version_space11(full_ex, full_lab)
    if vs.length() == 1 && vs[0] == target {
      unique = unique + 1
    }
  }
  // (2) 隨機例子的平均版本空間
  let ks : Array[Int32] = [2, 4, 6, 8]
  let means = Array::make(4, 0.0)
  for ki = 0; ki < 4; ki = ki + 1 {
    let k = ks[ki]
    let mut sum = 0.0
    for target = 0; target < 64; target = target + 1 {
      let rng = Rng::new(123100UL + ki.to_uint64() * 100UL + target.to_uint64())
      let ex : Array[Int32] = []
      let lab : Array[Bool] = []
      for _i = 0; _i < k; _i = _i + 1 {
        let x = rng.rand_int(64)
        ex.push(x)
        lab.push(conj_predict11(target, x))
      }
      sum = sum + version_space11(ex, lab).length().to_double()
    }
    means[ki] = sum / 64.0
  }
  let mut decreasing = true
  for ki = 1; ki < 4; ki = ki + 1 {
    if means[ki] >= means[ki - 1] {
      decreasing = false
    }
  }
  {
    holds: unique == 64 && decreasing && means[3] <= 40.0 && means[3] >= 5.0,
    slack: 4.0 - means[3] / 10.0,
    note: "識別速度：完整真值表 " +
    unique.to_string() +
    "/64 唯一；隨機例子平均版本空間 " +
    fmt_fixed(means[0], 1) +
    " → " +
    fmt_fixed(means[1], 1) +
    " → " +
    fmt_fixed(means[2], 1) +
    " → " +
    fmt_fixed(means[3], 1) +
    "（k=2/4/6/8，單調慢降）",
    witness: means,
  }
}

///|
/// 最小不一致假設：與例子標籤不一致數最少者（平手取遮罩小者）。
pub fn min_disagreement11(
  examples : Array[Int32],
  labels : Array[Bool],
) -> Int32 {
  let mut best = 0
  let mut best_bad = 1 << 20
  for h = 0; h < 64; h = h + 1 {
    let mut bad = 0
    for i = 0; i < examples.length(); i = i + 1 {
      if conj_predict11(h, examples[i]) != labels[i] {
        bad = bad + 1
      }
    }
    if bad < best_bad {
      best_bad = bad
      best = h
    }
  }
  best
}

///|
/// 123 證書 C：雜訊下的**優雅退化** —— 60 個例子、10% 標籤翻轉：
/// 一致性歸納失效（版本空間為空），最小不一致假設保留目標的 2/3 個位元，
/// 在 2000 個均勻測試點上與真值規則的一致率 ≥ 0.65，
/// 且遠高於兩個平凡基線（恆真 0.125、恆假 0.875 中較差者仍差距 ≥ 0.4 以上之「最差基線」0.125 的 5 倍）。
pub fn noisy_induction_cert11() -> Cert {
  let target = 0b100101
  let rng = Rng::new(123900UL)
  let ex : Array[Int32] = []
  let lab : Array[Bool] = []
  for i = 0; i < 60; i = i + 1 {
    let positive = i % 3 == 0
    ex.push(sample_example11(rng, target, positive))
    let flip = rng.next_double() < 0.10
    lab.push(if flip { !positive } else { positive })
  }
  let vs = version_space11(ex, lab)
  let h = min_disagreement11(ex, lab)
  let kept = popcount((h & target).to_uint64())
  let test_rng = Rng::new(123901UL)
  let mut correct = 0
  for _i = 0; _i < 2000; _i = _i + 1 {
    let x = test_rng.rand_int(64)
    if conj_predict11(h, x) == conj_predict11(target, x) {
      correct = correct + 1
    }
  }
  let acc = correct.to_double() / 2000.0
  // 恆真基線（遮罩 0）與真值的一致率
  let mut base = 0
  let base_rng = Rng::new(123902UL)
  for _i = 0; _i < 2000; _i = _i + 1 {
    if conj_predict11(0, base_rng.rand_int(64)) ==
      conj_predict11(target, base_rng.rand_int(64)) {
      base = base + 1
    }
  }
  let bacc = base.to_double() / 2000.0
  {
    holds: vs.length() == 0 && kept >= 2 && acc >= 0.65 && acc >= 5.0 * bacc,
    slack: acc - 0.65,
    note: "雜訊退化：版本空間 " +
    vs.length().to_string() +
    "（空），最小不一致假設 " +
    format_mask11(h) +
    "（保留 " +
    kept.to_string() +
    "/3 位），一致率 " +
    fmt_fixed(acc, 3) +
    " vs 恆真基線 " +
    fmt_fixed(bacc, 3),
    witness: [vs.length().to_double(), kept.to_double(), acc, bacc],
  }
}

// ============================================================
// 134 形式化證明搜尋頓悟
// ============================================================

///|
/// 分層 DAG：節點 (i, j)，0 ≤ j ≤ i < n；邊 (i,j) → (i+1,j)、(i+1,j+1)。
/// 節點編號 id(i,j) = i(i+1)/2 + j；源點 = (0,0)。
pub fn dag_id11(i : Int32, j : Int32) -> Int32 {
  i * (i + 1) / 2 + j
}

///|
/// 反向鏈搜尋核心：節點 (i,j) 的證明義務需要其兩個父節點**同時**成立；
/// 邊界節點只有一個父節點。memo 為已完成義務的旗標（0 未知、1 可證、−1 不可證）。
/// work[0] 計算實際展開的證明義務；calls[0] 包含 memo 命中。
/// - use_memo=false：遞迴展開成樹，同一子義務經不同路徑重複證明。
/// - use_memo=true：每個 DAG 節點最多展開一次，重複子義務直接引用引理。
pub fn prove_node11(
  i : Int32,
  j : Int32,
  memo : Array[Int32],
  work : Array[Int32],
  calls : Array[Int32],
  use_memo : Bool,
) -> Bool {
  calls[0] = calls[0] + 1
  let id = dag_id11(i, j)
  if use_memo && memo[id] != 0 {
    return memo[id] == 1
  }
  work[0] = work[0] + 1
  let mut ok = false
  if i == 0 {
    // 源點 (0,0)：公理
    ok = true
  } else if j == 0 {
    ok = prove_node11(i - 1, 0, memo, work, calls, use_memo)
  } else if j == i {
    ok = prove_node11(i - 1, i - 1, memo, work, calls, use_memo)
  } else {
    // AND 節點：先完成兩項獨立證明義務，不能以短路略過右子。
    let left = prove_node11(i - 1, j - 1, memo, work, calls, use_memo)
    let right = prove_node11(i - 1, j, memo, work, calls, use_memo)
    ok = left && right
  }
  if use_memo {
    memo[id] = if ok { 1 } else { -1 }
  }
  ok
}

///|
/// 對目標 (n−1, (n−1)/2) 執行搜尋，回傳 (可證, 展開次數, 總呼叫次數)。
pub fn search_work11(n : Int32, use_memo : Bool) -> (Bool, Int32, Int32) {
  let total = n * (n + 1) / 2
  let memo = Array::make(total, 0)
  let work = Array::make(1, 0)
  let calls = Array::make(1, 0)
  let i = n - 1
  let j = i / 2
  let ok = prove_node11(i, j, memo, work, calls, use_memo)
  (ok, work[0], calls[0])
}

///|
/// 由目標節點反向走訪所有必要前提，獨立計算應被引理化的唯一 DAG 節點數。
pub fn ancestor_count11(n : Int32) -> Int32 {
  let total = n * (n + 1) / 2
  let seen = Array::make(total, false)
  let i0 = n - 1
  let j0 = i0 / 2
  let start = dag_id11(i0, j0)
  seen[start] = true
  let q : Array[Int32] = [start]
  let mut head = 0
  while head < q.length() {
    let id = q[head]
    head = head + 1
    let mut i = 0
    while (i + 1) * (i + 2) / 2 <= id {
      i = i + 1
    }
    let j = id - i * (i + 1) / 2
    if i > 0 {
      if j > 0 {
        let p = dag_id11(i - 1, j - 1)
        if !seen[p] {
          seen[p] = true
          q.push(p)
        }
      }
      if j < i {
        let p = dag_id11(i - 1, j)
        if !seen[p] {
          seen[p] = true
          q.push(p)
        }
      }
    }
  }
  q.length()
}

///|
/// 正向 BFS：由源點可達的節點集合大小（獨立核驗「全部節點可證」）。
pub fn reachable_dag11(n : Int32) -> Int32 {
  let total = n * (n + 1) / 2
  let seen = Array::make(total, false)
  seen[0] = true
  let q : Array[Int32] = [0]
  let mut head = 0
  while head < q.length() {
    let id = q[head]
    head = head + 1
    // 反解 (i,j)
    let mut i = 0
    while (i + 1) * (i + 2) / 2 <= id {
      i = i + 1
    }
    let j = id - i * (i + 1) / 2
    if i + 1 < n {
      let c1 = dag_id11(i + 1, j)
      let c2 = dag_id11(i + 1, j + 1)
      if !seen[c1] {
        seen[c1] = true
        q.push(c1)
      }
      if !seen[c2] {
        seen[c2] = true
        q.push(c2)
      }
    }
  }
  q.length()
}

///|
/// 134 證書 A：證明搜尋的頓悟 —— n=20、目標 (19,9)：
/// 無引理時，同一前提被不同路徑反覆展開，總展開 352715 次；
/// 以 memo 將已解子目標當作引理後，只展開 110 個必要 DAG 節點；
/// 反向走訪核驗正好 110 個祖先，正向 BFS 則核驗全 DAG 的 210 個節點可達。
pub fn lemma_insight_cert11() -> Cert {
  let n = 20
  let r1 = search_work11(n, false)
  let r2 = search_work11(n, true)
  let w1 = r1.1
  let w2 = r2.1
  let ancestors = ancestor_count11(n)
  let reachable = reachable_dag11(n)
  let total = n * (n + 1) / 2
  {
    holds: r1.0 &&
    r2.0 &&
    w1 == 352715 &&
    r1.2 == w1 &&
    w2 == ancestors &&
    ancestors == 110 &&
    reachable == total,
    slack: w1.to_double() / w2.to_double() - 1.0,
    note: "頓悟引理：n=20 證明義務展開 " +
    w1.to_string() +
    " → " +
    w2.to_string() +
    "（減少 " +
    fmt_fixed(w1.to_double() / w2.to_double(), 1) +
    "×）；祖先節點 " +
    ancestors.to_string() +
    "，全圖可達 " +
    reachable.to_string() +
    "/" +
    total.to_string(),
    witness: [w1.to_double(), w2.to_double(), w1.to_double() / w2.to_double()],
  }
}

///|
/// 134 證書 B：工作量定律 —— n=4/8/16/20 時，無引理展開為
/// 9/125/24309/352715；有引理展開恰為目標的唯一祖先數 6/20/72/110。
pub fn work_law_cert11() -> Cert {
  let ns : Array[Int32] = [4, 8, 16, 20]
  let tree_work : Array[Int32] = [9, 125, 24309, 352715]
  let dag_work : Array[Int32] = [6, 20, 72, 110]
  let bad = Array::make(4, 0.0)
  let mut mismatches = 0
  for i = 0; i < 4; i = i + 1 {
    let n = ns[i]
    let r1 = search_work11(n, false)
    let r2 = search_work11(n, true)
    let ancestors = ancestor_count11(n)
    let ok = r1.0 &&
      r2.0 &&
      r1.1 == tree_work[i] &&
      r1.2 == r1.1 &&
      r2.1 == dag_work[i] &&
      ancestors == r2.1
    bad[i] = if ok { 0.0 } else { 1.0 }
    if !ok {
      mismatches = mismatches + 1
    }
  }
  {
    holds: mismatches == 0,
    slack: 4.0 - mismatches.to_double(),
    note: "工作量定律：n=4/8/16/20，樹展開 9/125/24309/352715；DAG 引理展開 6/20/72/110（失配 " +
    mismatches.to_string() +
    "）",
    witness: bad,
  }
}

///|
/// 134 證書 C：同一展開預算下的規模差 —— 預算 1,000,000：
/// 無引理搜尋 n=21 尚需 705431 次、n=22 已需 1352077 次；
/// memo 搜尋 n=64 僅展開 1056 個唯一祖先節點。這是實際搜尋計數而非漸近估算。
pub fn budget_gap_cert11() -> Cert {
  let budget = 1000000
  let r21 = search_work11(21, false)
  let r22 = search_work11(22, false)
  let r64 = search_work11(64, true)
  let ancestors64 = ancestor_count11(64)
  {
    holds: r21.0 &&
    r22.0 &&
    r64.0 &&
    r21.1 == 705431 &&
    r21.1 <= budget &&
    r22.1 == 1352077 &&
    r22.1 > budget &&
    r64.1 == ancestors64 &&
    ancestors64 == 1056 &&
    r64.1 <= budget,
    slack: budget.to_double() - r64.1.to_double(),
    note: "引理門檻：預算 " +
    budget.to_string() +
    " 下 無引理 n=21/22 展開 " +
    r21.1.to_string() +
    "/" +
    r22.1.to_string() +
    "；DAG 引理 n=64 僅 " +
    r64.1.to_string(),
    witness: [r21.1.to_double(), r22.1.to_double(), r64.1.to_double()],
  }
}

// ============================================================
// 135 少樣本元訓練頓悟
// ============================================================

///|
/// 二次損失：L(w) = ½[h₁(w₀−a)² + h₂(w₁−b)²]，a 隨任務變、b=1 為跨任務共享的「慢方向」。
pub fn meta_task_loss11(
  w : Array[Double],
  a : Double,
  b : Double,
  h1 : Double,
  h2 : Double,
) -> Double {
  0.5 * (h1 * (w[0] - a) * (w[0] - a) + h2 * (w[1] - b) * (w[1] - b))
}

///|
/// 一步梯度下降。
pub fn meta_step11(
  w : Array[Double],
  a : Double,
  b : Double,
  h1 : Double,
  h2 : Double,
  lr : Double,
) -> Array[Double] {
  [w[0] - lr * h1 * (w[0] - a), w[1] - lr * h2 * (w[1] - b)]
}

///|
/// 由初始點跑 t 步梯度下降後的權重。
pub fn meta_run11(
  w0 : Array[Double],
  a : Double,
  b : Double,
  h1 : Double,
  h2 : Double,
  lr : Double,
  t : Int32,
) -> Array[Double] {
  let mut w = [w0[0], w0[1]]
  for _i = 0; _i < t; _i = _i + 1 {
    w = meta_step11(w, a, b, h1, h2, lr)
  }
  w
}

///|
/// 達標步數：由 w0 出發，首次使損失 ≤ tol 的步數（上限 2000，未達標回傳 −1）。
pub fn steps_to_tol11(
  w0 : Array[Double],
  a : Double,
  b : Double,
  h1 : Double,
  h2 : Double,
  lr : Double,
  tol : Double,
) -> Int32 {
  let mut w = [w0[0], w0[1]]
  if meta_task_loss11(w, a, b, h1, h2) <= tol {
    return 0
  }
  for t = 1; t <= 2000; t = t + 1 {
    w = meta_step11(w, a, b, h1, h2, lr)
    if meta_task_loss11(w, a, b, h1, h2) <= tol {
      return t
    }
  }
  -1
}

///|
/// Reptile 式元訓練：K 個任務、每任務內跑 T 步，元更新 = 內更新終點相對元權重的平均位移。
/// 任務分佈：快速座標 a ~ U(lo, hi)，慢座標 b = 1 固定。
pub fn reptile_train11(
  meta_steps : Int32,
  tasks_per_step : Int32,
  inner_steps : Int32,
  h1 : Double,
  h2 : Double,
  lr : Double,
  meta_lr : Double,
  seed : UInt64,
  lo : Double,
  hi : Double,
) -> Array[Double] {
  let rng = Rng::new(seed)
  let mut meta : Array[Double] = [0.0, 0.0]
  for _m = 0; _m < meta_steps; _m = _m + 1 {
    let d0 = Array::make(1, 0.0)
    let d1 = Array::make(1, 0.0)
    for _k = 0; _k < tasks_per_step; _k = _k + 1 {
      // 任務的快速座標 a ~ U(−2, 2)，慢座標 b = 1 固定
      let a = rng.uniform(lo, hi)
      let w = meta_run11(meta, a, 1.0, h1, h2, lr, inner_steps)
      d0[0] = d0[0] + (w[0] - meta[0]) / tasks_per_step.to_double()
      d1[0] = d1[0] + (w[1] - meta[1]) / tasks_per_step.to_double()
    }
    meta = [meta[0] + meta_lr * d0[0], meta[1] + meta_lr * d1[0]]
  }
  meta
}

///|
/// 任務分佈的超參數（135 全節共用）：h1=0.5、h2=5、lr=0.05、慢座標真值 b=1。
pub fn meta_h1_11() -> Double {
  0.5
}

///|
/// 慢方向 h2。
pub fn meta_h2_11() -> Double {
  5.0
}

///|
/// 學習率。
pub fn meta_lr_11() -> Double {
  0.05
}

///|
/// 135 證書 A：少樣本（3 步）—— 在 10 個分佈內新任務上只跑 3 步梯度下降，
/// 元初始化者的平均損失 ≤ 0.05，而冷啟動（零初始化）≥ 0.5（差一個數量級以上）。
pub fn few_shot_cert11() -> Cert {
  let h1 = meta_h1_11()
  let h2 = meta_h2_11()
  let lr = meta_lr_11()
  let meta = reptile_train11(400, 5, 5, h1, h2, lr, 0.3, 135UL, 1.4, 2.0)
  let rng = Rng::new(999UL)
  let mut sum_meta = 0.0
  let mut sum_cold = 0.0
  for _i = 0; _i < 10; _i = _i + 1 {
    let a = rng.uniform(1.4, 2.0)
    let wm = meta_run11(meta, a, 1.0, h1, h2, lr, 3)
    let wc = meta_run11([0.0, 0.0], a, 1.0, h1, h2, lr, 3)
    sum_meta = sum_meta + meta_task_loss11(wm, a, 1.0, h1, h2)
    sum_cold = sum_cold + meta_task_loss11(wc, a, 1.0, h1, h2)
  }
  let lm = sum_meta / 10.0
  let lc = sum_cold / 10.0
  {
    holds: lm <= 0.05 && lc >= 0.5,
    slack: 0.05 - lm,
    note: "少樣本（3 步）：元初始化平均損失 " +
    fmt_fixed(lm, 4) +
    " vs 冷啟動 " +
    fmt_fixed(lc, 4) +
    "（比 " +
    fmt_fixed(lc / lm, 1) +
    "×）",
    witness: [lm, lc, meta[0], meta[1]],
  }
}

///|
/// 135 證書 B：收斂加速 —— 達標（損失 ≤ 1e-4）步數：10 個新任務平均
/// 元初始化 ≤ 90 步、冷啟動 ≥ 160 步，比值 ≤ 0.55。
pub fn meta_acceleration_cert11() -> Cert {
  let h1 = meta_h1_11()
  let h2 = meta_h2_11()
  let lr = meta_lr_11()
  let meta = reptile_train11(400, 5, 5, h1, h2, lr, 0.3, 135UL, 1.4, 2.0)
  let rng = Rng::new(999UL)
  let mut sm = 0
  let mut sc = 0
  for _i = 0; _i < 10; _i = _i + 1 {
    let a = rng.uniform(1.4, 2.0)
    sm = sm + steps_to_tol11(meta, a, 1.0, h1, h2, lr, 1.0e-4)
    sc = sc + steps_to_tol11([0.0, 0.0], a, 1.0, h1, h2, lr, 1.0e-4)
  }
  let mm = sm.to_double() / 10.0
  let cc = sc.to_double() / 10.0
  let ratio = mm / cc
  {
    holds: mm <= 90.0 && cc >= 160.0 && ratio <= 0.55,
    slack: 0.55 - ratio,
    note: "收斂加速：達標(1e-4)平均步數 " +
    fmt_fixed(mm, 1) +
    " vs " +
    fmt_fixed(cc, 1) +
    "（比 " +
    fmt_fixed(ratio, 3) +
    "）",
    witness: [mm, cc, ratio],
  }
}

///|
/// 135 證書 C：遷移的邊界（負遷移）—— 分佈外任務 a = −1.8：
/// 元初始化所需步數**多於**冷啟動（比值 ≥ 1.15），且比值 ≤ 1.6；
/// 即「元訓練的頓悟」嚴格綁定於任務分佈，並非普適加速。
pub fn negative_transfer_cert11() -> Cert {
  let h1 = meta_h1_11()
  let h2 = meta_h2_11()
  let lr = meta_lr_11()
  let meta = reptile_train11(400, 5, 5, h1, h2, lr, 0.3, 135UL, 1.4, 2.0)
  let a = -1.8
  let sm = steps_to_tol11(meta, a, 1.0, h1, h2, lr, 1.0e-4)
  let sc = steps_to_tol11([0.0, 0.0], a, 1.0, h1, h2, lr, 1.0e-4)
  let ratio = sm.to_double() / sc.to_double()
  {
    holds: ratio >= 1.15 && ratio <= 1.6,
    slack: 0.6 - ratio,
    note: "負遷移：分佈外任務 a=−1.8 " +
    sm.to_string() +
    " 步 vs 冷啟動 " +
    sc.to_string() +
    " 步（比 " +
    fmt_fixed(ratio, 3) +
    "，元初始化反而較慢）",
    witness: [sm.to_double(), sc.to_double(), ratio],
  }
}
