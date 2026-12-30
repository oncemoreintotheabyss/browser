/// The computed value of a `<basic-shape>`, the same one wherever a property
/// takes one (`offset-path`; `clip-path` and `shape-outside` later).
///
/// [CSS Shapes 1, section 3](https://drafts.csswg.org/css-shapes-1/#basic-shape-functions),
/// computed as [section 3.3](https://drafts.csswg.org/css-shapes-1/#basic-shape-computed-values)
/// says: `rect()` and `xywh()` are the `inset()` they equal, and positions
/// are offsets from the reference box's top-left corner. Percentages are of
/// the reference box, which only the property's user knows.
///
/// In JSON: one key naming the function, holding its members keyed by name:
/// `{ "circle": { "radius": "closest-side" } }`.
public enum BasicShape: Sendable, Hashable {
  case circle(CircleShape)
  case ellipse(EllipseShape)
  case inset(InsetShape)
  case path(PathShape)
  case polygon(PolygonShape)
  case shape(ShapeFunction)
}

extension BasicShape: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case circle
    case ellipse
    case inset
    case path
    case polygon
    case shape
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard let key = container.allKeys.first, container.allKeys.count == 1 else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "expected one basic shape"))
    }
    switch key {
    case .circle: self = .circle(try container.decode(CircleShape.self, forKey: key))
    case .ellipse: self = .ellipse(try container.decode(EllipseShape.self, forKey: key))
    case .inset: self = .inset(try container.decode(InsetShape.self, forKey: key))
    case .path: self = .path(try container.decode(PathShape.self, forKey: key))
    case .polygon: self = .polygon(try container.decode(PolygonShape.self, forKey: key))
    case .shape: self = .shape(try container.decode(ShapeFunction.self, forKey: key))
    }
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .circle(let shape): try container.encode(shape, forKey: .circle)
    case .ellipse(let shape): try container.encode(shape, forKey: .ellipse)
    case .inset(let shape): try container.encode(shape, forKey: .inset)
    case .path(let shape): try container.encode(shape, forKey: .path)
    case .polygon(let shape): try container.encode(shape, forKey: .polygon)
    case .shape(let shape): try container.encode(shape, forKey: .shape)
    }
  }
}
