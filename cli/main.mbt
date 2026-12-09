///|
/// RoB-Math 命令列介面
///
/// 用法： `moon run robmath/cli -- <子命令>`
///   report   完整 Markdown 報告（預設，含 151 個名詞）
///   req      151 個數學名詞的需求總表
///   theorems 全部定理與裕度
///   logic    K₃ / Ł₃ / B₄ 邏輯表
///   entropy  熵與資訊不等式掃描
///   info16   名詞 16–18：KL / 條件互資訊 / 交互資訊
///   lyap19   名詞 19–21：CLF / VLF / MLF
///   cbf22    名詞 22–24：零級 / 指數 / 高階 CBF
///   hinf25   名詞 25–27：H∞ / 迴圈變換 / L₂ 小增益
///   temp28   名詞 28–30：LTL / CTL / STL
///   zono31   名詞 31：Zonotope 集合傳播
///   reach34  名詞 34–36：前向 / 後向可達集與可控性
///   inv37    名詞 37–39：歸納不變量 / 前向不變 / 控制不變
///   lip40    名詞 40–42：全域 / 局部 / 單側 Lipschitz
///   risk43   名詞 43–45：邊際 / 條件覆蓋率與選擇性風險
///   causal49 名詞 49–51：SCM / 2SLS / DSEM
///   limits4  第 1–3 回合 18 個已知限制的打通
///   report4  第四輪 Markdown 報告（含函式／依賴／定理表）
///   arch5    名詞 46–48（精煉／Π／Σ 型別）與第 5 輪跨回合結構編排定理
///   report5  第五輪 Markdown 報告（含跨回合結構支柱、函式表、除債表）
///   round6   名詞 52–68（代數與非古典邏輯／混成與 Markov 轉變／條件熵族／不可判定邊界／可行域／泛化與定向互資訊）
///   report6  第六輪 Markdown 報告（含 17 個名詞總覽表、函式表、審計表）
///   bb       Busy Beaver BB(1..4)
///   bb5      Busy Beaver S(5)=47,176,870 實跑驗證
///   kernel   安全核（最大受控不變集）
///   reach    可達性精度
///   pareto   Pareto 前緣
///   feasible 可行性（Farkas / KKT）
///   round8   名詞 85–102 的案例
///   report8  第八輪報告
///   round10  名詞 103–119：第十輪 17 個案例
///   report10 第十輪報告
///   round11  名詞 120–137：第十一輪 18 個案例
///   round12  第十二輪 13 條方法憑證（打通第 2–11 回合限制）
///   report12 第十二輪報告（含未打通清單與除債表）
///   round13  第十三輪 16 條 `moon prove` 機械證明契約清單
///   report13 第十三輪報告（形式證明語彙、trusted surface、U1–U6 進度）
///   proof-status 第十三輪證明的雜湊綁定狀態（BoundToSource / StaleHash / UnverifiedCache）
///   round14  第十四輪五條路線（靜態分析器／結式／不變量迴圈／ℚ[ε] 代數／內點法）
///   report14 第十四輪報告（U1–U6 逐條對照與 trusted surface）
///   round16  名詞 138–151：第十六輪 14 個案例
///   round17  名詞 152–154：第十七輪 8 個案例（連續時間 Transformer／權重佔用）
///   adapt17  名詞 155：變質量／自適應場（動態調度下吸引域不變、收斂更快）
///   report18 第十八輪報告（權重重算、證明誠實降級）
///   report17 第十七輪報告
///   report16 第十六輪報告（權重空間的偏微分、幾何與隨機分析）
///   timing   多功效計時器自檢（真實時鐘／虛擬時鐘、統計、自適應量測）並量測代表核心
///   round15 第十五輪六條案例
///   report15 第十五輪報告（U1–U6 與效能）
///   sdp-export <0..5> 匯出內建 SOS 問題
///   sdp-verify <0..5> <solution.json> 驗證內建問題候選
///   sdp-verify-file <problem.json> <solution.json> 驗證自訂問題候選
///   report11 第十一輪報告
///   round7   名詞 69–84 的數值案例
///   report7  第七輪報告
///   suite    定理案例套件統計

///|
/// 解析內建 SDP 案例序號；缺失或格式錯誤回 -1。
fn parse_int_arg(args : Array[String], i : Int32) -> Int32 {
  if i >= args.length() {
    return -1
  }
  match args[i] {
    "0" => 0
    "1" => 1
    "2" => 2
    "3" => 3
    "4" => 4
    "5" => 5
    _ => -1
  }
}

