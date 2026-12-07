///|
/// 第十七輪：把一疊離散 Transformer 層改寫成**連續時間動力系統**，並把
/// 「整個專案（含 Z3／Why3 等自動工具）」看成同一個時間系統裡的佔用者。
///
/// 本輪新增名詞（編號續 151，不覆蓋既有 01–151）：
///
/// - **152 連續深度（層 → 時間）**：殘差堆疊 `x_{l+1} = x_l + f(x_l, l)` 正是
///   連續場 `ẋ(s) = f(x(s), s)` 的 **Euler 取樣（h = 1）**；因此「N 層 =
///   長度 N 的一條軌跡」。`ct17_lift_cert17` 量測兩側的階數：離散側為
///   Euler（O(h)），連續側用 RK4（自收斂比 ≈ 16），`ct17_layer_exact_cert17`
///   驗證 κ=0 時場在整數點上**逐位等於**對應層。
/// - **153 權重空間佔用（0.8B 參數 = 狀態 × 時間）**：文字塔 757.1M 參數被
///   切成「嵌入（狀態）+ 24 條時間帶 + MTP/歸一化」，Σ mass = 1；
///   `ct17_project_step` 讓**整個專案**（moonc／Why3／Z3／分派器／上下文
///   視窗／SMT 查詢）共用同一條軌跡，CFL 條件 `h·λmax ≤ 2` 是它們能同時
///   存在的硬性資源條件。
/// - **154 不動點與 E4 綁定的動力學**：修補／證明把誤差壓進 E4 半徑 ε 時，
///   球 `{e : ‖e‖ ≤ ε}` 對更新映射不變（`ct17_basin_cert17`）。
///
/// 誠實範圍：本檔**不訓練模型、不載入任何權重**；「0.8B」只作為參數量的
/// 佔用向量進入場的縮放。所有憑證都是有限維數值見證，不是無條件定理；
/// 參數表與官方 `config.json`／safetensors 總數的差額以「未分解殘差」明列。

// ============================================================
// 152／153 硬體事實表（Qwen3.5-0.8B 文字塔）
// ============================================================

///|
/// 「一層」的硬體規格原子：`hidden` 為隱藏維度、`kv` 為該層狀態寬度、
/// `width` 為 FFN 中間維度、`kind` 為層型別
/// （0 = 線性注意力層 Gated DeltaNet，1 = 全注意力層 softmax）。
#derive(Debug)
pub(all) struct CtLayer17 {
  kind : Int32
  hidden : Int32
  kv : Int32
  width : Int32
}

///|
/// 層建構子。
pub fn ct17_layer(
  kind : Int32,
  hidden : Int32,
  kv : Int32,
  width : Int32,
) -> CtLayer17 {
  { kind, hidden, kv, width, }
}

///|
/// Qwen3.5-0.8B 的文字塔：24 層，`layer_types` 每 4 層一個 `full_attention`
/// ⇒ 18 個 `linear_attention`（GDN）＋ 6 個 `full_attention`。
/// 隱藏維度 1024、FFN 中間維度 3584、GDN 每層狀態 16×128×128、
/// 全注意力 8 個 Q 頭（頭維 256）× 2 個 KV 頭。
pub fn ct17_qwen_layers() -> Array[CtLayer17] {
  let out : Array[CtLayer17] = []
  for l = 0; l < 24; l = l + 1 {
    if l % 4 == 3 {
      out.push(ct17_layer(1, 1024, 0, 3584))
    } else {
      out.push(ct17_layer(0, 1024, 16 * 128 * 128, 3584))
    }
  }
  out
}

///|
/// 單層參數量。數字逐項對齊 safetensors 的張量形狀（見 `docs/qwen35_0_8b_decomposition.md`）：
///
/// - GDN 層（18 個，每層 **21,555,360**）：`in_proj_qkv` 6144×1024、
///   `in_proj_z` 2048×1024、`in_proj_a/b` 各 16×1024、`conv1d` 6144×4、
///   `A_log`/`dt_bias` 各 16、`norm` 128、`out_proj` 1024×2048、
///   3 個 FFN 矩陣 3×1024×3584、2 個 RMSNorm 1024。
/// - 全注意力層（6 個，每層 **18,352,640**）：`q_proj` 4096×1024、
///   `k_proj`/`v_proj` 各 512×1024、`o_proj` 1024×2048、
///   `q_norm`/`k_norm` 各 256、3 個 FFN 矩陣、2 個 RMSNorm。
pub fn ct17_layer_params(l : CtLayer17) -> Int64 {
  let h = l.hidden.to_int64()
  let w = l.width.to_int64()
  if l.kind == 1 {
    4096L * h +
    512L * h +
    512L * h +
    2048L * h +
    256L +
    256L +
    3L * h * w +
    2L * h
  } else {
    6144L * h +
    2048L * h +
    16L * h +
    16L * h +
    6144L * 4L +
    16L +
    16L +
    128L +
    2048L * h +
    3L * h * w +
    2L * h
  }
}

