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

  /// `flex` and `flex-flow` from their longhands, every longhand written in the shorthand's
  /// order, as `getComputedStyle()` resolves them; nil for any other name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    let longhands: [StyleProperty]
    switch name {
    case "flex": longhands = [.flexGrow, .flexShrink, .flexBasis]
    case "flex-flow": longhands = [.flexDirection, .flexWrap]
    default: return nil
    }
    return longhands.compactMap { value(of: $0, in: style) }.joined(separator: " ")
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
