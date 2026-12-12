/// An exact sum of finite Numbers: a two's complement integer in units of
/// 2^-1074 (the smallest subnormal), wide enough for 2^53 Numbers each below
/// 2^1024, rounded to the nearest Number only at the end.
///
/// The Math.sumPrecise proposal: <https://tc39.es/proposal-math-sum/>
struct ExactSum {
  /// 2^1024 in units of 2^-1074 needs 2098 bits, 2^53 of them 2151, and the
  /// sign one more: 34 words of 64 bits.
  private static let wordCount = 34

  /// Little-endian words.
  private var words = [UInt64](repeating: 0, count: wordCount)

  /// Adds a finite Number exactly.
  mutating func add(_ number: Double) {
    let exponent = Int(number.exponentBitPattern)
    let fraction = number.significandBitPattern
    let integer = exponent == 0 ? fraction : fraction | (1 << 52)
    let shift = exponent == 0 ? 0 : exponent - 1
    guard integer != 0 else { return }
    let index = shift / 64
    let offset = UInt64(shift % 64)
    let low = integer << offset
    let high = offset == 0 ? 0 : integer >> (64 - offset)
    if number.sign == .plus {
      addWords(low, high, at: index)
    } else {
      subtractWords(low, high, at: index)
    }
  }

  /// The sum rounded to the nearest Number, ties to even; +0 when it is
  /// zero, an infinity when it rounds past the largest finite Number.
  var rounded: Double {
    let isNegative = words[Self.wordCount - 1] >> 63 == 1
    var magnitude = self
    if isNegative { magnitude.negate() }
    let value = magnitude.roundedMagnitude
    return isNegative ? -value : value
  }

  private var roundedMagnitude: Double {
    guard let top = highestBit else { return 0 }
    if top < 53 {
      return Double(sign: .plus, exponent: -1074, significand: Double(bits(from: 0, count: 53)))
    }
    var significand = bits(from: top - 52, count: 53)
    let roundBit = bits(from: top - 53, count: 1) == 1
    let sticky = hasBit(below: top - 53)
    if roundBit, sticky || significand & 1 == 1 { significand += 1 }
    return Double(sign: .plus, exponent: top - 52 - 1074, significand: Double(significand))
  }

  private var highestBit: Int? {
    for index in words.indices.reversed() where words[index] != 0 {
      return index * 64 + 63 - words[index].leadingZeroBitCount
    }
    return nil
  }

  /// `count` bits (at most 64) starting at bit `start`.
  private func bits(from start: Int, count: Int) -> UInt64 {
    let index = start / 64
    let offset = UInt64(start % 64)
    var value = words[index] >> offset
    if offset > 0, index + 1 < words.count { value |= words[index + 1] << (64 - offset) }
    return count == 64 ? value : value & ((1 << UInt64(count)) - 1)
  }

  /// Whether any bit below bit `end` is set.
  private func hasBit(below end: Int) -> Bool {
    let index = end / 64
    let mask = (UInt64(1) << UInt64(end % 64)) - 1
    if words[index] & mask != 0 { return true }
    return words[..<index].contains { $0 != 0 }
  }

  private mutating func addWords(_ low: UInt64, _ high: UInt64, at index: Int) {
    var carry: UInt64 = 0
    for (position, addend) in [low, high].enumerated() where index + position < Self.wordCount {
      (words[index + position], carry) = Self.add(words[index + position], addend, carry)
    }
    var position = index + 2
    while carry != 0, position < Self.wordCount {
      (words[position], carry) = Self.add(words[position], 0, carry)
      position += 1
    }
  }

  private mutating func subtractWords(_ low: UInt64, _ high: UInt64, at index: Int) {
    var borrow: UInt64 = 0
    for (position, subtrahend) in [low, high].enumerated() where index + position < Self.wordCount {
      (words[index + position], borrow) = Self.subtract(words[index + position], subtrahend, borrow)
    }
    var position = index + 2
    while borrow != 0, position < Self.wordCount {
      (words[position], borrow) = Self.subtract(words[position], 0, borrow)
      position += 1
    }
  }

  private mutating func negate() {
    for index in words.indices { words[index] = ~words[index] }
    addWords(1, 0, at: 0)
  }

  private static func add(_ first: UInt64, _ second: UInt64, _ carry: UInt64) -> (UInt64, UInt64) {
    let (partial, overflow) = first.addingReportingOverflow(second)
    let (sum, overflowAgain) = partial.addingReportingOverflow(carry)
    return (sum, overflow || overflowAgain ? 1 : 0)
  }

  private static func subtract(_ first: UInt64, _ second: UInt64, _ borrow: UInt64)
    -> (UInt64, UInt64)
  {
    let (partial, overflow) = first.subtractingReportingOverflow(second)
    let (difference, overflowAgain) = partial.subtractingReportingOverflow(borrow)
    return (difference, overflow || overflowAgain ? 1 : 0)
  }
}
