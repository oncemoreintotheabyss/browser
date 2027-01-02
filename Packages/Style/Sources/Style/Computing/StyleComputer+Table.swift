import StyleOutput

extension StyleComputer {
  /// The table properties (CSS Tables 3): keywords as specified, and
  /// `border-spacing` two absolute lengths, the vertical one the horizontal
  /// one's when left out.
  func computeTable(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.borderCollapse, .keyword(let keyword)):
      if let value = BorderCollapse(rawValue: keyword) {
        style.update(\.borderCollapse, to: value)
      }
    case (.borderSpacing, .list(let parts)):
      let context = lengths(of: style)
      let pixels = parts.compactMap { part -> Double? in
        guard case .length(let length) = part else { return nil }
        // A math function may come out negative, and is clamped to the range.
        return max(0, context.pixels(length))
      }
      guard let horizontal = pixels.first, let vertical = pixels.last else { return }
      style.update(
        \.borderSpacing, to: BorderSpacing(horizontal: horizontal, vertical: vertical))
    case (.captionSide, .keyword(let keyword)):
      if let value = CaptionSide(rawValue: keyword) { style.update(\.captionSide, to: value) }
    case (.emptyCells, .keyword(let keyword)):
      if let value = EmptyCells(rawValue: keyword) { style.update(\.emptyCells, to: value) }
    case (.tableLayout, .keyword(let keyword)):
      if let value = TableLayoutMode(rawValue: keyword) { style.update(\.tableLayout, to: value) }
    default:
      break
    }
  }
}
