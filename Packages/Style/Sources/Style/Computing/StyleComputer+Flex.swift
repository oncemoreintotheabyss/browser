import StyleOutput

extension StyleComputer {
  /// The flex and box alignment properties: keywords as specified, the
  /// factors and `order` as numbers, gaps and `flex-basis` as sizes
  /// (CSS Flexible Box Layout 1, sections 5 and 7; CSS Box Alignment 3).
  func computeFlex(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    let context = lengths(of: style)
    switch (property, value) {
    case (.alignContent, .keyword(let keyword)):
      if let value = ContentDistribution(rawValue: keyword) {
        style.update(\.alignContent, to: value)
      }
    case (.alignItems, .keyword(let keyword)):
      if let value = ItemAlignment(rawValue: keyword) { style.update(\.alignItems, to: value) }
    case (.alignSelf, .keyword(let keyword)):
      if let value = ItemAlignment(rawValue: keyword) { style.update(\.alignSelf, to: value) }
    case (.columnGap, _):
      style.update(\.columnGap, to: gap(value, context))
    case (.flexBasis, .keyword("content")):
      style.update(\.flexBasis, to: .content)
    case (.flexBasis, _):
      style.update(\.flexBasis, to: .size(preferred(value, context)))
    case (.flexDirection, .keyword(let keyword)):
      if let value = FlexDirection(rawValue: keyword) { style.update(\.flexDirection, to: value) }
    case (.flexGrow, .number(let number)):
      style.update(\.flexGrow, to: number)
    case (.flexShrink, .number(let number)):
      style.update(\.flexShrink, to: number)
    case (.flexWrap, .keyword(let keyword)):
      if let value = FlexWrap(rawValue: keyword) { style.update(\.flexWrap, to: value) }
    case (.justifyContent, .keyword(let keyword)):
      if let value = ContentDistribution(rawValue: keyword) {
        style.update(\.justifyContent, to: value)
      }
    case (.order, .integer(let integer)):
      style.update(\.order, to: integer)
    case (.rowGap, _):
      style.update(\.rowGap, to: gap(value, context))
    default:
      break
    }
  }

  private func gap(_ value: SpecifiedValue, _ context: LengthContext) -> Gap {
    guard case .length(let length) = value else { return .normal }
    return .lengthPercentage(context.lengthPercentage(length).clampedToNonNegative)
  }
}
