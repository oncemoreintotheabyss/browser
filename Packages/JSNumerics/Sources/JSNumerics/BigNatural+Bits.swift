extension BigNatural {
  /// 2^exponent.
  static func powerOfTwo(_ exponent: Int) -> BigNatural {
    BigNatural(1).shiftedLeft(by: exponent)
  }

  /// `self × 2^count`.
  func shiftedLeft(by count: Int) -> BigNatural {
    precondition(count >= 0, "A shift count is not negative")
    if isZero { return self }
    let limbShift = count / 32
    let bitShift = UInt32(count % 32)
    var shifted = [UInt32](repeating: 0, count: limbShift)
    shifted.reserveCapacity(limbShift + limbs.count + 1)
    var carry: UInt32 = 0
    for limb in limbs {
      shifted.append(bitShift == 0 ? limb : limb << bitShift | carry)
      carry = bitShift == 0 ? 0 : limb >> (32 - bitShift)
    }
    shifted.append(carry)
    return BigNatural(limbs: shifted)
  }

  /// `self ÷ 2^count`, rounded down.
  func shiftedRight(by count: Int) -> BigNatural {
    precondition(count >= 0, "A shift count is not negative")
    let limbShift = count / 32
    guard limbShift < limbs.count else { return BigNatural() }
    let bitShift = UInt32(count % 32)
    var shifted: [UInt32] = []
    shifted.reserveCapacity(limbs.count - limbShift)
    for index in limbShift..<limbs.count {
      let high = index + 1 < limbs.count ? limbs[index + 1] : 0
      shifted.append(
        bitShift == 0 ? limbs[index] : limbs[index] >> bitShift | high << (32 - bitShift))
    }
    return BigNatural(limbs: shifted)
  }

  /// `self` modulo 2^bitCount: its lowest `bitCount` bits.
  func truncated(toBitWidth bitCount: Int) -> BigNatural {
    precondition(bitCount >= 0, "A bit count is not negative")
    guard bitCount < bitWidth else { return self }
    var kept = Array(limbs[0..<(bitCount + 31) / 32])
    let partialBits = bitCount % 32
    if partialBits != 0 {
      kept[kept.count - 1] &= (1 << UInt32(partialBits)) - 1
    }
    return BigNatural(limbs: kept)
  }

  /// The limbs, least significant first, padded with zero limbs to `count`,
  /// which must be at least the number of limbs.
  func limbs(paddedTo count: Int) -> [UInt32] {
    limbs + [UInt32](repeating: 0, count: count - limbs.count)
  }
}
