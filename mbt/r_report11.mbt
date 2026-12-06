///|
/// 第十一輪報告（名詞 120–137）：資料表與執行見證皆由 MoonBit 產生。
/// 數值為有限樣本/有限狀態證據；不應解讀為無條件形式證明。

///|
pub fn table_terms11() -> MdTable {
  let t = MdTable::new([
    "編號", "名詞", "可執行表示", "結構／驗證焦點",
  ])
  t.add([
    "120", "微梯度累積閾值相變", "`accum_variance11` `accum_snr11` `scaling_deviation11`",
    "Var=σ²/k；SNR=‖g‖√k/σ；k*=σ²/‖g‖²；小步與大步偏差",
  ])
  t.add([
    "121", "對稱性幾何表徵湧現", "`quad_feat_*11` `mirror_mode11` `quad_form_matrix11`",
    "二階特徵對 D4 任務的軸對齊、群等變與 gauge orbit",
  ])
  t.add([
    "122", "隱式狀態機追蹤湧現", "`hmm_*11` `state_tracking_cert11`", "三狀態循環 HMM 的濾波後驗、歷史預測與追蹤增益",
  ])
  t.add([
    "123", "少數樣本規則歸納湧現", "`conj_predict11` `version_space11` `min_disagreement11`",
    "64 個合取假設；針對性負例連續減半；標籤雜訊下最小不一致規則",
  ])
  t.add([
    "124", "會話狀態恢復協議", "`session_apply11` `session_resume11` `op_key11`",
    "冪等重放跨任意斷點與非冪等副作用反例",
  ])
  t.add([
    "125", "生產級智能體可信治理", "`governance_*11` `policy_*11`", "分層政策、軌跡違規數、證據門檻與政策單調性",
  ])
  t.add([
    "126", "回溯軌道重入湧現", "`orbit_trace11` `orbit_backtrack11` `orbit_preimages11`",
    "有限模仿射映射的首次重入 μ/λ、反向前像與週期盆地；置換/非單射對照",
  ])
  t.add([
    "127", "零樣本圖演算法湧現", "`graph_*11` `zero_shot_graph_cert11`",
    "同步鄰居聚合引擎在多圖族與多任務上的零樣本精確性",
  ])
  t.add([
    "128", "依賴圖環路死鎖相變", "`find_cycle11` `reach11` `deadlock_transition_cert11`",
    "單資源等待圖環路判準、全序破環與 n=4 枚舉曲線",
  ])
  t.add([
    "129", "對抗軌道偏轉相變", "`contraction_no_escape_cert11` `critical_delta11`",
    "收縮系統不逃逸；不穩定系統的臨界初值擾動與逃逸時間階梯",
  ])
  t.add([
    "130", "多臨界點相變", "`landau_*11` `double_sigmoid_cert11`", "Landau 駐點/拐點計數、雙峰與外場破對稱",
  ])
  t.add([
    "131", "安全邊界自覺湧現", "`self_disagreement11` `honest_bound11` `honesty_tradeoff_cert11`",
    "在 |x₁x₂|≤1 上由 |sin z|≤|z| 得到可計算誤差界；低估與保守成本",
  ])
  t.add([
    "132", "受護欄約束智能體", "`guardrail_*11` `grid_policy11`", "格點世界安全遮罩不變性、受限最優策略與目標/風險權衡",
  ])
  t.add([
    "133", "符號—神經雙向翻譯湧現", "`compile11` `extract11` `stepnet_forward11`",
    "決策列表與步階網路的編譯/抽取互逆及深度不變性",
  ])
  t.add([
    "134", "形式化證明搜尋頓悟", "`prove_node11` `search_work11` `ancestor_count11`",
    "AND-DAG 回溯樹重複展開；memo 將已解共享子目標作引理",
  ])
  t.add([
    "135", "少樣本元訓練頓悟", "`reptile_train11` `meta_run11` `steps_to_tol11`",
    "跨任務初始化改善少樣本適應；另量化加速與分佈外負遷移",
  ])
  t.add([
    "136", "形式化護欄與契約驗證器", "`contract_checker_cert11` `weakest_pre_cert11` `runtime_guard_cert11`",
    "前/後置條件組合、最弱前置條件與動態護欄檢查",
  ])
  t.add([
    "137", "對抗性頓悟與魯棒性躍遷", "`fgsm11` `min_perturb11` `train_classifier11`",
    "閉式 FGSM 閾值、對抗訓練後的魯棒準確率與 ε 權衡",
  ])
  t
}

