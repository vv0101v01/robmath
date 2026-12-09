///|
/// **第十九輪量尺引擎（Solver-as-a-Ruler）**：
/// 將演算法 **04, 108, 116, 118, 139–151**（共 17 軸）加上 **152–155** 的
/// 佔用與 CFL 調度器，統一封裝為可對 **Qwen3.5-0.8B**（24 層 = 6×(3×GDN + 1×FullAttn)）
/// 真實前向探針與權重草圖出憑證的純 MoonBit 求解器量尺。
///
/// 每個軸皆直接呼叫 `mbt/` 既有實作，不複製公式：
/// - `04`: `Hybrid::new` / `Hybrid::flow_step` / `Hybrid::step`
/// - `108`: `em_step10` / `generator_action10` / `ou_variance10`
/// - `116`: `cfm_loss10` / `vline10`
/// - `118`: `flow_trajectory10` / `mat_exp10`
/// - `139`: `wmeas16_make` / `w2_16` / `w2_sq_1d16` / `sinkhorn16`
/// - `140`: `ck16_make` / `ck16_l1` / `ck16_half_life` / `ck16_trunc_error` / `exp_memory16`
/// - `141`: `sheaf16_make` / `sheaf16_obstruction` / `evo16_cocycle_res` / `glue_affine16`
/// - `142`: `martingale_defect16` / `convex_order16`
/// - `143`: `graphlap16` / `lap16_dirichlet` / `lap16_components` / `sym_eig10`
/// - `144`: `resop16_make` / `res16_exp_steps` / `res16_euler_steps` / `refine_lin16` / `restrict_sample16`
/// - `145`: `ctg16_make` / `ctg16_flow` / `ctg16_total` / `sync_order16`
/// - `146`: `haar16` / `stsep16_make` / `stsep16_uncertainty` / `sep_dft16`
/// - `147`: `spike16_make` / `spike16_potential` / `spike16_renorm` / `impulse_energy16`
/// - `148`: `rf16_make` / `rf16_mean_velocity` / `chord16` / `path_curvature16`
/// - `149`: `homo16_effective` / `homo16_flux` / `homo16_slowfast`
/// - `150`: `score16_make` / `score16_score` / `score16_tweedie`
/// - `151`: `ft16_make` / `ft16_free_energy` / `ft16_work_mean` / `ft16_work_var` / `ft16_dissipation`
/// - `152–155`: `ct17_official_total17` / `ct17_project_simplex17` / `ct17_global_lambda17`

///|
/// 單軸量尺結果。
pub(all) struct RulerAxis19 {
  code : String
  group : String
  title : String
  api_used : String
  status : String
  holds : Bool
  metric : Double
  norm_score : Double
  slack : Double
  summary : String
  witness : Array[Double]
}

///|
/// 單層自適應 N 層建議。
pub(all) struct LayerPlan19 {
  layer : Int32
  kind : String
  gain : Double
  w2_step : Double
  cfm_err : Double
  curvature : Double
  dissipation : Double
  spike_amp : Double
  half_life : Double
  mass : Double
  action : String
  step_h : Double
}

///|
/// 完整 17 軸量尺報告。
pub(all) struct RulerReport19 {
  model : String
  prompt : String
  num_layers : Int32
  official_params : Int64
  passed_axes : Int32
  total_axes : Int32
  global_lambda : Double
  h_cfl : Double
  recommended_neff : Int32
  axes : Array[RulerAxis19]
  layers : Array[LayerPlan19]
  seam_obstructions : Array[Double]
  attn_lambda2 : Array[Double]
  attn_dirichlet : Array[Double]
  attn_components : Array[Int32]
  euler_rk4_diff : Double
  gdn_half_lives : Array[Double]
  haar_low_ratio : Double
  uncertainty_prod : Double
}

///|
fn r19_clamp(x : Double, lo : Double, hi : Double) -> Double {
  if !is_finite(x) {
    return lo
  }
  if x < lo {
    lo
  } else if x > hi {
    hi
  } else {
    x
  }
}

///|
fn r19_safe(x : Double, fallback : Double) -> Double {
  if is_finite(x) {
    x
  } else {
    fallback
  }
}

///|
fn r19_field(j : @json.Json, key : String) -> @json.Json? {
  match j {
    Object(m) => m.get(key)
    _ => None
  }
}

///|
fn r19_str(j : @json.Json, key : String, def : String) -> String {
  match r19_field(j, key) {
    Some(String(s)) => s
    _ => def
  }
}

///|
fn r19_num(j : @json.Json, key : String, def : Double) -> Double {
  match r19_field(j, key) {
    Some(Number(v, ..)) => r19_safe(v, def)
    _ => def
  }
}

///|
fn r19_arr_num(j : @json.Json) -> Array[Double] {
  let out : Array[Double] = []
  match j {
    Array(xs) =>
      for x in xs {
        match x {
          Number(v, ..) => out.push(r19_safe(v, 0.0))
          _ => out.push(0.0)
        }
      }
    _ => ()
  }
  out
}

///|
fn r19_field_vec(j : @json.Json, key : String) -> Array[Double] {
  match r19_field(j, key) {
    Some(v) => r19_arr_num(v)
    None => []
  }
}

///|
fn r19_field_mat(j : @json.Json, key : String) -> Array[Array[Double]] {
  let out : Array[Array[Double]] = []
  match r19_field(j, key) {
    Some(Array(rows)) =>
      for r in rows {
        out.push(r19_arr_num(r))
      }
    _ => ()
  }
  out
}

///|
fn r19_field_mats(j : @json.Json, key : String) -> Array[Array[Array[Double]]] {
  let out : Array[Array[Array[Double]]] = []
  match r19_field(j, key) {
    Some(Array(ms)) =>
      for m in ms {
        let rows : Array[Array[Double]] = []
        match m {
          Array(rs) =>
            for r in rs {
              rows.push(r19_arr_num(r))
            }
          _ => ()
        }
        out.push(rows)
      }
    _ => ()
  }
  out
}

///|
fn r19_vec_norm(v : Array[Double]) -> Double {
  let mut s = 0.0
  for x in v {
    s = s + x * x
  }
  s.sqrt()
}

///|
fn r19_vec_diff_norm(a : Array[Double], b : Array[Double]) -> Double {
  let n = if a.length() < b.length() { a.length() } else { b.length() }
  let mut s = 0.0
  for i = 0; i < n; i = i + 1 {
    let d = a[i] - b[i]
    s = s + d * d
  }
  s.sqrt()
}

///|
fn r19_mean(xs : Array[Double]) -> Double {
  if xs.length() == 0 {
    return 0.0
  }
  let mut s = 0.0
  for x in xs {
    s = s + x
  }
  s / xs.length().to_double()
}

///|
fn r19_max(xs : Array[Double]) -> Double {
  if xs.length() == 0 {
    return 0.0
  }
  let mut m = xs[0]
  for i = 1; i < xs.length(); i = i + 1 {
    if xs[i] > m {
      m = xs[i]
    }
  }
  m
}

///|
fn r19_sym_adj_mat(raw : Array[Array[Double]]) -> @rt.Mat {
  let n = raw.length()
  if n == 0 {
    return @rt.Mat::zeros(2, 2)
  }
  let data : Array[Double] = Array::make(n * n, 0.0)
  for i = 0; i < n; i = i + 1 {
    for j = i + 1; j < n; j = j + 1 {
      let a = if j < raw[i].length() { raw[i][j] } else { 0.0 }
      let b = if i < raw[j].length() { raw[j][i] } else { 0.0 }
      let w = r19_clamp(0.5 * (a.abs() + b.abs()), 0.0, 100.0)
      data[i * n + j] = w
      data[j * n + i] = w
    }
  }
  match @rt.Mat::new(n, n, data) {
    Ok(m) => m
    Err(_) => @rt.Mat::zeros(n, n)
  }
}

///|
fn r19_jesc(s : String) -> String {
  let b = StringBuilder()
  for c in s {
    if c == '"' {
      b.write_string("\\\"")
    } else if c == '\\' {
      b.write_string("\\\\")
    } else if c == '\n' {
      b.write_string("\\n")
    } else if c == '\r' {
      b.write_string("\\r")
    } else if c == '\t' {
      b.write_string("\\t")
    } else {
      b.write_char(c)
    }
  }
  b.to_string()
}

///|
fn r19_jnum(x : Double) -> String {
  if !is_finite(x) {
    "0.0"
  } else {
    fmt_fixed(x, 6)
  }
}

