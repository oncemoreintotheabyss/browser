/// The computed value of `contain`: which kinds of containment apply.
///
/// [CSS Containment 2, section 2](https://drafts.csswg.org/css-contain-2/#contain-property):
/// `none | strict | content | [ [size | inline-size] || layout || style ||
/// paint ]`. `strict` is size, layout, style, and paint; `content` is
/// layout, style, and paint. `size` and `inline-size` never both apply.
///
/// Size containment (section 3.2) makes a box size as if it had no
/// contents, in both axes for `size` and in the inline axis for
/// `inline-size` (CSS Containment 3).
///
/// In JSON: `"none"`, or a list of the kinds that apply, each once:
/// `["size", "layout", "style", "paint"]` for `strict`.
public struct Containment: Sendable, Hashable {
  public var size: Bool
  public var inlineSize: Bool
  public var layout: Bool
  public var style: Bool
  public var paint: Bool

  /// No containment: the initial value.
  public static let none = Self()

  /// `strict`: size, layout, style, and paint containment.
  public static let strict = Self(size: true, layout: true, style: true, paint: true)

  /// `content`: layout, style, and paint containment.
  public static let content = Self(layout: true, style: true, paint: true)

  public init(
    size: Bool = false,
    inlineSize: Bool = false,
    layout: Bool = false,
    style: Bool = false,
    paint: Bool = false
  ) {
    self.size = size
    self.inlineSize = inlineSize
    self.layout = layout
    self.style = style
    self.paint = paint
  }

  /// Whether no containment applies.
  public var isNone: Bool { self == .none }

  /// The kinds that apply, in the order the grammar lists them.
  var keywords: [String] {
    [
      size ? "size" : nil,
      inlineSize ? "inline-size" : nil,
      layout ? "layout" : nil,
      style ? "style" : nil,
      paint ? "paint" : nil,
    ].compactMap(\.self)
  }
}

extension Containment: Codable {
  /// Reads `"none"` or a list of kinds, each at most once, at least one,
  /// and not both `size` and `inline-size`.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "none" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .none
      return
    }
    let keywords = try decoder.singleValueContainer().decode([String].self)
    self.init()
    for keyword in keywords {
      switch keyword {
      case "inline-size" where !inlineSize && !size: inlineSize = true
      case "layout" where !layout: layout = true
      case "paint" where !paint: paint = true
      case "size" where !size && !inlineSize: size = true
      case "style" where !style: style = true
      default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
    }
    if isNone {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "an empty list is \"none\""))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if isNone {
      return try KeywordCoding.encode(keyword: "none", to: encoder)
    }
    var container = encoder.singleValueContainer()
    try container.encode(keywords)
  }
}
