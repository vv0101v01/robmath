///|
/// # 第四輪（名詞 49–51）：結構因果模型、兩階段最小平方法、動態結構方程模型
///
/// 三者的共同骨架是「結構方程 + 圖 + 雜訊」：
///
/// ```text
/// 49 SCM   : V_i = b_i + Σ_p w_{p→i} V_p + U_i，DAG；do = 切斷入邊；
///            反事實 = Abduction → Action → Prediction。
/// 50 2SLS  : y = Yβ + ε，Y 內生；以工具 Z 做投影 P_Z，β̂ = (Ŷ'Ŷ)⁻¹Ŷ'y。
/// 51 DSEM  : y_t = c + B y_t + A y_{t−1} + ζ_t；同期 B 必須無環，
///            跨期 A 則可形成回饋；展開後就是一個隨時間延伸的 SCM。
/// ```
///
/// 本檔的定理都不是引用文字，而是由下列可執行路徑互相核對：
/// SCM 觀測／干預／反事實三路徑、2SLS 第一階段／第二階段／Wald 三路徑、
/// DSEM 結構式／簡約式／Kalman 三路徑。

// -----------------------------------------------------------------------------
// 共用小型線性代數工具（集中放置，避免 2SLS 與 DSEM 各自複製）
// -----------------------------------------------------------------------------

///|
/// 在資料矩陣左側加入截距欄。
pub fn mat_with_intercept(x : @rt.Mat) -> @rt.Mat {
  let out = @rt.Mat::zeros(x.rows, x.cols + 1)
  for i = 0; i < x.rows; i = i + 1 {
    out.set(i, 0, 1.0)
    for j = 0; j < x.cols; j = j + 1 {
      out.set(i, j + 1, x.at(i, j))
    }
  }
  out
}

///|
/// OLS：回傳係數 `(X'X)⁻¹X'y`；不做靜默降階，奇異時明確回 Err。
pub fn ols_fit(y : Array[Double], x : @rt.Mat) -> Result[Array[Double], String] {
  if x.rows != y.length() || x.rows <= x.cols {
    return Err("OLS 需要 n>k 且 X、y 列數一致")
  }
  let xt = @rt.mat_transpose(x)
  let xtx = match @rt.mat_mul(xt, x) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let inv = match @rt.mat_inv(xtx) {
    Ok(m) => m
    Err(e) => return Err("X'X 奇異：" + e)
  }
  let xy = match @rt.mat_vec_mul(xt, y) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  @rt.mat_vec_mul(inv, xy)
}

///|
/// 矩陣對稱化（長程 Kalman 遞推後消除浮點非對稱）。
pub fn mat_sym(a : @rt.Mat) -> @rt.Mat {
  let out = @rt.Mat::zeros(a.rows, a.cols)
  for i = 0; i < a.rows; i = i + 1 {
    for j = 0; j < a.cols; j = j + 1 {
      out.set(i, j, 0.5 * (a.at(i, j) + a.at(j, i)))
    }
  }
  out
}

///|
/// SPD 矩陣 log(det)；Cholesky 同時充當正性憑證。
pub fn spd_logdet(rf : RegFile16, a : @rt.Mat) -> Result[Double, String] {
  let l = match @rt.lyap_posdef_cholesky(rf, mat_sym(a)) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let mut s = 0.0
  for i = 0; i < l.rows; i = i + 1 {
    s = s + @math.ln(l.at(i, i))
  }
  Ok(2.0 * s)
}

///|
/// 二次型 `x' A x`。
pub fn quad_form(a : @rt.Mat, x : Array[Double]) -> Double {
  let ax = @rt.mat_vec_mul(a, x).unwrap_or(Array::make(x.length(), 0.0))
  @rt.vec_dot(x, ax).unwrap_or(0.0)
}

// =============================================================================
// 名詞 49：結構因果模型（SCM）
// =============================================================================

///|
/// 三節點線性 SCM：`Z → X → Y`、`Z → Y`。
/// 權重矩陣採 RoB 約定：`weights[parent, child]`。
pub fn scm_confounded_model(
  z_to_x : Double,
  x_to_y : Double,
  z_to_y : Double,
) -> @rt.ScmModel {
  let w = @rt.Mat::new(3, 3, [
    0.0, z_to_x, z_to_y, // Z → X, Z → Y
     0.0, 0.0, x_to_y, // X → Y
     0.0, 0.0, 0.0,
  ]).unwrap()
  @rt.ScmModel::new(3, w, [0.0, 0.0, 0.0]).unwrap()
}

///|
/// SCM 觀測資料：每列為 `[Z,X,Y]`。
pub(all) struct ScmData {
  exogenous : Array[Array[Double]]
  observed : Array[Array[Double]]
}

///|
/// 從結構方程生成觀測資料（不是直接指定聯合分布）。
pub fn scm_simulate(
  rf : RegFile16,
  model : @rt.ScmModel,
  n : Int32,
  seed : UInt64,
) -> Result[ScmData, String] {
  let rng = Rng::new(seed)
  let us : Array[Array[Double]] = []
  let obs : Array[Array[Double]] = []
  for i = 0; i < n; i = i + 1 {
    let z = if rng.next_double() < 0.5 { 0.0 } else { 1.0 }
    let u = [z, rng.normal(), rng.normal()]
    match @rt.scm_eval(rf, model, u) {
      Ok(v) => {
        us.push(u)
        obs.push(v)
      }
      Err(e) => return Err(e)
    }
  }
  Ok({ exogenous: us, observed: obs, })
}

///|
/// 觀測的 Y~X 斜率（含截距）。
pub fn scm_observational_slope(data : ScmData) -> Result[Double, String] {
  let y : Array[Double] = []
  let x = @rt.Mat::zeros(data.observed.length(), 1)
  for i = 0; i < data.observed.length(); i = i + 1 {
    x.set(i, 0, data.observed[i][1])
    y.push(data.observed[i][2])
  }
  let b = match ols_fit(y, mat_with_intercept(x)) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok(b[1])
}

