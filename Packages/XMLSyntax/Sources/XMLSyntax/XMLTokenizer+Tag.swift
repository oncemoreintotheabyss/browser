extension XMLTokenizer {
  /// Reads a start tag or empty-element tag after `<` (https://www.w3.org/TR/xml/#NT-STag),
  /// with what the internal subset declares for its element applied.
  mutating func readStartTag() throws(XMLSyntaxError) -> XMLStartTag {
    let tag = try readStartTagAsWritten()
    guard let declarations = definition.attributeDeclarations[tag.name] else { return tag }
    return Self.applying(declarations, to: tag)
  }

  /// The tag with values of attributes declared other than `CDATA` normalized further, and
  /// the declared defaults of attributes it does not give added
  /// (https://www.w3.org/TR/xml/#sec-attr-defaults).
  static func applying(
    _ declarations: [XMLAttributeDeclaration], to tag: XMLStartTag
  ) -> XMLStartTag {
    var tag = tag
    for index in tag.attributes.indices {
      let name = tag.attributes[index].name
      if let declaration = declarations.first(where: { $0.name == name }), !declaration.isCDATA {
        tag.attributes[index].value = collapsingSpaces(tag.attributes[index].value)
      }
    }
    for declaration in declarations
    where !tag.attributes.contains(where: { $0.name == declaration.name }) {
      guard let value = declaration.defaultValue else { continue }
      tag.attributes.append(XMLAttribute(name: declaration.name, value: value))
    }
    return tag
  }

  private mutating func readStartTagAsWritten() throws(XMLSyntaxError) -> XMLStartTag {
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
      try appendAttributeCharacter(scalar, to: &value)
      try checkLength(of: value, from: start)
    }
    guard scanner.skip(String(quote)) else { throw error(.unexpectedEndOfFile) }
    return value
  }
}
