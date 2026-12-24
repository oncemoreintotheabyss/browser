extension XMLTokenizer {
  /// The five entities every processor knows without a declaration
  /// (https://www.w3.org/TR/xml/#sec-predefined-ent).
  static let predefinedEntities: [String: String] = [
    "amp": "&",
    "apos": "'",
    "gt": ">",
    "lt": "<",
    "quot": "\"",
  ]

  /// Reads a reference at `&` and appends what it stands for
  /// (https://www.w3.org/TR/xml/#NT-Reference).
  mutating func readReference(into text: inout String) throws(XMLSyntaxError) {
    let start = scanner.position
    scanner.advance()
    if scanner.skip("#") {
      text.unicodeScalars.append(try readCharacterReference(from: start))
      return
    }
    let name = try readName()
    guard scanner.skip(";") else { throw error(.undeclaredEntity, at: start) }
    if let replacement = Self.predefinedEntities[name] {
      text += replacement
      return
    }
    let isDeclared = definition.generalEntities[name] != nil
    if !isDeclared, definition.requiresDeclaredEntities(isStandalone: isStandalone) {
      throw error(.undeclaredEntity, at: start)
    }
    throw error(.unsupportedEntityReference, at: start)
  }

  /// Reads a character reference after `&#`: decimal digits, or `x` and hexadecimal digits,
  /// then `;`, naming a `Char`.
  mutating func readCharacterReference(
    from start: XMLSourcePosition
  ) throws(XMLSyntaxError) -> Unicode.Scalar {
    let radix: UInt32 = scanner.skip("x") ? 16 : 10
    var value: UInt32 = 0
    var digits = 0
    while let scalar = scanner.peek(), let digit = Self.digit(scalar, radix: radix) {
      scanner.advance()
      digits += 1
      value = min(value * radix + digit, 0x11_0000)
    }
    guard digits > 0, scanner.skip(";"), let scalar = Unicode.Scalar(value),
      XMLCharacterClasses.isCharacter(scalar)
    else { throw error(.invalidCharacterReference, at: start) }
    return scalar
  }

  private static func digit(_ scalar: Unicode.Scalar, radix: UInt32) -> UInt32? {
    switch scalar {
    case "0"..."9": scalar.value - 0x30
    case "a"..."f" where radix == 16: scalar.value - 0x61 + 10
    case "A"..."F" where radix == 16: scalar.value - 0x41 + 10
    default: nil
    }
  }
}
