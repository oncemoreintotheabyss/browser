import Infra

/// The IPv4 parser, the IPv4 number parser, and the ends-in-a-number checker.
/// https://url.spec.whatwg.org/#concept-ipv4-parser
struct IPv4Parser: Sendable {
  /// Parses an ASCII string such as `192.168.0.1`, `0x7f.1`, or `2130706433`.
  func parse(_ input: String) -> WebURL.IPv4Address? {
    var parts = input.split(separator: ".", omittingEmptySubsequences: false)
    if parts.last?.isEmpty == true, parts.count > 1 {
      parts.removeLast()
    }
    guard parts.count <= 4 else { return nil }

    var numbers: [UInt64] = []
    for part in parts {
      guard let number = parseNumber(part) else { return nil }
      numbers.append(number)
    }

    guard let last = numbers.popLast() else { return nil }
    guard numbers.allSatisfy({ $0 <= 255 }) else { return nil }
    // The last number fills every octet the earlier numbers left over:
    // it must be below 256 to the power of (4 - the count of earlier numbers).
    let limit: UInt64 = 1 << (8 * UInt64(4 - numbers.count))
    guard last < limit else { return nil }

    var address = last
    for (counter, number) in numbers.enumerated() {
      address += number << (8 * UInt64(3 - counter))
    }
    return WebURL.IPv4Address(value: UInt32(address))
  }

  /// Whether the last label of an ASCII domain is a number, which makes the
  /// host parser treat the whole domain as an IPv4 address.
  /// https://url.spec.whatwg.org/#ends-in-a-number-checker
  func endsInANumber(_ input: String) -> Bool {
    var parts = input.split(separator: ".", omittingEmptySubsequences: false)
    if parts.last?.isEmpty == true {
      parts.removeLast()
    }
    guard let last = parts.last else { return false }
    if !last.isEmpty, last.unicodeScalars.allSatisfy(\.isASCIIDigit) {
      return true
    }
    return parseNumber(last) != nil
  }

  /// Parses one part: decimal, octal with a leading `0`, or hexadecimal with a
  /// leading `0x`. A value too large for 64 bits saturates, which every caller
  /// then rejects as out of range.
  /// https://url.spec.whatwg.org/#ipv4-number-parser
  func parseNumber(_ input: Substring) -> UInt64? {
    guard !input.isEmpty else { return nil }

    var digits = input
    var radix: UInt64 = 10
    if digits.count >= 2, digits.hasPrefix("0x") || digits.hasPrefix("0X") {
      digits = digits.dropFirst(2)
      radix = 16
    } else if digits.count >= 2, digits.hasPrefix("0") {
      digits = digits.dropFirst(1)
      radix = 8
    }
    guard !digits.isEmpty else { return 0 }

    var output: UInt64 = 0
    for byte in digits.utf8 {
      guard let digit = ASCII.hexDigitValue(byte), digit < radix else { return nil }
      let (product, productOverflowed) = output.multipliedReportingOverflow(by: radix)
      let (sum, sumOverflowed) = product.addingReportingOverflow(UInt64(digit))
      output = productOverflowed || sumOverflowed ? UInt64.max : sum
    }
    return output
  }
}
