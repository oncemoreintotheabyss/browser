/// "Get, decode, and split" for a header value, and "collect an HTTP quoted string", over code
/// points that stand for bytes.
///
/// https://fetch.spec.whatwg.org/#header-value-get-decode-and-split
enum HeaderValueSplitter {
  /// The value split at commas outside quoted strings, each piece trimmed of tabs and spaces.
  static func split(_ value: String) -> [String] {
    let input = Array(value.unicodeScalars)
    var position = 0
    var values: [String] = []
    var temporaryValue: [Unicode.Scalar] = []
    while true {
      while position < input.count, input[position] != "\"", input[position] != "," {
        temporaryValue.append(input[position])
        position += 1
      }
      if position < input.count, input[position] == "\"" {
        temporaryValue += collectQuotedString(input, at: &position, extractingValue: false)
        if position < input.count { continue }
      }
      let trimmed = temporaryValue.drop(while: HTTPByte.isTabOrSpace)
        .reversed().drop(while: HTTPByte.isTabOrSpace).reversed()
      values.append(HTTPByte.string(trimmed))
      temporaryValue = []
      if position >= input.count { return values }
      position += 1
    }
  }

  /// "Collect an HTTP quoted string" from the `"` at `position`: the value inside the quotes
  /// with backslash escapes resolved, or with `extractingValue` false, the code points
  /// consumed, quotes and backslashes included.
  ///
  /// https://fetch.spec.whatwg.org/#collect-an-http-quoted-string
  static func collectQuotedString(
    _ input: [Unicode.Scalar],
    at position: inout Int,
    extractingValue: Bool
  ) -> [Unicode.Scalar] {
    let positionStart = position
    var value: [Unicode.Scalar] = []
    position += 1
    while true {
      while position < input.count, input[position] != "\"", input[position] != "\\" {
        value.append(input[position])
        position += 1
      }
      guard position < input.count else { break }
      let quoteOrBackslash = input[position]
      position += 1
      guard quoteOrBackslash == "\\" else { break }
      guard position < input.count else {
        value.append("\\")
        break
      }
      value.append(input[position])
      position += 1
    }
    return extractingValue ? value : Array(input[positionStart..<position])
  }
}
