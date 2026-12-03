/// ToUint32 ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and wraps modulo 2^32 into `UInt32`. NaN and the
/// infinities become 0.
///
/// ECMA-262 section 7.1.9: <https://tc39.es/ecma262/#sec-touint32>
public func toUInt32(_ number: Double) -> UInt32 {
  toFixedSizeInteger(number)
}
