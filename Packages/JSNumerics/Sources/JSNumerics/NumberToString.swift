/// Number::toString ( x, radix ). With radix 10, the default, this is the
/// String that `String(x)`, template literals and string concatenation produce
/// for a Number; with another radix, what `x.toString(radix)` produces.
///
/// The digits are the shortest that convert back to `number`, taken from
/// "0123456789abcdefghijklmnopqrstuvwxyz". In radix 10, values from 1e-6 up
/// to but not including 1e21 are written positionally ("0.000001",
/// "123456789012345680000") and the rest in exponential notation ("1e-7",
/// "1.5e+21"). In every other radix the notation is always positional, with
/// zeros filling in between the digits and the radix point wherever the
/// digits stop short of it. Both zeros give "0".
///
/// `radix` must be from 2 to 36. Number.prototype.toString gets it from
/// `snapToInteger` and throws a RangeError when that returns `nil`.
///
/// ECMA-262 section 6.1.6.1.20: <https://tc39.es/ecma262/#sec-numeric-types-number-tostring>
public func numberToString(_ number: Double, radix: Int = 10) -> String {
  precondition((2...36).contains(radix), "The radix must be from 2 to 36")
  if number.isNaN { return "NaN" }
  if number == 0 { return "0" }
  if number < 0 { return "-" + numberToString(-number, radix: radix) }
  if number.isInfinite { return "Infinity" }

  // An integer below 2^53 is its own shortest digits in every radix: anything
  // shorter denotes a different integer, which is a different Number.
  if radix != 10, number < 9_007_199_254_740_992, let integer = UInt64(exactly: number) {
    return String(integer, radix: radix)
  }

  let shortest =
    radix == 10
    ? shortestDecimalDigits(of: number) : shortestDigits(of: number, radix: UInt32(radix))
  let digits = shortest.digits.map { digitCharacter($0) }
  let pointPosition = shortest.pointPosition

  if radix != 10 || (-5...21).contains(pointPosition) {
    return positionalNotation(digits: digits, pointPosition: pointPosition)
  }
  return exponentialNotation(digits: digits, exponent: pointPosition - 1)
}

/// Step 6 of Number::toString: digit characters written out with the radix
/// point in place, padded with zeros on whichever side the point falls
/// outside them.
func positionalNotation(digits: [UInt8], pointPosition: Int) -> String {
  let zero = UInt8(ascii: "0")
  let point = UInt8(ascii: ".")
  var result: [UInt8] = []

  if pointPosition >= digits.count {
    result.append(contentsOf: digits)
    result.append(contentsOf: repeatElement(zero, count: pointPosition - digits.count))
  } else if pointPosition > 0 {
    result.append(contentsOf: digits.prefix(pointPosition))
    result.append(point)
    result.append(contentsOf: digits.dropFirst(pointPosition))
  } else {
    result.append(zero)
    result.append(point)
    result.append(contentsOf: repeatElement(zero, count: -pointPosition))
    result.append(contentsOf: digits)
  }
  return asciiString(result)
}

/// Steps 9 to 12 of Number::toString: the first digit character, the rest
/// after a point if there are any, then "e", a sign that is always written,
/// and the decimal exponent.
func exponentialNotation(digits: [UInt8], exponent: Int) -> String {
  var result = [digits[0]]
  if digits.count > 1 {
    result.append(UInt8(ascii: "."))
    result.append(contentsOf: digits.dropFirst())
  }
  result.append(UInt8(ascii: "e"))
  result.append(UInt8(ascii: exponent < 0 ? "-" : "+"))
  result.append(contentsOf: String(abs(exponent)).utf8)
  return asciiString(result)
}