///|
/// 干預的 Y~do(X) 斜率：對同一批外生雜訊做兩次圖手術，取平均差。
pub fn scm_interventional_effect(
  rf : RegFile16,
  model : @rt.ScmModel,
  data : ScmData,
  x_node : Int32,
  y_node : Int32,
  x0 : Double,
  x1 : Double,
) -> Result[Double, String] {
  let mut diff = 0.0
  for u in data.exogenous {
    let v0 = match @rt.scm_do_intervene(rf, model, u, x_node, x0) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let v1 = match @rt.scm_do_intervene(rf, model, u, x_node, x1) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    diff = diff + (v1[y_node] - v0[y_node])
  }
  Ok(diff / data.exogenous.length().to_double())
}

///|
/// 後門 g-formula（二元 Z）：在每層做 Y~X 的線性迴歸，再以 P(Z=z) 加權。
/// 這是從 SCM 的 `Σ_z E[Y|X,z]P(z)` 直接導出的估計器。
pub fn scm_backdoor_gformula(
  data : ScmData,
  z_node : Int32,
  x_node : Int32,
  y_node : Int32,
) -> Result[Double, String] {
  let slopes : Array[Double] = []
  let weights : Array[Double] = []
  let n = data.observed.length()
  for z = 0; z < 2; z = z + 1 {
    let ys : Array[Double] = []
    let xs = @rt.Mat::zeros(n, 1)
    let mut count = 0
    for row in data.observed {
      if row[z_node].to_int() == z {
        xs.set(count, 0, row[x_node])
        ys.push(row[y_node])
        count = count + 1
      }
    }
    if count < 4 {
      return Err("後門分層樣本不足")
    }
    let xsmall = @rt.Mat::zeros(count, 1)
    for i = 0; i < count; i = i + 1 {
      xsmall.set(i, 0, xs.at(i, 0))
    }
    let b = match ols_fit(ys, mat_with_intercept(xsmall)) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    slopes.push(b[1])
    weights.push(count.to_double() / n.to_double())
  }
  let rf = RegFile16::new()
  let pz = match @rt.dist_new(rf, weights) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  @rt.scm_backdoor_adjust(rf, slopes, pz)
}

///|
/// 反事實一致性：`do(X=x)` 在觀測值 x 本身上不應改變任何節點；
/// 且線性 SCM 的 `Y_x' − Y_x = β(x'−x)`。
pub fn scm_counterfactual_contrast(
  rf : RegFile16,
  model : @rt.ScmModel,
  observed : Array[Double],
  x_node : Int32,
  y_node : Int32,
  x1 : Double,
) -> Result[(Double, Double), String] {
  let same = match
    @rt.scm_counterfactual(
      rf,
      model,
      observed,
      x_node,
      observed[x_node],
      y_node,
    ) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let changed = match
    @rt.scm_counterfactual(rf, model, observed, x_node, x1, y_node) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  Ok((same, changed))
}

///|
/// **定理 SCM1–SCM4**
///
/// * SCM1：DAG 拓撲求值；有環圖必須被拒絕（反證：若可求值則 Kahn 序同時給出矛盾）。
/// * SCM2：觀測斜率 ≠ 干預效應；`do` 後 X 與 Z 的共變被切斷。
/// * SCM3：後門 g-formula  recovers the interventional effect.
/// * SCM4：反事實在「同值干預」下保持觀測，且線性對比恰為 `βΔx`。
pub fn theorem_scm(rf : RegFile16) -> Cert {
  let zx = 0.8
  let xy = 1.5
  let zy = 2.0
  let model = scm_confounded_model(zx, xy, zy)
  let order = match @rt.scm_topo_sort(rf, model) {
    Ok(o) => o
    Err(e) => return Cert::fail("SCM 拓撲排序失敗：" + e, [])
  }
  let cyclic = @rt.ScmModel::new(
    2,
    @rt.Mat::new(2, 2, [0.0, 1.0, 1.0, 0.0]).unwrap(),
    [0.0, 0.0],
  ).unwrap()
  let cycle_rejected = @rt.scm_topo_sort(rf, cyclic) is Err(_)
  let data = match scm_simulate(rf, model, 4000, 4901) {
    Ok(d) => d
    Err(e) => return Cert::fail("SCM 模擬失敗：" + e, [])
  }
  let obs_slope = match scm_observational_slope(data) {
    Ok(v) => v
    Err(e) => return Cert::fail("觀測斜率失敗：" + e, [])
  }
  let do_effect = match
    scm_interventional_effect(rf, model, data, 1, 2, 0.0, 1.0) {
    Ok(v) => v
    Err(e) => return Cert::fail("干預效應失敗：" + e, [])
  }
  let bd_effect = match scm_backdoor_gformula(data, 0, 1, 2) {
    Ok(v) => v
    Err(e) => return Cert::fail("後門調整失敗：" + e, [])
  }
  // 同值反事實 + 線性對比（取前 300 個個體，避免無謂的大量 RoB 呼叫）
  let mut cf_same_err = 0.0
  let mut cf_linear_err = 0.0
  let mut used = 0
  for row in data.observed {
    if used >= 300 {
      break
    }
    let x1 = row[1] + 0.75
    let (same, changed) = match
      scm_counterfactual_contrast(rf, model, row, 1, 2, x1) {
      Ok(t) => t
      Err(e) => return Cert::fail("反事實失敗：" + e, [])
    }
    let e1 = (same - row[2]).abs()
    let e2 = (changed - row[2] - xy * 0.75).abs()
    if e1 > cf_same_err {
      cf_same_err = e1
    }
    if e2 > cf_linear_err {
      cf_linear_err = e2
    }
    used = used + 1
  }
  let obs_bias = (obs_slope - xy).abs()
  let do_err = (do_effect - xy).abs()
  let bd_err = (bd_effect - xy).abs()
  let holds = order == [0, 1, 2] &&
    cycle_rejected &&
    obs_bias > 0.2 &&
    do_err < 1.0e-12 &&
    bd_err < 0.12 &&
    cf_same_err < 1.0e-9 &&
    cf_linear_err < 1.0e-9
  {
    holds,
    slack: obs_bias - 0.2,
    note: "SCM1 拓撲序=[0,1,2]、環圖拒絕=" +
    (if cycle_rejected { "是" } else { "否" }) +
    "；SCM2 觀測斜率=" +
    fmt_fixed(obs_slope, 6) +
    "（偏誤 " +
    fmt_fixed(obs_bias, 6) +
    "）≠ do 效應=" +
    fmt_fixed(do_effect, 6) +
    "；SCM3 後門效應=" +
    fmt_fixed(bd_effect, 6) +
    "（誤差 " +
    fmt_fixed(bd_err, 6) +
    "）；SCM4 同值／線性反事實誤差=" +
    fmt_fixed(cf_same_err, 12) +
    "/" +
    fmt_fixed(cf_linear_err, 12),
    witness: [obs_slope, do_effect, bd_effect, obs_bias, bd_err],
  }
}

