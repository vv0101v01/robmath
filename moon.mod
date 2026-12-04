// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "vv0101v01/robmath"

version = "0.1.0"

readme = "README.mbt.md"

repository = "https://github.com/vv0101v01/robmath"

license = "Apache-2.0"

keywords = [
  "formal-verification",
  "reachability",
  "zonotope",
  "conformal-prediction",
  "control-theory",
]

import {
  "vv0101v01/rob@0.1.0",
  "moonbitlang/x@0.5.10",
}

preferred_target = "wasm"

description = "RoB-Math：51 個數學名詞的計算機定義／定理／演算法（126 條可執行定理，核心語義全部委由 RoB 執行期）"
