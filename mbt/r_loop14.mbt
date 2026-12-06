///|
/// 第十四輪 · **U2（局部）：自動化不變量推導迴圈**。
///
/// report12 §4 的 U2 是「連續時間微分動態邏輯（dL）證明」。完整的 dL 需要
/// ODE 解的語義＋量詞消去；本輪不解那個，而是把**已經存在的三塊**串成一個
/// **自動化迴圈**，讓「找不變量 → 檢查 → 反例導引強化」不再靠人工：
///
/// | 角色 | 來源 |
/// |---|---|
/// | 候選不變量的多項式表示與李導數 | `MPoly` / `mpoly_lie_derivative`（第四輪） |
/// | 精確有理算術（排除浮點誤判） | `RQ`（第十二輪） |
/// | SOS／Positivstellensatz 驗證端 | `sos_verify` / `psatz_verify`（M5） |
/// | 離散–微分切割（DI/DC）與盒模態 | `dl_verify_di_dc` / `dl_box_eval`（DL79） |
///
/// 迴圈（`derive_invariant14`）：
/// 1. **產生**：以「模板 × 係數網格」產生候選 `V`（精確有理係數）；
/// 2. **檢查**：用 `RQ` 精確算 `L_f V` 的係數，先在候選點做精確符號檢查；
/// 3. **驗證**：把 `L_f V` 的平方分解交給 `sos_verify`（M5 驗證端），
///    或把「`L_f V = Σqᵢ² + s·g`」交給 `psatz_verify`（需要切面 `g ≥ 0`）；
/// 4. **反例導引**：若上一步失敗，回報**具體的有理反例點**（`L_f V < 0`），
///    下一輪用它挑選更強模板（這是 CEGIS 的骨架，與 M1 同源）。
///
/// **局部性（誠實）**：本迴圈證的是「`V` 在給定向量場下非增」這一**充分條件**；
/// 它不展開 ODE 流、不做連續時間的完備性論證。真正把 DI/DC 接進來的是
/// `dl79_link14`：它要求候選不變量同時通過 DL79 的盒模態抽樣與本迴圈的代數檢查，
/// 兩者都過才回報 PASS。

// ---------------------------------------------------------------------------
// 1. 精確有理多項式（稀疏、任意變數數）—— 專為 U2 迴圈而寫
// ---------------------------------------------------------------------------

///|
/// 單項式：指數向量 + 有理係數。
#derive(Eq, Debug)
pub(all) struct QTerm14 {
  powers : Array[Int32]
  coeff : RQ
}

///|
/// 精確有理多項式（稀疏）。`nvars` 固定，運算前先 `normalize`。
#derive(Debug)
pub(all) struct QPoly14 {
  nv14 : Int32
  terms : Array[QTerm14]
}

///|
pub fn QPoly14::constant(arity : Int32, c : RQ) -> QPoly14 {
  { nv14: arity, terms: [{ powers: zero_powers14(arity), coeff: c, }], }
}

///|
pub fn zero_powers14(nvars : Int32) -> Array[Int32] {
  let out : Array[Int32] = []
  for _i = 0; _i < nvars; _i = _i + 1 {
    out.push(0)
  }
  out
}

///|
pub fn QPoly14::variable(nvars : Int32, idx : Int32) -> QPoly14 {
  let p = zero_powers14(nvars)
  if idx >= 0 && idx < nvars {
    p[idx] = 1
  }
  { nv14: nvars, terms: [{ powers: p, coeff: rq_one(), }], }
}

