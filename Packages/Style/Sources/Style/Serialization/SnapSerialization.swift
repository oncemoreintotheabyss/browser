import StyleOutput

/// The Scroll Snap properties, as CSS text.
enum SnapSerialization {
  /// The value of one of them, or the empty string for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .scrollInitialTarget: style.scrollInitialTarget.rawValue
    case .scrollMarginBottom: ComputedValueSerialization.pixels(style.scrollMarginBottom)
    case .scrollMarginLeft: ComputedValueSerialization.pixels(style.scrollMarginLeft)
    case .scrollMarginRight: ComputedValueSerialization.pixels(style.scrollMarginRight)
    case .scrollMarginTop: ComputedValueSerialization.pixels(style.scrollMarginTop)
    case .scrollPaddingBottom: padding(style.scrollPaddingBottom)
    case .scrollPaddingLeft: padding(style.scrollPaddingLeft)
    case .scrollPaddingRight: padding(style.scrollPaddingRight)
    case .scrollPaddingTop: padding(style.scrollPaddingTop)
    case .scrollSnapAlign: align(style.scrollSnapAlign)
    case .scrollSnapStop: style.scrollSnapStop.rawValue
    case .scrollSnapType: type(style.scrollSnapType)
    default: ""
    }
  }

  private static func padding(_ value: LengthPercentageOrAuto) -> String {
    switch value {
    case .auto: "auto"
    case .lengthPercentage(let length): ComputedValueSerialization.lengthPercentage(length)
    }
  }

  /// The block axis's alignment, then the inline axis's when it differs.
  private static func align(_ value: ScrollSnapAlign) -> String {
    value.block == value.inline
      ? value.block.rawValue : value.block.rawValue + " " + value.inline.rawValue
  }

  /// `none`, or the axis, then the strictness when it is not `proximity`.
  private static func type(_ value: ScrollSnapType) -> String {
    switch value {
    case .none: "none"
    case .snaps(let axis, .proximity): axis.rawValue
    case .snaps(let axis, let strictness): axis.rawValue + " " + strictness.rawValue
    }
  }
}
