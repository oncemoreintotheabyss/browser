import StyleOutput

extension StyleComputer {
  /// A gradient with its lengths computed: stop positions and radii to
  /// pixels (percentages kept), positions to offsets from the near edges.
  static func computed(_ gradient: SpecifiedGradient, _ context: LengthContext) -> ImageGradient {
    func stops(_ stops: [SpecifiedColorStop]) -> [ColorStop] {
      stops.map { ColorStop(color: $0.color, position: $0.position.map(context.lengthPercentage)) }
    }
    func position(_ position: SpecifiedPosition) -> BackgroundPosition {
      BackgroundPosition(
        horizontal: offset(position.horizontal, context),
        vertical: offset(position.vertical, context))
    }
    switch gradient {
    case .conic(let from, let center, let conicStops, let isRepeating):
      return .conic(
        ConicGradient(
          from: from, position: position(center), stops: conicStops, isRepeating: isRepeating))
    case .linear(let direction, let linearStops, let isRepeating):
      return .linear(
        LinearGradient(direction: direction, stops: stops(linearStops), isRepeating: isRepeating))
    case .radial(let radial):
      let size: RadialGradient.Size
      switch radial.size {
      case .extent(let extent): size = extent
      case .radius(let length): size = .radius(max(0, context.pixels(length)))
      case .radii(let horizontal, let vertical):
        size = .radii(
          horizontal: nonNegative(context.lengthPercentage(horizontal)),
          vertical: nonNegative(context.lengthPercentage(vertical)))
      }
      return .radial(
        RadialGradient(
          shape: radial.shape, size: size, position: position(radial.position),
          stops: stops(radial.stops), isRepeating: radial.isRepeating))
    }
  }

  /// A radius, which may not be negative: a math function that makes a negative length is
  /// clamped to zero when computed (CSS Values 4, section 10.12). One with a percentage is
  /// clamped when the reference length is known.
  private static func nonNegative(_ radius: LengthPercentage) -> LengthPercentage {
    guard case .length(let pixels) = radius else { return radius }
    return .length(pixels: max(0, pixels))
  }
}
