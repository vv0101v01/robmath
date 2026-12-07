#!/usr/bin/env bash
# U6 端到端驗證：MoonBit 匯出 SDP → Clarabel 求解 → MoonBit 精確驗證。
#
# 用法：bash scripts/verify_clarabel.sh
# 依賴：moon（MoonBit 工具鏈）、python3 + clarabel + scipy + numpy
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.moon/bin:$PATH"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "== U6 端到端：五題 SOS 問題（預期全部 PASS）=="
for i in 0 1 2 3 4; do
  moon run cli -- sdp-export "$i" 2>/dev/null > "$TMP/p.json"
  python3 tools/clarabel_solve.py "$TMP/p.json" "$TMP/s.json" > /dev/null
  echo -n "P$i: "
  moon run cli -- sdp-verify "$i" "$TMP/s.json" 2>/dev/null
done

echo
echo "== 自訂問題（重複項相加）=="
cat > "$TMP/custom.json" << 'EOF'
{"basis": [[1,0],[0,1]], "p": [[2,0,1,2],[2,0,1,2],[0,2,1,1]], "objective": "max_t"}
EOF
python3 tools/clarabel_solve.py "$TMP/custom.json" "$TMP/custom_s.json"
moon run cli -- sdp-verify-file "$TMP/custom.json" "$TMP/custom_s.json"
echo
echo "== Motzkin（非 SOS）：Clarabel 回邊界點，精確驗證必須拒絕 =="
moon run cli -- sdp-export 5 > "$TMP/motz.json"
python3 tools/clarabel_solve.py "$TMP/motz.json" "$TMP/motz_s.json"
if moon run cli -- sdp-verify-file "$TMP/motz.json" "$TMP/motz_s.json" > "$TMP/rejection.txt"; then
  echo "錯誤：非 SOS 候選竟然通過精確驗證" >&2
  exit 1
else
  cat "$TMP/rejection.txt"
  grep -q "sdp-verify-file FAIL: 未找到精確 SOS 證書" "$TMP/rejection.txt"
  echo "MoonBit 精確驗證拒絕該候選；這不是非 SOS 的形式證明。"
fi

echo
echo "== 完成 =="
