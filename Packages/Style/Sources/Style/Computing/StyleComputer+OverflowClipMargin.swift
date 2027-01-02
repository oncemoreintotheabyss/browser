import StyleOutput

extension StyleComputer {
  /// `overflow-clip-margin` on one side: "the computed <length> and a
  /// <visual-box> keyword".
  func computeOverflowClipMargin(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    guard let side = Self.overflowClipMargins[property],
      case .list(let parts) = value, parts.count == 2,
      case .keyword(let keyword) = parts[0], let box = BackgroundBox(rawValue: keyword),
      case .length(let length) = parts[1]
    else { return }
    let margin = OverflowClipMargin(box: box, offset: lengths(of: style).pixels(length))
    style.update(side, to: margin)
  }

  private static let overflowClipMargins:
    [StyleProperty: WritableKeyPath<ComputedStyle, OverflowClipMargin> & Sendable] = [
      .overflowClipMarginBottom: \.overflowClipMarginBottom,
      .overflowClipMarginLeft: \.overflowClipMarginLeft,
      .overflowClipMarginRight: \.overflowClipMarginRight,
      .overflowClipMarginTop: \.overflowClipMarginTop,
    ]
}
