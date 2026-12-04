///|
/// # 名詞 52–54：代數邏輯與次協調多值推理（第六輪）
///
/// 本模組將領域 01（多值邏輯）推進至三大代數與證明論結構：
/// * **52. Heyting 代數與直覺主義命題邏輯（IPL）**：相對偽補 `a ⇒_H b = max{c | a ∧ c ≤ b}`、
///   Kripke 偏序上閉集語義、排中律失效反例與 **Glivenko 雙重否定定理**（`¬_H¬_H φ = ⊤`）；
/// * **53. MV-代數與 Łukasiewicz 算術邏輯**：Chang (1958) MV-代數 `(A, ⊕, ¬, 0)`、
///   `@rt.trit_luka` 與 `@rt.trit_luka_tnorm` 雙實現、誘導格包絡 `(x→y)→y = max(x,y)`、
///   Chang 距離度量性與 **Mundici ℓ-group 截斷函子 Γ(ℝ,1)**；
/// * **54. Paraconsistent 四值／多值推理**：Belnap `B₄` / Priest `LP` 指定真值集 `D = {T, B}`、
///   爆炸原理（ECQ）失效反例、一致守衛算子 `∘p` 恢復選言三段論（DS），以及結合 `@rt.trit_gate`
///   之次協調知識庫不動點閉包與控制閘隔離。

// =============================================================================
// 52. Heyting 代數與直覺主義命題邏輯 (Heyting Algebra & IPL)
// =============================================================================

///|
/// 線性 Gödel–Heyting 代數 `[0,1]` 上的相對偽補（Heyting 蘊涵）：
/// `a ⇒_H b = 1`（若 `a ≤ b`），否則為 `b`；同步更新 `rf.r0_acc` 與 `@rt.trit_new`。
pub fn heyting_implies(
  rf : RegFile16,
  a : Double,
  b : Double,
) -> Result[Double, String] {
  if a < 0.0 || a > 1.0 || b < 0.0 || b > 1.0 {
    return Err("Heyting 真值必須在 [0, 1] 區間內")
  }
  let res = if a <= b + 1.0e-12 { 1.0 } else { b }
  rf.r0_acc = res
  let t = if res >= 1.0 - 1.0e-12 {
    @rt.Trit::T
  } else if res <= 1.0e-12 {
    @rt.Trit::F
  } else {
    @rt.Trit::U
  }
  let _ = @rt.trit_new(rf, t)
  Ok(res)
}

///|
/// Heyting 偽補（直覺主義否定）：`¬_H a = (a ⇒_H 0)`。
/// 只要 `a > 0` 即有 `¬_H a = 0`，故 `0 < a < 1` 時 `¬_H¬_H a = 1 ≠ a`。
pub fn heyting_neg(rf : RegFile16, a : Double) -> Result[Double, String] {
  heyting_implies(rf, a, 0.0)
}

///|
/// 有限 Kripke 偏序框架 `(W, ≼)`，用於非線性（不可比較世界）之直覺主義命題邏輯模型。
/// `leq_mask[w]` 的第 `u` 位元為 1 代表 `w ≼ u`（可達未來世界）。
#derive(Eq, Debug)
pub(all) struct HeytingPoset {
  n : Int32
  leq_mask : Array[UInt64]
  top_mask : UInt64
}

///|
/// 建立並校驗有限偏序集（檢查自反性 `w ≼ w` 與傳遞性 `w ≼ u ∧ u ≼ v ⇒ w ≼ v`）。
pub fn HeytingPoset::new(
  n : Int32,
  leq_mask : Array[UInt64],
) -> Result[HeytingPoset, String] {
  if n <= 0 || n > 16 || leq_mask.length() != n {
    return Err(
      "HeytingPoset 世界數需滿足 1 ≤ n ≤ 16 且遮罩長度一致",
    )
  }
  let top_mask = (1UL << n) - 1UL
  for w = 0; w < n; w = w + 1 {
    if ((leq_mask[w] >> w) & 1UL) == 0UL {
      return Err("HeytingPoset 違反自反性：世界 " + w.to_string())
    }
    for u = 0; u < n; u = u + 1 {
      if ((leq_mask[w] >> u) & 1UL) != 0UL {
        if (leq_mask[w] & leq_mask[u]) != leq_mask[u] {
          return Err("HeytingPoset 違反傳遞性")
        }
      }
    }
  }
  Ok({ n, leq_mask, top_mask, })
}

