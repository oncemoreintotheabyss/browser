/// ToAbsoluteIndex ( value, length ), for a value that is already a Number.
///
/// Truncates toward zero and counts a negative result back from `length`, so
/// -1 is the last index. The result may still be negative, beyond `length`,
/// or an infinity; `toClampedIndex` is the version that is always a valid
/// position. NaN becomes 0.
///
/// ECMA-262 section 7.1.25: <https://tc39.es/ecma262/#sec-toabsoluteindex>
public func toAbsoluteIndex(_ number: Double, length: Int) -> Double {
  let integer = toIntegerOrInfinity(number)
  if integer.isFinite && integer < 0 { return Double(length) + integer }
  return integer
}
