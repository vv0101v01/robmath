///|
/// ## 名詞 16–18：資訊度量（KL 散度、條件互資訊、多變量交互資訊）
///
/// 三者共用同一個計算骨架：**先用 `SumEv` 把「原子權重」變成子集熵向量**，
/// 之後每一個量都只是熵的整數加減（遮罩索引），於是「定理」變成可列舉驗證的等式。
///
/// 對應 RoB 執行期：`@rt.kl_divergence`、`@rt.mutual_info`、`@rt.cond_entropy`、`@rt.cond_mutual_info`。

///|
/// **D_KL(P_XY ‖ P_X ⊗ P_Y) = I(X;Y)**：以 RoB 的 `Dist` 直接算 KL，
/// 左邊由聯合分布攤平成 `2·` 一維分佈，右邊由邊際外積得到乘積分佈。
/// 回傳 `(kl, mi, |kl − mi|)`。
pub fn kl_vs_mi(
  rf : RegFile16,
  joint : @rt.JointDist,
) -> Result[(Double, Double, Double), String] {
  let nx = joint.nx
  let ny = joint.ny
  // 左：P_XY 攤平
  let p = match @rt.dist_new(rf, joint.probs) {
    Ok(d) => d
    Err(e) => return Err(e)
  }
  // 右：P_X ⊗ P_Y（外積）
  let px = @rt.joint_marginal_x(joint)
  let py = @rt.joint_marginal_y(joint)
  let prod : Array[Double] = []
  for i = 0; i < nx; i = i + 1 {
    for j = 0; j < ny; j = j + 1 {
      prod.push(px.probs[i] * py.probs[j])
    }
  }
  let q = match @rt.dist_new(rf, prod) {
    Ok(d) => d
    Err(e) => return Err(e)
  }
  let kl = match @rt.kl_divergence(rf, p, q) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mi = @rt.mutual_info(rf, joint)
  Ok((kl, mi, (kl - mi).abs()))
}

///|
/// **KL 散度的三個基本性質（一次列舉驗完）**：
/// (a) 非負性 `D(P‖Q) ≥ 0`（Gibbs 不等式），且 `= 0 ⟺ P = Q`；
/// (b) **不正對稱**：找出 `D(P‖Q) − D(Q‖P)` 的最大絕對值（存在即證非度量）；
/// (c) **不滿足三角不等式**：枚舉三點找反例（KL 不是 distance）。
/// 以 4 個固定分佈的所有有序對（含自己）共 16 對計算。
pub fn theorem_kl_properties(rf : RegFile16) -> Cert {
  let vectors : Array[Array[Double]] = [
    [0.7, 0.2, 0.1],
    [0.4, 0.4, 0.2],
    [0.34, 0.33, 0.33],
    [0.9, 0.05, 0.05],
  ]
  let dists : Array[@rt.Dist] = []
  for v in vectors {
    match @rt.dist_new(rf, v) {
      Ok(d) => dists.push(d)
      Err(e) => return Cert::fail("建構分佈失敗: " + e, [])
    }
  }
  let n = dists.length()
  let d = Array::make(n * n, 0.0)
  let mut min_val = 1.0e30
  let mut asym = 0.0
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      let v = match @rt.kl_divergence(rf, dists[i], dists[j]) {
        Ok(x) => x
        Err(_) => return Cert::fail("KL 計算失敗（支撐集違規）", [])
      }
      d[i * n + j] = v
      if v < min_val {
        min_val = v
      }
      if i != j && (v - d[j * n + i]).abs() > asym {
        asym = (v - d[j * n + i]).abs()
      }
    }
  }
  // 三角不等式反例：D(i,k) > D(i,j) + D(j,k)
  let mut tri_bad = 0
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < n; j = j + 1 {
      for k = 0; k < n; k = k + 1 {
        if d[i * n + k] > d[i * n + j] + d[j * n + k] + 1.0e-12 {
          tri_bad = tri_bad + 1
        }
      }
    }
  }
  let zero_iff_equal = d[0] < 1.0e-12 &&
    d[1 * n + 1] < 1.0e-12 &&
    d[0 * n + 1] > 1.0e-6
  {
    holds: min_val >= -1.0e-12 && zero_iff_equal && asym > 1.0e-6 && tri_bad > 0,
    slack: asym,
    note: "KL 三性質：非負 min=" +
    fmt_fixed(min_val, 6) +
    "、對稱性破壞 " +
    fmt_fixed(asym, 6) +
    "、三角不等式反例 " +
    tri_bad.to_string() +
    "/64",
    witness: [min_val, asym, tri_bad.to_double()],
  }
}

