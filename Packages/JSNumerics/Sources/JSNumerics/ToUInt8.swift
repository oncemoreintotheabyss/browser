/// ToUint8 ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and wraps modulo 2^8 into `UInt8`. NaN and the
/// infinities become 0.
///
/// ECMA-262 section 7.1.13: <https://tc39.es/ecma262/#sec-touint8>
public func toUInt8(_ number: Double) -> UInt8 {
  toFixedSizeInteger(number)
}
