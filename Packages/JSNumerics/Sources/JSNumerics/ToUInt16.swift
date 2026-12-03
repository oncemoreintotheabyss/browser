/// ToUint16 ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and wraps modulo 2^16 into `UInt16`. NaN and the
/// infinities become 0.
///
/// ECMA-262 section 7.1.11: <https://tc39.es/ecma262/#sec-touint16>
public func toUInt16(_ number: Double) -> UInt16 {
  toFixedSizeInteger(number)
}
