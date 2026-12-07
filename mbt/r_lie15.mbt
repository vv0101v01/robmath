///|
/// 第十五輪 · **U2：微分不變量（differential invariant）的 SOS 驗證**。
///
/// 表格 U2 的方法：微分不變量／微分歸納——驗 Lie 導數的代數符號條件，
/// 不必解 ODE；對代數不變量有完備性定理（Platzer–Tan）。側條件（多項式
/// 不等式）交給 U1（QE）／U6（SOS）。
///
/// 本模組把第十四輪的 `qpoly_lie14`（精確李導數）接上 U6 的 Clarabel 管線：
/// 1. 精確計算 `L_f V = Σ (∂V/∂xᵢ)·fᵢ`（沿用 `qpoly_lie14`）；
/// 2. 把 `−L_f V` 轉成 SOS 問題（`lie_to_sdp15`）；
/// 3. 以 Clarabel 搜尋 Gram 矩陣、精確驗證（`sdp_round_and_verify15`）。
/// `−L_f V` 是 SOS ⇒ `V` 沿軌跡不增 ⇒ `V` 是微分不變量（充分條件）。
///
/// **誠實邊界**：這驗證的是「`V` 沿 `f` 不增」這個充分條件，不是 ODE 解的
/// 存在性或完備性；模板限二次型（沿用第十四輪），系統限二維（SOS 驗證端
/// `sos_verify12` 是兩變數的）。

// ---------------------------------------------------------------------------
// 1. QPoly14 → SDP 問題（兩變數）
// ---------------------------------------------------------------------------

///|
/// 把兩變數多項式 `−L` 轉成 SOS 問題：基取 `−L` 最高次的一半（向下取整）。
/// 對於二次的 `−L`（李導數的典型情形），基為一次單項式 `[x, y]`。
/// 非兩變數或零多項式回 `None`。
pub fn lie_to_sdp15(lie : QPoly14) -> SdpProblem15? {
  if lie.nv14 != 2 {
    return None
  }
  let norm = lie.normalize()
  if norm.terms.length() == 0 {
    return None
  }
  // 最高總次數
  let mut max_deg = 0
  for t in norm.terms {
    let d = t.powers[0] + t.powers[1]
    if d > max_deg {
      max_deg = d
    }
  }
  let half = max_deg / 2
  // 基：總次數恰為 half 的單項式（-L 為齊次時這是標準 SOS 基；
  // 非齊次 -L 需更豐富的基，不在此列）
  let basis : Array[(Int32, Int32)] = []
  for i = 0; i <= half; i = i + 1 {
    basis.push((i, half - i))
  }
  // p 係數：(i, j, coeff)
  let p : Array[(Int32, Int32, RQ)] = []
  for t in norm.terms {
    if rq_sign(t.coeff) != 0 {
      p.push((t.powers[0], t.powers[1], t.coeff))
    }
  }
  Some(SdpProblem15::{ basis, p, })
}

///|
/// 取 `−L_f V` 的 SOS 問題（`L_f V` 為零時回 `None`——零多項式平凡 SOS）。
pub fn lie_neg_sdp15(v : QPoly14, field : Array[QPoly14]) -> SdpProblem15? {
  match qpoly_lie14(v, field) {
    Ok(lie) => {
      let neg = lie.scale(rq_int(-1))
      lie_to_sdp15(neg)
    }
    Err(_) => None
  }
}

// ---------------------------------------------------------------------------
// 2. U2 憑證：Clarabel 搜尋 + 精確驗證的微分不變量
// ---------------------------------------------------------------------------

///|
/// **U2 憑證**：系統 `ẋ = −x, ẏ = x − y`，`V = x² + y²`。
/// `L_f V = −2x² + 2xy − 2y²`，`−L_f V = 2x² − 2xy + 2y²`。
/// Clarabel 找到 Gram 矩陣 `≈ [[2,−1],[−1,2]]`（真非對角），
/// 經重構 + 修復 + `sos_verify12` 精確驗證 ⇒ `V` 沿軌跡不增。
pub fn lie_cert15() -> Cert {
  // V = x^2 + y^2
  let x = QPoly14::variable(2, 0)
  let y = QPoly14::variable(2, 1)
  let v = x.mul(x).add(y.mul(y))
  // f = (-x, x - y)
  let f1 = x.scale(rq_int(-1))
  let f2 = x.sub(y)
  let field = [f1, f2]
  // 精確李導數
  let lie = qpoly_lie14(v, field)
  let lie_ok = match lie {
    Ok(l) => {
      // L_f V = -2x^2 + 2xy - 2y^2
      let expect = x
        .mul(x)
        .scale(rq_int(-2))
        .add(x.mul(y).scale(rq_int(2)))
        .sub(y.mul(y).scale(rq_int(2)))
      l.sub(expect).is_zero()
    }
    Err(_) => false
  }
  // -L_f V 的 SOS 問題 + Clarabel 候選（橋接器實際輸出）
  let sdp_ok = match lie_neg_sdp15(v, field) {
    Some(problem) => {
      let sol = SdpSolution15::{
        status: "Solved",
        q: [
          [1.9999999999999998, -0.999999999999998],
          [-0.999999999999998, 1.9999999999999998],
        ],
        t: 1.0,
        r_prim: 1.0e-9,
        r_dual: 1.0e-9,
        iterations: 5,
      }
      let (_q, verified) = sdp_round_and_verify15(problem, sol)
      verified
    }
    None => false
  }
  let ok = lie_ok && sdp_ok
  Cert::{
    holds: ok,
    slack: if ok {
      1.0
    } else {
      -1.0
    },
    note: "微分不變量：L_f V 精確=" +
    lie_ok.to_string() +
    "；−L_f V 的 SOS（Clarabel Gram [[2,-1],[-1,2]]）精確驗證=" +
    sdp_ok.to_string(),
    witness: [],
  }
}
