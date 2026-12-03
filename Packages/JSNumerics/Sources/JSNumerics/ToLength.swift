/// The largest integer `n` such that `n` and `n + 1` are both exactly
/// representable as a Number: 2^53 - 1, the value of `Number.MAX_SAFE_INTEGER`.
public let maximumSafeInteger = 9_007_199_254_740_991

/// ToLength ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and clamps to 0...2^53 - 1, giving a value usable as
/// the length of an array-like object. NaN becomes 0.
///
/// ECMA-262 section 7.1.22: <https://tc39.es/ecma262/#sec-tolength>
public func toLength(_ number: Double) -> Int {
  let integer = toIntegerOrInfinity(number)
  let clamped = min(max(integer, 0), Double(maximumSafeInteger))
  return Int(clamped)
}
