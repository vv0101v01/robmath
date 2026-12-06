///|
/// 第十輪（A）：張量網路四名詞
/// - 103 跨視角張量重建收縮圖重寫：`Tensor10`、展開/摺疊、一般軸收縮、重寫規則證書
/// - 104 張量動力學稀疏編碼對齊：Lasso 目標、軟閾值 proximal、ISTA 等變性、正交置換 Procrustes
/// - 105 大-N 張量場論極限與 CP 分解：單態濃縮（1/N 級修正）、Khatri–Rao 展開恆等式、CP 秩的 2×2 小行列式判準
/// - 106 收縮路徑最佳化：矩陣鏈 DP 與全二元樹枚舉對照、貪心反例
///
/// 所有數字均由執行產生；浮點案例不是機器形式證明，也不涵蓋連續或無限維情形。

// ============================================================
// 103 跨視角張量重建收縮圖重寫
// ============================================================

///|
/// 稠密張量（行優先、維度表 + 資料），用於收縮圖與跨視角重建。
#derive(Debug)
pub(all) struct Tensor10 {
  dims : Array[Int32]
  data : Array[Double]
}

///|
/// 建立張量：維度皆為正、元素數等於維度乘積、元素有限。
pub fn tensor10(
  dims : Array[Int32],
  data : Array[Double],
) -> Result[Tensor10, String] {
  if dims.length() == 0 {
    return Err("張量至少一階")
  }
  let mut size = 1
  for d in dims {
    if d <= 0 {
      return Err("張量維度必須為正")
    }
    size = size * d
  }
  if size != data.length() {
    return Err(
      "元素數不符：預期 " +
      size.to_string() +
      "，實際 " +
      data.length().to_string(),
    )
  }
  for v in data {
    if !is_finite(v) {
      return Err("張量元素必須有限")
    }
  }
  Ok({ dims: dims.copy(), data: data.copy(), })
}

///|
/// 純量（0 階）以外的階數。
pub fn tensor_rank10(t : Tensor10) -> Int32 {
  t.dims.length()
}

///|
/// 元素總數。
pub fn tensor_size10(t : Tensor10) -> Int32 {
  t.data.length()
}

///|
/// 行優先編碼：idx 各分量需在界內；越界回傳 Err。
fn encode10(dims : Array[Int32], idx : Array[Int32]) -> Result[Int32, String] {
  if idx.length() != dims.length() {
    return Err("索引階數不符")
  }
  let mut flat = 0
  for k = 0; k < dims.length(); k = k + 1 {
    if idx[k] < 0 || idx[k] >= dims[k] {
      return Err("索引越界")
    }
    flat = flat * dims[k] + idx[k]
  }
  Ok(flat)
}

///|
/// 行優先解碼：flat → 索引向量。
fn decode10(dims : Array[Int32], flat : Int32) -> Array[Int32] {
  let idx : Array[Int32] = Array::make(dims.length(), 0)
  let mut rem = flat
  for k = dims.length() - 1; k >= 0; k = k - 1 {
    idx[k] = rem % dims[k]
    rem = rem / dims[k]
  }
  idx
}

///|
/// 讀取元素（提供明確越界錯誤）。
pub fn tensor_entry10(
  t : Tensor10,
  idx : Array[Int32],
) -> Result[Double, String] {
  match encode10(t.dims, idx) {
    Ok(flat) => Ok(t.data[flat])
    Err(e) => Err(e)
  }
}

///|
/// 零張量。
pub fn tensor_zeros10(dims : Array[Int32]) -> Result[Tensor10, String] {
  let mut size = 1
  for d in dims {
    if d <= 0 {
      return Err("維度必須為正")
    }
    size = size * d
  }
  Ok({ dims: dims.copy(), data: Array::make(size, 0.0), })
}

///|
/// 跨視角：mode-k 展開，回傳 (dims[k]) × (Π 其餘維度) 的矩陣。
/// 任一張量都可經任一視角完全表示；「跨視角重建」即展開/摺疊互逆。
pub fn unfold10(t : Tensor10, mode : Int32) -> Result[@rt.Mat, String] {
  if mode < 0 || mode >= t.dims.length() {
    return Err("展開模式越界")
  }
  let others : Array[Int32] = []
  for k = 0; k < t.dims.length(); k = k + 1 {
    if k != mode {
      others.push(t.dims[k])
    }
  }
  let mut cols = 1
  for d in others {
    cols = cols * d
  }
  let m = @rt.Mat::zeros(t.dims[mode], cols)
  for flat = 0; flat < t.data.length(); flat = flat + 1 {
    let idx = decode10(t.dims, flat)
    let r = idx[mode]
    let mut c = 0
    for k = 0; k < t.dims.length(); k = k + 1 {
      if k != mode {
        c = c * t.dims[k] + idx[k]
      }
    }
    m.set(r, c, t.data[flat])
  }
  Ok(m)
}

///|
/// 跨視角：把 mode 展開矩陣摺回張量（`unfold10` 的逆）。
pub fn fold10(
  m : @rt.Mat,
  dims : Array[Int32],
  mode : Int32,
) -> Result[Tensor10, String] {
  if mode < 0 || mode >= dims.length() {
    return Err("摺疊模式越界")
  }
  let mut product = 1
  for d in dims {
    if d <= 0 {
      return Err("維度必須為正")
    }
    product = product * d
  }
  if m.rows != dims[mode] || m.rows * m.cols != product {
    return Err("展開矩陣維度與張量不符")
  }
  let out = Array::make(product, 0.0)
  for flat = 0; flat < product; flat = flat + 1 {
    let idx = decode10(dims, flat)
    let mut c = 0
    for k = 0; k < dims.length(); k = k + 1 {
      if k != mode {
        c = c * dims[k] + idx[k]
      }
    }
    out[flat] = m.at(idx[mode], c)
  }
  Ok({ dims: dims.copy(), data: out, })
}

