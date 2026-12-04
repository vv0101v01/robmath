///|
/// 第九輪支柱：有限抽象／策略證書與跨輪圖算子。
/// actions[s][a] 為控制選擇後所有可能的擾動後繼；使用稀疏整數陣列，不受 64 位元遮罩限制。
#derive(Eq, Debug)
pub(all) struct SparseGame9 {
  actions : Array[Array[Array[Int32]]]
}

///|
/// 建立並驗證非阻塞有限擾動博弈，複製轉移以降低別名風險。
pub fn sparse_game9(
  actions : Array[Array[Array[Int32]]],
) -> Result[SparseGame9, String] {
  let n = actions.length()
  if n == 0 {
    return Err("狀態集合不得為空")
  }
  let copy : Array[Array[Array[Int32]]] = []
  for row in actions {
    if row.length() == 0 {
      return Err("狀態缺少控制")
    }
    let cs : Array[Array[Int32]] = []
    for succ in row {
      if succ.length() == 0 {
        return Err("動作缺少擾動後繼")
      }
      for t in succ {
        if t < 0 || t >= n {
          return Err("後繼越界")
        }
      }
      cs.push(succ.copy())
    }
    copy.push(cs)
  }
  Ok({ actions: copy, })
}

///|
/// 檢驗公開資料結構，防止偽造或修改造成越界與空後繼。
fn game_valid9(g : SparseGame9) -> Bool {
  let n = g.actions.length()
  if n == 0 {
    return false
  }
  for row in g.actions {
    if row.length() == 0 {
      return false
    }
    for succ in row {
      if succ.length() == 0 {
        return false
      }
      for t in succ {
        if t < 0 || t >= n {
          return false
        }
      }
    }
  }
  true
}

///|
/// 不限 64 個狀態：計算每一步的存在前向映像（所有動作及擾動取聯集）。
pub fn sparse_post9(
  g : SparseGame9,
  states : Array[Bool],
) -> Result[Array[Bool], String] {
  let n = g.actions.length()
  if !game_valid9(g) || states.length() != n {
    return Err("圖或狀態集合無效")
  }
  let out = Array::make(n, false)
  for s = 0; s < n; s = s + 1 {
    if states[s] {
      for action in g.actions[s] {
        for t in action {
          out[t] = true
        }
      }
    }
  }
  Ok(out)
}

///|
/// 稀疏受控前驅：∃ 控制 a，∀ 後繼 t∈Post(s,a)，t∈T。
/// 同時輸出每個狀態的動作見證，-1 表示無見證。
pub fn sparse_cpre9(
  g : SparseGame9,
  target : Array[Bool],
) -> Result[(Array[Bool], Array[Int32]), String] {
  let n = g.actions.length()
  if !game_valid9(g) || target.length() != n {
    return Err("圖或目標集合無效")
  }
  let pre = Array::make(n, false)
  let policy = Array::make(n, -1)
  for s = 0; s < n; s = s + 1 {
    for a = 0; a < g.actions[s].length(); a = a + 1 {
      let mut all = true
      for t in g.actions[s][a] {
        if !target[t] {
          all = false
          break
        }
      }
      if all {
        pre[s] = true
        policy[s] = a
        break
      }
    }
  }
  Ok((pre, policy))
}

///|
/// 至多 k 步目標集的逐層動態規劃。每一步策略對所有擾動均有效。
pub fn sparse_must_reach9(
  g : SparseGame9,
  target : Array[Bool],
  k : Int32,
) -> Result[(Array[Array[Bool]], Array[Array[Int32]]), String] {
  if !game_valid9(g) || target.length() != g.actions.length() || k < 0 {
    return Err("圖、目標或步數無效")
  }
  let levels = [target.copy()]
  let policies : Array[Array[Int32]] = []
  let mut cur = target.copy()
  for _i = 0; _i < k; _i = _i + 1 {
    let (pre, policy) = sparse_cpre9(g, cur).unwrap()
    let next = Array::make(cur.length(), false)
    for s = 0; s < cur.length(); s = s + 1 {
      next[s] = target[s] || pre[s]
    }
    policies.push(policy)
    levels.push(next)
    cur = next
  }
  Ok((levels, policies))
}