// =============================================================================
// 名詞 50：兩階段最小平方法（2SLS）
// =============================================================================

///|
/// 工具變數資料：`endog` 與 `instruments` 都是 n×k / n×m 欄陣列。
pub(all) struct IvData {
  y : Array[Double]
  endog : Array[Array[Double]]
  instruments : Array[Array[Double]]
}

///|
/// 2SLS 估計結果。欄位全部保留，供弱工具診斷、過度識別與穩健推論使用。
pub(all) struct TwoSlsFit {
  beta : Array[Double]
  ols_beta : Array[Double]
  fitted : Array[Double]
  residuals : Array[Double]
  first_stage_fitted : Array[Array[Double]]
  first_stage_f : Array[Double]
  sargan : Double
  sargan_df : Int32
  hc0_se : Array[Double]
}

///|
/// 建立並檢查 IV 資料維度。
pub fn IvData::new(
  y : Array[Double],
  endog : Array[Array[Double]],
  instruments : Array[Array[Double]],
) -> Result[IvData, String] {
  let n = y.length()
  if n < 8 || endog.length() == 0 || instruments.length() == 0 {
    return Err("IV 資料樣本、內生變數或工具變數不足")
  }
  for c in endog {
    if c.length() != n {
      return Err("內生變數欄長度不一致")
    }
  }
  for c in instruments {
    if c.length() != n {
      return Err("工具變數欄長度不一致")
    }
  }
  if instruments.length() < endog.length() {
    return Err("工具數 m 必須 ≥ 內生變數數 k（階條件）")
  }
  Ok({ y, endog, instruments, })
}

///|
/// 把欄陣列組成矩陣。
fn c4_columns(cols : Array[Array[Double]]) -> @rt.Mat {
  let n = cols[0].length()
  let x = @rt.Mat::zeros(n, cols.length())
  for j = 0; j < cols.length(); j = j + 1 {
    for i = 0; i < n; i = i + 1 {
      x.set(i, j, cols[j][i])
    }
  }
  x
}

///|
/// 殘差平方和。
fn c4_sse(y : Array[Double], fitted : Array[Double]) -> Double {
  let mut s = 0.0
  for i = 0; i < y.length(); i = i + 1 {
    let e = y[i] - fitted[i]
    s = s + e * e
  }
  s
}

///|
/// 第一階段排除型 F（單一內生變數）：比較「只有截距」與「截距+全部工具」。
fn c4_first_stage_f(d : Array[Double], z : @rt.Mat) -> Result[Double, String] {
  let n = d.length()
  let q = z.cols - 1
  if q <= 0 || n <= z.cols + 1 {
    return Err("第一階段 F 的自由度不足")
  }
  let full_b = match ols_fit(d, z) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let full_fit = @rt.mat_vec_mul(z, full_b).unwrap_or(Array::make(n, 0.0))
  let sse_full = c4_sse(d, full_fit)
  let mut mean = 0.0
  for v in d {
    mean = mean + v
  }
  mean = mean / n.to_double()
  let mut sse_r = 0.0
  for v in d {
    sse_r = sse_r + (v - mean) * (v - mean)
  }
  Ok((sse_r - sse_full) / q.to_double() / (sse_full / (n - z.cols).to_double()))
}

///|
/// **2SLS 主算法**：第一階段投影到工具空間，第二階段用投影後內生變數做 OLS。
pub fn two_stage_least_squares(data : IvData) -> Result[TwoSlsFit, String] {
  let n = data.y.length()
  let k = data.endog.length()
  let m = data.instruments.length()
  let z = mat_with_intercept(c4_columns(data.instruments))
  let d = c4_columns(data.endog)
  let d_hat_cols : Array[Array[Double]] = []
  let fs : Array[Double] = []
  for j = 0; j < k; j = j + 1 {
    let dj = data.endog[j]
    let gamma = match ols_fit(dj, z) {
      Ok(v) => v
      Err(e) => return Err("第一階段失敗：" + e)
    }
    d_hat_cols.push(@rt.mat_vec_mul(z, gamma).unwrap_or(Array::make(n, 0.0)))
    fs.push(
      match c4_first_stage_f(dj, z) {
        Ok(v) => v
        Err(_) => 0.0
      },
    )
  }
  let xhat = mat_with_intercept(c4_columns(d_hat_cols))
  let beta = match ols_fit(data.y, xhat) {
    Ok(v) => v
    Err(e) => return Err("第二階段失敗：" + e)
  }
  // 結構殘差必須是 y−Xβ；X̂ 只用於估計與共變 bread，不能冒充 X。
  let xraw = mat_with_intercept(d)
  let fitted = @rt.mat_vec_mul(xraw, beta).unwrap_or(Array::make(n, 0.0))
  let residuals : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    residuals.push(data.y[i] - fitted[i])
  }
  // naive OLS（保留作偏誤對照）
  let ols_beta = match ols_fit(data.y, xraw) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  // Sargan：以 2SLS 殘差對全部工具迴歸，nR² ~ χ²(m-k)（同質變異假設）
  let zr = match ols_fit(residuals, z) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let fit_r = @rt.mat_vec_mul(z, zr).unwrap_or(Array::make(n, 0.0))
  let sse_r = c4_sse(residuals, fit_r)
  let mut mean_r = 0.0
  for e in residuals {
    mean_r = mean_r + e
  }
  mean_r = mean_r / n.to_double()
  let mut sst_r = 0.0
  for e in residuals {
    sst_r = sst_r + (e - mean_r) * (e - mean_r)
  }
  let r2 = if sst_r > 1.0e-30 { 1.0 - sse_r / sst_r } else { 0.0 }
  let sargan = n.to_double() * r2
  // HC0 穩健共變：A = X̂'X̂，meat = X̂' diag(e²) X̂
  let xt = @rt.mat_transpose(xhat)
  let xtx = match @rt.mat_mul(xt, xhat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let bread = match @rt.mat_inv(xtx) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let meat = @rt.Mat::zeros(xhat.cols, xhat.cols)
  for i = 0; i < n; i = i + 1 {
    for j = 0; j < xhat.cols; j = j + 1 {
      for l = 0; l < xhat.cols; l = l + 1 {
        meat.set(
          j,
          l,
          meat.at(j, l) +
          xhat.at(i, j) * residuals[i] * residuals[i] * xhat.at(i, l),
        )
      }
    }
  }
  let tmp = match @rt.mat_mul(bread, meat) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let cov = match @rt.mat_mul(tmp, bread) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let se : Array[Double] = []
  for j = 0; j < cov.rows; j = j + 1 {
    se.push(cov.at(j, j).abs().sqrt())
  }
  Ok({
    beta,
    ols_beta,
    fitted,
    residuals,
    first_stage_fitted: d_hat_cols,
    first_stage_f: fs,
    sargan,
    sargan_df: m - k,
    hc0_se: se,
  })
}

