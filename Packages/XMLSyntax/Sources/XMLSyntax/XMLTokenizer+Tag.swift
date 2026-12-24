extension XMLTokenizer {
  /// Reads a start tag or empty-element tag after `<` (https://www.w3.org/TR/xml/#NT-STag).
  mutating func readStartTag() throws(XMLSyntaxError) -> XMLStartTag {
    var tag = XMLStartTag(name: try readName())
    var names: Set<String> = []
    while true {
      let hadWhitespace = scanner.skipWhitespace()
      if scanner.skip("/>") {
        tag.isEmpty = true
        return tag
      }
      if scanner.skip(">") { return tag }
      if scanner.isAtEnd { throw error(.unexpectedEndOfFile) }
      guard hadWhitespace else { throw error(.missingWhitespace) }
      let start = scanner.position
      let attribute = try readAttribute()
      guard names.insert(attribute.name).inserted else {
        throw error(.duplicateAttribute, at: start)
      }
      tag.attributes.append(attribute)
      if tag.attributes.count > limits.attributesPerElement {
        throw error(.tooManyAttributes, at: start)
      }
    }
  }

  /// Reads an end tag's name and its `>`, after `</` (https://www.w3.org/TR/xml/#NT-ETag).
  mutating func readEndTag() throws(XMLSyntaxError) -> String {
    let name = try readName()
    scanner.skipWhitespace()
    guard scanner.skip(">") else {
      throw error(scanner.isAtEnd ? .unexpectedEndOfFile : .invalidMarkup)
    }
    return name
  }

  /// Reads `Name Eq AttValue` (https://www.w3.org/TR/xml/#NT-Attribute).
  mutating func readAttribute() throws(XMLSyntaxError) -> XMLAttribute {
    let name = try readName()
    scanner.skipWhitespace()
    guard scanner.skip("=") else { throw error(.invalidAttribute) }
    scanner.skipWhitespace()
    return XMLAttribute(name: name, value: try readAttributeValue())
  }

  /// Reads a quoted attribute value, normalizing it as section 3.3.3 says for an attribute
  /// with no declaration: references replaced, and literal white space turned into spaces.
  mutating func readAttributeValue() throws(XMLSyntaxError) -> String {
    let start = scanner.position
    guard let quote = scanner.peek(), quote == "\"" || quote == "'" else {
      throw error(.invalidAttribute)
    }
    scanner.advance()
    var value = ""
    while let scalar = scanner.peek(), scalar != quote {
      switch scalar {
      case "<": throw error(.invalidAttribute)
      case "&": try readReference(into: &value)
      default:
        let character = try readCharacter()
        value.unicodeScalars.append(XMLCharacterClasses.isWhitespace(character) ? " " : character)
      }
      try checkLength(of: value, from: start)
    }
    guard scanner.skip(String(quote)) else { throw error(.unexpectedEndOfFile) }
    return value
  }
}
