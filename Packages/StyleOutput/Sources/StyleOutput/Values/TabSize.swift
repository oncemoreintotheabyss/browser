/// The computed value of `tab-size`: a number of spaces, or a length.
///
/// [CSS Text 3, section 4.2](https://drafts.csswg.org/css-text-3/#tab-size-property)
///
/// In JSON: `{ "number": 8 }` or `{ "pixels": 40 }`. A bare number is
/// refused, since it could be read either way.
public enum TabSize: Sendable, Hashable {
  /// An absolute length in CSS pixels.
  case length(pixels: Double)

  /// A number of spaces: that many advances of U+0020 SPACE in the tab's
  /// font, with letter and word spacing.
  case number(Double)
}

extension TabSize: Codable {
  private enum CodingKeys: String, CodingKey {
    case number
    case pixels
  }

  /// Reads `{ "number": … }` or `{ "pixels": … }`.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    if let spaces = try container.decodeIfPresent(Double.self, forKey: .number) {
      self = .number(spaces)
    } else {
      self = .length(pixels: try container.decode(Double.self, forKey: .pixels))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .length(let pixels): try container.encode(pixels, forKey: .pixels)
    case .number(let spaces): try container.encode(spaces, forKey: .number)
    }
  }
}