///|
/// 恰好識別時的 Wald 估計：`Cov(z,y)/Cov(z,d)`（含截距的置中公式）。
pub fn wald_iv(
  y : Array[Double],
  d : Array[Double],
  z : Array[Double],
) -> Result[Double, String] {
  let n = y.length()
  if n == 0 || d.length() != n || z.length() != n {
    return Err("Wald IV 維度不一致")
  }
  let mut my = 0.0
  let mut md = 0.0
  let mut mz = 0.0
  for i = 0; i < n; i = i + 1 {
    my = my + y[i]
    md = md + d[i]
    mz = mz + z[i]
  }
  my = my / n.to_double()
  md = md / n.to_double()
  mz = mz / n.to_double()
  let mut czy = 0.0
  let mut czd = 0.0
  for i = 0; i < n; i = i + 1 {
    czy = czy + (z[i] - mz) * (y[i] - my)
    czd = czd + (z[i] - mz) * (d[i] - md)
  }
  if czd.abs() < 1.0e-14 {
    return Err("工具無關：Cov(z,d)=0")
  }
  Ok(czy / czd)
}

///|
/// 單一內生變數的 IV 模擬資料。
fn c4_iv_sample(
  n : Int32,
  beta : Double,
  pi_z : Double,
  seed : UInt64,
  overid_valid : Bool,
  invalid_z2 : Bool,
) -> Result[IvData, String] {
  let rng = Rng::new(seed)
  let y : Array[Double] = []
  let d : Array[Double] = []
  let z1 : Array[Double] = []
  let z2 : Array[Double] = []
  for i = 0; i < n; i = i + 1 {
    let u = rng.normal()
    let v = rng.normal()
    let za = rng.normal()
    let zb = rng.normal()
    let di = pi_z * za + 0.8 * u + v
    let yi = beta * di + u
    y.push(yi)
    d.push(di)
    z1.push(za)
    if invalid_z2 {
      z2.push(u + 0.1 * zb)
    } else {
      z2.push(zb)
    }
  }
  let inst = if overid_valid { [z1, z2] } else { [z1] }
  IvData::new(y, [d], inst)
}