///|
/// 精化／仿真關係的局部證書：給定函數抽象 map，逐條檢查具體邊的抽象對應邊；
/// 若初態、危險標籤也相容，抽象可達安全可藉歸納推出具體可達安全。
pub fn graph_simulation9(
  concrete : Array[Array[Int32]],
  abstract_adj : Array[Array[Int32]],
  map : Array[Int32],
) -> Result[Bool, String] {
  let n = concrete.length()
  let m = abstract_adj.length()
  if n == 0 || m == 0 || map.length() != n {
    return Err("圖或映射維度錯誤")
  }
  for row in abstract_adj {
    for t in row {
      if t < 0 || t >= m {
        return Err("抽象圖邊越界")
      }
    }
  }
  for s = 0; s < n; s = s + 1 {
    if map[s] < 0 || map[s] >= m {
      return Err("抽象映射越界")
    }
    for t in concrete[s] {
      if t < 0 || t >= n {
        return Err("具體圖邊越界")
      }
      let mut found = false
      for u in abstract_adj[map[s]] {
        if u == map[t] {
          found = true
          break
        }
      }
      if !found {
        return Ok(false)
      }
    }
  }
  Ok(true)
}

///|
/// 有限候選 CEGIS 結果：成功給索引，否則候選窮盡；反例是逐個候選被拒原因。
#derive(Eq, Debug)
pub(all) struct InvariantSearch9 {
  chosen : Int32
  counterexamples : Array[String]
}

///|
/// 有限候選不變量的反例導引篩選：每候選須含全部初態、包含於 safe、對所有動作擾動閉合。
/// 出錯／搜尋窮盡不證明不存在其他形式的不變量。
pub fn invariant_cegis9(
  g : SparseGame9,
  init : Array[Bool],
  safe : Array[Bool],
  candidates : Array[Array[Bool]],
) -> Result[InvariantSearch9, String] {
  let n = g.actions.length()
  if !game_valid9(g) || init.length() != n || safe.length() != n {
    return Err("圖、初態或安全集維度錯誤")
  }
  for c in candidates {
    if c.length() != n {
      return Err("候選集合維度錯誤")
    }
  }
  let failures : Array[String] = []
  for index = 0; index < candidates.length(); index = index + 1 {
    let c = candidates[index]
    let mut reason = ""
    for s = 0; s < n; s = s + 1 {
      if init[s] && !c[s] {
        reason = "漏掉初態 " + s.to_string()
        break
      }
      if c[s] && !safe[s] {
        reason = "包含不安全狀態 " + s.to_string()
        break
      }
    }
    if reason == "" {
      for s = 0; s < n; s = s + 1 {
        if c[s] {
          for a = 0; a < g.actions[s].length(); a = a + 1 {
            for t in g.actions[s][a] {
              if !c[t] {
                reason = "違反閉合：" +
                  s.to_string() +
                  " → " +
                  t.to_string()
                break
              }
            }
            if reason != "" {
              break
            }
          }
        }
        if reason != "" {
          break
        }
      }
    }
    if reason == "" {
      return Ok({ chosen: index, counterexamples: failures, })
    }
    failures.push(reason)
  }
  Ok({ chosen: -1, counterexamples: failures, })
}

///|
/// 第七輪 CEGAR 結果的三分消歧；超時／未完成不能被當成真實反例。
#derive(Eq, Debug)
pub(all) enum CegarStatus9 {
  AbstractSafe9
  ConcreteUnsafe9
  RefinementUnknown9
}

///|
/// 包裝舊 CEGAR，將抽象安全、具體不安全、預算耗盡區分；仍會計算完整有限具體可達集。
pub fn cegar_status9(
  rf : RegFile16,
  n : Int32,
  adj : Array[Array[Int32]],
  init : UInt64,
  unsafe_mask : UInt64,
  partition : Array[Array[Int32]],
  budget : Int32,
) -> Result[CegarStatus9, String] {
  let rep = match
    cegar_verify_loop(rf, n, adj, init, unsafe_mask, partition, budget) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if rep.safe_certified {
    return Ok(AbstractSafe9)
  }
  let reachable = match reach7(rf, adj, init) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  if (reachable & unsafe_mask) != 0UL {
    Ok(ConcreteUnsafe9)
  } else {
    Ok(RefinementUnknown9)
  }
}

