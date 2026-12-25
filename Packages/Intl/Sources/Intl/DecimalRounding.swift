extension DecimalValue {
  /// A nonnegative value rounded to a multiple of `increment × 10^magnitude`
  /// by ApplyUnsignedRoundingMode: the lower candidate `r1` or the upper
  /// candidate `r2` around it, exactly.
  ///
  /// ECMA-402 section 15.5.19: <https://tc39.es/ecma402/#sec-applyunsignedroundingmode>
  func rounded(toMultipleOf increment: Int, atMagnitude magnitude: Int, mode: UnsignedRoundingMode)
    -> DecimalValue
  {
    let (whole, tail) = split(atMagnitude: magnitude)
    let remainder = Self.remainder(of: whole, dividingBy: 2 * increment)
    let offset = remainder % increment
    let tailIsZero = tail.allSatisfy { $0 == 0 }
    var result = Self.subtracting(offset, from: whole)
    if offset != 0 || !tailIsZero {
      let position = Self.position(offset: offset, tail: tail, increment: increment)
      if mode.roundsUp(position, lowerIsOdd: remainder >= increment) {
        result = Self.adding(increment, to: result)
      }
    }
    return DecimalValue(isNegative: false, digits: result, exponent: magnitude)
  }

  /// The digits of `floor(self / 10^magnitude)` and the fraction's digits
  /// left below that.
  private func split(atMagnitude magnitude: Int) -> (whole: [UInt8], tail: [UInt8]) {
    if exponent >= magnitude {
      return (digits + Array(repeating: 0, count: exponent - magnitude), [])
    }
    let tailCount = magnitude - exponent
    if tailCount >= digits.count {
      return ([], Array(repeating: 0, count: tailCount - digits.count) + digits)
    }
    let wholeCount = digits.count - tailCount
    return (Array(digits[..<wholeCount]), Array(digits[wholeCount...]))
  }

  /// Where `offset + 0.tail` steps of `10^magnitude` lies between 0 and
  /// `increment` of them, for a value that is not a candidate.
  private static func position(offset: Int, tail: [UInt8], increment: Int) -> RoundingPosition {
    let doubled = 2 * offset
    if tail.allSatisfy({ $0 == 0 }) {
      if doubled == increment { return .half }
      return doubled < increment ? .belowHalf : .aboveHalf
    }
    if doubled + 2 <= increment { return .belowHalf }
    if doubled >= increment { return .aboveHalf }
    return tailPosition(tail)
  }

  /// Where a fraction `0.tail` that is not zero lies against one half.
  private static func tailPosition(_ tail: [UInt8]) -> RoundingPosition {
    guard let first = tail.first, first == 5 else {
      return (tail.first ?? 0) < 5 ? .belowHalf : .aboveHalf
    }
    return tail.dropFirst().allSatisfy { $0 == 0 } ? .half : .aboveHalf
  }

  private static func remainder(of digits: [UInt8], dividingBy divisor: Int) -> Int {
    digits.reduce(0) { ($0 * 10 + Int($1)) % divisor }
  }

  private static func adding(_ amount: Int, to digits: [UInt8]) -> [UInt8] {
    var result = digits
    var carry = amount
    var index = result.count - 1
    while carry > 0 {
      if index < 0 {
        result.insert(0, at: 0)
        index = 0
      }
      let sum = Int(result[index]) + carry
      result[index] = UInt8(sum % 10)
      carry = sum / 10
      index -= 1
    }
    return result
  }

  /// The digits less `amount`, which is at most their value.
  private static func subtracting(_ amount: Int, from digits: [UInt8]) -> [UInt8] {
    var result = digits
    var borrow = amount
    var index = result.count - 1
    while borrow > 0, index >= 0 {
      var difference = Int(result[index]) - borrow % 10
      borrow /= 10
      if difference < 0 {
        difference += 10
        borrow += 1
      }
      result[index] = UInt8(difference)
      index -= 1
    }
    return result
  }
}
