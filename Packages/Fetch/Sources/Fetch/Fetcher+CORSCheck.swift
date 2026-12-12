extension Fetcher {
  /// "CORS check": whether `response`'s `Access-Control-Allow-Origin` (and, for a request
  /// with credentials, `Access-Control-Allow-Credentials`) lets `request`'s origin read it.
  ///
  /// https://fetch.spec.whatwg.org/#cors-check
  static func passesCORSCheck(_ request: Request, _ response: Response) -> Bool {
    guard let origin = response.headerList.get("Access-Control-Allow-Origin") else {
      return false
    }
    let hasCredentials = request.credentialsMode == .include
    if !hasCredentials, origin == "*" { return true }
    guard serializedOrigin(request) == origin else { return false }
    if !hasCredentials { return true }
    return response.headerList.get("Access-Control-Allow-Credentials") == "true"
  }

  /// Main fetch step 14's CORS-exposed header-name list: the `Access-Control-Expose-Headers`
  /// names, or every name in the header list when they include `*` and the request is without
  /// credentials; none when the header is absent or does not parse.
  static func corsExposedHeaderNames(_ response: Response, _ request: Request) -> [String] {
    guard
      case .values(let names) = response.headerList.extractTokens("Access-Control-Expose-Headers")
    else { return [] }
    guard request.credentialsMode != .include, names.contains("*") else { return names }
    var unique: [String] = []
    for header in response.headerList
    where !unique.contains(where: { HTTPByte.caseInsensitiveEquals($0, header.name) }) {
      unique.append(header.name)
    }
    return unique
  }

  /// Whether main fetch step 12 needs a CORS-preflight fetch for `request`: its
  /// use-CORS-preflight flag, or an unsafe request with a method or headers outside the
  /// CORS-safelist.
  static func needsCORSPreflight(_ request: Request) -> Bool {
    if request.usesCORSPreflight { return true }
    guard request.isUnsafeRequest else { return false }
    return !request.method.isCORSSafelisted
      || !request.headerList.corsUnsafeRequestHeaderNames.isEmpty
  }
}
