import StyleOutput

extension StyleComputer {
  /// Insets, margins, padding, and sizes: lengths become pixels and
  /// percentages stay (CSS Values 4, section 5.6.1).
  func computeSize(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    let context = lengths(of: style)
    switch property {
    case .bottom: style.update(\.bottom, to: orAuto(value, context))
    case .height: style.update(\.height, to: preferred(value, context))
    case .left: style.update(\.left, to: orAuto(value, context))
    case .marginBottom: style.update(\.marginBottom, to: orAuto(value, context))
    case .marginLeft: style.update(\.marginLeft, to: orAuto(value, context))
    case .marginRight: style.update(\.marginRight, to: orAuto(value, context))
    case .marginTop: style.update(\.marginTop, to: orAuto(value, context))
    case .maxHeight: style.update(\.maxHeight, to: maximum(value, context))
    case .maxWidth: style.update(\.maxWidth, to: maximum(value, context))
    case .minHeight: style.update(\.minHeight, to: preferred(value, context))
    case .minWidth: style.update(\.minWidth, to: preferred(value, context))
    case .paddingBottom: style.update(\.paddingBottom, to: padding(value, context))
    case .paddingLeft: style.update(\.paddingLeft, to: padding(value, context))
    case .paddingRight: style.update(\.paddingRight, to: padding(value, context))
    case .paddingTop: style.update(\.paddingTop, to: padding(value, context))
    case .right: style.update(\.right, to: orAuto(value, context))
    case .top: style.update(\.top, to: orAuto(value, context))
    case .width: style.update(\.width, to: preferred(value, context))
    default: break
    }
  }

  private func lengthPercentage(_ value: SpecifiedValue, _ context: LengthContext)
    -> LengthPercentage
  {
    guard case .length(let length) = value else { return .zero }
    return context.lengthPercentage(length)
  }

  private func orAuto(_ value: SpecifiedValue, _ context: LengthContext) -> LengthPercentageOrAuto {
    if case .keyword("auto") = value { return .auto }
    return .lengthPercentage(lengthPercentage(value, context))
  }

  /// Sizes are never negative: a `calc()` that is clamps to 0 (CSS Values
  /// 4, section 10.12), and only a `calc()` can be.
  private func nonNegative(_ value: SpecifiedValue, _ context: LengthContext) -> LengthPercentage {
    switch lengthPercentage(value, context) {
    case .length(let pixels): .length(pixels: max(pixels, 0))
    case .percentage(let percent): .percentage(percent: max(percent, 0))
    case let other: other
    }
  }

  private func padding(_ value: SpecifiedValue, _ context: LengthContext) -> LengthPercentage {
    nonNegative(value, context)
  }

  private func preferred(_ value: SpecifiedValue, _ context: LengthContext) -> PreferredSize {
    switch value {
    case .keyword("auto"): .auto
    case .keyword("fit-content"): .fitContent
    case .keyword("max-content"): .maxContent
    case .keyword("min-content"): .minContent
    default: .lengthPercentage(nonNegative(value, context))
    }
  }

  private func maximum(_ value: SpecifiedValue, _ context: LengthContext) -> MaximumSize {
    switch value {
    case .keyword("none"): .none
    case .keyword("fit-content"): .fitContent
    case .keyword("max-content"): .maxContent
    case .keyword("min-content"): .minContent
    default: .lengthPercentage(nonNegative(value, context))
    }
  }
}