///|
/// 檢查子集遮罩 `u` 是否為上閉集（upset / 滿足直覺主義持續性 heredity）：
/// `w ∈ U ∧ w ≼ w' ⇒ w' ∈ U`。
pub fn HeytingPoset::is_upset(self : HeytingPoset, u : UInt64) -> Bool {
  if (u & self.top_mask.lnot()) != 0UL {
    return false
  }
  for w = 0; w < self.n; w = w + 1 {
    if ((u >> w) & 1UL) != 0UL {
      if (u & self.leq_mask[w]) != self.leq_mask[w] {
        return false
      }
    }
  }
  true
}

///|
/// Kripke 上閉集 Heyting 蘊涵：
/// `w ∈ (U ⇒_H V) ⟺ ∀w' ≽ w, (w' ∈ U ⇒ w' ∈ V)`。
pub fn HeytingPoset::upset_implies(
  self : HeytingPoset,
  u : UInt64,
  v : UInt64,
) -> UInt64 {
  let mut out = 0UL
  for w = 0; w < self.n; w = w + 1 {
    let future = self.leq_mask[w]
    let bad = future & u & v.lnot()
    if bad == 0UL {
      out = out | (1UL << w)
    }
  }
  out
}

///|
/// Kripke 上閉集直覺主義否定：`¬_H U = (U ⇒_H ∅)`。
pub fn HeytingPoset::upset_neg(self : HeytingPoset, u : UInt64) -> UInt64 {
  self.upset_implies(u, 0UL)
}

///|
/// **衍生算法（Glivenko 雙重否定翻譯檢驗器）**：
/// 在有限 Heyting 偏序模型上枚舉所有上閉集指派，回傳：
/// `(直覺主義有效率, 雙重否定 ¬_H¬_H 有效率)`。
/// 依 Glivenko 定理：任意古典命題重言式 `φ`（如排中律 `p ∨ ¬p`、Peirce 定律 `((p→q)→p)→p`）
/// 雖可能直覺主義無效（`< 1`），但其雙重否定 `¬_H¬_H φ` 必在所有 Heyting 代數上恆等於 `⊤`（`= 1`）。
pub fn glivenko_double_neg_check(
  poset : HeytingPoset,
  eval_formula : (HeytingPoset, UInt64, UInt64) -> UInt64,
) -> (Double, Double) {
  let upsets : Array[UInt64] = []
  let total_sub = 1 << poset.n
  for m = 0; m < total_sub; m = m + 1 {
    let um = m.to_uint64()
    if poset.is_upset(um) {
      upsets.push(um)
    }
  }
  let mut ipl_valid = 0
  let mut glivenko_valid = 0
  let mut pairs = 0
  for p in upsets {
    for q in upsets {
      let val = eval_formula(poset, p, q) & poset.top_mask
      let nn_val = poset.upset_neg(poset.upset_neg(val))
      if val == poset.top_mask {
        ipl_valid = ipl_valid + 1
      }
      if nn_val == poset.top_mask {
        glivenko_valid = glivenko_valid + 1
      }
      pairs = pairs + 1
    }
  }
  if pairs == 0 {
    (0.0, 0.0)
  } else {
    (
      ipl_valid.to_double() / pairs.to_double(),
      glivenko_valid.to_double() / pairs.to_double(),
    )
  }
}

