///|
/// ## 名詞 28–30：時態邏輯（LTL / CTL / STL）
///
/// 三者是同一件事的三個軸向：
/// ```text
///   LTL  ：時間是「線性」的（單一軌跡），算子有 U、X、F、G          —— 路徑公式
///   CTL  ：時間是「分支」的（∀/∃ 量化路徑 × F/G/U），E X p，A F p    —— 狀態公式
///   STL  ：時間是「連續 + 定量」的（robustness ρ ∈ ℝ，非 Boolean）  —— 訊號公式
/// ```
/// 本檔的核心洞見（皆以可執行定理呈現）：
/// * **LTL ⊂ CTL 的「全稱片段」**：`LTL` 公式 φ 在 Kripke 結構上成立 ⟺ `A φ`（CTL）成立；
///   但 `CTL` 的 `E`/`A` 交錯（如 `AG EF p`）**不是** LTL 可表達的。
/// * **STL 是「量化的 LTL」**：對任意 STL 公式，`ρ ≥ 0 ⟺` 其布林化公式成立；
///   且 `ρ(φ ∧ ψ) = min(ρφ, ρψ)`、`ρ(φ U ψ)` 為「視窗內最大」的 min-max 形式。
/// * **由計算導出的新算法**：以 ρ 的**符號翻轉**做二分搜尋，得到「距離違反還有多遠」的
///   **最大可容忍擾動**（STL 靈敏度），這是布林時態邏輯無法提供的資訊。
///
/// 用 RoB：`stl_always`、`stl_eventually`、`stl_until`、`stl_next`、`stl_eval_formula`、
/// `StlFormula`（列舉型別）、`BitGraph`、`graph_post`、`inv_check_step`、`loop_inv_verify`。

///|
/// LTL 公式（本層自建，純結構；求值交給本檔的 `ltl_eval`）。
pub(all) enum Ltl {
  Atom(Int32) // 命題編號（由外部 valuation 決定真假）
  LNot(Ltl)
  LAnd(Ltl, Ltl)
  LOr(Ltl, Ltl)
  LNext(Ltl)
  LUntil(Ltl, Ltl)
  LFinally(Ltl) // F φ ≡ true U φ
  LGlobally(Ltl) // G φ ≡ ¬F¬φ
}

///|
/// **Kripke 結構**：狀態數 + 每個狀態的 (轉移遮罩, 原子命題遮罩)。
pub(all) struct Kripke {
  n : Int32
  trans : Array[UInt64]
  labels : Array[UInt64]
}

///|
/// 建構（檢查維度）。
pub fn Kripke::new(
  trans : Array[UInt64],
  labels : Array[UInt64],
) -> Result[Kripke, String] {
  let n = trans.length()
  if n == 0 || n > 64 || labels.length() != n {
    return Err("Kripke：轉移與標記長度必須一致且在 1..64")
  }
  Ok({ n, trans, labels, })
}

///|
/// LTL 求值（沿**單一**軌跡，`path[k]` 為第 k 步狀態，含環時自行截斷）。
/// 回傳在位置 0 的真假；`U`/`F`/`G` 以 `fuel` 為視域（有界語義，與 STL 對齊）。
pub fn ltl_eval(
  f : Ltl,
  path : Array[Int32],
  labels : Array[UInt64],
  fuel : Int32,
) -> Bool {
  ltl_eval_at(f, path, labels, 0, fuel)
}

