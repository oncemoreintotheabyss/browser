/// The computed value of `offset-path`: the path a box is moved along.
/// Nothing moves boxes along a path yet.
///
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#offset-path-property):
/// "Computed value: as specified", with the lengths of a shape computed as
/// CSS Shapes 1 says.
///
/// In JSON: `"none"`, or an object of the path's kind, if any, and the box,
/// left out when it is `border-box` beside a path:
/// `{ "ray": { "degrees": 45, "size": "sides", "contains": false } }`,
/// `{ "shape": { "circle": … }, "box": "padding-box" }`, `{ "url": "#path" }`,
/// `{ "box": "content-box" }`.
public enum OffsetPath: Sendable, Hashable {
  /// The box is not moved.
  case none

  /// A path in one of the containing block's boxes. A nil path is that
  /// box's own outline, rounded by the containing block's `border-radius`.
  case path(OffsetPathSource?, box: CoordinateBox)
}

/// `<offset-path>`: `<ray()> | <url> | <basic-shape>`.
public enum OffsetPathSource: Sendable, Hashable {
  case ray(OffsetRay)
  case shape(BasicShape)

  /// The path of the SVG shape the URL names, as written: `#path`.
  case url(String)
}

/// `ray()`: a straight line out from a point.
///
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#ray-function)
public struct OffsetRay: Sendable, Hashable, Codable {
  /// `<ray-size>`: how long the line is, by how far a side or corner is
  /// from its start, or for `sides` where it crosses the box's edge.
  public enum Size: String, Sendable, Hashable, Codable, CaseIterable {
    case closestCorner = "closest-corner"
    case closestSide = "closest-side"
    case farthestCorner = "farthest-corner"
    case farthestSide = "farthest-side"
    case sides
  }

  /// Which way it goes, clockwise from up, in degrees.
  public var degrees: Double

  public var size: Size

  /// `contain`: whether the line is shortened by half the box, so that the
  /// box stays inside at its end.
  public var contains: Bool

  /// Where it starts, or nil for the box's `offset-position`.
  public var position: BackgroundPosition?

  public init(
    degrees: Double, size: Size = .closestSide, contains: Bool = false,
    position: BackgroundPosition? = nil
  ) {
    self.degrees = degrees
    self.size = size
    self.contains = contains
    self.position = position
  }
}

/// `<coord-box>`: a box a path is laid out in. The SVG ones mean a CSS
/// box's content box (`fill-box`) and border box (`stroke-box`, `view-box`).
///
/// [CSS Box 4, section 2](https://drafts.csswg.org/css-box-4/#typedef-coord-box)
public enum CoordinateBox: String, Sendable, Hashable, Codable, CaseIterable {
  case borderBox = "border-box"
  case contentBox = "content-box"
  case fillBox = "fill-box"
  case paddingBox = "padding-box"
  case strokeBox = "stroke-box"
  case viewBox = "view-box"
}

extension OffsetPath: Codable {
  private enum CodingKeys: String, CodingKey {
    case box
    case ray
    case shape
    case url
  }

  /// Reads `"none"` or the object of a path.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "none" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .none
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let box = try container.decodeIfPresent(CoordinateBox.self, forKey: .box) ?? .borderBox
    if let ray = try container.decodeIfPresent(OffsetRay.self, forKey: .ray) {
      self = .path(.ray(ray), box: box)
    } else if let shape = try container.decodeIfPresent(BasicShape.self, forKey: .shape) {
      self = .path(.shape(shape), box: box)
    } else if let url = try container.decodeIfPresent(String.self, forKey: .url) {
      self = .path(.url(url), box: box)
    } else {
      self = .path(nil, box: try container.decode(CoordinateBox.self, forKey: .box))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    guard case .path(let source, let box) = self else {
      try KeywordCoding.encode(keyword: "none", to: encoder)
      return
    }
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch source {
    case .ray(let ray): try container.encode(ray, forKey: .ray)
    case .shape(let shape): try container.encode(shape, forKey: .shape)
    case .url(let url): try container.encode(url, forKey: .url)
    case nil: break
    }
    if source == nil || box != .borderBox { try container.encode(box, forKey: .box) }
  }
}