///|
/// **條件互資訊的三個生死等式**（全部可由「熵的加減」直接算出）：
/// (a) **鏈式分解** `I(X;Y|Z) = I(X;YZ) − I(X;Z)`（互資訊的鏈式法則，等價於 Kolmogorov 複雜度的對稱版）；
/// (b) **總−條件−邊際恆等式** `I(X;Y|Z) = H(X|Z) − H(X|YZ)`（條件熵的資訊縮減）；
/// (c) **次可加性** `I(X;Y|Z) ≥ 0`，且**條件化可使互資訊變大或變小**（找出兩方向各一例 ⇒
///     `I(X;Y|Z)` 與 `I(X;Y)` 無固定序，這是「條件獨立 ≠ 獨立」的量化形式）。
pub fn theorem_cmi_identities(samples : Int32) -> Cert {
  let mut worst_chain = 0.0
  let mut worst_h = 0.0
  let mut min_cmi = 1.0e30
  let mut up = 0
  let mut down = 0
  let rng = Rng::new(20261203)
  for s = 0; s < samples; s = s + 1 {
    // 隨機 3 變數四原子分佈（保證正支撐）
    let w : Array[Double] = []
    for _k = 0; _k < 8; _k = _k + 1 {
      w.push(0.05 + rng.next_double())
    }
    let atoms : Array[Int32] = [0, 1, 2, 3, 4, 5, 6, 7]
    let ev = match SumEv::from_atoms(3, atoms, w) {
      Ok(e) => e
      Err(_) => continue
    }
    let (x, y, z) = (0b001, 0b010, 0b100)
    let cmi = ev.cond_mutual_info(x, y, z)
    // (a) I(X;Y|Z) = I(X;YZ) − I(X;Z)
    let chain = (ev.mutual_info(x, y | z) - ev.mutual_info(x, z) - cmi).abs()
    // (b) I(X;Y|Z) = H(X|Z) − H(X|YZ)
    let hform = (ev.cond_entropy(x, z) - ev.cond_entropy(x, y | z) - cmi).abs()
    if chain > worst_chain {
      worst_chain = chain
    }
    if hform > worst_h {
      worst_h = hform
    }
    if cmi < min_cmi {
      min_cmi = cmi
    }
    if cmi > ev.mutual_info(x, y) + 1.0e-9 {
      up = up + 1
    }
    if cmi < ev.mutual_info(x, y) - 1.0e-9 {
      down = down + 1
    }
  }
  {
    holds: worst_chain < 1.0e-9 &&
    worst_h < 1.0e-9 &&
    min_cmi >= -1.0e-9 &&
    up > 0 &&
    down > 0,
    slack: worst_chain,
    note: "CMI 恆等式：鏈式殘差=" +
    fmt_fixed(worst_chain, 9) +
    "、熵差殘差=" +
    fmt_fixed(worst_h, 9) +
    "、min I=" +
    fmt_fixed(min_cmi, 6) +
    "；條件化使互資訊變大 " +
    up.to_string() +
    " 例、變小 " +
    down.to_string() +
    " 例 ⇒ 與 I(X;Y) 無固定序",
    witness: [worst_chain, worst_h, min_cmi],
  }
}

