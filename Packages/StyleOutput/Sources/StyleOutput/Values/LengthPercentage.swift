/// A computed `<length-percentage>`: a length in CSS pixels, a percentage
/// that layout resolves against some reference length, or a sum of both.
///
/// [CSS Values and Units 4, section 4.3](https://drafts.csswg.org/css-values-4/#mixed-percentages)
///
/// In JSON a length is a bare number of CSS pixels (`12`), a percentage is
/// `{ "percent": 50 }`, and a sum is `{ "pixels": 12, "percent": 50 }`.
public enum LengthPercentage: Sendable, Hashable {
  /// What `calc()` computes to when it mixes lengths and percentages:
  /// `pixels` plus `percent` of the reference length. It behaves as a
  /// percentage wherever CSS treats percentages specially, even when
  /// `percent` is zero. `min()`, `max()`, and `clamp()` are not covered yet.
  case calculation(pixels: Double, percent: Double)

  /// An absolute length in CSS pixels.
  case length(pixels: Double)

  /// A percentage, where `100` means the whole reference length.
  case percentage(percent: Double)

  /// The length zero.
  public static let zero = Self.length(pixels: 0)

  /// Whether the value depends on a reference length.
  public var hasPercentage: Bool {
    switch self {
    case .calculation, .percentage: true
    case .length: false
    }
  }

  /// The value in CSS pixels, with percentages taken of `reference`.
  public func resolved(against reference: Double) -> Double {
    switch self {
    case .calculation(let pixels, let percent): pixels + reference * percent / 100
    case .length(let pixels): pixels
    case .percentage(let percent): reference * percent / 100
    }
  }
}

extension LengthPercentage: Codable {
  private enum CodingKeys: String, CodingKey {
    case percent
    case pixels
  }

  /// Reads a bare number, `{ "percent": … }`, or `{ "pixels": …, "percent": … }`.
  public init(from decoder: any Decoder) throws {
    if let pixels = KeywordCoding.number(from: decoder) {
      self = .length(pixels: pixels)
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let percent = try container.decode(Double.self, forKey: .percent)
    if let pixels = try container.decodeIfPresent(Double.self, forKey: .pixels) {
      self = .calculation(pixels: pixels, percent: percent)
    } else {
      self = .percentage(percent: percent)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .calculation(let pixels, let percent):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(pixels, forKey: .pixels)
      try container.encode(percent, forKey: .percent)
    case .length(let pixels):
      var container = encoder.singleValueContainer()
      try container.encode(pixels)
    case .percentage(let percent):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(percent, forKey: .percent)
    }
  }
}
