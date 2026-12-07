#!/usr/bin/env bash
# MassFlow FFI build -- one script, no external build system required.
#
#   ./build.sh            # build all four shared objects into cffi/build/
#   ./build.sh --check    # build, then run the C smoke test
#
# Layout produced:
#   cffi/build/libmf_cvc5.so        cvc5 1.4.2   (static libcvc5.a + gmp/cln/cocoa/...)
#   cffi/build/libmf_highs.so       HiGHS 1.16.1 (static libhighs.a)
#   cffi/build/libmf_sym.so         SymEngine 0.15.0 + Boost.Multiprecision 1.89.0
#   cffi/build/libmassflow_ffi.so   the 11-symbol C ABI (pure C, dlopen-only)
#
# Everything is looked up under $VENDOR (default /home/user/vendor).
set -euo pipefail

VENDOR="${VENDOR:-/home/user/vendor}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/build"
ADP="$HERE/adapters"
# Link on a local filesystem, then copy: some network filesystems make ld die
# with SIGBUS while writing a ~50 MB shared object.
STAGE="${MF_STAGE:-/tmp/massflow_ffi_stage}"
rm -rf "$STAGE"
mkdir -p "$STAGE" "$OUT"

CXX="${CXX:-g++}"
CC="${CC:-gcc}"
CXXFLAGS="-O2 -std=c++17 -fPIC -shared"
CFLAGS="-O2 -fPIC -shared -Wall -Wextra"

say() { printf '\033[1m[build]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------- cvc5 1.4.2
say "cvc5 1.4.2 -> libmf_cvc5.so"
$CXX $CXXFLAGS -I "$VENDOR/cvc5/include" -o "$STAGE/libmf_cvc5.so" \
  "$ADP/cvc5_adapter.cpp" \
  -L "$VENDOR/cvc5/lib" \
  -Wl,--start-group -lcvc5 -lcocoa -lcln -lgmp -lglpk -lcadical \
  -lpicpoly -lpicpolyxx -lnormaliz -lmpfr -Wl,--end-group \
  -lstdc++ -lm -lpthread

# -------------------------------------------------------------- HiGHS 1.16.1
say "HiGHS 1.16.1 -> libmf_highs.so"
$CXX $CXXFLAGS -o "$STAGE/libmf_highs.so" "$ADP/highs_adapter.cpp" \
  -Wl,--start-group "$VENDOR/highs/build/lib/libhighs.a" -Wl,--end-group \
  -lstdc++ -lm -lpthread -l:libdeflate.so.0 -lz

# ------------------------------------- SymEngine 0.15.0 + Boost.Multiprecision
say "SymEngine 0.15.0 + Boost 1.89.0 -> libmf_sym.so"
$CXX $CXXFLAGS \
  -I "$VENDOR/symengine" -I "$VENDOR/symengine/build" -I "$VENDOR/boost_headers" \
  -o "$STAGE/libmf_sym.so" "$ADP/symengine_bridge.cpp" \
  -Wl,--start-group "$VENDOR/symengine/build/symengine/libsymengine.a" -Wl,--end-group \
  -lstdc++ -lm -lpthread -lgmp

# ------------------------------------------------------- Clarabel 0.11.1 (Rust)
say "Clarabel 0.11.1 -> libmf_clarabel.so"
if command -v cargo >/dev/null 2>&1; then
  ( cd "$ADP/clarabel_cdylib" && \
    CARGO_HOME="${CARGO_HOME:-$HOME/.cargohome}" \
    CARGO_TARGET_DIR="${MF_CARGO_TARGET:-/tmp/massflow_clarabel_target}" \
    cargo build --release --offline >/dev/null && \
    cp "${MF_CARGO_TARGET:-/tmp/massflow_clarabel_target}/release/libclarabel_cdylib.so" \
       "$STAGE/libmf_clarabel.so" )
else
  say "cargo missing -> skipping Clarabel (FFI degrades to UNAVAILABLE)"
fi

# -------------------------------------------------- the C ABI itself (pure C)
say "FFI ABI -> libmassflow_ffi.so"
$CC $CFLAGS -o "$STAGE/libmassflow_ffi.so" "$HERE/massflow_ffi.c" -ldl

say "install -> $OUT"
cp -f "$STAGE"/libmf_cvc5.so "$STAGE"/libmf_highs.so "$STAGE"/libmf_sym.so \
      "$STAGE"/libmf_clarabel.so "$STAGE"/libmassflow_ffi.so "$OUT"/ 2>/dev/null || \
  cp -f "$STAGE"/libmf_cvc5.so "$STAGE"/libmf_highs.so "$STAGE"/libmf_sym.so \
      "$STAGE"/libmassflow_ffi.so "$OUT"/

say "smoke test -> ffi_smoke"
$CC -O2 -Wall -o "$OUT/ffi_smoke" "$HERE/ffi_smoke.c" \
  -L "$OUT" -lmassflow_ffi -ldl -Wl,-rpath,"$OUT"

cat <<EOF

Built into $OUT

Run the smoke test with:
  LD_LIBRARY_PATH=$VENDOR/z3/lib:$OUT $OUT/ffi_smoke $VENDOR/kissat/kissat-4.0.4-linux-amd64
EOF

if [[ "${1:-}" == "--check" ]]; then
  LD_LIBRARY_PATH="$VENDOR/z3/lib:$OUT" \
    "$OUT/ffi_smoke" "$VENDOR/kissat/kissat-4.0.4-linux-amd64"
fi
