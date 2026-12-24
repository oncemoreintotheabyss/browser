extension XMLTokenizer {
  /// Reads `<!ENTITY` S (`%` S)? Name S EntityDef S? `>`
  /// (https://www.w3.org/TR/xml/#NT-EntityDecl).
  mutating func readEntityDeclaration() throws(XMLSyntaxError) {
    try requireWhitespace()
    let isParameter = scanner.skip("%")
    if isParameter { try requireWhitespace() }
    let name = try readNameWithoutColon()
    try requireWhitespace()
    let definition: XMLEntityDeclaration.Definition
    if let quote = scanner.peek(), quote == "\"" || quote == "'" {
      definition = .replacementText(try readEntityValue())
    } else {
      definition = try readExternalEntityDefinition(isParameter: isParameter)
    }
    try endDeclaration()
    self.definition.declare(
      XMLEntityDeclaration(name: name, definition: definition), isParameter: isParameter)
  }

  /// Reads ExternalID, and for a general entity an optional S `NDATA` S Name.
  private mutating func readExternalEntityDefinition(
    isParameter: Bool
  ) throws(XMLSyntaxError) -> XMLEntityDeclaration.Definition {
    guard let identifier = try readExternalIdentifier(), let system = identifier.systemIdentifier
    else { throw markupDeclarationError() }
    var notation: String?
    let state = scanner
    if scanner.skipWhitespace(), scanner.skip("NDATA") {
      if isParameter { throw markupDeclarationError() }
      try requireWhitespace()
      notation = try readNameWithoutColon()
    } else {
      scanner = state
    }
    return .external(systemIdentifier: system, notation: notation)
  }

  /// Reads a quoted `EntityValue` and returns its replacement text: character references
  /// replaced, entity references kept (https://www.w3.org/TR/xml/#NT-EntityValue). In the
  /// internal subset a parameter entity reference may not appear in it.
  private mutating func readEntityValue() throws(XMLSyntaxError) -> String {
    let quote = try readOpeningQuote()
    var text = ""
    while let scalar = scanner.peek(), scalar != quote {
      switch scalar {
      case "%": throw error(.parameterEntityInMarkupDeclaration)
      case "&": text += try readUnexpandedReference()
      default: text.unicodeScalars.append(try readCharacter())
      }
      try checkLength(of: text, from: tokenStart)
    }
    guard scanner.skip(String(quote)) else { throw error(.unexpectedEndOfFile) }
    return text
  }

  /// Reads `%Name;` between declarations and includes what it stands for
  /// (https://www.w3.org/TR/xml/#NT-DeclSep). An internal entity's replacement text is read
  /// as declarations; an external one is never loaded, and neither it nor an undeclared one
  /// is an error unless the document says it is standalone, but after either no more entity
  /// or attribute-list declarations are processed.
  mutating func readParameterEntityReference() throws(XMLSyntaxError) {
    let start = scanner.position
    scanner.advance()
    let name = try readName()
    guard scanner.skip(";") else { throw markupDeclarationError() }
    definition.hasParameterEntityReferences = true
    switch definition.parameterEntities[name]?.definition {
    case .replacementText(let text):
      try expandParameterEntity(name, replacementText: text, at: start)
    case .external:
      definition.hasSkippedDeclarations = true
    case nil:
      if isStandalone { throw error(.undeclaredEntity, at: start) }
      definition.hasSkippedDeclarations = true
    }
  }

  /// Reads a parameter entity's replacement text as declarations. An error inside it is
  /// reported at the reference.
  private mutating func expandParameterEntity(
    _ name: String, replacementText: String, at start: XMLSourcePosition
  ) throws(XMLSyntaxError) {
    if parameterEntitiesBeingExpanded.contains(name) { throw error(.recursiveEntity, at: start) }
    if parameterEntitiesBeingExpanded.count >= limits.entityNesting {
      throw error(.entityNestingTooDeep, at: start)
    }
    entityExpansions += 1
    if entityExpansions > limits.entityExpansions {
      throw error(.tooManyEntityExpansions, at: start)
    }
    let outerScanner = scanner
    parameterEntitiesBeingExpanded.append(name)
    scanner = XMLScanner(replacementText)
    defer {
      scanner = outerScanner
      parameterEntitiesBeingExpanded.removeLast()
    }
    do throws(XMLSyntaxError) {
      try readSubsetDeclarations(isInsideEntity: true)
    } catch {
      throw XMLSyntaxError(code: error.code, position: start)
    }
  }
}
