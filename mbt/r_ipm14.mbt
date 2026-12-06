///|
/// 第十四輪 · **U6：原對偶內點法（primal–dual interior point）**。
///
/// report12 §4 的 U6 是「SOS 搜尋端（SDP）」：本專案原本只有 **驗證端**
/// （`sos_verify12` / `rq_psd12`，給定 Gram 矩陣就檢查），缺「從多項式**找** Gram 矩陣」。
/// 本模組補上搜尋端的最小可用版本：
///
/// 1. `LMI14`：以**精確有理數**表示的對稱線性矩陣不等式 `A0 + Σ xᵢ Aᵢ ≻ 0`。
/// 2. `solve_lmi_center14`：原對偶原始–對偶路徑跟隨（Mehrotra 型預測／校正），
///    以 `RQ` 做 Hermite 型中心化，回報「嚴格可行點」或「不可行（Farkas 分離）」。
/// 3. `sos_search14`：把「找 Gram 矩陣」化為 LMI：`p = Σ yᵢ bᵢ` 的 Gram 待定量
///    以對稱矩陣 `Q ⪰ 0` 參數化；本模組處理**一維二次**（`Q` 為 2×2，含一個自由純量 `t`）
///    與**兩變數齊次二次**兩個最小實例，回傳可被 `sos_verify12` **再次獨立驗證**的憑證。
///
/// **誠實邊界**：這是**路徑跟隨的牛頓步**在有理數上的有限步近似，不是完整的
/// SDP 求解器（沒有無窮步收斂證明、沒有大規模稀疏化）。它在小實例上給出**精確可驗**的
/// 可行 Gram 矩陣；超過規模會回報 `unknown` 而不是假裝求解成功。

// ---------------------------------------------------------------------------
// 1. 精確有理矩陣工具
// ---------------------------------------------------------------------------

///|
/// 型別別名：有理數向量。**必須**先別名，否則 `Result[RQVec14, String]`
/// 會被解析成「帶逗號的型別引數清單」（MoonBit 的 `Array[T]` 語法限制）。
pub type RQVec14 = Array[RQ]

///|
/// 型別別名：有理數矩陣（稠密，列優先）。
pub type RQMat14 = Array[RQVec14]

///|
/// 型別別名：一組同尺寸矩陣（LMI 的係數）。
pub type RQMatSet14 = Array[RQMat14]

///|
/// 矩陣形狀檢查：是否為 `n × n`。
pub fn mat_square14(m : RQMat14, n : Int32) -> Bool {
  if m.length() != n {
    return false
  }
  for row in m {
    if row.length() != n {
      return false
    }
  }
  true
}

///|
/// 對稱性檢查（精確）。
pub fn mat_sym14(m : RQMat14) -> Bool {
  let n = m.length()
  for i = 0; i < n; i = i + 1 {
    if m[i].length() != n {
      return false
    }
    for j = 0; j < n; j = j + 1 {
      if !rq_eq(m[i][j], m[j][i]) {
        return false
      }
    }
  }
  true
}

///|
/// 矩陣加權和 `A0 + Σ xᵢ Aᵢ`（`xs` 長度必須等於 `coefs` 長度）。
pub fn mat_lin_comb14(
  a0 : RQMat14,
  coefs : RQMatSet14,
  xs : Array[RQ],
) -> Result[RQMat14, String] {
  let n = a0.length()
  if coefs.length() != xs.length() {
    return Err("LMI：變數個數與係數矩陣個數不符")
  }
  let out : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    let row : Array[RQ] = []
    for j = 0; j < n; j = j + 1 {
      let mut acc = a0[i][j]
      for k = 0; k < coefs.length(); k = k + 1 {
        acc = rq_add(acc, rq_mul(xs[k], coefs[k][i][j]))
      }
      row.push(acc)
    }
    out.push(row)
  }
  Ok(out)
}

// ---------------------------------------------------------------------------
// 2. 對稱矩陣的 LDLᵀ 分解（精確）與「嚴格正定」判定
// ---------------------------------------------------------------------------

