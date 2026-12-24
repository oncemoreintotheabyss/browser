extension XMLTokenizer {
  /// Reads a document type declaration after `<!DOCTYPE`, with its internal subset
  /// (https://www.w3.org/TR/xml/#NT-doctypedecl). The external subset is never loaded.
  mutating func readDocumentType() throws(XMLSyntaxError) -> XMLDocumentType {
    try requireWhitespace()
    var documentType = XMLDocumentType(name: try readName())
    if scanner.skipWhitespace(), let identifier = try readExternalIdentifier() {
      documentType.publicIdentifier = identifier.publicIdentifier
      documentType.systemIdentifier = identifier.systemIdentifier
      definition.hasExternalSubset = true
      if let publicIdentifier = identifier.publicIdentifier,
        XMLHTMLPublicIdentifiers.all.contains(publicIdentifier)
      {
        definition.externalCharacterReferences = namedCharacterReferences
      }
      scanner.skipWhitespace()
    }
    if scanner.skip("[") {
      try readSubsetDeclarations(isInsideEntity: false)
      _ = scanner.skip("]")
      scanner.skipWhitespace()
    }
    try endDeclaration()
    return documentType
  }

  /// Reads markup declarations and the white space and parameter entity references between
  /// them (https://www.w3.org/TR/xml/#NT-intSubset): up to `]` in the document, or to the end
  /// of a parameter entity's replacement text.
  mutating func readSubsetDeclarations(isInsideEntity: Bool) throws(XMLSyntaxError) {
    while true {
      scanner.skipWhitespace()
      if isInsideEntity, scanner.isAtEnd { return }
      guard let scalar = scanner.peek() else { throw error(.unexpectedEndOfFile) }
      switch scalar {
      case "]" where !isInsideEntity: return
      case "%": try readParameterEntityReference()
      default: try readMarkupDeclaration()
      }
    }
  }

  private mutating func readMarkupDeclaration() throws(XMLSyntaxError) {
    let start = scanner.position
    if scanner.skip("<!ELEMENT") {
      try readElementDeclaration()
    } else if scanner.skip("<!ATTLIST") {
      try readAttributeListDeclaration()
    } else if scanner.skip("<!ENTITY") {
      try readEntityDeclaration()
    } else if scanner.skip("<!NOTATION") {
      try readNotationDeclaration()
    } else if scanner.skip("<!--") {
      _ = try readComment()
    } else if scanner.skip("<?") {
      guard case .processingInstruction(let target, _) = try readProcessingInstruction(),
        !target.contains(":")
      else { throw error(.invalidQualifiedName, at: start) }
    } else {
      throw error(.invalidMarkupDeclaration, at: start)
    }
  }

  /// Reads `<!NOTATION` S Name S (ExternalID | PublicID) S? `>`
  /// (https://www.w3.org/TR/xml/#NT-NotationDecl).
  private mutating func readNotationDeclaration() throws(XMLSyntaxError) {
    try requireWhitespace()
    try readNameWithoutColon()
    try requireWhitespace()
    guard try readExternalIdentifier(allowsPublicOnly: true) != nil else {
      throw error(.invalidMarkupDeclaration)
    }
    try endDeclaration()
  }

  /// Reads a name that Namespaces in XML says may hold no colon: an entity's, a notation's.
  @discardableResult
  mutating func readNameWithoutColon() throws(XMLSyntaxError) -> String {
    let start = scanner.position
    let name = try readName()
    if name.contains(":") { throw error(.invalidQualifiedName, at: start) }
    return name
  }

  /// Reads a name that must be a `QName`: an element type's, an attribute's.
  @discardableResult
  mutating func readQualifiedName() throws(XMLSyntaxError) -> String {
    let start = scanner.position
    let name = try readName()
    if XMLQualifiedName(name) == nil { throw error(.invalidQualifiedName, at: start) }
    return name
  }

  mutating func requireWhitespace() throws(XMLSyntaxError) {
    guard scanner.skipWhitespace() else { throw markupDeclarationError() }
  }

  /// Reads the optional white space and the `>` that end a declaration.
  mutating func endDeclaration() throws(XMLSyntaxError) {
    scanner.skipWhitespace()
    guard scanner.skip(">") else { throw markupDeclarationError() }
  }

  func markupDeclarationError() -> XMLSyntaxError {
    error(scanner.isAtEnd ? .unexpectedEndOfFile : .invalidMarkupDeclaration)
  }
}