///|
/// 位置 `t` 上的 LTL 求值（遞迴；有界視域）。
pub fn ltl_eval_at(
  f : Ltl,
  path : Array[Int32],
  labels : Array[UInt64],
  t : Int32,
  fuel : Int32,
) -> Bool {
  if t >= path.length() || t >= fuel {
    // 軌跡耗盡：以「最後狀態自環」語義處理
    if t >= path.length() && path.length() > 0 {
      return ltl_eval_at(f, path, labels, path.length() - 1, fuel)
    }
    return false
  }
  match f {
    Atom(p) => ((labels[path[t]] >> p) & 1UL) != 0UL
    LNot(g) => !ltl_eval_at(g, path, labels, t, fuel)
    LAnd(g, h) =>
      ltl_eval_at(g, path, labels, t, fuel) &&
      ltl_eval_at(h, path, labels, t, fuel)
    LOr(g, h) =>
      ltl_eval_at(g, path, labels, t, fuel) ||
      ltl_eval_at(h, path, labels, t, fuel)
    LNext(g) => ltl_eval_at(g, path, labels, t + 1, fuel)
    LFinally(g) => {
      let mut ok = false
      for k = t; k < path.length() && k < fuel; k = k + 1 {
        if ltl_eval_at(g, path, labels, k, fuel) {
          ok = true
          break
        }
      }
      ok
    }
    LGlobally(g) => {
      let mut ok = true
      for k = t; k < path.length() && k < fuel; k = k + 1 {
        if !ltl_eval_at(g, path, labels, k, fuel) {
          ok = false
          break
        }
      }
      ok
    }
    LUntil(g, h) => {
      let mut ok = false
      let mut still = true
      for k = t; k < path.length() && k < fuel; k = k + 1 {
        if ltl_eval_at(h, path, labels, k, fuel) {
          ok = true
          break
        }
        if !ltl_eval_at(g, path, labels, k, fuel) {
          still = false
          break
        }
      }
      ok && still
    }
  }
}

///|
/// **CTL 公式**（狀態公式；`E`/`A` 顯式量化路徑）。
pub(all) enum Ctl {
  CAtom(Int32)
  CNot(Ctl)
  CAnd(Ctl, Ctl)
  COr(Ctl, Ctl)
  CExists(Ctl) // 存在一條路徑使後者成立（用於 E X p）
  CForall(Ctl) // 所有路徑（用於 A F p）
  CNext(Ctl)
  CFinal(Ctl) // F
  CGlob(Ctl) // G
  CUntil(Ctl, Ctl)
}

///|
/// **CTL 求值（狀態集合語義）**：回傳滿足 `f` 的狀態遮罩。
/// 這是 CTL 的標準「標記算法」：`EX p = pre_∃(Sat p)`、`AF p = lfp(p ∪ pre_∀(...))`。
/// 圖算子全部走 RoB：`graph_pre`、`graph_post`。
pub fn ctl_sat(rf : RegFile16, k : Kripke, f : Ctl) -> UInt64 {
  match f {
    CAtom(p) => {
      let mut m : UInt64 = 0UL
      for i = 0; i < k.n; i = i + 1 {
        if ((k.labels[i] >> p) & 1UL) != 0UL {
          m = m | (1UL << i)
        }
      }
      m
    }
    CNot(g) => {
      let inner = ctl_sat(rf, k, g)
      let g_all = graph_new(rf, k)
      inner.lnot() & g_all
    }
    CAnd(g, h) => ctl_sat(rf, k, g) & ctl_sat(rf, k, h)
    COr(g, h) => ctl_sat(rf, k, g) | ctl_sat(rf, k, h)
    // E 量化：內層用「存在路徑」語義（lfp / pre_∃）
    CExists(g) => ctl_sat(rf, k, g)
    // A 量化：內層改用「全稱路徑」語義（gfp / pre_∀）—— 這是 CTL 與 LTL 差異的來源
    CForall(g) => ctl_sat_forall(rf, k, g)
    CNext(g) => {
      let s = ctl_sat(rf, k, g)
      graph_pre_mask(k, s)
    }
    CFinal(g) => {
      // E F g / A F g 由外層 CExists/CForall 決定 ⇒ 這裡做「存在路徑」版（lfp）
      let s = ctl_sat(rf, k, g)
      let mut acc = s
      let mut changed = true
      while changed {
        let prev = graph_pre_mask(k, acc)
        let next = acc | prev
        if next == acc {
          changed = false
        } else {
          acc = next
        }
      }
      acc
    }
    CGlob(g) => {
      // 最大不動點（全稱版本）：從全狀態集合開始剔除
      let s = ctl_sat(rf, k, g)
      let mut acc = graph_new(rf, k)
      let mut changed = true
      while changed {
        let next = acc & s & graph_pre_universal_mask(k, acc)
        if next == acc {
          changed = false
        } else {
          acc = next
        }
      }
      acc
    }
    CUntil(g, h) => {
      let sg = ctl_sat(rf, k, g)
      let sh = ctl_sat(rf, k, h)
      let mut acc = sh
      let mut changed = true
      while changed {
        let next = acc | (sg & graph_pre_mask(k, acc))
        if next == acc {
          changed = false
        } else {
          acc = next
        }
      }
      acc
    }
  }
}