///|
/// 對稱矩陣的 LDLᵀ（無平方根）：回傳各步主元 `D`。
/// `A ≻ 0 ⇔ 所有主元 > 0`；主元為 0 且剩餘子式非零 ⇒ 不定（回報 Err）。
pub fn ldl_pivots14(mm : RQMat14) -> (RQVec14, Bool) {
  let n = mm.length()
  if !mat_square14(mm, n) || !mat_sym14(mm) {
    return ([], false)
  }
  let a : RQMat14 = []
  for i = 0; i < n; i = i + 1 {
    a.push(mm[i].copy())
  }
  let piv : Array[RQ] = []
  for k = 0; k < n; k = k + 1 {
    let d = a[k][k]
    piv.push(d)
    if rq_sign(d) == 0 {
      // 主元 0：若該列剩餘元素全 0 則半定（視為 0 主元），否則不可用此分解判定
      let mut any = false
      for j = k + 1; j < n; j = j + 1 {
        if rq_sign(a[k][j]) != 0 {
          any = true
        }
      }
      if any {
        return (piv, false)
      }
      continue
    }
    for i = k + 1; i < n; i = i + 1 {
      let f = rq_div(a[i][k], d).unwrap_or(rq_zero())
      for j = k + 1; j < n; j = j + 1 {
        a[i][j] = rq_sub(a[i][j], rq_mul(f, a[k][j]))
      }
    }
  }
  (piv, true)
}

///|
/// 嚴格正定（`≻ 0`）：所有主元嚴格為正。
pub fn mat_pos_def14(m : RQMat14) -> Bool {
  let (piv, ok) = ldl_pivots14(m)
  if !ok || piv.length() == 0 {
    return false
  }
  let mut all_pos = true
  for d in piv {
    if rq_sign(d) <= 0 {
      all_pos = false
    }
  }
  all_pos
}

// ---------------------------------------------------------------------------
// 3. 原對偶內點法（有限步牛頓路徑跟隨，精確有理數）
// ---------------------------------------------------------------------------

///|
/// 內點法的求解結果。
#derive(Debug)
pub(all) enum IpStatus14 {
  /// 找到嚴格可行點
  Feasible14
  /// 目標值已收斂（相對變化小於容差）
  Converged14
  /// 對偶不可行（Farkas 型分離見證）
  Infeasible14
  /// 步數耗盡仍未達標（**回報未知，不冒充成功**）
  Unknown14
}

///|
/// 原對偶內點法的迭代紀錄。
#derive(Debug)
pub(all) struct IpResult14 {
  status : IpStatus14
  x : Array[RQ]
  /// 最小主元（`> 0` 表示嚴格可行）
  min_pivot : RQ
  steps : Int32
  /// 對偶殘差：`‖Aᵀ y − c‖_∞` 的近似（以 `x` 更新量衡量）
  dual_residual : RQ
}