///|
/// **定理 2SLS1–2SLS5**
///
/// 1. 恰好識別時，第二階段估計 = Wald 比值（兩條代數路徑）。
/// 2. 內生性下 OLS 有偏，2SLS 消除漸近偏誤；第一階段 F 檢查相關性。
/// 3. 過度識別且工具有效時 Sargan 不拒絕；工具與結構誤差相關時 Sargan 爆炸。
/// 4. 弱工具 `π→0` 時第一階段 F 與集中參數下降，估計分散增大。
/// 5. HC0 標準誤提供可計算的 95% 區間；其常態臨界值屬漸近推論，不冒充有限樣本定理。
pub fn theorem_two_sls(rf : RegFile16) -> Cert {
  let _ = rf
  let beta = 1.25
  // ---- 1：恰好識別，2SLS = Wald
  let just = match c4_iv_sample(2500, beta, 1.0, 5001, false, false) {
    Ok(d) => d
    Err(e) => return Cert::fail("IV 資料建立失敗：" + e, [])
  }
  let fit = match two_stage_least_squares(just) {
    Ok(f) => f
    Err(e) => return Cert::fail("2SLS 失敗：" + e, [])
  }
  let wald = match wald_iv(just.y, just.endog[0], just.instruments[0]) {
    Ok(v) => v
    Err(e) => return Cert::fail("Wald 失敗：" + e, [])
  }
  let wald_gap = (fit.beta[1] - wald).abs()
  let ols_bias = (fit.ols_beta[1] - beta).abs()
  let iv_err = (fit.beta[1] - beta).abs()
  let f_strong = fit.first_stage_f[0]
  // ---- 2/3：過度識別有效 vs 無效工具
  let over_ok = match c4_iv_sample(2500, beta, 1.0, 5002, true, false) {
    Ok(d) => d
    Err(e) => return Cert::fail("過度識別資料失敗：" + e, [])
  }
  let fit_ok = match two_stage_least_squares(over_ok) {
    Ok(f) => f
    Err(e) => return Cert::fail("有效工具 2SLS 失敗：" + e, [])
  }
  let over_bad = match c4_iv_sample(2500, beta, 1.0, 5003, true, true) {
    Ok(d) => d
    Err(e) => return Cert::fail("無效工具資料失敗：" + e, [])
  }
  let fit_bad = match two_stage_least_squares(over_bad) {
    Ok(f) => f
    Err(e) => return Cert::fail("無效工具 2SLS 失敗：" + e, [])
  }
  // ---- 4：弱工具掃描（固定種子，觀察 F 與 RMSE 的方向）
  let mut weak_note = ""
  let mut weak_ok = true
  let mut prev_rmse = -1.0
  for pi_z in [1.0, 0.35, 0.12] {
    let mut se = 0.0
    let mut fmean = 0.0
    let reps = 24
    for r = 0; r < reps; r = r + 1 {
      let d = match
        c4_iv_sample(300, beta, pi_z, 6000 + r.to_uint64(), false, false) {
        Ok(v) => v
        Err(e) => return Cert::fail("弱工具資料失敗：" + e, [])
      }
      let f = match two_stage_least_squares(d) {
        Ok(v) => v
        Err(_) => continue
      }
      let err = f.beta[1] - beta
      se = se + err * err
      fmean = fmean + f.first_stage_f[0]
    }
    let rmse = (se / reps.to_double()).sqrt()
    fmean = fmean / reps.to_double()
    if prev_rmse >= 0.0 && rmse + 1.0e-9 < prev_rmse {
      weak_ok = false
    }
    prev_rmse = rmse
    weak_note = weak_note +
      "π=" +
      fmt_fixed(pi_z, 2) +
      ":F=" +
      fmt_fixed(fmean, 2) +
      ",RMSE=" +
      fmt_fixed(rmse, 3) +
      "; "
  }
  let ci_lo = fit.beta[1] - 1.96 * fit.hc0_se[1]
  let ci_hi = fit.beta[1] + 1.96 * fit.hc0_se[1]
  let holds = wald_gap < 1.0e-9 &&
    ols_bias > 0.15 &&
    iv_err < 0.15 &&
    f_strong > 10.0 &&
    fit_ok.sargan < 3.84 &&
    fit_bad.sargan > 20.0 &&
    weak_ok
  {
    holds,
    slack: ols_bias - iv_err,
    note: "2SLS1 ‖2SLS−Wald‖=" +
    fmt_fixed(wald_gap, 12) +
    "；2SLS2 OLS 偏誤=" +
    fmt_fixed(ols_bias, 4) +
    "、2SLS 誤差=" +
    fmt_fixed(iv_err, 4) +
    "、第一階段 F=" +
    fmt_fixed(f_strong, 2) +
    "；2SLS3 Sargan 有效=" +
    fmt_fixed(fit_ok.sargan, 3) +
    "/無效=" +
    fmt_fixed(fit_bad.sargan, 3) +
    "（df=" +
    fit_bad.sargan_df.to_string() +
    "）；2SLS4 " +
    weak_note +
    "；2SLS5 95% CI=[" +
    fmt_fixed(ci_lo, 3) +
    "," +
    fmt_fixed(ci_hi, 3) +
    "]",
    witness: [
      fit.beta[1],
      wald,
      fit.ols_beta[1],
      f_strong,
      fit_ok.sargan,
      fit_bad.sargan,
    ],
  }
}

// =============================================================================
// 名詞 51：動態結構方程模型（DSEM）
// =============================================================================

///|
/// 線性高斯 DSEM：
///
/// ```text
/// 狀態結構式：α_t = c + B α_t + A α_{t−1} + ζ_t,  ζ∼N(0,Q)
/// 量測方程  ：y_t = H α_t + ε_t,                    ε∼N(0,R)
/// ```
///
/// `I−B` 可逆 ⟺ 同期圖無環；簡約式為 `α_t=Fα_{t−1}+c*+η_t`。
pub(all) struct DsemModel {
  c : Array[Double]
  b : @rt.Mat
  a : @rt.Mat
  q : @rt.Mat
  h : @rt.Mat
  r : @rt.Mat
  m0 : Array[Double]
  p0 : @rt.Mat
}

///|
/// 簡約式（reduced form）。
pub(all) struct DsemReduced {
  f : @rt.Mat
  c_star : Array[Double]
  q_star : @rt.Mat
}

///|
/// DSEM 模擬路徑。
pub(all) struct DsemPath {
  states : Array[Array[Double]]
  observations : Array[Array[Double]]
  structural_shocks : Array[Array[Double]]
}

///|
/// Kalman 濾波結果。
pub(all) struct DsemKalman {
  loglik : Double
  filtered : Array[Array[Double]]
  predicted : Array[Array[Double]]
  innovations : Array[Array[Double]]
  pred_cov_trace : Array[Double]
  filt_cov_trace : Array[Double]
}

///|
/// 建立 DSEM 並檢查維度、同期無環、Q/R 正定性。
pub fn DsemModel::new(
  rf : RegFile16,
  c : Array[Double],
  b : @rt.Mat,
  a : @rt.Mat,
  q : @rt.Mat,
  h : @rt.Mat,
  r : @rt.Mat,
  m0 : Array[Double],
  p0 : @rt.Mat,
) -> Result[DsemModel, String] {
  let p = c.length()
  if p == 0 ||
    b.rows != p ||
    b.cols != p ||
    a.rows != p ||
    a.cols != p ||
    q.rows != p ||
    q.cols != p ||
    h.rows == 0 ||
    h.cols != p ||
    r.rows != h.rows ||
    r.cols != h.rows ||
    m0.length() != p ||
    p0.rows != p ||
    p0.cols != p {
    return Err("DSEM 維度不一致")
  }
  let ib = match @rt.mat_sub(@rt.Mat::identity(p), b) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  if @rt.mat_inv(ib) is Err(_) {
    return Err(
      "DSEM 同期矩陣 I−B 奇異：存在同期環或不可解方程",
    )
  }
  if @rt.lyap_posdef_cholesky(rf, q) is Err(_) {
    return Err("DSEM 狀態雜訊 Q 非正定")
  }
  if @rt.lyap_posdef_cholesky(rf, r) is Err(_) {
    return Err("DSEM 量測雜訊 R 非正定")
  }
  Ok({ c, b, a, q, h, r, m0, p0, })
}

///|
/// 結構式 → 簡約式：`F=(I−B)⁻¹A`、`c*=(I−B)⁻¹c`、`Q*=(I−B)⁻¹Q(I−B)⁻ᵀ`。
pub fn dsem_reduced_form(model : DsemModel) -> Result[DsemReduced, String] {
  let p = model.c.length()
  let ib = match @rt.mat_sub(@rt.Mat::identity(p), model.b) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let inv = match @rt.mat_inv(ib) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let f = match @rt.mat_mul(inv, model.a) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let c_star = match @rt.mat_vec_mul(inv, model.c) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let iq = match @rt.mat_mul(inv, model.q) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let q_star = match @rt.mat_mul(iq, @rt.mat_transpose(inv)) {
    Ok(m) => mat_sym(m)
    Err(e) => return Err(e)
  }
  Ok({ f, c_star, q_star, })
}

