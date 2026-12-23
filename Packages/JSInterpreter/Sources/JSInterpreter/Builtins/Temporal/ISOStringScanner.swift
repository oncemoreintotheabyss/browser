/// A cursor over the ASCII bytes of a Temporal string, with the pieces
/// every production of its grammar is made of.
struct ISOStringScanner {
  let bytes: [UInt8]
  var position = 0

  /// A scanner over `text`, or nil when it has a non-ASCII character,
  /// which no production of the grammar has.
  init?(_ text: String) {
    guard text.utf8.allSatisfy({ $0 < 0x80 }) else { return nil }
    bytes = Array(text.utf8)
  }

  var isAtEnd: Bool { position == bytes.count }

  /// The byte `offset` bytes ahead, or nil past the end.
  func peek(_ offset: Int = 0) -> UInt8? {
    position + offset < bytes.count ? bytes[position + offset] : nil
  }

  /// Consumes `character` when it comes next.
  mutating func consume(_ character: Character) -> Bool {
    guard let byte = peek(), byte == character.asciiValue else { return false }
    position += 1
    return true
  }

  /// Consumes whichever of `characters` comes next.
  mutating func consume(anyOf characters: String) -> Bool {
    guard let byte = peek(), characters.utf8.contains(byte) else { return false }
    position += 1
    return true
  }

  /// Whether `count` digits come next.
  func hasDigits(_ count: Int) -> Bool {
    (0..<count).allSatisfy { peek($0).map(Self.isDigit) ?? false }
  }

  /// The value of exactly `count` digits, or nil when fewer come next.
  mutating func digits(_ count: Int) -> Int? {
    guard hasDigits(count) else { return nil }
    var value = 0
    for _ in 0..<count {
      value = value * 10 + Int(bytes[position] - UInt8(ascii: "0"))
      position += 1
    }
    return value
  }

  /// Two digits from 0 to `maximum`, or nil.
  mutating func twoDigits(upTo maximum: Int) -> Int? {
    guard let value = digits(2), value <= maximum else { return nil }
    return value
  }

  /// TemporalDecimalFraction: nanoseconds from a "." or "," and one to
  /// nine digits; zero when no separator comes next, and nil when the
  /// digits are missing or too many.
  mutating func fraction() -> Int? {
    guard consume(anyOf: ".,") else { return 0 }
    var value = 0
    var count = 0
    while let byte = peek(), Self.isDigit(byte) {
      guard count < 9 else { return nil }
      value = value * 10 + Int(byte - UInt8(ascii: "0"))
      count += 1
      position += 1
    }
    guard count > 0 else { return nil }
    for _ in count..<9 { value *= 10 }
    return value
  }

  /// The text from `start` to the cursor.
  func text(from start: Int) -> String {
    String(decoding: bytes[start..<position], as: UTF8.self)
  }

  static func isDigit(_ byte: UInt8) -> Bool {
    byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9")
  }

  static func isAlpha(_ byte: UInt8) -> Bool {
    (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
      || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z"))
  }
}
