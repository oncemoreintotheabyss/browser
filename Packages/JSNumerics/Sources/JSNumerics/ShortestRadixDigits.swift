/// The shortest digits in `radix` that identify `number`, which must be
/// finite and greater than zero: step 5 of Number::toString, with the
/// tie-breaking its Note 2 recommends.
///
/// "Identify" means that the value the digits denote, rounded to the nearest
/// Number with a tie going to the even significand, is `number`. Among the
/// digit strings of the shortest length that do, the one closest to `number`
/// is chosen, and of two equally close, the one whose last digit is even.
///
/// This is the free-format algorithm of Steele and White as refined by Burger
/// and Dybvig ("Printing Floating-Point Numbers Quickly and Accurately", 1996),
/// run in exact arithmetic. It works in every radix; for radix 10 it produces
/// the same digits as `shortestDecimalDigits(of:)`, which is faster.
///
/// ECMA-262 section 6.1.6.1.20: <https://tc39.es/ecma262/#sec-numeric-types-number-tostring>
func shortestDigits(of number: Double, radix: UInt32) -> ShortestDigits {
  precondition((2...36).contains(radix), "The radix must be from 2 to 36")
  var generation = ShortestDigitGeneration(number: number, radix: radix)
  return generation.generate()
}

/// The state of the digit generation. Every value that rounds to `number`
/// lies between two bounds: halfway to the next Number below and halfway to
/// the next Number above. The bounds themselves round to `number` when its
/// significand is even. The number and the bounds are held as integers over a
/// common denominator:
///
///     number      = numerator / denominator × radix^pointPosition
///     upper bound = (numerator + halfGapAbove) / denominator × radix^pointPosition
///     lower bound = (numerator - halfGapBelow) / denominator × radix^pointPosition
private struct ShortestDigitGeneration {
  private let radix: UInt32
  private let boundsAreIncluded: Bool
  private var numerator: BigNatural
  private var denominator: BigNatural
  private var halfGapAbove: BigNatural
  private var halfGapBelow: BigNatural
  private var pointPosition = 0
  private let estimatedPointPosition: Int

  init(number: Double, radix: UInt32) {
    let (significand, exponent) = number.integerSignificandAndExponent
    self.radix = radix
    estimatedPointPosition = Self.estimatedDigitCount(
      binaryExponent: Int(number.exponent), radix: radix)
    boundsAreIncluded = significand.isMultiple(of: 2)
    // Just above a power of two the Numbers below are twice as dense, so the
    // gap below is half the gap above. Not so at the bottom of the range,
    // where the spacing no longer shrinks.
    let gapBelowIsNarrower = significand == 1 << 52 && exponent > -1074
    let scale: UInt32 = gapBelowIsNarrower ? 4 : 2

    numerator = BigNatural(significand)
    numerator.multiply(by: scale)
    denominator = BigNatural(UInt64(scale))
    halfGapAbove = BigNatural(gapBelowIsNarrower ? 2 : 1)
    halfGapBelow = BigNatural(1)
    if exponent >= 0 {
      numerator.multiply(by: 2, toThePower: exponent)
      halfGapAbove.multiply(by: 2, toThePower: exponent)
      halfGapBelow.multiply(by: 2, toThePower: exponent)
    } else {
      denominator.multiply(by: 2, toThePower: -exponent)
    }
  }

  mutating func generate() -> ShortestDigits {
    scaleUpperBoundToJustBelowOne()
    var digits: [UInt8] = []
    while true {
      var digit = nextDigit()
      // The digits so far, ended by `digit` or by `digit + 1`, bracket the
      // number. Generation stops as soon as either is within the bounds.
      let digitIsWithinBounds = lowerBoundReachesZero()
      let nextDigitIsWithinBounds = upperBoundReachesOne()
      if !digitIsWithinBounds && !nextDigitIsWithinBounds {
        digits.append(digit)
        continue
      }
      // When both are within the bounds, the closer one ends the digits.
      if nextDigitIsWithinBounds && (!digitIsWithinBounds || remainderRoundsUp(after: digit)) {
        digit += 1
      }
      digits.append(digit)
      return ShortestDigits(digits: digits, pointPosition: pointPosition)
    }
  }

  /// Chooses `pointPosition` so that the upper bound is as close below 1 as a
  /// power of the radix can bring it. Being below 1 keeps every digit below
  /// the radix; being close to 1 makes the first digit nonzero.
  private mutating func scaleUpperBoundToJustBelowOne() {
    // Most of the way in one step, from an estimate of the number's size in
    // digits; then digit by digit, in whichever direction the estimate missed.
    pointPosition = estimatedPointPosition
    if pointPosition >= 0 {
      denominator.multiply(by: radix, toThePower: pointPosition)
    } else {
      multiplyFraction(byRadixToThePower: -pointPosition)
    }
    while upperBoundReachesOne() {
      denominator.multiply(by: radix)
      pointPosition += 1
    }
    while !upperBoundReachesOne(scaledBy: radix) {
      multiplyFraction(byRadixToThePower: 1)
      pointPosition -= 1
    }
  }

  /// About how many digits `2^binaryExponent` has in `radix`, negative for a
  /// fraction. It only has to be near: the scaling corrects it.
  private static func estimatedDigitCount(binaryExponent: Int, radix: UInt32) -> Int {
    // `power` is the largest power of the radix that fits 64 bits, so
    // `digitsInPower` digits of the radix are worth about `bitsInPower` bits.
    var power = UInt64(radix)
    var digitsInPower = 1
    while power <= UInt64.max / UInt64(radix) {
      power *= UInt64(radix)
      digitsInPower += 1
    }
    let bitsInPower = UInt64.bitWidth - power.leadingZeroBitCount
    return binaryExponent * digitsInPower / bitsInPower
  }

  private mutating func multiplyFraction(byRadixToThePower exponent: Int) {
    numerator.multiply(by: radix, toThePower: exponent)
    halfGapAbove.multiply(by: radix, toThePower: exponent)
    halfGapBelow.multiply(by: radix, toThePower: exponent)
  }

  /// Moves one digit out of the fraction `numerator / denominator`, leaving
  /// the remainder in `numerator`.
  private mutating func nextDigit() -> UInt8 {
    multiplyFraction(byRadixToThePower: 1)
    var digit: UInt8 = 0
    while numerator >= denominator {
      numerator.subtract(denominator)
      digit += 1
    }
    return digit
  }

  /// Whether `(numerator + halfGapAbove) × scale` reaches `denominator`: the
  /// upper bound, scaled, is at or beyond 1, or strictly beyond when the
  /// bound itself does not round to the number.
  private func upperBoundReachesOne(scaledBy scale: UInt32 = 1) -> Bool {
    var sum = numerator
    sum.add(halfGapAbove)
    sum.multiply(by: scale)
    return boundsAreIncluded ? sum >= denominator : sum > denominator
  }

  /// Whether `numerator - halfGapBelow` reaches zero: the lower bound is at
  /// or below 0, or strictly below when the bound itself does not round to
  /// the number.
  private func lowerBoundReachesZero() -> Bool {
    boundsAreIncluded ? numerator <= halfGapBelow : numerator < halfGapBelow
  }

  /// Whether the remainder is more than half a unit of the last digit, or
  /// exactly half with an odd last digit: when raising the digit is at least
  /// as close as leaving it, and gives an even digit in a tie.
  private func remainderRoundsUp(after digit: UInt8) -> Bool {
    var doubled = numerator
    doubled.add(numerator)
    if doubled == denominator { return !digit.isMultiple(of: 2) }
    return doubled > denominator
  }
}
