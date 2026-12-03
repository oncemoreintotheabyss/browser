/// ToInt8 ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and wraps modulo 2^8 into `Int8`. NaN and the
/// infinities become 0.
///
/// ECMA-262 section 7.1.12: <https://tc39.es/ecma262/#sec-toint8>
public func toInt8(_ number: Double) -> Int8 {
  toFixedSizeInteger(number)
}
