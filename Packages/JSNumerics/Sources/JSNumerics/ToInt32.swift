/// ToInt32 ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and wraps modulo 2^32 into `Int32`. NaN and the
/// infinities become 0.
///
/// ECMA-262 section 7.1.8: <https://tc39.es/ecma262/#sec-toint32>
public func toInt32(_ number: Double) -> Int32 {
  toFixedSizeInteger(number)
}
