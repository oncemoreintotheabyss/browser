/// An external identifier's literals (https://www.w3.org/TR/xml/#NT-ExternalID).
struct XMLExternalIdentifier {
  var publicIdentifier: String?
  var systemIdentifier: String?
}

extension XMLTokenizer {
  /// Reads `SYSTEM` S SystemLiteral, or `PUBLIC` S PubidLiteral S SystemLiteral; `nil` when
  /// neither keyword comes next. A notation may give a public identifier alone.
  mutating func readExternalIdentifier(
    allowsPublicOnly: Bool = false
  ) throws(XMLSyntaxError) -> XMLExternalIdentifier? {
    if scanner.skip("SYSTEM") {
      try requireWhitespace()
      return XMLExternalIdentifier(systemIdentifier: try readSystemLiteral())
    }
    guard scanner.skip("PUBLIC") else { return nil }
    try requireWhitespace()
    var identifier = XMLExternalIdentifier(publicIdentifier: try readPublicIdentifierLiteral())
    let hadWhitespace = scanner.skipWhitespace()
    let isQuoteNext = scanner.peek() == "\"" || scanner.peek() == "'"
    if allowsPublicOnly, !isQuoteNext { return identifier }
    guard hadWhitespace else { throw markupDeclarationError() }
    identifier.systemIdentifier = try readSystemLiteral()
    return identifier
  }

  /// Reads a quoted system identifier (https://www.w3.org/TR/xml/#NT-SystemLiteral).
  mutating func readSystemLiteral() throws(XMLSyntaxError) -> String {
    let quote = try readOpeningQuote()
    var literal = ""
    while scanner.peek() != quote {
      literal.unicodeScalars.append(try readCharacter())
      try checkLength(of: literal, from: tokenStart)
    }
    scanner.advance()
    return literal
  }

  /// Reads a quoted public identifier, whose characters are limited to `PubidChar`
  /// (https://www.w3.org/TR/xml/#NT-PubidLiteral).
  private mutating func readPublicIdentifierLiteral() throws(XMLSyntaxError) -> String {
    let quote = try readOpeningQuote()
    var literal = ""
    while scanner.peek() != quote {
      let position = scanner.position
      let scalar = try readCharacter()
      guard Self.isPublicIdentifierCharacter(scalar) else {
        throw error(.invalidMarkupDeclaration, at: position)
      }
      literal.unicodeScalars.append(scalar)
      try checkLength(of: literal, from: tokenStart)
    }
    scanner.advance()
    return literal
  }

  /// Reads `"` or `'`, and returns it.
  mutating func readOpeningQuote() throws(XMLSyntaxError) -> Unicode.Scalar {
    guard let quote = scanner.peek(), quote == "\"" || quote == "'" else {
      throw markupDeclarationError()
    }
    scanner.advance()
    return quote
  }

  private static func isPublicIdentifierCharacter(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case " ", "\n", "a"..."z", "A"..."Z", "0"..."9": true
    default: "-'()+,./:=?;!*#@$_%".unicodeScalars.contains(scalar)
    }
  }
}
