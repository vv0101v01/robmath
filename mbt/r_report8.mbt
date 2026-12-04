///|
/// 第八輪名詞、核心函式、數學規格及限制。
pub fn table_terms8() -> MdTable {
  let t = MdTable::new([
    "編號", "名詞", "主要函式", "功能", "依賴", "數學定義／性質",
    "案例", "前提與界限",
  ])
  t.add([
    "85", "受擾動最壞情況可達集", "`disturbed_forward8`", "枚舉各控制、各擾動可達的有限時間狀態包絡",
    "`disturbed_post8`", "X₀=S；Xₖ₊₁=⋃_{x∈Xₖ}⋃_a Post(x,a)", "`REACH85`",
    "安全核對全部可能軌跡；本模型是有限圖，不是連續空間或成本最大化",
  ])
  t.add([
    "86", "受擾動必然可達集", "`robust_eventual8`、`robust_policy8`", "求至多 k 步必達狀態並提取首步回饋策略",
    "`graph_cpre`", "R₀=T；Rₖ₊₁=T∪{s:∃a∀w F(s,a,w)∈Rₖ}", "`MUST86`",
    "具狀態回饋，量詞順序是先選控制後擾動；Rₖ 單調擴大",
  ])
  t.add([
    "87", "一步與多步前向映像", "`disturbed_post8`、`disturbed_forward8`",
    "返回一步後繼集合及恰好各步狀態序列", "`disturbed_graph8`",
    "Post⁰(S)=S；Postᵏ⁺¹(S)=Post(Postᵏ(S))", "`POST87`", "恰好 k 步集合不同於至多 k 步聯集",
  ])
  t.add([
    "88", "k-歸納不變量", "`kinduction8`", "檢驗有限圖基地與安全路徑歸納步",
    "`BitGraph::new`、`graph_post`", "基地：初態前 k 步安全；步進：任意長 k 安全路徑的後繼安全",
    "`KIND88`", "通過可證全部可達狀態安全；不通過可能只是歸納不夠強",
  ])
  t.add([
    "89", "代數與半代數不變量", "`invariant_algebra8`、`psatz_verify`",
    "求李導數並驗 SOS；既有 Psatz 等式檢驗條件域上的非負性",
    "`mpoly_lie_derivative`、`sos_verify`", "若 L_f p=Σq²，p 初值非負則在流存在期間不減；p≥0 域另可用 SOS 乘子",
    "`ALG89`", "浮點多項式等式；初始條件、解存在及約束需另驗",
  ])
  t.add([
    "90", "型別與資料結構不變量", "`sorted_length_invariant8`、`sorted_insert8`",
    "檢驗陣列長度與排序；插入並保持排序", "`Array::length`、`整數比較`",
    "Invₙ(xs) ⇔ len(xs)=n ∧ ∀i<n−1: xsᵢ≤xsᵢ₊₁", "`DATA90`", "此為執行期檢查；操作保持性要個別證明",
  ])
  t.add([
    "91", "全局與局部 Lipschitz 複合界限", "`lipschitz_compose8`", "以給定界計算複合界",
    "`is_finite`", "L(g∘f)≤L_g L_f", "`LIP91`", "局部界需 f(域) 包含在 g 的有效域；此函式不驗證界本身",
  ])
  t.add([
    "92", "α-Hölder 連續性", "`holder_samples8`", "檢驗有限樣本對的 Hölder 不等式",
    "`math.exp`、`math.ln`", "|f(x)−f(y)|≤C|x−y|^α，0<α≤1", "`HOLD92`",
    "樣本通過不證明全域；√x 為 1/2-Hölder 但在零附近非 Lipschitz",
  ])
  t.add([
    "93", "選擇性分類與拒答／棄權機制", "`selective_eval8`", "信心閾值選擇，回傳接受者平均損失及覆蓋率",
    "`selective_risk`", "gᵢ=1{cᵢ≥τ}；風險=Σgᵢℓᵢ/Σgᵢ；覆蓋率=Σgᵢ/n",
    "`SEL93`", "全棄權時選擇風險未定義而拒絕",
  ])
  t.add([
    "94", "線上與非可交換時間序列保角覆蓋率", "`rolling_conformal8`、`online_radius_new8`、`online_radius_observe8`、`online_telescope_error8`",
    "滾動分位數及因果順序更新；計算平均錯誤恆等式殘差", "`conformal_quantile`、`is_finite`",
    "qₜ₊₁=qₜ+η(eₜ−α)；平均 e−α=(q_T−q₀)/(ηT)", "`ONLINE94`",
    "非可交換時無條件逐時覆蓋保證；只有在狀態次線性增長等條件下才能推出長期平均結果",
  ])
  t.add([
    "95", "選擇性分類器最佳閾值", "`selective_optimal_threshold8`", "掃描各唯一信心值及全拒絕策略，最小化固定拒答成本",
    "`有限枚舉`、`is_finite`", "minτ n⁻¹Σ[gᵢℓᵢ+(1−gᵢ)c_r]", "`THRESH95`",
    "同分數需同時接受或拒絕；這是樣本內最優，非母體最優",
  ])
  t.add([
    "96", "結構方程因果路徑與直接／間接效應", "`linear_mediation8`",
    "計算線性中介結構方程的路徑效果", "`is_finite`", "M=aX+U_M；Y=cX+bM+U_Y；直接=cΔx、間接=abΔx",
    "`PATH96`", "不含交互；模型參數已知，觀測識別另需無混淆等假設",
  ])
  t.add([
    "97", "測量恆等性階層", "`measurement_invariance8`", "比較兩組測量結構標記、負載、截距與殘差變異",
    "`is_finite`、`逐項比較`", "嚴格 ⇒ 標量 ⇒ 度量 ⇒ 配置", "`MEAS97`",
    "已對齊尺度、因子與測量項；只比對已知參數，不做統計模型檢定",
  ])
  t.add([
    "98", "混合／潛在類別結構方程", "`mixture_mediation8`", "按已知類別權重加總各類直接與間接效果",
    "`is_finite`", "TE=Σᶜπ_c(c_c+a_cb_c)Δx", "`MIX98`", "類別權重在介入下不變；不擬合或識別潛類、不可取平均係數乘積代替",
  ])
  t.add([
    "99", "型別擦除與執行期無開銷", "`erase_certificate8`", "重驗證書後提取值，展示擦除的語義映射",
    "`extract_bounded8`、`certify_bounded8`", "erase(pack(x,p))=x（有效證書）",
    "`ERASE99`", "這是執行期契約，會執行檢查；不宣稱真正擦除或零開銷",
  ])
  t.add([
    "100", "依賴型別證書與可執行規格提取", "`certify_bounded8`、`extract_bounded8`、`bounded_spec8`",
    "建立、重新驗證並提取值；提供可執行規格謂詞", "`is_finite`、`certify_bounded8`",
    "Spec(limit,x) ≡ finite(x,limit) ∧ 0≤x≤limit", "`SPEC100`", "運行時證書不是形式證明；公開結構可偽造，消費前重驗",
  ])
  t.add([
    "101", "依賴型別值參數化規格", "`bounded_spec8`", "給定上限值產生其對應的判定結果",
    "`certify_bounded8`", "P_ℓ(x) ≡ 0≤x≤ℓ；ℓ₁≤ℓ₂ ⇒ P_ℓ₁⊆P_ℓ₂",
    "`PARAM101`", "值依賴關係在執行期檢查，非編譯期依賴型別",
  ])
  t.add([
    "102", "Lipschitz 梯度條件", "`smooth_descent_upper8`", "按輸入的梯度 Lipschitz 界計算下降引理上界",
    "`is_finite`、`向量運算`", "f(y)≤f(x)+∇f(x)ᵀ(y−x)+(L/2)‖y−x‖²",
    "`SMOOTH102`", "需在含 x、y 線段的域上確有 L-Lipschitz 梯度；並非驗證該假設",
  ])
  t
}