///|
/// 第十一輪 Markdown 報告。
pub fn render_report11(binding : ProofBinding) -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第十一輪報告：離散相變、湧現、治理與魯棒性（名詞 120–137）\n\n",
  )
  sb.write_string("## 1. 範圍與證據界線\n\n")
  sb.write_string(
    "本輪新增 18 個名詞，涵蓋隨機梯度與離散動力、對稱表徵、HMM、少樣本歸納、" +
    "工作流恢復與治理、有限軌道重入、圖算法、死鎖、對抗穩定、多臨界點、契約與魯棒分類。\n\n" +
    "每列結果都由固定種子或有限枚舉執行產生。**通過證書不等於一般數學形式證明**；" +
    "連續量使用一般浮點運算，有限樣本不自動給出分佈外或無限狀態保證。\n\n",
  )
  sb.write_string("## 2. 名詞與計算機表示\n\n")
  sb.write_string(table_terms11().render())
  sb.write_string("\n## 3. 執行見證（18 條）\n\n")
  let examples = round11_examples(rf)
  let rows = MdTable::new([
    "案例", "狀態", "裕度／指標", "執行見證",
  ])
  for item in examples {
    rows.add([
      item.0,
      if item.1.holds {
        "PASS"
      } else {
        "FAIL"
      },
      fmt_fixed(item.1.slack, 6),
      item.1.note,
    ])
  }
  sb.write_string(rows.render())
  sb.write_string("\n## 4. 三個可重跑的結構性觀察\n\n")
  sb.write_string(
    "1. **回溯軌道重入（126）**：在模 64 的有限狀態仿射映射中，2x 的軌道 48→32→0→0 首次重複於 t=3，" +
    "尾長 μ=2、週期 λ=1；反向前像 f⁻¹(0)={0,32}，所選固定點的盆地覆蓋 64/64 個狀態。" +
    "作對照，置換 3x+1 的所有軌道沒有暫態，而非單射 2x 有 63/64 個起點具正尾長。\n\n" +
    "2. **證明搜尋（134）**：兩個父義務都必須完成的分層 AND-DAG 中，n=20 的純樹回溯展開 352715 個義務；" +
    "以 memo 引用共享子目標後展開 110 個唯一祖先節點，減少約 3206.5 倍。這不是 OR 短路問題；" +
    "證書另外以反向祖先走訪和正向 BFS 核對節點計數與可達性。\n\n" +
    "3. **可計算安全界與攻擊（131/137）**：在 |z|=|x₁x₂|≤1 時，真誤差 |sin z|≤|z|，" +
    "而兩估計器分歧為 |z|/2，故 2 倍分歧構成已知範圍內的誠實上界；同一有限資料上，" +
    "低估報告違反率為 1.0，4 倍超保守界的平均成本約 4.08。FGSM 樣本閉式臨界 ε*=0.55；" +
    "對抗訓練在 ε=0.6 將準確率由 0.55 提升至 0.975，並以掃描曲線呈現魯棒性隨攻擊半徑下降。\n\n",
  )
  sb.write_string("## 5. 測試與重現\n\n")
  sb.write_string(
    "```bash\n" +
    "export PATH=\"$HOME/.moon/bin:$PATH\"\n" +
    "moon fmt && moon info\n" +
    "moon check --deny-warn\n" +
    "moon run tools\n" +
    "moon run cli -- round11\n" +
    "moon run cli -- suite\n" +
    "moon run cli -- report11 > report11.md\n" +
    "moon test --target all\n" +
    "moon test --target all --release\n" +
    "```\n\n",
  )
  let (pass, total) = suite_stats(rf, binding)
  sb.write_string(
    "本次渲染包含 " +
    examples.length().to_string() +
    " 個本輪案例；總定理套件為 " +
    pass.to_string() +
    "/" +
    total.to_string() +
    "，需求列數 " +
    requirements().length().to_string() +
    "。\n",
  )
  sb.to_string()
}
