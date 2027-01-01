import StyleOutput

/// What one cell, or a `col`, asks of the columns it is in
/// ([CSS Tables 3, "Computing cell measures"](https://drafts.csswg.org/css-tables-3/#computing-cell-measures)).
/// Widths are of the border box.
struct TableMeasure {
  /// The outer min-content width. A cell's `width` does not add to it, so a
  /// table too narrow for its cells' widths takes from them.
  var minimum: Double

  /// The outer max-content width, `width` taking the place of the contents'.
  var maximum: Double

  /// Whether `width` is given and is not a percentage.
  var isConstrained: Bool

  /// The percentage of the table's width asked for, or 0.
  var percentage: Double

  /// Of a cell whose contents are as wide as `contents`.
  init(cell style: ComputedStyle, contents: IntrinsicSizes) {
    let edges = BoxEdges(style: style, containingBlockWidth: 0).horizontal
    self.init(style: style, contents: contents, edges: edges)
  }

  /// Of a `col` or `colgroup`, which has no contents, padding, or border, and
  /// whose width is the whole column's.
  init(column style: ComputedStyle) {
    self.init(style: style, contents: .zero, edges: 0)
  }

  private init(style: ComputedStyle, contents: IntrinsicSizes, edges: Double) {
    func contentWidth(_ size: PreferredSize) -> Double? {
      switch size {
      case .lengthPercentage(let value) where !value.hasPercentage:
        let width = value.resolved(against: 0)
        return max(0, style.boxSizing == .borderBox ? width - edges : width)
      case .maxContent: return contents.maximum
      case .minContent: return contents.minimum
      case .auto, .fitContent, .lengthPercentage, .stretch: return nil
      }
    }
    let width = contentWidth(style.width)
    let limit = contentWidth(PreferredSize(style.maxWidth)) ?? .infinity
    let content = max(contents.minimum, contentWidth(style.minWidth) ?? 0)
    minimum = content + edges
    maximum = max(content, min(limit, width ?? contents.maximum)) + edges
    isConstrained = width != nil
    percentage = Self.percentage(style)
  }

  /// "min(percentage width, percentage max-width)", where a value that is
  /// not a percentage counts as 0 for `width` and as no limit for
  /// `max-width`.
  private static func percentage(_ style: ComputedStyle) -> Double {
    guard let width = percentage(style.width.lengthPercentage) else { return 0 }
    return min(width, percentage(style.maxWidth.lengthPercentage) ?? .infinity)
  }

  /// The percentage a value is, or nil for a length or a mix of the two, which
  /// counts as `auto`.
  private static func percentage(_ value: LengthPercentage?) -> Double? {
    switch value {
    case .percentage(let percent), .calculation(pixels: 0, let percent): percent
    case .calculation, .expression, .length, nil: nil
    }
  }
}