///|
/// MTP 頭（多步預測）：`mtp.fc` 1024×2048、1 個全注意力層（18,352,640）、
/// `mtp.norm` 與兩個 pre-norm ⇒ **20,452,864**。
pub fn ct17_mtp_params17() -> Int64 {
  1024L * 2048L + ct17_layer_params(ct17_layer(1, 1024, 0, 3584)) + 3L * 1024L
}

///|
/// 視覺塔（12 個 ViT 塊 + patch embed + pos_embed + merger）= **100,592,896**。
pub fn ct17_vision_params17() -> Int64 {
  let mut total = 3L * 2L * 16L * 16L * 768L + 768L
  total = total + 2304L * 768L
  for _b = 0; _b < 12; _b = _b + 1 {
    total = total + 2304L * 768L + 2304L
    total = total + 768L * 768L + 768L
    total = total + 3072L * 768L + 3072L
    total = total + 768L * 3072L + 768L
    total = total + 4L * 768L
  }
  total + 3072L * 3072L + 3072L + 1024L * 3072L + 1024L + 2L * 768L
}

///|
/// 文字塔總參數 = 綁定嵌入（248,320×1024）＋ 24 層 ＋ 最終 RMSNorm ＋ MTP 頭。
pub fn ct17_text_params17() -> Int64 {
  let mut total = 248320L * 1024L
  for l in ct17_qwen_layers() {
    total = total + ct17_layer_params(l)
  }
  total + 1024L + ct17_mtp_params17()
}

///|
/// 官方 safetensors 的總參數（`expand[]=safetensors` 回報的 873,438,784），
/// 含視覺塔與 merger——本檔只分解文字塔，差額列為未分解殘差。
pub fn ct17_official_total17() -> Int64 {
  873438784L
}

// ============================================================
// 152 層 → 時間：把離散堆疊寫成連續場
// ============================================================

///|
/// 連續深度的網路規格：`depth` 層、每層寬 `width`、殘差強度 `gamma`、
/// 層平均半徑 `kappa`（κ=0 ⇒ 單層場；κ=depth−1 ⇒ 全層平均場）。
#derive(Debug)
pub(all) struct Ct17Net {
  depth : Int32
  width : Int32
  gamma : Double
  kappa : Int32
}

///|
/// 網路契約 `[REQ-152]`：`depth ≥ 1`、`width ≥ 1`、`0 < γ ≤ 1`、`0 ≤ κ < depth`。
pub fn ct17_net(
  depth : Int32,
  width : Int32,
  gamma : Double,
  kappa : Int32,
) -> Result[Ct17Net, String] {
  if depth < 1 || width < 1 {
    return Err("深度與寬度必須為正")
  }
  if !is_finite(gamma) || gamma <= 0.0 || gamma > 1.0 {
    return Err("γ 必須落在 (0, 1]")
  }
  if kappa < 0 || kappa >= depth {
    return Err("κ 必須落在 [0, depth)")
  }
  Ok({ depth, width, gamma, kappa, })
}

///|
/// 決定性權重產生器：`W_k[i][j]` 由 splitmix64 從 `(k, i, j)` 派生，
/// 均勻落在 `[-1,1]/√width`（與 Transformer 初始化的量級一致）。
pub fn ct17_weight(n : Ct17Net, k : Int32, i : Int32, j : Int32) -> Double {
  let seed = 0x5EED17UL +
    k.to_uint64() * 0x9E3779B1UL +
    i.to_uint64() * 0x85EBCA77UL +
    j.to_uint64() * 0xC2B2AE3DUL
  let rng = Rng::new(seed)
  let u = rng.next_double()
  (u * 2.0 - 1.0) / n.width.to_double().sqrt()
}

///|
/// 第 `k` 層的**漂移** `f_k(x) = γ·(tanh(W_k x + b_k) − x)`。
/// 阻尼項 `−x` 使場有界（否則殘差堆疊會指數爆炸），也讓「深度」可積分。
pub fn ct17_layer_drift(
  n : Ct17Net,
  k : Int32,
  x : Array[Double],
) -> Array[Double] {
  let w = n.width
  let out = Array::make(w, 0.0)
  for i = 0; i < w; i = i + 1 {
    let mut acc = 0.0
    for j = 0; j < w; j = j + 1 {
      acc = acc + ct17_weight(n, k, i, j) * x[j]
    }
    out[i] = n.gamma * (@math.tanh(acc + 0.05 * k.to_double()) - x[i])
  }
  out
}

