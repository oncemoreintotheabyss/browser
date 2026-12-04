/// CharacterClassEscape (22.2.1), with the early errors of `\p{...}` and `\P{...}` (22.2.1.1).
extension JSRegExpParser {
  /// A CharacterClassEscape after the `\`, or nil, reading nothing, if none is next.
  mutating func parseCharacterClassEscape() throws(JSRegExpSyntaxError) -> JSRegExpClassEscape? {
    let escape: JSRegExpClassEscape
    switch peekASCII() {
    case "d": escape = .digit
    case "D": escape = .notDigit
    case "s": escape = .whiteSpace
    case "S": escape = .notWhiteSpace
    case "w": escape = .word
    case "W": escape = .notWord
    case "p" where isUnicodeMode: return try parsePropertyEscape(isNegated: false)
    case "P" where isUnicodeMode: return try parsePropertyEscape(isNegated: true)
    default: return nil
    }
    position += 1
    return escape
  }

  /// `p{` UnicodePropertyValueExpression `}` or its `P` form, at the `p` or `P`.
  private mutating func parsePropertyEscape(isNegated: Bool) throws(JSRegExpSyntaxError)
    -> JSRegExpClassEscape
  {
    let start = position - 1
    position += 1
    guard consume("{") else { throw error("Invalid property name", at: start) }
    var name = ""
    var value: String?
    while let character = peekASCII(), isPropertyCharacter(character) {
      name.unicodeScalars.append(character)
      position += 1
    }
    if consume("=") {
      value = ""
      while let character = peekASCII(), isPropertyCharacter(character) {
        value?.unicodeScalars.append(character)
        position += 1
      }
    }
    guard consume("}") else { throw error("Invalid property name", at: start) }
    let property = try resolveProperty(name: name, value: value, at: start)
    if case .ofStrings = property, isNegated {
      throw error("A property of strings cannot be negated", at: start)
    }
    return isNegated ? .notProperty(property) : .property(property)
  }

  /// UnicodePropertyValueCharacter: an ASCII letter, a digit, or `_`. A UnicodePropertyName may
  /// not have digits, but no name or value in the tables has a digit where a name cannot, so the
  /// lookup checks that.
  private func isPropertyCharacter(_ character: Unicode.Scalar) -> Bool {
    ("0"..."9").contains(character) || ("a"..."z").contains(character)
      || ("A"..."Z").contains(character) || character == "_"
  }

  /// The early errors of UnicodePropertyValueExpression: the name and value must be in the
  /// tables, and a property of strings needs [UnicodeSetsMode].
  private func resolveProperty(
    name: String, value: String?, at start: Int
  ) throws(JSRegExpSyntaxError) -> JSRegExpProperty {
    let aliases = PropertyValueAliases.shared
    if let value {
      let canonical: JSRegExpProperty? =
        switch name {
        case "General_Category", "gc": aliases.generalCategory[value].map { .generalCategory($0) }
        case "Script", "sc": aliases.script[value].map { .script($0) }
        case "Script_Extensions", "scx": aliases.script[value].map { .scriptExtensions($0) }
        default: nil
        }
      guard let canonical else { throw error("Invalid property name", at: start) }
      return canonical
    }
    if let category = aliases.generalCategory[name] { return .generalCategory(category) }
    if let binary = BinaryPropertyNames.binary[name] { return .binary(binary) }
    if isUnicodeSetsMode && BinaryPropertyNames.ofStrings.contains(name) {
      return .ofStrings(name)
    }
    throw error("Invalid property name", at: start)
  }
}
