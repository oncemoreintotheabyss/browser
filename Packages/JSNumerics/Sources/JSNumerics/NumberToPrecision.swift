/// Number.prototype.toPrecision ( precision ), from step 2 on: `number` with
/// a set number of significant digits, in fixed-point notation when its
/// decimal exponent is from -6 up to the precision, and in exponential
/// notation otherwise.
///
/// `precision` is the argument after ToNumber, or `nil` for `undefined`, in
/// which case the result is that of Number::toString. It is truncated to an
/// integer here. The digits are those of the exact mathematical value,
/// rounded to the nearest with a tie going away from zero.
///
/// Returns `nil` where the specification throws a RangeError: when `number`
/// is finite and the precision is outside 1...100. NaN and the infinities are
/// written as Number::toString writes them, whatever the precision.
///
/// ECMA-262 section 21.1.3.5: <https://tc39.es/ecma262/#sec-number.prototype.toprecision>
public func numberToPrecision(_ number: Double, precision: Double? = nil) -> String? {
  guard let precision else { return numberToString(number) }
  let precisionCount = toIntegerOrInfinity(precision)
  guard number.isFinite else { return numberToString(number) }
  guard (1...100).contains(precisionCount) else { return nil }

  let sign = number < 0 ? "-" : ""
  let magnitude = abs(number)
  var digits = [UInt8](repeating: 0, count: Int(precisionCount))
  var exponent = 0
  if magnitude != 0 {
    let rounded = ExactDecimal(magnitude).rounded(toSignificantDigits: Int(precisionCount))
    digits = rounded.digits
    exponent = rounded.pointPosition - 1
  }
  let characters = digits.map { digitCharacter($0) }
  if exponent < -6 || exponent >= characters.count {
    return sign + exponentialNotation(digits: characters, exponent: exponent)
  }
  return sign + positionalNotation(digits: characters, pointPosition: exponent + 1)
}