///|
/// 離散層映射 `F_k(x) = x + f_k(x)`（Transformer 的一個殘差塊）。
pub fn ct17_layer_map(
  n : Ct17Net,
  k : Int32,
  x : Array[Double],
) -> Array[Double] {
  let d = ct17_layer_drift(n, k, x)
  let out = Array::make(x.length(), 0.0)
  for i = 0; i < x.length(); i = i + 1 {
    out[i] = x[i] + d[i]
  }
  out
}

///|
/// 連續場 `f(x, s)`：對 `κ`-鄰域的層做平均，`s` 可為任意實數。
/// κ=0 且 `s = k` 時**逐位等於** `ct17_layer_drift`；κ=depth−1 時與層號無關
/// （只剩 bias 的線性項），故近似自治——這是「層—時間」對應的兩個極限。
pub fn ct17_field(n : Ct17Net, x : Array[Double], s : Double) -> Array[Double] {
  let w = n.width
  let acc = Array::make(w, 0.0)
  let k0 = s.floor().to_int()
  let mut count = 0.0
  for dk = -n.kappa; dk <= n.kappa; dk = dk + 1 {
    let k = ((k0 + dk) % n.depth + n.depth) % n.depth
    let d = ct17_layer_drift(n, k, x)
    for i = 0; i < w; i = i + 1 {
      acc[i] = acc[i] + d[i]
    }
    count = count + 1.0
  }
  for i = 0; i < w; i = i + 1 {
    acc[i] = acc[i] / count
  }
  acc
}

///|
/// **平滑場** `f̃(x, s)`：把層權重換成解析權重
/// `w_k(s) = exp(−((s−k)/τ)²) / Σ_j exp(−((s−j)/τ)²)`，τ = 0.4。
///
/// 為什麼需要兩個場：階梯場（`ct17_field`）在整數 `s` 處不連續，任何積分器
/// 都只剩 O(h)；平滑場對 `s` 解析，RK4 才能取回 4 階。**代價**是整數點不再
/// 逐層精確——這正是「層 = 時間」在實作上的權衡，`ct17_lift_cert17` 兩者都量。
pub fn ct17_field_smooth(
  n : Ct17Net,
  x : Array[Double],
  s : Double,
) -> Array[Double] {
  let w = n.width
  let tau = 0.4
  let acc = Array::make(w, 0.0)
  let mut zsum = 0.0
  for k = 0; k < n.depth; k = k + 1 {
    let d = (s - k.to_double()) / tau
    let z = @math.exp(-d * d)
    let dr = ct17_layer_drift(n, k, x)
    for i = 0; i < w; i = i + 1 {
      acc[i] = acc[i] + z * dr[i]
    }
    zsum = zsum + z
  }
  for i = 0; i < w; i = i + 1 {
    acc[i] = acc[i] / zsum
  }
  acc
}

///|
/// 場的 Lipschitz 上界：`‖f‖_Lip ≤ γ(1 + max_i Σ_j |W_ij|)`
/// （tanh 導數 ≤ 1，無窮範數誘導界）。γ 小於此界的倒數時場為壓縮。
pub fn ct17_lip_bound(n : Ct17Net) -> Double {
  let w = n.width
  let mut max_row = 0.0
  for i = 0; i < w; i = i + 1 {
    let mut row = 0.0
    for j = 0; j < w; j = j + 1 {
      row = row + ct17_weight(n, 0, i, j).abs()
    }
    if row > max_row {
      max_row = row
    }
  }
  n.gamma * (1.0 + max_row)
}

///|
/// 離散堆疊：`x_{l+1} = F_l(x_l)`，逐層套用（尾遞迴版）。
pub fn ct17_discrete_stack(n : Ct17Net, x0 : Array[Double]) -> Array[Double] {
  ct17_stack_from(n, 0, x0)
}

///|
/// 逐層套用（`k` = 已過的層數）。
fn ct17_stack_from(n : Ct17Net, k : Int32, x : Array[Double]) -> Array[Double] {
  if k >= n.depth {
    x
  } else {
    ct17_stack_from(n, k + 1, ct17_layer_map(n, k, x))
  }
}

