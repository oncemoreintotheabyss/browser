extension JSONTextParser {
  /// A string literal's code units, without its quotes and with its escapes decoded. A lone
  /// surrogate, which only an escape can give, is kept.
  mutating func parseString() throws(JSONTextFailure) -> [UInt16] {
    position += 1
    var result: [UInt16] = []
    while let unit = current {
      position += 1
      switch unit {
      case 0x22: return result
      case 0x5C: result.append(try parseEscape())
      case 0x00..<0x20: throw failure("Bad control character in string literal")
      default: result.append(unit)
      }
    }
    throw failure("Unterminated string in JSON")
  }

  /// The code unit an escape after its `\` stands for.
  private mutating func parseEscape() throws(JSONTextFailure) -> UInt16 {
    guard let unit = current else { throw failure("Bad escaped character") }
    position += 1
    switch unit {
    case 0x22, 0x2F, 0x5C: return unit
    case 0x62: return 0x08
    case 0x66: return 0x0C
    case 0x6E: return 0x0A
    case 0x72: return 0x0D
    case 0x74: return 0x09
    case 0x75: return try parseHexadecimalCodeUnit()
    default: throw failure("Bad escaped character")
    }
  }

  /// The four hex digits of a `\u` escape.
  private mutating func parseHexadecimalCodeUnit() throws(JSONTextFailure) -> UInt16 {
    guard position + 4 <= units.count else { throw failure("Bad Unicode escape") }
    var value: UInt16 = 0
    for unit in units[position..<position + 4] {
      guard unit < 0x80, let digit = Unicode.Scalar(UInt8(unit)).hexadecimalDigitValue else {
        throw failure("Bad Unicode escape")
      }
      value = value << 4 | digit
    }
    position += 4
    return value
  }
}

extension Unicode.Scalar {
  /// The value of an ASCII hex digit, or nil for any other code point.
  fileprivate var hexadecimalDigitValue: UInt16? {
    switch value {
    case 0x30...0x39: UInt16(value - 0x30)
    case 0x41...0x46: UInt16(value - 0x41 + 10)
    case 0x61...0x66: UInt16(value - 0x61 + 10)
    default: nil
    }
  }
}