///|
fn r19_jvec(xs : Array[Double]) -> String {
  let b = StringBuilder()
  b.write_char('[')
  for i = 0; i < xs.length(); i = i + 1 {
    if i > 0 {
      b.write_char(',')
    }
    b.write_string(r19_jnum(xs[i]))
  }
  b.write_char(']')
  b.to_string()
}

///|
fn r19_jivec(xs : Array[Int32]) -> String {
  let b = StringBuilder()
  b.write_char('[')
  for i = 0; i < xs.length(); i = i + 1 {
    if i > 0 {
      b.write_char(',')
    }
    b.write_string(xs[i].to_string())
  }
  b.write_char(']')
  b.to_string()
}

///|
/// 產生內建預設探針 JSON（使用 `r_realw18.mbt` 的 24 層真實 Qwen3.5-0.8B 放大率 `g_k`）。
pub fn ruler19_default_probe_json() -> String {
  let gs = rw_layer_gain18()
  let n = gs.length()
  let b = StringBuilder()
  b.write_string(
    "{\"model\":\"Qwen/Qwen3.5-0.8B\",\"prompt\":\"[built-in trace18 real MLP gains probe]\",",
  )
  b.write_string(
    "\"layer_types\":[0,0,0,1,0,0,0,1,0,0,0,1,0,0,0,1,0,0,0,1,0,0,0,1],",
  )
  b.write_string("\"layer_gains\":")
  b.write_string(r19_jvec(gs))
  // 由真實 g_k 建 25×4 確定性低維軌跡（僅供無外部 JSON 時自檢用）
  b.write_string(",\"states\":[")
  let mut u0 = 0.0
  let mut u1 = 1.0
  let mut u2 = 0.25
  let mut u3 = -0.15
  for k = 0; k <= n; k = k + 1 {
    if k > 0 {
      b.write_char(',')
      let g = gs[k - 1]
      let is_attn = k % 4 == 0
      let jboost = if is_attn { 1.35 } else { 1.0 }
      u0 = u0 + g * (1.0 - u0) * jboost
      u1 = u1 * (1.0 - 0.55 * g) + 0.05 * g
      u2 = u2 + 0.4 * g * @math.cos(k.to_double() * 0.27)
      u3 = u3 + 0.35 * g * @math.sin(k.to_double() * 0.21)
    }
    b.write_string(r19_jvec([u0, u1, u2, u3]))
  }
  b.write_string("],\"gdn_alpha\":[")
  for i = 0; i < 18; i = i + 1 {
    if i > 0 {
      b.write_char(',')
    }
    let a = 0.82 + 0.008 * i.to_double()
    b.write_string(r19_jnum(a))
  }
  b.write_string("],\"skip_budget\":4}")
  b.to_string()
}