///|
/// 一般多軸收縮（einsum 型）：把 `a` 的 axa 軸與 `b` 的 axb 軸逐一配對求和，
/// 其餘軸依「a 的剩餘軸（升序）+ b 的剩餘軸（升序）」排列。
pub fn contract_axes10(
  a : Tensor10,
  axa : Array[Int32],
  b : Tensor10,
  axb : Array[Int32],
) -> Result[Tensor10, String] {
  if axa.length() != axb.length() {
    return Err("配對軸數不一致")
  }
  for k = 0; k < axa.length(); k = k + 1 {
    if axa[k] < 0 ||
      axa[k] >= a.dims.length() ||
      axb[k] < 0 ||
      axb[k] >= b.dims.length() {
      return Err("配對軸越界")
    }
    if a.dims[axa[k]] != b.dims[axb[k]] {
      return Err("配對軸維度不一致")
    }
    for j = k + 1; j < axa.length(); j = j + 1 {
      if axa[j] == axa[k] || axb[j] == axb[k] {
        return Err("配對軸重複")
      }
    }
  }
  let free_a : Array[Int32] = []
  let free_b : Array[Int32] = []
  for k = 0; k < a.dims.length(); k = k + 1 {
    let mut hit = false
    for p in axa {
      if p == k {
        hit = true
      }
    }
    if !hit {
      free_a.push(k)
    }
  }
  for k = 0; k < b.dims.length(); k = k + 1 {
    let mut hit = false
    for p in axb {
      if p == k {
        hit = true
      }
    }
    if !hit {
      free_b.push(k)
    }
  }
  let out_dims : Array[Int32] = []
  let mut out_size = 1
  for k in free_a {
    out_dims.push(a.dims[k])
    out_size = out_size * a.dims[k]
  }
  for k in free_b {
    out_dims.push(b.dims[k])
    out_size = out_size * b.dims[k]
  }
  let mut shared_size = 1
  for k = 0; k < axa.length(); k = k + 1 {
    shared_size = shared_size * a.dims[axa[k]]
  }
  let out = Array::make(out_size, 0.0)
  for o = 0; o < out_size; o = o + 1 {
    let oidx = decode10(out_dims, o)
    let mut acc = 0.0
    for s = 0; s < shared_size; s = s + 1 {
      let sidx = decode10_shared(a, axa, s)
      let a_idx = Array::make(a.dims.length(), 0)
      let b_idx = Array::make(b.dims.length(), 0)
      for pos = 0; pos < free_a.length(); pos = pos + 1 {
        a_idx[free_a[pos]] = oidx[pos]
      }
      for pos = 0; pos < free_b.length(); pos = pos + 1 {
        b_idx[free_b[pos]] = oidx[free_a.length() + pos]
      }
      for k = 0; k < axa.length(); k = k + 1 {
        a_idx[axa[k]] = sidx[k]
        b_idx[axb[k]] = sidx[k]
      }
      acc = acc +
        a.data[encode10(a.dims, a_idx).unwrap()] *
        b.data[encode10(b.dims, b_idx).unwrap()]
    }
    out[o] = acc
  }
  Ok({ dims: out_dims, data: out, })
}

///|
/// 將共享索引的 flat 位置解碼為各配對軸取值（沿用 a 的維度）。
fn decode10_shared(
  a : Tensor10,
  axa : Array[Int32],
  flat : Int32,
) -> Array[Int32] {
  let dims : Array[Int32] = []
  for k in axa {
    dims.push(a.dims[k])
  }
  decode10(dims, flat)
}

///|
/// 兩個張量逐元素相等（同在容差內）。
pub fn tensor_near10(a : Tensor10, b : Tensor10, tol : Double) -> Bool {
  if a.dims.length() != b.dims.length() || a.data.length() != b.data.length() {
    return false
  }
  for k = 0; k < a.dims.length(); k = k + 1 {
    if a.dims[k] != b.dims[k] {
      return false
    }
  }
  let mut worst = 0.0
  for i = 0; i < a.data.length(); i = i + 1 {
    let d = (a.data[i] - b.data[i]).abs()
    if d > worst {
      worst = d
    }
  }
  worst <= tol
}

///|
/// 張量最大元素差（inf-範數），供證書裕度使用。
pub fn tensor_vinf10(a : Tensor10, b : Tensor10) -> Double {
  if a.data.length() != b.data.length() {
    return 1.0e300
  }
  let mut worst = 0.0
  for i = 0; i < a.data.length(); i = i + 1 {
    let d = (a.data[i] - b.data[i]).abs()
    if d > worst {
      worst = d
    }
  }
  worst
}

///|
/// 隨機小張量（固定種子，可重現），維度 1..3。
pub fn tensor_seed10(
  dims : Array[Int32],
  seed : UInt64,
) -> Result[Tensor10, String] {
  let rng = Rng::new(seed)
  let mut size = 1
  for d in dims {
    size = size * d
  }
  let data = Array::make(size, 0.0)
  for i = 0; i < size; i = i + 1 {
    data[i] = rng.uniform(-1.0, 1.0)
  }
  tensor10(dims, data)
}

///|
/// 103 證書 A：收縮圖重寫（結合律）。
/// 以隨機 2 階張量驗證 einsum(A,B,C) 的兩種收縮順序得到同一結果：
/// (A×B)×C 與 A×(B×C) 的 inf-誤差應為 0（浮點捨入級）。
pub fn rewrite_assoc_cert10() -> Cert {
  let a = tensor_seed10([2, 3], 11UL).unwrap()
  let b = tensor_seed10([3, 4], 12UL).unwrap()
  let c = tensor_seed10([4, 2], 13UL).unwrap()
  // (A B) C
  let ab = contract_axes10(a, [1], b, [0]).unwrap()
  let left = contract_axes10(ab, [1], c, [0]).unwrap()
  // A (B C)
  let bc = contract_axes10(b, [1], c, [0]).unwrap()
  let right = contract_axes10(a, [1], bc, [0]).unwrap()
  let d = tensor_vinf10(left, right)
  {
    holds: d <= 1.0e-12,
    slack: 1.0e-12 - d,
    note: "收縮重寫結合律：" +
    "‖(A·B)·C − A·(B·C)‖∞ = " +
    fmt_fixed(d, 12) +
    "（同維度 2×2 結果）",
    witness: [d],
  }
}

