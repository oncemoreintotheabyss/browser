/// A syntax error: the token that the grammar has no production for.
struct IDLSyntaxError: Error {
  var message: String
  var location: SourceLocation
}

/// The state of a parse: the tokens, the position in them, and the errors so far. Its extensions
/// hold one family of the grammar's productions each, as `parse<Production>` methods.
struct GrammarParser {
  private(set) var tokens: [Token]
  private(set) var position = 0
  var diagnostics: [IDLDiagnostic] = []

  init(tokens: [Token]) {
    self.tokens = tokens
  }

  var current: Token { tokens[position] }

  func peek(_ offset: Int) -> Token {
    tokens[min(position + offset, tokens.count - 1)]
  }

  var isAtEnd: Bool { current.kind == .endOfFile }

  /// Whether the current token is the terminal symbol `symbol`.
  func at(_ symbol: String) -> Bool { current.isSymbol(symbol) }

  @discardableResult
  mutating func advance() -> Token {
    let token = current
    if position < tokens.count - 1 {
      position += 1
    }
    return token
  }

  /// Consumes the terminal symbol `symbol` if it is the current token.
  mutating func consume(_ symbol: String) -> Bool {
    guard at(symbol) else { return false }
    advance()
    return true
  }

  @discardableResult
  mutating func expect(_ symbol: String) throws(IDLSyntaxError) -> Token {
    guard at(symbol) else { throw unexpected(expected: "'\(symbol)'") }
    return advance()
  }

  /// An `identifier` terminal, with the leading underscore that escapes it removed.
  /// https://webidl.spec.whatwg.org/#idl-names
  mutating func expectIdentifier() throws(IDLSyntaxError) -> String {
    guard current.kind == .identifier else { throw unexpected(expected: "an identifier") }
    return Self.identifierValue(advance().text)
  }

  static func identifierValue(_ text: String) -> String {
    text.hasPrefix("_") ? String(text.dropFirst()) : text
  }

  /// An error at the current token. At the end of the input, the error is placed at the last
  /// token, where the missing text belongs, rather than past any trailing comments.
  func unexpected(expected: String) -> IDLSyntaxError {
    guard isAtEnd else {
      return IDLSyntaxError(
        message: "Expected \(expected), found '\(current.text)'", location: current.location)
    }
    let location = position > 0 ? tokens[position - 1].location : current.location
    return IDLSyntaxError(
      message: "Expected \(expected), found the end of the input", location: location)
  }

  /// Moves to `index`, for skipping past a definition with a syntax error.
  mutating func move(to index: Int) {
    position = min(index, tokens.count - 1)
  }
}
