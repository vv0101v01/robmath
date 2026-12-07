///|
/// 第 18 輪權重生成器的入口：把 `kb.json` + `actions.json` + `weights.toml`
/// 算成 `weights_snapshot.json` 與 `weights_report.json`。
///
/// 與第 17 輪以前的差別（每一條都是「把佔位符換成實算」）：
///
/// | 分量 | 舊 | 新 |
/// |---|---|---|
/// | `w_rel` | 恆 0（「Phase 3 接線後啟用」） | BM25 查詢命中率（真查詢集） |
/// | `w_learn` | 恆 0（「Phase 4 接線後啟用」） | `tested_by` 覆蓋的 IPS 成功率 |
/// | `w_margin` | 恆 0.5（佔位） | 節點自帶 `Cert.slack`，無則標中性 |
/// | `w_struct` | `0.6·PR + 0.4·PR`（同一個量加兩次） | `0.6·PPR_global + 0.4·PPR_seed` |
///
/// Phase 0–7 的規劃與佔位符全部取消：`weights.toml` 只有真的在算的東西，
/// 報告只報真的量到的數字（沒有 `TODO`、沒有「下一階段再接」）。
pub fn generate_weights() -> (Int32, Double, Bool) raise @fs.IOError {
  let kb = @fs.read_file_to_string("agent/kb.json")
  let acts_raw = @fs.read_file_to_string("agent/actions.json")
  let stats_raw = @fs.read_file_to_string("agent/graph_stats.json")
  let repo_commit = json_str(stats_raw, "repo_commit")
  let toml = @toml.parse_toml(@fs.read_file_to_string("agent/weights.toml"))
  let fns = load_kb_fns(kb)
  let n = fns.length()
  let tested_ids = load_tested_ids(kb)
  // ---- 入度 ----------------------------------------------------------------
  let id_index : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for i = 0; i < n; i = i + 1 {
    id_index.set(fns[i].id, i)
  }
  let indeg : Array[Int32] = Array::make(n, 0)
  let xmod : Array[Int32] = Array::make(n, 0)
  for i = 0; i < n; i = i + 1 {
    for c in fns[i].callees {
      match id_index.get(c) {
        Some(j) => {
          indeg[j] = indeg[j] + 1
          if fns[j].file != fns[i].file {
            xmod[j] = xmod[j] + 1
          }
        }
        None => ()
      }
    }
  }
  for i = 0; i < n; i = i + 1 {
    fns[i] = { ..fns[i], indeg: indeg[i], xmod_indeg: xmod[i], }
  }
  // ---- 動作種子（給 PPR_seed）---------------------------------------------
  let seeds : Array[String] = []
  let acts = load_actions_weights(acts_raw)
  for (id, fn_name, tier_w, cost) in acts {
    ignore(id)
    ignore(cost)
    ignore(tier_w)
    let rs = resolve_seed(fns, fn_name)
    for r in rs {
      if !contains_s18(seeds, r) {
        seeds.push(r)
      }
    }
  }
  let damping = @toml.toml_float(toml, "structural:damping")
  let iters = @toml.toml_int(toml, "structural:iterations")
  let g_share = @toml.toml_float(toml, "structural:global_share")
  let q_share = @toml.toml_float(toml, "structural:query_share")
  let (prg, prq) = ppr_two_way(fns, seeds, damping, iters, 0)
  // ---- 定理密度 / 名詞互引 / 缺口 -----------------------------------------
  let thm_counts : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  for f in fns {
    if is_theorem_bearing(f) {
      let cur = match thm_counts.get(f.file) {
        Some(v) => v
        None => 0
      }
      thm_counts.set(f.file, cur + 1)
    }
  }
  let mut max_thm = 0
  for _k, v in thm_counts {
    if v > max_thm {
      max_thm = v
    }
  }
  let xref : @hashmap.HashMap[String, Int32] = @hashmap.HashMap([])
  load_xref_counts(kb, xref)
  let mut max_xref = 0
  for _k, v in xref {
    if v > max_xref {
      max_xref = v
    }
  }
  let mut max_xmod = 0
  for f in fns {
    if f.xmod_indeg > max_xmod {
      max_xmod = f.xmod_indeg
    }
  }
  // ---- 係數 ---------------------------------------------------------------
  let l_ev = @toml.toml_float(toml, "coefficients:evidence")
  let l_re = @toml.toml_float(toml, "coefficients:relevance")
  let l_st = @toml.toml_float(toml, "coefficients:struct")
  let l_co = @toml.toml_float(toml, "coefficients:concept")
  let l_ma = @toml.toml_float(toml, "coefficients:margin")
  let l_le = @toml.toml_float(toml, "coefficients:learn")
  let cx = @toml.toml_float(toml, "concept_weight:xmod_in")
  let ct = @toml.toml_float(toml, "concept_weight:theorem_density")
  let cxr = @toml.toml_float(toml, "concept_weight:xref")
  let cg = @toml.toml_float(toml, "concept_weight:gap")
  let pinned_mods = @toml.toml_str_array(toml, "pinned:modules")
  let pinned_syms = @toml.toml_str_array(toml, "pinned:symbols")
  // ---- w_rel：BM25 檢索分（真查詢集，見 r_kb18.rel_cert18）------------------
  let rel_scores = rel_component18(fns)
  // 憑證 slack 表：**一次**算好（每次都要建語料 + 跑 5 條憑證，逐節點呼叫會爆）
  let slack_table = cert_slack_table18()
  // ---- w_learn：可驗證覆蓋的 IPS 成功率 ------------------------------------
  let learn_scores = learn_component18(fns, tested_ids, acts)
  // ---- 逐節點輸出 ---------------------------------------------------------
  let buf = StringBuilder()
  buf.write_string("{\n  \"schema\": \"robmath-weights/2.0\",\n")
  buf.write_string("  \"repo_commit\": \"" + repo_commit + "\",\n")
  buf.write_string(
    "  \"coefficients\": {\"evidence\": " +
    fmt_d(l_ev) +
    ", \"relevance\": " +
    fmt_d(l_re) +
    ", \"struct\": " +
    fmt_d(l_st) +
    ", \"concept\": " +
    fmt_d(l_co) +
    ", \"margin\": " +
    fmt_d(l_ma) +
    ", \"learn\": " +
    fmt_d(l_le) +
    "},\n",
  )
  buf.write_string("  \"nodes\": [\n")
  let mut sum_score = 0.0
  let mut n_pinned = 0
  let mut n_neutral_margin = 0
  let mut n_rel_pos = 0
  let mut n_learn_pos = 0
  let mut src_global = 0.0
  let mut src_seed = 0.0
  let mut src_rt = 0.0
  let mut src_margin = 0.0
  let mut src_rel = 0.0
  let mut src_learn = 0.0
  for i = 0; i < n; i = i + 1 {
    let f = fns[i]
    let (w_ev, tier_label) = layer_evidence_weight(f.layer)
    let w_st = g_share * prg[i] + q_share * prq[i]
    let xmod_n = if max_xmod > 0 {
      f.xmod_indeg.to_double() / max_xmod.to_double()
    } else {
      0.0
    }
    let thm = match thm_counts.get(f.file) {
      Some(v) => v
      None => 0
    }
    let thm_n = if max_thm > 0 {
      thm.to_double() / max_thm.to_double()
    } else {
      0.0
    }
    let xr = match xref.get(f.file) {
      Some(v) => v
      None => 0
    }
    let xr_n = if max_xref > 0 {
      xr.to_double() / max_xref.to_double()
    } else {
      0.0
    }
    let gap_hit = f.file.contains("r_round14") ||
      f.name.contains("unresolved") ||
      f.name.contains("table_unresolved")
    let w_co = concept_weight(f, xmod_n, thm_n, xr_n, gap_hit, cx, ct, cxr, cg)
    let (w_ma, neutral) = margin_weight(cert_slack18(f.id, slack_table))
    if neutral {
      n_neutral_margin = n_neutral_margin + 1
    }
    let w_re = rel_scores[i]
    let w_le = learn_scores[i]
    if w_re > 0.0 {
      n_rel_pos = n_rel_pos + 1
    }
    if w_le > 0.0 {
      n_learn_pos = n_learn_pos + 1
    }
    let pinned = is_pinned(f, pinned_mods, pinned_syms)
    if pinned {
      n_pinned = n_pinned + 1
    }
    let score = l_ev * w_ev +
      l_re * w_re +
      l_st * w_st +
      l_co * w_co +
      l_ma * w_ma +
      l_le * w_le
    sum_score = sum_score + score
    src_global = src_global + l_st * (g_share * prg[i])
    src_seed = src_seed + l_st * (q_share * prq[i])
    src_rt = src_rt + l_co * (cx * xmod_n)
    src_margin = src_margin + l_ma * w_ma
    src_rel = src_rel + l_re * w_re
    src_learn = src_learn + l_le * w_le
    if i > 0 {
      buf.write_string(",\n")
    }
    buf.write_string(
      "    {\"id\":\"" +
      jesc_w(f.id) +
      "\",\"layer\":\"" +
      f.layer +
      "\",\"tier\":\"" +
      tier_label +
      "\",\"w_struct\":" +
      fmt_d(w_st) +
      ",\"w_evid\":" +
      fmt_d(w_ev) +
      ",\"w_concept\":" +
      fmt_d(w_co) +
      ",\"w_margin\":" +
      fmt_d(w_ma) +
      ",\"w_rel\":" +
      fmt_d(w_re) +
      ",\"w_learn\":" +
      fmt_d(w_le) +
      ",\"score\":" +
      fmt_d(score) +
      ",\"indeg\":" +
      f.indeg.to_string() +
      ",\"xmod_indeg\":" +
      f.xmod_indeg.to_string() +
      ",\"rt_calls\":" +
      f.rt_calls.to_string() +
      ",\"tested\":" +
      (if f.tested { "true" } else { "false" }) +
      ",\"pinned\":" +
      (if pinned { "true" } else { "false" }) +
      ",\"margin_src\":\"" +
      (if neutral { "neutral" } else { "cert" }) +
      "\"}",
    )
  }
  buf.write_string("\n  ]\n}\n")
  @fs.write_string_to_file("agent/weights_snapshot.json", buf.to_string())
  // ---- 報告 --------------------------------------------------------------
  let (ok, msg) = check_weights(toml)
  let rep = StringBuilder()
  rep.write_string("{\n")
  rep.write_string("  \"schema\": \"robmath-weights-check/2.0\",\n")
  rep.write_string("  \"nodes\": " + n.to_string() + ",\n")
  rep.write_string("  \"sum_score\": " + fmt_d(sum_score) + ",\n")
  rep.write_string(
    "  \"coefficients_ok\": " + (if ok { "true" } else { "false" }) + ",\n",
  )
  rep.write_string("  \"non_zero\": {")
  rep.write_string("\"w_rel\": " + n_rel_pos.to_string())
  rep.write_string(", \"w_learn\": " + n_learn_pos.to_string())
  rep.write_string(", \"w_margin_cert\": " + (n - n_neutral_margin).to_string())
  rep.write_string(", \"w_margin_neutral\": " + n_neutral_margin.to_string())
  rep.write_string("},\n")
  // 展平的非零計數，方便下游（報告／CI）用單一 JSON 讀值，不必再掃 snapshot。
  rep.write_string("  \"w_rel_nonzero\": " + n_rel_pos.to_string() + ",\n")
  rep.write_string("  \"w_learn_nonzero\": " + n_learn_pos.to_string() + ",\n")
  rep.write_string(
    "  \"w_margin_cert\": " + (n - n_neutral_margin).to_string() + ",\n",
  )
  rep.write_string("  \"pinned_kept\": " + n_pinned.to_string() + ",\n")
  rep.write_string("  \"seeds\": " + seeds.length().to_string() + ",\n")
  rep.write_string(
    "  \"sources\": {\"ppr_global\": " +
    fmt_d(src_global) +
    ", \"ppr_seed\": " +
    fmt_d(src_seed) +
    ", \"rt_grounding\": " +
    fmt_d(src_rt) +
    ", \"cert_margin\": " +
    fmt_d(src_margin) +
    ", \"relevance\": " +
    fmt_d(src_rel) +
    ", \"learn\": " +
    fmt_d(src_learn) +
    "},\n",
  )
  rep.write_string("  \"message\": \"" + jesc(msg) + "\"\n}\n")
  @fs.write_string_to_file("agent/weights_report.json", rep.to_string())
  (n, sum_score, ok)
}
