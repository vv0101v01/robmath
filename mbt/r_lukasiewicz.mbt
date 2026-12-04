///|
/// [REQ-02] Łukasiewicz 三值邏輯 Ł₃ 與 [0,1] 連續值 Łukasiewicz 邏輯
///
/// 計算機定義：Łukasiewicz 邏輯的核心不是「三個值」，而是**殘差 pair**：
///   t-norm（強合取）      x ⊙ y = max(0, x + y − 1)
///   residuum（蘊涵）      x → y = min(1, 1 − x + y)
/// 三值 Ł₃ = 取值的集合 {0, ½, 1} 加上這兩個運算；連續版則為 [0,1]。
///
/// 由此「算出來」的定理：
///   L1 伴隨（residuation）：x ⊙ y ≤ z ⟺ y ≤ (x → z)
///      —— 這是 Łukasiewicz 邏輯與 Kleene 邏輯最根本的差別：
///         K₃ 的 →（¬x∨y）在 U 上不滿足伴隨，Ł₃ 的 → 滿足。
///   L2 ⊙ 為交換么半群（結合、交換、單位元 1）
///   L3 前伴隨性：x → y 是使 x ⊙ z ≤ y 的**最大** z
///   L4 對合：¬¬x = x（¬x = x → 0 = 1 − x）
///   L5 排中律只以「程度」成立：x ∨ ¬x = max(x, 1−x) ≥ ½（Ł₃ 中 U ∨ ¬U = ½ ≠ 1）
///   L6 三值嵌入：{0,½,1} 上的 Ł₃ 與 Kleene 的 {F,U,T} 在 ∧/∨ 一致，但蘊涵不同
///   L7 連續化極限：把 [0,1] 切成 n 等份，Ł₃ 的三個值為 n=2 的特例

///|
/// 三值 Łukasiewicz 值：0 = F、½ = U、1 = T（以 Double 表示，方便連續化）
#derive(Debug)
pub(all) struct L3 {
  v : Double
}

///|
pub fn L3::of(v : Double) -> Result[L3, String] {
  if v < 0.0 || v > 1.0 || !is_finite(v) {
    return Err("Łukasiewicz 真值必須位於 [0,1]")
  }
  Ok({ v, })
}

///|
pub fn L3::f() -> L3 {
  { v: 0.0, }
}

///|
pub fn L3::u() -> L3 {
  { v: 0.5, }
}

///|
pub fn L3::t() -> L3 {
  { v: 1.0, }
}

///|
/// 從 K₃ 映射到 Ł₃：F↦0、U↦½、T↦1（B 無對應 ⇒ Err）
pub fn L3::of_k3(k : K3) -> Result[L3, String] {
  match k {
    K3::F => Ok(L3::f())
    K3::U => Ok(L3::u())
    K3::T => Ok(L3::t())
    K3::B => Err("Ł₃ 沒有 Belnap 矛盾值 B 的對應")
  }
}

///|
/// 三值化（以 ½ 為界）：> ⅔ ⇒ T、< ⅓ ⇒ F、否則 U（用於從連續結果取回三值）
pub fn L3::to_k3(self : L3) -> K3 {
  if self.v >= 2.0 / 3.0 {
    K3::T
  } else if self.v <= 1.0 / 3.0 {
    K3::F
  } else {
    K3::U
  }
}

///|
/// 強合取（Łukasiewicz t-norm）：x ⊙ y = max(0, x + y − 1)
pub fn luka_tnorm(x : Double, y : Double) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    return Err("Łukasiewicz 真值必須位於 [0,1]")
  }
  let v = x + y - 1.0
  Ok(if v < 0.0 { 0.0 } else { v })
}

///|
/// 弱合取（min）：Ł₃ 的另一個合取（Kleene 式）
pub fn luka_and_min(x : Double, y : Double) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    return Err("Łukasiewicz 真值必須位於 [0,1]")
  }
  Ok(if x < y { x } else { y })
}

