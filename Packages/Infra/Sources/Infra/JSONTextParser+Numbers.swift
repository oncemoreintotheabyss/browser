extension JSONTextParser {
  /// A number: `-`? (`0` | [1-9][0-9]*) (`.` [0-9]+)? ([eE] [+-]? [0-9]+)?, rounded to the
  /// nearest `Double` by the standard library, as JSNumerics rounds decimal literals.
  mutating func parseNumber() throws(Failure) -> Double {
    let start = position
    if current == 0x2D { position += 1 }
    if current == 0x30 {
      position += 1
    } else {
      try skipDigits()
    }
    if current == 0x2E {
      position += 1
      try skipDigits()
    }
    if current == 0x65 || current == 0x45 {
      position += 1
      if current == 0x2B || current == 0x2D { position += 1 }
      try skipDigits()
    }
    let text = String(decoding: units[start..<position], as: UTF16.self)
    guard let number = Double(text) else { throw Failure() }
    return number
  }

  /// Moves past one or more digits.
  private mutating func skipDigits() throws(Failure) {
    guard let unit = current, isDigit(unit) else { throw Failure() }
    while let unit = current, isDigit(unit) { position += 1 }
  }

  private func isDigit(_ unit: UInt16) -> Bool {
    (0x30...0x39).contains(unit)
  }
}
