/// The shortest decimal digits that identify `number`, which must be finite
/// and greater than zero.
///
/// Swift's `Double.description` already produces the shortest digits that
/// round-trip, choosing the closest to the true value when several do, which
/// is what Note 2 of Number::toString recommends. Only its notation differs
/// from ECMAScript's ("1e-07", "5.0", "1e+16"), so the digits and the position
/// of the decimal point are read back out of it.
///
/// ECMA-262 section 6.1.6.1.20: <https://tc39.es/ecma262/#sec-numeric-types-number-tostring>
func shortestDecimalDigits(of number: Double) -> ShortestDigits {
  precondition(number.isFinite && number > 0, "Only positive finite numbers have digits")
  var digits: [UInt8] = []
  var digitsBeforePoint = 0
  var seenPoint = false
  var exponent = 0
  var exponentIsNegative = false
  var inExponent = false

  for character in number.description.utf8 {
    switch character {
    case UInt8(ascii: "0")...UInt8(ascii: "9"):
      let digit = character - UInt8(ascii: "0")
      if inExponent {
        exponent = exponent * 10 + Int(digit)
      } else {
        digits.append(digit)
        if !seenPoint { digitsBeforePoint += 1 }
      }
    case UInt8(ascii: "."): seenPoint = true
    case UInt8(ascii: "e"): inExponent = true
    case UInt8(ascii: "-"): exponentIsNegative = true
    case UInt8(ascii: "+"): break
    default: preconditionFailure("Unexpected character in the description of a Double")
    }
  }

  var pointPosition = digitsBeforePoint + (exponentIsNegative ? -exponent : exponent)
  let leadingZeros = digits.prefix { $0 == 0 }.count
  digits.removeFirst(leadingZeros)
  pointPosition -= leadingZeros
  while digits.last == 0 { digits.removeLast() }
  return ShortestDigits(digits: digits, pointPosition: pointPosition)
}
