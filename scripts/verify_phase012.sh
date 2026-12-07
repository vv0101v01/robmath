#!/usr/bin/env bash
# RoB-Math Phase 0–2 驗收（正式閘門；成本約束：只跑 wasm 一個後端）
# 用法：bash scripts/verify_phase012.sh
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

echo "==== RoB-Math Phase 0–2 驗收 ===="
echo "工具鏈：$(moon version 2>/dev/null | head -1)"
echo

# Phase 0：零警告、解環、誠實綁定
step "moon check --deny-warn"        moon check --deny-warn
step "moon prove（16 契約）"          moon prove
step "proof gate（雜湊綁定）"         moon run tools -- check-proof
step "proof-status（E4 誠實三態）"    moon run cli -- proof-status
step "check-layers（SCC=0）"          moon run tools -- check-layers

# Phase 1：知識圖
step "agent-kb 生成"                  moon run tools -- agent-kb
step "agent-kb --check（自對帳）"      moon run tools -- agent-kb --check

# Phase 2：雙軌權重
step "agent-weights 生成"             moon run tools -- agent-weights
step "agent-weights --check（硬斷言）" moon run cli -- agent-weights --check

# 一般測試（wasm only）
step "moon test --target wasm"        moon test --target wasm
step "定理套件 274/274"               moon run cli -- suite

echo
if [ "$fail" -eq 0 ]; then
  echo "==== 全部通過 ===="
else
  echo "==== 有失敗項目（見上方 FAIL）===="
fi
exit "$fail"
