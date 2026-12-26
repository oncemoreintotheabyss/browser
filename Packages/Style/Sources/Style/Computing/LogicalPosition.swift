import StyleOutput

/// A `<position>`'s logical offsets (`x-start`, `x-end`, `y-start`,
/// `y-end`; CSS Values 5, section 9.1, tentative) as physical ones: the
/// start of the x axis is its left edge unless the element's writing mode
/// and direction put it on the right, and the start of the y axis its top
/// edge unless they put it at the bottom.
enum LogicalPosition {
  static func physical(_ value: BackgroundLayerValue, in style: ComputedStyle)
    -> BackgroundLayerValue
  {
    guard case .position(var horizontal, var vertical) = value else { return value }
    if horizontal.isLogical, xStartIsRight(style) { horizontal.isFromFarEdge.toggle() }
    if vertical.isLogical, yStartIsBottom(style) { vertical.isFromFarEdge.toggle() }
    horizontal.isLogical = false
    vertical.isLogical = false
    return .position(horizontal: horizontal, vertical: vertical)
  }

  /// A `background-position-x` layer's offset, from a physical edge.
  static func physicalX(_ value: BackgroundLayerValue, in style: ComputedStyle) -> PositionOffset? {
    guard case .offset(var offset) = value else { return nil }
    if offset.isLogical, xStartIsRight(style) { offset.isFromFarEdge.toggle() }
    offset.isLogical = false
    return offset
  }

  /// A `background-position-y` layer's offset, from a physical edge.
  static func physicalY(_ value: BackgroundLayerValue, in style: ComputedStyle) -> PositionOffset? {
    guard case .offset(var offset) = value else { return nil }
    if offset.isLogical, yStartIsBottom(style) { offset.isFromFarEdge.toggle() }
    offset.isLogical = false
    return offset
  }

  /// The x axis is the inline axis of a horizontal writing mode, and the
  /// block axis of a vertical one.
  private static func xStartIsRight(_ style: ComputedStyle) -> Bool {
    switch style.writingMode {
    case .horizontalTopToBottom: style.direction == .rightToLeft
    case .sidewaysRightToLeft, .verticalRightToLeft: true
    case .sidewaysLeftToRight, .verticalLeftToRight: false
    }
  }

  /// The y axis is the block axis of a horizontal writing mode, and the
  /// inline axis of a vertical one, which runs bottom to top in
  /// `sideways-lr`.
  private static func yStartIsBottom(_ style: ComputedStyle) -> Bool {
    switch style.writingMode {
    case .horizontalTopToBottom: false
    case .sidewaysRightToLeft, .verticalLeftToRight, .verticalRightToLeft:
      style.direction == .rightToLeft
    case .sidewaysLeftToRight: style.direction == .leftToRight
    }
  }
}
