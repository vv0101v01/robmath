///|
/// 第十六輪案例（名詞 138–151 各取一則代表憑證；不是一般定理的形式化證明）。
/// 每則案例以「最小可重現輸入 → 執行結果 → 一句觀察」呈現，數值全部由執行產生。
/// 與前面各輪相同：`slack` 為裕度（>0 ⇒ 有餘裕），`note` 為人可讀見證。
pub fn round16_examples(rf : RegFile16) -> Array[(String, Cert)] {
  let _ = rf
  [
    ("ADR138", wadr_positivity_cert16()),
    ("SINKHORN139", sinkhorn_entropic_cert16()),
    ("MEM140", ck_young_cert16()),
    ("SHEAF141", sheaf_glue_cert16()),
    ("MART142", mart_cost_cert16()),
    ("LAP143", lap_energy_cert16()),
    ("RES144", res_semigroup_cert16()),
    ("CTG145", ctg_modal_cert16()),
    ("STSEP146", stsep_commute_cert16()),
    ("SPIKE147", spike_order_cert16()),
    ("FLOW148", rf_straight_cert16()),
    ("HOMO149", homo_harmonic_cert16()),
    ("SCORE150", score_tweedie_cert16()),
    ("FLUCT151", ft_jarzynski_cert16()),
  ]
}

///|
/// 第十六輪案例數（每名詞一則）。
pub fn round16_example_count() -> Int32 {
  round16_examples(RegFile16::new()).length()
}
