extension MIMEType {
  /// Fetch's "extract a MIME type" from the value of a response's `Content-Type` headers, all
  /// of them joined by `, ` as a header list's "get" does. The last value that parses wins, and
  /// a `charset` from an earlier value with the same essence carries over. `nil` for failure.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-extract-mime-type
  public static func extract(fromContentType headerValue: String) -> MIMEType? {
    var charset: String?
    var essence: String?
    var mimeType: MIMEType?
    for value in splitHeaderValue(headerValue) {
      guard var candidate = MIMEType(parsing: value), candidate.essence != "*/*" else {
        continue
      }
      if candidate.essence != essence {
        charset = candidate["charset"]
        essence = candidate.essence
      } else if candidate["charset"] == nil, let charset {
        candidate.parameters.append(Parameter(name: "charset", value: charset))
      }
      mimeType = candidate
    }
    return mimeType
  }

  /// Fetch's "get, decode, and split" for a header value: split at commas outside quoted
  /// strings, with tabs and spaces trimmed from each piece.
  ///
  /// https://fetch.spec.whatwg.org/#header-value-get-decode-and-split
  public static func splitHeaderValue(_ input: String) -> [String] {
    var parser = MIMETypeParser(untrimmed: input)
    var values: [String] = []
    var temporaryValue: [Unicode.Scalar] = []
    while true {
      temporaryValue += parser.collect { $0 != "\"" && $0 != "," }
      if !parser.isPastEnd, parser.input[parser.position] == "\"" {
        let start = parser.position
        _ = parser.collectHTTPQuotedString()
        temporaryValue += parser.input[start..<parser.position]
        if !parser.isPastEnd { continue }
      }
      let isTabOrSpace = { (scalar: Unicode.Scalar) in scalar == "\t" || scalar == " " }
      let trimmed = temporaryValue.drop(while: isTabOrSpace).reversed().drop(while: isTabOrSpace)
      values.append(MIMETypeParser.string(trimmed.reversed()))
      temporaryValue = []
      if parser.isPastEnd { return values }
      parser.position += 1
    }
  }
}
