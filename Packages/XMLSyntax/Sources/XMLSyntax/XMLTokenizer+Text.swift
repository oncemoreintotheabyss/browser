extension XMLTokenizer {
  /// Reads character data up to the next `<` (https://www.w3.org/TR/xml/#NT-CharData),
  /// carrying on through the replacement text of entities it refers to and out of them.
  /// Returns `nil` when that came to no text, as with an empty entity.
  mutating func readText() throws(XMLSyntaxError) -> XMLToken? {
    var text = ""
    while true {
      if scanner.isAtEnd, !entityFrames.isEmpty {
        try leaveEntity()
        continue
      }
      guard let scalar = scanner.peek(), scalar != "<" else { break }
      if scalar == "&" {
        guard isInsideRootElement else { throw error(.contentOutsideRootElement) }
        try readContentReference(into: &text)
      } else {
        if scanner.hasPrefix("]]>") { throw error(.cdataSectionEndInText) }
        text.unicodeScalars.append(try readCharacter())
      }
      try checkLength(of: text, from: tokenStart)
    }
    return text.isEmpty ? nil : .text(text)
  }

  /// Reads a CDATA section's text, after `<![CDATA[` (https://www.w3.org/TR/xml/#NT-CDSect).
  mutating func readCDATASection() throws(XMLSyntaxError) -> String {
    var text = ""
    while !scanner.skip("]]>") {
      text.unicodeScalars.append(try readCharacter())
      try checkLength(of: text, from: tokenStart)
    }
    return text
  }

  /// Reads a comment's text, after `<!--` (https://www.w3.org/TR/xml/#NT-Comment). It may not
  /// hold `--`, nor end with `-`.
  mutating func readComment() throws(XMLSyntaxError) -> String {
    var text = ""
    while !scanner.hasPrefix("--") {
      text.unicodeScalars.append(try readCharacter())
      try checkLength(of: text, from: tokenStart)
    }
    let position = scanner.position
    guard scanner.skip("-->"), text.unicodeScalars.last != "-" else {
      throw error(.invalidComment, at: position)
    }
    return text
  }

  /// Reads a processing instruction, after `<?` (https://www.w3.org/TR/xml/#NT-PI).
  mutating func readProcessingInstruction() throws(XMLSyntaxError) -> XMLToken {
    let target = try readName()
    if target.lowercased() == "xml" {
      throw error(.reservedProcessingInstructionTarget, at: tokenStart)
    }
    if scanner.skip("?>") { return .processingInstruction(target: target, data: "") }
    guard scanner.skipWhitespace() else { throw error(.invalidMarkup) }
    var data = ""
    while !scanner.skip("?>") {
      data.unicodeScalars.append(try readCharacter())
      try checkLength(of: data, from: tokenStart)
    }
    return .processingInstruction(target: target, data: data)
  }
}