///|
/// 模擬 DSEM；回傳結構雜訊，供「同一杂噪」反事實與 SCM 展開對帳。
pub fn dsem_simulate(
  rf : RegFile16,
  model : DsemModel,
  steps : Int32,
  seed : UInt64,
) -> Result[DsemPath, String] {
  let red = match dsem_reduced_form(model) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let lq = match @rt.lyap_posdef_cholesky(rf, model.q) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  let lr = match @rt.lyap_posdef_cholesky(rf, model.r) {
    Ok(m) => m
    Err(e) => return Err(e)
  }
  if steps <= 0 {
    return Err("DSEM 模擬步數必須為正")
  }
  let ib = @rt.mat_sub(@rt.Mat::identity(model.c.length()), model.b).unwrap()
  let inv = @rt.mat_inv(ib).unwrap()
  let rng = Rng::new(seed)
  let p = model.c.length()
  let m = model.h.rows
  let states : Array[Array[Double]] = []
  let obs : Array[Array[Double]] = []
  let shocks : Array[Array[Double]] = []
  let mut x = model.m0.copy()
  for t = 0; t < steps; t = t + 1 {
    let z : Array[Double] = []
    for j = 0; j < p; j = j + 1 {
      z.push(rng.normal())
    }
    let zeta = @rt.mat_vec_mul(lq, z).unwrap_or(Array::make(p, 0.0))
    let fx = @rt.mat_vec_mul(red.f, x).unwrap_or(Array::make(p, 0.0))
    // 結構雜訊 ζ 必須先經 (I−B)⁻¹ 才是簡約式雜訊 η。
    let eta = @rt.mat_vec_mul(inv, zeta).unwrap_or(Array::make(p, 0.0))
    let xnext : Array[Double] = []
    for j = 0; j < p; j = j + 1 {
      xnext.push(fx[j] + red.c_star[j] + eta[j])
    }
    let zr : Array[Double] = []
    for j = 0; j < m; j = j + 1 {
      zr.push(rng.normal())
    }
    let eps = @rt.mat_vec_mul(lr, zr).unwrap_or(Array::make(m, 0.0))
    let hx = @rt.mat_vec_mul(model.h, xnext).unwrap_or(Array::make(m, 0.0))
    let y : Array[Double] = []
    for j = 0; j < m; j = j + 1 {
      y.push(hx[j] + eps[j])
    }
    states.push(xnext)
    obs.push(y)
    shocks.push(zeta)
    x = xnext
  }
  rf.r15_scm = states[steps - 1][0]
  Ok({ states, observations: obs, structural_shocks: shocks, })
}

///|
/// Kalman 濾波與高斯對數概似；同時輸出預測／濾波共變跡，供比較原理驗證。
pub fn dsem_kalman_filter(
  rf : RegFile16,
  model : DsemModel,
  observations : Array[Array[Double]],
) -> Result[DsemKalman, String] {
  let red = match dsem_reduced_form(model) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let p = model.c.length()
  let m = model.h.rows
  let mut xf = model.m0.copy()
  let mut pf = model.p0
  let mut ll = 0.0
  let filtered : Array[Array[Double]] = []
  let predicted : Array[Array[Double]] = []
  let innovations : Array[Array[Double]] = []
  let pred_tr : Array[Double] = []
  let filt_tr : Array[Double] = []
  let ht = @rt.mat_transpose(model.h)
  let ft = @rt.mat_transpose(red.f)
  let log2pi = 1.8378770664093453
  for y in observations {
    if y.length() != m {
      return Err("Kalman 觀測維度不一致")
    }
    // Predict
    let xp = @rt.mat_vec_mul(red.f, xf).unwrap_or(Array::make(p, 0.0))
    for j = 0; j < p; j = j + 1 {
      xp[j] = xp[j] + red.c_star[j]
    }
    let fp = match @rt.mat_mul(red.f, pf) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let pp = match @rt.mat_mul(fp, ft) {
      Ok(v) => mat_sym(v)
      Err(e) => return Err(e)
    }
    let pp2 = match @rt.mat_add(pp, red.q_star) {
      Ok(v) => mat_sym(v)
      Err(e) => return Err(e)
    }
    // Innovation
    let hx = @rt.mat_vec_mul(model.h, xp).unwrap_or(Array::make(m, 0.0))
    let innov : Array[Double] = []
    for j = 0; j < m; j = j + 1 {
      innov.push(y[j] - hx[j])
    }
    let hp = match @rt.mat_mul(model.h, pp2) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let s0 = match @rt.mat_mul(hp, ht) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let s = match @rt.mat_add(s0, model.r) {
      Ok(v) => mat_sym(v)
      Err(e) => return Err(e)
    }
    let sinv = match @rt.mat_inv(s) {
      Ok(v) => v
      Err(e) => return Err("innovation 共變奇異：" + e)
    }
    let logdet = match spd_logdet(rf, s) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    ll = ll - 0.5 * (m.to_double() * log2pi + logdet + quad_form(sinv, innov))
    // Update
    let pht = match @rt.mat_mul(pp2, ht) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let gain = match @rt.mat_mul(pht, sinv) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let ki = @rt.mat_vec_mul(gain, innov).unwrap_or(Array::make(p, 0.0))
    let xnew : Array[Double] = []
    for j = 0; j < p; j = j + 1 {
      xnew.push(xp[j] + ki[j])
    }
    let kh = match @rt.mat_mul(gain, model.h) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let i_kh = match @rt.mat_sub(@rt.Mat::identity(p), kh) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    // 完整 Joseph 形式：(I−KH)Pp(I−KH)ᵀ + KRKᵀ。
    // 不可只算 (I−KH)Pp 再加 KRKᵀ；那會重複計入一次 KRKᵀ。
    let left = match @rt.mat_mul(i_kh, pp2) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let pf0 = match @rt.mat_mul(left, @rt.mat_transpose(i_kh)) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let kr = match @rt.mat_mul(gain, model.r) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let j2 = match @rt.mat_mul(kr, @rt.mat_transpose(gain)) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    let pf1 = match @rt.mat_add(pf0, j2) {
      Ok(v) => mat_sym(v)
      Err(e) => return Err(e)
    }
    predicted.push(xp)
    filtered.push(xnew)
    innovations.push(innov)
    let mut tr0 = 0.0
    let mut tr1 = 0.0
    for j = 0; j < p; j = j + 1 {
      tr0 = tr0 + pp2.at(j, j)
      tr1 = tr1 + pf1.at(j, j)
    }
    pred_tr.push(tr0)
    filt_tr.push(tr1)
    xf = xnew
    pf = pf1
  }
  rf.r15_scm = ll
  Ok({
    loglik: ll,
    filtered,
    predicted,
    innovations,
    pred_cov_trace: pred_tr,
    filt_cov_trace: filt_tr,
  })
}

