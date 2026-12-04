/// Extended attribute lists. The grammar accepts any balanced token sequence as an extended
/// attribute; this collects the tokens by the grammar, then sorts them into a syntax.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-ExtendedAttributeList
  /// and https://webidl.spec.whatwg.org/#prod-ExtendedAttributes
  mutating func parseExtendedAttributeList() throws(IDLSyntaxError) -> [IDLExtendedAttribute] {
    guard consume("[") else { return [] }
    var extendedAttributes = [try parseExtendedAttribute()]
    while consume(",") {
      extendedAttributes.append(try parseExtendedAttribute())
    }
    try expect("]")
    return extendedAttributes
  }

  /// https://webidl.spec.whatwg.org/#prod-ExtendedAttribute
  /// and https://webidl.spec.whatwg.org/#prod-ExtendedAttributeRest
  private mutating func parseExtendedAttribute() throws(IDLSyntaxError) -> IDLExtendedAttribute {
    let start = position
    repeat {
      if let closing = Self.closingBracket(of: current) {
        advance()
        try parseExtendedAttributeInner()
        try expect(closing)
      } else if isOther(current) {
        advance()
      } else {
        throw unexpected(expected: "an extended attribute")
      }
    } while !at(",") && !at("]")
    var classifier = ExtendedAttributeClassifier(tokens: Array(tokens[start..<position]))
    let (extendedAttribute, error) = classifier.classify()
    diagnostics += classifier.nestedDiagnostics
    if let error {
      // The grammar accepts the tokens, so this is not a syntax error that stops the definition.
      diagnostics.append(
        IDLDiagnostic(
          rule: "extended-attribute-syntax", message: error.message, location: error.location))
    }
    return extendedAttribute
  }

  /// https://webidl.spec.whatwg.org/#prod-ExtendedAttributeInner
  /// and https://webidl.spec.whatwg.org/#prod-OtherOrComma
  private mutating func parseExtendedAttributeInner() throws(IDLSyntaxError) {
    while true {
      if let closing = Self.closingBracket(of: current) {
        advance()
        try parseExtendedAttributeInner()
        try expect(closing)
      } else if isOther(current) || at(",") {
        advance()
      } else {
        return
      }
    }
  }

  /// https://webidl.spec.whatwg.org/#prod-Other: any terminal symbol but brackets and commas.
  private func isOther(_ token: Token) -> Bool {
    guard token.kind != .endOfFile else { return false }
    guard token.kind == .symbol else { return true }
    return !["(", ")", "[", "]", "{", "}", ","].contains(token.text)
  }

  private static func closingBracket(of token: Token) -> String? {
    guard token.kind == .symbol else { return nil }
    switch token.text {
    case "(": return ")"
    case "[": return "]"
    case "{": return "}"
    default: return nil
    }
  }
}