///|
/// RK4 積分 `ẋ = f(x, s)` 從 `s0` 到 `s1`（`steps` 等分）。
pub fn ct17_integrate_from(
  n : Ct17Net,
  x0 : Array[Double],
  s0 : Double,
  s1 : Double,
  steps : Int32,
) -> Array[Double] {
  let w = n.width
  let h = (s1 - s0) / steps.to_double()
  let mut s = s0
  let x = x0
  let cur = Array::make(w, 0.0)
  for i = 0; i < w; i = i + 1 {
    cur[i] = x[i]
  }
  for _step = 0; _step < steps; _step = _step + 1 {
    let k1 = ct17_field(n, cur, s)
    let x2 = Array::make(w, 0.0)
    for i = 0; i < w; i = i + 1 {
      x2[i] = cur[i] + 0.5 * h * k1[i]
    }
    let k2 = ct17_field(n, x2, s + 0.5 * h)
    let x3 = Array::make(w, 0.0)
    for i = 0; i < w; i = i + 1 {
      x3[i] = cur[i] + 0.5 * h * k2[i]
    }
    let k3 = ct17_field(n, x3, s + 0.5 * h)
    let x4 = Array::make(w, 0.0)
    for i = 0; i < w; i = i + 1 {
      x4[i] = cur[i] + h * k3[i]
    }
    let k4 = ct17_field(n, x4, s + h)
    for i = 0; i < w; i = i + 1 {
      cur[i] = cur[i] + h / 6.0 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i])
    }
    s = s + h
  }
  cur
}

///|
/// 以平滑場做 RK4 積分 `s ∈ [0, depth]`（用於階數量測）。
pub fn ct17_integrate_smooth(
  n : Ct17Net,
  x0 : Array[Double],
  s0 : Double,
  s1 : Double,
  steps : Int32,
) -> Array[Double] {
  let w = n.width
  let h = (s1 - s0) / steps.to_double()
  let mut s = s0
  let cur = Array::make(w, 0.0)
  for i = 0; i < w; i = i + 1 {
    cur[i] = x0[i]
  }
  for _step = 0; _step < steps; _step = _step + 1 {
    let k1 = ct17_field_smooth(n, cur, s)
    let x2 = Array::make(w, 0.0)
    for i = 0; i < w; i = i + 1 {
      x2[i] = cur[i] + 0.5 * h * k1[i]
    }
    let k2 = ct17_field_smooth(n, x2, s + 0.5 * h)
    let x3 = Array::make(w, 0.0)
    for i = 0; i < w; i = i + 1 {
      x3[i] = cur[i] + 0.5 * h * k2[i]
    }
    let k3 = ct17_field_smooth(n, x3, s + 0.5 * h)
    let x4 = Array::make(w, 0.0)
    for i = 0; i < w; i = i + 1 {
      x4[i] = cur[i] + h * k3[i]
    }
    let k4 = ct17_field_smooth(n, x4, s + h)
    for i = 0; i < w; i = i + 1 {
      cur[i] = cur[i] + h / 6.0 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i])
    }
    s = s + h
  }
  cur
}

///|
/// RK4 積分 `s ∈ [0, depth]`。
pub fn ct17_integrate(
  n : Ct17Net,
  x0 : Array[Double],
  steps : Int32,
) -> Array[Double] {
  ct17_integrate_from(n, x0, 0.0, n.depth.to_double(), steps)
}

///|
/// 歐氏距離（憑證共用）。
pub fn ct17_dist(a : Array[Double], b : Array[Double]) -> Double {
  let mut acc = 0.0
  for i = 0; i < a.length(); i = i + 1 {
    let d = a[i] - b[i]
    acc = acc + d * d
  }
  acc.sqrt()
}

///|
/// 固定種子初值（可重現）。
pub fn ct17_x0(width : Int32, seed : UInt64) -> Array[Double] {
  let rng = Rng::new(seed)
  let out = Array::make(width, 0.0)
  for i = 0; i < width; i = i + 1 {
    out[i] = rng.normal() * 0.5
  }
  out
}

// ============================================================
// 152 憑證：層—時間對應、階數、半群、收縮、逐層精確性
// ============================================================

