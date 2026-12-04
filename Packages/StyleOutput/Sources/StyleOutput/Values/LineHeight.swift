/// The computed value of `line-height`. A percentage computes to a length, so
/// it is not a case; a number stays a number, because children inherit the
/// number and not the length it gives here.
///
/// [CSS Inline Layout 3, section 5.1](https://drafts.csswg.org/css-inline-3/#line-height-property)
///
/// In JSON: `"normal"`, `{ "number": 1.5 }`, or `{ "pixels": 24 }`. A bare
/// number is refused, since it could be read either way.
public enum LineHeight: Sendable, Hashable {
  /// An absolute length in CSS pixels.
  case length(pixels: Double)

  /// The keyword `normal`: chosen from the font's own metrics.
  case normal

  /// A multiple of the element's own font size.
  case number(Double)

  /// The used line height in CSS pixels for a font of `fontSize`, or nil for
  /// `normal`, which only the font can answer.
  public func resolved(fontSize: Double) -> Double? {
    switch self {
    case .length(let pixels): pixels
    case .normal: nil
    case .number(let multiple): multiple * fontSize
    }
  }
}

extension LineHeight: Codable {
  private enum CodingKeys: String, CodingKey {
    case number
    case pixels
  }

  /// Reads `"normal"`, `{ "number": … }`, or `{ "pixels": … }`.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "normal" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .normal
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    if let multiple = try container.decodeIfPresent(Double.self, forKey: .number) {
      self = .number(multiple)
    } else {
      self = .length(pixels: try container.decode(Double.self, forKey: .pixels))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .length(let pixels):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(pixels, forKey: .pixels)
    case .normal:
      try KeywordCoding.encode(keyword: "normal", to: encoder)
    case .number(let multiple):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(multiple, forKey: .number)
    }
  }
}
