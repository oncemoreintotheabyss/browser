/// The hour, minute, and second of a cookie-date's time token.
struct TimeOfDay {
  var hour: Int
  var minute: Int
  var second: Int
}

/// The productions a date-token is matched against in RFC 6265bis
/// (draft-ietf-httpbis-rfc6265bis-22) section 5.1.1.
enum CookieDateToken {
  private static let months: [[UInt8]] = [
    "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec",
  ].map { Array($0.utf8) }

  /// time = hms-time [ non-digit *OCTET ]; hms-time = time-field ":"
  /// time-field ":" time-field; time-field = 1*2DIGIT
  static func time(_ token: ArraySlice<UInt8>) -> TimeOfDay? {
    var rest = token
    var fields: [Int] = []
    for index in 0..<3 {
      if index > 0 {
        guard rest.first == UInt8(ascii: ":") else { return nil }
        rest = rest.dropFirst()
      }
      guard let (field, remainder) = leadingDigits(rest, count: 1...2) else { return nil }
      fields.append(field)
      rest = remainder
    }
    guard rest.first.map(isNonDigit) ?? true else { return nil }

    return TimeOfDay(hour: fields[0], minute: fields[1], second: fields[2])
  }

  /// A number of `digits` digits, then nothing or a non-digit and anything:
  /// day-of-month = 1*2DIGIT [ non-digit *OCTET ] and
  /// year = 2*4DIGIT [ non-digit *OCTET ].
  static func number(_ token: ArraySlice<UInt8>, digits: ClosedRange<Int>) -> Int? {
    guard let (number, rest) = leadingDigits(token, count: digits) else { return nil }
    guard rest.first.map(isNonDigit) ?? true else { return nil }

    return number
  }

  /// month = ( "jan" / ... / "dec" ) *OCTET, matched case-insensitively. Returns 1 to 12.
  static func month(_ token: ArraySlice<UInt8>) -> Int? {
    guard token.count >= 3 else { return nil }

    let prefix = token.prefix(3).map(lowercased)
    return months.firstIndex(of: prefix).map { $0 + 1 }
  }

  /// The longest run of up to `count.upperBound` leading digits, if it has at
  /// least `count.lowerBound`, and what follows it.
  private static func leadingDigits(
    _ token: ArraySlice<UInt8>,
    count: ClosedRange<Int>
  ) -> (Int, ArraySlice<UInt8>)? {
    let digits = token.prefix(count.upperBound).prefix(while: isDigit)
    guard digits.count >= count.lowerBound else { return nil }

    let number = digits.reduce(0) { $0 * 10 + Int($1 - UInt8(ascii: "0")) }
    return (number, token.dropFirst(digits.count))
  }

  private static func isDigit(_ byte: UInt8) -> Bool {
    (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte)
  }

  /// non-digit = %x00-2F / %x3A-FF
  private static func isNonDigit(_ byte: UInt8) -> Bool {
    !isDigit(byte)
  }

  private static func lowercased(_ byte: UInt8) -> UInt8 {
    (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains(byte) ? byte + 0x20 : byte
  }
}