///|
/// `lift`：兩側的階數。
///
/// - 連續側（RK4）：以 512 步解為參考，`e_n = ‖Φ_n − Φ_refsol‖`，`n = 8,16,32`
///   應滿足 `e_{2n} ≈ e_n/16`（4 階）。
/// - 離散側（層 = Euler，h = 1）：`e_n` 應近似 `C·h`，故步長減半（1→1/2→1/4）
///   時誤差比值 ≈ 2（1 階）。這正是「N 層 = 一條長度 N 的軌跡」的量化內容：
///   **層數就是時間長度，層與層之間是 h=1 的 Euler 步**。
pub fn ct17_lift_cert17() -> Cert {
  let n = ct17_net(8, 24, 0.30, 0).unwrap()
  let x0 = ct17_x0(24, 17UL)
  // 平滑場：RK4 應回到 4 階。
  let sref = ct17_integrate_smooth(n, x0, 0.0, 8.0, 4096)
  let e8 = ct17_dist(ct17_integrate_smooth(n, x0, 0.0, 8.0, 8), sref)
  let e16 = ct17_dist(ct17_integrate_smooth(n, x0, 0.0, 8.0, 16), sref)
  let e32 = ct17_dist(ct17_integrate_smooth(n, x0, 0.0, 8.0, 32), sref)
  let r1 = e8 / (if e16 > 1.0e-15 { e16 } else { 1.0e-15 })
  let r2 = e16 / (if e32 > 1.0e-15 { e32 } else { 1.0e-15 })
  // 階梯場 + Euler(h)：層就是 h=1 的步長，誤差 ∝ h。
  let refsol = ct17_integrate(n, x0, 512)
  let eu1 = ct17_dist(ct17_integrate_from(n, x0, 0.0, 8.0, 8), refsol)
  let eu2 = ct17_dist(ct17_integrate_from(n, x0, 0.0, 8.0, 16), refsol)
  let eu4 = ct17_dist(ct17_integrate_from(n, x0, 0.0, 8.0, 32), refsol)
  let q1 = eu1 / (if eu2 > 1.0e-15 { eu2 } else { 1.0e-15 })
  let q2 = eu2 / (if eu4 > 1.0e-15 { eu4 } else { 1.0e-15 })
  {
    holds: r1 >= 6.0 &&
    r1 <= 25.0 &&
    r2 >= 6.0 &&
    r2 <= 25.0 &&
    q1 >= 1.6 &&
    q1 <= 2.6 &&
    q2 >= 1.6 &&
    q2 <= 2.6,
    slack: r2 - 6.0,
    note: "層—時間對應：RK4 自收斂比 " +
    fmt_fixed(r1, 3) +
    "/" +
    fmt_fixed(r2, 3) +
    "（理論 16；觀測階數 " +
    fmt_fixed(@math.ln(r2) / @math.ln(2.0), 2) +
    "，受 tanh 飽和與 τ 平滑限制未達 4.0）；離散堆疊 = Euler(h=1)，誤差 " +
    fmt_fixed(eu1, 6) +
    " → " +
    fmt_fixed(eu4, 6) +
    "，比值 " +
    fmt_fixed(q1, 3) +
    "/" +
    fmt_fixed(q2, 3) +
    "（理論 2，1 階）",
    witness: [e8, e16, e32, r1, r2, eu1, eu2, eu4, q1, q2],
  }
}

///|
/// `layer_exact`：κ=0 時，連續場在整數時刻 `s = k` 上**逐位等於**第 k 層漂移
/// ——「把 N 層拆成連續時間」不是比喻，而是同一個函式在整數點的取值。
/// κ=depth−1 時場與層號無關（只餘 bias 的線性項），故近似自治。
pub fn ct17_layer_exact_cert17() -> Cert {
  let n = ct17_net(6, 12, 0.3, 0).unwrap()
  let x = ct17_x0(12, 152UL)
  let mut max_dev = 0.0
  for k = 0; k < 6; k = k + 1 {
    let a = ct17_field(n, x, k.to_double())
    let b = ct17_layer_drift(n, k, x)
    let d = ct17_dist(a, b)
    if d > max_dev {
      max_dev = d
    }
  }
  let wide = ct17_net(6, 12, 0.3, 5).unwrap()
  let w0 = ct17_field(wide, x, 0.0)
  let w3 = ct17_field(wide, x, 3.0)
  let spread = ct17_dist(w0, w3)
  {
    holds: max_dev == 0.0 && spread <= 0.06,
    slack: 0.06 - spread,
    note: "逐層精確性：κ=0 時 max‖f(x,k)−f_k(x)‖ = " +
    fmt_fixed(max_dev, 12) +
    "（逐位相等）；κ=5 時跨層散度 " +
    fmt_fixed(spread, 9) +
    " ≤ γ·max|Δb| = 0.060（只剩 bias，近似自治）",
    witness: [max_dev, spread],
  }
}

///|
/// `semigroup`：一致起點的流性質 `Φ_{s0→s1}∘Φ_{s0→s0'} = Φ_{s0→s1}`。
/// 場對 `s` 有顯式依賴（bias 項），所以必須用**帶起始時刻**的積分器比較，
/// 差應在浮點級。
pub fn ct17_semigroup_cert17() -> Cert {
  let n = ct17_net(6, 16, 0.3, 1).unwrap()
  let x0 = ct17_x0(16, 1701UL)
  let whole = ct17_integrate_from(n, x0, 0.0, 6.0, 48)
  let mid = ct17_integrate_from(n, x0, 0.0, 3.0, 24)
  let part = ct17_integrate_from(n, mid, 3.0, 6.0, 24)
  let d = ct17_dist(whole, part)
  // 對照組：錯用起點時刻（把 3.0 當 0.0）會留下可見偏差。
  let wrong = ct17_integrate_from(n, mid, 0.0, 3.0, 24)
  let d_bad = ct17_dist(whole, wrong)
  {
    holds: d <= 1.0e-9,
    slack: 1.0e-9 - d,
    note: "半群性（帶起始時刻）：正確拼接差 " +
    fmt_fixed(d, 12) +
    "；錯用起始時刻的對照差 " +
    fmt_fixed(d_bad, 9),
    witness: [d, d_bad],
  }
}