///|
/// **定理 52（`HEY52`）**：Heyting 伴隨律、相對偽補最大性、排中律反例與 Glivenko 雙重否定定理。
pub fn theorem_heyting_ipl(rf : RegFile16) -> Cert {
  // 1. 有限鏈 {0, 0.25, 0.5, 0.75, 1.0} 上的伴隨律：a ∧ c ≤ b ⟺ c ≤ (a ⇒_H b)
  let grid = [0.0, 0.25, 0.5, 0.75, 1.0]
  let mut adj_ok = 0
  let mut adj_total = 0
  let mut max_prop_ok = 0
  let mut triple_neg_err = 0.0
  for a in grid {
    let na = heyting_neg(rf, a).unwrap_or(0.0)
    let nna = heyting_neg(rf, na).unwrap_or(0.0)
    let nnna = heyting_neg(rf, nna).unwrap_or(0.0)
    let err3 = (nnna - na).abs()
    if err3 > triple_neg_err {
      triple_neg_err = err3
    }
    for b in grid {
      let imp = heyting_implies(rf, a, b).unwrap_or(0.0)
      let mut best_c = 0.0
      for c in grid {
        let meet_ac = if a < c { a } else { c }
        let lhs = meet_ac <= b + 1.0e-12
        let rhs = c <= imp + 1.0e-12
        if lhs == rhs {
          adj_ok = adj_ok + 1
        }
        adj_total = adj_total + 1
        if lhs && c > best_c {
          best_c = c
        }
      }
      if near(best_c, imp, 1.0e-12) {
        max_prop_ok = max_prop_ok + 1
      }
    }
  }
  // 2. 分岔 Kripke 偏序集 W={0,1,2}，其中 0≼1, 0≼2（1 與 2 不可比較）
  let fork = HeytingPoset::new(3, [0b111UL, 0b010UL, 0b100UL]).unwrap()
  // 排中律 p ∨ ¬_H p 與 Peirce 定律 ((p⇒q)⇒p)⇒p
  let (lem_ipl, lem_gliv) = glivenko_double_neg_check(fork, fn(poset, p, _q) {
    p | poset.upset_neg(p)
  })
  let (peirce_ipl, peirce_gliv) = glivenko_double_neg_check(fork, fn(
    poset,
    p,
    q,
  ) {
    let pq = poset.upset_implies(p, q)
    let pqp = poset.upset_implies(pq, p)
    poset.upset_implies(pqp, p)
  })
  // 直覺主義重言式：p ⇒ ¬_H¬_H p 必須 100% 有效
  let (dni_ipl, _) = glivenko_double_neg_check(fork, fn(poset, p, _q) {
    poset.upset_implies(p, poset.upset_neg(poset.upset_neg(p)))
  })
  let holds = adj_ok == adj_total &&
    max_prop_ok == 25 &&
    triple_neg_err < 1.0e-12 &&
    lem_ipl < 1.0 &&
    peirce_ipl < 1.0 &&
    near(lem_gliv, 1.0, 1.0e-12) &&
    near(peirce_gliv, 1.0, 1.0e-12) &&
    near(dni_ipl, 1.0, 1.0e-12)
  {
    holds,
    slack: 1.0 - lem_ipl,
    note: "HEY1 伴隨律=" +
    adj_ok.to_string() +
    "/" +
    adj_total.to_string() +
    "、偽補最大性=" +
    max_prop_ok.to_string() +
    "/25；HEY2 分岔 Kripke 排中律有效率=" +
    fmt_fixed(lem_ipl, 2) +
    "、Peirce=" +
    fmt_fixed(peirce_ipl, 2) +
    "（反例成立），Glivenko ¬¬有效率=" +
    fmt_fixed(lem_gliv, 2) +
    "/" +
    fmt_fixed(peirce_gliv, 2) +
    "、三否定律誤差=" +
    fmt_fixed(triple_neg_err, 9),
    witness: [lem_ipl, peirce_ipl, lem_gliv, peirce_gliv],
  }
}

// =============================================================================
// 53. MV-代數與 Łukasiewicz 算術邏輯 (MV-Algebra & Łukasiewicz Arithmetic Logic)
// =============================================================================

///|
/// MV-代數強析取（截斷和）：`x ⊕ y = min(1, x + y) = ¬x →_L y`，直接委派 `@rt.trit_luka`。
pub fn mv_oplus(
  rf : RegFile16,
  x : Double,
  y : Double,
) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    return Err("MV-代數元素必須位於 [0, 1]")
  }
  @rt.trit_luka(rf, 1.0 - x, y)
}

///|
/// MV-代數強合取（Łukasiewicz t-norm）：`x ⊙ y = max(0, x + y − 1)`，直接委派 `@rt.trit_luka_tnorm`。
pub fn mv_odot(
  rf : RegFile16,
  x : Double,
  y : Double,
) -> Result[Double, String] {
  let v = match @rt.trit_luka_tnorm(x, y) {
    Ok(val) => val
    Err(e) => return Err(e)
  }
  rf.r0_acc = v
  Ok(v)
}

///|
/// MV-代數誘導格上確界（Chang 特徵包絡）：
/// `x ∨_MV y = (x →_L y) →_L y = ¬(¬x ⊕ y) ⊕ y = max(x, y)`。
pub fn mv_join(
  rf : RegFile16,
  x : Double,
  y : Double,
) -> Result[Double, String] {
  let xy = match @rt.trit_luka(rf, x, y) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  @rt.trit_luka(rf, xy, y)
}

///|
/// MV-代數誘導格下確界：
/// `x ∧_MV y = x ⊙ (x →_L y) = min(x, y)`。
pub fn mv_meet(
  rf : RegFile16,
  x : Double,
  y : Double,
) -> Result[Double, String] {
  let xy = match @rt.trit_luka(rf, x, y) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  mv_odot(rf, x, xy)
}

