/// Reads a text one character at a time, normalizing line ends and keeping the position.
///
/// XML 1.0 section 2.11 turns CR LF and a lone CR into LF before anything else reads the
/// text, so the scanner hands out LF for both and counts them as one line break.
struct XMLScanner {
  private let scalars: [Unicode.Scalar]
  private var index = 0
  private(set) var position = XMLSourcePosition.start

  init(_ text: String) {
    scalars = Array(text.unicodeScalars)
  }

  var isAtEnd: Bool { index >= scalars.count }

  /// The next character, without reading it.
  func peek() -> Unicode.Scalar? {
    guard index < scalars.count else { return nil }
    let scalar = scalars[index]
    return scalar == "\r" ? "\n" : scalar
  }

  /// Whether the text continues with `literal`, which holds no CR.
  func hasPrefix(_ literal: String) -> Bool {
    var offset = index
    for scalar in literal.unicodeScalars {
      guard offset < scalars.count, scalars[offset] == scalar else { return false }
      offset += 1
    }
    return true
  }

  /// Reads the next character.
  @discardableResult
  mutating func advance() -> Unicode.Scalar? {
    guard index < scalars.count else { return nil }
    let scalar = scalars[index]
    index += 1
    position.offset += scalar.utf8.count
    guard scalar == "\r" || scalar == "\n" else {
      position.column += scalar.utf16.count
      return scalar
    }
    if scalar == "\r", index < scalars.count, scalars[index] == "\n" {
      index += 1
      position.offset += 1
    }
    position.line += 1
    position.column = 1
    return "\n"
  }

  /// Reads `literal` if the text continues with it.
  mutating func skip(_ literal: String) -> Bool {
    guard hasPrefix(literal) else { return false }
    for _ in literal.unicodeScalars { advance() }
    return true
  }

  /// Reads white space, and says whether there was any.
  @discardableResult
  mutating func skipWhitespace() -> Bool {
    var skipped = false
    while let scalar = peek(), XMLCharacterClasses.isWhitespace(scalar) {
      advance()
      skipped = true
    }
    return skipped
  }
}
