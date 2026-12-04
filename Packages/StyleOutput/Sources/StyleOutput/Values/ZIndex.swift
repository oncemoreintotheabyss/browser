/// The computed value of `z-index`.
///
/// [CSS 2, section 9.9.1](https://drafts.csswg.org/css2/#z-index)
///
/// In JSON: `"auto"`, or a bare integer.
public enum ZIndex: Sendable, Hashable {
  /// The keyword `auto`: the box does not establish a stacking context
  /// because of this property.
  case auto

  /// The stack level in the current stacking context.
  case integer(Int)
}

extension ZIndex: Codable {
  /// Reads `"auto"` or a bare integer.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .integer(try decoder.singleValueContainer().decode(Int.self))
      return
    }
    guard keyword == "auto" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .auto
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto:
      try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .integer(let level):
      var container = encoder.singleValueContainer()
      try container.encode(level)
    }
  }
}