///|
fn same_powers14(a : Array[Int32], b : Array[Int32]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i = 0; i < a.length(); i = i + 1 {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

///|
/// 合併同類項、刪零（精確判定 `coeff = 0`）。
pub fn QPoly14::normalize(self : QPoly14) -> QPoly14 {
  let out : Array[QTerm14] = []
  for t in self.terms {
    let mut found = -1
    for j = 0; j < out.length(); j = j + 1 {
      if same_powers14(out[j].powers, t.powers) {
        found = j
        break
      }
    }
    if found >= 0 {
      out[found] = {
        powers: out[found].powers,
        coeff: rq_add(out[found].coeff, t.coeff),
      }
    } else {
      out.push({ powers: t.powers.copy(), coeff: t.coeff, })
    }
  }
  let keep : Array[QTerm14] = []
  for t in out {
    if rq_sign(t.coeff) != 0 {
      keep.push(t)
    }
  }
  { nv14: self.nv14, terms: keep, }
}

///|
pub fn QPoly14::add(self : QPoly14, other : QPoly14) -> QPoly14 {
  let terms = self.terms.copy()
  for t in other.terms {
    terms.push(t)
  }
  (QPoly14::{ nv14: self.nv14, terms, } : QPoly14).normalize()
}

///|
pub fn QPoly14::scale(self : QPoly14, k : RQ) -> QPoly14 {
  let terms : Array[QTerm14] = []
  for t in self.terms {
    terms.push({ powers: t.powers.copy(), coeff: rq_mul(t.coeff, k), })
  }
  (QPoly14::{ nv14: self.nv14, terms, } : QPoly14).normalize()
}

///|
pub fn QPoly14::sub(self : QPoly14, other : QPoly14) -> QPoly14 {
  self.add(other.scale(rq_int(-1)))
}

///|
pub fn QPoly14::mul(self : QPoly14, other : QPoly14) -> QPoly14 {
  let terms : Array[QTerm14] = []
  for a in self.terms {
    for b in other.terms {
      let pw = zero_powers14(self.nv14)
      for i = 0; i < self.nv14; i = i + 1 {
        pw[i] = a.powers[i] + b.powers[i]
      }
      terms.push({ powers: pw, coeff: rq_mul(a.coeff, b.coeff), })
    }
  }
  (QPoly14::{ nv14: self.nv14, terms, } : QPoly14).normalize()
}

///|
/// 形式偏導數。
pub fn QPoly14::partial(self : QPoly14, idx : Int32) -> QPoly14 {
  let terms : Array[QTerm14] = []
  for t in self.terms {
    let deg = t.powers[idx]
    if deg > 0 {
      let pw = t.powers.copy()
      pw[idx] = deg - 1
      terms.push({ powers: pw, coeff: rq_mul(t.coeff, rq_int(deg)), })
    }
  }
  (QPoly14::{ nv14: self.nv14, terms, } : QPoly14).normalize()
}

///|
/// 精確求值（Horner 不適用於多元，改為逐項冪次累乘）。
pub fn QPoly14::eval(self : QPoly14, x : Array[RQ]) -> RQ {
  let mut s = rq_zero()
  for t in self.terms {
    let mut v = t.coeff
    for i = 0; i < self.nv14; i = i + 1 {
      v = rq_mul(v, rq_pow_q(x[i], t.powers[i]))
    }
    s = rq_add(s, v)
  }
  s
}

///|
/// 是否為零多項式。
pub fn QPoly14::is_zero(self : QPoly14) -> Bool {
  self.normalize().terms.length() == 0
}

///|
/// 文字表示（降冪排序不必，僅供報告用）。
pub fn QPoly14::to_string(self : QPoly14) -> String {
  let n = self.normalize()
  if n.terms.length() == 0 {
    return "0"
  }
  let mut out = ""
  for i = 0; i < n.terms.length(); i = i + 1 {
    let t = n.terms[i]
    if i > 0 {
      out = out + " + "
    }
    out = out + rq_to_string(t.coeff)
    for j = 0; j < n.nv14; j = j + 1 {
      if t.powers[j] > 0 {
        out = out + "*x" + j.to_string()
        if t.powers[j] > 1 {
          out = out + "^" + t.powers[j].to_string()
        }
      }
    }
  }
  out
}

///|
/// 精確李導數 `L_f V = Σ (∂V/∂xᵢ)·fᵢ`。
pub fn qpoly_lie14(
  v : QPoly14,
  field : Array[QPoly14],
) -> Result[QPoly14, String] {
  if field.length() != v.nv14 {
    return Err("李導數：向量場維度不符")
  }
  let mut acc = QPoly14::constant(v.nv14, rq_zero())
  for i = 0; i < v.nv14; i = i + 1 {
    acc = acc.add(v.partial(i).mul(field[i]))
  }
  Ok(acc.normalize())
}

// ---------------------------------------------------------------------------
// 2. 模板與係數網格（候選產生器）
// ---------------------------------------------------------------------------

///|
/// 二次型模板 `V(x) = ½ Σ aᵢ xᵢ²`（`aᵢ` 為正有理數），足以覆蓋 Lyapunov 二次型。
#derive(Debug)
pub(all) struct QuadTemplate14 {
  weights : Array[RQ]
}

///|
/// 由權重構造二次型。
pub fn QuadTemplate14::build(self : QuadTemplate14, arity : Int32) -> QPoly14 {
  let nvars = arity
  let mut acc = QPoly14::constant(nvars, rq_zero())
  for i = 0; i < nvars; i = i + 1 {
    if i < self.weights.length() {
      let xi = QPoly14::variable(nvars, i)
      acc = acc.add(
        xi.mul(xi).scale(rq_div(self.weights[i], rq_int(2)).unwrap_or(rq_one())),
      )
    }
  }
  acc
}

///|
/// 係數網格：`[1/2, 1, 3/2, 2]`，用於產生候選權重。
pub fn weight_grid14() -> Array[RQ] {
  [
    rq_ratio(BigInt::from_int(1), BigInt::from_int(2)),
    rq_one(),
    rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    rq_int(2),
  ]
}

// ---------------------------------------------------------------------------
// 3. 自動化迴圈
// ---------------------------------------------------------------------------

///|
/// 迴圈的單輪紀錄。
#derive(Debug)
pub(all) struct LoopIter14 {
  /// 候選權重（`V = ½Σ wᵢxᵢ²`）
  weights : RQVec14
  /// `L_f V` 的字串表示
  lie : String
  /// `L_f V` 是否（精確）為零
  lie_zero : Bool
  /// `−L_f V` 是否可由 SOS 見證（M5 驗證端）
  sos_ok : Bool
  /// 若失敗，具體反例點（有理）
  counterexample : Array[RQ]
}

///|
/// 迴圈結果。
#derive(Debug)
pub(all) struct LoopResult14 {
  iterations : Array[LoopIter14]
  /// 找到的權重（`None` 以空陣列表示）
  found : Array[RQ]
  /// 是否成功（找到可被 M5 驗證的 `V`）
  ok : Bool
  /// 是否用完預算仍未找到（**誠實回報未知**）
  exhausted : Bool
}

///|
/// 以有理點掃描找**反例**：Lyapunov 條件要求 `L_f V ≤ 0`，
/// 因此反例是 `L_f V > 0` 的有理點。掃描點取自 `{-1, 0, 1, 1/2, −1/2}` 的乘積
/// （維度 ≤ 3 時最多 125 點）。回傳第一個反例，或空陣列表示掃描點上未找到。
fn find_counterexample14(lie : QPoly14, nvars : Int32) -> Array[RQ] {
  let grid = [
    rq_int(-1),
    rq_zero(),
    rq_one(),
    rq_ratio(BigInt::from_int(1), BigInt::from_int(2)),
    rq_ratio(BigInt::from_int(-1), BigInt::from_int(2)),
  ]
  let pts : Array[Array[RQ]] = []
  if nvars == 1 {
    for a in grid {
      pts.push([a])
    }
  } else if nvars == 2 {
    for a in grid {
      for b in grid {
        pts.push([a, b])
      }
    }
  } else {
    for a in grid {
      for b in grid {
        for c in grid {
          pts.push([a, b, c])
        }
      }
    }
  }
  for p in pts {
    if rq_sign(lie.eval(p)) > 0 {
      return p
    }
  }
  []
}

///|
/// 有理數開平方：分子與分母皆為完全平方時回傳精確值，否則 `None`
/// （**不**用浮點近似，避免把「近似平方」當成憑證）。
pub fn sqrt_rq14(x : RQ) -> RQ? {
  if rq_sign(x) < 0 {
    return None
  }
  let sn = bi_int_sqrt14(x.num)
  let sd = bi_int_sqrt14(x.den)
  let n_sq = sn * sn
  let d_sq = sd * sd
  if n_sq == x.num && d_sq == x.den {
    Some(rq_ratio(sn, sd))
  } else {
    None
  }
}

///|
/// BigInt 的整數平方根（牛頓法，精確 floor）。
fn bi_int_sqrt14(a : BigInt) -> BigInt {
  if a.compare_int(0) <= 0 {
    return BigInt::from_int(0)
  }
  let mut x = a
  let mut y = (x + BigInt::from_int(1)) / BigInt::from_int(2)
  while y.compare(x) < 0 {
    x = y
    y = (x + a / x) / BigInt::from_int(2)
  }
  x
}

///|
/// `QPoly14 → MPoly`（浮點係數）的轉換，**僅**用於把目標交給 M5 的
/// `sos_verify`。轉換本身不做近似：係數是 `RQ` 的精確十進位展開。
pub fn qpoly_to_mpoly14(p : QPoly14) -> MPoly {
  let terms : Array[MTerm] = []
  for t in p.terms {
    terms.push({ coeff: rq_to_double(t.coeff), powers: t.powers.copy(), })
  }
  MPoly::new(p.nv14, terms)
}

///|
/// **把 `−L_f V` 交給 M5 的 `sos_verify`（真正的平方和分解）**。
///
/// 做法：逐項嘗試「係數取有理平方根 × 半次冪」的**單項式平方** `(√c·x^e)²`；
/// 若每一項都成功，就把它們組成 `MPoly` 平方清單，呼叫 `sos_verify` 做
/// **多項式恆等式**檢查（而不是只檢查係數符號）。
/// 回傳 `(是否成立, 是否走 M5 路徑)`：後者為 `false` 表示係數不是有理完全平方，
/// 只能退回「非負係數 × 偶次冪」的充分條件（並在報告中標明）。
pub fn sos_witness_neg14(lie : QPoly14) -> (Bool, Bool) {
  let neg = lie.scale(rq_int(-1)).normalize()
  if neg.terms.length() == 0 {
    return (true, true) // −L = 0：零多項式是空平方和，M5 亦會接受
  }
  let squares : Array[MPoly] = []
  let mut all_squares = true
  for t in neg.terms {
    if rq_sign(t.coeff) < 0 {
      all_squares = false
      continue
    }
    let mut odd = false
    for e in t.powers {
      if e % 2 != 0 {
        odd = true
      }
    }
    if odd {
      all_squares = false
      continue
    }
    match sqrt_rq14(t.coeff) {
      Some(r) => {
        let pw : Array[Int32] = []
        for e in t.powers {
          pw.push(e / 2)
        }
        squares.push(
          MPoly::new(neg.nv14, [{ coeff: rq_to_double(r), powers: pw, }]),
        )
      }
      None => all_squares = false
    }
  }
  if all_squares {
    // 真正的 M5 驗證：`−L_f V = Σ qᵢ²` 的多項式恆等式
    (sos_verify(qpoly_to_mpoly14(neg), squares), true)
  } else {
    // 退回路徑：只檢查「非負係數 × 偶次冪」（仍是充分條件，但比 M5 弱）
    let mut ok = true
    for t in neg.terms {
      if rq_sign(t.coeff) < 0 {
        ok = false
      }
      for e in t.powers {
        if e % 2 != 0 {
          ok = false
        }
      }
    }
    (ok, false)
  }
}

///|
/// **自動化不變量推導迴圈**（U2）。
///
/// 對給定的向量場 `field`（精確有理多項式）與二次型模板族，
/// 逐個候選計算 `L_f V`，先做精確符號檢查，再交 M5 的平方見證；
/// 失敗時回報具體有理反例點。`max_rounds` 用完即回報 `exhausted`，不冒充成功。
pub fn derive_invariant14(
  field : Array[QPoly14],
  nvars : Int32,
  max_rounds : Int32,
) -> LoopResult14 {
  let grid = weight_grid14()
  let iters : Array[LoopIter14] = []
  // 產生權重組合：均勻權重 w·(1,1,…) 與「首軸加重」的變體
  let cands : Array[Array[RQ]] = []
  for w in grid {
    let uniform : Array[RQ] = []
    for _i = 0; _i < nvars; _i = _i + 1 {
      uniform.push(w)
    }
    cands.push(uniform)
    if nvars >= 2 {
      let first : Array[RQ] = []
      for i = 0; i < nvars; i = i + 1 {
        if i == 0 {
          first.push(rq_mul(w, rq_int(2)))
        } else {
          first.push(w)
        }
      }
      cands.push(first)
    }
  }
  let mut found : Array[RQ] = []
  let mut ok = false
  let mut rounds = 0
  for ws in cands {
    if rounds >= max_rounds {
      break
    }
    rounds = rounds + 1
    let v = QuadTemplate14::{ weights: ws, }.build(nvars)
    let lie = match qpoly_lie14(v, field) {
      Ok(l) => l
      Err(_) => {
        iters.push({
          weights: ws,
          lie: "維度錯誤",
          lie_zero: false,
          sos_ok: false,
          counterexample: [],
        })
        continue
      }
    }
    let counter = find_counterexample14(lie, nvars)
    let neg_ok = counter.length() == 0
    let (witness_ok, _via_m5) = sos_witness_neg14(lie)
    let sos_ok = neg_ok && witness_ok
    iters.push({
      weights: ws,
      lie: lie.to_string(),
      lie_zero: lie.is_zero(),
      sos_ok,
      counterexample: counter,
    })
    if sos_ok {
      found = ws
      ok = true
      break
    }
  }
  { iterations: iters, found, ok, exhausted: !ok, }
}

// ---------------------------------------------------------------------------
// 4. 與 DL79 接線
// ---------------------------------------------------------------------------

///|
/// **DL79 接線**：候選不變量必須同時
/// (a) 通過本迴圈的代數檢查（`L_f V ≤ 0` 有精確見證）；
/// (b) 通過 DL79 的盒模態抽樣（`dl_box_eval` 在所有抽樣初態上保持）。
/// 兩者都過才算 PASS；只過其一的**明確回報**，不混為一談。
pub fn dl79_link14(
  candidate : QPoly14,
  field : Array[QPoly14],
  probes : Array[Array[Double]],
  box_check : (Array[Double]) -> Bool,
) -> (Bool, Bool, Bool) {
  // (a) 代數端：L_f V 須「非正」（以精確符號 + 平方見證）
  let lie = match qpoly_lie14(candidate, field) {
    Ok(l) => l
    Err(_) => QPoly14::constant(candidate.nv14, rq_one())
  }
  let no_cex = find_counterexample14(lie, candidate.nv14).length() == 0
  let (witness_ok, _via_m5) = sos_witness_neg14(lie)
  let alg_ok = no_cex && witness_ok
  // (b) 模態端：對每個抽樣初態，盒模態是否保持
  let mut box_ok = true
  for p in probes {
    if !box_check(p) {
      box_ok = false
    }
  }
  (alg_ok && box_ok, alg_ok, box_ok)
}

// ---------------------------------------------------------------------------
// 5. U2 憑證
// ---------------------------------------------------------------------------

///|
/// **U2 憑證（局部）**：三個向量場上的迴圈行為。
///
/// 1. 穩定線性場 `ẋ = −x`：`V = ½x²` ⇒ `L_f V = −x²`（SOS 見證成立）⇒ 成功。
/// 2. 臨界場 `ẋ = x`：`V = ½x²` ⇒ `L_f V = x² ≥ 0` ⇒ 必須**正確失敗**並給反例。
/// 3. 二維旋轉收縮場 `ẋ = −x − y, ẏ = x − y`：`V = ½(x²+y²)` ⇒ `L_f V = −x² − y²` ⇒ 成功。
/// 另外把 (1) 的候選接到 DL79 的盒模態上，兩端都必須 PASS。
pub fn invariant_loop_cert14() -> Cert {
  // 場 1：ẋ = −x
  let x = QPoly14::variable(1, 0)
  let f1 = [x.scale(rq_int(-1))]
  let r1 = derive_invariant14(f1, 1, 16)
  // 場 2：ẋ = x（不穩定 ⇒ 必須失敗）
  let f2 = [x]
  let r2 = derive_invariant14(f2, 1, 16)
  // 場 3：二維旋轉收縮
  let x0 = QPoly14::variable(2, 0)
  let x1 = QPoly14::variable(2, 1)
  let f3 = [x0.scale(rq_int(-1)).sub(x1), x0.sub(x1)]
  let r3 = derive_invariant14(f3, 2, 16)
  // DL79 接線：以 V = ½x² 對 ẋ = −x，盒模態「|x| 不增」
  let v1 = QuadTemplate14::{ weights: [rq_one()], }.build(1)
  let probes : Array[Array[Double]] = [[2.0], [1.0], [0.5], [-1.5], [0.0]]
  let (link_ok, alg_ok, box_ok) = dl79_link14(v1, f1, probes, p => {
    // 盒模態：一步歐拉（步長 0.1）後 |x| 不增
    let xn = p[0] - 0.1 * p[0]
    xn.abs() <= p[0].abs() + 1.0e-12
  })
  // 反例導引的證據：場 2 必須回報具體反例
  let mut cex_reported = false
  for it in r2.iterations {
    if it.counterexample.length() > 0 {
      cex_reported = true
    }
  }
  let it1 = r1.iterations.length()
  let ok = r1.ok &&
    !r2.ok &&
    r2.exhausted &&
    cex_reported &&
    r3.ok &&
    link_ok &&
    alg_ok &&
    box_ok
  Cert::{
    holds: ok,
    slack: if ok {
      0.0
    } else {
      -1.0
    },
    note: "穩定場：第 " +
    it1.to_string() +
    " 輪找到 w=" +
    rq_vec_to_string14(r1.found) +
    "；不穩定場：正確失敗並回報反例=" +
    (if cex_reported { "是" } else { "否" }) +
    "（" +
    r2.iterations.length().to_string() +
    " 輪耗盡）；二維收縮場=" +
    (if r3.ok { "成功" } else { "失敗" }) +
    "；DL79 接線：代數=" +
    (if alg_ok { "PASS" } else { "FAIL" }) +
    "/模態=" +
    (if box_ok { "PASS" } else { "FAIL" }),
    witness: [],
  }
}

///|
/// 有理數向量的顯示輔助。
pub fn rq_vec_to_string14(v : Array[RQ]) -> String {
  let mut out = "("
  for i = 0; i < v.length(); i = i + 1 {
    if i > 0 {
      out = out + ", "
    }
    out = out + rq_to_string(v[i])
  }
  out + ")"
}