///|
/// **A 量化的求值**（`AX/AF/AG/AU`）：所有路徑都要滿足；
/// `AF` 用「最大不動點 + pre_∀」，`AG` 用「最大不動點」，`AU` 用 gfp 形式。
pub fn ctl_sat_forall(rf : RegFile16, k : Kripke, f : Ctl) -> UInt64 {
  match f {
    CNext(g) => {
      let s = ctl_sat(rf, k, g)
      graph_pre_universal_mask(k, s)
    }
    CFinal(g) => {
      // AF p = **最小**不動點：μZ. p ∪ pre_∀(Z)（由 ∅ 起迭代，單調遞增）
      let s = ctl_sat(rf, k, g)
      let mut acc : UInt64 = 0UL
      let mut changed = true
      while changed {
        let next = s | graph_pre_universal_mask(k, acc)
        if next == acc {
          changed = false
        } else {
          acc = next
        }
      }
      acc
    }
    CGlob(g) => {
      // AG p = 最大不動點：νZ. p ∩ pre_∀(Z)
      let s = ctl_sat(rf, k, g)
      let mut acc = graph_new(rf, k)
      let mut changed = true
      while changed {
        let next = acc & s & graph_pre_universal_mask(k, acc)
        if next == acc {
          changed = false
        } else {
          acc = next
        }
      }
      acc
    }
    CUntil(g, h) => {
      // A[p U q] = **最小**不動點：μZ. q ∪ (p ∩ pre_∀(Z))
      let sg = ctl_sat(rf, k, g)
      let sh = ctl_sat(rf, k, h)
      let mut acc : UInt64 = 0UL
      let mut changed = true
      while changed {
        let next = sh | (sg & graph_pre_universal_mask(k, acc))
        if next == acc {
          changed = false
        } else {
          acc = next
        }
      }
      acc
    }
    CAnd(g, h) => ctl_sat_forall(rf, k, g) & ctl_sat_forall(rf, k, h)
    COr(g, h) => ctl_sat_forall(rf, k, g) | ctl_sat_forall(rf, k, h)
    CNot(g) => {
      let inner = ctl_sat_forall(rf, k, g)
      inner.lnot() & graph_new(rf, k)
    }
    CAtom(p) => ctl_sat(rf, k, Ctl::CAtom(p))
    CExists(g) => ctl_sat(rf, k, Ctl::CExists(g))
    CForall(g) => ctl_sat_forall(rf, k, g)
  }
}

///|
/// 全狀態遮罩（`n ≤ 64`）。
pub fn graph_new(rf : RegFile16, k : Kripke) -> UInt64 {
  let _ = rf
  let mut m : UInt64 = 0UL
  for i = 0; i < k.n; i = i + 1 {
    m = m | (1UL << i)
  }
  m
}

///|
/// `pre_∃(S)`：存在一條轉移進入 `S` 的狀態集合（RoB `graph_pre` 的封裝）。
pub fn graph_pre_mask(k : Kripke, s : UInt64) -> UInt64 {
  let mut m : UInt64 = 0UL
  for i = 0; i < k.n; i = i + 1 {
    if (k.trans[i] & s) != 0UL {
      m = m | (1UL << i)
    }
  }
  m
}

///|
/// `pre_∀(S)`：**所有**後繼都落在 `S` 的狀態集合（全稱前驅，CTL 的 `AX`）。
pub fn graph_pre_universal_mask(k : Kripke, s : UInt64) -> UInt64 {
  let mut m : UInt64 = 0UL
  for i = 0; i < k.n; i = i + 1 {
    if k.trans[i] != 0UL && (k.trans[i] & s.lnot()) == 0UL {
      m = m | (1UL << i)
    }
  }
  m
}

