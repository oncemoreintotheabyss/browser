import StyleOutput

/// The table properties, as CSS text.
enum TableSerialization {
  /// The value of one of them, or nil for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .borderCollapse: style.borderCollapse.rawValue
    case .borderSpacing: spacing(style.borderSpacing)
    case .captionSide: style.captionSide.rawValue
    case .emptyCells: style.emptyCells.rawValue
    case .tableLayout: style.tableLayout.rawValue
    default: nil
    }
  }

  /// The horizontal spacing, then the vertical when it differs.
  private static func spacing(_ value: BorderSpacing) -> String {
    let horizontal = ComputedValueSerialization.pixels(value.horizontal)
    let vertical = ComputedValueSerialization.pixels(value.vertical)
    return horizontal == vertical ? horizontal : horizontal + " " + vertical
  }
}
