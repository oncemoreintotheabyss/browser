extension JSONTextParser {
  /// A number: `-`? (`0` | [1-9][0-9]*) (`.` [0-9]+)? ([eE] [+-]? [0-9]+)?, rounded to the
  /// nearest `Double` by the standard library, as JSNumerics rounds decimal literals.
  mutating func parseNumber() throws(JSONTextFailure) -> Double {
    let start = position
    if current == 0x2D { position += 1 }
    if current == 0x30 {
      position += 1
    } else {
      try skipDigits(orFailWith: "No number after minus sign")
    }
    if current == 0x2E {
      position += 1
      try skipDigits(orFailWith: "Unterminated fractional number")
    }
    if current == 0x65 || current == 0x45 {
      position += 1
      if current == 0x2B || current == 0x2D { position += 1 }
      try skipDigits(orFailWith: "Exponent part is missing a number")
    }
    let text = String(decoding: units[start..<position], as: UTF16.self)
    guard let number = Double(text) else { throw failure("Unexpected number") }
    return number
  }

  /// Moves past one or more digits, or fails with `message` where there is none.
  private mutating func skipDigits(orFailWith message: String) throws(JSONTextFailure) {
    guard let unit = current, isDigit(unit) else { throw failure(message) }
    while let unit = current, isDigit(unit) { position += 1 }
  }

  private func isDigit(_ unit: UInt16) -> Bool {
    (0x30...0x39).contains(unit)
  }
}
