/// The MV of DecimalDigits, exactly for comparing and saturated at `Int.max` for use.
struct DecimalDigits: Comparable {
  /// The digits without leading zeros.
  let significantDigits: [UInt32]

  /// The value, or `Int.max` if it is larger.
  let value: Int

  init(digits: [UInt32]) {
    significantDigits = Array(digits.drop { $0 == 0 })
    var value = 0
    for digit in significantDigits {
      let (product, productOverflow) = value.multipliedReportingOverflow(by: 10)
      let (sum, sumOverflow) = product.addingReportingOverflow(Int(digit))
      if productOverflow || sumOverflow {
        value = .max
        break
      }
      value = sum
    }
    self.value = value
  }

  static func < (lhs: DecimalDigits, rhs: DecimalDigits) -> Bool {
    if lhs.significantDigits.count != rhs.significantDigits.count {
      return lhs.significantDigits.count < rhs.significantDigits.count
    }
    return lhs.significantDigits.lexicographicallyPrecedes(rhs.significantDigits)
  }

  static func == (lhs: DecimalDigits, rhs: DecimalDigits) -> Bool {
    lhs.significantDigits == rhs.significantDigits
  }
}