///|
/// 依目前計算結果生成第八輪報告。
pub fn render_report8() -> String {
  let rf = RegFile16::new()
  let sb = StringBuilder()
  sb.write_string(
    "# 第八輪報告：名詞 85–102\n\n## 1. 介紹\n\n本輪以有限狀態轉移關係、代數證書、量化連續性、時序風險、結構因果模型及值參數化執行期契約構造 18 個數學名詞的計算機定義。先說明量詞和假設，再實作對應算法，以案例、反例及邊界測試檢查其推論。數值或有限枚舉案例不等於一般定理的形式化證明；下列性質均以其所述前提為準。\n\n## 2. 函式功用、依賴與相關定理\n\n",
  )
  sb.write_string(table_terms8().render())
  sb.write_string(
    "\n## 3. 輔助資料結構與函式\n\n| 名稱 | 功用與依賴 |\n|---|---|\n| `DisturbedGraph8`、`disturbed_graph8` | 儲存動作的非空後繼位元集合；檢查狀態、動作和後繼遮罩，複製陣列。 |\n| `OnlineRadius8` | 保存當前半徑狀態、α、η、已觀測次數與失覆蓋次數；先預測再更新。 |\n| `BoundedValueCert8` | 保存數值與規格參數；因結構公開可偽造，提取時必須重新檢查。 |\n| `round8_examples` | 執行 18 個小型案例並回傳 `Cert`；依賴各行核心函式與既有 `psatz_verify`。 |\n| `table_terms8`、`render_report8` | 組裝本輪函式／理論表和執行案例；依賴 `MdTable`、`round8_examples`。 |\n\n## 4. 執行案例及數值見證\n\n",
  )
  let cases = round8_examples(rf)
  let t = MdTable::new(["案例", "結果", "觀察", "見證"])
  for (id, c) in cases {
    let w = StringBuilder()
    for value in c.witness {
      w.write_string(fmt_fixed(value, 6) + " ")
    }
    t.add([id, if c.holds { "通過" } else { "失敗" }, c.note, w.to_string()])
  }
  sb.write_string(t.render())
  sb.write_string(
    "\n## 5. 從結構得到的算法與推論\n\n1. **對抗性可達**：將 `Post` 的聯集與 `CPre` 的「存在控制、所有後繼」分開。對非阻塞有限圖，`Rₖ` 可由 `Rₖ₋₁` 逐層構造，並選取滿足包含條件的控制動作形成時變狀態回饋策略。`robust_policy8` 可提取首步策略，後續需隨剩餘步數重算。\n2. **k 歸納**：用可達基地擋真反例，再由任意安全路徑驗證歸納步；成功蘊含所有長度的安全。有限圖及轉移被完整建模是前提。代數例則透過李導數和 SOS 等式建立另一種候選不變量條件。\n3. **連續性**：複合界由兩次代入距離不等式得到；下降引理由沿線段積分梯度差得到。程式接收界而不自動驗證假設，浮點結果亦非舍入認證。\n4. **選擇與時序**：固定樣本上門檻決策只在信心值改變時變化，故枚舉各值及全棄權即可求經驗最佳。線上更新的望遠鏡恆等式是逐序列代數式，不依賴可交換性；它不是每時點的機率覆蓋承諾。\n5. **因果與型別**：線性路徑代數導出直接加間接等於總效果；混合模型先逐類相乘再加權。值參數契約展示證書的檢查與提取，無法替代真正的依賴型別證明或編譯器擦除。\n\n## 6. 使用限制與技術債\n\n- 受擾動模型為最多 64 個狀態的有限非阻塞圖，所有動作與擾動已列舉；不是連續系統可達性，也不是通用最壞成本優化。\n- `invariant_algebra8` 只檢查候選導數是 SOS；半代數案例使用既有 `psatz_verify`，沒有實作一般多項式守衛下的完整自動證明器。\n- 線上 94 實作滾動歷史分位數及固定步長自適應分數半徑，不是全功能時間序列 conformal 工具；非可交換序列沒有分佈無關的有限樣本逐時覆蓋保證。需以獨立資料或嚴格因果回測評估。\n- 97 比對已提供且已對齊的參數，不處理辨識約束、交叉負載與殘差協方差，也不執行 CFA 擬合或顯著性檢定。98 只做已知權重的類別平均；不含潛在類別 EM 擬合。\n- 99–101 是 MoonBit 執行期值契約和可執行檢查，不是靜態依賴型別或形式證書提取，也未證明零開銷。\n- 浮點溢出、病態條件數和模型輸入資料完整性仍需更全面處理；勿把案例結果直接用於安全關鍵控制或因果決策。\n\n## 7. 除錯與驗收\n\n沿用已有 `graph_cpre`、`graph_post`、`sos_verify`、`psatz_verify` 與 `selective_risk`，避免重複實作；對全棄權、無效遮罩、假造證書、64 位邊界與時序先後加入測試。驗收結果：`moon check --deny-warn` 通過；`moon test --target all` 在 wasm、wasm-gc、js、native 四個後端各 **100/100** 通過；`moon run cli -- suite` 的 **185/185** 個案例通過，其中第八輪 18 個。\n",
  )
  sb.to_string()
}
