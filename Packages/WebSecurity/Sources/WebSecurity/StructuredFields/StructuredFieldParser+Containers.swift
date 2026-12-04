extension StructuredFieldParser {
  /// Parsing a list, section 4.2.1.
  mutating func parseList() -> StructuredField.List? {
    var members: [StructuredField.Member] = []
    while !isAtEnd {
      guard let member = parseItemOrInnerList() else { return nil }

      members.append(member)
      guard separatesMember() else { return nil }
    }
    return StructuredField.List(members)
  }

  /// Parsing a dictionary, section 4.2.2.
  mutating func parseDictionary() -> StructuredField.Dictionary? {
    var dictionary = StructuredField.Dictionary()
    while !isAtEnd {
      guard let key = parseKey() else { return nil }

      if consume(ASCII.equals) {
        guard let member = parseItemOrInnerList() else { return nil }

        dictionary.set(key, to: member)
      } else {
        guard let parameters = parseParameters() else { return nil }

        let item = StructuredField.Item(.boolean(true), parameters: parameters)
        dictionary.set(key, to: .item(item))
      }
      guard separatesMember() else { return nil }
    }
    return dictionary
  }

  /// The end of each pass of the loops of 4.2.1 and 4.2.2: optional whitespace, then the end of
  /// the input or a comma that is not the last thing in it.
  private mutating func separatesMember() -> Bool {
    discardOptionalWhitespace()
    if isAtEnd { return true }
    guard consume(ASCII.comma) else { return false }

    discardOptionalWhitespace()
    return !isAtEnd
  }

  /// Parsing an item or inner list, section 4.2.1.1.
  mutating func parseItemOrInnerList() -> StructuredField.Member? {
    if next == ASCII.leftParenthesis {
      return parseInnerList().map { .innerList($0) }
    }
    return parseItem().map { .item($0) }
  }

  /// Parsing an inner list, section 4.2.1.2.
  mutating func parseInnerList() -> StructuredField.InnerList? {
    guard consume(ASCII.leftParenthesis) else { return nil }

    var items: [StructuredField.Item] = []
    while !isAtEnd {
      discardSpaces()
      if consume(ASCII.rightParenthesis) {
        guard let parameters = parseParameters() else { return nil }

        return StructuredField.InnerList(items, parameters: parameters)
      }
      guard let item = parseItem() else { return nil }

      items.append(item)
      guard next == ASCII.space || next == ASCII.rightParenthesis else { return nil }
    }
    return nil
  }

  /// Parsing an item, section 4.2.3.
  mutating func parseItem() -> StructuredField.Item? {
    guard let value = parseBareItem(), let parameters = parseParameters() else { return nil }

    return StructuredField.Item(value, parameters: parameters)
  }

  /// Parsing parameters, section 4.2.3.2.
  mutating func parseParameters() -> StructuredField.Parameters? {
    var parameters = StructuredField.Parameters()
    while consume(ASCII.semicolon) {
      discardSpaces()
      guard let key = parseKey() else { return nil }

      var value = StructuredField.BareItem.boolean(true)
      if consume(ASCII.equals) {
        guard let parsed = parseBareItem() else { return nil }

        value = parsed
      }
      parameters.set(key, to: value)
    }
    return parameters
  }

  /// Parsing a key, section 4.2.3.3.
  mutating func parseKey() -> String? {
    guard let first = next, ASCII.isLowercaseAlpha(first) || first == ASCII.asterisk else {
      return nil
    }

    var key = ""
    while let byte = next, Self.isKeyCharacter(byte) {
      key.unicodeScalars.append(Unicode.Scalar(byte))
      position += 1
    }
    return key
  }

  static func isKeyCharacter(_ byte: UInt8) -> Bool {
    ASCII.isLowercaseAlpha(byte) || ASCII.isDigit(byte)
      || [ASCII.underscore, ASCII.hyphen, ASCII.fullStop, ASCII.asterisk].contains(byte)
  }
}