///|
/// 餘歸納支柱：計算有限標記轉移系統上的最大強雙模擬關係。
/// 以標籤相同的所有狀態對為上界，反覆剔除任一方向無法匹配後繼的狀態對，直到最大不動點。
/// 支援自環、死鎖及任意有限狀態數；不包含弱雙模擬、機率雙模擬或無限系統。
pub fn strong_bisimulation9(
  adj : Array[Array[Int32]],
  labels : Array[UInt64],
) -> Result[Array[Array[Bool]], String] {
  let n = adj.length()
  if n == 0 || labels.length() != n {
    return Err("轉移圖或標籤維度錯誤")
  }
  for row in adj {
    for dest in row {
      if dest < 0 || dest >= n {
        return Err("邊越界")
      }
    }
  }
  let mut relation : Array[Array[Bool]] = []
  for i = 0; i < n; i = i + 1 {
    let row = Array::make(n, false)
    for j = 0; j < n; j = j + 1 {
      row[j] = labels[i] == labels[j]
    }
    relation.push(row)
  }
  let mut changed = true
  while changed {
    changed = false
    let next : Array[Array[Bool]] = []
    for i = 0; i < n; i = i + 1 {
      let row = relation[i].copy()
      for j = 0; j < n; j = j + 1 {
        if row[j] {
          for a in adj[i] {
            let mut matched = false
            for b in adj[j] {
              if relation[a][b] {
                matched = true
                break
              }
            }
            if !matched {
              row[j] = false
              break
            }
          }
          if row[j] {
            for b in adj[j] {
              let mut matched = false
              for a in adj[i] {
                if relation[a][b] {
                  matched = true
                  break
                }
              }
              if !matched {
                row[j] = false
                break
              }
            }
          }
          if !row[j] {
            changed = true
          }
        }
      }
      next.push(row)
    }
    relation = next
  }
  Ok(relation)
}

///|
/// 安全精化證書：檢查邊模擬、初態映射，以及具體危險狀態皆映入抽象危險狀態，
/// 並明確計算抽象可達集。成功依路徑歸納蘊含具體系統初態不可達危險狀態。
pub fn simulation_safety9(
  concrete : Array[Array[Int32]],
  abstract_adj : Array[Array[Int32]],
  map : Array[Int32],
  concrete_init : Array[Bool],
  abstract_init : Array[Bool],
  concrete_bad : Array[Bool],
  abstract_bad : Array[Bool],
) -> Result[Bool, String] {
  let n = concrete.length()
  let m = abstract_adj.length()
  if concrete_init.length() != n ||
    concrete_bad.length() != n ||
    abstract_init.length() != m ||
    abstract_bad.length() != m {
    return Err("安全標籤或初態維度錯誤")
  }
  let sim = match graph_simulation9(concrete, abstract_adj, map) {
    Ok(b) => b
    Err(e) => return Err(e)
  }
  if !sim {
    return Ok(false)
  }
  for s = 0; s < n; s = s + 1 {
    if concrete_init[s] && !abstract_init[map[s]] {
      return Ok(false)
    }
    if concrete_bad[s] && !abstract_bad[map[s]] {
      return Ok(false)
    }
  }
  let mut seen = abstract_init.copy()
  let mut changed = true
  while changed {
    changed = false
    let next = seen.copy()
    for a = 0; a < m; a = a + 1 {
      if seen[a] {
        for b in abstract_adj[a] {
          if !next[b] {
            next[b] = true
            changed = true
          }
        }
      }
    }
    seen = next
  }
  for a = 0; a < m; a = a + 1 {
    if seen[a] && abstract_bad[a] {
      return Ok(false)
    }
  }
  Ok(true)
}
