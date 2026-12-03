/// ToIntegerOrInfinity ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero. NaN, `+0` and `-0` become `+0`; the infinities are
/// returned unchanged. The result is never `-0`.
///
/// ECMA-262 section 7.1.5: <https://tc39.es/ecma262/#sec-tointegerorinfinity>
public func toIntegerOrInfinity(_ number: Double) -> Double {
  guard !number.isNaN else { return 0 }
  let truncated = number.rounded(.towardZero)
  // Adding +0 turns -0 into +0 and leaves every other value alone.
  return truncated + 0
}