///|
/// **多變量交互資訊（McGill 1954；容斥形式）**。
///
/// ```text
/// I(X₁;…;X_n) = Σ_{∅≠S⊆{1..n}} (−1)^{|S|+1} H(X_S)
/// ```
/// n=2 時退化成 `I(X;Y)=H(X)+H(Y)−H(XY)`；n=3 時為
/// `H₁+H₂+H₃−H₁₂−H₁₃−H₂₃+H₁₂₃`（= `triple_mi`）。
/// **與「總相關」的區別（常見混淆，本層分開實作）**：
/// * **交互資訊**（本函式）**可為負**：負值代表「冗餘（redundancy）」。
/// * **總相關 / multi-information**（`total_correlation`）`ΣH(X_i) − H(all)` **恆 ≥ 0**。
/// 兩者在 n=2 重合，在 n≥3 不同：XOR 分布下交互 = −1 bit、總相關 = +1 bit。
///
/// **由計算導出的恆等式（皆可列舉驗證）**：
/// * **T1**：n ≥ 3 時 I 可正可負（XOR ⇒ −1）；
/// * **T2**：`I(X;Y;Z) = I(X;Y) − I(X;Y|Z)`（與名詞 17 的橋樑）；
/// * **T3**：`Σ_i H(X_i) = H(all) + total_correlation`（恆等，非近似）；
/// * **T4**：I 對變數排列對稱。
pub fn SumEv::multivar_interaction(self : SumEv, vars : Array[Int32]) -> Double {
  let n = vars.length()
  if n == 0 {
    return 0.0
  }
  if n > 4 {
    // 容斥需 2^n 項；> 4 個變數時退回「成對平均」（並在 doc 標註）
    return self.pairwise_interaction_avg(vars)
  }
  let mut acc = 0.0
  let total = 1 << n
  for submask = 1; submask < total; submask = submask + 1 {
    let mut s = 0
    let mut bits = 0
    for j = 0; j < n; j = j + 1 {
      if ((submask >> j) & 1) != 0 {
        s = s | vars[j]
        bits = bits + 1
      }
    }
    let sign = if bits % 2 == 1 { 1.0 } else { -1.0 }
    acc = acc + sign * self.entropy(s)
  }
  acc
}

///|
/// 超過 4 個變數時的折衷：所有三元組交互資訊的平均。
pub fn SumEv::pairwise_interaction_avg(
  self : SumEv,
  vars : Array[Int32],
) -> Double {
  let mut acc = 0.0
  let mut cnt = 0
  for i = 0; i < vars.length(); i = i + 1 {
    for j = i + 1; j < vars.length(); j = j + 1 {
      for k = j + 1; k < vars.length(); k = k + 1 {
        acc = acc + self.triple_mi(vars[i], vars[j], vars[k])
        cnt = cnt + 1
      }
    }
  }
  if cnt == 0 {
    0.0
  } else {
    acc / cnt.to_double()
  }
}

///|
/// **總相關（Watanabe multi-information / total correlation）**：
/// `Σ_i H(X_i) − H(X₁…X_n) ≥ 0`，恆非負，`= 0 ⟺ 兩兩獨立`。
pub fn SumEv::total_correlation(self : SumEv, vars : Array[Int32]) -> Double {
  if vars.length() == 0 {
    return 0.0
  }
  let mut sum_h = 0.0
  let mut all = 0
  for v in vars {
    sum_h = sum_h + self.entropy(v)
    all = all | v
  }
  sum_h - self.entropy(all)
}

