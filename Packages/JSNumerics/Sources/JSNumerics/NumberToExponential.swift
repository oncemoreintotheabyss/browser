/// Number.prototype.toExponential ( fractionDigits ), from step 2 on:
/// `number` in exponential notation, with one digit before the decimal point.
///
/// `fractionDigits` is the argument after ToNumber, or `nil` for `undefined`;
/// it is truncated to an integer here. With `nil` there are as many digits as
/// it takes to identify the Number, the same digits as Number::toString.
/// Otherwise there are that many digits after the point, taken from the exact
/// mathematical value and rounded to the nearest with a tie going away from
/// zero.
///
/// Returns `nil` where the specification throws a RangeError: when `number`
/// is finite and the digit count is outside 0...100. NaN and the infinities
/// are written as Number::toString writes them, whatever the digit count.
///
/// ECMA-262 section 21.1.3.2: <https://tc39.es/ecma262/#sec-number.prototype.toexponential>
public func numberToExponential(_ number: Double, fractionDigits: Double? = nil) -> String? {
  let fractionCount = toIntegerOrInfinity(fractionDigits ?? 0)
  guard number.isFinite else { return numberToString(number) }
  guard (0...100).contains(fractionCount) else { return nil }

  let sign = number < 0 ? "-" : ""
  let magnitude = abs(number)
  let digits: [UInt8]
  let exponent: Int
  if magnitude == 0 {
    digits = Array(repeating: 0, count: Int(fractionCount) + 1)
    exponent = 0
  } else if fractionDigits == nil {
    let shortest = shortestDecimalDigits(of: magnitude)
    digits = shortest.digits
    exponent = shortest.pointPosition - 1
  } else {
    let rounded = ExactDecimal(magnitude).rounded(toSignificantDigits: Int(fractionCount) + 1)
    digits = rounded.digits
    exponent = rounded.pointPosition - 1
  }
  let characters = digits.map { digitCharacter($0) }
  return sign + exponentialNotation(digits: characters, exponent: exponent)
}
