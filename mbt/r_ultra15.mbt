///|
/// 第十五輪 U5：有限序列窗口示例，並非超冪構造。
/// `hyper_*15` 函式只檢查有限個序列項或一個指定閾值；
/// 名稱為歷史 API，不能據此推論最終一致、無窮小、無窮大或 Łoś/transfer。
/// Fréchet 濾子不是超濾子；完整超實數需要額外數學構造及證明。

// ---------------------------------------------------------------------------
// 1. 序列（超實數的代表）
// ---------------------------------------------------------------------------

///|
/// 序列的組合子語言：每個構造子給出一個 `ℕ → ℚ`。
#derive(Debug)
pub(all) enum Seq15 {
  Const(RQ)
  Id
  Inv
  Sq
  Alt
  Add(Seq15, Seq15)
  Mul(Seq15, Seq15)
  Neg(Seq15)
  Scale(RQ, Seq15)
}

///|
/// 求值：第 `n` 項。
pub fn seq_eval15(s : Seq15, n : Int32) -> RQ {
  match s {
    Const(c) => c
    Id => rq_int(n)
    Inv => rq_ratio(BigInt::from_int(1), BigInt::from_int(n + 1))
    Sq => rq_mul(rq_int(n), rq_int(n))
    Alt => if n % 2 == 0 { rq_one() } else { rq_int(-1) }
    Add(a, b) => rq_add(seq_eval15(a, n), seq_eval15(b, n))
    Mul(a, b) => rq_mul(seq_eval15(a, n), seq_eval15(b, n))
    Neg(a) => rq_neg(seq_eval15(a, n))
    Scale(c, a) => rq_mul(c, seq_eval15(a, n))
  }
}

///|
/// 有限檢查窗口（`[0, BOUND)`）。
pub fn seq_bound15() -> Int32 {
  200
}

///|
/// 前 `BOUND` 項逐項相等；不代表最終一致。
pub fn hyper_eq15(a : Seq15, b : Seq15) -> Bool {
  let bound = seq_bound15()
  for n = 0; n < bound; n = n + 1 {
    if !rq_eq(seq_eval15(a, n), seq_eval15(b, n)) {
      return false
    }
  }
  true
}

///|
/// 在窗口後半段 `a(n) < b(n)`；不代表超實數序關係。
pub fn hyper_lt15(a : Seq15, b : Seq15) -> Bool {
  let bound = seq_bound15()
  for n = bound / 2; n < bound; n = n + 1 {
    if !rq_lt(seq_eval15(a, n), seq_eval15(b, n)) {
      return false
    }
  }
  true
}

///|
/// 窗口後半段 `|a(n)| < eps`；不證明無窮小。
pub fn hyper_infinitesimal15(a : Seq15, eps : RQ) -> Bool {
  let bound = seq_bound15()
  for n = bound / 2; n < bound; n = n + 1 {
    if !rq_lt(rq_abs(seq_eval15(a, n)), eps) {
      return false
    }
  }
  true
}

///|
/// 窗口後半段 `a(n) > big`；不證明無窮大。
pub fn hyper_unlimited15(a : Seq15, big : RQ) -> Bool {
  let bound = seq_bound15()
  for n = bound / 2; n < bound; n = n + 1 {
    if !rq_lt(big, seq_eval15(a, n)) {
      return false
    }
  }
  true
}

// ---------------------------------------------------------------------------
// 2. U5 憑證：超冪代數 + Łoś 有限形式
// ---------------------------------------------------------------------------

///|
/// 有限窗口示例測試；不證明超冪、無窮量、Łoś 定理或 transfer。
pub fn ultra_cert15() -> Cert {
  let a = Seq15::Id
  let b = Seq15::Sq
  let c = Seq15::Inv
  // 環律（最終一致）
  let add_assoc = hyper_eq15(
    Seq15::Add(Seq15::Add(a, b), c),
    Seq15::Add(a, Seq15::Add(b, c)),
  )
  let mul_assoc = hyper_eq15(
    Seq15::Mul(Seq15::Mul(a, b), c),
    Seq15::Mul(a, Seq15::Mul(b, c)),
  )
  let add_comm = hyper_eq15(Seq15::Add(a, b), Seq15::Add(b, a))
  // Łoś 有限形式：x^2 >= 0 對 Id, Sq, Inv, Alt 逐點成立
  let los_sq = {
    let mut ok = true
    for s in [Seq15::Id, Seq15::Sq, Seq15::Inv, Seq15::Alt] {
      let sq = Seq15::Mul(s, s)
      let bound = seq_bound15()
      for n = 0; n < bound; n = n + 1 {
        if rq_sign(seq_eval15(sq, n)) < 0 {
          ok = false
        }
      }
    }
    ok
  }
  // 無窮小：[1/(n+1)] < 1/100 最終成立，且不與 0 最終一致
  let eps = Seq15::Inv
  let inf_small = hyper_infinitesimal15(
    eps,
    rq_ratio(BigInt::from_int(1), BigInt::from_int(100)),
  )
  let not_zero = !hyper_eq15(eps, Seq15::Const(rq_zero()))
  // 無窮大：[n] > 50 最終成立（窗口 [100, 200) 內）
  let inf_big = hyper_unlimited15(Seq15::Id, rq_int(50))
  let ok = add_assoc &&
    mul_assoc &&
    add_comm &&
    los_sq &&
    inf_small &&
    not_zero &&
    inf_big
  Cert::{
    holds: ok,
    slack: if ok {
      1.0
    } else {
      -1.0
    },
    note: "有限窗口：加法結合=" +
    add_assoc.to_string() +
    "；乘法結合=" +
    mul_assoc.to_string() +
    "；樣本 x^2>=0=" +
    los_sq.to_string() +
    "；[1/(n+1)] 小於 1/100 且非零（窗口）=" +
    (inf_small && not_zero).to_string() +
    "；[n]>50（窗口）=" +
    inf_big.to_string(),
    witness: [],
  }
}
