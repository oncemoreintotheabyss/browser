import StyleOutput

extension StyleComputer {
  /// The computed-value rules that depend on more than one property.
  func adjust(_ style: inout ComputedStyle, cascaded: [StyleProperty: DeclaredValue]) {
    adjustBorderWidths(&style, cascaded: cascaded)
    adjustOverflow(&style)
    adjustFlowRelativeFloats(&style, cascaded: cascaded)
    adjustDisplay(&style)
  }

  /// `float` and `clear`'s `inline-start` and `inline-end` (CSS Logical Properties 1,
  /// section 2.1) are `left` or `right` by the element's own `direction`, known once every
  /// property is computed. `StyleOutput` has only the physical sides.
  private func adjustFlowRelativeFloats(
    _ style: inout ComputedStyle,
    cascaded: [StyleProperty: DeclaredValue]
  ) {
    let isLeftToRight = style.direction == .leftToRight
    func physical(_ property: StyleProperty) -> String? {
      switch cascaded[property] {
      case .specified(.keyword("inline-start"))?: isLeftToRight ? "left" : "right"
      case .specified(.keyword("inline-end"))?: isLeftToRight ? "right" : "left"
      default: nil
      }
    }
    if let side = physical(.float), let value = FloatSide(rawValue: side) {
      style.update(\.float, to: value)
    }
    if let side = physical(.clear), let value = Clear(rawValue: side) {
      style.update(\.clear, to: value)
    }
  }

  /// A border width is `medium` until something sets it, and 0 when its
  /// style is `none` or `hidden` (CSS Backgrounds 3, section 3.3; CSS 2,
  /// section 8.5.1, made the width 0 in the computed value, which is what
  /// `StyleOutput` promises Layout).
  private func adjustBorderWidths(
    _ style: inout ComputedStyle,
    cascaded: [StyleProperty: DeclaredValue]
  ) {
    for side in BorderWidths.sides {
      let lineStyle = style[keyPath: side.style]
      if lineStyle == .none || lineStyle == .hidden {
        style.update(side.keyPath, to: 0)
      } else if cascaded[side.width] == nil {
        style.update(
          side.keyPath, to: Self.snapAsLineWidth(3, devicePixelsPerPixel: environment.resolution))
      }
    }
  }

  /// "If the other axis specifies a scrollable value, a specified value of
  /// visible computes to auto" (CSS Overflow 3, section 3.1).
  private func adjustOverflow(_ style: inout ComputedStyle) {
    func isScrollable(_ overflow: Overflow) -> Bool {
      overflow == .auto || overflow == .hidden || overflow == .scroll
    }
    if style.overflowX == .visible, isScrollable(style.overflowY) {
      style.update(\.overflowX, to: .auto)
    }
    if style.overflowY == .visible, isScrollable(style.overflowX) {
      style.update(\.overflowY, to: .auto)
    }
  }

  /// Blockification: CSS Display 3, sections 2.7 and 2.8. The root
  /// element, a float, an absolutely positioned box, and a child of a flex
  /// or grid container are blockified, and on the root `contents` computes
  /// to `block`. An absolutely positioned box does not float (CSS 2,
  /// section 9.7: "the computed value of float is none").
  private func adjustDisplay(_ style: inout ComputedStyle) {
    let isAbsolute = style.position == .absolute || style.position == .fixed
    if isAbsolute { style.update(\.float, to: .none) }
    if isRoot, style.display == .contents {
      style.update(\.display, to: .block)
      return
    }
    var isInFlexOrGrid = false
    if case .box(_, let inside, _) = containerDisplay {
      isInFlexOrGrid = inside == .flex || inside == .grid
    }
    guard isRoot || isAbsolute || style.float != .none || isInFlexOrGrid else { return }
    style.update(\.display, to: Self.blockified(style.display))
  }

  static func blockified(_ display: Display) -> Display {
    switch display {
    case .box(.inline, .flowRoot, let isListItem):
      .box(outside: .block, inside: .flow, isListItem: isListItem)
    case .box(_, let inside, let isListItem):
      .box(outside: .block, inside: inside, isListItem: isListItem)
    case .layoutInternal:
      .block
    case .contents, .none:
      display
    }
  }
}
