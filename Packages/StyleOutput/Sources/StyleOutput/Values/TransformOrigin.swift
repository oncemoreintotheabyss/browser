/// The computed value of `transform-origin`: the point a box's transform
/// turns, scales, and skews it about.
///
/// [CSS Transforms 1, section 4](https://drafts.csswg.org/css-transforms-1/#transform-origin-property)
///
/// In JSON: `[horizontal, vertical, depth]`, the first two each a
/// `<length-percentage>` and the last in pixels.
public struct TransformOrigin: Sendable, Hashable {
  /// How far the point is from the left edge of the reference box. A
  /// percentage is of its width.
  public var horizontal: LengthPercentage

  /// How far the point is from the top edge of the reference box. A
  /// percentage is of its height.
  public var vertical: LengthPercentage

  /// How far toward the viewer the point is, in CSS pixels. It matters only to
  /// 3D transforms, which nothing computes yet.
  public var depth: Double

  /// `50% 50%`, the center of the box: the initial value.
  public static let center = Self(
    horizontal: .percentage(percent: 50), vertical: .percentage(percent: 50))

  public init(horizontal: LengthPercentage, vertical: LengthPercentage, depth: Double = 0) {
    self.horizontal = horizontal
    self.vertical = vertical
    self.depth = depth
  }
}

extension TransformOrigin: Codable {
  /// Reads the form ``encode(to:)`` writes.
  public init(from decoder: any Decoder) throws {
    var container = try decoder.unkeyedContainer()
    self.init(
      horizontal: try container.decode(LengthPercentage.self),
      vertical: try container.decode(LengthPercentage.self),
      depth: try container.decode(Double.self))
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.unkeyedContainer()
    try container.encode(horizontal)
    try container.encode(vertical)
    try container.encode(depth)
  }
}
