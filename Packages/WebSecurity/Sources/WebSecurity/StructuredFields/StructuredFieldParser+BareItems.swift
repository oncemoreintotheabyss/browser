import Foundation

extension StructuredFieldParser {
  /// Parsing a bare item, section 4.2.3.1.
  mutating func parseBareItem() -> StructuredField.BareItem? {
    guard let first = next else { return nil }

    switch first {
    case ASCII.quotationMark: return parseString()
    case ASCII.colon: return parseByteSequence()
    case ASCII.questionMark: return parseBoolean()
    case ASCII.atSign: return parseDate()
    case ASCII.percent: return parseDisplayString()
    default:
      if first == ASCII.hyphen || ASCII.isDigit(first) { return parseNumber() }
      if ASCII.isAlpha(first) || first == ASCII.asterisk { return parseToken() }
      return nil
    }
  }

  /// Parsing an integer or a decimal, section 4.2.4.
  mutating func parseNumber() -> StructuredField.BareItem? {
    let isNegative = consume(ASCII.hyphen)
    guard let first = next, ASCII.isDigit(first) else { return nil }

    var digits = ""
    var isDecimal = false
    while let byte = next {
      if ASCII.isDigit(byte) {
        digits.unicodeScalars.append(Unicode.Scalar(byte))
      } else if !isDecimal && byte == ASCII.fullStop {
        guard digits.count <= 12 else { return nil }

        digits.append(".")
        isDecimal = true
      } else {
        break
      }
      position += 1
      guard digits.count <= (isDecimal ? 16 : 15) else { return nil }
    }
    let signed = (isNegative ? "-" : "") + digits
    guard isDecimal else { return Int64(signed).map { .integer($0) } }

    let fraction = digits.split(separator: ".", omittingEmptySubsequences: false)[1]
    guard (1...3).contains(fraction.count) else { return nil }

    return Decimal(string: signed, locale: Locale(identifier: "en_US_POSIX")).map { .decimal($0) }
  }

  /// Parsing a string, section 4.2.5.
  mutating func parseString() -> StructuredField.BareItem? {
    guard consume(ASCII.quotationMark) else { return nil }

    var output = ""
    while let byte = consume() {
      if byte == ASCII.backslash {
        guard let escaped = consume(), escaped == ASCII.quotationMark || escaped == ASCII.backslash
        else { return nil }

        output.unicodeScalars.append(Unicode.Scalar(escaped))
      } else if byte == ASCII.quotationMark {
        return .string(output)
      } else if byte < 0x20 || byte >= 0x7F {
        return nil
      } else {
        output.unicodeScalars.append(Unicode.Scalar(byte))
      }
    }
    return nil
  }

  /// Parsing a token, section 4.2.6.
  mutating func parseToken() -> StructuredField.BareItem? {
    guard let first = next, ASCII.isAlpha(first) || first == ASCII.asterisk else { return nil }

    var output = ""
    while let byte = next,
      ASCII.isTokenCharacter(byte) || byte == ASCII.colon || byte == ASCII.slash
    {
      output.unicodeScalars.append(Unicode.Scalar(byte))
      position += 1
    }
    return .token(output)
  }

  /// Parsing a byte sequence, section 4.2.7.
  mutating func parseByteSequence() -> StructuredField.BareItem? {
    guard consume(ASCII.colon) else { return nil }
    guard let end = bytes[position...].firstIndex(of: ASCII.colon) else { return nil }

    let content = bytes[position..<end]
    position = end + 1
    return Base64.decode(content).map { .byteSequence($0) }
  }

  /// Parsing a boolean, section 4.2.8.
  mutating func parseBoolean() -> StructuredField.BareItem? {
    guard consume(ASCII.questionMark) else { return nil }
    if consume(UInt8(ascii: "1")) { return .boolean(true) }
    if consume(UInt8(ascii: "0")) { return .boolean(false) }
    return nil
  }

  /// Parsing a date, section 4.2.9.
  mutating func parseDate() -> StructuredField.BareItem? {
    guard consume(ASCII.atSign), case .integer(let seconds) = parseNumber() else { return nil }

    return .date(seconds)
  }

  /// Parsing a display string, section 4.2.10.
  mutating func parseDisplayString() -> StructuredField.BareItem? {
    guard consume(ASCII.percent), consume(ASCII.quotationMark) else { return nil }

    var output: [UInt8] = []
    while let byte = consume() {
      if byte < 0x20 || byte >= 0x7F { return nil }
      if byte == ASCII.percent {
        guard let high = consume().flatMap(ASCII.lowercaseHexValue),
          let low = consume().flatMap(ASCII.lowercaseHexValue)
        else { return nil }

        output.append(high << 4 | low)
      } else if byte == ASCII.quotationMark {
        return String(validating: output, as: UTF8.self).map { .displayString($0) }
      } else {
        output.append(byte)
      }
    }
    return nil
  }
}
