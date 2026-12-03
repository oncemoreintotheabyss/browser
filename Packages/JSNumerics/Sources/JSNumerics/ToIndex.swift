/// ToIndex ( arg ), for an argument that is already a Number.
///
/// Truncates toward zero and returns the integer when it lies in
/// 0...2^53 - 1. Returns `nil` where the specification throws a RangeError;
/// throwing it is the caller's job.
///
/// ECMA-262 section 7.1.24: <https://tc39.es/ecma262/#sec-toindex>
public func toIndex(_ number: Double) -> Int? {
  let integer = toIntegerOrInfinity(number)
  guard integer >= 0, integer <= Double(maximumSafeInteger) else { return nil }
  return Int(integer)
}