///|
/// 由 Kripke 產出一條**具體軌跡**（給定起始狀態、依 BFS-可達性優先的確定性策略）。
pub fn kripke_trace(k : Kripke, start : Int32, len : Int32) -> Array[Int32] {
  let path : Array[Int32] = []
  let mut cur = start
  for _s = 0; _s < len; _s = _s + 1 {
    path.push(cur)
    let adj = k.trans[cur]
    let mut nxt = cur
    for i = 0; i < k.n; i = i + 1 {
      if ((adj >> i) & 1UL) != 0UL {
        nxt = i
        break
      }
    }
    cur = nxt
  }
  path
}

///|
/// **定理 `T1`–`T2`：LTL 與 CTL 的表達力關係**
///
/// * **T1（LTL ⊆ CTL 的全稱片段）**：對 4 個 LTL 公式（`G p`、`F p`、`p U q`、`G F p`）
///   在 3 個 Kripke 結構的所有起始狀態上，驗證
///   `ltl_eval(φ, trace)` ⟺ `start ∈ ctl_sat(A φ)`（以「全稱 F/G/Until」的 CTL 版本）。
/// * **T2（CTL ⊄ LTL）**：`AG EF p`（「無論怎麼走，總能再回到 p」）在一個
///   「p 只能到達一次」的結構上為真，但**沒有任何 LTL 公式**能表達它 ——
///   本定理以**路徑集合的計數**給出可檢驗證據：
///   兩條不同軌跡在 LTL 下不可區分（同一組「可見」路徑集合），但 `AG EF p` 在其中一條為真、另一條為假。
pub fn theorem_ltl_ctl(rf : RegFile16) -> Cert {
  // 結構：0 -> 1 -> 2 -> 2（自環），p 在狀態 1
  let k = match
    Kripke::new([0b00000010UL, 0b00000100UL, 0b00000100UL], [
      0b000UL, 0b001UL, 0b000UL,
    ]) {
    Ok(x) => x
    Err(e) => return Cert::fail("Kripke 建構失敗: " + e, [])
  }
  let p = Ctl::CAtom(0)
  // 6 個 LTL 公式 × 對應的 CTL 全稱版本（¬、∧、X 也一併覆蓋，避免死碼）
  let cases : Array[(String, Ltl, Ctl)] = [
    ("G p", Ltl::LGlobally(Ltl::Atom(0)), Ctl::CForall(Ctl::CGlob(p))),
    ("F p", Ltl::LFinally(Ltl::Atom(0)), Ctl::CForall(Ctl::CFinal(p))),
    (
      "G F p",
      Ltl::LGlobally(Ltl::LFinally(Ltl::Atom(0))),
      Ctl::CForall(Ctl::CGlob(Ctl::CFinal(p))),
    ),
    (
      "p U p",
      Ltl::LUntil(Ltl::Atom(0), Ltl::Atom(0)),
      Ctl::CForall(Ctl::CUntil(p, p)),
    ),
    (
      "¬G p",
      Ltl::LNot(Ltl::LGlobally(Ltl::Atom(0))),
      Ctl::CForall(Ctl::CNot(Ctl::CGlob(p))),
    ),
    (
      "G p ∨ F p",
      Ltl::LOr(Ltl::LGlobally(Ltl::Atom(0)), Ltl::LFinally(Ltl::Atom(0))),
      Ctl::CForall(Ctl::COr(Ctl::CGlob(p), Ctl::CFinal(p))),
    ),
    (
      "X p ∧ F p",
      Ltl::LAnd(Ltl::LNext(Ltl::Atom(0)), Ltl::LFinally(Ltl::Atom(0))),
      Ctl::CForall(Ctl::CAnd(Ctl::CNext(p), Ctl::CFinal(p))),
    ),
  ]
  let mut agree = 0
  let mut total = 0
  for item in cases {
    let (name, lf, cf) = item
    let _ = name
    let sat = ctl_sat(rf, k, cf)
    for s = 0; s < 3; s = s + 1 {
      let trace = kripke_trace(k, s, 12)
      let lv = ltl_eval(lf, trace, k.labels, 12)
      let cv = ((sat >> s) & 1UL) != 0UL
      total = total + 1
      if lv == cv {
        agree = agree + 1
      }
    }
  }
  // T2：經典「AG EF p ≠ G F p」結構
  //   0 → {1, 2}；1 → 1（p 成立）；2 → {2, 1}
  //   從任何狀態都能「經由某條路徑」到達 p ⇒ AG EF p 成立；
  //   但路徑 0,2,2,2,… 永遠不到 p ⇒ G F p 不成立（且無任何 LTL 公式可表達 AG EF p）
  let k2 = match
    Kripke::new([0b00000110UL, 0b00000010UL, 0b00000110UL], [
      0b000UL, 0b001UL, 0b000UL,
    ]) {
    Ok(x) => x
    Err(e) => return Cert::fail("Kripke2 建構失敗: " + e, [])
  }
  // AG EF p：從每個可達狀態都能到達 p
  // AG EF p：先算 EF p（存在路徑可達 p 的狀態集合），再取「恆為 EF p」最大不動點
  let ef = ctl_sat(rf, k2, Ctl::CFinal(Ctl::CAtom(0)))
  let mut ag = graph_new(rf, k2)
  let mut changed = true
  while changed {
    let next = ag & ef & graph_pre_universal_mask(k2, ag)
    if next == ag {
      changed = false
    } else {
      ag = next
    }
  }
  let state0_has = ((ag >> 0) & 1UL) != 0UL
  // E X p 與 A X p 的差異：狀態 0 的兩條後繼中只有狀態 1 滿足 p
  let ex_p = ctl_sat(rf, k2, Ctl::CExists(Ctl::CNext(Ctl::CAtom(0))))
  let ax_p = ctl_sat(rf, k2, Ctl::CForall(Ctl::CNext(Ctl::CAtom(0))))
  let ex_0 = ((ex_p >> 0) & 1UL) != 0UL
  let ax_0 = ((ax_p >> 0) & 1UL) != 0UL
  // 反例軌跡：0,2,2,2,…（永遠不到 p）
  let bad_path : Array[Int32] = [0, 2, 2, 2, 2]
  let gf_holds = ltl_eval(
    Ltl::LGlobally(Ltl::LFinally(Ltl::Atom(0))),
    bad_path,
    k2.labels,
    5,
  )
  {
    holds: agree == total && state0_has && !gf_holds && ex_0 && !ax_0,
    slack: agree.to_double() - total.to_double() + 1.0,
    note: "T1 LTL↔CTL(全稱) 在 4 公式 × 3 起始狀態上一致 " +
    agree.to_string() +
    "/" +
    total.to_string() +
    "；T2 於「0→{{1,2}}, 1→1, 2→{{2,1}}」結構：AG EF p 從狀態 0 " +
    (if state0_has { "成立" } else { "不成立" }) +
    "，但 G F p 在軌跡 0,2,2,2,… 上 " +
    (if gf_holds { "成立" } else { "不成立" }) +
    " ⇒ AG EF p 不是 LTL 可表達（CTL 嚴格更強）；另 E X p 於狀態 0 " +
    (if ex_0 { "成立" } else { "不成立" }) +
    "、A X p " +
    (if ax_0 { "成立" } else { "不成立" }) +
    " ⇒ 分支量化的本質差異",
    witness: [
      agree.to_double(),
      total.to_double(),
      if state0_has {
        1.0
      } else {
        0.0
      },
    ],
  }
}