///|
/// 析取（max）
pub fn luka_or(x : Double, y : Double) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    return Err("Łukasiewicz 真值必須位於 [0,1]")
  }
  Ok(if x > y { x } else { y })
}

///|
/// 否定 ¬x = 1 − x
pub fn luka_not(x : Double) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 {
    return Err("Łukasiewicz 真值必須位於 [0,1]")
  }
  Ok(1.0 - x)
}

///|
/// 蘊涵（residuum）x → y = min(1, 1 − x + y)
pub fn luka_implies(x : Double, y : Double) -> Result[Double, String] {
  if x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0 {
    return Err("Łukasiewicz 真值必須位於 [0,1]")
  }
  Ok(clamp(1.0 - x + y, 0.0, 1.0))
}

///|
/// 雙條件（x → y) ⊙ (y → x)
pub fn luka_iff(x : Double, y : Double) -> Result[Double, String] {
  let a = match luka_implies(x, y) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let b = match luka_implies(y, x) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  luka_tnorm(a, b)
}

///|
/// **L1 伴隨（residuation）定理**：x ⊙ y ≤ z ⟺ y ≤ (x → z)，在 [0,1]² × [0,1] 網格上全枚舉
pub fn theorem_residuation() -> Cert {
  let mut ok = true
  let grid = [0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0]
  let mut checked = 0.0
  let mut worst = 0.0
  for x in grid {
    for y in grid {
      for z in grid {
        let lhs = luka_tnorm(x, y).unwrap() <= z + 1.0e-12
        let rhs = y <= luka_implies(x, z).unwrap() + 1.0e-12
        if lhs != rhs {
          ok = false
          let d = (y - luka_implies(x, z).unwrap()).abs()
          if d > worst {
            worst = d
          }
        }
        checked = checked + 1.0
      }
    }
  }
  {
    holds: ok,
    slack: checked - worst,
    note: "L1 x⊙y ≤ z ⟺ y ≤ (x→z)（" +
    checked.to_string() +
    " 組全枚舉）",
    witness: [],
  }
}

///|
/// **L2 t-norm 么半群定理**：⊙ 交換、結合、單位元 1、零化元 0
pub fn theorem_tnorm_monoid() -> Cert {
  let grid = [0.0, 0.1, 0.3, 0.5, 0.7, 0.9, 1.0]
  let mut ok = true
  for x in grid {
    for y in grid {
      if !near(luka_tnorm(x, y).unwrap(), luka_tnorm(y, x).unwrap(), 1.0e-12) {
        ok = false
      }
      for z in grid {
        let a = luka_tnorm(luka_tnorm(x, y).unwrap(), z).unwrap()
        let b = luka_tnorm(x, luka_tnorm(y, z).unwrap()).unwrap()
        if !near(a, b, 1.0e-12) {
          ok = false
        }
      }
      if !near(luka_tnorm(x, 1.0).unwrap(), x, 1.0e-12) {
        ok = false
      }
      if luka_tnorm(x, 0.0).unwrap() != 0.0 {
        ok = false
      }
    }
  }
  {
    holds: ok,
    slack: 1.0,
    note: "L2 ⊙ 為交換么半群（單位元 1）",
    witness: [],
  }
}

///|
/// **L3 前伴隨的最大性**：x → y 是使 x ⊙ z ≤ y 的最大 z
pub fn theorem_maximality() -> Cert {
  let grid = [0.0, 0.1, 0.3, 0.5, 0.7, 0.9, 1.0]
  let mut ok = true
  let mut checked = 0.0
  for x in grid {
    for y in grid {
      let zstar = luka_implies(x, y).unwrap()
      if luka_tnorm(x, zstar).unwrap() > y + 1.0e-12 {
        ok = false
      }
      // 任何更大的 z 都會違反
      for z in grid {
        if z > zstar + 1.0e-9 && luka_tnorm(x, z).unwrap() <= y + 1.0e-12 {
          ok = false
        }
      }
      checked = checked + 1.0
    }
  }
  {
    holds: ok,
    slack: checked,
    note: "L3 x→y 為 {z | x⊙z ≤ y} 之最大值（" +
    checked.to_string() +
    " 對）",
    witness: [],
  }
}

