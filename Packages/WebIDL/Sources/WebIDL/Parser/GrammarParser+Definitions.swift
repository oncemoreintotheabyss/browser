extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-Definitions
  mutating func parseDefinitions() -> [IDLDefinition] {
    var definitions: [IDLDefinition] = []
    while !isAtEnd {
      let start = position
      do throws(IDLSyntaxError) {
        let extendedAttributes = try parseExtendedAttributeList()
        definitions.append(try parseDefinition(extendedAttributes: extendedAttributes))
      } catch {
        diagnostics.append(
          IDLDiagnostic(rule: "syntax", message: error.message, location: error.location))
        skipDefinition(from: start)
      }
    }
    return definitions
  }

  /// https://webidl.spec.whatwg.org/#prod-Definition
  private mutating func parseDefinition(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLDefinition {
    if current.kind == .identifier {
      return .includes(try parseIncludesStatement(extendedAttributes: extendedAttributes))
    }
    guard current.kind == .symbol else { throw unexpected(expected: "a definition") }
    switch current.text {
    case "callback":
      return try parseCallbackRestOrInterface(extendedAttributes: extendedAttributes)
    case "dictionary":
      return .dictionary(try parseDictionary(extendedAttributes: extendedAttributes))
    case "enum":
      return .enumeration(try parseEnum(extendedAttributes: extendedAttributes))
    case "interface":
      return try parseInterfaceOrMixin(extendedAttributes: extendedAttributes)
    case "namespace":
      return .namespace(
        try parseNamespace(isPartial: false, extendedAttributes: extendedAttributes))
    case "partial":
      return try parsePartial(extendedAttributes: extendedAttributes)
    case "typedef":
      return .typedef(try parseTypedef(extendedAttributes: extendedAttributes))
    default:
      throw unexpected(expected: "a definition")
    }
  }

  /// Skips from the start of a definition with a syntax error to past the `;` that ends it: the
  /// first one outside brackets.
  private mutating func skipDefinition(from start: Int) {
    var depth = 0
    var index = start
    while index < tokens.count - 1 {
      let token = tokens[index]
      index += 1
      if token.isSymbol("{") || token.isSymbol("(") || token.isSymbol("[") {
        depth += 1
      } else if token.isSymbol("}") || token.isSymbol(")") || token.isSymbol("]") {
        depth = max(0, depth - 1)
      } else if token.isSymbol(";") && depth == 0 {
        break
      }
    }
    move(to: max(index, start + 1))
  }
}