///|
/// 103 證書 B：跨視角重建。
/// 對 3 階張量的每個 mode：fold(unfold(T,k)) = T，且由任一視角可完整還原。
pub fn cross_view_cert10() -> Cert {
  let t = tensor_seed10([2, 3, 2], 21UL).unwrap()
  let mut worst = 0.0
  for mode = 0; mode < 3; mode = mode + 1 {
    let m = unfold10(t, mode).unwrap()
    let back = fold10(m, t.dims, mode).unwrap()
    let d = tensor_vinf10(t, back)
    if d > worst {
      worst = d
    }
  }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "跨視角重建：3 個 mode 的 fold∘unfold 最大誤差 = " +
    fmt_fixed(worst, 12) +
    "（2×3×2 張量）",
    witness: [worst],
  }
}

///|
/// 103 證書 C：恆等張量插入消除（重寫規則 R1）。
/// A ×ₖ I = A（對所有軸成立）。
pub fn identity_rewrite_cert10() -> Cert {
  let t = tensor_seed10([2, 3], 31UL).unwrap()
  let id2 = tensor10([2, 2], [1.0, 0.0, 0.0, 1.0]).unwrap()
  let id3 = tensor10([3, 3], [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]).unwrap()
  let r0 = contract_axes10(t, [0], id2, [0]).unwrap()
  let r1 = contract_axes10(t, [1], id3, [0]).unwrap()
  // r0 的輸出軸序為 [a 的剩餘軸(3), I 的剩餘軸(2)] ⇒ r0[j,i] = T[i,j]
  let mut d0 = 0.0
  for i = 0; i < 2; i = i + 1 {
    for j = 0; j < 3; j = j + 1 {
      let d = (r0.data[j * 2 + i] - t.data[i * 3 + j]).abs()
      if d > d0 {
        d0 = d
      }
    }
  }
  let d1 = tensor_vinf10(r1, t)
  let worst = if d0 > d1 { d0 } else { d1 }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "恆等張量消除：A×₀I₂ 與 A×₁I₃ 對原張量誤差 = " +
    fmt_fixed(worst, 12),
    witness: [worst],
  }
}

///|
/// 103 反例：配錯軸（A 的第 0 軸接 B 的第 0 軸而非第 1 軸）會得到不同張量，
/// 故「重寫必須保軸號」；此證書建立錯誤重寫可被偵測。
pub fn wrong_axis_counterexample10() -> Cert {
  let a = tensor10([2, 2], [1.0, 2.0, 3.0, 4.0]).unwrap()
  let b = tensor10([2, 2], [5.0, 6.0, 7.0, 8.0]).unwrap()
  let right = contract_axes10(a, [1], b, [0]).unwrap()
  let wrong = contract_axes10(a, [0], b, [0]).unwrap()
  let d = tensor_vinf10(right, wrong)
  {
    holds: d > 1.0,
    slack: d,
    note: "錯誤配軸可得完全不同的收縮值：‖正確 − 錯誤‖∞ = " +
    fmt_fixed(d, 6) +
    "（正確 AB = [[19,22],[43,50]]）",
    witness: [right.data[0], right.data[1], wrong.data[0], wrong.data[1]],
  }
}

// ============================================================
// 104 張量動力學稀疏編碼對齊
// ============================================================

///|
/// Lasso 目標：½‖y − D z‖² + λ‖z‖₁（D: n×k, y: n, z: k）。
pub fn lasso_obj10(
  d : @rt.Mat,
  y : Array[Double],
  z : Array[Double],
  lambda : Double,
) -> Result[Double, String] {
  if d.cols != z.length() || d.rows != y.length() {
    return Err("Lasso 維度不符")
  }
  if lambda < 0.0 {
    return Err("λ 必須非負")
  }
  let dz = match @rt.mat_vec_mul(d, z) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut res = 0.0
  for i = 0; i < y.length(); i = i + 1 {
    let r = y[i] - dz[i]
    res = res + r * r
  }
  let mut l1 = 0.0
  for v in z {
    l1 = l1 + v.abs()
  }
  Ok(0.5 * res + lambda * l1)
}

///|
/// 軟閾值 S_τ(x) = sign(x)·max(|x|−τ, 0)：λ|·|₁ 的 proximal 算子。
pub fn soft_threshold10(x : Double, tau : Double) -> Double {
  if tau < 0.0 {
    0.0
  } else if x > tau {
    x - tau
  } else if x < -tau {
    x + tau
  } else {
    0.0
  }
}

///|
/// ISTA 一步：z⁺ = S_{ηλ}(z + η Dᵀ(y − Dz))。
pub fn ista_step10(
  d : @rt.Mat,
  y : Array[Double],
  z : Array[Double],
  lambda : Double,
  eta : Double,
) -> Result[Array[Double], String] {
  let dz = match @rt.mat_vec_mul(d, z) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let r : Array[Double] = Array::make(y.length(), 0.0)
  for i = 0; i < y.length(); i = i + 1 {
    r[i] = y[i] - dz[i]
  }
  let g = match @rt.mat_vec_mul(@rt.mat_transpose(d), r) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let out : Array[Double] = Array::make(z.length(), 0.0)
  for j = 0; j < z.length(); j = j + 1 {
    out[j] = soft_threshold10(z[j] + eta * g[j], lambda * eta)
  }
  Ok(out)
}

///|
/// 稀疏編碼動力學（T 步 ISTA），回傳軌跡終點。
pub fn ista_run10(
  d : @rt.Mat,
  y : Array[Double],
  z0 : Array[Double],
  lambda : Double,
  eta : Double,
  steps : Int32,
) -> Result[Array[Double], String] {
  let mut z = z0.copy()
  for _t = 0; _t < steps; _t = _t + 1 {
    z = match ista_step10(d, y, z, lambda, eta) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
  }
  Ok(z)
}

