/// One entry of the computed `font-family` list.
///
/// [CSS Fonts 4, section 2.1](https://drafts.csswg.org/css-fonts-4/#font-family-prop)
///
/// In JSON a generic family is its keyword (`"serif"`) and a named family is
/// `{ "name": "Helvetica Neue" }`, so a family that happens to be called
/// "serif" in quotes stays distinct from the keyword.
public enum FontFamily: Sendable, Hashable {
  /// A generic family keyword.
  case generic(GenericFontFamily)

  /// A family named by the author, without quotes.
  case named(String)
}

/// The generic font family keywords.
///
/// [CSS Fonts 4, section 2.1.3](https://drafts.csswg.org/css-fonts-4/#generic-font-families)
public enum GenericFontFamily: String, Sendable, Hashable, Codable, CaseIterable {
  case cursive
  case fantasy
  case monospace
  case sansSerif = "sans-serif"
  case serif
  case systemUI = "system-ui"
}

extension FontFamily: Codable {
  private enum CodingKeys: String, CodingKey {
    case name
  }

  /// Reads a generic keyword or `{ "name": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .named(try container.decode(String.self, forKey: .name))
      return
    }
    guard let generic = GenericFontFamily(rawValue: keyword) else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .generic(generic)
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .generic(let generic):
      try KeywordCoding.encode(keyword: generic.rawValue, to: encoder)
    case .named(let name):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(name, forKey: .name)
    }
  }
}
