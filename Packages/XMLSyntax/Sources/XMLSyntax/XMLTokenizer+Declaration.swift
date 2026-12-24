extension XMLTokenizer {
  /// Reads the XML declaration after `<?xml` (https://www.w3.org/TR/xml/#NT-XMLDecl):
  /// `version`, then optionally `encoding`, then optionally `standalone`, in that order.
  mutating func readDeclaration() throws(XMLSyntaxError) -> XMLDeclaration {
    let pseudoAttributes = try readPseudoAttributes()
    var remaining = pseudoAttributes[...]
    guard let version = remaining.popFirst(), version.name == "version",
      Self.isVersionNumber(version.value)
    else { throw error(.invalidDeclaration, at: tokenStart) }
    var declaration = XMLDeclaration(version: version.value)
    if let encoding = remaining.first, encoding.name == "encoding" {
      guard Self.isEncodingName(encoding.value) else {
        throw error(.invalidDeclaration, at: tokenStart)
      }
      declaration.encoding = encoding.value
      remaining.removeFirst()
    }
    if let standalone = remaining.popFirst() {
      guard standalone.name == "standalone", ["yes", "no"].contains(standalone.value) else {
        throw error(.invalidDeclaration, at: tokenStart)
      }
      declaration.standalone = standalone.value == "yes"
    }
    guard remaining.isEmpty else { throw error(.invalidDeclaration, at: tokenStart) }
    return declaration
  }

  /// Reads the declaration's `S name Eq "value"` pairs up to `?>`.
  private mutating func readPseudoAttributes() throws(XMLSyntaxError) -> [XMLAttribute] {
    var pseudoAttributes: [XMLAttribute] = []
    while true {
      let hadWhitespace = scanner.skipWhitespace()
      if scanner.skip("?>") { return pseudoAttributes }
      if scanner.isAtEnd { throw error(.unexpectedEndOfFile) }
      guard hadWhitespace, pseudoAttributes.count < 3 else {
        throw error(.invalidDeclaration, at: tokenStart)
      }
      let name = try readName()
      scanner.skipWhitespace()
      guard scanner.skip("=") else { throw error(.invalidDeclaration, at: tokenStart) }
      scanner.skipWhitespace()
      pseudoAttributes.append(XMLAttribute(name: name, value: try readLiteral()))
    }
  }

  /// Reads a quoted value with no references.
  private mutating func readLiteral() throws(XMLSyntaxError) -> String {
    guard let quote = scanner.peek(), quote == "\"" || quote == "'" else {
      throw error(.invalidDeclaration, at: tokenStart)
    }
    scanner.advance()
    var value = ""
    while let scalar = scanner.peek(), scalar != quote, scalar != "<", scalar != "&" {
      value.unicodeScalars.append(try readCharacter())
      if value.utf8.count > limits.nameLength { throw error(.nameTooLong, at: tokenStart) }
    }
    guard scanner.skip(String(quote)) else { throw error(.invalidDeclaration, at: tokenStart) }
    return value
  }

  /// `VersionNum`: `1.` and one or more digits.
  static func isVersionNumber(_ value: String) -> Bool {
    guard value.hasPrefix("1.") else { return false }
    let digits = value.dropFirst(2)
    return !digits.isEmpty && digits.unicodeScalars.allSatisfy { ("0"..."9").contains($0) }
  }

  /// `EncName`: a Latin letter, then Latin letters, digits, `.`, `_`, and `-`.
  static func isEncodingName(_ value: String) -> Bool {
    let scalars = value.unicodeScalars
    guard let first = scalars.first, isLatinLetter(first) else { return false }
    return scalars.dropFirst().allSatisfy { scalar in
      isLatinLetter(scalar) || ("0"..."9").contains(scalar) || ".-_".unicodeScalars.contains(scalar)
    }
  }

  private static func isLatinLetter(_ scalar: Unicode.Scalar) -> Bool {
    ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar)
  }
}
