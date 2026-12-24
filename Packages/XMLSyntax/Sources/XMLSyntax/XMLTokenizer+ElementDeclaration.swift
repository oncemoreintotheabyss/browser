extension XMLTokenizer {
  /// Reads `<!ELEMENT` S Name S contentspec S? `>`
  /// (https://www.w3.org/TR/xml/#NT-elementdecl). Content models are checked, not kept:
  /// nothing validates against them.
  mutating func readElementDeclaration() throws(XMLSyntaxError) {
    try requireWhitespace()
    try readQualifiedName()
    try requireWhitespace()
    if !scanner.skip("EMPTY"), !scanner.skip("ANY") {
      guard scanner.skip("(") else { throw markupDeclarationError() }
      scanner.skipWhitespace()
      if scanner.skip("#PCDATA") {
        try readMixedContent()
      } else {
        try readContentParticleGroup(depth: 1)
        skipOccurrence()
      }
    }
    try endDeclaration()
  }

  /// Reads the rest of `(#PCDATA (| Name)*)*` or `(#PCDATA)`
  /// (https://www.w3.org/TR/xml/#NT-Mixed).
  private mutating func readMixedContent() throws(XMLSyntaxError) {
    var hasNames = false
    while true {
      scanner.skipWhitespace()
      if scanner.skip(")") {
        if !scanner.skip("*"), hasNames { throw markupDeclarationError() }
        return
      }
      guard scanner.skip("|") else { throw markupDeclarationError() }
      scanner.skipWhitespace()
      try readQualifiedName()
      hasNames = true
    }
  }

  /// Reads a choice or sequence after its `(` (https://www.w3.org/TR/xml/#NT-children): its
  /// content particles, separated all by `|` or all by `,`, and its `)`.
  private mutating func readContentParticleGroup(depth: Int) throws(XMLSyntaxError) {
    if depth > limits.nestingDepth { throw error(.nestingTooDeep) }
    try readContentParticle(depth: depth)
    var separator: Unicode.Scalar?
    while true {
      scanner.skipWhitespace()
      if scanner.skip(")") { return }
      guard let next = scanner.peek(), next == "|" || next == ",",
        separator == nil || separator == next
      else { throw markupDeclarationError() }
      separator = next
      scanner.advance()
      scanner.skipWhitespace()
      try readContentParticle(depth: depth)
    }
  }

  /// Reads a name or a nested group, and its occurrence (https://www.w3.org/TR/xml/#NT-cp).
  private mutating func readContentParticle(depth: Int) throws(XMLSyntaxError) {
    if scanner.skip("(") {
      scanner.skipWhitespace()
      try readContentParticleGroup(depth: depth + 1)
    } else {
      try readQualifiedName()
    }
    skipOccurrence()
  }

  private mutating func skipOccurrence() {
    if scanner.peek() == "?" || scanner.peek() == "*" || scanner.peek() == "+" {
      scanner.advance()
    }
  }
}
