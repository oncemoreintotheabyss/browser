/// One computed shadow of `box-shadow` or `text-shadow`.
///
/// [CSS Backgrounds 3, section 6.1](https://drafts.csswg.org/css-backgrounds-3/#box-shadow)
/// and [CSS Text Decoration 3, section 4](https://drafts.csswg.org/css-text-decor-3/#text-shadow-property):
/// offsets, a blur radius, and for boxes a spread distance and `inset`, all
/// lengths in CSS pixels; the color defaults to `currentcolor`. A text
/// shadow has no spread and is never inset.
///
/// In JSON, each member keyed by its name; `spread` and `isInset` may be
/// left out when 0 and false, `color` when `currentcolor`.
public struct Shadow: Sendable, Hashable {
  public var offsetX: Double
  public var offsetY: Double
  public var blur: Double
  public var spread: Double
  public var color: StyleColor
  public var isInset: Bool

  public init(
    offsetX: Double,
    offsetY: Double,
    blur: Double = 0,
    spread: Double = 0,
    color: StyleColor = .currentColor,
    isInset: Bool = false
  ) {
    self.offsetX = offsetX
    self.offsetY = offsetY
    self.blur = blur
    self.spread = spread
    self.color = color
    self.isInset = isInset
  }
}

extension Shadow: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case blur
    case color
    case isInset
    case offsetX
    case offsetY
    case spread
  }

  public init(from decoder: any Decoder) throws {
    try UnknownKeys.reject(in: decoder) { CodingKeys(rawValue: $0) != nil }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      offsetX: try container.decode(Double.self, forKey: .offsetX),
      offsetY: try container.decode(Double.self, forKey: .offsetY),
      blur: try container.decodeIfPresent(Double.self, forKey: .blur) ?? 0,
      spread: try container.decodeIfPresent(Double.self, forKey: .spread) ?? 0,
      color: try container.decodeIfPresent(StyleColor.self, forKey: .color) ?? .currentColor,
      isInset: try container.decodeIfPresent(Bool.self, forKey: .isInset) ?? false
    )
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(offsetX, forKey: .offsetX)
    try container.encode(offsetY, forKey: .offsetY)
    if blur != 0 { try container.encode(blur, forKey: .blur) }
    if spread != 0 { try container.encode(spread, forKey: .spread) }
    if color != .currentColor { try container.encode(color, forKey: .color) }
    if isInset { try container.encode(isInset, forKey: .isInset) }
  }
}