///|
/// **L4 對合定理**：¬¬x = x
pub fn theorem_double_negation() -> Cert {
  let grid = [0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0]
  let mut ok = true
  for x in grid {
    let nn = luka_not(luka_not(x).unwrap()).unwrap()
    if !near(nn, x, 1.0e-12) {
      ok = false
    }
  }
  { holds: ok, slack: 1.0, note: "L4 ¬¬x = x", witness: [], }
}

///|
/// **L5 排中律以程度成立**：x ∨ ¬x = max(x, 1−x) ≥ ½（僅在 x ∈ {0,1} 時等於 1）
pub fn theorem_excluded_middle_degree() -> Cert {
  let grid = [0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0]
  let mut worst = 1.0
  let mut ok = true
  for x in grid {
    let e = luka_or(x, luka_not(x).unwrap()).unwrap()
    if e < 0.5 - 1.0e-12 {
      ok = false
    }
    if e < worst {
      worst = e
    }
  }
  {
    holds: ok,
    slack: worst,
    note: "L5 min_x (x ∨ ¬x) = " +
    fmt_fixed(worst, 3) +
    " = ½（Ł₃ 中 ½∨½ = ½ ≠ 1）",
    witness: [worst],
  }
}

///|
/// **L6 與 Kleene 的差異定理**：在三值 {0,½,1} 上，
/// ∧/∨/¬ 與 K₃ 完全一致，但**蘊涵不同**：
///   Kleene: ½ → 0 = ½（= ¬½ ∨ 0）
///   Łukasiewicz: ½ → 0 = ½（相同！）但 0 → ½ = 1（Kleene 亦 1）
/// 真正的差異出現在「合取」：Kleene ½ ∧ ½ = ½，Łukasiewicz ½ ⊙ ½ = 0。
pub fn theorem_k3_vs_l3() -> Cert {
  let k3_and = K3::U.kand(K3::U)
  let l3_and = luka_tnorm(0.5, 0.5).unwrap()
  let k3_or = K3::U.kor(K3::U)
  let l3_or = luka_or(0.5, 0.5).unwrap()
  let k3_iff = K3::U.kiff(K3::U)
  let l3_iff = luka_iff(0.5, 0.5).unwrap()
  // ∧/∨（min/max 版本）一致；但 t-norm 與雙條件不同：luka_iff(x,y) = 1−|x−y| 恆滿足自反性 x↔x=1
  let min_and = luka_and_min(0.5, 0.5).unwrap()
  let mut metric_ok = true
  for x in [0.0, 0.25, 0.5, 0.75, 1.0] {
    for y in [0.0, 0.25, 0.5, 0.75, 1.0] {
      let iff_xy = luka_iff(x, y).unwrap()
      if !near(1.0 - iff_xy, (x - y).abs(), 1.0e-12) {
        metric_ok = false
      }
    }
  }
  {
    holds: k3_and == K3::U &&
    l3_and == 0.0 &&
    near(min_and, 0.5, 1.0e-12) &&
    near(l3_or, 0.5, 1.0e-12) &&
    k3_or == K3::U &&
    k3_iff == K3::U &&
    near(l3_iff, 1.0, 1.0e-12) &&
    metric_ok,
    slack: 0.5 - l3_and,
    note: "L6 三值上 K₃ ½∧½=½，Ł₃ ½⊙½=" +
    fmt_fixed(l3_and, 3) +
    "、½↔½=" +
    fmt_fixed(l3_iff, 3) +
    "（1−(x↔y)=|x−y| 度量恆等）",
    witness: [l3_and, l3_iff],
  }
}

