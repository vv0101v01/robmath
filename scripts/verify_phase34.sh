#!/usr/bin/env bash
# RoB-Math Phase 3–4 驗收（正式閘門；成本約束：只跑 wasm 一個後端）
# 用法：bash scripts/verify_phase34.sh
#
# 本腳本只驗 Phase 3/4 的新增契約；Phase 0–2 由 verify_phase012.sh 負責。
# 兩者可串接：bash scripts/verify_phase012.sh && bash scripts/verify_phase34.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
export PATH="$HOME/.moon/bin:$PATH"

fail=0
step() {
  local name="$1"; shift
  echo "── $name"
  if "$@"; then
    echo "   PASS"
  else
    echo "   FAIL"
    fail=1
  fi
}

echo "==== RoB-Math Phase 3–4 驗收 ===="
echo "工具鏈：$(moon version 2>/dev/null | head -1)"
echo

# ── Phase 3：動作空間 ──
step "moon check --deny-warn"            moon check --deny-warn
step "kb 重建（170 檔案 / 151 名詞）"     moon run tools -- agent-kb
step "kb 對帳（嚴格邊 ≥ 2000）"          moon run tools -- agent-kb --check
step "權重快照重建"                       moon run tools -- agent-weights
step "agent-actions 生成 + 閘門"          moon run tools -- agent-actions
step "CLI agent-actions --check（110/110）" moon run cli -- agent-actions --check

# 151/151 名詞可達、100% 可達率的硬性斷言（輸出字串層）
echo "── agent-actions 151/151 硬斷言"
out=$(moon run cli -- agent-actions --check 2>&1 | tail -1)
echo "$out"
if [[ "$out" == *"reach=100%"* && "$out" == *"concepts=151/151"* && "$out" == *"PASS"* ]]; then
  echo "   PASS"
else
  echo "   FAIL"
  fail=1
fi

# agent/actions.json 必須存在且含 117 動作
echo "── agent/actions.json 產物檢查"
if [ -f agent/actions.json ] && grep -q '"total": 131' agent/actions.json; then
  echo "   PASS（131 動作已落盤）"
else
  echo "   FAIL"
  fail=1
fi

# ── Phase 4：System-2 智能體 ──
step "agent-selftest（22 項端到端契約）" moon run cli -- agent-selftest
step "agent-ask 正向（E4 驗證通過）"      moon run cli -- agent-ask 證明 Lyapunov 穩定

# agent-rpc 單點 NDJSON：三行輸入 → 三行 JSON，且第 2/3 行必須 accepted=false
echo "── agent-rpc NDJSON（stdio）"
rpc=$(printf '{"q": "證明 Lyapunov 穩定"}\n{"q": "搜尋 sturm cert"}\n{"q": "xyz"}\n' \
  | moon run cli -- agent-rpc 2>&1)
echo "$rpc" | head -3
lines=$(echo "$rpc" | grep -c '"ok": true')
acc=$(echo "$rpc" | grep -c '"accepted": true')
if [ "$lines" = "3" ] && [ "$acc" = "1" ]; then
  echo "   PASS（3 行回應，僅 1 行接受）"
else
  echo "   FAIL（lines=$lines accepted=$acc）"
  fail=1
fi

# 白箱測試：Phase 3/4 專檔（≥25 條，含 ≥8 條必攔負向）
echo "── 白箱測試 r_agent_phase34_wbtest.mbt（34 條）"
wbt=$(moon test -p vv0101v01/robmath/mbt --file r_agent_phase34_wbtest.mbt --target wasm 2>&1 | tail -1)
echo "$wbt"
if [[ "$wbt" == *"failed: 0"* ]]; then
  echo "   PASS"
else
  echo "   FAIL"
  fail=1
fi

# 全量 wasm 測試（成本約束：只有 wasm）
step "moon test --target wasm（全量 304）" moon test --target wasm

# ── 既有閘門不得回歸 ──
step "定理套件 suite 274/274"   bash -c 'moon run cli -- suite | grep -q "274 / 274"'
step "check-layers（SCC=0）"    moon run tools -- check-layers
step "agent-weights --check"    moon run cli -- agent-weights --check

echo
if [ "$fail" -eq 0 ]; then
  echo "==== Phase 3–4 全部 PASS ===="
else
  echo "==== Phase 3–4 有 FAIL（見上）===="
  exit 1
fi