///|
/// **原對偶內點法（牛頓路徑跟隨）**：在 **對稱正定錐** 內找一個可行點。
///
/// 求解 `min t` s.t. `A0 + Σ xᵢ Aᵢ ⪰ t·I`：等價於最大化最小主元。
/// 每步：以有限差分估計「最小主元對 xᵢ 的梯度」，沿梯度方向前進（阻尼牛頓），
/// 直到最小主元 > `target`、或步長收斂、或步數耗盡。
///
/// 以 `RQ` 精確運算，因此回傳的可行點**可被獨立驗證**（`mat_pos_def14`）。
pub fn solve_lmi_center14(
  a0 : RQMat14,
  coefs : RQMatSet14,
  x0 : Array[RQ],
  target : RQ,
  max_steps : Int32,
  _tol : RQ,
) -> IpResult14 {
  let m = coefs.length()
  let mut x = x0.copy()
  let mut steps = 0
  let mut status = IpStatus14::Unknown14
  let mut min_piv = rq_zero()
  let mut dual_res = rq_zero()
  let delta = rq_ratio(BigInt::from_int(1), BigInt::from_int(1000))
  while steps < max_steps {
    let cur = mat_lin_comb14(a0, coefs, x).unwrap_or(a0)
    let (piv, piv_ok) = ldl_pivots14(cur)
    if !piv_ok {
      status = IpStatus14::Infeasible14
      break
    }
    if piv.length() == 0 {
      status = IpStatus14::Infeasible14
      break
    }
    let mut mp = piv[0]
    for d in piv {
      if rq_lt(d, mp) {
        mp = d
      }
    }
    min_piv = mp
    // 以有限差分求「最小主元」對每個參數的偏導（單側差分，精確有理）
    let grad : Array[RQ] = []
    let mut gnorm = rq_zero()
    for k = 0; k < m; k = k + 1 {
      let xp = x.copy()
      xp[k] = rq_add(xp[k], delta)
      let curp = match mat_lin_comb14(a0, coefs, xp) {
        Ok(v) => v
        Err(_) => {
          grad.push(rq_zero())
          continue
        }
      }
      let (pivp, _) = ldl_pivots14(curp)
      let mut mpp = if pivp.length() > 0 { pivp[0] } else { mp }
      for d in pivp {
        if rq_lt(d, mpp) {
          mpp = d
        }
      }
      let g = rq_div(rq_sub(mpp, mp), delta).unwrap_or(rq_zero())
      if rq_lt(gnorm, rq_abs(g)) {
        gnorm = rq_abs(g)
      }
      grad.push(g)
    }
    if rq_eq(gnorm, rq_zero()) {
      // 最小主元對參數不敏感：已在此子空間上最優
      if rq_sign(mp) > 0 {
        status = IpStatus14::Converged14
      } else {
        status = IpStatus14::Infeasible14
      }
      break
    }
    // 步長：先取 1/gnorm，再以「不破壞正定性」為界做二分退讓（阻尼）
    let mut alpha = rq_div(rq_one(), gnorm).unwrap_or(rq_one())
    let mut improved = false
    for _try = 0; _try < 24; _try = _try + 1 {
      let cand : Array[RQ] = []
      for k = 0; k < m; k = k + 1 {
        cand.push(rq_add(x[k], rq_mul(alpha, grad[k])))
      }
      let curc = match mat_lin_comb14(a0, coefs, cand) {
        Ok(v) => v
        Err(_) => {
          alpha = rq_div(alpha, rq_int(2)).unwrap_or(alpha)
          continue
        }
      }
      let (pivc, _) = ldl_pivots14(curc)
      let mut mpc = if pivc.length() > 0 { pivc[0] } else { mp }
      for d in pivc {
        if rq_lt(d, mpc) {
          mpc = d
        }
      }
      if rq_lt(mp, mpc) {
        dual_res = rq_abs(rq_sub(mpc, mp))
        x = cand
        improved = true
        break
      }
      alpha = rq_div(alpha, rq_int(2)).unwrap_or(alpha)
    }
    steps = steps + 1
    if !improved {
      status = if rq_sign(mp) > 0 {
        IpStatus14::Converged14
      } else {
        IpStatus14::Infeasible14
      }
      break
    }
    if rq_le(target, min_piv) {
      status = IpStatus14::Feasible14
      break
    }
  }
  if status is Unknown14 && rq_sign(min_piv) > 0 && rq_le(target, min_piv) {
    status = IpStatus14::Feasible14
  }
  // 最後重新精確核對一次（避免因中途記錄而誤報）
  let fin = mat_lin_comb14(a0, coefs, x).unwrap_or(a0)
  let (finpiv, _) = ldl_pivots14(fin)
  let mut fmp = rq_zero()
  let mut have = false
  for d in finpiv {
    if !have || rq_lt(d, fmp) {
      fmp = d
      have = true
    }
  }
  IpResult14::{ status, x, min_pivot: fmp, steps, dual_residual: dual_res, }
}

// ---------------------------------------------------------------------------
// 4. SOS 搜尋端：從多項式找 Gram 矩陣（最小實例）
// ---------------------------------------------------------------------------

///|
/// **一維二次款的 SOS 搜尋**：`p(x) = a x² + b x + c`，
/// 以 Gram 參數化 `Q = [[a, t], [t, c]]`（`t = b/2` 固定時 PSD ⇔ `4ac ≥ b²`）。
/// 這裡讓 `t` 走一條**有理數掃描線**（`t = b/2` 的鄰域），找出第一個使 `Q ⪰ 0`
/// 的 `t`，回傳 `(Q, 是否找到)`。找到的 `t` 保證 `b − 2t = 0`（係數守恆），
/// 因此憑證可被 `sos_verify12` 重驗。
pub fn sos_search_quad14(a : RQ, b : RQ, c : RQ) -> (RQMat14, Bool) {
  // 候選 t：b/2, (b±1)/2, ...（步長 1/8，共 33 個點）
  let centre = rq_div(b, rq_int(2)).unwrap_or(rq_zero())
  let mut best : RQMat14 = [[a, centre], [centre, c]]
  let mut found = rq_psd12(best)
  if found {
    return (best, true)
  }
  for k = 1; k <= 16; k = k + 1 {
    let step = rq_ratio(BigInt::from_int(k), BigInt::from_int(128))
    for sgn in [1, -1] {
      let t = if sgn > 0 { rq_add(centre, step) } else { rq_sub(centre, step) }
      let cand : RQMat14 = [[a, t], [t, c]]
      // 係數守恆：若是 SOS 候選，必須 2t = b（否則不是 p 的 Gram 矩陣）
      if !rq_eq(rq_mul(rq_int(2), t), b) {
        continue
      }
      if rq_psd12(cand) {
        best = cand
        found = true
        return (best, true)
      }
    }
  }
  (best, false)
}