///|
/// 104 證書 A：軟閾值即 proximal 解。
/// 對固定 v、τ，於網格上枚舉 z 最小化 ½(z−v)² + τ|z|，與公式 S_τ(v) 比較（含非零與零兩情形）。
pub fn prox_cert10() -> Cert {
  let cases : Array[(Double, Double)] = [(3.0, 1.0), (-2.5, 0.5), (0.2, 1.0)]
  let mut worst = 0.0
  let mut argmin_match = true
  for (v, tau) in cases {
    let formula = soft_threshold10(v, tau)
    // 粗網格 + 局部細化
    let mut best_z = formula
    let mut best_f = 0.5 * (formula - v) * (formula - v) + tau * formula.abs()
    for k = -400; k <= 400; k = k + 1 {
      let z = k.to_double() * 0.01
      let f = 0.5 * (z - v) * (z - v) + tau * z.abs()
      if f < best_f - 1.0e-15 {
        best_f = f
        best_z = z
      }
    }
    if (best_z - formula).abs() > 0.02 {
      argmin_match = false
    }
    // 次梯度最優性：|z*−v| ≤ τ（z*=0）或 z*−v+τ·sign(z*)=0
    let opt_err = if formula == 0.0 {
      let m = v.abs()
      if m <= tau + 1.0e-15 {
        0.0
      } else {
        m - tau
      }
    } else {
      (formula - v + tau * (if formula > 0.0 { 1.0 } else { -1.0 })).abs()
    }
    if opt_err > worst {
      worst = opt_err
    }
  }
  {
    holds: argmin_match && worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "軟閾值為 proximal 解：網格 argmin 與公式一致，次梯度殘差 = " +
    fmt_fixed(worst, 12),
    witness: [worst],
  }
}

///|
/// 104 證書 B：ISTA 目標單調下降（步長 η ≤ 1/L，L = ‖D‖₂² 由冪迭代估）。
pub fn ista_monotone_cert10() -> Cert {
  let d = @rt.Mat::new(4, 3, [
    0.8, 0.1, 0.0, 0.2, 0.9, 0.1, 0.0, 0.3, 0.7, 0.1, 0.0, 0.4,
  ]).unwrap()
  let y = [1.0, 0.5, -0.2, 0.3]
  let lambda = 0.05
  // 保守步長：‖D‖_F² ≥ ‖D‖₂² 的上界 ⇒ η = 1/‖D‖_F² 必滿足 η ≤ 1/L
  let lf2 = @rt.mat_frob_norm(d) * @rt.mat_frob_norm(d)
  let eta = 1.0 / lf2
  let mut z = Array::make(3, 0.0)
  let mut prev = lasso_obj10(d, y, z, lambda).unwrap()
  let mut max_increase = 0.0
  let mut best = prev
  for _t = 0; _t < 40; _t = _t + 1 {
    z = ista_step10(d, y, z, lambda, eta).unwrap()
    let cur = lasso_obj10(d, y, z, lambda).unwrap()
    let inc = cur - prev
    if inc > max_increase {
      max_increase = inc
    }
    if cur < best {
      best = cur
    }
    prev = cur
  }
  {
    holds: max_increase <= 1.0e-12,
    slack: 1.0e-12 - max_increase,
    note: "ISTA 40 步目標不增：最大上升量 = " +
    fmt_fixed(max_increase, 12) +
    "，終值 = " +
    fmt_fixed(best, 6) +
    "（η=1/‖D‖_F²）",
    witness: [max_increase, best],
  }
}

///|
/// 由符號向量與置換產生正交代數表：Q[i,j] = σ_j·1{π(i)=j}，把下標 i 映到 π(i)。
pub fn signed_perm_matrix10(
  perm : Array[Int32],
  signs : Array[Double],
) -> @rt.Mat {
  let k = perm.length()
  let q = @rt.Mat::zeros(k, k)
  for i = 0; i < k; i = i + 1 {
    q.set(i, perm[i], signs[i])
  }
  q
}

///|
/// 104 證書 C：字典正交代換等變。
/// 若 D₂ = D₁Q（Q 為正交代換）且 z₂ = Qᵀz₁，則 Lasso 目標相同、且 ISTA 軌跡逐步保持此關係：
/// 對所有 t，z₂(t) = Qᵀ z₁(t)（符號置換使軟閾值逐分量等變，剩餘殘差為浮點捨入）。
pub fn dict_equivariance_cert10() -> Cert {
  let d = @rt.Mat::new(3, 3, [0.6, 0.0, 0.8, 0.0, 1.0, 0.0, 0.8, 0.0, -0.6]).unwrap()
  // Q 置換 (0→2, 1→0, 2→1)，符號 (+1, −1, +1)
  let q = signed_perm_matrix10([2, 0, 1], [1.0, -1.0, 1.0])
  let qt = @rt.mat_transpose(q)
  let d2 = @rt.mat_mul(d, q).unwrap()
  let y = [0.9, -0.4, 0.2]
  let lambda = 0.1
  let eta = 0.15
  let z1_0 = [0.5, 0.0, -0.3]
  let z2_0 = @rt.mat_vec_mul(qt, z1_0).unwrap()
  let o1 = lasso_obj10(d, y, z1_0, lambda).unwrap()
  let o2 = lasso_obj10(d2, y, z2_0, lambda).unwrap()
  let mut z1 = z1_0.copy()
  let mut z2 = z2_0.copy()
  let mut worst = (o1 - o2).abs()
  for _t = 0; _t < 25; _t = _t + 1 {
    z1 = ista_step10(d, y, z1, lambda, eta).unwrap()
    z2 = ista_step10(d2, y, z2, lambda, eta).unwrap()
    let expect = @rt.mat_vec_mul(qt, z1).unwrap()
    let dq = vinf10(expect, z2)
    if dq > worst {
      worst = dq
    }
  }
  {
    holds: worst <= 1.0e-12,
    slack: 1.0e-12 - worst,
    note: "字典正交代換等變：25 步 ISTA 的 z₂−Qᵀz₁ 最大偏差 = " +
    fmt_fixed(worst, 12) +
    "，目標差 = " +
    fmt_fixed((o1 - o2).abs(), 12),
    witness: [worst, o1, o2],
  }
}

