extension BigNatural {
  /// The quotient and remainder of `self ÷ divisor`, which must not be zero.
  ///
  /// Long division is Knuth's Algorithm D (The Art of Computer Programming,
  /// volume 2, section 4.3.1), with 32-bit limbs and 64-bit intermediates.
  func quotientAndRemainder(
    dividingBy divisor: BigNatural
  ) -> (quotient: BigNatural, remainder: BigNatural) {
    precondition(!divisor.isZero, "Division by zero")
    if self < divisor { return (BigNatural(), self) }
    if divisor.limbs.count == 1 {
      var quotient = self
      let remainder = quotient.divide(by: divisor.limbs[0])
      return (quotient, BigNatural(UInt64(remainder)))
    }
    return longDivision(by: divisor)
  }

  private func longDivision(by divisor: BigNatural) -> (quotient: BigNatural, remainder: BigNatural)
  {
    // Normalize, so the divisor's most significant limb has its top bit set
    // and each estimated quotient limb is at most two too large.
    let shift = divisor.limbs[divisor.limbs.count - 1].leadingZeroBitCount
    let normalizedDivisor = divisor.shiftedLeft(by: shift).limbs
    var remainder = shiftedLeft(by: shift).limbs
    while remainder.count < limbs.count + 1 { remainder.append(0) }

    let divisorCount = normalizedDivisor.count
    let quotientCount = limbs.count - divisorCount + 1
    var quotient = [UInt32](repeating: 0, count: quotientCount)
    for position in (0..<quotientCount).reversed() {
      var estimate = Self.estimateQuotientLimb(
        remainder: remainder,
        divisor: normalizedDivisor,
        position: position
      )
      let wentNegative = Self.subtract(
        normalizedDivisor,
        times: estimate,
        from: &remainder,
        at: position
      )
      if wentNegative {
        estimate -= 1
        Self.add(normalizedDivisor, to: &remainder, at: position)
      }
      quotient[position] = UInt32(estimate)
    }
    let normalizedRemainder = BigNatural(limbs: Array(remainder[0..<divisorCount]))
    return (BigNatural(limbs: quotient), normalizedRemainder.shiftedRight(by: shift))
  }

  /// The quotient limb at `position`, estimated from the top two limbs of the
  /// remainder and corrected with the divisor's second limb, so that it is at
  /// most one too large.
  private static func estimateQuotientLimb(
    remainder: [UInt32],
    divisor: [UInt32],
    position: Int
  ) -> UInt64 {
    let count = divisor.count
    let top = UInt64(divisor[count - 1])
    let next = UInt64(divisor[count - 2])
    let numerator =
      UInt64(remainder[position + count]) << 32 | UInt64(remainder[position + count - 1])
    var estimate = numerator / top
    var partialRemainder = numerator % top
    let below = UInt64(remainder[position + count - 2])
    while estimate >> 32 != 0 || estimate * next > (partialRemainder << 32 | below) {
      estimate -= 1
      partialRemainder += top
      if partialRemainder >> 32 != 0 { break }
    }
    return estimate
  }

  /// Subtracts `divisor × multiplier`, shifted up by `position` limbs, from
  /// `remainder`, and says whether the result went below zero (in which case
  /// the limbs hold it plus a power of 2^32).
  private static func subtract(
    _ divisor: [UInt32],
    times multiplier: UInt64,
    from remainder: inout [UInt32],
    at position: Int
  ) -> Bool {
    var borrow: Int64 = 0
    var carry: UInt64 = 0
    for index in divisor.indices {
      let product = multiplier * UInt64(divisor[index]) + carry
      carry = product >> 32
      let difference = Int64(remainder[position + index]) - Int64(product & 0xFFFF_FFFF) - borrow
      remainder[position + index] = UInt32(truncatingIfNeeded: difference)
      borrow = difference < 0 ? 1 : 0
    }
    let top = position + divisor.count
    let difference = Int64(remainder[top]) - Int64(carry) - borrow
    remainder[top] = UInt32(truncatingIfNeeded: difference)
    return difference < 0
  }

  /// Adds `divisor`, shifted up by `position` limbs, back to `remainder`,
  /// dropping the carry out of the top limb, which cancels the borrow.
  private static func add(_ divisor: [UInt32], to remainder: inout [UInt32], at position: Int) {
    var carry: UInt64 = 0
    for index in divisor.indices {
      let sum = UInt64(remainder[position + index]) + UInt64(divisor[index]) + carry
      remainder[position + index] = UInt32(truncatingIfNeeded: sum)
      carry = sum >> 32
    }
    let top = position + divisor.count
    remainder[top] = UInt32(truncatingIfNeeded: UInt64(remainder[top]) + carry)
  }
}
