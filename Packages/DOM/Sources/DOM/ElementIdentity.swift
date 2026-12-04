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

  /// Whether `className` is one of the classes of the element `node`. This is
  /// what matching a class selector needs, and unlike ``classNames(of:)`` it
  /// allocates nothing. With `ignoringASCIICase`, which is how classes compare
  /// in a quirks mode document, A to Z match a to z.
  ///
  /// https://dom.spec.whatwg.org/#concept-class
  public func hasClass(
    _ className: String,
    of node: NodeID,
    ignoringASCIICase: Bool = false
  ) -> Bool {
    guard let payload = elementPayload(of: node), !className.isEmpty else { return false }
    let attributes = attributeSlots(ofElementAt: payload)
    let index = attributes.firstIndex {
      $0.localName == "class" && $0.namespace == nil && $0.prefix == nil
    }
    guard let index else { return false }
    return Self.tokens(
      of: attributes[index].value,
      contain: className,
      ignoringASCIICase: ignoringASCIICase
    )
  }

  /// Whether `token` is one of the ASCII-whitespace-separated tokens of `input`.
  /// Works on UTF-8 code units, which is sound because every separator, and
  /// every letter the case folding touches, is a single ASCII code unit.
  private static func tokens(
    of input: String,
    contain token: String,
    ignoringASCIICase: Bool
  ) -> Bool {
    func folded(_ byte: UInt8) -> UInt8 {
      ignoringASCIICase && byte >= 0x41 && byte <= 0x5A ? byte + 0x20 : byte
    }
    func isWhitespace(_ byte: UInt8) -> Bool {
      byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D || byte == 0x20
    }
    let bytes = input.utf8
    let wanted = token.utf8
    var index = bytes.startIndex
    while index != bytes.endIndex {
      if isWhitespace(bytes[index]) {
        index = bytes.index(after: index)
        continue
      }
      var wantedIndex = wanted.startIndex
      var matches = true
      while index != bytes.endIndex, !isWhitespace(bytes[index]) {
        let isSame =
          matches && wantedIndex != wanted.endIndex
          && folded(bytes[index]) == folded(wanted[wantedIndex])
        if isSame {
          wantedIndex = wanted.index(after: wantedIndex)
        } else {
          matches = false
        }
        index = bytes.index(after: index)
      }
      if matches, wantedIndex == wanted.endIndex { return true }
    }
    return false
  }

  /// The value of the attribute of `node` whose local name is `localName` and
  /// whose namespace and prefix are null.
  ///
  /// https://dom.spec.whatwg.org/#concept-named-attribute
  private func namedAttribute(_ localName: String, of node: NodeID) -> String? {
    guard let payload = elementPayload(of: node) else { return nil }
    let attribute = attributeSlots(ofElementAt: payload).first {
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
