/// ToClampedIndex ( value, length ), for a value that is already a Number.
///
/// Truncates toward zero, counts a negative result back from `length`, and
/// clamps to 0...length: the position that the start and end arguments of
/// `slice`, `fill`, `splice` and their relatives denote. NaN becomes 0.
///
/// `length` must not be negative, and must be at most 2^53 - 1.
///
/// ECMA-262 section 7.1.26: <https://tc39.es/ecma262/#sec-toclampedindex>
public func toClampedIndex(_ number: Double, length: Int) -> Int {
  precondition((0...maximumSafeInteger).contains(length), "A length is from 0 to 2^53 - 1")
  let index = toAbsoluteIndex(number, length: length)
  let clamped = min(max(index, 0), Double(length))
  return Int(clamped)
}
