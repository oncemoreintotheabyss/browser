/// A `RegularExpressionLiteral`.
///
/// The lexer only finds where the literal ends. Whether the body is a valid `Pattern` and the flags are
/// valid is an early error for the parser and the regular expression compiler to report.
public struct JSRegularExpressionLiteral: Sendable, Hashable {
  /// The `RegularExpressionBody`: the source text between the two `/`, exactly as written, as UTF-16
  /// code units, which may hold lone surrogates.
  public var body: [UInt16]

  /// The `RegularExpressionFlags`: the source text after the closing `/`, exactly as written.
  public var flags: String

  public init(body: [UInt16], flags: String) {
    self.body = body
    self.flags = flags
  }
}