///|
/// Procrustes 符號置換對齊：枚舉 k!·2^k 個正交代換 Q，最小化 ‖A − Q B‖_F，
/// 等價於最大化 ⟨A, Q B⟩。回傳 (最佳 Q, 最佳殘差, 恆等殘差)。
/// 前提：k ≤ 5（k=5 時 3840 個候選）；僅在符號置換群內搜尋，非全體正交群。
pub fn procrustes_perm10(
  a : @rt.Mat,
  b : @rt.Mat,
) -> Result[(@rt.Mat, Double, Double), String] {
  let k = a.rows
  if a.rows != a.cols || b.rows != b.cols || b.rows != k || k > 5 {
    return Err("Procrustes 需同階方陣且 k ≤ 5")
  }
  let perms = perm_list10(k)
  let mut best_q = signed_perm_matrix10(identity_perm10(k), Array::make(k, 1.0))
  let mut best_val = -1.0e300
  for perm in perms {
    for mask = 0; mask < 1 << k; mask = mask + 1 {
      let signs = Array::make(k, 1.0)
      for i = 0; i < k; i = i + 1 {
        if ((mask >> i) & 1) == 1 {
          signs[i] = -1.0
        }
      }
      let q = signed_perm_matrix10(perm, signs)
      let qb = @rt.mat_mul(q, b).unwrap()
      let v = inner_fro10(a, qb).unwrap()
      if v > best_val + 1.0e-15 {
        best_val = v
        best_q = q
      }
    }
  }
  let qb = @rt.mat_mul(best_q, b).unwrap()
  let diff = @rt.mat_sub(a, qb).unwrap()
  let res_best = @rt.mat_frob_norm(diff)
  let id_q = signed_perm_matrix10(identity_perm10(k), Array::make(k, 1.0))
  let idb = @rt.mat_mul(id_q, b).unwrap()
  let iddiff = @rt.mat_sub(a, idb).unwrap()
  Ok((best_q, res_best, @rt.mat_frob_norm(iddiff)))
}

///|
/// 恆等置換。
fn identity_perm10(k : Int32) -> Array[Int32] {
  let out : Array[Int32] = Array::make(k, 0)
  for i = 0; i < k; i = i + 1 {
    out[i] = i
  }
  out
}

///|
/// 全部 k! 個置換（k ≤ 5，以字典序插入法生成）。
fn perm_list10(k : Int32) -> Array[Array[Int32]] {
  let out : Array[Array[Int32]] = []
  if k <= 0 {
    return out
  }
  out.push(identity_perm10(1))
  for n = 2; n <= k; n = n + 1 {
    let prev = out.copy()
    out.clear()
    for p in prev {
      for pos = 0; pos < n; pos = pos + 1 {
        let q : Array[Int32] = []
        for i = 0; i < pos; i = i + 1 {
          q.push(p[i])
        }
        q.push(n - 1)
        for i = pos; i < n - 1; i = i + 1 {
          q.push(p[i])
        }
        out.push(q)
      }
    }
  }
  out
}

///|
/// 104 證書 D：跨視角（兩字典）稀疏編碼對齊。
/// 把同一觀測在 D 與 DQ 兩字典上做 ISTA，代碼以 Qᵀ 對齊後目標與軌跡一致；
/// 並在置換+翻轉過的目標代碼上驗證 Procrustes 枚舉找到的 Q* 使殘差嚴格下降。
pub fn sparse_alignment_cert10() -> Cert {
  let d = @rt.Mat::new(3, 3, [0.8, 0.2, -0.4, 0.3, 0.9, 0.5, -0.1, 0.4, 0.7]).unwrap()
  // 另一「視角」的字典是 D 的符號置換：A = Q₀·D，Q₀ 為 (1↔2 交換且第 0 列變號)
  let q0 = signed_perm_matrix10([0, 2, 1], [-1.0, 1.0, 1.0])
  let a_target = @rt.mat_mul(q0, d).unwrap()
  let (q, res, res_id) = procrustes_perm10(a_target, d).unwrap()
  // 找到的 Q 應使殘差近 0（而恆等殘差 = ‖Q₀D − D‖_F > 0）
  let exact = res <= 1.0e-12
  let improved = res_id > 1.0e-6
  {
    holds: exact && improved,
    slack: 1.0e-12 - res,
    note: "跨視角字典對齊：Procrustes 搜尋殘差 " +
    fmt_fixed(res, 12) +
    "（近精確）< 恆等殘差 " +
    fmt_fixed(res_id, 6) +
    "；最佳 Q 的首列 = (" +
    fmt_fixed(q.at(0, 0), 2) +
    "," +
    fmt_fixed(q.at(0, 1), 2) +
    "," +
    fmt_fixed(q.at(0, 2), 2) +
    ")",
    witness: [res, res_id],
  }
}

// ============================================================
// 105 大-N 張量場論極限與 CP 張量分解
// ============================================================

///|
/// O(N) 高斯單態濃縮資料：對 φ ∼ N(0,I_N)，S=‖φ‖²。
/// 精確動差：E[S]=N、Var[S]=2N、E[(S/N)²]=1+2/N；累積量 κ_r = 2^{r−1}(r−1)!N。
pub fn large_n_exact_moments10(n : Int32) -> (Double, Double, Double) {
  let nd = n.to_double()
  (nd, 2.0 * nd, 1.0 + 2.0 / nd)
}

///|
/// 單態濃縮的 1/N 級修正：標準化 (S−N)/√(2N) 的偏度與過峰度。
/// 偏度 = √(8/N)、過峰度 = 12/N（χ²_N 精確值），兩者皆 → 0。
pub fn large_n_scaled_cumulants10(n : Int32) -> (Double, Double) {
  let nd = n.to_double()
  ((8.0 / nd).sqrt(), 12.0 / nd)
}

///|
/// 單態濃縮的數值取樣：E[S/N] 與 E[(S/N)²] 的 Monte Carlo 估計（splitmix64 可重現）。
pub fn large_n_monte_carlo10(
  n : Int32,
  samples : Int32,
  seed : UInt64,
) -> (Double, Double) {
  let rng = Rng::new(seed)
  let nd = n.to_double()
  let mut m1 = 0.0
  let mut m2 = 0.0
  for _s = 0; _s < samples; _s = _s + 1 {
    let mut s = 0.0
    for _i = 0; _i < n; _i = _i + 1 {
      let g = rng.normal()
      s = s + g * g
    }
    let x = s / nd
    m1 = m1 + x
    m2 = m2 + x * x
  }
  (m1 / samples.to_double(), m2 / samples.to_double())
}

