/// RegExpUnicodeEscapeSequence and HexEscapeSequence (22.2.1), with their CharacterValue
/// (22.2.1.7).
extension JSRegExpParser {
  /// A RegExpUnicodeEscapeSequence after its `u`. Returns nil, reading nothing, if there is none.
  ///
  /// With [UnicodeMode], `\u{...}` is allowed, and a lead surrogate escape followed by a trail
  /// surrogate escape is one code point. Each trail surrogate pairs with the nearest lead before it
  /// that is not already paired, which reading left to right gives.
  mutating func parseUnicodeEscape(isUnicodeMode: Bool) -> UInt32? {
    let start = position
    if isUnicodeMode && consume("{") {
      if let value = parseCodePointDigits(), consume("}") { return value }
      position = start
      return nil
    }
    guard let value = parseHexDigits(count: 4) else { return nil }
    guard isUnicodeMode, (0xD800...0xDBFF).contains(value) else { return value }
    let afterLead = position
    if consume(spelling: "\\u"), let trail = parseHexDigits(count: 4),
      (0xDC00...0xDFFF).contains(trail)
    {
      return 0x10000 + ((value - 0xD800) << 10) + (trail - 0xDC00)
    }
    position = afterLead
    return value
  }

  /// CodePoint: one or more hex digits with a value of at most 0x10FFFF.
  private mutating func parseCodePointDigits() -> UInt32? {
    var value: UInt32 = 0
    var count = 0
    while let digit = peek().flatMap(hexDigitValue) {
      value = value * 16 + digit
      guard value <= 0x10FFFF else { return nil }
      position += 1
      count += 1
    }
    return count > 0 ? value : nil
  }

  /// Exactly `count` hex digits. Returns nil, reading nothing, if there are fewer.
  mutating func parseHexDigits(count: Int) -> UInt32? {
    var value: UInt32 = 0
    for offset in 0..<count {
      guard let digit = peek(offset).flatMap(hexDigitValue) else { return nil }
      value = value * 16 + digit
    }
    position += count
    return value
  }

  private func hexDigitValue(_ character: UInt32) -> UInt32? {
    switch character {
    case 0x30...0x39: character - 0x30
    case 0x41...0x46: character - 0x41 + 10
    case 0x61...0x66: character - 0x61 + 10
    default: nil
    }
  }
}
