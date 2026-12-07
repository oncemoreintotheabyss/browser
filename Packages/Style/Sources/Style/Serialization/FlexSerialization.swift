import StyleOutput

/// The flex and box alignment properties as CSS text.
enum FlexSerialization {
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .alignContent: style.alignContent.rawValue
    case .alignItems: style.alignItems.rawValue
    case .alignSelf: style.alignSelf.rawValue
    case .columnGap: gap(style.columnGap)
    case .flexBasis: basis(style.flexBasis)
    case .flexDirection: style.flexDirection.rawValue
    case .flexGrow: ComputedValueSerialization.number(style.flexGrow)
    case .flexShrink: ComputedValueSerialization.number(style.flexShrink)
    case .flexWrap: style.flexWrap.rawValue
    case .justifyContent: style.justifyContent.rawValue
    case .order: String(style.order)
    case .rowGap: gap(style.rowGap)
    default: nil
    }
  }

  private static func gap(_ value: Gap) -> String {
    switch value {
    case .normal: "normal"
    case .lengthPercentage(let length): ComputedValueSerialization.lengthPercentage(length)
    }
  }

  private static func basis(_ value: FlexBasis) -> String {
    switch value {
    case .content: "content"
    case .size(let size): SizeSerialization.preferred(size)
    }
  }
}
