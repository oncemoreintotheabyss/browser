/// The parsing algorithms of RFC 9651 section 4.2, over the field value's bytes.
///
/// https://www.rfc-editor.org/rfc/rfc9651.html#section-4.2
struct StructuredFieldParser {
  var bytes: [UInt8]
  var position = 0

  /// Step 1 of section 4.2: the field value as ASCII, or nil when it holds anything else.
  init?(_ fieldValue: String) {
    var bytes: [UInt8] = []
    for scalar in fieldValue.unicodeScalars {
      guard scalar.isASCII else { return nil }

      bytes.append(UInt8(scalar.value))
    }
    self.bytes = bytes
  }

  /// Steps 2 to 7 of section 4.2.
  mutating func parseField<Output>(_ parse: (inout Self) -> Output?) -> Output? {
    discardSpaces()
    guard let output = parse(&self) else { return nil }

    discardSpaces()
    guard isAtEnd else { return nil }

    return output
  }

  var isAtEnd: Bool { position >= bytes.count }

  var next: UInt8? { isAtEnd ? nil : bytes[position] }

  mutating func consume() -> UInt8? {
    guard let byte = next else { return nil }

    position += 1
    return byte
  }

  mutating func consume(_ byte: UInt8) -> Bool {
    guard next == byte else { return false }

    position += 1
    return true
  }

  /// "Discard any leading SP characters."
  mutating func discardSpaces() {
    while next == ASCII.space { position += 1 }
  }

  /// "Discard any leading OWS characters": SP and HTAB.
  mutating func discardOptionalWhitespace() {
    while next == ASCII.space || next == ASCII.tab { position += 1 }
  }
}

/// The ASCII bytes and classes the parser and serializer name.
enum ASCII {
  static let asterisk = UInt8(ascii: "*")
  static let atSign = UInt8(ascii: "@")
  static let backslash = UInt8(ascii: "\\")
  static let colon = UInt8(ascii: ":")
  static let comma = UInt8(ascii: ",")
  static let equals = UInt8(ascii: "=")
  static let fullStop = UInt8(ascii: ".")
  static let hyphen = UInt8(ascii: "-")
  static let leftParenthesis = UInt8(ascii: "(")
  static let percent = UInt8(ascii: "%")
  static let questionMark = UInt8(ascii: "?")
  static let quotationMark = UInt8(ascii: "\"")
  static let rightParenthesis = UInt8(ascii: ")")
  static let semicolon = UInt8(ascii: ";")
  static let slash = UInt8(ascii: "/")
  static let space = UInt8(ascii: " ")
  static let tab = UInt8(ascii: "\t")
  static let underscore = UInt8(ascii: "_")

  static func isDigit(_ byte: UInt8) -> Bool { (0x30...0x39).contains(byte) }

  static func isLowercaseAlpha(_ byte: UInt8) -> Bool { (0x61...0x7A).contains(byte) }

  static func isAlpha(_ byte: UInt8) -> Bool {
    isLowercaseAlpha(byte) || (0x41...0x5A).contains(byte)
  }

  /// `tchar` of RFC 9110 section 5.6.2.
  static func isTokenCharacter(_ byte: UInt8) -> Bool {
    isAlpha(byte) || isDigit(byte) || "!#$%&'*+-.^_`|~".utf8.contains(byte)
  }

  /// `lcdigit`: a digit or a lowercase hexadecimal letter (RFC 9651 section 3.3.8).
  static func lowercaseHexValue(_ byte: UInt8) -> UInt8? {
    if isDigit(byte) { return byte - 0x30 }
    if (0x61...0x66).contains(byte) { return byte - 0x61 + 10 }
    return nil
  }
}
