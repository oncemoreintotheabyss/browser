/// The CSS properties that apply to a paragraph as a whole when it is
/// broken into lines.
///
/// These are the containing block's values. CSS lets all but `direction`
/// differ from one inline box to the next: an ``InlineBox`` may set its
/// own, and text in no box takes these.
public struct ParagraphStyle: Sendable, Hashable {
  /// The paragraph's base direction: CSS `direction`. Nil takes the
  /// direction from the first strongly directional character, which is
  /// `unicode-bidi: plaintext`.
  public var direction: TextDirection?

  /// Whether lines wrap and trailing spaces hang.
  public var whiteSpace: WhiteSpace

  /// Whether a line may break inside a word.
  public var wordBreak: WordBreak

  /// What happens to a word wider than the line.
  public var overflowWrap: OverflowWrap

  /// How strict the line breaking rules are.
  public var lineBreak: LineBreak

  /// Creates a style. The defaults are CSS's initial values.
  public init(
    direction: TextDirection? = .leftToRight,
    whiteSpace: WhiteSpace = .normal,
    wordBreak: WordBreak = .normal,
    overflowWrap: OverflowWrap = .normal,
    lineBreak: LineBreak = .auto
  ) {
    self.direction = direction
    self.whiteSpace = whiteSpace
    self.wordBreak = wordBreak
    self.overflowWrap = overflowWrap
    self.lineBreak = lineBreak
  }
}