///|
/// DSEM 的動態 `do`：在 `do_time` 覆寫狀態，之後沿用同一組簡約式雜訊。
/// 回傳 `(基準路徑, 干預路徑)`。
pub fn dsem_do_path(
  model : DsemModel,
  initial : Array[Double],
  eta : Array[Array[Double]],
  do_time : Int32,
  do_state : Array[Double],
) -> Result[(Array[Array[Double]], Array[Array[Double]]), String] {
  let red = match dsem_reduced_form(model) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  let p = model.c.length()
  if initial.length() != p ||
    do_state.length() != p ||
    do_time < 0 ||
    do_time >= eta.length() {
    return Err("DSEM do 路徑參數無效")
  }
  let base : Array[Array[Double]] = []
  let cf : Array[Array[Double]] = []
  let xb = initial.copy()
  let mut xc = initial.copy()
  for t = 0; t < eta.length(); t = t + 1 {
    let fb = @rt.mat_vec_mul(red.f, xb).unwrap_or(Array::make(p, 0.0))
    for j = 0; j < p; j = j + 1 {
      xb[j] = fb[j] + red.c_star[j] + eta[t][j]
    }
    if t == do_time {
      // 覆寫 α_t 本身；下一期才開始以同一雜訊傳播差異。
      xc = do_state.copy()
    } else {
      let fc = @rt.mat_vec_mul(red.f, xc).unwrap_or(Array::make(p, 0.0))
      for j = 0; j < p; j = j + 1 {
        xc[j] = fc[j] + red.c_star[j] + eta[t][j]
      }
    }
    base.push(xb.copy())
    cf.push(xc.copy())
  }
  Ok((base, cf))
}

///|
/// 把 T 期 DSEM 展開成等價的靜態 SCM（節點按時間排列）。
pub fn dsem_unroll_scm(
  model : DsemModel,
  steps : Int32,
) -> Result[@rt.ScmModel, String] {
  let p = model.c.length()
  let n = p * steps
  if steps <= 0 || n > 1000 {
    return Err("DSEM 展開步數無效或過大")
  }
  let w = @rt.Mat::zeros(n, n)
  let bias : Array[Double] = []
  // 模擬從 α₀=m0 出發；t=0 的方程因此是 α₀=c+Bα₀+A·m0+ζ₀。
  let am0 = @rt.mat_vec_mul(model.a, model.m0).unwrap_or(Array::make(p, 0.0))
  for t = 0; t < steps; t = t + 1 {
    for j = 0; j < p; j = j + 1 {
      bias.push(model.c[j] + (if t == 0 { am0[j] } else { 0.0 }))
    }
    for parent = 0; parent < p; parent = parent + 1 {
      for child = 0; child < p; child = child + 1 {
        // DSEM 的 B[child,parent] 是方程列；SCM 的 weights[parent,child] 是邊向，
        // 兩者互為轉置，這裡做一次顯式轉置，避免靜默錯接。
        w.set(t * p + parent, t * p + child, model.b.at(child, parent))
        if t > 0 {
          w.set((t - 1) * p + parent, t * p + child, model.a.at(child, parent))
        }
      }
    }
  }
  @rt.ScmModel::new(n, w, bias)
}

