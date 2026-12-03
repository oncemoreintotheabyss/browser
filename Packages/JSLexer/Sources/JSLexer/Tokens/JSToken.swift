/// One token of ECMAScript source text: a `CommonToken`, a `RightBracePunctuator`, a `DivPunctuator`,
/// a `RegularExpressionLiteral`, a `TemplateSubstitutionTail`, or the end of the input.
///
/// White space, line terminators, and comments never become tokens. What the syntactic grammar needs to
/// know about them is carried by `isPrecededByLineTerminator`.
public struct JSToken: Sendable, Equatable {
  /// What the token is, with its decoded value.
  public var kind: JSTokenKind

  /// Where the token's first code point is.
  public var start: JSSourcePosition

  /// The UTF-8 offset just past the token's last code point.
  public var endOffset: Int

  /// Whether a `LineTerminator` appears between the previous token and this one, either on its own or
  /// inside a multi-line comment. Automatic semicolon insertion and the `[no LineTerminator here]`
  /// restrictions of the syntactic grammar are decided by this flag.
  public var isPrecededByLineTerminator: Bool

  public init(
    kind: JSTokenKind, start: JSSourcePosition, endOffset: Int, isPrecededByLineTerminator: Bool
  ) {
    self.kind = kind
    self.start = start
    self.endOffset = endOffset
    self.isPrecededByLineTerminator = isPrecededByLineTerminator
  }

  /// The token's extent in the source, as UTF-8 offsets.
  public var utf8Range: Range<Int> { start.utf8Offset..<endOffset }
}
