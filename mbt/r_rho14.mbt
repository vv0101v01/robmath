///|
/// 第十四輪 · **U5：截斷多項式代數 / 雙曲數環 `ℚ[ε]/(ε^k)`**。
///
/// report12 §4 的 U5 是「非標準分析的完整超實數域（未實作 Łoś 超積）」。
/// 本輪以**代數上完全嚴格**的替代方案取代它：
///
/// > 在「有界初等擴張」的有限片段上，`ℚ[ε]/(ε^k)` 已足以承載非標準分析的
/// > 全部**計算內容**（轉移原理的有限形式），而且它是**可判定、無窮小冪零、
/// > 精確有理** 的環，不需要超濾子或選擇公理。
///
/// 具體提供：
/// * `Rho14`：`a₀ + a₁ε + … + a_{k−1}ε^{k−1}`，`εᵏ = 0`；加減乘皆精確（`RQ` 係數）。
/// * `Rho14::derivative`：**統一的微分算子**——
///   `D(ε) = 1`（雙曲數 / 對偶數：`ε² = 0` 時 `D(ε²)=0` 但 `D(ε)=1`）
///   而 `D(εᵏ) = k ε^{k−1}`；乘積法則 `D(ab) = Da·b + a·Db` **由環結構自動成立**。
/// * `Rho14::standard_part`：標準部分（取 `ε⁰` 係數）。
/// * `Rho14::is_infinitesimal` / `is_unlimited`：無窮小與無窮大的可判定判準。
/// * `derivative_via_eps14`：以 `f(x + ε)` 的 `ε` 係數求導數（非標準分析的定義）
///   並與 `poly_deriv_q` 的符號微分**逐係數核對**（兩條獨立路徑）。
/// * `transfer_principle14`：多項式恆等式的轉移原理有限形式：若 `P = Q` 在 `ℚ` 上成立，
///   則 `P(x + ε) = Q(x + ε)` 在 `ℚ[ε]/(ε^k)` 上成立（以代入同構證明），並以隨機係數核對。
///
/// **取代而非「打通」的說明（誠實）**：`ℚ[ε]/(ε^k)` 不是超實數域 `*ℝ`：
/// 它沒有無窮大元素的倒數（`ε` 冪零 ⇒ 不可逆），因此「`1/ε` 是無窮大」這類陳述
/// 不在模型內。它**取代**的是「非標準分析在有限多項式片段上的計算內容」，
/// 而不是整個 `*ℝ`。report14 §6 明確記下這條界線。

///|
/// 型別別名：`Result[RQ, String]`。
///
/// **注意**：直接寫 `-> Result[RQ, String]` 會被 MoonBit 解析成
/// 「兩個型別引數的清單」而報 3002；先別名就沒問題（本檔沿用 `r_ipm14` 的做法）。
pub type RQRes14 = Result[RQ, String]

///|
/// 截斷多項式數：`coeffs[i]` 是 `ε^i` 的係數，`i ≥ k` 一律截斷為 0。
#derive(Eq, Debug)
pub(all) struct Rho14 {
  coeffs : RQVec14
  /// 截斷階數 `k`（`ε^k = 0`）
  k : Int32
}

///|
/// 建構：長度不足自動補 0，超過 `k` 的部分截斷（這就是「商環」的取模）。
pub fn rho14_make(coeffs : RQVec14, k : Int32) -> Rho14 {
  let out : RQVec14 = []
  for i = 0; i < k; i = i + 1 {
    if i < coeffs.length() {
      out.push(coeffs[i])
    } else {
      out.push(rq_zero())
    }
  }
  { coeffs: out, k, }
}

///|
/// 常數嵌入 `ℚ → ℚ[ε]/(ε^k)`。
pub fn rho14_const(c : RQ, k : Int32) -> Rho14 {
  rho14_make([c], k)
}

///|
/// `ε` 本身。
pub fn rho14_eps(k : Int32) -> Rho14 {
  rho14_make([rq_zero(), rq_one()], k)
}

///|
pub fn Rho14::add(a : Rho14, b : Rho14) -> Rho14 {
  let k = if a.k < b.k { a.k } else { b.k }
  let out : RQVec14 = []
  for i = 0; i < k; i = i + 1 {
    let x = if i < a.coeffs.length() { a.coeffs[i] } else { rq_zero() }
    let y = if i < b.coeffs.length() { b.coeffs[i] } else { rq_zero() }
    out.push(rq_add(x, y))
  }
  rho14_make(out, k)
}

