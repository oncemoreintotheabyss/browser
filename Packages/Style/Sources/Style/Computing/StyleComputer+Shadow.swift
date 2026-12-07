import StyleOutput

extension StyleComputer {
  /// `box-shadow` and `text-shadow`: "any lengths made absolute; any
  /// specified color computed; otherwise as specified". A missing color is
  /// `currentcolor`, a missing blur or spread 0.
  func computeShadows(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    guard case .shadows(let specified) = value else { return }
    let context = lengths(of: style)
    let shadows = specified.map { shadow in
      Shadow(
        offsetX: context.pixels(shadow.offsetX),
        offsetY: context.pixels(shadow.offsetY),
        blur: max(0, shadow.blur.map(context.pixels) ?? 0),
        spread: shadow.spread.map(context.pixels) ?? 0,
        color: shadow.color ?? .currentColor,
        isInset: shadow.isInset
      )
    }
    switch property {
    case .boxShadow: style.update(\.boxShadow, to: shadows)
    case .textShadow: style.update(\.textShadow, to: shadows)
    default: break
    }
  }
}
