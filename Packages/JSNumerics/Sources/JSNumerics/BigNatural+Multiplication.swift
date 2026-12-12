extension BigNatural {
  /// The product, by schoolbook multiplication.
  static func * (left: BigNatural, right: BigNatural) -> BigNatural {
    if left.isZero || right.isZero { return BigNatural() }
    var product = [UInt32](repeating: 0, count: left.limbs.count + right.limbs.count)
    for (leftIndex, leftLimb) in left.limbs.enumerated() {
      var carry: UInt64 = 0
      for (rightIndex, rightLimb) in right.limbs.enumerated() {
        let index = leftIndex + rightIndex
        let partial = UInt64(leftLimb) * UInt64(rightLimb) + UInt64(product[index]) + carry
        product[index] = UInt32(truncatingIfNeeded: partial)
        carry = partial >> 32
      }
      product[leftIndex + right.limbs.count] = UInt32(carry)
    }
    return BigNatural(limbs: product)
  }

  /// The sum.
  static func + (left: BigNatural, right: BigNatural) -> BigNatural {
    var sum = left
    sum.add(right)
    return sum
  }

  /// The difference, which must not be negative.
  static func - (left: BigNatural, right: BigNatural) -> BigNatural {
    var difference = left
    difference.subtract(right)
    return difference
  }
}
