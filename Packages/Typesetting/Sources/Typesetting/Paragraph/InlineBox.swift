/// An inline box around some of a paragraph's spans, such as a `<span>` or
/// `<a>`: what matters about it for line breaking is the room its margin,
/// border, and padding take at its two ends.
///
/// CSS 2 §9.4.2: "Horizontal margins, borders, and padding are respected
/// between these boxes", and when a box is split across lines they "have
/// no visual effect where the split occurs". So the start edge takes width
/// on the line where the box starts and the end edge on the line where it
/// ends. Which fragment on a line gets which edge follows CSS Writing
/// Modes 3 §2.4.5; see ``InlineBoxFragment``.
///
/// Boxes nest by their span ranges. Two boxes with the same range nest in
/// the order they are listed: list a parent before its children, as a
/// depth-first walk of the box tree finds them. An empty box (`<span
/// style="padding: 4px"></span>`) holds one span of empty text, which
/// gives it a place in the text.
public struct InlineBox: Sendable, Hashable {
  /// The indices, in ``Paragraph/spans``, of the spans in the box. Not
  /// empty.
  public var spans: Range<Int>

  /// The width of the margin, border, and padding at the box's start: its
  /// left side when ``direction`` is left-to-right.
  public var startEdge: Double

  /// The width of the padding, border, and margin at the box's end: its
  /// right side when ``direction`` is left-to-right.
  public var endEdge: Double

  /// The box's own `direction`, which says which side is its start. With
  /// `unicode-bidi: normal` it does not change how its text is ordered.
  public var direction: TextDirection

  /// The box's `white-space`, or nil to inherit its parent's (the
  /// enclosing box's, or the paragraph's). The text directly in the box is
  /// broken by it: a space by the box it is in, and the place between two
  /// characters by their nearest common ancestor, as CSS Text 3 §5.5 says.
  public var whiteSpace: WhiteSpace?

  /// The box's `word-break`, or nil to inherit. It applies to each
  /// character of the box's text.
  public var wordBreak: WordBreak?

  /// The box's `overflow-wrap`, or nil to inherit. It applies between two
  /// characters by their nearest common ancestor.
  public var overflowWrap: OverflowWrap?

  /// The box's `line-break`, or nil to inherit. `strict` applies to each
  /// character; `anywhere` between two characters by their nearest common
  /// ancestor.
  public var lineBreak: LineBreak?

  /// Creates an inline box. The line breaking properties inherit unless
  /// given.
  public init(
    spans: Range<Int>,
    startEdge: Double,
    endEdge: Double,
    direction: TextDirection = .leftToRight,
    whiteSpace: WhiteSpace? = nil,
    wordBreak: WordBreak? = nil,
    overflowWrap: OverflowWrap? = nil,
    lineBreak: LineBreak? = nil
  ) {
    self.spans = spans
    self.startEdge = startEdge
    self.endEdge = endEdge
    self.direction = direction
    self.whiteSpace = whiteSpace
    self.wordBreak = wordBreak
    self.overflowWrap = overflowWrap
    self.lineBreak = lineBreak
  }
}
