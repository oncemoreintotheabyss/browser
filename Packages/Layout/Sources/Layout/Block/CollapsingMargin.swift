/// A set of adjoining margins that collapse into one.
///
/// [CSS 2, section 8.3.1](https://drafts.csswg.org/css2/#collapsing-margins):
/// "When two or more margins collapse, the resulting margin width is the
/// maximum of the collapsing margins' widths. In the case of negative
/// margins, the maximum of the absolute values of the negative adjoining
/// margins is deducted from the maximum of the positive adjoining margins.
/// If there are no positive margins, the maximum of the absolute values of
/// the adjoining margins is deducted from zero."
///
/// So the set never needs its members, only the largest positive margin and
/// the largest absolute value among the negative ones.
struct CollapsingMargin: Hashable, Sendable {
  /// The largest positive margin in the set, or 0 when there is none.
  private(set) var positive = 0.0

  /// The largest absolute value among the negative margins in the set, or 0
  /// when there is none.
  private(set) var negative = 0.0

  /// The width of the collapsed margin.
  var resolved: Double { positive - negative }

  /// Creates an empty set, which resolves to 0.
  init() {}

  /// Creates a set holding one margin.
  init(_ margin: Double) {
    include(margin)
  }

  /// Adds one margin to the set.
  mutating func include(_ margin: Double) {
    positive = max(positive, margin)
    negative = max(negative, -margin)
  }

  /// Adds every margin of another set to this one: the two are adjoining.
  mutating func include(_ other: CollapsingMargin) {
    positive = max(positive, other.positive)
    negative = max(negative, other.negative)
  }
}
