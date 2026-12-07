///|
/// 獨立保留舊實作作為差分參考；只用於測試。
fn sorted_copy_reference15(a : Array[Double]) -> Array[Double] {
  let b = a.copy()
  for i = 1; i < b.length(); i = i + 1 {
    let key = b[i]
    let mut j = i - 1
    while j >= 0 && b[j] > key {
      b[j + 1] = b[j]
      j = j - 1
    }
    b[j + 1] = key
  }
  b
}

///|
fn assert_same_bits15(a : Array[Double], b : Array[Double]) -> Unit raise {
  assert_eq(a.length(), b.length())
  for i = 0; i < a.length(); i = i + 1 {
    assert_eq(a[i].reinterpret_as_int64(), b[i].reinterpret_as_int64())
  }
}

///|
test "穩定合併排序與舊版逐 bit 一致（含 NaN、無窮、正負零）" {
  let nan = 0x7FF8000000000001L.reinterpret_as_double()
  let inf = 0x7FF0000000000000L.reinterpret_as_double()
  let negative_zero = 0x8000000000000000L.reinterpret_as_double()
  let inputs : Array[Array[Double]] = [
    [],
    [1.0],
    [3.0, 2.0, 1.0],
    [1.0, 2.0, 3.0],
    [3.0, nan, 2.0, 1.0, nan, -inf, inf],
    [0.0, negative_zero, 1.0, negative_zero, 0.0, -1.0],
    [nan, nan, 1.0, nan],
  ]
  for input in inputs {
    let old = input.copy()
    assert_same_bits15(sorted_copy(input), sorted_copy_reference15(input))
    assert_same_bits15(input, old)
  }
  for n = 0; n < 160; n = n + 1 {
    let input : Array[Double] = []
    for i = 0; i < n; i = i + 1 {
      input.push(((i * 73 + n * 37) % 29 - 14).to_double())
    }
    if n > 7 && n % 3 == 0 {
      input[n / 2] = nan
    }
    assert_same_bits15(sorted_copy(input), sorted_copy_reference15(input))
  }
}
