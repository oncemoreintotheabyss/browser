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

  /// Creates an inline box.
  public init(
    spans: Range<Int>,
    startEdge: Double,
    endEdge: Double,
    direction: TextDirection = .leftToRight
  ) {
    self.spans = spans
    self.startEdge = startEdge
    self.endEdge = endEdge
    self.direction = direction
  }
}
