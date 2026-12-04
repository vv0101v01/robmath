///|
/// PCTL 定性結果：0、嚴格介於 0 與 1、1；針對有限 DTMC 的圖支持語義。
#derive(Eq, Debug)
pub(all) enum ProbabilityClass9 {
  ProbabilityZero9
  ProbabilityBetween9
  ProbabilityOne9
}

///|
/// 檢查有限狀態轉移核。由於 Float 近似，每列和容許 1e-12 的誤差，
/// 因此結果是對給定的正邊支持圖和正規化機率的定性結論，不是有理數證明。
pub fn stochastic_rows9(p : @rt.Mat) -> Bool {
  if p.rows <= 0 || p.cols <= 0 {
    return false
  }
  for i = 0; i < p.rows; i = i + 1 {
    let mut sum = 0.0
    for j = 0; j < p.cols; j = j + 1 {
      let v = p.at(i, j)
      if !is_finite(v) || v < 0.0 || v > 1.0 {
        return false
      }
      sum = sum + v
    }
    if !is_finite(sum) || (sum - 1.0).abs() > 1.0e-12 {
      return false
    }
  }
  true
}

///|
/// 方陣馬可夫核檢查，委派共用的列隨機性契約。
pub fn markov_kernel_valid9(p : @rt.Mat) -> Bool {
  p.rows == p.cols && stochastic_rows9(p)
}

///|
/// 對有限 DTMC 的 P[phi1 U phi2] 作定性判定：
/// 先求可經 phi1 到達 phi2 的圖前驅不動點 can；再在非目標狀態上
/// 反向求可到達 ¬can 的 bad。can=false 機率 0；can∧bad 為 (0,1)；否則為 1。
/// 這避免用「近似值接近 1」判定幾乎必然，適用含極慢收斂或極小正機率的鏈。
pub fn pctl_qualitative9(
  p : @rt.Mat,
  phi1 : Array[Bool],
  phi2 : Array[Bool],
) -> Result[Array[ProbabilityClass9], String] {
  let n = p.rows
  if !markov_kernel_valid9(p) || phi1.length() != n || phi2.length() != n {
    return Err("無效馬可夫核或命題維度")
  }
  let (can, _, _) = boolset_lfp(
    Array::make(n, false),
    fn(z) {
      let v = phi2.copy()
      for i = 0; i < n; i = i + 1 {
        if phi1[i] && !v[i] {
          for j = 0; j < n; j = j + 1 {
            if p.at(i, j) > 0.0 && z[j] {
              v[i] = true
              break
            }
          }
        }
      }
      v
    },
    n + 1,
  )
  let initial_bad = Array::make(n, false)
  for i = 0; i < n; i = i + 1 {
    initial_bad[i] = !can[i]
  }
  let (bad, _, _) = boolset_lfp(
    initial_bad,
    fn(z) {
      let v = z.copy()
      for i = 0; i < n; i = i + 1 {
        if phi1[i] && !phi2[i] && !v[i] {
          for j = 0; j < n; j = j + 1 {
            if p.at(i, j) > 0.0 && z[j] {
              v[i] = true
              break
            }
          }
        }
      }
      v
    },
    n + 1,
  )
  let out : Array[ProbabilityClass9] = []
  for i = 0; i < n; i = i + 1 {
    out.push(
      if !can[i] {
        ProbabilityZero9
      } else if bad[i] {
        ProbabilityBetween9
      } else {
        ProbabilityOne9
      },
    )
  }
  Ok(out)
}

///|
/// 構造有限離散分佈的最大耦合矩陣 Γ，對角放 min(pᵢ,qᵢ)，剩餘質量按外積分配。
/// 調用者應將輸入視為已正規化機率；本函式只容忍 1e-12 的浮點總和誤差。
/// 數學上存在 Γ 使 P[X≠Y]=TV(p,q)，浮點結果只作數值核對。
pub fn maximal_coupling9(
  p : Array[Double],
  q : Array[Double],
) -> Result[(@rt.Mat, Double), String] {
  let n = p.length()
  if n == 0 || q.length() != n {
    return Err("耦合分佈維度不一致")
  }
  let mut ps = 0.0
  let mut qs = 0.0
  let mut tv = 0.0
  let mut residual_p = 0.0
  let mut residual_q = 0.0
  for i = 0; i < n; i = i + 1 {
    if !is_finite(p[i]) ||
      !is_finite(q[i]) ||
      p[i] < 0.0 ||
      q[i] < 0.0 ||
      p[i] > 1.0 ||
      q[i] > 1.0 {
      return Err("分佈含非法機率")
    }
    ps = ps + p[i]
    qs = qs + q[i]
    tv = tv + (p[i] - q[i]).abs() / 2.0
    if p[i] > q[i] {
      residual_p = residual_p + p[i] - q[i]
    } else {
      residual_q = residual_q + q[i] - p[i]
    }
  }
  if (ps - 1.0).abs() > 1.0e-12 ||
    (qs - 1.0).abs() > 1.0e-12 ||
    (residual_p - residual_q).abs() > 1.0e-12 {
    return Err("耦合分佈必須歸一")
  }
  let mat = @rt.Mat::zeros(n, n)
  for i = 0; i < n; i = i + 1 {
    mat.set(i, i, if p[i] < q[i] { p[i] } else { q[i] })
    if residual_p > 0.0 {
      let ri = if p[i] > q[i] { p[i] - q[i] } else { 0.0 }
      for j = 0; j < n; j = j + 1 {
        let rj = if q[j] > p[j] { q[j] - p[j] } else { 0.0 }
        mat.set(i, j, mat.at(i, j) + ri / residual_p * rj)
      }
    }
  }
  Ok((mat, tv))
}

///|
/// Lovász 局部引理的非對稱條件數值檢查器。neighbors 必須為對稱、無自迴圈的依賴圖；
/// 呼叫者另須證明它確實是事件的依賴圖、prob 為事件機率上界。
/// 通過表示充分條件 pᵢ≤xᵢ∏_{j∈Γ(i)}(1−xⱼ)，浮點誤差未經向外取整。
pub fn local_lemma_check9(
  prob : Array[Double],
  x : Array[Double],
  neighbors : Array[Array[Bool]],
) -> Result[Bool, String] {
  let n = prob.length()
  if n == 0 || x.length() != n || neighbors.length() != n {
    return Err("LLL 資料維度錯誤")
  }
  for row in neighbors {
    if row.length() != n {
      return Err("依賴圖維度錯誤")
    }
  }
  for i = 0; i < n; i = i + 1 {
    if !is_finite(prob[i]) ||
      !is_finite(x[i]) ||
      prob[i] < 0.0 ||
      prob[i] > 1.0 ||
      x[i] < 0.0 ||
      x[i] >= 1.0 ||
      neighbors[i][i] {
      return Err("LLL 輸入不合法")
    }
    for j = 0; j < n; j = j + 1 {
      if neighbors[i][j] != neighbors[j][i] {
        return Err("依賴圖須無向")
      }
    }
  }
  for i = 0; i < n; i = i + 1 {
    let mut bound = x[i]
    for j = 0; j < n; j = j + 1 {
      if neighbors[i][j] {
        bound = bound * (1.0 - x[j])
      }
    }
    if prob[i] > bound {
      return Ok(false)
    }
  }
  Ok(true)
}
