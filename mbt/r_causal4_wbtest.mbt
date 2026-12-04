///|
/// 名詞 49–51 的直接測試（定理之外再鎖定 API 邊界與錯誤路徑）。

///|
test "SCM：觀測、干預、後門、反事實" {
  let rf = RegFile16::new()
  let model = scm_confounded_model(0.8, 1.5, 2.0)
  assert_eq(@rt.scm_topo_sort(rf, model).unwrap(), [0, 1, 2])
  let data = scm_simulate(rf, model, 1000, 49).unwrap()
  assert_eq(data.observed.length(), 1000)
  assert_true(
    (scm_interventional_effect(rf, model, data, 1, 2, 0.0, 1.0).unwrap() - 1.5).abs() <
    1.0e-12,
  )
  assert_true((scm_observational_slope(data).unwrap() - 1.5).abs() > 0.1)
  assert_true(
    (scm_backdoor_gformula(data, 0, 1, 2).unwrap() - 1.5).abs() < 0.15,
  )
  let row = data.observed[0]
  let (same, changed) = scm_counterfactual_contrast(
    rf,
    model,
    row,
    1,
    2,
    row[1] + 1.0,
  ).unwrap()
  assert_true((same - row[2]).abs() < 1.0e-12)
  assert_true((changed - row[2] - 1.5).abs() < 1.0e-12)
  assert_true(theorem_scm(rf).holds)
}

///|
test "2SLS：Wald 等價、弱工具與 Sargan" {
  let rf = RegFile16::new()
  let data = c4_iv_sample(1200, 1.25, 1.0, 50, false, false).unwrap()
  let fit = two_stage_least_squares(data).unwrap()
  let wald = wald_iv(data.y, data.endog[0], data.instruments[0]).unwrap()
  assert_true((fit.beta[1] - wald).abs() < 1.0e-9)
  assert_true(fit.first_stage_f[0] > 10.0)
  assert_eq(fit.sargan_df, 0)
  assert_eq(fit.beta.length(), 2)
  assert_eq(fit.hc0_se.length(), 2)
  assert_true(fit.hc0_se[1] > 0.0)
  // 階條件：工具少於內生變數必須拒絕
  let bad = IvData::new(data.y, [data.endog[0], data.endog[0]], [
    data.instruments[0],
  ])
  assert_true(bad is Err(_))
  assert_true(theorem_two_sls(rf).holds)
}

///|
test "DSEM：簡約式、展開 SCM、Kalman 與動態 do" {
  let rf = RegFile16::new()
  let b = @rt.Mat::new(2, 2, [0.0, 0.25, 0.0, 0.0]).unwrap()
  let a = @rt.Mat::new(2, 2, [0.45, 0.10, 0.0, 0.35]).unwrap()
  let q = @rt.Mat::new(2, 2, [0.30, 0.05, 0.05, 0.20]).unwrap()
  let h = @rt.Mat::identity(2)
  let r = @rt.Mat::new(2, 2, [0.15, 0.0, 0.0, 0.15]).unwrap()
  let model = DsemModel::new(
    rf,
    [0.1, -0.05],
    b,
    a,
    q,
    h,
    r,
    [0.0, 0.0],
    @rt.Mat::identity(2),
  ).unwrap()
  let red = dsem_reduced_form(model).unwrap()
  assert_true((red.c_star[0] - (0.1 + 0.25 * -0.05)).abs() < 1.0e-12)
  let path = dsem_simulate(rf, model, 80, 51).unwrap()
  assert_eq(path.states.length(), 80)
  let kf = dsem_kalman_filter(rf, model, path.observations).unwrap()
  assert_true(kf.loglik == kf.loglik)
  assert_eq(kf.filtered.length(), 80)
  for t = 0; t < 80; t = t + 1 {
    assert_true(kf.filt_cov_trace[t] <= kf.pred_cov_trace[t] + 1.0e-9)
  }
  let unrolled = dsem_unroll_scm(model, 80).unwrap()
  let flat : Array[Double] = []
  for z in path.structural_shocks {
    for v in z {
      flat.push(v)
    }
  }
  let sv = @rt.scm_eval(rf, unrolled, flat).unwrap()
  assert_true((sv[159] - path.states[79][1]).abs() < 1.0e-9)
  let eta = Array::make(20, [0.0, 0.0])
  let (base, cf) = dsem_do_path(model, [0.0, 0.0], eta, 5, [1.0, 1.0]).unwrap()
  assert_eq(base.length(), 20)
  assert_eq(cf[5], [1.0, 1.0])
  assert_true(theorem_dsem(rf).holds)
}

///|
test "DSEM：同期環與維度錯誤被拒絕" {
  let rf = RegFile16::new()
  let one = @rt.Mat::new(1, 1, [1.0]).unwrap()
  let bad = DsemModel::new(rf, [0.0], one, one, one, one, one, [0.0], one)
  assert_true(bad is Err(_))
  let zero = @rt.Mat::new(1, 1, [0.0]).unwrap()
  let qbad = DsemModel::new(rf, [0.0], zero, one, zero, one, one, [0.0], one)
  assert_true(qbad is Err(_))
}

///|
test "2SLS 結構殘差使用實際 X 而非投影 X̂" {
  let data = c4_iv_sample(400, 1.25, 1.0, 777, true, false).unwrap()
  let fit = two_stage_least_squares(data).unwrap()
  let mut worst = 0.0
  for i = 0; i < data.y.length(); i = i + 1 {
    let pred = fit.beta[0] + fit.beta[1] * data.endog[0][i]
    let e1 = (fit.fitted[i] - pred).abs()
    let e2 = (fit.residuals[i] - (data.y[i] - pred)).abs()
    if e1 > worst {
      worst = e1
    }
    if e2 > worst {
      worst = e2
    }
  }
  assert_true(worst < 1.0e-12)
}

///|
test "DSEM 非零初始 m0 展開 SCM 仍逐值一致" {
  let rf = RegFile16::new()
  let b = @rt.Mat::new(2, 2, [0.0, 0.25, 0.0, 0.0]).unwrap()
  let a = @rt.Mat::new(2, 2, [0.45, 0.10, 0.0, 0.35]).unwrap()
  let q = @rt.Mat::new(2, 2, [0.30, 0.05, 0.05, 0.20]).unwrap()
  let h = @rt.Mat::identity(2)
  let r = @rt.Mat::new(2, 2, [0.15, 0.0, 0.0, 0.15]).unwrap()
  let m0 = [1.0, -1.0]
  let model = DsemModel::new(
    rf,
    [0.1, -0.05],
    b,
    a,
    q,
    h,
    r,
    m0,
    @rt.Mat::identity(2),
  ).unwrap()
  let path = dsem_simulate(rf, model, 12, 808).unwrap()
  let unrolled = dsem_unroll_scm(model, 12).unwrap()
  let flat : Array[Double] = []
  for z in path.structural_shocks {
    for v in z {
      flat.push(v)
    }
  }
  let sv = @rt.scm_eval(rf, unrolled, flat).unwrap()
  let mut worst = 0.0
  for t = 0; t < 12; t = t + 1 {
    for j = 0; j < 2; j = j + 1 {
      let e = (sv[t * 2 + j] - path.states[t][j]).abs()
      if e > worst {
        worst = e
      }
    }
  }
  if !(worst < 1.0e-9) {
    fail("nonzero m0 unroll error=" + worst.to_string())
  }
}
