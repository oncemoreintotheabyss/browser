/// The computed value of one corner's `border-*-radius`: the radii of a
/// quarter ellipse, horizontal and vertical.
///
/// [CSS Backgrounds 3, section 5.1](https://drafts.csswg.org/css-backgrounds-3/#border-radius):
/// `<length-percentage [0,∞]>{1,2}`. Percentages refer to the width of the
/// border box for the horizontal radius and to its height for the vertical
/// one. Painting also scales radii down when adjacent ones overlap
/// (section 5.5); the computed value does not.
///
/// In JSON: one `<length-percentage>` for a circular corner (`8`,
/// `{ "percent": 50 }`), or a two-element array `[horizontal, vertical]`.
public struct CornerRadius: Sendable, Hashable {
  public var horizontal: LengthPercentage
  public var vertical: LengthPercentage

  /// A square corner: the initial value.
  public static let zero = Self(.zero)

  public init(horizontal: LengthPercentage, vertical: LengthPercentage) {
    self.horizontal = horizontal
    self.vertical = vertical
  }

  /// A circular corner: both radii `radius`.
  public init(_ radius: LengthPercentage) {
    self.init(horizontal: radius, vertical: radius)
  }
}

extension CornerRadius: Codable {
  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let pair = try? container.decode([LengthPercentage].self) {
      guard pair.count == 2 else {
        throw DecodingError.dataCorruptedError(
          in: container, debugDescription: "a corner radius has one or two values")
      }
      self.init(horizontal: pair[0], vertical: pair[1])
      return
    }
    self.init(try container.decode(LengthPercentage.self))
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    if horizontal == vertical {
      try container.encode(horizontal)
    } else {
      try container.encode([horizontal, vertical])
    }
  }
}
