import DisplayList

/// One line box of an inline formatting context.
///
/// [CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
/// "The rectangular area that contains the boxes that form a line is called a
/// line box." A line box spans the content box of its block container from
/// side to side; its height is that of the line
/// ([section 10.8](https://drafts.csswg.org/css2/#line-height)).
public struct LineFragment: Sendable, Hashable, Codable {
  /// The line box, relative to the top-left corner of the block container's
  /// border box.
  public var rectangle: Rectangle

  /// The distance from the top of the line box down to its baseline: where
  /// the baseline of text that is not raised or lowered sits.
  public var baseline: Double

  /// The text and inline-level boxes on the line, left to right, each
  /// relative to the top-left corner of the line box.
  public var children: [Fragment]

  /// What `text-overflow` hides of the line, or nil when it hides nothing.
  public var truncation: LineTruncation?

  /// The ellipsis after the children of the last line that shows in a
  /// line-clamp container, relative to the line box, or nil on every other
  /// line. Its `node` is the block container the line is in, whose style it
  /// has.
  public var ellipsis: TextFragment?

  /// True for a line after the clamp point of a line-clamp container: see
  /// ``Fragment/isSuppressed``. Nil for every other line.
  public var isSuppressed: Bool?

  /// Creates a line fragment.
  public init(
    rectangle: Rectangle,
    baseline: Double,
    children: [Fragment] = [],
    truncation: LineTruncation? = nil
  ) {
    self.rectangle = rectangle
    self.baseline = baseline
    self.children = children
    self.truncation = truncation
  }
}
