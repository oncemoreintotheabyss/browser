extension XMLTokenizer {
  /// The attribute types written as one keyword, longest first so that `IDREFS` is not read
  /// as `ID` (https://www.w3.org/TR/xml/#NT-AttType).
  private static let keywordTypes = [
    "CDATA", "ENTITIES", "ENTITY", "IDREFS", "IDREF", "ID", "NMTOKENS", "NMTOKEN",
  ]

  /// Reads `<!ATTLIST` S Name AttDef* S? `>` (https://www.w3.org/TR/xml/#NT-AttlistDecl).
  /// Defaults are applied by #2852; here the declaration is checked.
  mutating func readAttributeListDeclaration() throws(XMLSyntaxError) {
    try requireWhitespace()
    try readQualifiedName()
    while true {
      let hadWhitespace = scanner.skipWhitespace()
      if scanner.skip(">") { return }
      guard hadWhitespace else { throw markupDeclarationError() }
      try readQualifiedName()
      try requireWhitespace()
      try readAttributeType()
      try requireWhitespace()
      try readDefaultDeclaration()
    }
  }

  private mutating func readAttributeType() throws(XMLSyntaxError) {
    for keyword in Self.keywordTypes where scanner.skip(keyword) { return }
    if scanner.skip("NOTATION") {
      try requireWhitespace()
      guard scanner.skip("(") else { throw markupDeclarationError() }
      try readEnumeration { tokenizer throws(XMLSyntaxError) in try tokenizer.readName() }
    } else if scanner.skip("(") {
      try readEnumeration { tokenizer throws(XMLSyntaxError) in try tokenizer.readNameToken() }
    } else {
      throw markupDeclarationError()
    }
  }

  /// Reads `S? item (S? | S? item)* S? )` after a `(`.
  private mutating func readEnumeration(
    _ readItem: (inout XMLTokenizer) throws(XMLSyntaxError) -> String
  ) throws(XMLSyntaxError) {
    scanner.skipWhitespace()
    _ = try readItem(&self)
    while true {
      scanner.skipWhitespace()
      if scanner.skip(")") { return }
      guard scanner.skip("|") else { throw markupDeclarationError() }
      scanner.skipWhitespace()
      _ = try readItem(&self)
    }
  }

  /// Reads `Nmtoken`: one or more name characters (https://www.w3.org/TR/xml/#NT-Nmtoken).
  mutating func readNameToken() throws(XMLSyntaxError) -> String {
    let start = scanner.position
    var token = ""
    while let scalar = scanner.peek(), XMLCharacterClasses.isName(scalar) {
      token.unicodeScalars.append(scalar)
      scanner.advance()
      if token.utf8.count > limits.nameLength { throw error(.nameTooLong, at: start) }
    }
    if token.isEmpty { throw error(.invalidName) }
    return token
  }

  /// Reads `#REQUIRED`, `#IMPLIED`, or an optionally `#FIXED` default value
  /// (https://www.w3.org/TR/xml/#NT-DefaultDecl).
  private mutating func readDefaultDeclaration() throws(XMLSyntaxError) {
    if scanner.skip("#REQUIRED") || scanner.skip("#IMPLIED") { return }
    if scanner.skip("#FIXED") { try requireWhitespace() }
    // The value is expanded and normalized as a start tag's is, which checks its references:
    // declared before it, not external, not recursive, and no `<` in what they stand for.
    _ = try readAttributeValue()
  }

  /// Reads a reference at `&` inside a declaration: a character reference becomes its
  /// character, and an entity reference stays as written, to be expanded where it is used.
  mutating func readUnexpandedReference() throws(XMLSyntaxError) -> String {
    let start = scanner.position
    scanner.advance()
    if scanner.skip("#") {
      return String(try readCharacterReference(from: start))
    }
    let name = try readName()
    guard scanner.skip(";") else { throw error(.undeclaredEntity, at: start) }
    return "&\(name);"
  }
}
