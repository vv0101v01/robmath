///|
/// RoB-Math 命令列介面
///
/// 用法： `moon run robmath/cli -- <子命令>`
///   report   完整 Markdown 報告（預設，含 30 個名詞）
///   req      30 個數學名詞的需求總表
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
///   bb       Busy Beaver BB(1..4)
///   bb5      Busy Beaver S(5)=47,176,870 實跑驗證
///   kernel   安全核（最大受控不變集）
///   reach    可達性精度
///   pareto   Pareto 前緣
///   feasible 可行性（Farkas / KKT）
///   suite    定理套件統計（96 條）
fn main {
  let args = @env.args()
  let cmd = if args.length() > 1 { args[1] } else { "report" }
  let rf = @rt.RegFile16::new()
  let t0 = @mbt.now_ms()
  match cmd {
    "report" => println(@mbt.render_report())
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
    "bb" => println(@mbt.table_busy_beaver().render())
    "bb5" => println(@mbt.theorem_bb5().line())
    "kernel" => println(@mbt.table_kernel().render())
    "reach" => println(@mbt.table_reach_accuracy(rf, 100).render())
    "pareto" => println(@mbt.table_pareto(8).render())
    "feasible" => println(@mbt.table_feasibility(rf).render())
    "suite" => {
      let (pass, total) = @mbt.suite_stats(rf)
      println("定理套件：" + pass.to_string() + " / " + total.to_string())
    }
    other =>
      println(
        "未知子命令：" +
        other +
        "（可用：report req theorems logic entropy info16 lyap19 cbf22 hinf25 temp28 zono31 reach34 inv37 lip40 risk43 bb bb5 kernel reach pareto feasible suite）",
      )
  }
  let dt = @mbt.now_ms() - t0
  println("耗時約 " + (dt / 1000).to_string() + " 秒")
}
