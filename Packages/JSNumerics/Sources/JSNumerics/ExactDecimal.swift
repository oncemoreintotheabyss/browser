/// The exact decimal expansion of a positive finite Number, and its rounding
/// to a given number of digits.
///
/// Every finite Double is `significand × 2^exponent` and so has a finite
/// decimal expansion, of up to 767 significant digits. `toFixed`,
/// `toExponential` and `toPrecision` are specified by the mathematical value
/// of the Number, so they round this expansion, never an approximation of it.
///
/// The value denoted is `0.d1 d2 ... dk × 10^pointPosition`.
struct ExactDecimal: Equatable, Sendable {
  /// The significant digits, most significant first, as digit values. The
  /// first is never zero; after rounding, the last may be.
  var digits: [UInt8]

  /// How many of the digits lie before the decimal point. Zero or negative
  /// when the value is below 1.
  var pointPosition: Int

  /// The expansion of `number`, which must be finite and greater than zero.
  init(_ number: Double) {
    let (significand, exponent) = number.integerSignificandAndExponent
    self.init(significand: significand, exponent: exponent)
  }

  /// The expansion of `significand × 2^exponent`, for a significand greater
  /// than zero.
  init(significand: UInt64, exponent: Int) {
    precondition(significand > 0, "Only positive values have digits")
    var integer = BigNatural(significand)
    if exponent >= 0 {
      integer.multiply(by: 2, toThePower: exponent)
      digits = integer.digits(radix: 10)
      pointPosition = digits.count
    } else {
      // significand ÷ 2^n is (significand × 5^n) ÷ 10^n.
      integer.multiply(by: 5, toThePower: -exponent)
      digits = integer.digits(radix: 10)
      pointPosition = digits.count + exponent
    }
    while digits.last == 0 { digits.removeLast() }
  }

  /// The expansion rounded to `count` significant digits, of which there are
  /// then exactly that many. A tie rounds up, which is what the specification
  /// means by picking the larger of two equally close values.
  func rounded(toSignificantDigits count: Int) -> ExactDecimal {
    precondition(count >= 1, "At least one significant digit")
    var result = self
    if digits.count <= count {
      result.digits.append(contentsOf: repeatElement(0, count: count - digits.count))
      return result
    }
    let roundsUp = digits[count] >= 5
    result.digits.removeSubrange(count...)
    if roundsUp { result.incrementLastDigit() }
    return result
  }

  /// The digits of the integer nearest to `value × 10^count`, a tie rounding
  /// up: the `intValue` of Number.prototype.toFixed. Zero has no digits.
  func digitsOfInteger(scaledByPowerOfTen count: Int) -> [UInt8] {
    let digitCount = pointPosition + count
    // Below one half: the nearest integer is zero.
    if digitCount < 0 { return [] }
    if digitCount == 0 { return digits[0] >= 5 ? [1] : [] }
    let rounded = rounded(toSignificantDigits: digitCount)
    // Rounding 9.99 to two digits gives 10, one digit more than asked for.
    let carried = rounded.pointPosition - pointPosition
    return rounded.digits + repeatElement(0, count: carried)
  }

  /// Adds one in the last place, carrying as far as needed. When every digit
  /// was 9 the result is a 1 followed by zeros, one place further left.
  private mutating func incrementLastDigit() {
    for index in digits.indices.reversed() {
      if digits[index] < 9 {
        digits[index] += 1
        return
      }
      digits[index] = 0
    }
    digits[0] = 1
    pointPosition += 1
  }
}