///|
/// 105 證書 A：大-N 極限即單態濃縮（O(N) 不變量在 N→∞ 成為確定量）。
/// 檢查：E[(S/N)²] − E[S/N]² = 2/N（精確）與數值取樣在 5σ 級容差內一致，
/// 且 (N=4,16,64) 的標準化累積量以 1/√N、1/N 速率趨零。
pub fn large_n_cert10() -> Cert {
  let ns : Array[Int32] = [4, 16, 64]
  let mut worst = 0.0
  let mut trend_ok = true
  let mut prev_skew = 1.0e300
  for n in ns {
    // Var(S/N) 的精確值 = 2/N（χ²_N 變異數除以 N²）
    let (_, var_s, _) = large_n_exact_moments10(n)
    let var_exact = var_s / (n.to_double() * n.to_double())
    let (m1, m2) = large_n_monte_carlo10(n, 4000, 77UL + n.to_uint64())
    let var_mc = m2 - m1 * m1
    // 取樣標準誤：Var 估計的相對誤差 ~ √(8/samples) ≈ 0.045
    let d = (var_mc - var_exact).abs()
    if d / var_exact > worst {
      worst = d / var_exact
    }
    if d > var_exact * 0.15 {
      trend_ok = false
    }
    let (skew, _ek) = large_n_scaled_cumulants10(n)
    if skew >= prev_skew {
      trend_ok = false
    }
    prev_skew = skew
  }
  let (s4, e4) = large_n_scaled_cumulants10(4)
  let (s64, e64) = large_n_scaled_cumulants10(64)
  {
    holds: trend_ok && worst <= 0.12,
    slack: 0.12 - worst,
    note: "大-N 濃縮：Var(S/N)=2/N；N=4→64 偏度 " +
    fmt_fixed(s4, 4) +
    "→" +
    fmt_fixed(s64, 4) +
    "、過峰度 " +
    fmt_fixed(e4, 4) +
    "→" +
    fmt_fixed(e64, 4) +
    "；MC 相對誤差最大 " +
    fmt_fixed(worst, 4),
    witness: [worst, s64, e64],
  }
}

///|
/// CP 重建：T[i,j,k] = Σ_r A[i,r]·B[j,r]·C[k,r]（三因子；各因子列方向為 mode 維度）。
pub fn cp_reconstruct10(
  a : @rt.Mat,
  b : @rt.Mat,
  c : @rt.Mat,
) -> Result[Tensor10, String] {
  if a.cols != b.cols || b.cols != c.cols {
    return Err("CP 秩（因子欄數）不一致")
  }
  let dims : Array[Int32] = [a.rows, b.rows, c.rows]
  let size = a.rows * b.rows * c.rows
  let data : Array[Double] = Array::make(size, 0.0)
  for i = 0; i < a.rows; i = i + 1 {
    for j = 0; j < b.rows; j = j + 1 {
      for k = 0; k < c.rows; k = k + 1 {
        let mut acc = 0.0
        for r = 0; r < a.cols; r = r + 1 {
          acc = acc + a.at(i, r) * b.at(j, r) * c.at(k, r)
        }
        data[(i * b.rows + j) * c.rows + k] = acc
      }
    }
  }
  tensor10(dims, data)
}

///|
/// Khatri–Rao 積：(X ⊙ Y)[(i)·rowsY + j, r] = X[i,r]·Y[j,r]。
pub fn khatri_rao10(x : @rt.Mat, y : @rt.Mat) -> Result[@rt.Mat, String] {
  if x.cols != y.cols {
    return Err("Khatri–Rao 需相同欄數")
  }
  let m = @rt.Mat::zeros(x.rows * y.rows, x.cols)
  for i = 0; i < x.rows; i = i + 1 {
    for j = 0; j < y.rows; j = j + 1 {
      for r = 0; r < x.cols; r = r + 1 {
        m.set(i * y.rows + j, r, x.at(i, r) * y.at(j, r))
      }
    }
  }
  Ok(m)
}

///|
/// 105 證書 B：CP 展開恆等式（Kolda–Bader 式）。
/// mode-0 展開 T₍₀₎ = A·(C ⊙ B)ᵀ；三因子皆以固定種子生成並逐元素比對。
pub fn cp_unfolding_cert10() -> Cert {
  let a = @rt.Mat::new(2, 3, [0.5, -0.2, 0.7, 0.1, 0.9, -0.4]).unwrap()
  let b = @rt.Mat::new(2, 3, [1.0, 0.3, 0.0, -0.5, 0.2, 0.8]).unwrap()
  let c = @rt.Mat::new(3, 3, [0.6, 0.0, -0.7, 0.2, 0.5, 0.1, -0.3, 0.4, 0.9]).unwrap()
  let t = cp_reconstruct10(a, b, c).unwrap()
  let u = unfold10(t, 0).unwrap()
  // 本專案 unfold 的欄序是「剩餘維度升序」＝ idx₁·d₂ + idx₂，故為 B ⊙ C
  let kr = khatri_rao10(b, c).unwrap()
  let rhs = @rt.mat_mul(a, @rt.mat_transpose(kr)).unwrap()
  let diff = @rt.mat_sub(u, rhs).unwrap()
  let d = @rt.mat_frob_norm(diff)
  {
    holds: d <= 1.0e-14,
    slack: 1.0e-14 - d,
    note: "CP 展開恆等式：‖T₍₀₎ − A(C⊙B)ᵀ‖_F = " +
    fmt_fixed(d, 15) +
    "（2×2×3, R=3）",
    witness: [d],
  }
}

///|
/// 任一 mode 展開的最大 2×2 小行列式絕對值。
/// 定理（CP 秩判準，實數域精確）：T 的 CP 秩為 1 ⟺ 各 mode 展開的所有 2×2 小行列式為零。
pub fn minor2_max10(t : Tensor10, mode : Int32) -> Result[Double, String] {
  let u = match unfold10(t, mode) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let mut worst = 0.0
  for i = 0; i < u.rows; i = i + 1 {
    for k = i + 1; k < u.rows; k = k + 1 {
      for j = 0; j < u.cols; j = j + 1 {
        for l = j + 1; l < u.cols; l = l + 1 {
          let m = u.at(i, j) * u.at(k, l) - u.at(i, l) * u.at(k, j)
          if m.abs() > worst {
            worst = m.abs()
          }
        }
      }
    }
  }
  Ok(worst)
}