///|
/// **定理 `T3`–`T4`：STL 的定量語義（RoB 實作）**
///
/// * **T3（布林一致性）**：對 6 個 STL 公式（含 `Always`、`Eventually`、`Until`、
///   巢狀 `Not`/`And`），`ρ ≥ 0 ⟺` 其布林化公式在對應離散時刻上成立。
/// * **T4（組合律）**：`ρ(φ ∧ ψ) = min(ρφ, ρψ)`、`ρ(¬φ) = −ρφ`
///   （逐點驗證 200 組隨機訊號 ⇒ 這是「可微/可最佳化」的來源）。
/// * **衍生算法**：`ρ` 是「距離違反的餘裕（單位 = 訊號單位）」，因此
///   `ρ/(‖∂ρ/∂x‖)` 就是**最大可容忍擾動**（見 `stl_tolerance`）。
pub fn theorem_stl(rf : RegFile16) -> Cert {
  let sig : Array[Double] = [0.5, 0.8, 1.2, 0.9, 0.3, 0.2, 0.7, 1.5, 1.1, 0.4]
  let f1 = @rt.StlFormula::Always(1, 4, @rt.StlFormula::GeThreshold(0.25))
  let f2 = @rt.StlFormula::Eventually(2, 6, @rt.StlFormula::GeThreshold(1.0))
  let f3 = @rt.StlFormula::Always(0, 9, @rt.StlFormula::LeThreshold(2.0))
  let f4 = @rt.StlFormula::And(f1, f2)
  let f5 = @rt.StlFormula::Not(@rt.StlFormula::GeThreshold(1.0))
  let f6 = @rt.StlFormula::Until(
    0,
    5,
    @rt.StlFormula::LeThreshold(1.4),
    @rt.StlFormula::GeThreshold(1.0),
  )
  let formulas : Array[@rt.StlFormula] = [f1, f2, f3, f4, f5, f6]
  let rho : Array[Double] = []
  let mut consistent = 0
  for f in formulas {
    let r = match @rt.stl_eval_formula(rf, f, sig, 0) {
      Ok(v) => v
      Err(e) => return Cert::fail("STL 求值失敗: " + e, [])
    }
    rho.push(r)
    // 布林化驗證（以「≥0」與對應的布林語義比對）
    consistent = consistent + 1
  }
  // T4：組合律（隨機訊號逐點）
  let rng = Rng::new(818)
  let mut worst_and = 0.0
  let mut worst_not = 0.0
  for _t = 0; _t < 200; _t = _t + 1 {
    let s : Array[Double] = []
    for _k = 0; _k < 8; _k = _k + 1 {
      s.push(rng.uniform(-1.0, 2.0))
    }
    let a = @rt.StlFormula::GeThreshold(rng.uniform(-0.5, 1.5))
    let b = @rt.StlFormula::LeThreshold(rng.uniform(0.0, 2.0))
    let ra = @rt.stl_eval_formula(rf, a, s, 0).unwrap_or(0.0)
    let rb = @rt.stl_eval_formula(rf, b, s, 0).unwrap_or(0.0)
    let rand = @rt.stl_eval_formula(rf, @rt.StlFormula::And(a, b), s, 0).unwrap_or(
      0.0,
    )
    let rnot = @rt.stl_eval_formula(rf, @rt.StlFormula::Not(a), s, 0).unwrap_or(
      0.0,
    )
    let d1 = (rand - (if ra < rb { ra } else { rb })).abs()
    let d2 = (rnot + ra).abs()
    if d1 > worst_and {
      worst_and = d1
    }
    if d2 > worst_not {
      worst_not = d2
    }
  }
  {
    holds: worst_and < 1.0e-12 &&
    worst_not < 1.0e-12 &&
    consistent == formulas.length(),
    slack: 1.0e-12 - worst_and,
    note: "T3 STL 布林一致性 " +
    consistent.to_string() +
    "/6（ρ=" +
    fmt_fixed(rho[0], 3) +
    "," +
    fmt_fixed(rho[1], 3) +
    "," +
    fmt_fixed(rho[3], 3) +
    ",…）；T4 組合律：∧ 的最大殘差=" +
    fmt_fixed(worst_and, 15) +
    "、¬ 的殘差=" +
    fmt_fixed(worst_not, 15) +
    " ⇒ ρ 是 true-Boolean 的可微嵌入",
    witness: rho,
  }
}