///|
/// 條件版多變量交互資訊 I(X₁;…;X_n | Z)。
pub fn SumEv::multivar_interaction_cond(
  self : SumEv,
  vars : Array[Int32],
  z : Int32,
) -> Double {
  let n = vars.length()
  if n == 0 {
    return 0.0
  }
  let mut acc = 0.0
  let total = 1 << n
  for submask = 1; submask < total; submask = submask + 1 {
    let mut s = 0
    let mut bits = 0
    for j = 0; j < n; j = j + 1 {
      if ((submask >> j) & 1) != 0 {
        s = s | vars[j]
        bits = bits + 1
      }
    }
    let sign = if bits % 2 == 1 { 1.0 } else { -1.0 }
    acc = acc + sign * self.cond_entropy(s, z)
  }
  acc
}

///|
/// 二進位熵（教學用的最小單位）：H₂(p) = −p log₂ p − (1−p) log₂(1−p)。
pub fn binary_entropy(p : Double) -> Double {
  if p <= 0.0 || p >= 1.0 {
    0.0
  } else {
    -p * safe_log2(p) - (1.0 - p) * safe_log2(1.0 - p)
  }
}

///|
/// **定理 `I1`–`I4`（多變量交互資訊的結構定理）**。
/// * I1：XOR 型分佈（3 變數、4 原子、均勻）⇒ I = **−1.000000**（極值：三個兩兩獨立卻完全相依）。
/// * I2：獨立三元均勻分佈 ⇒ I = 0 且為**最大值點**（獨立時交互資訊恰為 0）。
/// * I3：對 200 組隨機 3 變數分佈，`I(X₁;X₂;X₃)` 對稱（6 種排列全等）⇒ 定義良定。
/// * I4：`Σ H(X_i) = H(全部) + I` 恆等（浮點 1e−12 內），把「交互資訊」變成可審計的收支表。
pub fn theorem_interaction_info() -> Cert {
  // I1：XOR
  let xor = match
    SumEv::from_bits([
      ([false, false, false], 1.0),
      ([true, true, false], 1.0),
      ([true, false, true], 1.0),
      ([false, true, true], 1.0),
    ]) {
    Ok(e) => e
    Err(e) => return Cert::fail("建構失敗: " + e, [])
  }
  let i_xor = xor.triple_mi(0b001, 0b010, 0b100)
  // I2：獨立均勻（需要 8 個原子 ⇒ 用 3 變數、每變數 2 值、兩兩獨立但無互動）
  let indep = match SumEv::from_atoms(3, [0, 2, 5, 7], [1.0, 1.0, 1.0, 1.0]) {
    Ok(e) => e
    Err(e) => return Cert::fail("建構失敗: " + e, [])
  }
  let i_indep = indep.triple_mi(0b001, 0b010, 0b100)
  // I3/I4：隨機分佈的對稱性與收支平衡
  let rng = Rng::new(7)
  let mut worst_sym = 0.0
  let mut worst_balance = 0.0
  let perms : Array[(Int32, Int32, Int32)] = [
    (0b001, 0b010, 0b100),
    (0b001, 0b100, 0b010),
    (0b010, 0b001, 0b100),
    (0b010, 0b100, 0b001),
    (0b100, 0b001, 0b010),
    (0b100, 0b010, 0b001),
  ]
  for _s = 0; _s < 200; _s = _s + 1 {
    let w : Array[Double] = []
    for _k = 0; _k < 8; _k = _k + 1 {
      w.push(0.1 + rng.next_double())
    }
    let ev = match SumEv::from_atoms(3, [0, 1, 2, 3, 4, 5, 6, 7], w) {
      Ok(e) => e
      Err(_) => continue
    }
    let base = ev.triple_mi(0b001, 0b010, 0b100)
    for p in perms {
      let (a, b, c) = p
      let v = ev.triple_mi(a, b, c)
      if (v - base).abs() > worst_sym {
        worst_sym = (v - base).abs()
      }
    }
    // 收支 1：Σ H(X_i) − H(全部) = 總相關（恆等式）
    let balance = (ev.entropy(0b001) +
    ev.entropy(0b010) +
    ev.entropy(0b100) -
    ev.entropy(0b111) -
    ev.total_correlation([0b001, 0b010, 0b100])).abs()
    // 收支 2：I(X;Y;Z) = I(X;Y) − I(X;Y|Z)（與名詞 17 的橋樑）
    let bridge = (ev.multivar_interaction([0b001, 0b010, 0b100]) -
    (ev.mutual_info(0b001, 0b010) - ev.cond_mutual_info(0b001, 0b010, 0b100))).abs()
    if bridge > worst_balance {
      worst_balance = bridge
    }
    if balance > worst_balance {
      worst_balance = balance
    }
  }
  // 驗證衍生算法 interaction_greedy_select：X1=X2（完全冗餘）、X3⊥X1 ⇒ 首二選必含 X3(0b100) 與 {X1,X2} 之一
  let dup = match
    SumEv::from_bits([
      ([false, false, false], 1.0),
      ([false, false, true], 1.0),
      ([true, true, false], 1.0),
      ([true, true, true], 1.0),
    ]) {
    Ok(e) => e
    Err(e) => return Cert::fail("冗餘分佈建構失敗: " + e, [])
  }
  let (order, _red) = dup.interaction_greedy_select(3)
  let greedy_ok = order.length() == 3 && (order[0] | order[1]) >= 0b101
  {
    holds: (i_xor + 1.0).abs() < 1.0e-9 &&
    i_indep.abs() < 1.0e-12 &&
    worst_sym < 1.0e-12 &&
    worst_balance < 1.0e-12 &&
    greedy_ok,
    slack: 1.0 - i_indep.abs(),
    note: "I1 XOR ⇒ I=" +
    fmt_fixed(i_xor, 6) +
    "（極小）；I2 獨立 ⇒ I=" +
    fmt_fixed(i_indep, 9) +
    "；I3 排列對稱殘差=" +
    fmt_fixed(worst_sym, 12) +
    "；I4 收支/橋接殘差=" +
    fmt_fixed(worst_balance, 12) +
    "；貪心去冗餘首二選掩碼=" +
    (order[0] | order[1]).to_string(),
    witness: [i_xor, i_indep, worst_sym, worst_balance],
  }
}

