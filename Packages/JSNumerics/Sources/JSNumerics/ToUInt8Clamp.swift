/// ToUint8Clamp ( arg ), for an argument that is already a Number.
///
/// Clamps to 0...255 and rounds to the nearest integer, a tie going to the
/// even one. NaN becomes 0. Unlike the other integer conversions it rounds
/// rather than truncates, and it saturates rather than wraps.
///
/// ECMA-262 section 7.1.14: <https://tc39.es/ecma262/#sec-touint8clamp>
public func toUInt8Clamp(_ number: Double) -> UInt8 {
  guard !number.isNaN else { return 0 }
  let clamped = min(max(number, 0), 255)
  return UInt8(clamped.rounded(.toNearestOrEven))
}
