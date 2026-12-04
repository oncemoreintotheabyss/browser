import JSLexer

/// Why a source text is not a Script or a Module. Every one is an ECMAScript `SyntaxError`.
public struct JSSyntaxError: Error, Sendable, Hashable {
  /// What is wrong, in English. For people; do not match on it.
  public var message: String

  /// The UTF-8 offset in the source where the error was found.
  public var utf8Offset: Int

  /// Whether the source may well be valid, but is nested too deeply for the parser's stack. An
  /// engine may want to report this as a `RangeError` instead.
  public var isResourceLimit: Bool

  /// Creates an error.
  public init(message: String, utf8Offset: Int, isResourceLimit: Bool = false) {
    self.message = message
    self.utf8Offset = utf8Offset
    self.isResourceLimit = isResourceLimit
  }

  /// The parser's form of an error the lexer found.
  init(lexicalError: JSLexicalError) {
    self.message = "Lexical error: \(lexicalError.kind.rawValue)"
    self.utf8Offset = lexicalError.position.utf8Offset
    self.isResourceLimit = false
  }
}