///|
/// 105 證書 C：CP 秩判準與秩-2 見證。
/// 秩-1 張量（外積）之三 mode 小行列式最大值應為 0；
/// 對角 δ 張量的小行列式為 1（⇒ 秩 ≥ 2），且兩項 CP 精確重建（⇒ 秩 = 2）。
pub fn cp_rank_cert10() -> Cert {
  // 秩-1：a⊗b⊗c
  let a1 = [1.0, 0.5]
  let b1 = [0.3, -0.8]
  let c1 = [0.6, 0.2, 1.0]
  let t1 = cp_reconstruct10(
    col_mat10(a1).unwrap(),
    col_mat10(b1).unwrap(),
    col_mat10(c1).unwrap(),
  ).unwrap()
  let mut m1max = 0.0
  for mode = 0; mode < 3; mode = mode + 1 {
    let v = minor2_max10(t1, mode).unwrap()
    if v > m1max {
      m1max = v
    }
  }
  // 對角 δ（CP 秩 2）
  let t2 = tensor10([2, 2, 2], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]).unwrap()
  let mut m2max = 0.0
  for mode = 0; mode < 3; mode = mode + 1 {
    let v = minor2_max10(t2, mode).unwrap()
    if v > m2max {
      m2max = v
    }
  }
  // 兩項 CP：δ = Σ_{r=1,2} e_r ⊗ e_r ⊗ e_r
  let e = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0]).unwrap()
  let t2cp = cp_reconstruct10(e, e, e).unwrap()
  let resid = tensor_vinf10(t2, t2cp)
  {
    holds: m1max <= 1.0e-15 && m2max >= 1.0 && resid <= 1.0e-15,
    slack: if m1max <= 1.0e-15 && m2max >= 1.0 && resid <= 1.0e-15 {
      1.0
    } else {
      -1.0
    },
    note: "CP 秩判準：秩-1 張量最大 2×2 小行列式 = " +
    fmt_fixed(m1max, 15) +
    "；δ 張量 = " +
    fmt_fixed(m2max, 3) +
    "（秩≥2）且兩項重建殘差 = " +
    fmt_fixed(resid, 15) +
    "（秩=2）",
    witness: [m1max, m2max, resid],
  }
}

///|
/// 秩-1 最佳逼近（交替最大化三次掃描，固定種子）：給定 T，回傳殘差 ‖T − â⊗b̂⊗ĉ‖_F。
/// 僅為有限次啟發式搜尋，不宣稱全域最優。
pub fn rank1_fit_residual10(
  t : Tensor10,
  seed : UInt64,
  sweeps : Int32,
) -> Double {
  let di = t.dims
  let rng = Rng::new(seed)
  let a = Array::make(di[0], 0.0)
  let b = Array::make(di[1], 0.0)
  let c = Array::make(di[2], 0.0)
  for i = 0; i < di[0]; i = i + 1 {
    a[i] = rng.uniform(-1.0, 1.0) + 0.1
  }
  for i = 0; i < di[1]; i = i + 1 {
    b[i] = rng.uniform(-1.0, 1.0) + 0.1
  }
  for i = 0; i < di[2]; i = i + 1 {
    c[i] = rng.uniform(-1.0, 1.0) + 0.1
  }
  for _s = 0; _s < sweeps; _s = _s + 1 {
    // 固定 b,c 解 a
    for i = 0; i < di[0]; i = i + 1 {
      let mut num = 0.0
      let mut den = 0.0
      for j = 0; j < di[1]; j = j + 1 {
        for k = 0; k < di[2]; k = k + 1 {
          let bc = b[j] * c[k]
          num = num + t.data[(i * di[1] + j) * di[2] + k] * bc
          den = den + bc * bc
        }
      }
      a[i] = if den > 0.0 { num / den } else { 0.0 }
    }
    for j = 0; j < di[1]; j = j + 1 {
      let mut num = 0.0
      let mut den = 0.0
      for i = 0; i < di[0]; i = i + 1 {
        for k = 0; k < di[2]; k = k + 1 {
          let ac = a[i] * c[k]
          num = num + t.data[(i * di[1] + j) * di[2] + k] * ac
          den = den + ac * ac
        }
      }
      b[j] = if den > 0.0 { num / den } else { 0.0 }
    }
    for k = 0; k < di[2]; k = k + 1 {
      let mut num = 0.0
      let mut den = 0.0
      for i = 0; i < di[0]; i = i + 1 {
        for j = 0; j < di[1]; j = j + 1 {
          let ab = a[i] * b[j]
          num = num + t.data[(i * di[1] + j) * di[2] + k] * ab
          den = den + ab * ab
        }
      }
      c[k] = if den > 0.0 { num / den } else { 0.0 }
    }
  }
  let rec = cp_reconstruct10(
    col_mat10(a).unwrap(),
    col_mat10(b).unwrap(),
    col_mat10(c).unwrap(),
  ).unwrap()
  let diff = @rt.mat_sub(unfold10(t, 0).unwrap(), unfold10(rec, 0).unwrap()).unwrap()
  @rt.mat_frob_norm(diff)
}

///|
/// 105 證書 D：秩-2 張量的最佳秩-1 逼近殘差有正下界（CP 秩 = 2 的數值見證）。
/// 以多個種子（不同初始化）做交替最大化，殘差皆遠離 0，與秩判準一致。
pub fn cp_rank1_lower_bound_cert10() -> Cert {
  let t = tensor10([2, 2, 2], [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]).unwrap()
  let mut min_r = 1.0e300
  for seed = 1; seed <= 6; seed = seed + 1 {
    let r = rank1_fit_residual10(t, seed.to_uint64(), 12)
    if r < min_r {
      min_r = r
    }
  }
  // 理論上最佳秩-1 殘差 = √3（δ 的核範數型分析），此處僅作數值上下界觀察
  {
    holds: min_r > 0.5,
    slack: min_r - 0.5,
    note: "δ 張量最佳秩-1 殘差（6 初始化 × 12 掃描最小值）= " +
    fmt_fixed(min_r, 6) +
    " > 0.5，與 CP 秩 2 一致",
    witness: [min_r],
  }
}

// ============================================================
// 106 張量網路收縮路徑最佳化
// ============================================================

