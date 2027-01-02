import StyleOutput

/// One border that takes part in the collapsing border model, its color no
/// longer depending on the box it came from.
struct CollapsedBorder: Hashable, Sendable {
  var width = 0.0
  var style = LineStyle.none
  var color = AbsoluteColor.transparent

  /// Whether this border wins over `other`
  /// ([CSS 2, section 17.6.2.1](https://drafts.csswg.org/css2/#border-conflict-resolution)):
  /// `hidden` over all others, then the wider one, then the one whose style
  /// comes first in the list there. Nothing else tells two borders apart
  /// here: of two alike, the one from the more specific box, or further to the
  /// start and top, is to be considered first.
  func wins(over other: CollapsedBorder) -> Bool {
    if style == .hidden || other.style == .hidden {
      return style == .hidden && other.style != .hidden
    }
    if width != other.width { return width > other.width }
    return Self.rank(style) > Self.rank(other.style)
  }

  private static func rank(_ style: LineStyle) -> Int {
    switch style {
    case .double: 8
    case .solid: 7
    case .dashed: 6
    case .dotted: 5
    case .ridge: 4
    case .outset: 3
    case .groove: 2
    case .inset: 1
    case .hidden, .none: 0
    }
  }
}

/// A box's four borders, its left and right as the start and end of its
/// table's rows.
struct CollapsedBoxBorders {
  let top: CollapsedBorder
  let bottom: CollapsedBorder
  let start: CollapsedBorder
  let end: CollapsedBorder

  init(_ style: ComputedStyle, direction: Direction) {
    func border(_ width: Double, _ line: LineStyle, _ color: StyleColor) -> CollapsedBorder {
      CollapsedBorder(
        width: width, style: line, color: color.resolved(currentColor: style.color))
    }
    top = border(style.borderTopWidth, style.borderTopStyle, style.borderTopColor)
    bottom = border(style.borderBottomWidth, style.borderBottomStyle, style.borderBottomColor)
    let left = border(style.borderLeftWidth, style.borderLeftStyle, style.borderLeftColor)
    let right = border(style.borderRightWidth, style.borderRightStyle, style.borderRightColor)
    (start, end) = direction == .rightToLeft ? (right, left) : (left, right)
  }
}
