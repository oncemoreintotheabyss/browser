import CSSParser

// Qualified names: the `<wq-name>`, `<ns-prefix>`, and `<type-selector>`
// productions. No whitespace is allowed between their components, and
// whitespace is a token, so each is matched as adjacent values.

extension SelectorParser {
  /// What was written before a name: the `<ns-prefix>` production, or
  /// nothing.
  enum NamespacePrefix {
    /// `*|`.
    case any
    /// `|`.
    case none
    /// `prefix|`.
    case named(String)
    /// No prefix at all.
    case omitted
  }

  /// Whether the cursor is at a `<type-selector>`.
  static func startsWithTypeSelector(_ cursor: SelectorCursor) -> Bool {
    if isName(cursor.kind()) {
      return true
    }
    return cursor.isDelimiter("|") && isName(cursor.kind(at: 1))
  }

  /// Whether `kind` can be the name of a type selector: an identifier, or
  /// the `*` of the universal selector.
  private static func isName(_ kind: CSSToken.Kind?) -> Bool {
    switch kind {
    case .identifier, .delimiter("*"): true
    default: false
    }
  }

  /// Parses a `<type-selector>`. The cursor is at one.
  ///
  /// - Returns: `nil` when its namespace prefix is not declared.
  func parseTypeSelector(_ cursor: inout SelectorCursor) -> TypeSelector? {
    let prefix = Self.parseNamespacePrefix(&cursor, nameMayBeUniversal: true)
    guard let namespace = elementNamespace(for: prefix) else { return nil }
    if let name = cursor.consumeIdentifier() {
      return TypeSelector(namespace: namespace, localName: SelectorName(name))
    }
    // The universal selector's `*`.
    cursor.consume()
    return TypeSelector(namespace: namespace, localName: nil)
  }

  /// Consumes an `<ns-prefix>` when the cursor is at one that a name
  /// follows. In `[a|=b]` the `|` belongs to the matcher, and in `a|b` the
  /// `a` is a prefix, so this looks ahead to the name.
  static func parseNamespacePrefix(
    _ cursor: inout SelectorCursor,
    nameMayBeUniversal: Bool
  ) -> NamespacePrefix {
    func isName(at offset: Int) -> Bool {
      cursor.isIdentifier(at: offset) || (nameMayBeUniversal && cursor.isDelimiter("*", at: offset))
    }
    if cursor.isDelimiter("|"), isName(at: 1) {
      cursor.consume()
      return .none
    }
    guard cursor.isDelimiter("|", at: 1), isName(at: 2) else { return .omitted }
    if let prefix = cursor.consumeIdentifier() {
      cursor.consume()
      return .named(prefix)
    }
    guard cursor.isDelimiter("*") else { return .omitted }
    cursor.consume(count: 2)
    return .any
  }

  /// The namespace of a type or universal selector written with `prefix`
  /// (section 5.3).
  ///
  /// - Returns: `nil` when the prefix is not declared, which makes the
  ///   selector invalid.
  private func elementNamespace(for prefix: NamespacePrefix) -> SelectorNamespace? {
    switch prefix {
    case .any:
      // Without a default namespace, `*|name` and `name` mean the same.
      namespaces.defaultNamespace == nil ? .unprefixed(defaultNamespace: nil) : .any
    case .named(let name):
      namespaces.prefixes[name].map { .prefixed(prefix: name, namespace: $0) }
    case .none:
      SelectorNamespace.none
    case .omitted:
      .unprefixed(defaultNamespace: namespaces.defaultNamespace)
    }
  }

  /// The namespace of an attribute written with `prefix` (section 6.4).
  /// Default namespaces do not apply to attributes.
  ///
  /// - Returns: `nil` when the prefix is not declared.
  func attributeNamespace(for prefix: NamespacePrefix) -> SelectorNamespace? {
    switch prefix {
    case .any: .any
    case .named(let name): namespaces.prefixes[name].map { .prefixed(prefix: name, namespace: $0) }
    case .none, .omitted: SelectorNamespace.none
    }
  }
}