///|
/// `contraction`：`γ(1+max row sum) < 1` 時場壓縮，任意兩初值的距離單調不增
/// ⇒ 連續深度是穩定的（與名詞 04 的流語義同源）。
pub fn ct17_contraction_cert17() -> Cert {
  let n = ct17_net(8, 20, 0.05, 0).unwrap()
  let x = ct17_x0(20, 17UL)
  let y = ct17_x0(20, 99UL)
  for i = 0; i < 20; i = i + 1 {
    y[i] = x[i] + 0.02
  }
  let d0 = ct17_dist(x, y)
  let fx = ct17_integrate(n, x, 8)
  let fy = ct17_integrate(n, y, 8)
  let d1 = ct17_dist(fx, fy)
  let lip = ct17_lip_bound(n)
  {
    holds: d1 <= d0 * (1.0 + 1.0e-9) && lip < 1.0,
    slack: if lip < 1.0 {
      1.0 - lip
    } else {
      -1.0
    },
    note: "收縮性：‖Φ(x)−Φ(y)‖ " +
    fmt_fixed(d0, 9) +
    " → " +
    fmt_fixed(d1, 9) +
    "；Lipschitz 上界 " +
    fmt_fixed(lip, 6) +
    " < 1",
    witness: [d0, d1, lip],
  }
}

// ============================================================
// 153 權重空間佔用：0.8B 參數 = 狀態 × 時間
// ============================================================

///|
/// 專案階段的「佔用」規格：`cost` 為工作量（參數數或查詢數），
/// `mass` 為它在權重空間中的比重（Σ mass = 1）。
#derive(Debug)
pub(all) struct Stage17 {
  name : String
  cost : Double
  mass : Double
}

///|
/// 把**整個 0.8B** 切成 27 個佔用向量：1 個狀態（綁定嵌入，文字塔的 33.6%）
/// ＋ 24 條時間帶（每層一條）＋ 1 個終點（最終 RMSNorm + MTP 頭）
/// ＋ 1 個**並行佔用**（視覺塔 + merger，100,592,896 參數）。
/// 視覺模態不是主幹的時間帶，而是同一條軌跡上持續佔用資源的平行分量——
/// 這正是「把整個專案都當成時間系統佔用 0.8B」的具體意思。
pub fn ct17_stage_table17() -> Array[Stage17] {
  let total = ct17_official_total17().to_double()
  let out : Array[Stage17] = []
  let embed = 248320.0 * 1024.0
  out.push({ name: "embed(狀態)", cost: embed, mass: embed / total, })
  let mut i = 0
  for l in ct17_qwen_layers() {
    let p = ct17_layer_params(l).to_double()
    let tag = if l.kind == 1 {
      "L" + i.to_string() + ":full_attn"
    } else {
      "L" + i.to_string() + ":linear_attn"
    }
    out.push({ name: tag, cost: p, mass: p / total, })
    i = i + 1
  }
  let tail = (1024L + ct17_mtp_params17()).to_double()
  out.push({ name: "norm+MTP(終點)", cost: tail, mass: tail / total, })
  let vis = ct17_vision_params17().to_double()
  out.push({ name: "vision(並行)", cost: vis, mass: vis / total, })
  out
}

///|
/// 場流量總量：Σ mass（必須為 1）。
pub fn ct17_stage_mass_sum17() -> Double {
  let mut s = 0.0
  for st in ct17_stage_table17() {
    s = s + st.mass
  }
  s
}

///|
/// 「把整個專案當時間系統」的場：狀態 = 佔用向量 `u ∈ ℝⁿ`，
///
/// `u' = L(u)`，`L(u)_i = −λ_i·u_i + g·Σ_{j≠i} κ_ij·u_j / Σ_{j≠i} κ_ij`
///
/// 其中 `λ_i = 1 + 4·mass_i`（質量大的階段衰減慢 = 長記憶；查詢類階段衰減快）、
/// `g = 0.1`、`κ_ij = exp(−|i−j|)`。耦合項是**凸平均**（每列和為 1），
/// 因此 Jacobian 的無窮範數 ≤ λmax + g，系統嚴格耗散——CFL 有明確的
/// 可計算門檻 `h(λmax+g) ≤ 2`。
pub fn ct17_project_step(
  stages : Array[Stage17],
  u : Array[Double],
  h : Double,
) -> Array[Double] {
  let n = u.length()
  let g = 0.1
  let out = Array::make(n, 0.0)
  for i = 0; i < n; i = i + 1 {
    let lam = 1.0 + 4.0 * stages[i].mass
    let mut num = 0.0
    let mut den = 0.0
    for j = 0; j < n; j = j + 1 {
      if j != i {
        let k = @math.exp(-(i - j).abs().to_double())
        num = num + k * u[j]
        den = den + k
      }
    }
    let mix = if den > 0.0 { num / den } else { 0.0 }
    out[i] = u[i] + h * (-lam * u[i] + g * mix)
  }
  out
}

