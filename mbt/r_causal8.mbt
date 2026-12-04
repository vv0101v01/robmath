///|
/// 96：線性無交互中介 SCM：M=aX+uM，Y=cX+bM+uY。
/// 從 x0 到 x1 的直接、間接、總效果；係模型內結構干預效果，非僅由觀測識別。
pub fn linear_mediation8(
  a : Double,
  b : Double,
  c : Double,
  x0 : Double,
  x1 : Double,
) -> Result[(Double, Double, Double), String] {
  if !is_finite(a) ||
    !is_finite(b) ||
    !is_finite(c) ||
    !is_finite(x0) ||
    !is_finite(x1) {
    return Err("中介模型參數須有限")
  }
  let dx = x1 - x0
  let direct = c * dx
  let indirect = a * b * dx
  Ok((direct, indirect, direct + indirect))
}

///|
/// 97：配置、度量、截距、嚴格測量恆等性之巢狀檢驗。
/// 配置以使用者提供的指標結構一致布林值表示；此函式只比較模型參數，不進行統計估計或檢定。
pub fn measurement_invariance8(
  config_equal : Bool,
  loading1 : Array[Double],
  loading2 : Array[Double],
  intercept1 : Array[Double],
  intercept2 : Array[Double],
  resid1 : Array[Double],
  resid2 : Array[Double],
  tol : Double,
) -> Result[(Bool, Bool, Bool, Bool), String] {
  let n = loading1.length()
  if n == 0 ||
    loading2.length() != n ||
    intercept1.length() != n ||
    intercept2.length() != n ||
    resid1.length() != n ||
    resid2.length() != n ||
    !is_finite(tol) ||
    tol < 0.0 {
    return Err("測量模型維度或容差無效")
  }
  let mut metric = config_equal
  let mut intercept_equal = true
  let mut resid_equal = true
  for i = 0; i < n; i = i + 1 {
    if !is_finite(loading1[i]) ||
      !is_finite(loading2[i]) ||
      !is_finite(intercept1[i]) ||
      !is_finite(intercept2[i]) ||
      !is_finite(resid1[i]) ||
      !is_finite(resid2[i]) ||
      resid1[i] < 0.0 ||
      resid2[i] < 0.0 {
      return Err("測量參數須有限、殘差變異非負")
    }
    if (loading1[i] - loading2[i]).abs() > tol {
      metric = false
    }
    if (intercept1[i] - intercept2[i]).abs() > tol {
      intercept_equal = false
    }
    if (resid1[i] - resid2[i]).abs() > tol {
      resid_equal = false
    }
  }
  let scalar = metric && intercept_equal
  Ok((config_equal, metric, scalar, scalar && resid_equal))
}

///|
/// 98：已知潛在類別權重與各類中介係數下，計算類別平均效果。
/// 假設介入不改變類別權重；不得把它當作自動識別或混合模型擬合。
pub fn mixture_mediation8(
  weights : Array[Double],
  a : Array[Double],
  b : Array[Double],
  c : Array[Double],
  dx : Double,
) -> Result[(Double, Double, Double), String] {
  let n = weights.length()
  if n == 0 ||
    a.length() != n ||
    b.length() != n ||
    c.length() != n ||
    !is_finite(dx) {
    return Err("混合結構維度無效")
  }
  let mut sum = 0.0
  let mut direct = 0.0
  let mut indirect = 0.0
  for i = 0; i < n; i = i + 1 {
    if !is_finite(weights[i]) ||
      !is_finite(a[i]) ||
      !is_finite(b[i]) ||
      !is_finite(c[i]) ||
      weights[i] < 0.0 {
      return Err("類別權重或係數無效")
    }
    sum = sum + weights[i]
    direct = direct + weights[i] * c[i] * dx
    indirect = indirect + weights[i] * a[i] * b[i] * dx
  }
  if (sum - 1.0).abs() > 1.0e-10 {
    return Err("類別權重之和須為 1")
  }
  Ok((direct, indirect, direct + indirect))
}