///|
/// Chang MV-距離：`d(x, y) = (x ⊙ ¬y) ⊕ (¬x ⊙ y) = |x − y|`。
pub fn mv_distance(
  rf : RegFile16,
  x : Double,
  y : Double,
) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    return Err("MV-代數元素必須位於 [0, 1]")
  }
  let d1 = match mv_odot(rf, x, 1.0 - y) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let d2 = match mv_odot(rf, 1.0 - x, y) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  mv_oplus(rf, d1, d2)
}

///|
/// **Mundici 範疇等價函子 `Γ(ℝ, u)`**：
/// 將帶強單位 `u > 0` 的阿貝爾格序群（ℓ-group）元素 `g ∈ [0, u]` 正規化截斷至標準 MV-代數 `[0, 1]`，
/// 並把群加法在 `[0, u]` 上的截斷映射為 `mv_oplus`。
pub fn mundici_gamma(
  g : Double,
  strong_unit : Double,
) -> Result[Double, String] {
  if strong_unit <= 0.0 {
    return Err("強單位 u 必須嚴格大於 0")
  }
  Ok(clamp(g / strong_unit, 0.0, 1.0))
}

///|
/// **定理 53（`MV53`）**：Chang MV-代數公理、誘導格包絡、布林極值冪等判準、Chang 度量三角不等式與 Mundici 函子同構。
pub fn theorem_mv_algebra(rf : RegFile16) -> Cert {
  let grid = [0.0, 0.2, 0.4, 0.5, 0.6, 0.8, 1.0]
  let mut chang_err = 0.0
  let mut lattice_err = 0.0
  let mut metric_err = 0.0
  let mut triangle_ok = true
  let mut prelin_ok = true
  let mut idemp_boolean_only = true
  let mut mundici_err = 0.0
  for x in grid {
    let xx_plus = mv_oplus(rf, x, x).unwrap_or(0.0)
    let xx_dot = mv_odot(rf, x, x).unwrap_or(0.0)
    let is_bool = near(x, 0.0, 1.0e-12) || near(x, 1.0, 1.0e-12)
    let is_idemp = near(xx_plus, x, 1.0e-12) && near(xx_dot, x, 1.0e-12)
    if is_bool != is_idemp {
      idemp_boolean_only = false
    }
    for y in grid {
      // Chang 交換公理：(x → y) → y == (y → x) → x == max(x,y)
      let j_xy = mv_join(rf, x, y).unwrap_or(0.0)
      let j_yx = mv_join(rf, y, x).unwrap_or(0.0)
      let m_xy = mv_meet(rf, x, y).unwrap_or(0.0)
      let max_xy = if x > y { x } else { y }
      let min_xy = if x < y { x } else { y }
      let ce = (j_xy - j_yx).abs()
      if ce > chang_err {
        chang_err = ce
      }
      let le = (j_xy - max_xy).abs() + (m_xy - min_xy).abs()
      if le > lattice_err {
        lattice_err = le
      }
      // 預線性公理：(x → y) ∨ (y → x) = 1
      let imp_xy = @rt.trit_luka(rf, x, y).unwrap_or(0.0)
      let imp_yx = @rt.trit_luka(rf, y, x).unwrap_or(0.0)
      let pre = if imp_xy > imp_yx { imp_xy } else { imp_yx }
      if !near(pre, 1.0, 1.0e-12) {
        prelin_ok = false
      }
      // Chang 距離與 |x - y| 一致性 + 三角不等式
      let d_xy = mv_distance(rf, x, y).unwrap_or(0.0)
      let me = (d_xy - (x - y).abs()).abs()
      if me > metric_err {
        metric_err = me
      }
      // Mundici Γ(ℝ, u=10) 同構：Γ(min(u, a+b)) == Γ(a) ⊕ Γ(b)
      let a_ell = x * 10.0
      let b_ell = y * 10.0
      let lhs_m = mundici_gamma(
        if a_ell + b_ell < 10.0 {
          a_ell + b_ell
        } else {
          10.0
        },
        10.0,
      ).unwrap_or(0.0)
      let rhs_m = mv_oplus(
        rf,
        mundici_gamma(a_ell, 10.0).unwrap_or(0.0),
        mundici_gamma(b_ell, 10.0).unwrap_or(0.0),
      ).unwrap_or(0.0)
      let m_diff = (lhs_m - rhs_m).abs()
      if m_diff > mundici_err {
        mundici_err = m_diff
      }
      for z in grid {
        let d_xz = mv_distance(rf, x, z).unwrap_or(0.0)
        let d_yz = mv_distance(rf, y, z).unwrap_or(0.0)
        if d_xz > d_xy + d_yz + 1.0e-12 {
          triangle_ok = false
        }
      }
    }
  }
  let holds = chang_err < 1.0e-12 &&
    lattice_err < 1.0e-12 &&
    metric_err < 1.0e-12 &&
    mundici_err < 1.0e-12 &&
    triangle_ok &&
    prelin_ok &&
    idemp_boolean_only
  {
    holds,
    slack: 0.5 - mv_odot(rf, 0.5, 0.5).unwrap_or(0.0),
    note: "MV1 Chang 公理誤差=" +
    fmt_fixed(chang_err, 9) +
    "、誘導格誤差=" +
    fmt_fixed(lattice_err, 9) +
    "；MV2 冪等僅限布林元=" +
    (if idemp_boolean_only { "是(0.5⊙0.5=0)" } else { "否" }) +
    "；MV3 距離三角不等式=" +
    (if triangle_ok { "✓" } else { "✗" }) +
    "、Mundici 函子誤差=" +
    fmt_fixed(mundici_err, 9),
    witness: [chang_err, lattice_err, metric_err, mundici_err],
  }
}

