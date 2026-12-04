///|
/// 91：若 f、g 在所指定域分別具有常數 Lf、Lg 且 f 的值域位於 g 的域，則 g∘f 常數至多 Lg·Lf。
/// 函式只運算給定界，不驗證假設。
pub fn lipschitz_compose8(lf : Double, lg : Double) -> Result[Double, String] {
  if !is_finite(lf) || !is_finite(lg) || lf < 0.0 || lg < 0.0 {
    return Err("常數必須有限且非負")
  }
  let product = lf * lg
  if !is_finite(product) {
    return Err("複合常數溢出")
  }
  Ok(product)
}

///|
/// 92：檢查一組有限樣本的 Hölder 成對不等式；通過不代表全域證明。
pub fn holder_samples8(
  xs : Array[Double],
  ys : Array[Double],
  alpha : Double,
  c : Double,
  tol : Double,
) -> Result[Bool, String] {
  if xs.length() == 0 ||
    xs.length() != ys.length() ||
    !is_finite(alpha) ||
    !is_finite(c) ||
    !is_finite(tol) ||
    alpha <= 0.0 ||
    alpha > 1.0 ||
    c < 0.0 ||
    tol < 0.0 {
    return Err("Hölder 參數或樣本無效")
  }
  for i = 0; i < xs.length(); i = i + 1 {
    if !is_finite(xs[i]) || !is_finite(ys[i]) {
      return Err("樣本須有限")
    }
    for j = 0; j < i; j = j + 1 {
      let d = (xs[i] - xs[j]).abs()
      let power = if d == 0.0 { 0.0 } else { @math.exp(alpha * @math.ln(d)) }
      if (ys[i] - ys[j]).abs() > c * power + tol {
        return Ok(false)
      }
    }
  }
  Ok(true)
}

///|
/// 102：L-Lipschitz 梯度下的下降引理上界 f(x)+∇f(x)·(y−x)+L/2‖y−x‖²。
pub fn smooth_descent_upper8(
  fx : Double,
  grad : Array[Double],
  x : Array[Double],
  y : Array[Double],
  l : Double,
) -> Result[Double, String] {
  if l < 0.0 ||
    !is_finite(l) ||
    !is_finite(fx) ||
    x.length() == 0 ||
    x.length() != y.length() ||
    grad.length() != x.length() {
    return Err("下降引理參數無效")
  }
  let mut linear = 0.0
  let mut norm2 = 0.0
  for i = 0; i < x.length(); i = i + 1 {
    if !is_finite(x[i]) || !is_finite(y[i]) || !is_finite(grad[i]) {
      return Err("向量須有限")
    }
    let d = y[i] - x[i]
    linear = linear + grad[i] * d
    norm2 = norm2 + d * d
  }
  Ok(fx + linear + 0.5 * l * norm2)
}
