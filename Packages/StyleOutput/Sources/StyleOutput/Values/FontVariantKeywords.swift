/// The JSON form the `font-variant-*` values that are sets of keywords share: `"normal"`, or a
/// non-empty list of keywords.
enum FontVariantKeywords {
  /// The keywords the decoder holds: none for `"normal"`.
  static func decode(from decoder: any Decoder, for type: Any.Type) throws -> [String] {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "normal" else {
        throw KeywordCoding.unknown(keyword, for: type, in: decoder)
      }
      return []
    }
    let keywords = try decoder.singleValueContainer().decode([String].self)
    if keywords.isEmpty {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "an empty list is \"normal\""))
    }
    return keywords
  }

  /// Writes `"normal"` for no keywords, otherwise the list.
  static func encode(_ keywords: [String], to encoder: any Encoder) throws {
    if keywords.isEmpty {
      return try KeywordCoding.encode(keyword: "normal", to: encoder)
    }
    var container = encoder.singleValueContainer()
    try container.encode(keywords)
  }

  /// The error for a list that repeats a keyword, fills one slot twice, or names an unknown one.
  static func invalid(
    _ keywords: [String], for type: Any.Type, in decoder: any Decoder
  ) -> DecodingError {
    let description = "\(keywords) is not a value of \(type)"
    return DecodingError.dataCorrupted(
      .init(codingPath: decoder.codingPath, debugDescription: description))
  }
}
