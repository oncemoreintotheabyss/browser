extension InfraValue {
  /// "Parse a JSON string to an Infra value": the value `string` holds as JSON text, or nil
  /// where `JSON.parse` would throw a SyntaxError. A map's array-index keys come first, from
  /// lowest to highest, as `JSON.parse` orders an object's properties.
  ///
  /// For "parse JSON bytes to an Infra value", UTF-8 decode the bytes with TextEncoding's
  /// `Encoding.utf8Decode(_:)` first.
  ///
  /// https://infra.spec.whatwg.org/#parse-a-json-string-to-an-infra-value
  public static func parseJSONString(_ string: String) -> InfraValue? {
    var parser = JSONTextParser(Array(string.utf16))
    return try? parser.parseText()
  }
}