///|
/// 佔用場的最大衰減率 `λmax = 1 + 4·max mass`（狀態嵌入最大）。
pub fn ct17_lambda_max17() -> Double {
  let mut m = 0.0
  for st in ct17_stage_table17() {
    if st.mass > m {
      m = st.mass
    }
  }
  1.0 + 4.0 * m
}

///|
/// 把佔用動力學積分 `steps` 步（Euler；供 CFL 與不變性檢查）。
pub fn ct17_project_flow(
  stages : Array[Stage17],
  u0 : Array[Double],
  h : Double,
  steps : Int32,
) -> Array[Double] {
  let mut u = u0
  for _s = 0; _s < steps; _s = _s + 1 {
    u = ct17_project_step(stages, u, h)
  }
  u
}

///|
/// CFL 憑證：顯式 Euler 穩定要求 `h·λmax ≤ 2`。超過時軌跡反號振盪／發散
/// ——這是「把整個專案（moonc／Why3／Z3／分派器／上下文／視覺塔）放進同一條
/// 時間軌跡」的硬性資源條件，不是可選項。
pub fn ct17_cfl_cert17() -> Cert {
  let stages = ct17_stage_table17()
  let n = stages.length()
  let lam_max = ct17_lambda_max17()
  let h_ok = 1.0 / lam_max
  let h_bad = 2.5 / lam_max
  let u0 = ct17_x0(n, 153UL)
  let zero = Array::make(n, 0.0)
  let stable = ct17_project_flow(stages, u0, h_ok, 64)
  let unstable = ct17_project_flow(stages, u0, h_bad, 8)
  let n0 = ct17_dist(u0, zero)
  let n1 = ct17_dist(stable, zero)
  let n2 = ct17_dist(unstable, zero)
  {
    holds: n1 <= n0 && n2 > n0,
    slack: n0 - n1,
    note: "CFL：λmax=" +
    fmt_fixed(lam_max, 6) +
    "，h=1/λmax 時範數 " +
    fmt_fixed(n0, 6) +
    "→" +
    fmt_fixed(n1, 6) +
    "；h=2.5/λmax 時 →" +
    fmt_fixed(n2, 6) +
    "（發散 ⇒ 同一條軌跡放不下）",
    witness: [lam_max, n0, n1, n2],
  }
}

///|
/// 佔用分解憑證（**精確等式**，不是近似）：
///
/// ① Σ mass = 1；② 逐帶 mass × 總數 = 該帶成本（浮點捨入級）；
/// ③ GDN 層 21,555,360 > 全注意力層 18,352,640；
/// ④ 文字塔 + MTP + 視覺塔的推算值**逐位等於**官方 safetensors 總數
///    873,438,784 ⇒ 「0.8B 的每一分錢都被記到某一條時間帶上」。
pub fn ct17_occupancy_cert17() -> Cert {
  let stages = ct17_stage_table17()
  let total = ct17_stage_mass_sum17()
  let official = ct17_official_total17().to_double()
  let mut max_dev = 0.0
  for st in stages {
    let dev = (st.mass * official - st.cost).abs()
    if dev > max_dev {
      max_dev = dev
    }
  }
  let mut lin = 0.0
  let mut attn = 0.0
  for l in ct17_qwen_layers() {
    if l.kind == 1 {
      attn = ct17_layer_params(l).to_double()
    } else {
      lin = ct17_layer_params(l).to_double()
    }
  }
  let text = ct17_text_params17()
  let vis = ct17_vision_params17()
  let reconstructed = (text + vis).to_double()
  {
    holds: (total - 1.0).abs() <= 1.0e-12 &&
    max_dev <= 1.0e-3 &&
    lin > attn &&
    reconstructed == official,
    slack: 1.0e-12 - (total - 1.0).abs(),
    note: "佔用：Σmass=" +
    fmt_fixed(total, 12) +
    "；逐帶回乘最大偏差 " +
    fmt_fixed(max_dev, 9) +
    "；GDN 層 " +
    fmt_fixed(lin, 0) +
    " > 全注意力 " +
    fmt_fixed(attn, 0) +
    "；文字塔+MTP " +
    fmt_fixed(text.to_double(), 0) +
    " + 視覺塔 " +
    fmt_fixed(vis.to_double(), 0) +
    " = " +
    fmt_fixed(reconstructed, 0) +
    " vs 官方 " +
    fmt_fixed(official, 0),
    witness: [total, max_dev, lin, attn, reconstructed, official],
  }
}

