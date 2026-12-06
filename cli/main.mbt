///|
/// RoB-Math 命令列介面
///
/// 用法： `moon run robmath/cli -- <子命令>`
///   report   完整 Markdown 報告（預設，含 137 個名詞）
///   req      137 個數學名詞的需求總表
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
///   round14  第十四輪五條路線（靜態分析器／結式／不變量迴圈／ℚ[ε] 代數／內點法）
///   report14 第十四輪報告（U1–U6 逐條對照與 trusted surface）
///   report11 第十一輪報告
///   round7   名詞 69–84 的數值案例
///   report7  第七輪報告
///   suite    定理案例套件統計
fn main {
  let args = @env.args()
  let cmd = if args.length() > 1 { args[1] } else { "report" }
  let rf = @rt.RegFile16::new()
  match cmd {
    "report" => println(@mbt.render_report())
    "report4" => println(@mbt.render_report4())
    "report5" => println(@mbt.render_report5())
    "report6" => println(@mbt.render_report6())
    "report7" => println(@mbt.render_report7())
    "report8" => println(@mbt.render_report8())
    "report10" => println(@mbt.render_report10())
    "report11" => println(@mbt.render_report11())
    "round12" =>
      for item in @mbt.round12_methods() {
        println(item.0 + " " + item.1.line())
      }
    "report12" => println(@mbt.render_report12())
    "round13" =>
      for item in @mbt.proof_items13() {
        println(
          item.name +
          "\t" +
          item.statement +
          "\t goals=" +
          item.goals.to_string() +
          (if item.proved { "\t proved" } else { "\t UNPROVED" }),
        )
      }
    "report13" => println(@mbt.render_report13())
    "round14" =>
      for item in @mbt.round14_methods() {
        println(item.0 + " " + item.1.line())
      }
    "report14" => println(@mbt.render_report14())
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
      let (pass, total) = @mbt.suite_stats(rf)
      println("定理套件：" + pass.to_string() + " / " + total.to_string())
    }
    other =>
      println(
        "未知子命令：" +
        other +
        "（可用：report report4 report5 report6 report7 report8 report10 report11 report12 report13 report14 arch5 round6 round7 round8 round9 round10 round11 round12 round13 round14 req theorems logic entropy info16 lyap19 cbf22 hinf25 temp28 zono31 reach34 inv37 lip40 risk43 causal49 limits4 bb bb5 kernel reach pareto feasible suite）",
      )
  }
}
