extension StructuredField.List {
  /// Parses a field value as a list (RFC 9651 section 4.2). Several field lines are combined
  /// first, joined by a comma and a space. Nil when parsing fails, and the field is then ignored.
  public init?(parsing fieldValue: String) {
    guard var parser = StructuredFieldParser(fieldValue),
      let list = parser.parseField({ $0.parseList() })
    else { return nil }

    self = list
  }
}

extension StructuredField.Dictionary {
  /// Parses a field value as a dictionary (RFC 9651 section 4.2).
  public init?(parsing fieldValue: String) {
    guard var parser = StructuredFieldParser(fieldValue),
      let dictionary = parser.parseField({ $0.parseDictionary() })
    else { return nil }

    self = dictionary
  }
}

extension StructuredField.Item {
  /// Parses a field value as an item (RFC 9651 section 4.2).
  public init?(parsing fieldValue: String) {
    guard var parser = StructuredFieldParser(fieldValue),
      let item = parser.parseField({ $0.parseItem() })
    else { return nil }

    self = item
  }
}
