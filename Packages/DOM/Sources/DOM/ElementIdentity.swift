extension DOMTree {
  /// The ID of the element `node`: the value of its `id` attribute, when it has
  /// one that is not empty. Nil otherwise, and when `node` is not an element.
  ///
  /// https://dom.spec.whatwg.org/#concept-id
  public func id(of node: NodeID) -> String? {
    guard let value = namedAttribute("id", of: node), !value.isEmpty else { return nil }
    return value
  }

  /// The classes of the element `node`: the distinct tokens of its `class`
  /// attribute, split on ASCII whitespace, in order. Empty when it has none and
  /// when `node` is not an element.
  ///
  /// https://dom.spec.whatwg.org/#concept-class
  public func classNames(of node: NodeID) -> [String] {
    guard let value = namedAttribute("class", of: node) else { return [] }
    return Self.parseOrderedSet(value)
  }

  /// The value of the attribute of `node` whose local name is `localName` and
  /// whose namespace and prefix are null.
  ///
  /// https://dom.spec.whatwg.org/#concept-named-attribute
  private func namedAttribute(_ localName: String, of node: NodeID) -> String? {
    guard let payload = elementPayload(of: node) else { return nil }
    let attribute = elements[payload].attributes.first {
      $0.localName == localName && $0.namespace == nil && $0.prefix == nil
    }
    return attribute?.value
  }

  /// The ordered set parser: the distinct tokens of `input`, split on ASCII
  /// whitespace, in the order they first appear.
  ///
  /// https://dom.spec.whatwg.org/#concept-ordered-set-parser
  static func parseOrderedSet(_ input: String) -> [String] {
    var tokens: [String] = []
    for token in input.unicodeScalars.split(whereSeparator: NameValidation.isASCIIWhitespace) {
      let token = String(token)
      if !tokens.contains(token) { tokens.append(token) }
    }
    return tokens
  }
}
