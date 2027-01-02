import StyleOutput

/// The properties that say how a scroll container scrolls, as CSS text.
enum ScrollSerialization {
  /// The value of one of them, or the empty string for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .overflowAnchor: style.overflowAnchor.rawValue
    case .overscrollBehaviorX: style.overscrollBehaviorX.rawValue
    case .overscrollBehaviorY: style.overscrollBehaviorY.rawValue
    case .overflowClipMarginBottom:
      OverflowClipMarginSerialization.value(style.overflowClipMarginBottom)
    case .overflowClipMarginLeft:
      OverflowClipMarginSerialization.value(style.overflowClipMarginLeft)
    case .overflowClipMarginRight:
      OverflowClipMarginSerialization.value(style.overflowClipMarginRight)
    case .overflowClipMarginTop:
      OverflowClipMarginSerialization.value(style.overflowClipMarginTop)
    case .overscrollContainerType: style.overscrollContainerType.rawValue
    case .scrollbarColor: scrollbarColor(style.scrollbarColor)
    case .scrollbarWidth: style.scrollbarWidth.rawValue
    default: SnapSerialization.value(of: property, in: style)
    }
  }

  /// `auto`, or the thumb's color then the track's.
  private static func scrollbarColor(_ value: ScrollbarColor) -> String {
    switch value {
    case .auto: "auto"
    case .colors(let thumb, let track):
      ComputedValueSerialization.color(thumb) + " " + ComputedValueSerialization.color(track)
    }
  }
}
