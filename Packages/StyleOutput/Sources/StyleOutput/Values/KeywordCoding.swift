/// Helpers for values whose JSON form is either a CSS keyword (a string) or
/// something else (a number or an object).
enum KeywordCoding {
  /// The string the decoder holds, or nil when it holds anything else.
  static func keyword(from decoder: any Decoder) -> String? {
    try? decoder.singleValueContainer().decode(String.self)
  }

  /// The number the decoder holds, or nil when it holds anything else.
  static func number(from decoder: any Decoder) -> Double? {
    try? decoder.singleValueContainer().decode(Double.self)
  }

  /// Writes a keyword as a bare string.
  static func encode(keyword: String, to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(keyword)
  }

  /// The error for a keyword the type being decoded does not have.
  static func unknown(
    _ keyword: String,
    for type: Any.Type,
    in decoder: any Decoder
  ) -> DecodingError {
    let context = DecodingError.Context(
      codingPath: decoder.codingPath,
      debugDescription: "\"\(keyword)\" is not a keyword of \(type)"
    )
    return DecodingError.dataCorrupted(context)
  }
}