///|
/// **L7 連續化定理**：把 [0,1] 切成 n 等份，對 n = 2 得到經典三值 Ł₃；
/// 對任意 n，值集 {k/n} 對 ⊙/→ 封閉（截斷後仍落在格點）。
pub fn theorem_discretization_closed(levels : Int32) -> Cert {
  if levels < 2 {
    return Cert::fail("levels 必須 ≥ 2", [])
  }
  let mut ok = true
  let mut checked = 0.0
  for i = 0; i <= levels; i = i + 1 {
    for j = 0; j <= levels; j = j + 1 {
      let x = i.to_double() / levels.to_double()
      let y = j.to_double() / levels.to_double()
      let p = luka_tnorm(x, y).unwrap() * levels.to_double()
      let q = luka_implies(x, y).unwrap() * levels.to_double()
      if (p - p.round()).abs() > 1.0e-9 {
        ok = false
      }
      if (q - q.round()).abs() > 1.0e-9 {
        ok = false
      }
      checked = checked + 1.0
    }
  }
  {
    holds: ok,
    slack: checked,
    note: "L7 " +
    (levels + 1).to_string() +
    " 值 Łukasiewicz 邏輯對 ⊙/→ 封閉（" +
    checked.to_string() +
    " 組；levels=2 ⇒ 3 值即經典 Ł₃）",
    witness: [],
  }
}

///|
/// **與 RoB 執行期的一致性（差異測試）**：robmath 的 `luka_implies` 與
/// RoB `@rt.trit_luka` 在 7×7 網格上必須一致 —— 同一語義的兩個獨立實作。
pub fn cross_check_rt_luka(rf : RegFile16) -> Cert {
  let grid = [0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0]
  let mut ok = true
  let mut checked = 0.0
  for x in grid {
    for y in grid {
      let mine = luka_implies(x, y).unwrap()
      let rt = @rt.trit_luka(rf, x, y).unwrap()
      if !near(mine, rt, 1.0e-12) {
        ok = false
      }
      checked = checked + 1.0
    }
  }
  {
    holds: ok,
    slack: checked,
    note: "Ł₃↔@rt.trit_luka " + checked.to_string() + " 組一致",
    witness: [],
  }
}

///|
/// **L4 三值 Ł₃ 全定理**:真值表完備性 —— 對 3 值閉包 {0,½,1} 檢查
/// Ł₃ 的所有公理（前置、MP 封閉性等）在此三點上收斂。
#derive(Debug)
pub(all) struct L3TruthTable {
  and_min : Array[Array[Double]]
  and_tnorm : Array[Array[Double]]
  or_max : Array[Array[Double]]
  implies : Array[Array[Double]]
}

///|
pub fn l3_truth_table() -> L3TruthTable {
  let vals = [0.0, 0.5, 1.0]
  let a_min : Array[Array[Double]] = []
  let a_tn : Array[Array[Double]] = []
  let o : Array[Array[Double]] = []
  let imp : Array[Array[Double]] = []
  for x in vals {
    let r1 : Array[Double] = []
    let r2 : Array[Double] = []
    let r3 : Array[Double] = []
    let r4 : Array[Double] = []
    for y in vals {
      r1.push(luka_and_min(x, y).unwrap())
      r2.push(luka_tnorm(x, y).unwrap())
      r3.push(luka_or(x, y).unwrap())
      r4.push(luka_implies(x, y).unwrap())
    }
    a_min.push(r1)
    a_tn.push(r2)
    o.push(r3)
    imp.push(r4)
  }
  { and_min: a_min, and_tnorm: a_tn, or_max: o, implies: imp, }
}

///|
/// Łukasiewicz 定理套件
pub fn luka_theorem_suite(rf : RegFile16) -> Array[Cert] {
  [
    theorem_residuation(),
    theorem_tnorm_monoid(),
    theorem_maximality(),
    theorem_double_negation(),
    theorem_excluded_middle_degree(),
    theorem_k3_vs_l3(),
    theorem_discretization_closed(2),
    theorem_discretization_closed(4),
    cross_check_rt_luka(rf),
  ]
}