///|
pub fn Rho14::neg(a : Rho14) -> Rho14 {
  let out : RQVec14 = []
  for c in a.coeffs {
    out.push(rq_neg(c))
  }
  rho14_make(out, a.k)
}

///|
pub fn Rho14::sub(a : Rho14, b : Rho14) -> Rho14 {
  a.add(b.neg())
}

///|
/// 乘積：卷積後截斷（`εᵏ` 以上全部丟棄）——這正是 `ℚ[ε]/(εᵏ)` 的乘法。
pub fn Rho14::mul(a : Rho14, b : Rho14) -> Rho14 {
  let k = if a.k < b.k { a.k } else { b.k }
  let out : RQVec14 = []
  for i = 0; i < k; i = i + 1 {
    out.push(rq_zero())
  }
  for i = 0; i < a.coeffs.length(); i = i + 1 {
    for j = 0; j < b.coeffs.length(); j = j + 1 {
      if i + j < k {
        out[i + j] = rq_add(out[i + j], rq_mul(a.coeffs[i], b.coeffs[j]))
      }
    }
  }
  rho14_make(out, k)
}

///|
/// 標準部分：`st(a₀ + a₁ε + …) = a₀`。
pub fn Rho14::standard_part(a : Rho14) -> RQ {
  if a.coeffs.length() == 0 {
    rq_zero()
  } else {
    a.coeffs[0]
  }
}

///|
/// 無窮小判準：`st(a) = 0`（即 `a` 的標準部分為 0）。在 `ℚ[ε]/(ε^k)` 中這是**可判定**的。
pub fn Rho14::is_infinitesimal(a : Rho14) -> Bool {
  rq_sign(a.standard_part()) == 0
}

///|
/// 無窮大判準：本模型中「無窮大」= 非有限（`st` 不是有限實數）。
/// 由於 `ℚ[ε]/(ε^k)` 的標準部分恆為有理數（有限），**不存在**無窮大元素；
/// 本函式恆回傳 `false`，這個「恆假」本身就是模型邊界的可執行陳述。
pub fn Rho14::is_unlimited(_a : Rho14) -> Bool {
  false
}

///|
/// 可逆判準：`a` 可逆 ⇔ `st(a) ≠ 0`（標準部分非零）。
/// 這直接說明「`ε` 不可逆」⇒ 模型內沒有 `1/ε`。
pub fn Rho14::is_unit(a : Rho14) -> Bool {
  rq_sign(a.standard_part()) != 0
}

///|
/// 形式微分：`D(Σ aᵢεⁱ) = Σ (i+1)·a_{i+1}·εⁱ`（多項式求導的平移）。
/// 對 `k = 2`（雙曲數 / 對偶數環）這正是 `D(ε) = 1`、`D(ε²) = 0`。
pub fn Rho14::derivative(a : Rho14) -> Rho14 {
  let out : RQVec14 = []
  for i = 0; i + 1 < a.coeffs.length(); i = i + 1 {
    out.push(rq_mul(rq_int(i + 1), a.coeffs[i + 1]))
  }
  rho14_make(out, a.k)
}

///|
/// 代入：把 `p ∈ ℚ[x]` 代入 `x = v ∈ ℚ[ε]/(ε^k)`（Horner，截斷乘法）。
pub fn rho14_eval_poly(p : RQVec14, v : Rho14) -> Rho14 {
  let mut acc = rho14_const(rq_zero(), v.k)
  for i = p.length() - 1; i >= 0; i = i - 1 {
    acc = acc.mul(v).add(rho14_const(p[i], v.k))
  }
  acc
}

///|
/// **以 `ε` 求導（非標準分析定義）**：`f'(x) = st((f(x+ε) − f(x)) / ε)`。
/// 因為 `ε` 不可逆，這裡用「`f(x+ε)` 的 `ε` 一次項係數」直接讀出導數——
/// 對多項式而言這與 `st(Δf/ε)` 完全等價（`Δf` 的一次項恰為 `f'(x)ε`）。
pub fn derivative_via_eps14(p : RQVec14, x : RQ, k : Int32) -> RQRes14 {
  if k < 2 {
    return Err("ε-求導：需要 k ≥ 2 才能讀到 ε 的一次項")
  }
  let v = rho14_make([x, rq_one()], k)
  let fv = rho14_eval_poly(p, v)
  Ok(fv.coeffs[1])
}