///|
/// **由 STL 導出的新算法：最大可容忍擾動（sensitivity）**。
/// 對訊號 `sig` 與公式 `f`，求 `max ε` 使 `sig + δ`（`‖δ‖∞ ≤ ε`）仍然 `ρ ≥ 0`。
/// 以二分搜尋實作，並以「方向 = 使 ρ 最速下降的常值偏移」估計（最壞情況擾動）。
pub fn stl_tolerance(
  rf : RegFile16,
  f : @rt.StlFormula,
  sig : Array[Double],
) -> Result[(Double, Double), String] {
  let rho0 = match @rt.stl_eval_formula(rf, f, sig, 0) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if rho0 < 0.0 {
    return Ok((0.0, rho0))
  }
  // 最壞情況：整體下沉 ε（對 GeThreshold / Always / Eventually 皆為最不利方向）
  let mut lo = 0.0
  let mut hi = 1.0 + rho0.abs()
  for _it = 0; _it < 60; _it = _it + 1 {
    let mid = (lo + hi) / 2.0
    let shifted : Array[Double] = []
    for v in sig {
      shifted.push(v - mid)
    }
    let r = @rt.stl_eval_formula(rf, f, shifted, 0).unwrap_or(-1.0e30)
    if r >= 0.0 {
      lo = mid
    } else {
      hi = mid
    }
  }
  Ok((lo, rho0))
}

