/// ToInt16 ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and wraps modulo 2^16 into `Int16`. NaN and the
/// infinities become 0.
///
/// ECMA-262 section 7.1.10: <https://tc39.es/ecma262/#sec-toint16>
public func toInt16(_ number: Double) -> Int16 {
  toFixedSizeInteger(number)
}