///|
/// **定理 DSEM1–DSEM5**
///
/// 1. 結構式與簡約式等價；同期有環時 `I−B` 奇異（由反證法拒絕）。
/// 2. T 期 DSEM 展開成 SCM 後，RoB 的 SCM 求值與 DSEM 模擬逐值相同。
/// 3. Kalman  innovation 給出高斯概似；真模型的平均概似優於錯誤噪聲模型。
/// 4. 量測更新使共變跡不增；穩定 F 的動態 do 差異按比較原理衰減。
/// 5. DSEM 不是「有環 SCM」：環只出現在跨期，展開後仍是 DAG。
pub fn theorem_dsem(rf : RegFile16) -> Cert {
  let p = 2
  let b = @rt.Mat::new(2, 2, [0.0, 0.25, 0.0, 0.0]).unwrap()
  let a = @rt.Mat::new(2, 2, [0.45, 0.10, 0.0, 0.35]).unwrap()
  let q = @rt.Mat::new(2, 2, [0.30, 0.05, 0.05, 0.20]).unwrap()
  let h = @rt.Mat::new(2, 2, [1.0, 0.0, 0.0, 1.0]).unwrap()
  let r = @rt.Mat::new(2, 2, [0.15, 0.0, 0.0, 0.15]).unwrap()
  let model = match
    DsemModel::new(
      rf,
      [0.1, -0.05],
      b,
      a,
      q,
      h,
      r,
      [0.0, 0.0],
      @rt.Mat::identity(2),
    ) {
    Ok(m) => m
    Err(e) => return Cert::fail("DSEM 建構失敗：" + e, [])
  }
  let red = match dsem_reduced_form(model) {
    Ok(v) => v
    Err(e) => return Cert::fail("DSEM 簡約式失敗：" + e, [])
  }
  // DSEM1：結構式殘差 = (I−B)α − Aα_prev − c = ζ
  let path = match dsem_simulate(rf, model, 240, 5101) {
    Ok(v) => v
    Err(e) => return Cert::fail("DSEM 模擬失敗：" + e, [])
  }
  let ib = @rt.mat_sub(@rt.Mat::identity(p), b).unwrap()
  let mut structural_err = 0.0
  for t = 0; t < path.states.length(); t = t + 1 {
    let prev = if t == 0 { model.m0 } else { path.states[t - 1] }
    let iba = @rt.mat_vec_mul(ib, path.states[t]).unwrap()
    let ap = @rt.mat_vec_mul(a, prev).unwrap()
    for j = 0; j < p; j = j + 1 {
      let resid = iba[j] - ap[j] - model.c[j]
      let e = (resid - path.structural_shocks[t][j]).abs()
      if e > structural_err {
        structural_err = e
      }
    }
  }
  // DSEM2：展開為 SCM，使用相同結構雜訊逐值對帳
  let unrolled = match dsem_unroll_scm(model, path.states.length()) {
    Ok(v) => v
    Err(e) => return Cert::fail("DSEM 展開失敗：" + e, [])
  }
  let flat_u : Array[Double] = []
  for z in path.structural_shocks {
    for v in z {
      flat_u.push(v)
    }
  }
  let scm_vals = match @rt.scm_eval(rf, unrolled, flat_u) {
    Ok(v) => v
    Err(e) => return Cert::fail("展開 SCM 求值失敗：" + e, [])
  }
  let mut unroll_err = 0.0
  for t = 0; t < path.states.length(); t = t + 1 {
    for j = 0; j < p; j = j + 1 {
      let e = (scm_vals[t * p + j] - path.states[t][j]).abs()
      if e > unroll_err {
        unroll_err = e
      }
    }
  }
  // DSEM3：Kalman 概似，真模型 vs 放大噪聲模型
  let kf = match dsem_kalman_filter(rf, model, path.observations) {
    Ok(v) => v
    Err(e) => return Cert::fail("Kalman 失敗：" + e, [])
  }
  let wrong = match
    DsemModel::new(
      rf,
      model.c,
      b,
      a,
      @rt.Mat::new(2, 2, [0.8, 0.0, 0.0, 0.8]).unwrap(),
      h,
      @rt.Mat::new(2, 2, [0.5, 0.0, 0.0, 0.5]).unwrap(),
      model.m0,
      model.p0,
    ) {
    Ok(v) => v
    Err(e) => return Cert::fail("錯誤模型建構失敗：" + e, [])
  }
  let kf_wrong = match dsem_kalman_filter(rf, wrong, path.observations) {
    Ok(v) => v
    Err(e) => return Cert::fail("錯誤模型 Kalman 失敗：" + e, [])
  }
  // DSEM4：濾波共變跡 ≤ 預測共變跡；do 差異用 ‖F‖₂ 上界
  let mut cov_ok = true
  for t = 0; t < kf.pred_cov_trace.length(); t = t + 1 {
    if kf.filt_cov_trace[t] > kf.pred_cov_trace[t] + 1.0e-9 {
      cov_ok = false
    }
  }
  let eta : Array[Array[Double]] = []
  for t = 0; t < 40; t = t + 1 {
    eta.push([0.0, 0.0])
  }
  let (base, cf) = match dsem_do_path(model, [0.0, 0.0], eta, 5, [2.0, -1.0]) {
    Ok(v) => v
    Err(e) => return Cert::fail("DSEM do 失敗：" + e, [])
  }
  let norm_f = @rt.spectral_norm(rf, red.f, 100).unwrap_or(0.0)
  let mut comparison_ok = true
  let mut decay_ok = true
  let mut initial_gap = 0.0
  let mut final_gap = 0.0
  for t = 0; t < base.length(); t = t + 1 {
    let dx : Array[Double] = []
    for j = 0; j < p; j = j + 1 {
      dx.push(base[t][j] - cf[t][j])
    }
    let gap = @rt.vec_norm2(dx)
    if t == 5 {
      initial_gap = gap
    }
    if t == 5 + 20 {
      final_gap = gap
    }
    if t > 5 {
      let k = t - 5
      let bound = @math.pow(norm_f, k.to_double()) * initial_gap
      if gap > bound + 1.0e-8 {
        comparison_ok = false
      }
    }
  }
  if !(final_gap < initial_gap) {
    decay_ok = false
  }
  // 同期環反例
  let cyclic = DsemModel::new(
    rf,
    [0.0],
    @rt.Mat::new(1, 1, [1.0]).unwrap(),
    @rt.Mat::new(1, 1, [0.2]).unwrap(),
    @rt.Mat::new(1, 1, [1.0]).unwrap(),
    @rt.Mat::new(1, 1, [1.0]).unwrap(),
    @rt.Mat::new(1, 1, [1.0]).unwrap(),
    [0.0],
    @rt.Mat::new(1, 1, [1.0]).unwrap(),
  )
  let cycle_rejected = cyclic is Err(_)
  let holds = structural_err < 1.0e-9 &&
    unroll_err < 1.0e-9 &&
    kf.loglik > kf_wrong.loglik &&
    cov_ok &&
    comparison_ok &&
    decay_ok &&
    cycle_rejected
  {
    holds,
    slack: kf.loglik - kf_wrong.loglik,
    note: "DSEM1 結構殘差=" +
    fmt_fixed(structural_err, 12) +
    "；DSEM2 展開 SCM 誤差=" +
    fmt_fixed(unroll_err, 12) +
    "；DSEM3 loglik 真/錯=" +
    fmt_fixed(kf.loglik, 3) +
    "/" +
    fmt_fixed(kf_wrong.loglik, 3) +
    "；DSEM4 濾波共變不增=" +
    (if cov_ok { "是" } else { "否" }) +
    "、比較界=" +
    (if comparison_ok { "成立" } else { "違反" }) +
    "、do 間隙 " +
    fmt_fixed(initial_gap, 4) +
    "→" +
    fmt_fixed(final_gap, 4) +
    "；DSEM5 同期環拒絕=" +
    (if cycle_rejected { "是" } else { "否" }),
    witness: [structural_err, unroll_err, kf.loglik, kf_wrong.loglik, norm_f],
  }
}
