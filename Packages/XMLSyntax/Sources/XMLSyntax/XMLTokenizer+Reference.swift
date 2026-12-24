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

  /// Reads a reference in content at `&` (https://www.w3.org/TR/xml/#NT-Reference). A
  /// character or predefined entity is appended to `text`; an internal entity's replacement
  /// text is read next, as content; an external parsed entity is never loaded, so it adds
  /// nothing; and an unparsed one may not be referred to here.
  mutating func readContentReference(into text: inout String) throws(XMLSyntaxError) {
    let start = scanner.position
    guard let name = try readReference(appendingCharacterTo: &text) else { return }
    switch try declaration(ofEntity: name, at: start) {
    case .replacementText(let replacementText):
      try enterEntity(name, replacementText: replacementText, at: start)
    case .external(_, notation: .some):
      throw error(.unparsedEntityReference, at: start)
    case .external(_, notation: nil), nil:
      return
    }
  }

  /// Reads a reference in an attribute value at `&`, and appends what it stands for,
  /// normalized (https://www.w3.org/TR/xml/#AVNormalize). An external entity may not be
  /// referred to here.
  mutating func readAttributeReference(into value: inout String) throws(XMLSyntaxError) {
    let start = scanner.position
    guard let name = try readReference(appendingCharacterTo: &value) else { return }
    switch try declaration(ofEntity: name, at: start) {
    case .replacementText(let replacementText):
      try appendAttributeEntity(name, replacementText: replacementText, at: start, to: &value)
    case .external:
      throw error(.externalEntityReference, at: start)
    case nil:
      return
    }
  }

  /// Reads `&#…;` or `&Name;`. A character reference's character, or a predefined entity's,
  /// is appended to `text`; any other entity's name is returned.
  private mutating func readReference(
    appendingCharacterTo text: inout String
  ) throws(XMLSyntaxError) -> String? {
    let start = scanner.position
    scanner.advance()
    if scanner.skip("#") {
      text.unicodeScalars.append(try readCharacterReference(from: start))
      return nil
    }
    let name = try readName()
    guard scanner.skip(";") else { throw error(.undeclaredEntity, at: start) }
    guard let replacement = Self.predefinedEntities[name] else { return name }
    text += replacement
    return nil
  }

  /// The declaration of a general entity, or `nil` for an undeclared one where that is not a
  /// well-formedness error (https://www.w3.org/TR/xml/#wf-entdeclared): such a reference is
  /// left out, as one to an entity that was never read.
  private func declaration(
    ofEntity name: String, at start: XMLSourcePosition
  ) throws(XMLSyntaxError) -> XMLEntityDeclaration.Definition? {
    if let entity = definition.generalEntities[name] { return entity.definition }
    if let characters = definition.externalCharacterReferences?.characters(named: name) {
      return .replacementText(Self.characterReferences(to: characters))
    }
    if definition.requiresDeclaredEntities(isStandalone: isStandalone) {
      throw error(.undeclaredEntity, at: start)
    }
    return nil
  }

  /// Replacement text that stands for `characters` literally, as a declaration such as
  /// `<!ENTITY LT "&#38;#60;">` gives: a character reference for each, so that `<` and `&`
  /// are text rather than markup.
  private static func characterReferences(to characters: String) -> String {
    characters.unicodeScalars.map { "&#x\(String($0.value, radix: 16));" }.joined()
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
