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
      radius = CornerRadius(context.lengthPercentage(length).clampedToNonNegative)
    case .lengthPair(let horizontal, let vertical):
      radius = CornerRadius(
        horizontal: context.lengthPercentage(horizontal).clampedToNonNegative,
        vertical: context.lengthPercentage(vertical).clampedToNonNegative)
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
}