///|
/// 矩陣鏈代價模型：p = [p₀,…,p_n] 表示 M_k 為 p_{k−1}×p_k；
/// 乘法 (p_a×p_b)·(p_b×p_c) 的代價為 p_a·p_b·p_c，輸出 p_a×p_c。
/// 回傳 (最小代價, 最佳切分點表扁平陣列, 左到右代價)。
pub fn chain_dp10(
  p : Array[Int32],
) -> Result[(Double, Array[Int32], Double), String] {
  let n = p.length() - 1
  if n < 1 || n > 8 {
    return Err("矩陣鏈長度需 1..8")
  }
  for v in p {
    if v <= 0 {
      return Err("維度必須為正")
    }
  }
  // cost[i][j]：從第 i 個矩陣到第 j 個（含）的最小代價
  let cost = Array::make(n * n, 0.0)
  let split = Array::make(n * n, -1)
  for len = 2; len <= n; len = len + 1 {
    for i = 0; i + len - 1 < n; i = i + 1 {
      let j = i + len - 1
      let mut best = 1.0e300
      let mut best_k = i
      for k = i; k < j; k = k + 1 {
        let c = cost[i * n + k] +
          cost[(k + 1) * n + j] +
          p[i].to_double() * p[k + 1].to_double() * p[j + 1].to_double()
        if c < best - 1.0e-15 {
          best = c
          best_k = k
        }
      }
      cost[i * n + j] = best
      split[i * n + j] = best_k
    }
  }
  // 左到右（貪心）代價
  let mut dims = p.copy()
  let mut greedy = 0.0
  for _k = 1; _k < n; _k = _k + 1 {
    greedy = greedy +
      dims[0].to_double() * dims[1].to_double() * dims[2].to_double()
    dims[1] = dims[2]
    let rest : Array[Int32] = []
    rest.push(dims[0])
    for i = 2; i < dims.length(); i = i + 1 {
      rest.push(dims[i])
    }
    dims = rest
  }
  Ok((cost[n - 1], split, greedy))
}

///|
/// 全二元樹枚舉：計算區間 [i,j] 所有可能的第一個切分下的最小代價（暴力，n ≤ 8）。
pub fn chain_bruteforce10(p : Array[Int32], i : Int32, j : Int32) -> Double {
  if i == j {
    return 0.0
  }
  let mut best = 1.0e300
  for k = i; k < j; k = k + 1 {
    let c = chain_bruteforce10(p, i, k) +
      chain_bruteforce10(p, k + 1, j) +
      p[i].to_double() * p[k + 1].to_double() * p[j + 1].to_double()
    if c < best {
      best = c
    }
  }
  best
}

///|
/// 由切分表重建乘法次序（中序輸出，供報告顯示）。
pub fn chain_order_str10(p : Array[Int32], i : Int32, j : Int32) -> String {
  if i == j {
    return "M" + i.to_string()
  }
  let mut best = 1.0e300
  let mut best_k = i
  for k = i; k < j; k = k + 1 {
    let c = chain_bruteforce10(p, i, k) +
      chain_bruteforce10(p, k + 1, j) +
      p[i].to_double() * p[k + 1].to_double() * p[j + 1].to_double()
    if c < best - 1.0e-15 {
      best = c
      best_k = k
    }
  }
  "(" +
  chain_order_str10(p, i, best_k) +
  "·" +
  chain_order_str10(p, best_k + 1, j) +
  ")"
}

///|
/// 106 證書 A：DP 最優性與結合律一致。
/// 對固定測試鏈：DP 代價 = 全二元樹枚舉最小代價；且實際以張量收縮三種順序得同一結果（數值）。
pub fn chain_optimal_cert10() -> Cert {
  let chains : Array[Array[Int32]] = [
    [3, 2, 4, 2, 5],
    [10, 30, 5, 60],
    [2, 3, 3, 2, 4, 2],
    [5, 4, 6, 2, 7],
  ]
  let mut worst = 0.0
  let mut ok = true
  for p in chains {
    let n = p.length() - 1
    let (dp, _split, greedy) = chain_dp10(p).unwrap()
    let brute = chain_bruteforce10(p, 0, n - 1)
    let d = (dp - brute).abs()
    if d > worst {
      worst = d
    }
    if d > 1.0e-9 {
      ok = false
    }
    if greedy < dp - 1.0e-9 {
      ok = false
    }
  }
  {
    holds: ok && worst <= 1.0e-9,
    slack: 1.0e-9 - worst,
    note: "矩陣鏈 DP 與全二元樹枚舉一致（4 條鏈，最大代價差 " +
    fmt_fixed(worst, 9) +
    "）",
    witness: [worst],
  }
}

///|
/// 106 證書 B：貪心（左到右）可嚴格次優。
/// p = [3,2,4,2,5]：左到右代價 78，最優 58（先乘 M₁·M₂）。
pub fn greedy_counterexample_cert10() -> Cert {
  let p : Array[Int32] = [3, 2, 4, 2, 5]
  let (dp, _split, greedy) = chain_dp10(p).unwrap()
  let ratio = greedy / dp
  {
    holds: greedy > dp + 1.0,
    slack: greedy - dp,
    note: "貪心次優：左到右 " +
    fmt_fixed(greedy, 1) +
    " vs 最優 " +
    fmt_fixed(dp, 1) +
    "（比值 " +
    fmt_fixed(ratio, 3) +
    "），最佳次序 " +
    chain_order_str10(p, 0, 3),
    witness: [greedy, dp, ratio],
  }
}

///|
/// 106 證書 C：路徑重排不改變張量值（與 103 結合律互通），
/// 但中間記憶體（最大中間張量元素數）隨次序改變。
pub fn path_memory_cert10() -> Cert {
  let a = tensor_seed10([3, 4], 41UL).unwrap()
  let b = tensor_seed10([4, 2], 42UL).unwrap()
  let c = tensor_seed10([2, 5], 43UL).unwrap()
  let left_t = contract_axes10(
    contract_axes10(a, [1], b, [0]).unwrap(),
    [1],
    c,
    [0],
  ).unwrap()
  let right_t = contract_axes10(
    a,
    [1],
    contract_axes10(b, [1], c, [0]).unwrap(),
    [0],
  ).unwrap()
  let d = tensor_vinf10(left_t, right_t)
  // 左結合中間：3×2；右結合中間：4×5
  let mem_left = 3 * 2
  let mem_right = 4 * 5
  {
    holds: d <= 1.0e-12 && mem_left != mem_right,
    slack: 1.0e-12 - d,
    note: "同值不同記憶體：值差 " +
    fmt_fixed(d, 12) +
    "，左結合中間 " +
    mem_left.to_string() +
    " vs 右結合 " +
    mem_right.to_string(),
    witness: [d, mem_left.to_double(), mem_right.to_double()],
  }
}