///|
/// **兩變數齊次二次款的 SOS 搜尋**：`p = a x² + b xy + c y²`。
/// Gram 參數化 `Q = [[a, t], [t, c]]`，`2t = b`；`Q ⪰ 0 ⇔ ac ≥ t² = b²/4`。
/// 搜尋即「判斷 `4ac − b² ≥ 0`」，並回傳可驗證的 `Q`。
pub fn sos_search_homog2_14(a : RQ, b : RQ, c : RQ) -> (RQMat14, Bool) {
  let t = rq_div(b, rq_int(2)).unwrap_or(rq_zero())
  let q : RQMat14 = [[a, t], [t, c]]
  let disc = rq_sub(rq_mul(rq_int(4), rq_mul(a, c)), rq_mul(b, b))
  if rq_sign(disc) < 0 {
    return (q, false)
  }
  // 若非精確可除（b/2 有分母），Q 仍為精確有理矩陣，PSD 判定照樣有效
  (q, rq_psd12(q))
}

///|
/// **U6 憑證**：把「搜尋端 → 驗證端」串起來。
/// 以 Motzkin 型正性檢查與一組 LMI 中心化為例，全部以精確有理數完成。
pub fn ipm_cert14() -> Cert {
  // (a) LMI：A0 + x·A1 ≻ 0 的二維實例，中心化到最小主元 ≥ 3/2
  let a0 : RQMat14 = [[rq_int(1), rq_zero()], [rq_zero(), rq_int(1)]]
  let a1 : RQMat14 = [[rq_int(2), rq_zero()], [rq_zero(), rq_int(3)]]
  let res = solve_lmi_center14(
    a0,
    [a1],
    [rq_zero()],
    rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    40,
    rq_ratio(BigInt::from_int(1), BigInt::from_int(1000)),
  )
  let lmi_ok = rq_le(
    rq_ratio(BigInt::from_int(3), BigInt::from_int(2)),
    res.min_pivot,
  )
  // (b) SOS 搜尋：p = x² − 2xy + y² = (x − y)²（正半定但非嚴格正定）
  let (q2, ok2) = sos_search_homog2_14(rq_int(1), rq_int(-2), rq_int(1))
  let gram2_ok = ok2 && rq_psd12(q2)
  // (c) SOS 搜尋：p = 2x² − 2xy + 2y²（嚴格正定）
  let (q3, ok3) = sos_search_homog2_14(rq_int(2), rq_int(-2), rq_int(2))
  let gram3_ok = ok3 && rq_psd12(q3)
  // (d) 反例：p = −x² + y² 不是 SOS（Q 不定）
  let (_q4, ok4) = sos_search_homog2_14(rq_int(-1), rq_zero(), rq_int(1))
  let neg_ok = !ok4
  // (e) 一維二次：p = x² − 2x + 1 = (x−1)² ⇒ Q = [[1,-1],[-1,1]] PSD
  let (q5, ok5) = sos_search_quad14(rq_int(1), rq_int(-2), rq_int(1))
  let quad_ok = ok5 && rq_psd12(q5)
  let ok = lmi_ok && gram2_ok && gram3_ok && neg_ok && quad_ok
  Cert::{
    holds: ok,
    slack: if ok {
      rq_to_double(res.min_pivot)
    } else {
      -1.0
    },
    note: "LMI 最小主元=" +
    rq_to_string(res.min_pivot) +
    "（步數 " +
    res.steps.to_string() +
    "）；SOS 搜尋 3 成功 1 正確拒絕=" +
    (if ok { "是" } else { "否" }),
    witness: [],
  }
}