// =============================================================================
// 54. Paraconsistent 四值／多值推理 (Paraconsistent 4-Valued Reasoning)
// =============================================================================

///|
/// 次協調指定真值判定（Designated values `D = {T, B}`）：
/// 只要具有正證據（`pos_bit == 1`），命題在次協調推論中即視為被斷言（designated）。
pub fn b4_is_designated(v : B4) -> Bool {
  v == B4::T || v == B4::B
}

///|
fn b4_to_rt(v : B4) -> @rt.Trit {
  match v {
    B4::T => @rt.Trit::T
    B4::F => @rt.Trit::F
    B4::U => @rt.Trit::U
    B4::B => @rt.Trit::B
  }
}

///|
/// 古典一致性算子（Consistency operator `∘p`）：
/// 當且僅當命題不處於矛盾態 `B` 且非未知 `U`（即 `v ∈ {T, F}`）時回傳 `B4::T`，否則回傳 `B4::F`。
pub fn b4_consistency_op(v : B4) -> B4 {
  match v {
    B4::T | B4::F => B4::T
    B4::U | B4::B => B4::F
  }
}

///|
/// 枚舉全部 `4² = 16` 組 `(p, q) ∈ B₄ × B₄` 指派，檢驗雙變數次協調推論：
/// `premises(p, q) ∈ D ⟹ conclusion(p, q) ∈ D`，回傳 `(是否有效, 反例數)`。
/// 內部呼叫 `@rt.trit_quant` 匯總前提真值。
pub fn paraconsistent_entails_2var(
  rf : RegFile16,
  premises : (B4, B4) -> Array[B4],
  conclusion : (B4, B4) -> B4,
) -> (Bool, Int32) {
  let all = [B4::U, B4::T, B4::F, B4::B]
  let mut counterexamples = 0
  for p in all {
    for q in all {
      let ps = premises(p, q)
      let trits : Array[@rt.Trit] = []
      let mut all_desig = true
      for item in ps {
        trits.push(b4_to_rt(item))
        if !b4_is_designated(item) {
          all_desig = false
        }
      }
      let _ = @rt.trit_quant(rf, @rt.QuantKind::ForAll, trits)
      if all_desig && !b4_is_designated(conclusion(p, q)) {
        counterexamples = counterexamples + 1
      }
    }
  }
  (counterexamples == 0, counterexamples)
}