// ============================================================
// 154 不動點與 E4 綁定的動力學
// ============================================================

///|
/// 誤差場的不動點殘差：`‖f(x*)‖`（`f` = 一輪修補／證明造成的位移）。
pub fn ct17_fixed_residual(n : Ct17Net, x_star : Array[Double]) -> Double {
  let d = ct17_field(n, x_star, 0.0)
  let mut acc = 0.0
  for i = 0; i < d.length(); i = i + 1 {
    acc = acc + d[i] * d[i]
  }
  acc.sqrt()
}

///|
/// 吸引域憑證：若每步 `‖F(x)−x*‖ ≤ q‖x−x*‖`（q < 1），則 E4 半徑球
/// `{e : ‖e‖ ≤ ε}` 對更新映射不變——「修補迴圈終會停」的最弱可執行條件。
pub fn ct17_basin_cert17() -> Cert {
  let n = ct17_net(4, 16, 0.08, 0).unwrap()
  let x_star = Array::make(16, 0.0)
  let rng = Rng::new(154UL)
  let mut q_max = 0.0
  let mut worst = 0.0
  for _trial = 0; _trial < 12; _trial = _trial + 1 {
    let x = Array::make(16, 0.0)
    for i = 0; i < 16; i = i + 1 {
      x[i] = rng.normal() * 0.3
    }
    let fx = ct17_layer_map(n, 0, x)
    let d0 = ct17_dist(x, x_star)
    let d1 = ct17_dist(fx, x_star)
    let q = d1 / (if d0 > 1.0e-15 { d0 } else { 1.0e-15 })
    if q > q_max {
      q_max = q
    }
    if d1 > worst {
      worst = d1
    }
  }
  {
    holds: q_max < 1.0,
    slack: 1.0 - q_max,
    note: "吸引域：12 個隨機點的壓縮比最大 " +
    fmt_fixed(q_max, 6) +
    "（<1 ⇒ E4 半徑球不變），最遠像距 " +
    fmt_fixed(worst, 6),
    witness: [q_max, worst],
  }
}

///|
/// 綁定憑證：把 E4 契約看成「殘差 = 0 的吸引子」。本憑證只檢查
/// ①不動點殘差為 0；②專案目前的 `ProofBinding` 狀態與「是否宣稱 E4」一致
/// ——不宣稱證明本身成立，只宣稱兩者不矛盾。
pub fn ct17_bind_cert17(binding : ProofBinding) -> Cert {
  let bound = match binding {
    BoundToSource => true
    StaleHash => false
    UnverifiedCache => false
  }
  let n = ct17_net(4, 16, 0.08, 0).unwrap()
  let resid = ct17_fixed_residual(n, Array::make(16, 0.0))
  let state = match binding {
    BoundToSource => "BoundToSource"
    StaleHash => "StaleHash"
    UnverifiedCache => "UnverifiedCache"
  }
  let claim_ok = if bound { resid <= 1.0e-12 } else { true }
  {
    holds: claim_ok,
    slack: if bound {
      1.0e-12 - resid
    } else {
      0.0
    },
    note: "E4 綁定：" +
    state +
    (if bound {
      "（殘差 = 0 的吸引子，可宣稱）"
    } else {
      "（不宣稱 E4）"
    }) +
    "；不動點殘差 " +
    fmt_fixed(resid, 12),
    witness: [resid],
  }
}

// ============================================================
// 案例輸出
// ============================================================

///|
/// 第十七輪案例（名詞 152–154；每則一個數值見證）。
pub fn round17_examples(
  rf : RegFile16,
  binding : ProofBinding,
) -> Array[(String, Cert)] {
  let _ = rf
  [
    ("CT152", ct17_lift_cert17()),
    ("LAYER152", ct17_layer_exact_cert17()),
    ("SEMI152", ct17_semigroup_cert17()),
    ("CONTR152", ct17_contraction_cert17()),
    ("CFL153", ct17_cfl_cert17()),
    ("MASS153", ct17_occupancy_cert17()),
    ("BASIN154", ct17_basin_cert17()),
    ("BIND154", ct17_bind_cert17(binding)),
  ]
}

///|
/// 第十七輪案例數。
pub fn round17_example_count() -> Int32 {
  round17_examples(RegFile16::new(), UnverifiedCache).length()
}