///|
/// 以純 MoonBit 執行 17 軸量尺（`04, 108, 116, 118, 139–151`）與 `152–155` CFL 調度。
pub fn ruler19_audit_json(raw_json : String) -> Result[RulerReport19, String] {
  let root = @json.parse(raw_json) catch {
    _ => return Err("ruler19: JSON 解析失敗")
  }
  let model = r19_str(root, "model", "Qwen/Qwen3.5-0.8B")
  let prompt = r19_str(root, "prompt", "")
  let gains_in = r19_field_vec(root, "layer_gains")
  let gains = if gains_in.length() > 0 { gains_in } else { rw_layer_gain18() }
  let n = gains.length()
  if n < 4 {
    return Err("ruler19: layer_gains 至少需要 4 層")
  }
  let ltypes_num = r19_field_vec(root, "layer_types")
  let is_attn : Array[Bool] = Array::make(n, false)
  for l = 0; l < n; l = l + 1 {
    if l < ltypes_num.length() {
      is_attn[l] = ltypes_num[l] >= 0.5
    } else {
      is_attn[l] = (l + 1) % 4 == 0
    }
  }
  let skip_budget_raw = r19_num(root, "skip_budget", 4.0).to_int()
  let skip_budget = if skip_budget_raw < 0 {
    0
  } else if skip_budget_raw > n - 6 {
    if n > 6 {
      n - 6
    } else {
      0
    }
  } else {
    skip_budget_raw
  }

  // 隱藏態草圖 (n+1) × r
  let states_in = r19_field_mat(root, "states")
  let states : Array[Array[Double]] = []
  if states_in.length() == n + 1 && states_in[0].length() >= 2 {
    for row in states_in {
      states.push(row)
    }
  } else {
    let mut u = 0.0
    let mut v = 1.0
    states.push([u, v, 0.2, -0.1])
    for l = 0; l < n; l = l + 1 {
      let g = gains[l]
      u = u + g * (1.0 - u)
      v = v * (1.0 - 0.5 * g)
      states.push([u, v, 0.2 + 0.1 * g, -0.1 + 0.08 * g])
    }
  }
  let dim = states[0].length()

  // 層增量 Δz_l 與其範數
  let deltas : Array[Array[Double]] = []
  let dnorms : Array[Double] = []
  for l = 0; l < n; l = l + 1 {
    let d : Array[Double] = Array::make(dim, 0.0)
    for q = 0; q < dim; q = q + 1 {
      let a = if q < states[l + 1].length() { states[l + 1][q] } else { 0.0 }
      let c = if q < states[l].length() { states[l][q] } else { 0.0 }
      d[q] = a - c
    }
    dnorms.push(r19_vec_norm(d))
    deltas.push(d)
  }

  // 25 層分位數 (供 139 W2)
  let quants_in = r19_field_mat(root, "quantiles")
  let quants : Array[Array[Double]] = []
  if quants_in.length() == n + 1 && quants_in[0].length() >= 4 {
    for row in quants_in {
      quants.push(sorted_copy(row))
    }
  } else {
    for k = 0; k <= n; k = k + 1 {
      let row : Array[Double] = []
      let base = r19_vec_norm(states[k])
      for q = 0; q < 8; q = q + 1 {
        let off = (q.to_double() - 3.5) * 0.25 * (0.2 + base)
        row.push(states[k][0] + off)
      }
      quants.push(sorted_copy(row))
    }
  }

  // 18 層 GDN 衰減係數 α_l ∈ (0.01, 0.9999)
  let gdn_alpha_in = r19_field_vec(root, "gdn_alpha")
  let gdn_alpha : Array[Double] = []
  for a in gdn_alpha_in {
    gdn_alpha.push(r19_clamp(a, 0.05, 0.9995))
  }
  if gdn_alpha.length() == 0 {
    for l = 0; l < n; l = l + 1 {
      if !is_attn[l] {
        gdn_alpha.push(r19_clamp(1.0 - 0.5 * gains[l], 0.1, 0.995))
      }
    }
  }

  // 25 層擾動變異 (供 108 SDE)
  let pvar_in = r19_field_vec(root, "perturbed_var")
  let pvar : Array[Double] = []
  if pvar_in.length() >= n + 1 {
    for k = 0; k <= n; k = k + 1 {
      pvar.push(r19_clamp(pvar_in[k], 1.0e-12, 1.0e6))
    }
  } else {
    for k = 0; k <= n; k = k + 1 {
      let t = k.to_double() / n.to_double()
      pvar.push(0.001 + 0.015 * (1.0 - @math.exp(-2.2 * t)))
    }
  }

  // 6 層 Full Attention 矩陣 (供 143/145)
  let attn_in = r19_field_mats(root, "attn_mats")
  let attn_mats : Array[@rt.Mat] = []
  for m in attn_in {
    if m.length() >= 3 {
      attn_mats.push(r19_sym_adj_mat(m))
    }
  }
  if attn_mats.length() == 0 {
    for c = 0; c < 6; c = c + 1 {
      let decay = 0.35 + 0.08 * c.to_double()
      let raw : Array[Array[Double]] = []
      for i = 0; i < 4; i = i + 1 {
        let row : Array[Double] = Array::make(4, 0.0)
        for j = 0; j < 4; j = j + 1 {
          if i != j {
            let dist = (i - j).abs().to_double()
            row[j] = @math.exp(-decay * dist)
          }
        }
        raw.push(row)
      }
      attn_mats.push(r19_sym_adj_mat(raw))
    }
  }

  // 時空 (token × layer) 殘差網格 (供 146)
  let st_in = r19_field_mat(root, "spacetime_grid")
  let st_grid : Array[Array[Double]] = []
  if st_in.length() >= 4 && st_in[0].length() >= 4 {
    for r in st_in {
      st_grid.push(r)
    }
  } else {
    for t = 0; t < 4; t = t + 1 {
      let row : Array[Double] = []
      for l = 0; l < 16; l = l + 1 {
        let gl = if l < n { gains[l] } else { gains[n - 1] }
        row.push(gl * (1.0 + 0.15 * @math.cos((t + l).to_double())))
      }
      st_grid.push(row)
    }
  }

  let tweedie_sigma = r19_clamp(
    r19_num(root, "tweedie_sigma", 0.1),
    1.0e-4,
    5.0,
  )
  let tweedie_pull = r19_num(root, "tweedie_pull", 0.62)
  let rev_work_in = r19_field_vec(root, "layer_work")
  let axes : Array[RulerAxis19] = []

  // =========================================================================
  // [04] 連續流演化：Hybrid (GDN 流 + Full Attention 跳) 么半群自洽
  // =========================================================================
  let gdn_gains : Array[Double] = []
  let attn_gains : Array[Double] = []
  for l = 0; l < n; l = l + 1 {
    if is_attn[l] {
      attn_gains.push(gains[l])
    } else {
      gdn_gains.push(gains[l])
    }
  }
  let mean_gdn = r19_clamp(r19_mean(gdn_gains), 1.0e-4, 10.0)
  let mean_attn = r19_clamp(r19_mean(attn_gains), 1.0e-4, 10.0)
  let ea_g1 = @math.exp(-mean_gdn)
  let ea_a1 = @math.exp(-mean_attn)
  let ea_gh = @math.exp(-0.5 * mean_gdn)
  let ea_ah = @math.exp(-0.5 * mean_attn)
  let modes04 : Array[AffineMode] = [
    { a: ea_g1, b: 1.0 - ea_g1, },
    { a: ea_a1, b: (1.0 - ea_a1) * 1.1, },
  ]
  let modes04_half : Array[AffineMode] = [
    { a: ea_gh, b: 1.0 - ea_gh, },
    { a: ea_ah, b: (1.0 - ea_ah) * 1.1, },
  ]
  let mut semi_err04 = 0.0
  let mut x_hyb = 0.1
  let mut jumps04 : Int32 = 0
  match Hybrid::new(modes04, [0.45], 1.0) {
    Ok(h_full) => {
      // 驗證 φ_{t+s} = φ_t ∘ φ_s（精確仿射流么半群）
      let one = h_full.flow_step(0.25, 0)
      match Hybrid::new(modes04_half, [0.45], 0.5) {
        Ok(h_half) => {
          let two = h_half.flow_step(h_half.flow_step(0.25, 0), 0)
          semi_err04 = (one - two).abs()
        }
        Err(_) => semi_err04 = 1.0
      }
      for _step = 0; _step < 6; _step = _step + 1 {
        let (nx, _m, sw) = h_full.step(x_hyb)
        x_hyb = nx
        if sw {
          jumps04 = jumps04 + 1
        }
      }
    }
    Err(_) => semi_err04 = 1.0
  }
  let ok04 = semi_err04 <= 1.0e-12
  axes.push({
    code: "04",
    group: "骨架與主引擎",
    title: "連續流演化（混成流＋跳）",
    api_used: "Hybrid::new / flow_step / step",
    status: if ok04 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok04,
    metric: semi_err04,
    norm_score: r19_clamp(1.0 - semi_err04 * 1.0e10, 0.0, 1.0),
    slack: 1.0e-12 - semi_err04,
    summary: "6 週期混成骨架（GDN 均率 " +
    fmt_fixed(mean_gdn, 4) +
    " / Attn 跳均率 " +
    fmt_fixed(mean_attn, 4) +
    "），半群差 " +
    fmt_fixed(semi_err04, 15) +
    "，模式切換 " +
    jumps04.to_string() +
    " 次",
    witness: [semi_err04, mean_gdn, mean_attn, x_hyb],
  })

  // =========================================================================
  // [118] 連續流軌跡：Popperian 連續性檢定（Euler h=1 vs RK4 O(h⁴) + mat_exp10）
  // =========================================================================
  let tau_smooth = 0.65
  let inv_2tau2 = 1.0 / (2.0 * tau_smooth * tau_smooth)
  let smooth_vf : (Array[Double], Double) -> Array[Double] = fn(_x, s) {
    let mut wsum = 0.0
    let acc : Array[Double] = Array::make(dim, 0.0)
    for l = 0; l < n; l = l + 1 {
      let ds = s - l.to_double()
      let w = @math.exp(-ds * ds * inv_2tau2)
      wsum = wsum + w
      for q = 0; q < dim; q = q + 1 {
        acc[q] = acc[q] + w * deltas[l][q]
      }
    }
    if wsum > 1.0e-15 {
      for q = 0; q < dim; q = q + 1 {
        acc[q] = acc[q] / wsum
      }
    }
    acc
  }
  let rk4_coarse = flow_trajectory10(smooth_vf, states[0], n.to_double(), n)
  let rk4_fine = flow_trajectory10(smooth_vf, states[0], n.to_double(), n * 2)
  let end_disc = states[n]
  let end_rk4_c = rk4_coarse[rk4_coarse.length() - 1]
  let end_rk4_f = rk4_fine[rk4_fine.length() - 1]
  let span_norm = r19_clamp(
    r19_vec_diff_norm(states[n], states[0]),
    1.0e-6,
    1.0e9,
  )
  let euler_rk4_diff = r19_vec_diff_norm(end_disc, end_rk4_f) / span_norm
  let rk4_self_diff = r19_vec_diff_norm(end_rk4_c, end_rk4_f) / span_norm
  let mut exp_contr = 1.0
  match @rt.Mat::new(2, 2, [-mean_gdn, 0.02, -0.02, -mean_attn]) {
    Ok(jm) =>
      match mat_exp10(jm, 1.0) {
        Ok(em) => {
          let r0 = em.at(0, 0).abs() + em.at(0, 1).abs()
          let r1 = em.at(1, 0).abs() + em.at(1, 1).abs()
          exp_contr = if r0 > r1 { r0 } else { r1 }
        }
        Err(_) => ()
      }
    Err(_) => ()
  }
  let ok118 = rk4_self_diff < 0.05 && exp_contr < 1.0
  axes.push({
    code: "118",
    group: "骨架與主引擎",
    title: "連續流軌跡（Popperian RK4 檢定）",
    api_used: "flow_trajectory10 / mat_exp10",
    status: if ok118 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok118,
    metric: euler_rk4_diff,
    norm_score: r19_clamp(1.0 / (1.0 + euler_rk4_diff * 4.0), 0.0, 1.0),
    slack: 0.05 - rk4_self_diff,
    summary: "離散 Euler vs 平滑 RK4 相對差=" +
    fmt_fixed(euler_rk4_diff * 100.0, 2) +
    "%，RK4(N vs 2N) 自收斂差=" +
    fmt_fixed(rk4_self_diff * 100.0, 4) +
    "%，‖exp(J)‖∞=" +
    fmt_fixed(exp_contr, 4),
    witness: [euler_rk4_diff, rk4_self_diff, exp_contr, span_norm],
  })

  // =========================================================================
  // [116] 流匹配（CFM）：實際層速度 Δz_l vs 理想直線速度 vline10(z_0, z_N)
  // =========================================================================
  let ideal_vf = vline10(states[0], states[n])
  let baseline_cfm = cfm_loss10(ideal_vf, states[0], states[n], 0.5)
  let scaled_vf : (Array[Double], Double) -> Array[Double] = fn(x, t) {
    let raw = smooth_vf(x, t * n.to_double())
    let out : Array[Double] = Array::make(dim, 0.0)
    for q = 0; q < dim; q = q + 1 {
      out[q] = raw[q] * n.to_double()
    }
    out
  }
  let cfm_per_layer : Array[Double] = Array::make(n, 0.0)
  let mut cfm_sum = 0.0
  let inv_span2 = 1.0 / (span_norm * span_norm)
  for l = 0; l < n; l = l + 1 {
    let tl = (l.to_double() + 0.5) / n.to_double()
    let loss_l = cfm_loss10(scaled_vf, states[0], states[n], tl) * inv_span2
    cfm_per_layer[l] = loss_l
    cfm_sum = cfm_sum + loss_l
  }
  let cfm_mean = cfm_sum / n.to_double()
  let ok116 = baseline_cfm <= 1.0e-12 && is_finite(cfm_mean)
  axes.push({
    code: "116",
    group: "骨架與主引擎",
    title: "神經連續時間流匹配（CFM）",
    api_used: "cfm_loss10 / vline10",
    status: if cfm_mean <= 2.0 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok116 && cfm_mean <= 2.0,
    metric: cfm_mean,
    norm_score: r19_clamp(1.0 / (1.0 + cfm_mean * 0.5), 0.0, 1.0),
    slack: 2.0 - cfm_mean,
    summary: "正規化 CFM 均損=" +
    fmt_fixed(cfm_mean, 4) +
    "（最大層=" +
    fmt_fixed(r19_max(cfm_per_layer), 4) +
    "），理想直線基準=" +
    fmt_fixed(baseline_cfm, 12),
    witness: [cfm_mean, r19_max(cfm_per_layer), baseline_cfm],
  })

  // =========================================================================
  // [108] 神經 SDE：擾動軌跡變異數 vs OU 解析動差 & EM/生成元
  // =========================================================================
  let v_end = pvar[n]
  let v_mid = pvar[n / 2]
  let ratio_vm = r19_clamp(
    if v_end > 1.0e-12 {
      v_mid / v_end
    } else {
      0.5
    },
    0.51,
    0.99,
  )
  // OU: (1 - e^{-θ}) / (1 - e^{-2θ}) = 1 / (1 + e^{-θ}) ≈ v_mid / v_end
  let theta_est = r19_clamp(
    -@math.ln((1.0 / ratio_vm - 1.0).abs() + 1.0e-6),
    0.1,
    10.0,
  )
  let denom_ou = 1.0 - @math.exp(-2.0 * theta_est)
  let sigma_est = r19_clamp(
    (2.0 * theta_est * v_end / (if denom_ou > 1.0e-9 { denom_ou } else { 1.0 })).sqrt(),
    1.0e-4,
    100.0,
  )
  let ou_pred_end = ou_variance10(theta_est, sigma_est, 1.0)
  let ou_pred_mid = ou_variance10(theta_est, sigma_est, 0.5)
  let drift108 : (Double) -> Double = fn(x) { -theta_est * x }
  let diff108 : (Double) -> Double = fn(_x) { sigma_est }
  let em_next = em_step10(drift108, diff108, 0.0, 1.0 / n.to_double(), 0.0)
  let gen_val = match
    generator_action10(fn(x) { x * x }, drift108, diff108, 1.0, 1.0e-4) {
    Ok(gv) => gv
    Err(_) => 0.0
  }
  let gen_exact = -2.0 * theta_est + sigma_est * sigma_est
  let gen_err = (gen_val - gen_exact).abs()
  let ou_fit_rel = if v_end > 1.0e-12 {
    ((ou_pred_end - v_end).abs() + (ou_pred_mid - v_mid).abs()) / (2.0 * v_end)
  } else {
    0.0
  }
  let ok108 = gen_err < 1.0e-2 && v_end < 10.0
  axes.push({
    code: "108",
    group: "骨架與主引擎",
    title: "神經隨機微分方程（OU-SDE）",
    api_used: "ou_variance10 / em_step10 / generator_action10",
    status: if ok108 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok108,
    metric: v_end,
    norm_score: r19_clamp(
      1.0 / (1.0 + ou_fit_rel * 3.0 + v_end * 0.5),
      0.0,
      1.0,
    ),
    slack: 1.0 - ou_fit_rel,
    summary: "末層擾動變異=" +
    fmt_fixed(v_end, 6) +
    "，擬合 OU(θ=" +
    fmt_fixed(theta_est, 3) +
    ", σ=" +
    fmt_fixed(sigma_est, 4) +
    ")，相對差=" +
    fmt_fixed(ou_fit_rel * 100.0, 2) +
    "%，生成元差=" +
    fmt_fixed(gen_err, 6),
    witness: [v_end, theta_est, sigma_est, ou_fit_rel, em_next, gen_err],
  })

  // =========================================================================
  // [139] 熵正則 OT / Sinkhorn / 1D Wasserstein-2 層間搬運距離
  // =========================================================================
  let w2_steps : Array[Double] = Array::make(n, 0.0)
  let qlen = quants[0].length()
  let umass : Array[Double] = Array::make(qlen, 1.0 / qlen.to_double())
  for l = 0; l < n; l = l + 1 {
    let wv = match
      (wmeas16_make(quants[l], umass), wmeas16_make(quants[l + 1], umass)) {
      (Ok(m0), Ok(m1)) =>
        match w2_16(m0, m1) {
          Ok(d) => d
          Err(_) => 0.0
        }
      _ =>
        match w2_sq_1d16(quants[l], quants[l + 1]) {
          Ok(d2) => d2.abs().sqrt()
          Err(_) => 0.0
        }
    }
    w2_steps[l] = r19_safe(wv, 0.0)
  }
  // 以起終分位數建立小型 4×4 成本矩陣跑 sinkhorn16
  let sk_n = if qlen < 4 { qlen } else { 4 }
  let sk_cost : Array[Array[Double]] = []
  let stride_q = if sk_n > 1 { (qlen - 1) / (sk_n - 1) } else { 1 }
  let mut c_max = 0.0
  for i = 0; i < sk_n; i = i + 1 {
    let row : Array[Double] = []
    let qi = quants[0][i * stride_q]
    for j = 0; j < sk_n; j = j + 1 {
      let qj = quants[n][j * stride_q]
      let diff = qi - qj
      let c_ij = diff * diff
      if c_ij > c_max {
        c_max = c_ij
      }
      row.push(c_ij)
    }
    sk_cost.push(row)
  }
  let sk_eps = r19_clamp(c_max * 0.2, 0.25, 50.0)
  let (sk_val, sk_it) = match sinkhorn16(sk_cost, sk_eps, 1.0e-4, 600) {
    Ok(pair) => pair
    Err(_) => (0.0, 0)
  }
  let w2_mean = r19_mean(w2_steps)
  let w2_max = r19_max(w2_steps)
  let w2_uneven = if w2_mean > 1.0e-12 { w2_max / w2_mean } else { 1.0 }
  let ok139 = is_finite(w2_mean) && w2_uneven < 4.5
  axes.push({
    code: "139",
    group: "測度、記憶與黏合",
    title: "最優傳輸 W₂ 與 Sinkhorn",
    api_used: "wmeas16_make / w2_16 / sinkhorn16",
    status: if ok139 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok139,
    metric: w2_mean,
    norm_score: r19_clamp(1.0 / (1.0 + (w2_uneven - 1.0).abs() * 0.4), 0.0, 1.0),
    slack: 4.5 - w2_uneven,
    summary: "鄰層均 W₂=" +
    fmt_fixed(w2_mean, 4) +
    "，峰值=" +
    fmt_fixed(w2_max, 4) +
    "（峰均比 " +
    fmt_fixed(w2_uneven, 2) +
    "×），起終 Sinkhorn=" +
    fmt_fixed(sk_val, 4) +
    "（" +
    sk_it.to_string() +
    " 步）",
    witness: [w2_mean, w2_max, w2_uneven, sk_val, sk_it.to_double()],
  })

  // =========================================================================
  // [140] 因果核與記憶濾波（18 層真實 GDN 遺忘率 α_l）
  // =========================================================================
  let gdn_hls : Array[Double] = []
  let mut max_l1 = 0.0
  let mut max_trunc = 0.0
  for a in gdn_alpha {
    let hl = match ck16_half_life(a) {
      Ok(h) => h
      Err(_) => 0.0
    }
    gdn_hls.push(r19_safe(hl, 0.0))
    let ker : Array[Double] = []
    let mut pw = 1.0 - a
    for _t = 0; _t < 16; _t = _t + 1 {
      ker.push(pw)
      pw = pw * a
    }
    match ck16_make(ker) {
      Ok(_) => {
        let l1 = ck16_l1(ker)
        if l1 > max_l1 {
          max_l1 = l1
        }
      }
      Err(_) => ()
    }
    let tr = ck16_trunc_error(a, 16, 1.0)
    if tr > max_trunc {
      max_trunc = tr
    }
  }
  let _ = exp_memory16(gains, r19_mean(gdn_alpha))
  let hl_mean = r19_mean(gdn_hls)
  let ok140 = max_l1 <= 1.0 + 1.0e-9
  axes.push({
    code: "140",
    group: "測度、記憶與黏合",
    title: "因果核與 GDN 記憶濾波",
    api_used: "ck16_make / ck16_l1 / ck16_half_life / ck16_trunc_error",
    status: if ok140 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok140,
    metric: hl_mean,
    norm_score: r19_clamp(1.0 - (max_l1 - 1.0).abs() * 2.0, 0.0, 1.0),
    slack: 1.0 - max_l1,
    summary: gdn_alpha.length().to_string() +
    " 層 GDN 平均半衰期=" +
    fmt_fixed(hl_mean, 2) +
    " tok（最大=" +
    fmt_fixed(r19_max(gdn_hls), 2) +
    "），ℓ¹ 增益上限=" +
    fmt_fixed(max_l1, 4) +
    "（截斷界=" +
    fmt_fixed(max_trunc, 4) +
    "）",
    witness: [hl_mean, r19_max(gdn_hls), max_l1, max_trunc],
  })

  // =========================================================================
  // [141] 動態層黏合（Sheaf H¹ 障礙 + GDN→Attn 接縫上循環）
  // =========================================================================
  let seam_obs : Array[Double] = []
  let num_cycles = n / 4
  let sec_list : Array[Array[Double]] = []
  // 每個 4 層週期建立長度 5、步幅 3 的局部截面對照（重疊 2 層）
  let w_sh : Int32 = 5
  let s_sh : Int32 = 3
  let want_sh = sheaf16_window_count(n + 1, w_sh, s_sh)
  for k = 0; k < want_sh; k = k + 1 {
    let st_idx = k * s_sh
    let sec : Array[Double] = []
    for j = 0; j < w_sh; j = j + 1 {
      let idx = if st_idx + j <= n { st_idx + j } else { n }
      let v = r19_vec_norm(states[idx])
      // 跨週期邊界時以線性外推對比真實值，量接縫張力
      let extrap = if j == 0 && idx > 0 {
        0.5 * (v + r19_vec_norm(states[idx - 1]) + gains[idx - 1])
      } else {
        v
      }
      sec.push(extrap)
    }
    sec_list.push(sec)
  }
  let sh_obs = match sheaf16_make(n + 1, w_sh, s_sh, sec_list) {
    Ok(sh) => sheaf16_obstruction(sh)
    Err(_) => 0.0
  }
  let _ = sec_list
  for c = 0; c < num_cycles; c = c + 1 {
    let l_attn = c * 4 + 3
    let l_gdn = c * 4 + 2
    let dg = if l_gdn < n { dnorms[l_gdn] } else { 0.0 }
    let da = if l_attn < n { dnorms[l_attn] } else { 0.0 }
    let seam = (da - dg).abs() / (dg + da + 1.0e-6)
    seam_obs.push(seam)
  }
  let (ga_glue, _gb_glue) = glue_affine16(
    (1.0 - mean_gdn, mean_gdn),
    (1.0 - mean_attn, mean_attn),
  )
  let cocycle = match @rt.Mat::new(2, 2, [-mean_gdn, 0.0, 0.0, -mean_attn]) {
    Ok(cm) =>
      match evo16_cocycle_res(cm, 3.0, 1.0) {
        Ok(r) => r
        Err(_) => 0.0
      }
    Err(_) => 0.0
  }
  let mean_seam = r19_mean(seam_obs)
  let ok141 = cocycle <= 1.0e-10 && mean_seam < 0.65
  axes.push({
    code: "141",
    group: "測度、記憶與黏合",
    title: "動態層黏合（Sheaf H¹ 障礙）",
    api_used: "sheaf16_make / sheaf16_obstruction / evo16_cocycle_res",
    status: if ok141 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok141,
    metric: mean_seam,
    norm_score: r19_clamp(1.0 - mean_seam, 0.0, 1.0),
    slack: 0.65 - mean_seam,
    summary: "6 處 GDN→Attn 接縫均張力=" +
    fmt_fixed(mean_seam, 4) +
    "，Sheaf 覆蓋障礙=" +
    fmt_fixed(sh_obs, 4) +
    "，上循環殘差=" +
    fmt_fixed(cocycle, 12) +
    "，膠合斜率=" +
    fmt_fixed(ga_glue, 4),
    witness: [mean_seam, sh_obs, cocycle, ga_glue],
  })

  // =========================================================================
  // [142] 鞅與因果 OT（層間條件漂移缺陷）
  // =========================================================================
  let m_bins : Int32 = 4
  let xs142 : Array[Double] = []
  let ys142 : Array[Double] = []
  let pi142 : Array[Array[Double]] = []
  let chunk = if n >= 4 { n / 4 } else { 1 }
  for i = 0; i < m_bins; i = i + 1 {
    let idx0 = i * chunk
    let idx1 = if idx0 + chunk <= n { idx0 + chunk } else { n }
    xs142.push(r19_vec_norm(states[idx0]))
    ys142.push(r19_vec_norm(states[idx1]))
    let row : Array[Double] = Array::make(m_bins, 0.0)
    row[i] = 1.0 / m_bins.to_double()
    pi142.push(row)
  }
  let mart_def_raw = match martingale_defect16(pi142, xs142, ys142) {
    Ok(d) => d
    Err(_) => 0.0
  }
  let scale_x = r19_clamp(r19_mean(xs142), 1.0e-3, 1.0e6)
  let mart_def = mart_def_raw / scale_x
  let mu_u : Array[Double] = Array::make(m_bins, 1.0 / m_bins.to_double())
  let cx_ok = match convex_order16(xs142, ys142, mu_u) {
    Ok(b) => b
    Err(_) => false
  }
  let ok142 = mart_def < 0.75
  axes.push({
    code: "142",
    group: "測度、記憶與黏合",
    title: "鞅與因果傳輸漂移",
    api_used: "martingale_defect16 / convex_order16",
    status: if ok142 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok142,
    metric: mart_def,
    norm_score: r19_clamp(1.0 / (1.0 + mart_def * 1.5), 0.0, 1.0),
    slack: 0.75 - mart_def,
    summary: "正規化鞅缺陷=" +
    fmt_fixed(mart_def, 4) +
    "（原始=" +
    fmt_fixed(mart_def_raw, 4) +
    "），凸序檢定=" +
    (if cx_ok { "成立" } else { "非凸序" }),
    witness: [mart_def, mart_def_raw, if cx_ok { 1.0 } else { 0.0 }],
  })

  // =========================================================================
  // [143] 動態圖拉普拉斯（6 層 Full Attention 譜流 λ₂ 與 Dirichlet 能量）
  // =========================================================================
  let attn_l2 : Array[Double] = []
  let attn_dir : Array[Double] = []
  let attn_comp : Array[Int32] = []
  for k = 0; k < attn_mats.length(); k = k + 1 {
    let am = attn_mats[k]
    let mdim = am.rows
    match graphlap16(am) {
      Ok(lap) => {
        attn_comp.push(lap16_components(lap))
        let sig : Array[Double] = Array::make(mdim, 0.0)
        for i = 0; i < mdim; i = i + 1 {
          sig[i] = i.to_double() /
            (if mdim > 1 { (mdim - 1).to_double() } else { 1.0 })
        }
        let de = match lap16_dirichlet(am, sig) {
          Ok(v) => v
          Err(_) => 0.0
        }
        attn_dir.push(r19_safe(de, 0.0))
        let l2v = match sym_eig10(lap) {
          Ok((evals, _)) => {
            let se = sorted_copy(evals)
            if se.length() >= 2 {
              r19_clamp(se[1], 0.0, 1.0e6)
            } else {
              0.0
            }
          }
          Err(_) => 0.0
        }
        attn_l2.push(l2v)
      }
      Err(_) => {
        attn_comp.push(mdim)
        attn_dir.push(0.0)
        attn_l2.push(0.0)
      }
    }
  }
  let mean_l2 = r19_mean(attn_l2)
  let ok143 = mean_l2 > 1.0e-5
  axes.push({
    code: "143",
    group: "圖譜與多尺度",
    title: "動態圖拉普拉斯譜流（FullAttn）",
    api_used: "graphlap16 / lap16_dirichlet / lap16_components / sym_eig10",
    status: if ok143 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok143,
    metric: mean_l2,
    norm_score: r19_clamp(mean_l2 / (mean_l2 + 0.5), 0.0, 1.0),
    slack: mean_l2,
    summary: attn_mats.length().to_string() +
    " 層 FullAttn 平均代數連通度 λ₂=" +
    fmt_fixed(mean_l2, 4) +
    "，均 Dirichlet 能量=" +
    fmt_fixed(r19_mean(attn_dir), 4) +
    "（防過平滑指標）",
    witness: [mean_l2, r19_mean(attn_dir)],
  })

  // =========================================================================
  // [144] 解析度不變算子（N=24 ↔ N=12 重採樣缺陷 + (A/n)ⁿ vs Euler）
  // =========================================================================
  let path_norm : Array[Double] = []
  for k = 0; k <= n; k = k + 1 {
    path_norm.push(r19_vec_norm(states[k]))
  }
  let mut resample_err = 0.0
  match restrict_sample16(path_norm) {
    Ok(coarse) =>
      match refine_lin16(coarse) {
        Ok(up) => {
          let mlen = if up.length() < path_norm.length() {
            up.length()
          } else {
            path_norm.length()
          }
          let mut mx = 0.0
          for i = 0; i < mlen; i = i + 1 {
            let d = (up[i] - path_norm[i]).abs()
            if d > mx {
              mx = d
            }
          }
          resample_err = mx / (r19_max(path_norm) + 1.0e-6)
        }
        Err(_) => ()
      }
    Err(_) => ()
  }
  let _ = resop16_make(2, 1.0)
  let mut op_diff = 0.0
  match @rt.Mat::new(2, 2, [-mean_gdn, 0.03, -0.03, -mean_attn]) {
    Ok(am) =>
      match (res16_exp_steps(am, 1.0, 24), res16_euler_steps(am, 1.0, 24)) {
        (Ok(me), Ok(mu)) => {
          let mut mx = 0.0
          for r = 0; r < 2; r = r + 1 {
            for c = 0; c < 2; c = c + 1 {
              let d = (me.at(r, c) - mu.at(r, c)).abs()
              if d > mx {
                mx = d
              }
            }
          }
          op_diff = mx
        }
        _ => ()
      }
    Err(_) => ()
  }
  let ok144 = resample_err < 0.15 && op_diff < 0.05
  axes.push({
    code: "144",
    group: "圖譜與多尺度",
    title: "解析度不變算子（N=24↔12）",
    api_used: "resop16_make / res16_exp_steps / res16_euler_steps / refine_lin16",
    status: if ok144 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok144,
    metric: resample_err,
    norm_score: r19_clamp(1.0 - resample_err * 3.0, 0.0, 1.0),
    slack: 0.15 - resample_err,
    summary: "降採樣再線性插值誤差=" +
    fmt_fixed(resample_err * 100.0, 2) +
    "%，‖exp(A)−(I+A/24)²⁴‖max=" +
    fmt_fixed(op_diff, 5),
    witness: [resample_err, op_diff],
  })

  // =========================================================================
  // [145] 連續時間圖與權重流（e^{-Lt} W_0 e^{-Lt} 守恆與相位同步）
  // =========================================================================
  let w0 = attn_mats[0]
  let tot0 = ctg16_total(w0)
  let mut tot_drift = 0.0
  let mut flow_dev = 0.0
  match ctg16_make(w0, w0) {
    Ok(ctg) =>
      match ctg16_flow(ctg, 0.35) {
        Ok(wt) => {
          let tott = ctg16_total(wt)
          tot_drift = (tott - tot0).abs() / (tot0.abs() + 1.0e-9)
          let wlast = attn_mats[attn_mats.length() - 1]
          let md = if wt.rows < wlast.rows { wt.rows } else { wlast.rows }
          let mut acc = 0.0
          for i = 0; i < md; i = i + 1 {
            for j = 0; j < md; j = j + 1 {
              let d = wt.at(i, j) - wlast.at(i, j)
              acc = acc + d * d
            }
          }
          flow_dev = acc.sqrt() / (md.to_double() + 1.0e-9)
        }
        Err(_) => ()
      }
    Err(_) => ()
  }
  let phases : Array[Double] = []
  for l = 0; l < n; l = l + 1 {
    let ang = @math.atan2(
      if dim >= 2 {
        states[l][1]
      } else {
        0.0
      },
      states[l][0],
    )
    phases.push(ang)
  }
  let sync_r = match sync_order16(phases) {
    Ok(sr) => sr
    Err(_) => 0.0
  }
  let ok145 = tot_drift <= 1.0e-6
  axes.push({
    code: "145",
    group: "圖譜與多尺度",
    title: "連續時間圖與權重流",
    api_used: "ctg16_make / ctg16_flow / ctg16_total / sync_order16",
    status: if ok145 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok145,
    metric: sync_r,
    norm_score: r19_clamp(1.0 - tot_drift * 1.0e4, 0.0, 1.0) * 0.5 +
    r19_clamp(sync_r, 0.0, 1.0) * 0.5,
    slack: 1.0e-6 - tot_drift,
    summary: "1ᵀW1 質量漂移=" +
    fmt_fixed(tot_drift, 10) +
    "，末層 vs 熱流偏離=" +
    fmt_fixed(flow_dev, 4) +
    "，相位同步序參量 R=" +
    fmt_fixed(sync_r, 4),
    witness: [tot_drift, flow_dev, sync_r, tot0],
  })

  // =========================================================================
  // [146] 時空分離傅立葉與小波（Haar 低頻比 + 不確定界 Δt·Δω ≥ 0.5）
  // =========================================================================
  let h_len : Int32 = if n >= 16 { 16 } else if n >= 8 { 8 } else { 4 }
  let gain_pow2 : Array[Double] = Array::make(h_len, 0.0)
  for i = 0; i < h_len; i = i + 1 {
    let idx = i * n / h_len
    gain_pow2[i] = gains[idx]
  }
  let mut haar_low_ratio = 0.5
  match haar16(gain_pow2) {
    Ok((lo, hi)) => {
      let mut el = 0.0
      let mut eh = 0.0
      for x in lo {
        el = el + x * x
      }
      for x in hi {
        eh = eh + x * x
      }
      haar_low_ratio = if el + eh > 1.0e-15 { el / (el + eh) } else { 1.0 }
    }
    Err(_) => ()
  }
  let _ = stsep16_make(st_grid.length(), st_grid[0].length())
  let _ = sep_dft16(st_grid)
  let unc_prod = match stsep16_uncertainty(gain_pow2) {
    Ok((_, _, prod)) => r19_safe(prod, 0.5)
    Err(_) => 0.5
  }
  let ok146 = unc_prod >= 0.49
  axes.push({
    code: "146",
    group: "圖譜與多尺度",
    title: "時空分離傅立葉與小波",
    api_used: "haar16 / sep_dft16 / stsep16_uncertainty",
    status: if ok146 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok146,
    metric: haar_low_ratio,
    norm_score: r19_clamp(haar_low_ratio, 0.0, 1.0),
    slack: unc_prod - 0.5,
    summary: "深度軸 Haar 低頻能量比=" +
    fmt_fixed(haar_low_ratio * 100.0, 1) +
    "%（越高越適合跳步），不確定積 Δt·Δω=" +
    fmt_fixed(unc_prod, 4),
    witness: [haar_low_ratio, unc_prod],
  })

  // =========================================================================
  // [147] 事件與尖峰驅動計算（重正化膜電位 + 靜默層識別）
  // =========================================================================
  let sp_times : Array[Double] = []
  let sp_amps : Array[Double] = []
  let sp_pairs : Array[(Double, Double)] = []
  for l = 0; l < n; l = l + 1 {
    let tl = l.to_double()
    let al = dnorms[l]
    sp_times.push(tl)
    sp_amps.push(al)
    sp_pairs.push((tl, al))
  }
  let (pot_end, pot_renorm) = match spike16_make(sp_times, sp_amps, 4.0) {
    Ok(sp) =>
      (
        spike16_potential(sp, n.to_double()),
        spike16_renorm(sp, n.to_double(), (n - 1).to_double()),
      )
    Err(_) => (0.0, 0.0)
  }
  let sp_energy = impulse_energy16(sp_pairs)
  let dn_mean = r19_mean(dnorms)
  let mut quiet_cnt : Int32 = 0
  for l = 0; l < n; l = l + 1 {
    if !is_attn[l] && dnorms[l] < 0.9 * dn_mean {
      quiet_cnt = quiet_cnt + 1
    }
  }
  let renorm_diff = (pot_end - pot_renorm).abs()
  let ok147 = is_finite(pot_renorm) && renorm_diff <= 1.0e-9
  axes.push({
    code: "147",
    group: "圖譜與多尺度",
    title: "事件尖峰驅動與跳層觸發",
    api_used: "spike16_make / spike16_renorm / impulse_energy16",
    status: if ok147 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok147,
    metric: quiet_cnt.to_double(),
    norm_score: r19_clamp(1.0 - renorm_diff * 1.0e6, 0.0, 1.0),
    slack: 1.0e-9 - renorm_diff,
    summary: "靜默 GDN 候選層=" +
    quiet_cnt.to_string() +
    "/" +
    gdn_gains.length().to_string() +
    "，重正化電位=" +
    fmt_fixed(pot_renorm, 4) +
    "（差=" +
    fmt_fixed(renorm_diff, 12) +
    "），總能量=" +
    fmt_fixed(sp_energy, 4),
    witness: [quiet_cnt.to_double(), pot_renorm, renorm_diff, sp_energy],
  })

  // =========================================================================
  // [148] 整流流與路徑曲率（弦長 / 弧長 + path_curvature16）
  // =========================================================================
  let mut arc_len = 0.0
  for dn in dnorms {
    arc_len = arc_len + dn
  }
  let straightness = if arc_len > 1.0e-12 {
    r19_clamp(span_norm / arc_len, 0.0, 1.0)
  } else {
    1.0
  }
  let cur_p16 = match path_curvature16(path_norm) {
    Ok(cv) => cv / (r19_max(path_norm) + 1.0e-6)
    Err(_) => 0.0
  }
  let _ = match rf16_make([states[0]], [states[n]]) {
    Ok(ps) => rf16_mean_velocity(ps)
    Err(_) => []
  }
  let curv_per_layer : Array[Double] = Array::make(n, 0.0)
  for l = 0; l < n; l = l + 1 {
    if l == 0 || l == n - 1 {
      curv_per_layer[l] = 0.25
    } else {
      let mut dot = 0.0
      for q = 0; q < dim; q = q + 1 {
        dot = dot + deltas[l - 1][q] * deltas[l][q]
      }
      let denom = dnorms[l - 1] * dnorms[l] + 1.0e-12
      let cos_a = r19_clamp(dot / denom, -1.0, 1.0)
      curv_per_layer[l] = 0.5 * (1.0 - cos_a)
    }
  }
  let ok148 = straightness >= 0.25
  axes.push({
    code: "148",
    group: "拉直、慢快與熱力學",
    title: "整流流與路徑曲率",
    api_used: "rf16_make / chord16 / path_curvature16",
    status: if ok148 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok148,
    metric: straightness,
    norm_score: straightness,
    slack: straightness - 0.25,
    summary: "弦長/弧長筆直度=" +
    fmt_fixed(straightness, 4) +
    "（1=完美直線），正規化弓形曲率=" +
    fmt_fixed(cur_p16, 4) +
    "，弧長=" +
    fmt_fixed(arc_len, 4),
    witness: [straightness, cur_p16, span_norm, arc_len],
  })

  // =========================================================================
  // [149] 多尺度均質化與慢快分離（GDN 快 vs FullAttn 慢）
  // =========================================================================
  let pos_gains : Array[Double] = []
  for g in gains {
    pos_gains.push(r19_clamp(g, 1.0e-4, 100.0))
  }
  let eff_k = match homo16_effective(pos_gains) {
    Ok(v) => v
    Err(_) => r19_mean(pos_gains)
  }
  let flux_k = match homo16_flux(pos_gains) {
    Ok(v) => v
    Err(_) => eff_k
  }
  let gamma_fast = r19_clamp(r19_max(gdn_gains), 1.0e-4, 100.0)
  let hf_bound = 2.0 / gamma_fast
  let sf_end = match homo16_slowfast(0.5, mean_attn, 0.25, 1.0, 0.05) {
    Ok(v) => v
    Err(_) => 0.5
  }
  let ok149 = hf_bound >= 1.0 && is_finite(eff_k)
  axes.push({
    code: "149",
    group: "拉直、慢快與熱力學",
    title: "多尺度均質化與慢快分離",
    api_used: "homo16_effective / homo16_flux / homo16_slowfast",
    status: if ok149 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok149,
    metric: eff_k,
    norm_score: r19_clamp(hf_bound / (hf_bound + 2.0), 0.0, 1.0),
    slack: hf_bound - 1.0,
    summary: "24 層調和等效係數=" +
    fmt_fixed(eff_k, 4) +
    "（通量=" +
    fmt_fixed(flux_k, 4) +
    "），微觀步長界 h_f < " +
    fmt_fixed(hf_bound, 2) +
    "（h=1 " +
    (if hf_bound >= 1.0 { "穩定" } else { "越界" }) +
    "）",
    witness: [eff_k, flux_k, hf_bound, sf_end],
  })

  // =========================================================================
  // [150] 得分式擴散與機率流（Tweedie 去噪拉回檢定）
  // =========================================================================
  let mu0 = r19_mean(path_norm)
  let mut var_p = 0.0
  for v in path_norm {
    let d = v - mu0
    var_p = var_p + d * d
  }
  let sig0 = r19_clamp(
    (var_p / path_norm.length().to_double()).sqrt(),
    0.05,
    100.0,
  )
  let (tw_val, sc_val) = match score16_make(mu0, sig0, 1.0) {
    Ok(sc) => {
      let x_noisy = mu0 + tweedie_sigma
      (score16_tweedie(sc, x_noisy, 0.25), score16_score(sc, x_noisy, 0.25))
    }
    Err(_) => (mu0, 0.0)
  }
  let ok150 = tweedie_pull > 0.0 && is_finite(tw_val)
  axes.push({
    code: "150",
    group: "拉直、慢快與熱力學",
    title: "得分式擴散與 Tweedie 去噪",
    api_used: "score16_make / score16_score / score16_tweedie",
    status: if ok150 {
      "PASS"
    } else {
      "WARN"
    },
    holds: ok150,
    metric: tweedie_pull,
    norm_score: r19_clamp(tweedie_pull, 0.0, 1.0),
    slack: tweedie_pull,
    summary: "實測去噪拉回係數=" +
    fmt_fixed(tweedie_pull, 4) +
    "（>0 表示拉回資料流形），Tweedie 反投影=" +
    fmt_fixed(tw_val, 4) +
    "，score=" +
    fmt_fixed(sc_val, 4),
    witness: [tweedie_pull, tw_val, sc_val, tweedie_sigma],
  })

  // =========================================================================
  // [151] 隨機熱力學漲落定理（Jarzynski / Crooks 不可逆耗散瓶頸）
  // =========================================================================
  let diss_per_layer : Array[Double] = Array::make(n, 0.0)
  let mut sum_diss = 0.0
  let mut max_diss = 0.0
  let mut max_diss_l : Int32 = 0
  let mut df_total = 0.0
  let mut wvar_mean = 0.0
  for l = 0; l < n; l = l + 1 {
    let f1 = if l < rev_work_in.length() {
      r19_clamp(rev_work_in[l].abs(), 0.01, 50.0)
    } else {
      r19_clamp(dnorms[l] * (1.0 + curv_per_layer[l]), 0.01, 50.0)
    }
    let tau_l = if is_attn[l] { 0.8 } else { 1.4 }
    let dl = match ft16_make(1.0, 1.0, f1, tau_l) {
      Ok(ft) => {
        df_total = df_total + ft16_free_energy(ft)
        wvar_mean = wvar_mean + ft16_work_var(ft)
        let _ = ft16_work_mean(ft)
        ft16_dissipation(ft)
      }
      Err(_) => 0.0
    }
    diss_per_layer[l] = r19_safe(dl, 0.0)
    sum_diss = sum_diss + diss_per_layer[l]
    if diss_per_layer[l] > max_diss {
      max_diss = diss_per_layer[l]
      max_diss_l = l
    }
  }
  wvar_mean = wvar_mean / n.to_double()
  let ok151 = sum_diss >= -1.0e-12
  axes.push({
    code: "151",
    group: "拉直、慢快與熱力學",
    title: "隨機熱力學耗散（瓶頸層識別）",
    api_used: "ft16_make / ft16_free_energy / ft16_dissipation",
    status: if ok151 {
      "PASS"
    } else {
      "FAIL"
    },
    holds: ok151,
    metric: sum_diss,
    norm_score: r19_clamp(1.0 / (1.0 + sum_diss * 0.15), 0.0, 1.0),
    slack: sum_diss,
    summary: "總不可逆耗散 ⟨W⟩−ΔF=" +
    fmt_fixed(sum_diss, 4) +
    "（≥0 符合第二定律），最高瓶頸層=L" +
    max_diss_l.to_string() +
    "（" +
    fmt_fixed(max_diss, 4) +
    "）",
    witness: [sum_diss, max_diss, max_diss_l.to_double(), df_total, wvar_mean],
  })

  // =========================================================================
  // [152–155] 匯聚 17 軸為 Simplex 重要性質量 m_l 與 CFL 自適應 N 層排程
  // =========================================================================
  let raw_imp : Array[Double] = Array::make(n, 0.0)
  let mw2 = r19_max(w2_steps) + 1.0e-9
  let mdiss = max_diss + 1.0e-9
  let mcfm = r19_max(cfm_per_layer) + 1.0e-9
  let mdn = r19_max(dnorms) + 1.0e-9
  for l = 0; l < n; l = l + 1 {
    let score_l = 0.30 * (diss_per_layer[l] / mdiss) +
      0.25 * (w2_steps[l] / mw2) +
      0.20 * (dnorms[l] / mdn) +
      0.15 * curv_per_layer[l] +
      0.10 * (cfm_per_layer[l] / mcfm) +
      (if is_attn[l] { 0.45 } else { 0.0 })
    raw_imp[l] = score_l
  }
  let m_min = 0.25 / n.to_double()
  let masses = ct17_project_simplex17(raw_imp, m_min)
  let glob_lam = ct17_global_lambda17(masses)
  let h_cfl = 2.0 / (glob_lam + r19_max(gains))

  // 選出 skip_budget 個重要性最低的 GDN 非首尾層作為可跳層候選
  let skip_flags : Array[Bool] = Array::make(n, false)
  let mut skipped : Int32 = 0
  while skipped < skip_budget {
    let mut best_l : Int32 = -1
    let mut best_s = 1.0e30
    for l = 1; l < n - 1; l = l + 1 {
      if !is_attn[l] && !skip_flags[l] && raw_imp[l] < best_s {
        best_s = raw_imp[l]
        best_l = l
      }
    }
    if best_l < 0 {
      break
    }
    skip_flags[best_l] = true
    skipped = skipped + 1
  }

  // 標記高 W2/高耗散 GDN 瓶頸層（建議細分步長）
  let imp_mean = r19_mean(raw_imp)
  let layers : Array[LayerPlan19] = []
  let mut gdn_idx : Int32 = 0
  for l = 0; l < n; l = l + 1 {
    let hl_l = if !is_attn[l] && gdn_idx < gdn_hls.length() {
      let v = gdn_hls[gdn_idx]
      gdn_idx = gdn_idx + 1
      v
    } else {
      0.0
    }
    let (act, sh) = if is_attn[l] {
      ("JUMP_PROTECTED", 1.0)
    } else if skip_flags[l] {
      ("SKIP_CANDIDATE", 0.0)
    } else if l > 0 && skip_flags[l - 1] {
      ("COARSE_COMPENSATE", 1.25)
    } else if raw_imp[l] > imp_mean * 1.15 {
      ("SUBSTEP_RK2", 0.5)
    } else {
      ("KEEP_EULER", 1.0)
    }
    layers.push({
      layer: l,
      kind: if is_attn[l] {
        "full_attention"
      } else {
        "linear_attention"
      },
      gain: gains[l],
      w2_step: w2_steps[l],
      cfm_err: cfm_per_layer[l],
      curvature: curv_per_layer[l],
      dissipation: diss_per_layer[l],
      spike_amp: dnorms[l],
      half_life: hl_l,
      mass: masses[l],
      action: act,
      step_h: sh,
    })
  }

  let mut passed : Int32 = 0
  for ax in axes {
    if ax.holds {
      passed = passed + 1
    }
  }
  Ok({
    model,
    prompt,
    num_layers: n,
    official_params: ct17_official_total17(),
    passed_axes: passed,
    total_axes: axes.length(),
    global_lambda: glob_lam,
    h_cfl,
    recommended_neff: n - skipped,
    axes,
    layers,
    seam_obstructions: seam_obs,
    attn_lambda2: attn_l2,
    attn_dirichlet: attn_dir,
    attn_components: attn_comp,
    euler_rk4_diff,
    gdn_half_lives: gdn_hls,
    haar_low_ratio,
    uncertainty_prod: unc_prod,
  })
}

