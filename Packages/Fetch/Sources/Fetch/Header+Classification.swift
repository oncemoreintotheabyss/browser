import Infra

/// The header classes Fetch names: forbidden and safelisted request-headers, and the lists of
/// names that redirects and filtered responses act on.
///
/// https://fetch.spec.whatwg.org/#terminology-headers
extension Header {
  /// "Forbidden request-header": names the user agent keeps control of, `Proxy-` and `Sec-`
  /// names, and method overrides naming a forbidden method.
  ///
  /// https://fetch.spec.whatwg.org/#forbidden-request-header
  public var isForbiddenRequestHeader: Bool {
    let lowercasedName = name.asciiLowercased()
    if Self.forbiddenRequestNames.contains(lowercasedName) { return true }
    let forbiddenPrefixes = ["proxy-", "sec-"]
    if forbiddenPrefixes.contains(where: { $0.isCodeUnitPrefix(of: lowercasedName) }) {
      return true
    }
    if Self.methodOverrideNames.contains(lowercasedName) {
      return HeaderValueSplitter.split(value).contains { Method($0).isForbidden }
    }
    return false
  }

  /// "Forbidden response-header name": `Set-Cookie` and `Set-Cookie2`.
  ///
  /// https://fetch.spec.whatwg.org/#forbidden-response-header-name
  public static func isForbiddenResponseName(_ name: String) -> Bool {
    ["set-cookie", "set-cookie2"].contains(name.asciiLowercased())
  }

  /// "Request-body-header name": the headers a redirect that drops the body also drops.
  ///
  /// https://fetch.spec.whatwg.org/#request-body-header-name
  public static let requestBodyNames = [
    "Content-Encoding", "Content-Language", "Content-Location", "Content-Type",
  ]

  /// "CORS non-wildcard request-header name": `Authorization`, which a cross-origin redirect
  /// drops.
  ///
  /// https://fetch.spec.whatwg.org/#cors-non-wildcard-request-header-name
  public static let corsNonWildcardNames = ["Authorization"]

  /// "Privileged no-CORS request-header name".
  ///
  /// https://fetch.spec.whatwg.org/#privileged-no-cors-request-header-name
  public static func isPrivilegedNoCORSName(_ name: String) -> Bool {
    name.asciiLowercased() == "range"
  }

  /// "No-CORS-safelisted request-header name".
  ///
  /// https://fetch.spec.whatwg.org/#no-cors-safelisted-request-header-name
  public static func isNoCORSSafelistedRequestName(_ name: String) -> Bool {
    ["accept", "accept-language", "content-language", "content-type"]
      .contains(name.asciiLowercased())
  }

  /// "No-CORS-safelisted request-header".
  ///
  /// https://fetch.spec.whatwg.org/#no-cors-safelisted-request-header
  public var isNoCORSSafelistedRequestHeader: Bool {
    Self.isNoCORSSafelistedRequestName(name) && isCORSSafelistedRequestHeader
  }

  /// "CORS-safelisted response-header name", given the CORS-exposed header-name list.
  ///
  /// https://fetch.spec.whatwg.org/#cors-safelisted-response-header-name
  public static func isCORSSafelistedResponseName(_ name: String, exposed: [String]) -> Bool {
    let safelisted = [
      "cache-control", "content-language", "content-length", "content-type", "expires",
      "last-modified", "pragma",
    ]
    if safelisted.contains(name.asciiLowercased()) { return true }
    return exposed.contains { exposedName in
      exposedName.isASCIICaseInsensitiveMatch(name) && !isForbiddenResponseName(exposedName)
    }
  }

  private static let forbiddenRequestNames: Set<String> = [
    "accept-charset", "accept-encoding", "access-control-request-headers",
    "access-control-request-method", "connection", "content-length", "cookie", "cookie2",
    "date", "dnt", "expect", "host", "keep-alive", "origin", "referer", "set-cookie", "te",
    "trailer", "transfer-encoding", "upgrade", "via",
  ]

  private static let methodOverrideNames: Set<String> = [
    "x-http-method", "x-http-method-override", "x-method-override",
  ]
}