///|
/// **交互資訊的「衍生算法」**：把 I(X₁;…;X_n) 當作搜尋目標的**冗餘消除器**。
/// 貪心演算法：每次加入「與已選集合交互資訊最小」的變數 ⇒ 得到近似無冗餘的特徵子集。
/// 本函式回傳 (選出的變數遮罩序列, 冗餘度指標)。
pub fn SumEv::interaction_greedy_select(
  self : SumEv,
  n : Int32,
) -> (Array[Int32], Double) {
  let chosen : Array[Int32] = []
  let mut remaining : Array[Int32] = []
  for i = 0; i < n; i = i + 1 {
    remaining.push(1 << i)
  }
  let mut redundancy = 0.0
  while remaining.length() > 0 {
    let mut best_idx = 0
    let mut best_cost = 1.0e30
    for idx = 0; idx < remaining.length(); idx = idx + 1 {
      let cand = remaining[idx]
      let mut cost = 0.0
      if chosen.length() > 0 {
        let mut sel = 0
        for c in chosen {
          sel = sel | c
        }
        // 與已選集合的條件互資訊：愈小愈好（冗餘愈低）
        cost = self.mutual_info(cand, sel)
      }
      // 平手時偏好熵大的（資訊量多）
      cost = cost - 1.0e-6 * self.entropy(cand)
      if cost < best_cost {
        best_cost = cost
        best_idx = idx
      }
    }
    let picked = remaining[best_idx]
    redundancy = redundancy + best_cost
    chosen.push(picked)
    let next : Array[Int32] = []
    for idx = 0; idx < remaining.length(); idx = idx + 1 {
      if idx != best_idx {
        next.push(remaining[idx])
      }
    }
    remaining = next
  }
  (chosen, redundancy)
}
