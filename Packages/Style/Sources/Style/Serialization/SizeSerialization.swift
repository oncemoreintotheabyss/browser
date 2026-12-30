import StyleOutput

/// Insets, margins, padding, and sizes as CSS text.
enum SizeSerialization {
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String {
    switch property {
    case .bottom: orAuto(style.bottom)
    case .left: orAuto(style.left)
    case .right: orAuto(style.right)
    case .top: orAuto(style.top)
    case .marginBottom: orAuto(style.marginBottom)
    case .marginLeft: orAuto(style.marginLeft)
    case .marginRight: orAuto(style.marginRight)
    case .marginTop: orAuto(style.marginTop)
    case .paddingBottom: ComputedValueSerialization.lengthPercentage(style.paddingBottom)
    case .paddingLeft: ComputedValueSerialization.lengthPercentage(style.paddingLeft)
    case .paddingRight: ComputedValueSerialization.lengthPercentage(style.paddingRight)
    case .paddingTop: ComputedValueSerialization.lengthPercentage(style.paddingTop)
    case .height: preferred(style.height)
    case .minHeight: preferred(style.minHeight)
    case .minWidth: preferred(style.minWidth)
    case .width: preferred(style.width)
    case .maxHeight: maximum(style.maxHeight)
    case .maxWidth: maximum(style.maxWidth)
    default: ""
    }
  }

  private static func orAuto(_ value: LengthPercentageOrAuto) -> String {
    switch value {
    case .auto: "auto"
    case .lengthPercentage(let length): ComputedValueSerialization.lengthPercentage(length)
    }
  }

  static func preferred(_ value: PreferredSize) -> String {
    switch value {
    case .auto: "auto"
    case .fitContent: "fit-content"
    case .lengthPercentage(let length): ComputedValueSerialization.lengthPercentage(length)
    case .maxContent: "max-content"
    case .minContent: "min-content"
    case .stretch: "stretch"
    }
  }

  private static func maximum(_ value: MaximumSize) -> String {
    switch value {
    case .fitContent: "fit-content"
    case .lengthPercentage(let length): ComputedValueSerialization.lengthPercentage(length)
    case .maxContent: "max-content"
    case .minContent: "min-content"
    case .none: "none"
    case .stretch: "stretch"
    }
  }
}