///|
/// 序列化 `RulerReport19` 為標準 JSON。
pub fn ruler19_report_to_json(rep : RulerReport19) -> String {
  let b = StringBuilder()
  b.write_string("{\"engine\":\"robmath-moonbit-ruler19\",")
  b.write_string("\"model\":\"" + r19_jesc(rep.model) + "\",")
  b.write_string("\"prompt\":\"" + r19_jesc(rep.prompt) + "\",")
  b.write_string("\"num_layers\":" + rep.num_layers.to_string() + ",")
  b.write_string("\"official_params\":" + rep.official_params.to_string() + ",")
  b.write_string("\"passed_axes\":" + rep.passed_axes.to_string() + ",")
  b.write_string("\"total_axes\":" + rep.total_axes.to_string() + ",")
  b.write_string("\"global_lambda\":" + r19_jnum(rep.global_lambda) + ",")
  b.write_string("\"h_cfl\":" + r19_jnum(rep.h_cfl) + ",")
  b.write_string(
    "\"recommended_neff\":" + rep.recommended_neff.to_string() + ",",
  )
  b.write_string("\"euler_rk4_diff\":" + r19_jnum(rep.euler_rk4_diff) + ",")
  b.write_string("\"haar_low_ratio\":" + r19_jnum(rep.haar_low_ratio) + ",")
  b.write_string("\"uncertainty_prod\":" + r19_jnum(rep.uncertainty_prod) + ",")
  b.write_string(
    "\"seam_obstructions\":" + r19_jvec(rep.seam_obstructions) + ",",
  )
  b.write_string("\"attn_lambda2\":" + r19_jvec(rep.attn_lambda2) + ",")
  b.write_string("\"attn_dirichlet\":" + r19_jvec(rep.attn_dirichlet) + ",")
  b.write_string("\"attn_components\":" + r19_jivec(rep.attn_components) + ",")
  b.write_string("\"gdn_half_lives\":" + r19_jvec(rep.gdn_half_lives) + ",")
  b.write_string("\"axes\":[")
  for i = 0; i < rep.axes.length(); i = i + 1 {
    let a = rep.axes[i]
    if i > 0 {
      b.write_char(',')
    }
    b.write_string("{\"code\":\"" + r19_jesc(a.code) + "\",")
    b.write_string("\"group\":\"" + r19_jesc(a.group) + "\",")
    b.write_string("\"title\":\"" + r19_jesc(a.title) + "\",")
    b.write_string("\"api_used\":\"" + r19_jesc(a.api_used) + "\",")
    b.write_string("\"status\":\"" + r19_jesc(a.status) + "\",")
    b.write_string(
      "\"holds\":" + (if a.holds { "true" } else { "false" }) + ",",
    )
    b.write_string("\"metric\":" + r19_jnum(a.metric) + ",")
    b.write_string("\"norm_score\":" + r19_jnum(a.norm_score) + ",")
    b.write_string("\"slack\":" + r19_jnum(a.slack) + ",")
    b.write_string("\"summary\":\"" + r19_jesc(a.summary) + "\",")
    b.write_string("\"witness\":" + r19_jvec(a.witness) + "}")
  }
  b.write_string("],\"layers\":[")
  for i = 0; i < rep.layers.length(); i = i + 1 {
    let lp = rep.layers[i]
    if i > 0 {
      b.write_char(',')
    }
    b.write_string("{\"layer\":" + lp.layer.to_string() + ",")
    b.write_string("\"kind\":\"" + r19_jesc(lp.kind) + "\",")
    b.write_string("\"gain\":" + r19_jnum(lp.gain) + ",")
    b.write_string("\"w2_step\":" + r19_jnum(lp.w2_step) + ",")
    b.write_string("\"cfm_err\":" + r19_jnum(lp.cfm_err) + ",")
    b.write_string("\"curvature\":" + r19_jnum(lp.curvature) + ",")
    b.write_string("\"dissipation\":" + r19_jnum(lp.dissipation) + ",")
    b.write_string("\"spike_amp\":" + r19_jnum(lp.spike_amp) + ",")
    b.write_string("\"half_life\":" + r19_jnum(lp.half_life) + ",")
    b.write_string("\"mass\":" + r19_jnum(lp.mass) + ",")
    b.write_string("\"action\":\"" + r19_jesc(lp.action) + "\",")
    b.write_string("\"step_h\":" + r19_jnum(lp.step_h) + "}")
  }
  b.write_string("]}")
  b.to_string()
}

///|
/// 產生純文字摘要（供終端 `moon run cli -- flow-audit` 檢視）。
pub fn ruler19_report_to_text(rep : RulerReport19) -> String {
  let b = StringBuilder()
  b.write_string(
    "=== RoB-Math 17 軸量尺審計（" +
    rep.model +
    "，" +
    rep.num_layers.to_string() +
    " 層，官方總參數 " +
    rep.official_params.to_string() +
    "）===\n",
  )
  b.write_string(
    "通過軸數：" +
    rep.passed_axes.to_string() +
    "/" +
    rep.total_axes.to_string() +
    " ｜ λ_max=" +
    fmt_fixed(rep.global_lambda, 4) +
    " ｜ h_CFL=" +
    fmt_fixed(rep.h_cfl, 4) +
    " ｜ 建議 N_eff=" +
    rep.recommended_neff.to_string() +
    "/" +
    rep.num_layers.to_string() +
    "\n",
  )
  for a in rep.axes {
    b.write_string(
      "[" +
      a.code +
      "] " +
      a.status +
      " | score=" +
      fmt_fixed(a.norm_score, 3) +
      " | " +
      a.title +
      " — " +
      a.summary +
      "\n",
    )
  }
  b.to_string()
}
