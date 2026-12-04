/// Number.prototype.toFixed ( fractionDigits ), from step 2 on: `number` in
/// fixed-point notation with a set number of digits after the decimal point.
///
/// `fractionDigits` is the argument after ToNumber, 0 standing for
/// `undefined`; it is truncated to an integer here. Returns `nil` where the
/// specification throws a RangeError, which is when that integer is outside
/// 0...100, whatever the number.
///
/// The digits are those of the exact mathematical value of `number`, rounded
/// to the nearest with a tie going away from zero, so `(1.005).toFixed(2)` is
/// "1.00" because the Number 1.005 is slightly below 1.005. Magnitudes of
/// 1e21 and above, NaN and the infinities are written as Number::toString
/// writes them. `-0` has no sign, but a negative number that rounds to zero
/// keeps its sign: "-0.00".
///
/// ECMA-262 section 21.1.3.3: <https://tc39.es/ecma262/#sec-number.prototype.tofixed>
public func numberToFixed(_ number: Double, fractionDigits: Double = 0) -> String? {
  let fractionCount = toIntegerOrInfinity(fractionDigits)
  guard (0...100).contains(fractionCount) else { return nil }
  guard number.isFinite else { return numberToString(number) }

  let sign = number < 0 ? "-" : ""
  let magnitude = abs(number)
  if magnitude >= 1e21 { return sign + numberToString(magnitude) }

  var integerDigits: [UInt8] = []
  if magnitude != 0 {
    integerDigits = ExactDecimal(magnitude).digitsOfInteger(scaledByPowerOfTen: Int(fractionCount))
  }
  if integerDigits.isEmpty { integerDigits = [0] }
  let characters = integerDigits.map { digitCharacter($0) }
  return sign
    + positionalNotation(digits: characters, pointPosition: characters.count - Int(fractionCount))
}