///|
async fn main {
  let args = @env.args()
  let cmd = if args.length() > 1 { args[1] } else { "report" }
  let rf = @rt.RegFile16::new()
  // 第十三輪證明的雜湊綁定狀態（每次執行重新讀取 `proof/` 與報告檔）
  let binding = @mbt.proof13_status_live() catch {
    _ => @mbt.ProofBinding::UnverifiedCache
  }
  match cmd {
    "report" => println(@mbt.render_report())
    "report4" => println(@mbt.render_report4())
    "report5" => println(@mbt.render_report5())
    "report6" => println(@mbt.render_report6())
    "report7" => println(@mbt.render_report7())
    "report8" => println(@mbt.render_report8())
    "report10" => println(@mbt.render_report10(binding))
    "report11" => println(@mbt.render_report11(binding))
    "round12" =>
      for item in @mbt.round12_methods() {
        println(item.0 + " " + item.1.line())
      }
    "report12" => println(@mbt.render_report12(binding))
    "round13" =>
      for item in @mbt.proof_items13(binding) {
        println(
          item.name +
          "\t" +
          item.statement +
          "\t goals=" +
          item.goals.to_string() +
          (if item.proved { "\t proved" } else { "\t UNPROVED" }),
        )
      }
    "report13" => println(@mbt.render_report13(binding))
    "agent-weights" => {
      // Phase 2：雙軌權重查詢（--check 驗證 weights.toml；--top N 列出高分節點）
      let sub = if args.length() > 2 { args[2] } else { "--check" }
      if sub == "--check" {
        let cfg = @mbt.RouteConfig::default_()
        match cfg.validate() {
          None =>
            println(
              "agent-weights PASS: l_e=" +
              @mbt.fmt_fixed(cfg.l_e, 2) +
              " l_l=" +
              @mbt.fmt_fixed(cfg.l_l, 2) +
              " (Σλ=1.00)",
            )
          Some(e) => {
            println("agent-weights FAIL: " + e)
            @env.exit(1)
          }
        }
      } else if sub == "--top" {
        let raw : String = @fs.read_file_to_string(
          "agent/weights_snapshot.json",
        ) catch {
          _ => ""
        }
        if raw.length() == 0 {
          println(
            "找不到 agent/weights_snapshot.json（先跑 moon run tools -- agent-weights）",
          )
        } else {
          let recs = @mbt.load_weights_snapshot(raw)
          let cands : Array[@mbt.ActionCandidate] = []
          for r in recs {
            cands.push(r.to_candidate())
          }
          let cfg = @mbt.RouteConfig::default_()
          let routed = @mbt.route_lexicographic(cfg, cands, 0)
          let mut n = 12
          if args.length() > 3 {
            let mut v = 0
            let mut any = false
            for c in args[3] {
              if c >= '0' && c <= '9' {
                v = v * 10 + (c.to_int() - 48)
                any = true
              }
            }
            if any {
              n = v
            }
          }
          println(
            "雙軌路由（Pareto 詞典序）前 " + n.to_string() + " 名：",
          )
          let mut shown = 0
          for id in routed {
            if shown >= n {
              break
            }
            println("  " + id)
            shown = shown + 1
          }
          println(
            "候選總數：" +
            cands.length().to_string() +
            "，路由輸出：" +
            routed.length().to_string(),
          )
        }
      } else {
        println("用法：agent-weights [--check|--top N]")
      }
    }
    "agent-actions" => {
      // Phase 3：動作空間查詢。--check 跑完整閘門（可達性/執行/決定性/不降級）
      let sub = if args.length() > 2 { args[2] } else { "--check" }
      let specs = @mbt.all_actions()
      if sub == "--check" {
        let unc = @mbt.uncovered_concepts(specs)
        // 合併執行統計與決定性雙跑（266 次而非 393 次，檢查語意完全相同）
        let failed : Array[String] = []
        let nondet : Array[String] = []
        let mut n = 0
        let mut ok = 0
        for a in specs {
          if a.kind != @mbt.ActionKind::Macro {
            let o1 = @mbt.run_action(specs, a.id, rf)
            if a.domain != "meta" {
              n = n + 1
              if o1.cert.cert.holds {
                ok = ok + 1
              } else {
                failed.push(a.id + "：" + o1.cert.cert.note)
              }
            }
            let o2 = @mbt.run_action(specs, a.id, rf)
            if o1.cert.cert.note != o2.cert.cert.note ||
              o1.cert.cert.holds != o2.cert.cert.holds {
              nondet.push(a.id)
            }
          }
        }
        // `proof.check_gate` / `proof.verify_goal` 在 `moon prove` 對 `mbt`
        // 仍不可用時**必須** fail-closed（第 18 輪已知缺口，見 r_cert_weighted
        // 的說明）。把它們算成「預期失敗」，其餘任何失敗仍是硬錯。
        let expected : Array[String] = []
        for f in failed {
          if f.has_prefix("proof.check_gate") ||
            f.has_prefix("proof.verify_goal") {
            expected.push(f)
          }
        }
        let bad = failed.length() == expected.length() &&
          unc.length() == 0 &&
          n - ok == expected.length() &&
          nondet.length() == 0
        let line = "tier1=" +
          @mbt.domain_actions().length().to_string() +
          " macros=" +
          @mbt.macro_actions().length().to_string() +
          " meta=" +
          @mbt.meta_actions().length().to_string() +
          " reach=" +
          @mbt.reachability_percent(specs).to_string() +
          "% concepts=" +
          @mbt.covered_concept_count(specs).to_string() +
          "/" +
          @mbt.concept_total().to_string() +
          " executed=" +
          ok.to_string() +
          "/" +
          n.to_string() +
          " expected_fail=" +
          expected.length().to_string() +
          " nondeterministic=" +
          nondet.length().to_string() +
          " uncovered=" +
          unc.length().to_string()
        if bad {
          println("agent-actions PASS: " + line)
        } else {
          println("agent-actions FAIL: " + line)
          if failed.length() > 0 {
            println("  首個失敗：" + failed[0])
          }
          if unc.length() > 0 {
            println("  未覆蓋名詞：" + unc.join(","))
          }
          @env.exit(1)
        }
      } else if sub == "--list" {
        for a in specs {
          println(
            a.id + "\t" + a.tier.to_label() + "\t" + a.domain + "\t" + a.title,
          )
        }
      } else if sub == "--run" {
        let id = if args.length() > 3 { args[3] } else { "" }
        let out = @mbt.run_action(specs, id, rf)
        println(out.action_id + " " + out.cert.line())
        println("note: " + out.cert.cert.note)
        if !out.cert.cert.holds {
          @env.exit(2)
        }
      } else {
        println("用法：agent-actions [--check|--list|--run <id>]")
        @env.exit(1)
      }
    }
    "agent-selftest" => {
      // Phase 4：端到端契約電池（含 8 條必攔負向）
      let results = @mbt.selftest_all(@mbt.all_actions(), rf)
      let (pass, total, text) = @mbt.render_selftest(results)
      println(text)
      if pass != total {
        @env.exit(1)
      }
    }
    "agent-ask" => {
      // Phase 4：單次查詢（人機友善；不經 NDJSON）
      let q = if args.length() > 3 {
        args[2] + " " + args[3]
      } else if args.length() > 2 {
        args[2]
      } else {
        ""
      }
      if q.length() == 0 {
        println("用法：agent-ask <問題>")
        @env.exit(1)
      } else {
        let a = @mbt.ask(@mbt.all_actions(), q, rf)
        println("意圖：" + @mbt.intent_name(a.intent))
        println(
          "自稱：" + a.claimed.to_label() + " → " + a.tier.to_label(),
        )
        println("信念：" + @mbt.b4_name(a.belief))
        println("路徑：" + a.path_a + " ∩ " + a.path_b)
        println(a.note)
        if !a.accepted {
          @env.exit(2)
        }
      }
    }
    "agent-rpc" => {
      // Phase 3：單點 NDJSON stdio（每行一個請求，見 mbt/r_agent_rpc.mbt）。
      // 讀完整 stdin 後逐行處理；--batch 供無 stdin 的環境做示範。
      let raw : String = if args.length() > 2 && args[2] == "--batch" {
        "{\"q\": \"證明 Lyapunov 穩定性\"}\n{\"q\": \"搜尋 sturm cert\"}\n{\"q\": \"xyz\"}\n"
      } else {
        let data = stdin.read_all()
        @utf8.decode_lossy(data)
      }
      if raw.length() > 0 {
        for line in @mbt.rpc_batch(@mbt.all_actions(), rf, raw) {
          println(line)
        }
      } else {
        println("agent-rpc 需要 stdin 逐行 NDJSON 請求；示範：")
        for
          line in @mbt.rpc_batch(
            @mbt.all_actions(),
            rf,
            "{\"q\": \"證明 Lyapunov 穩定性\"}\n{\"q\": \"xyz\"}\n",
          ) {
          println(line)
        }
      }
    }
    "proof-status" => {
      let text = match binding {
        @mbt.ProofBinding::BoundToSource => "BoundToSource（E4 成立）"
        @mbt.ProofBinding::StaleHash =>
          "StaleHash（proof/ 已變更，需重跑 moon prove）"
        @mbt.ProofBinding::UnverifiedCache =>
          "UnverifiedCache（本機未驗證，不得宣稱 E4）"
      }
      println("proof binding: " + text)
    }
    "round14" =>
      for item in @mbt.round14_methods() {
        println(item.0 + " " + item.1.line())
      }
    "report14" => println(@mbt.render_report14())
    "round15" =>
      for item in @mbt.round15_methods() {
        println(item.0 + " " + item.1.line())
      }
    "report15" => println(@mbt.render_report15())
    "round16" => {
      for item in @mbt.round16_methods() {
        println(item.0 + " " + item.1.line())
      }
      for item in @mbt.round16_examples(rf) {
        println(item.0 + " " + item.1.line())
      }
    }
    "round17" =>
      for item in @mbt.round17_examples(rf, binding) {
        println(item.0 + " " + item.1.line())
      }
    "adapt17" =>
      for item in @mbt.round17_adapt_examples(rf, binding) {
        println(item.0 + " " + item.1.line())
      }
    "round18" =>
      for item in @mbt.round18_examples(rf, binding) {
        println(item.0 + " " + item.1.line())
      }
    "sched17" =>
      for item in @mbt.round17_sched_examples(rf, binding) {
        println(item.0 + " " + item.1.line())
      }
    "report18" => println(@mbt.render_report18(binding))
    "report17" => println(@mbt.render_report17(binding))
    "report16" => println(@mbt.render_report16(binding))
    "flow-audit" => {
      // 用法：flow-audit [--json] [probe.json]
      let mut as_json = false
      let mut path = ""
      for i = 2; i < args.length(); i = i + 1 {
        if args[i] == "--json" {
          as_json = true
        } else {
          path = args[i]
        }
      }
      let raw = if path.length() > 0 {
        @fs.read_file_to_string(path) catch {
          _ => {
            println("flow-audit 錯誤：讀不到探針檔 " + path)
            @env.exit(1)
            ""
          }
        }
      } else {
        @mbt.ruler19_default_probe_json()
      }
      match @mbt.ruler19_audit_json(raw) {
        Ok(rep) =>
          if as_json {
            println(@mbt.ruler19_report_to_json(rep))
          } else {
            println(@mbt.ruler19_report_to_text(rep))
          }
        Err(e) => {
          println("flow-audit FAIL: " + e)
          @env.exit(1)
        }
      }
    }
    "sdp-export" => {
      // 用法：sdp-export <序號>  -> 印出問題 JSON（供外部 SDP 求解器讀取）
      let idx = parse_int_arg(args, 2)
      match @mbt.sdp_problem_at15(idx) {
        Some(problem) => println(@mbt.sdp_export15(problem))
        None => {
          println(
            "sdp-export：序號無效（0..5；5 為 Motzkin 負向案例）",
          )
          @env.exit(1)
        }
      }
    }
    "sdp-verify-file" => {
      if args.length() != 4 {
        println("用法：sdp-verify-file <problem.json> <solution.json>")
        @env.exit(1)
      }
      let problem_text = @fs.read_file_to_string(args[2]) catch {
        _ => {
          println("讀不到問題檔")
          @env.exit(1)
        }
      }
      let sol_text = @fs.read_file_to_string(args[3]) catch {
        _ => {
          println("讀不到候選檔")
          @env.exit(1)
        }
      }
      let problem = match @mbt.sdp_problem_import15(problem_text) {
        Ok(p) => p
        Err(e) => {
          println("問題無效：" + e)
          @env.exit(1)
        }
      }
      let sol = match @mbt.sdp_import15(sol_text) {
        Ok(v) => v
        Err(e) => {
          println("候選無效：" + e)
          @env.exit(1)
        }
      }
      let (q, verified) = @mbt.sdp_round_and_verify15(problem, sol)
      if verified {
        println("sdp-verify-file PASS: 精確 SOS 驗證通過")
        for row in q {
          let values : Array[String] = []
          for v in row {
            values.push(v.num.to_string() + "/" + v.den.to_string())
          }
          println("[" + values.join(", ") + "]")
        }
      } else {
        println("sdp-verify-file FAIL: 未找到精確 SOS 證書")
        @env.exit(1)
      }
    }
    "sdp-verify" => {
      // 用法：sdp-verify <序號> <solution.json>  ->  精確驗證 Clarabel 候選
      let idx = parse_int_arg(args, 2)
      let path = if args.length() > 3 { args[3] } else { "" }
      let problem = match @mbt.sdp_problem_at15(idx) {
        Some(p) => p
        None => {
          println(
            "sdp-verify：序號無效（0..5；5 為 Motzkin 負向案例）",
          )
          @env.exit(1)
        }
      }
      let text = @fs.read_file_to_string(path) catch {
        _ => {
          println("sdp-verify：讀不到檔案 " + path)
          @env.exit(1)
        }
      }
      match @mbt.sdp_import15(text) {
        Ok(sol) => {
          let (q, verified) = @mbt.sdp_round_and_verify15(problem, sol)
          if verified {
            println(
              "sdp-verify PASS: Clarabel 候選經重構+修復後通過 sos_verify12 精確驗證",
            )
          } else {
            println(
              "sdp-verify FAIL: Clarabel 狀態=" +
              sol.status +
              "，未找到可精確驗證的 Gram 矩陣（fail-closed）",
            )
            @env.exit(1)
          }
          ignore(q)
        }
        Err(e) => {
          println("sdp-verify FAIL: " + e)
          @env.exit(1)
        }
      }
    }
    "round11" =>
      for item in @mbt.round11_examples(rf) {
        println(item.0 + " " + item.1.line())
      }
    "round10" =>
      for item in @mbt.round10_examples(rf) {
        println(item.0 + " " + item.1.line())
      }
    "round9" =>
      for item in @mbt.round9_examples(rf) {
        println(item.0 + " " + item.1.line())
      }
    "round8" =>
      for item in @mbt.round8_examples(rf) {
        println(item.0 + " " + item.1.line())
      }
    "round7" =>
      for item in @mbt.extension_theorems7(rf) {
        println(item.0 + " " + item.1.line())
      }
    "arch5" =>
      for item in @mbt.extension_theorems5(rf) {
        println(item.0 + " " + item.1.line())
      }
    "round6" =>
      for item in @mbt.extension_theorems6(rf) {
        println(item.0 + " " + item.1.line())
      }
    "req" => println(@mbt.table_requirements().render())
    "theorems" =>
      println(
        @mbt.render_plain(
          ["領域", "定理／性質", "裕度", "狀態"],
          @mbt.table_theorems(rf),
        ),
      )
    "logic" => {
      println(@mbt.table_logic(rf).render())
      println("")
      println(@mbt.table_kernel().render())
    }
    "entropy" => println(@mbt.table_entropy_scan(6).render())
    "info16" => {
      println(@mbt.theorem_kl_properties(rf).line())
      println(@mbt.theorem_cmi_identities(60).line())
      println(@mbt.theorem_interaction_info().line())
    }
    "lyap19" => {
      println(@mbt.theorem_clf(rf).line())
      println(@mbt.theorem_clf_sampled(rf).line())
      println(@mbt.theorem_vlf(rf).line())
      println(@mbt.theorem_mlf(rf).line())
    }
    "cbf22" => {
      println(@mbt.theorem_zocbf(rf).line())
      println(@mbt.theorem_ecbf(rf).line())
      println(@mbt.theorem_hocbf(rf).line())
    }
    "hinf25" => {
      println(@mbt.theorem_hinf(rf).line())
      println(@mbt.theorem_loop_transform(rf).line())
      println(@mbt.theorem_small_gain(rf).line())
    }
    "temp28" => {
      println(@mbt.theorem_ltl_ctl(rf).line())
      println(@mbt.theorem_stl(rf).line())
      println(@mbt.theorem_stl_tolerance(rf).line())
    }
    "zono31" => {
      println(@mbt.theorem_zonotope(rf).line())
      println(@mbt.theorem_hj(rf).line())
      println(@mbt.theorem_support_function(rf).line())
    }
    "reach34" => {
      println(@mbt.theorem_forward_backward(rf).line())
      println(@mbt.theorem_controllability(rf).line())
    }
    "inv37" => {
      println(@mbt.theorem_inductive_invariant(rf).line())
      println(@mbt.theorem_forward_invariant(rf).line())
      println(@mbt.theorem_control_invariant(rf).line())
    }
    "lip40" => println(@mbt.theorem_lipschitz(rf).line())
    "risk43" => println(@mbt.theorem_risk_coverage(rf).line())
    "causal49" =>
      for item in @mbt.causal_theorems4(rf) {
        println(item.1.line())
      }
    "limits4" =>
      for row in @mbt.limitation_resolutions4(rf) {
        println(row.0 + " [" + row.2 + "] " + row.3.line())
      }
    "bb" => println(@mbt.table_busy_beaver().render())
    "bb5" => println(@mbt.theorem_bb5().line())
    "kernel" => println(@mbt.table_kernel().render())
    "reach" => println(@mbt.table_reach_accuracy(rf, 100).render())
    "pareto" => println(@mbt.table_pareto(8).render())
    "feasible" => println(@mbt.table_feasibility(rf).render())
    "suite" => {
      let clock = @mbt.timer16_new()
      @mbt.timer16_start(clock)
      let (pass, total) = @mbt.suite_stats(rf, binding)
      @mbt.timer16_stop(clock)
      println(
        "定理套件：" +
        pass.to_string() +
        " / " +
        total.to_string() +
        "（實測 " +
        @mbt.timer16_fmt_ns(@mbt.timer16_elapsed_ns(clock)) +
        "）",
      )
    }
    "timing" => {
      // 計時器自檢 + 對代表核心的自適應重複量測（每次操作時間）
      let cert = @mbt.timer_cert16()
      println("計時器自檢 " + cert.line())
      let bench = @mbt.timer16_new()
      ignore(
        @mbt.timer16_bench(bench, "ck16_apply(4 taps)", 3UL, 24, fn() {
          let kern = @mbt.ck16_make([0.5, 0.25, 0.125, 0.0625]).unwrap()
          @mbt.ck16_apply(kern, [1.0, 2.0, 3.0, 4.0]) |> ignore
        }),
      )
      ignore(
        @mbt.timer16_bench(bench, "graphlap16(5x5)", 3UL, 24, fn() {
          let data : Array[Double] = [
            0.0, 0.25, 0.25, 0.25, 0.25, 0.25, 0.0, 0.25, 0.25, 0.25, 0.25, 0.25,
            0.0, 0.25, 0.25, 0.25, 0.25, 0.25, 0.0, 0.25, 0.25, 0.25, 0.25, 0.25,
            0.0,
          ]
          let w = @rt.Mat::new(5, 5, data).unwrap()
          @mbt.graphlap16(w) |> ignore
        }),
      )
      ignore(
        @mbt.timer16_bench(bench, "rf16_interp(d=8)", 3UL, 24, fn() {
          @mbt.rf16_interp(
            [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
            [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
            0.5,
          )
          |> ignore
        }),
      )
      ignore(
        @mbt.timer16_bench(bench, "score16_score", 3UL, 24, fn() {
          let sc = @mbt.score16_make(0.3, 0.8, 1.3).unwrap()
          @mbt.score16_score(sc, 0.5, 0.7) |> ignore
        }),
      )
      ignore(
        @mbt.timer16_bench(bench, "ft16_simulate_forward(64x64)", 3UL, 24, fn() {
          let ft = @mbt.ft16_make(1.0, 1.0, 1.0, 1.0).unwrap()
          @mbt.ft16_simulate_forward(ft, 64, 64, 7UL) |> ignore
        }),
      )
      println(@mbt.timer16_report_md(bench))
      println(@mbt.timer16_json(bench))
    }
    other =>
      println(
        "未知子命令：" +
        other +
        "（可用：report report4 report5 report6 report7 report8 report10 report11 report12 report13 report14 arch5 round6 round7 round8 round9 round10 round11 round12 round13 round14 round15 round16 round17 adapt17 report15 report16 report17 req theorems logic entropy info16 lyap19 cbf22 hinf25 temp28 zono31 reach34 inv37 lip40 risk43 causal49 limits4 bb bb5 kernel reach pareto feasible suite timing）",
      )
  }
}