///|
/// **衍生算法（次協調知識庫不動點閉包與安全控制閘）**：
/// 在 `n` 個命題節點上，以資訊序 `⊕_k`（`B4::oplus`）合併多源感測器證據，
/// 並沿確定性規則 `(antecedent_idx, consequent_idx)` 傳播指定真值，直到達 `B₄ⁿ` 不動點；
/// 最後以 RoB `@rt.trit_gate` 對指定通道輸出控制量（若該通道被 `B` 污染則攔截回傳 `Err`）。
pub fn paraconsistent_kb_closure(
  rf : RegFile16,
  num_nodes : Int32,
  evidence_pairs : Array[(Int32, B4)],
  rules : Array[(Int32, Int32)],
  query_node : Int32,
) -> (Array[B4], Result[Double, String]) {
  let state = Array::make(num_nodes, B4::U)
  for pair in evidence_pairs {
    let (idx, v) = pair
    if idx >= 0 && idx < num_nodes {
      state[idx] = state[idx].oplus(v)
    }
  }
  let mut changed = true
  let mut steps = 0
  while changed && steps < num_nodes + 4 {
    changed = false
    steps = steps + 1
    for rule in rules {
      let (src, dst) = rule
      if src >= 0 && src < num_nodes && dst >= 0 && dst < num_nodes {
        if b4_is_designated(state[src]) {
          // 若前件為 T 推導出 T；若前件為 B 則傳播衝突證據
          let inferred = if state[src] == B4::B { B4::B } else { B4::T }
          let next_v = state[dst].oplus(inferred)
          if next_v != state[dst] {
            state[dst] = next_v
            changed = true
          }
        }
      }
    }
  }
  rf.r2_cnt = steps
  let gate_res = if query_node >= 0 && query_node < num_nodes {
    @rt.trit_gate(rf, b4_to_rt(state[query_node]), 1.0, -1.0, 0.0)
  } else {
    Err("查詢節點越界")
  }
  (state, gate_res)
}

///|
/// **定理 54（`PARA54`）**：爆炸原理（ECQ）反例、無守衛選言三段論（DS）反例、一致守衛 `∘p` 恢復 DS 定理，以及次協調知識庫局部矛盾隔離。
pub fn theorem_paraconsistent(rf : RegFile16) -> Cert {
  // 1. 爆炸原理 ECQ: p, ¬p |= q 在次協調邏輯失敗（p=B, q=U/F 共 2 個反例）
  let (ecq_holds, ecq_ce) = paraconsistent_entails_2var(
    rf,
    fn(p, _q) { [p, p.knot()] },
    fn(_p, q) { q },
  )
  // 2. 無守衛選言三段論 DS: ¬p, p ∨ q |= q 在 p=B, q=U/F 時失敗（2 個反例）
  let (ds_holds, ds_ce) = paraconsistent_entails_2var(
    rf,
    fn(p, q) { [p.knot(), p.kor(q)] },
    fn(_p, q) { q },
  )
  // 3. 帶一致性算子 ∘p 的選言三段論：∘p, ¬p, p ∨ q |= q 100% 成立（0 反例）
  let (guarded_ds_holds, guarded_ds_ce) = paraconsistent_entails_2var(
    rf,
    fn(p, q) { [b4_consistency_op(p), p.knot(), p.kor(q)] },
    fn(_p, q) { q },
  )
  // 4. 次協調知識庫閉包：節點 0 收到衝突證據 (T 與 F -> B)，透過 0->1 僅污染分支 1；
  // 獨立安全分支 2->3（節點 2 為 T）保持純淨 T 且通過 @rt.trit_gate！
  let (kb, gate_clean) = paraconsistent_kb_closure(
    rf,
    4,
    [(0, B4::T), (0, B4::F), (2, B4::T)],
    [(0, 1), (2, 3)],
    3,
  )
  let (_, gate_contradict) = paraconsistent_kb_closure(
    rf,
    4,
    [(0, B4::T), (0, B4::F), (2, B4::T)],
    [(0, 1), (2, 3)],
    1,
  )
  let clean_ok = kb[0] == B4::B &&
    kb[1] == B4::B &&
    kb[2] == B4::T &&
    kb[3] == B4::T &&
    gate_clean == Ok(1.0) &&
    gate_contradict is Err(_)
  let holds = !ecq_holds &&
    ecq_ce == 2 &&
    !ds_holds &&
    ds_ce == 2 &&
    guarded_ds_holds &&
    guarded_ds_ce == 0 &&
    clean_ok
  {
    holds,
    slack: (ecq_ce + ds_ce).to_double(),
    note: "PARA1 爆炸原理 ECQ 反例=" +
    ecq_ce.to_string() +
    "/16、無守衛 DS 反例=" +
    ds_ce.to_string() +
    "/16；PARA2 一致守衛 ∘p 恢復 DS 反例=" +
    guarded_ds_ce.to_string() +
    "/16；PARA3 知識庫矛盾隔離 kb=[B,B,T,T]、@rt.trit_gate 攔截 B=" +
    (if clean_ok { "✓" } else { "✗" }),
    witness: [ecq_ce.to_double(), ds_ce.to_double(), guarded_ds_ce.to_double()],
  }
}
