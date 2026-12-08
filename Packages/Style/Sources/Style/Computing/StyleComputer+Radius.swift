import StyleOutput

extension StyleComputer {
  /// A corner's radii: "pair of computed `<length-percentage>` values"
  /// (CSS Backgrounds 3, section 5.1). Percentages stay, for Paint to
  /// resolve against the border box; a negative `calc()` clamps to 0.
  func computeRadius(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    let context = lengths(of: style)
    let radius: CornerRadius
    switch value {
    case .length(let length):
      radius = CornerRadius(Self.nonNegative(context.lengthPercentage(length)))
    case .lengthPair(let horizontal, let vertical):
      radius = CornerRadius(
        horizontal: Self.nonNegative(context.lengthPercentage(horizontal)),
        vertical: Self.nonNegative(context.lengthPercentage(vertical)))
    default:
      return
    }
    switch property {
    case .borderBottomLeftRadius: style.update(\.borderBottomLeftRadius, to: radius)
    case .borderBottomRightRadius: style.update(\.borderBottomRightRadius, to: radius)
    case .borderTopLeftRadius: style.update(\.borderTopLeftRadius, to: radius)
    case .borderTopRightRadius: style.update(\.borderTopRightRadius, to: radius)
    default: break
    }
  }

  private static func nonNegative(_ value: LengthPercentage) -> LengthPercentage {
    switch value {
    case .length(let pixels): .length(pixels: max(0, pixels))
    case .percentage(let percent): .percentage(percent: max(0, percent))
    case .calculation, .expression: value
    }
  }
}
