import StyleOutput

extension StyleComputer {
  /// `scrollbar-color` and `scrollbar-width` (CSS Scrollbars Styling 1),
  /// and `overscroll-behavior-x`, `overscroll-behavior-y`, and
  /// `overscroll-container-type` (CSS Overscroll Behavior 1). All compute
  /// as specified, colors as computed colors.
  func computeScroll(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.scrollbarColor, .list(let colors)):
      guard colors.count == 2, case .color(let thumb) = colors[0],
        case .color(let track) = colors[1]
      else { return }
      style.update(\.scrollbarColor, to: .colors(thumb: thumb, track: track))
    case (.scrollbarColor, .keyword("auto")):
      style.update(\.scrollbarColor, to: .auto)
    case (.scrollbarWidth, .keyword(let keyword)):
      if let width = ScrollbarWidth(rawValue: keyword) { style.update(\.scrollbarWidth, to: width) }
    case (.overscrollBehaviorX, .keyword(let keyword)):
      if let behavior = OverscrollBehavior(rawValue: keyword) {
        style.update(\.overscrollBehaviorX, to: behavior)
      }
    case (.overscrollBehaviorY, .keyword(let keyword)):
      if let behavior = OverscrollBehavior(rawValue: keyword) {
        style.update(\.overscrollBehaviorY, to: behavior)
      }
    case (.overscrollContainerType, .keyword(let keyword)):
      if let type = OverscrollContainerType(rawValue: keyword) {
        style.update(\.overscrollContainerType, to: type)
      }
    default:
      break
    }
  }
}
