import CSSParser

/// A position in a list of component values, for matching the selector
/// grammar against them one value at a time.
struct SelectorCursor {
  /// The component values not consumed yet.
  private(set) var remaining: ArraySlice<CSSComponentValue>

  init(_ values: ArraySlice<CSSComponentValue>) {
    remaining = values
  }

  var isAtEnd: Bool { remaining.isEmpty }

  /// The next component value, without consuming it.
  var next: CSSComponentValue? { remaining.first }

  /// The kind of the token `offset` values ahead, or `nil` when there is no
  /// value there or it is a function or a block.
  func kind(at offset: Int = 0) -> CSSToken.Kind? {
    let index = remaining.startIndex + offset
    return index < remaining.endIndex ? remaining[index].tokenKind : nil
  }

  /// Whether the token `offset` values ahead is the delimiter `scalar`.
  func isDelimiter(_ scalar: Unicode.Scalar, at offset: Int = 0) -> Bool {
    kind(at: offset) == .delimiter(scalar)
  }

  /// Whether the token `offset` values ahead is an identifier.
  func isIdentifier(at offset: Int = 0) -> Bool {
    if case .identifier = kind(at: offset) { true } else { false }
  }

  mutating func consume(count: Int = 1) {
    remaining.removeFirst(count)
  }

  /// Consumes the next value when it is an identifier.
  ///
  /// - Returns: The identifier's name, or `nil` when the next value is
  ///   something else, which is then left where it is.
  mutating func consumeIdentifier() -> String? {
    guard case .identifier(let name) = kind() else { return nil }
    consume()
    return name
  }

  /// Consumes whitespace tokens.
  ///
  /// - Returns: Whether there were any.
  @discardableResult
  mutating func skipWhitespace() -> Bool {
    var skipped = false
    while kind() == .whitespace {
      consume()
      skipped = true
    }
    return skipped
  }
}
