/// A computed grid placement property (`grid-row-start` and the others):
/// `auto`, a line number (negative counts from the end), a span, or one of
/// those by a line name.
///
/// [CSS Grid Layout 2, section 8.3](https://drafts.csswg.org/css-grid-2/#line-placement)
///
/// In JSON: `"auto"`, a bare integer, `{ "span": 2 }`, and with a name
/// `{ "name": "a" }`, `{ "name": "a", "line": -2 }`, or
/// `{ "name": "a", "span": 2 }`.
public enum GridLine: Sendable, Hashable {
  case auto
  case line(Int)
  case span(Int)
  /// The `line`th line named `name` (from the end when negative), or, with
  /// no number, the name alone, which a shorthand copies into the line it
  /// leaves out.
  case named(String, line: Int?)
  /// A span to the `count`th line named `name`.
  case namedSpan(String, count: Int)
}

extension GridLine: Codable {
  private enum CodingKeys: String, CodingKey {
    case line
    case name
    case span
  }

  /// Reads `"auto"`, an integer, or `{ "span": … }`, with `"name"` for a
  /// named line.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "auto" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .auto
      return
    }
    if let number = KeywordCoding.number(from: decoder) {
      self = .line(Int(number))
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard let name = try container.decodeIfPresent(String.self, forKey: .name) else {
      self = .span(try container.decode(Int.self, forKey: .span))
      return
    }
    if let count = try container.decodeIfPresent(Int.self, forKey: .span) {
      self = .namedSpan(name, count: count)
    } else {
      self = .named(name, line: try container.decodeIfPresent(Int.self, forKey: .line))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .line(let number):
      var container = encoder.singleValueContainer()
      try container.encode(number)
    case .span(let count):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(count, forKey: .span)
    case .named(let name, let line):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(name, forKey: .name)
      try container.encodeIfPresent(line, forKey: .line)
    case .namedSpan(let name, let count):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(name, forKey: .name)
      try container.encode(count, forKey: .span)
    }
  }
}
