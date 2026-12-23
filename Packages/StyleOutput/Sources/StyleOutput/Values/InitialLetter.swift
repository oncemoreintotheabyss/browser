/// The computed value of `initial-letter`: `normal`, or a size paired with
/// a sink, `drop` and `raise` already turned into the sink they stand for.
///
/// [CSS Inline 3, section 7.2](https://drafts.csswg.org/css-inline-3/#sizing-drop-initials)
///
/// In JSON: `"normal"` or `{ "size": 3, "sink": 2 }`.
public enum InitialLetter: Sendable, Hashable {
  /// No initial letter effect.
  case normal
  /// An initial letter `size` lines tall (at least 1) that sinks `sink`
  /// lines (at least 1).
  case letter(size: Double, sink: Int)
}

extension InitialLetter: Codable {
  private enum CodingKeys: String, CodingKey {
    case size
    case sink
  }

  /// Reads `"normal"` or `{ "size": …, "sink": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .letter(
        size: try container.decode(Double.self, forKey: .size),
        sink: try container.decode(Int.self, forKey: .sink))
      return
    }
    guard keyword == "normal" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .normal
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .normal:
      try KeywordCoding.encode(keyword: "normal", to: encoder)
    case .letter(let size, let sink):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(size, forKey: .size)
      try container.encode(sink, forKey: .sink)
    }
  }
}
