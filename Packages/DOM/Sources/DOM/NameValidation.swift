/// The name checks of https://dom.spec.whatwg.org/#namespaces and the XML `Name`
/// production. All of them look at code points, never at grapheme clusters: a
/// carriage return followed by a line feed is two code points of whitespace.
enum NameValidation {
  /// https://dom.spec.whatwg.org/#valid-namespace-prefix
  static func isValidNamespacePrefix(_ string: String) -> Bool {
    !string.isEmpty
      && !string.unicodeScalars.contains {
        isASCIIWhitespace($0) || $0 == "\0" || $0 == "/" || $0 == ">"
      }
  }

  /// https://dom.spec.whatwg.org/#valid-attribute-local-name
  static func isValidAttributeLocalName(_ string: String) -> Bool {
    !string.isEmpty
      && !string.unicodeScalars.contains {
        isASCIIWhitespace($0) || $0 == "\0" || $0 == "/" || $0 == "=" || $0 == ">"
      }
  }

  /// https://dom.spec.whatwg.org/#valid-element-local-name
  static func isValidElementLocalName(_ string: String) -> Bool {
    let scalars = string.unicodeScalars
    guard let first = scalars.first else { return false }
    if isASCIIAlpha(first) {
      return !scalars.contains { isASCIIWhitespace($0) || $0 == "\0" || $0 == "/" || $0 == ">" }
    }
    guard first == ":" || first == "_" || first.value >= 0x80 else { return false }
    return scalars.dropFirst().allSatisfy {
      isASCIIAlpha($0) || isASCIIDigit($0) || $0 == "-" || $0 == "." || $0 == ":" || $0 == "_"
        || $0.value >= 0x80
    }
  }

  /// https://dom.spec.whatwg.org/#valid-doctype-name
  static func isValidDoctypeName(_ string: String) -> Bool {
    !string.unicodeScalars.contains { isASCIIWhitespace($0) || $0 == "\0" || $0 == ">" }
  }

  /// Whether `string` matches the `Name` production of XML 1.0:
  /// https://www.w3.org/TR/xml/#NT-Name
  static func isXMLName(_ string: String) -> Bool {
    let scalars = string.unicodeScalars
    guard let first = scalars.first, isXMLNameStartCharacter(first) else { return false }
    return scalars.dropFirst().allSatisfy { isXMLNameCharacter($0) }
  }

  /// https://infra.spec.whatwg.org/#ascii-whitespace
  static func isASCIIWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\t" || scalar == "\n" || scalar == "\u{C}" || scalar == "\r" || scalar == " "
  }

  private static func isASCIIAlpha(_ scalar: Unicode.Scalar) -> Bool {
    (scalar >= "a" && scalar <= "z") || (scalar >= "A" && scalar <= "Z")
  }

  private static func isASCIIDigit(_ scalar: Unicode.Scalar) -> Bool {
    scalar >= "0" && scalar <= "9"
  }

  /// https://www.w3.org/TR/xml/#NT-NameStartChar
  private static let xmlNameStartRanges: [ClosedRange<UInt32>] = [
    0xC0...0xD6,
    0xD8...0xF6,
    0xF8...0x2FF,
    0x370...0x37D,
    0x37F...0x1FFF,
    0x200C...0x200D,
    0x2070...0x218F,
    0x2C00...0x2FEF,
    0x3001...0xD7FF,
    0xF900...0xFDCF,
    0xFDF0...0xFFFD,
    0x10000...0xEFFFF,
  ]

  private static func isXMLNameStartCharacter(_ scalar: Unicode.Scalar) -> Bool {
    if isASCIIAlpha(scalar) || scalar == ":" || scalar == "_" { return true }
    return xmlNameStartRanges.contains { $0.contains(scalar.value) }
  }

  /// https://www.w3.org/TR/xml/#NT-NameChar
  private static func isXMLNameCharacter(_ scalar: Unicode.Scalar) -> Bool {
    if isXMLNameStartCharacter(scalar) || isASCIIDigit(scalar) { return true }
    if scalar == "-" || scalar == "." || scalar.value == 0xB7 { return true }
    return (0x300...0x36F).contains(scalar.value) || (0x203F...0x2040).contains(scalar.value)
  }
}