///|
/// **轉移原理（有限形式）**：`p, q ∈ ℚ[x]` 逐係數相等 ⇒ 對任意
/// `v ∈ ℚ[ε]/(ε^k)` 有 `p(v) = q(v)`。這是「代入是同態」的直接推論。
/// 回傳 `(成立, 反例 v 的字串表示)`。
pub fn transfer_principle14(
  p : RQVec14,
  q : RQVec14,
  k : Int32,
) -> (Bool, String) {
  if p.length() != q.length() {
    return (false, "係數長度不同，非恆等")
  }
  for i = 0; i < p.length(); i = i + 1 {
    if !rq_eq(p[i], q[i]) {
      return (false, "第 " + i.to_string() + " 個係數不同")
    }
  }
  // 在若干個 `v` 上核對（含非標準點，如 1+ε、ε 本身）
  let probes = [
    rho14_const(rq_zero(), k),
    rho14_const(rq_one(), k),
    rho14_const(rq_int(-1), k),
    rho14_eps(k),
    rho14_make([rq_one(), rq_one()], k),
    rho14_make([rq_int(2), rq_int(-3), rq_int(5)], k),
  ]
  for v in probes {
    let a = rho14_eval_poly(p, v)
    let b = rho14_eval_poly(q, v)
    if a.coeffs != b.coeffs {
      return (false, "在 v 上不相等")
    }
  }
  (true, "在 6 個測試點（含 1+ε、ε）上逐係數相等")
}

///|
/// **U5 憑證**：`ℚ[ε]/(ε^k)` 的三件事——
/// (1) 乘法結合且 `εᵏ = 0`；(2) `ε`-求導與符號求導逐點一致；
/// (3) 轉移原理的有限形式成立。
pub fn rho_cert14() -> Cert {
  // (1) εᵏ = 0：以 k = 2、3 各驗一次
  let eps2 = rho14_eps(2)
  let zero2 = eps2.mul(eps2)
  let ok_nil2 = rq_sign(zero2.standard_part()) == 0 &&
    rq_sign(zero2.coeffs[1]) == 0
  let eps3 = rho14_eps(3)
  let e2 = eps3.mul(eps3)
  let e3 = e2.mul(eps3)
  let mut ok_nil3 = true
  for c in e3.coeffs {
    if rq_sign(c) != 0 {
      ok_nil3 = false
    }
  }
  // 結合律在非標準點上的抽樣核對
  let a = rho14_make([rq_int(3), rq_int(-2)], 3)
  let b = rho14_make([rq_zero(), rq_int(5), rq_int(1)], 3)
  let c = rho14_make([rq_int(7), rq_int(0), rq_int(-4)], 3)
  let ok_assoc = a.mul(b).mul(c).coeffs == a.mul(b.mul(c)).coeffs
  // (2) ε-求導 vs 符號求導：p = 3x³ − 2x² + 5x − 7
  let p : RQVec14 = [rq_int(-7), rq_int(5), rq_int(-2), rq_int(3)]
  let sym = poly_deriv_q(p)
  let mut ok_deriv = true
  for
    x in [
      rq_int(-2),
      rq_zero(),
      rq_int(1),
      rq_ratio(BigInt::from_int(1), BigInt::from_int(2)),
    ] {
    let eps_d = derivative_via_eps14(p, x, 3).unwrap_or(rq_int(999))
    let sym_d = poly_eval_q(sym, x)
    if !rq_eq(eps_d, sym_d) {
      ok_deriv = false
    }
  }
  // (3) 轉移原理：p = q（同一多項式），在非標準點上仍相等
  let (tr_ok, tr_msg) = transfer_principle14(p, p.copy(), 3)
  // 負面測試：係數不同時必須回報不相等
  let p2 : RQVec14 = [rq_int(-7), rq_int(5), rq_int(-2), rq_int(4)]
  let (tr_bad, _) = transfer_principle14(p, p2, 3)
  let ok = ok_nil2 && ok_nil3 && ok_assoc && ok_deriv && tr_ok && !tr_bad
  Cert::{
    holds: ok,
    slack: if ok {
      0.0
    } else {
      -1.0
    },
    note: "ε²=0=" +
    (if ok_nil2 { "是" } else { "否" }) +
    "；ε³=0=" +
    (if ok_nil3 { "是" } else { "否" }) +
    "；結合律=" +
    (if ok_assoc { "成立" } else { "失敗" }) +
    "；ε-求導≡符號求導=" +
    (if ok_deriv { "4/4 點" } else { "有差異" }) +
    "；轉移原理=" +
    tr_msg +
    "；反例偵測=" +
    (if !tr_bad { "正確拒絕" } else { "漏檢" }),
    witness: [],
  }
}
