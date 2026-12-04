import Foundation

extension StructuredField.BareItem {
  /// Serializing a bare item, RFC 9651 section 4.1.3.1.
  var serialized: String? {
    switch self {
    case .integer(let value): Self.serialize(integer: value)
    case .decimal(let value): Self.serialize(decimal: value)
    case .string(let value): Self.serialize(string: value)
    case .token(let value): Self.serialize(token: value)
    case .byteSequence(let value): ":" + Base64.encode(value) + ":"
    case .boolean(let value): value ? "?1" : "?0"
    case .date(let value): Self.serialize(integer: value).map { "@" + $0 }
    case .displayString(let value): Self.serialize(displayString: value)
    }
  }

  private static let integerLimit: Int64 = 999_999_999_999_999

  /// Section 4.1.4.
  private static func serialize(integer: Int64) -> String? {
    guard (-integerLimit...integerLimit).contains(integer) else { return nil }

    return String(integer)
  }

  /// Section 4.1.5: rounded to three fractional digits, ties to even.
  private static func serialize(decimal: Decimal) -> String? {
    var input = decimal
    var rounded = Decimal()
    NSDecimalRound(&rounded, &input, 3, .bankers)
    guard abs(rounded) < 1_000_000_000_000 else { return nil }

    // A negative value that rounds to zero is not "less than zero" (step 5).
    guard !rounded.isZero else { return "0.0" }

    // `Decimal`'s description is plain notation with no trailing fractional zeros.
    let text = rounded.description
    return text.contains(".") ? text : text + ".0"
  }

  /// Section 4.1.6.
  private static func serialize(string: String) -> String? {
    var output = "\""
    for scalar in string.unicodeScalars {
      guard (0x20...0x7E).contains(scalar.value) else { return nil }
      if scalar == "\\" || scalar == "\"" { output += "\\" }
      output.unicodeScalars.append(scalar)
    }
    return output + "\""
  }

  /// Section 4.1.7.
  private static func serialize(token: String) -> String? {
    guard token.unicodeScalars.allSatisfy(\.isASCII) else { return nil }

    let bytes = Array(token.utf8)
    guard let first = bytes.first, ASCII.isAlpha(first) || first == ASCII.asterisk,
      bytes.allSatisfy({
        ASCII.isTokenCharacter($0) || $0 == ASCII.colon || $0 == ASCII.slash
      })
    else { return nil }

    return token
  }

  /// Section 4.1.11: UTF-8, with `%`, `"`, and bytes outside printable ASCII percent-encoded in
  /// lowercase hexadecimal.
  private static func serialize(displayString: String) -> String {
    var output = "%\""
    for byte in displayString.utf8 {
      if byte == ASCII.percent || byte == ASCII.quotationMark || byte < 0x20 || byte >= 0x7F {
        output += "%" + String(byte >> 4, radix: 16) + String(byte & 0xF, radix: 16)
      } else {
        output.unicodeScalars.append(Unicode.Scalar(byte))
      }
    }
    return output + "\""
  }
}
