import StyleOutput

/// A `<gradient>` as written, before its lengths are computed: CSS Images
/// 3, section 3, and CSS Images 4, section 3.3.
public enum SpecifiedGradient: Sendable, Hashable {
  case conic(
    from: Double, position: SpecifiedPosition, stops: [ConicGradient.Stop], isRepeating: Bool)
  case linear(direction: GradientDirection, stops: [SpecifiedColorStop], isRepeating: Bool)
  case radial(SpecifiedRadial)
}

/// A position as written: an offset on each axis.
public struct SpecifiedPosition: Sendable, Hashable {
  public var horizontal: PositionOffset
  public var vertical: PositionOffset

  /// `center`: where a radial or conic gradient is without `at`.
  public static let center = Self(horizontal: .center, vertical: .center)
}

/// A color stop as written.
public struct SpecifiedColorStop: Sendable, Hashable {
  public var color: StyleColor
  public var position: SpecifiedLength?
}

/// A radial gradient as written.
public struct SpecifiedRadial: Sendable, Hashable {
  /// A radial gradient's size as written.
  public enum Size: Sendable, Hashable {
    case extent(RadialGradient.Size)
    case radius(SpecifiedLength)
    case radii(SpecifiedLength, SpecifiedLength)
  }

  public var shape: RadialGradient.Shape
  public var size: Size
  public var position: SpecifiedPosition
  public var stops: [SpecifiedColorStop]
  public var isRepeating: Bool
}