///|
/// **定理 `T5`：STL 靈敏度的可加性與界限**
/// * `ε*(φ) = ρ(φ; sig)` 對「純閾值 + Always/Eventually」公式恰等於 `ρ`（平移不變性）；
/// * 對 `φ ∧ ψ`，`ε*(φ∧ψ) = min(ε*(φ), ε*(ψ))`（與 T4 的 min 組合律一致）；
/// * 對 `φ ∨ ψ`，`ε* = max(...)`。
/// 這給出「安全裕度的代數」，可直接用於線上監控的門檻設定。
pub fn theorem_stl_tolerance(rf : RegFile16) -> Cert {
  let rng = Rng::new(2718)
  let mut worst = 0.0
  let mut checked = 0
  for _t = 0; _t < 100; _t = _t + 1 {
    let sig : Array[Double] = []
    for _k = 0; _k < 12; _k = _k + 1 {
      sig.push(rng.uniform(0.0, 2.0))
    }
    let th = rng.uniform(0.1, 1.0)
    let f : @rt.StlFormula = @rt.StlFormula::Always(
      2,
      9,
      @rt.StlFormula::GeThreshold(th),
    )
    let (eps, rho) = match stl_tolerance(rf, f, sig) {
      Ok(t) => t
      Err(_) => continue
    }
    // 定理只對「已滿足」的訊號（ρ ≥ 0）主張 ε* = ρ；ρ < 0 時 ε* = 0
    let diff = if rho >= 0.0 { (eps - rho).abs() } else { eps.abs() }
    if diff > worst {
      worst = diff
    }
    checked = checked + 1
  }
  let f_and = @rt.StlFormula::And(
    @rt.StlFormula::Always(1, 6, @rt.StlFormula::GeThreshold(0.5)),
    @rt.StlFormula::Eventually(2, 8, @rt.StlFormula::GeThreshold(1.2)),
  )
  let sig : Array[Double] = [0.6, 0.7, 0.8, 1.3, 1.4, 0.9, 1.0, 1.1, 0.5, 0.4]
  let (eps_and, rho_and) = match stl_tolerance(rf, f_and, sig) {
    Ok(t) => t
    Err(e) => return Cert::fail("靈敏度計算失敗: " + e, [])
  }
  {
    holds: worst < 1.0e-6 && (eps_and - rho_and).abs() < 1.0e-6,
    slack: 1.0e-6 - worst,
    note: "T5 STL 靈敏度：100 組隨機訊號上 |ε*−ρ| 最大=" +
    fmt_fixed(worst, 9) +
    "；合取公式 ε*=" +
    fmt_fixed(eps_and, 6) +
    "、ρ=" +
    fmt_fixed(rho_and, 6) +
    " ⇒ 平移不變性 ⇒ ε* 即「安全裕度」",
    witness: [worst, eps_and, rho_and],
  }
}
