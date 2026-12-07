///|
/// L2 共用線性代數基座（Phase 0 下沉，解 SCC-1 `r_proof4 ↔ r_lyap2` 與
/// `L4→L5` 逆向邊）。
///
/// 為什麼要獨立成檔案：`mat_exp`／`mat_scale`／`hj2d_linf`／`sorted_copy`
/// 四個函式原本分別散落在 `r_lyap2`(L4)、`r_limits4`(L4)、`r_risk3`(L5)，
/// 造成「高層工具被低層呼叫」的**逆向依賴**。把它們集中到 L2 後：
/// - `r_proof4 ↔ r_lyap2` 環消失（`r_proof4` 與 `r_lyap2` 都只向下引用 L2）；
/// - `r_limits4 → r_risk3`、`r_arch5 → r_risk3` 的 4 條逆向邊消失；
/// - `r_logics7 → r_limits4` 的 3 條逆向邊消失。
///
/// 本檔遵循 L2 紀律：零外部依賴、只用 `@rt` 的確定性原語、不變更既有語義
/// （搬移是逐字搬移，行為等價；由既有白箱測試與 `moon prove` 交叉守門）。

///|
/// 矩陣純量乘 `c·M`（RoB 執行期未提供；L2 共用工具，原屬 `r_lyap2`）。
pub fn mat_scale(m : @rt.Mat, c : Double) -> @rt.Mat {
  let out = @rt.Mat::zeros(m.rows, m.cols)
  for i = 0; i < m.rows; i = i + 1 {
    for j = 0; j < m.cols; j = j + 1 {
      out.set(i, j, m.at(i, j) * c)
    }
  }
  out
}

///|
/// 矩陣指數 exp(M)：縮放平方法（Taylor 12 階 + k 次平方），
/// 供比較原理計算 e^{Wt} 用（原屬 `r_lyap2`，L3/L4 共用）。
pub fn mat_exp(m : @rt.Mat) -> Result[@rt.Mat, String] {
  if m.rows != m.cols {
    return Err("矩陣指數需要方陣")
  }
  let n = m.rows
  let nrm = @rt.mat_frob_norm(m)
  let mut k = 0
  let mut scale = 1.0
  while nrm / scale > 0.25 {
    k = k + 1
    scale = scale * 2.0
  }
  let a = mat_scale(m, 1.0 / scale)
  let mut acc = @rt.Mat::identity(n)
  let mut term = @rt.Mat::identity(n)
  for order = 1; order <= 12; order = order + 1 {
    let next_term = match @rt.mat_mul(term, a) {
      Ok(x) => mat_scale(x, 1.0 / order.to_double())
      Err(e) => return Err(e)
    }
    term = next_term
    acc = match @rt.mat_add(acc, term) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
  }
  for _i = 0; _i < k; _i = _i + 1 {
    acc = match @rt.mat_mul(acc, acc) {
      Ok(x) => x
      Err(e) => return Err(e)
    }
  }
  Ok(acc)
}

///|
/// 逐點最大絕對差 `‖a−b‖∞`（原屬 `r_limits4`；HJ 網格與 PCTL Bellman
/// 殘差共用，L2 收斂判準工具）。
pub fn hj2d_linf(a : Array[Double], b : Array[Double]) -> Double {
  let mut m = 0.0
  for i = 0; i < a.length(); i = i + 1 {
    let d = (a[i] - b[i]).abs()
    if d > m {
      m = d
    }
  }
  m
}

///|
/// 穩定排序複本（保角分位數、DKW 半徑與 kNN 熵共用）。
/// 非 NaN 片段以穩定合併排序；NaN 是舊插入排序的不可跨越界線，
/// 保留其位置及 bit pattern。時間 O(n log n)，額外空間 O(n)。
pub fn sorted_copy(a : Array[Double]) -> Array[Double] {
  let b = a.copy()
  let tmp = a.copy()
  let n = b.length()
  let mut start = 0
  while start < n {
    if is_nan(b[start]) {
      start = start + 1
      continue
    }
    let mut end = start
    while end < n && !is_nan(b[end]) {
      end = end + 1
    }
    let len = end - start
    let mut width = 1
    while width < len {
      let mut lo = start
      while lo < end {
        let mid = lo + (if width < end - lo { width } else { end - lo })
        let hi = mid + (if width < end - mid { width } else { end - mid })
        let mut i = lo
        let mut j = mid
        let mut k = lo
        while i < mid && j < hi {
          if b[i] > b[j] {
            tmp[k] = b[j]
            j = j + 1
          } else {
            tmp[k] = b[i]
            i = i + 1
          }
          k = k + 1
        }
        while i < mid {
          tmp[k] = b[i]
          i = i + 1
          k = k + 1
        }
        while j < hi {
          tmp[k] = b[j]
          j = j + 1
          k = k + 1
        }
        for p = lo; p < hi; p = p + 1 {
          b[p] = tmp[p]
        }
        lo = hi
      }
      if width > len / 2 {
        break
      }
      width = width * 2
    }
    start = end
  }
  b
}
