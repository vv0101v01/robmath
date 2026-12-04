///|
/// 有限字母表、固定 critic 的 InfoNCE 精確期望（以浮點枚舉全部負樣本序列）。
/// 每個正對 (x,y₀) 由 joint 取樣，k−1 個負例獨立由 P_Y 取樣；單位 bits。
/// 不宣稱神經網路訓練，計算量為 O(nx·ny^k·k)，超出 max_sequences 拒絕。
pub fn infonce_exact9(
  j : @rt.JointDist,
  critic : @rt.Mat,
  k : Int32,
  max_sequences : Int32,
) -> Result[Double, String] {
  if j.nx <= 0 ||
    j.ny <= 0 ||
    j.nx > 1000000 / j.ny ||
    j.probs.length() != j.nx * j.ny ||
    critic.rows != j.nx ||
    critic.cols != j.ny ||
    k < 2 ||
    k > 32 ||
    max_sequences <= 0 {
    return Err("InfoNCE 維度或預算無效")
  }
  let mut sum = 0.0
  for p in j.probs {
    if !is_finite(p) || p < 0.0 {
      return Err("聯合機率無效")
    }
    sum = sum + p
  }
  if !is_finite(sum) || (sum - 1.0).abs() > 1.0e-12 {
    return Err("聯合機率未歸一")
  }
  for x = 0; x < j.nx; x = x + 1 {
    for y = 0; y < j.ny; y = y + 1 {
      if !is_finite(critic.at(x, y)) {
        return Err("critic 須為有限值")
      }
    }
  }
  let mut sequences = 1
  for _i = 1; _i < k; _i = _i + 1 {
    if sequences > max_sequences / j.ny {
      return Err("負樣本組合超過預算")
    }
    sequences = sequences * j.ny
  }
  let py = @rt.joint_marginal_y(j).probs
  let mut acc = 0.0
  for x = 0; x < j.nx; x = x + 1 {
    for y0 = 0; y0 < j.ny; y0 = y0 + 1 {
      let pxy = j.probs[x * j.ny + y0]
      if pxy > 0.0 {
        let t0 = critic.at(x, y0)
        for idx = 0; idx < sequences; idx = idx + 1 {
          let ys : Array[Int32] = []
          let mut code = idx
          let mut weight = pxy
          let mut tmax = t0
          for _r = 1; _r < k; _r = _r + 1 {
            let y = code % j.ny
            code = code / j.ny
            ys.push(y)
            weight = weight * py[y]
            if critic.at(x, y) > tmax {
              tmax = critic.at(x, y)
            }
          }
          if weight > 0.0 {
            let mut denom = @math.exp(t0 - tmax)
            for y in ys {
              denom = denom + @math.exp(critic.at(x, y) - tmax)
            }
            let value = @math.ln(k.to_double()) + t0 - tmax - @math.ln(denom)
            acc = acc + weight * value
          }
        }
      }
    }
  }
  if !is_finite(acc) {
    return Err("浮點計算溢出")
  }
  Ok(acc / @math.ln(2.0))
}
