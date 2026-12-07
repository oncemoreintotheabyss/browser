/// A computed `<gradient>`: CSS Images 3, section 3, and CSS Images 4,
/// section 3.3 (`conic-gradient()`).
///
/// Geometry that depends on the box (a direction toward a corner, a radial
/// size like `farthest-corner`, percentages) stays symbolic; colors may be
/// `currentcolor`. Paint turns it into a display list gradient for the box
/// it paints. Interpolation hints are not kept.
///
/// In JSON, one key naming the kind, holding the gradient with each member
/// keyed by its name: `{ "linear": { "direction": …, "stops": […],
/// "isRepeating": false } }`.
public enum ImageGradient: Sendable, Hashable {
  case conic(ConicGradient)
  case linear(LinearGradient)
  case radial(RadialGradient)
}

extension ImageGradient: Codable {
  private enum CodingKeys: String, CodingKey {
    case conic
    case linear
    case radial
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    if let linear = try container.decodeIfPresent(LinearGradient.self, forKey: .linear) {
      self = .linear(linear)
    } else if let radial = try container.decodeIfPresent(RadialGradient.self, forKey: .radial) {
      self = .radial(radial)
    } else {
      self = .conic(try container.decode(ConicGradient.self, forKey: .conic))
    }
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .conic(let gradient): try container.encode(gradient, forKey: .conic)
    case .linear(let gradient): try container.encode(gradient, forKey: .linear)
    case .radial(let gradient): try container.encode(gradient, forKey: .radial)
    }
  }
}

/// One color stop of a linear or radial gradient: a color and, unless the
/// position was left out, where it goes along the gradient line or ray.
/// A stop written with two positions is two stops.
public struct ColorStop: Sendable, Hashable, Codable {
  public var color: StyleColor
  public var position: LengthPercentage?

  public init(color: StyleColor, position: LengthPercentage? = nil) {
    self.color = color
    self.position = position
  }
}

/// `linear-gradient()` and `repeating-linear-gradient()`.
public struct LinearGradient: Sendable, Hashable, Codable {
  public var direction: GradientDirection
  public var stops: [ColorStop]
  public var isRepeating: Bool

  public init(direction: GradientDirection, stops: [ColorStop], isRepeating: Bool = false) {
    self.direction = direction
    self.stops = stops
    self.isRepeating = isRepeating
  }
}

/// Which way a linear gradient goes: an angle, or toward a side or corner
/// of the box (whose angle depends on the box's shape).
public enum GradientDirection: Sendable, Hashable, Codable {
  /// Clockwise from up: `0deg` is `to top`, `90deg` is `to right`.
  case angle(degrees: Double)

  /// `to left`, `to top right`, and so on: either may be nil, not both.
  case toward(horizontal: HorizontalSide?, vertical: VerticalSide?)

  /// `to bottom`: the initial direction.
  public static let toBottom = Self.angle(degrees: 180)

  public enum HorizontalSide: String, Sendable, Hashable, Codable {
    case left
    case right
  }

  public enum VerticalSide: String, Sendable, Hashable, Codable {
    case bottom
    case top
  }
}

/// `radial-gradient()` and `repeating-radial-gradient()`.
public struct RadialGradient: Sendable, Hashable, Codable {
  public enum Shape: String, Sendable, Hashable, Codable {
    case circle
    case ellipse
  }

  /// How big the ending shape is.
  public enum Size: Sendable, Hashable, Codable {
    case closestCorner
    case closestSide
    case farthestCorner
    case farthestSide
    /// A circle's radius in pixels.
    case radius(Double)
    /// An ellipse's horizontal and vertical radii.
    case radii(horizontal: LengthPercentage, vertical: LengthPercentage)
  }

  public var shape: Shape
  public var size: Size
  public var position: BackgroundPosition
  public var stops: [ColorStop]
  public var isRepeating: Bool

  public init(
    shape: Shape,
    size: Size,
    position: BackgroundPosition,
    stops: [ColorStop],
    isRepeating: Bool = false
  ) {
    self.shape = shape
    self.size = size
    self.position = position
    self.stops = stops
    self.isRepeating = isRepeating
  }
}

/// `conic-gradient()` and `repeating-conic-gradient()`.
public struct ConicGradient: Sendable, Hashable, Codable {
  /// One color stop around the center: a position in turns (`90deg` and
  /// `25%` are both 0.25), or nil when left out.
  public struct Stop: Sendable, Hashable, Codable {
    public var color: StyleColor
    public var turns: Double?

    public init(color: StyleColor, turns: Double? = nil) {
      self.color = color
      self.turns = turns
    }
  }

  /// The starting angle in degrees, clockwise from up.
  public var from: Double
  public var position: BackgroundPosition
  public var stops: [Stop]
  public var isRepeating: Bool

  public init(from: Double, position: BackgroundPosition, stops: [Stop], isRepeating: Bool = false)
  {
    self.from = from
    self.position = position
    self.stops = stops
    self.isRepeating = isRepeating
  }
}
