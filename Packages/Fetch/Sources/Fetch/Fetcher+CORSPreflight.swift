extension Fetcher {
  /// HTTP fetch step 4.1's conditions: the CORS-preflight cache has no entry for the
  /// request's method (when it needs one) or for one of its CORS-unsafe header names.
  func needsPreflightFetch(_ request: Request) -> Bool {
    let cache = corsPreflightCache
    let methodIsCovered = cache?.hasMethodMatch(request.method, for: request) == true
    if !methodIsCovered, !request.method.isCORSSafelisted || request.usesCORSPreflight {
      return true
    }
    return request.headerList.corsUnsafeRequestHeaderNames.contains { name in
      cache?.hasHeaderNameMatch(name, for: request) != true
    }
  }

  /// "CORS-preflight fetch": an `OPTIONS` request asking whether the server allows the
  /// request's method and CORS-unsafe headers; a network error unless it does. What it allows
  /// goes into the CORS-preflight cache.
  ///
  /// https://fetch.spec.whatwg.org/#cors-preflight-fetch-0
  func corsPreflightFetch(_ request: Request) async -> Response {
    var preflight = Request(url: request.url)
    preflight.urlList = request.urlList
    preflight.method = "OPTIONS"
    preflight.initiator = request.initiator
    preflight.destination = request.destination
    preflight.origin = request.origin
    preflight.referrer = request.referrer
    preflight.referrerPolicy = request.referrerPolicy
    preflight.mode = .cors
    preflight.responseTainting = .cors
    preflight.headerList.append(name: "Accept", value: "*/*")
    preflight.headerList.append(
      name: "Access-Control-Request-Method", value: request.method.rawValue)
    let unsafeNames = request.headerList.corsUnsafeRequestHeaderNames
    if !unsafeNames.isEmpty {
      preflight.headerList.append(
        name: "Access-Control-Request-Headers", value: unsafeNames.joined(separator: ","))
    }
    let response = await httpNetworkOrCacheFetch(preflight)
    guard !response.isNetworkError, Self.passesCORSCheck(request, response),
      Status.isOK(response.status)
    else {
      return .networkError("the CORS-preflight request was refused")
    }
    return allowedResponse(response, for: request)
  }

  /// Steps 7.1 to 7.14: the response when it allows the request, stored in the cache.
  private func allowedResponse(_ response: Response, for request: Request) -> Response {
    let headerList = response.headerList
    let methods = headerList.extractTokens("Access-Control-Allow-Methods")
    let headerNames = headerList.extractTokens("Access-Control-Allow-Headers")
    guard var allowedMethods = Self.list(methods), let allowedNames = Self.list(headerNames) else {
      return .networkError("the CORS-preflight response's allow lists do not parse")
    }
    if methods == .absent, request.usesCORSPreflight { allowedMethods = [request.method.rawValue] }
    if let reason = Self.refusal(request, methods: allowedMethods, headerNames: allowedNames) {
      return .networkError(reason)
    }
    corsPreflightCache?.store(
      methods: allowedMethods, headerNames: allowedNames, maxAge: Self.maxAge(headerList),
      for: request)
    return response
  }

  /// Steps 7.5 to 7.7: why the allowed methods and header names do not cover the request.
  static func refusal(_ request: Request, methods: [String], headerNames: [String]) -> String? {
    let hasCredentials = request.credentialsMode == .include
    let method = request.method
    if !methods.contains(method.rawValue), !method.isCORSSafelisted,
      hasCredentials || !methods.contains("*")
    {
      return "the CORS-preflight response does not allow \(method.rawValue)"
    }
    let allows = { (name: String) in
      headerNames.contains { HTTPByte.caseInsensitiveEquals($0, name) }
    }
    for header in request.headerList
    where Header.corsNonWildcardNames.contains(where: {
      HTTPByte.caseInsensitiveEquals($0, header.name)
    }) && !allows(header.name) {
      return "the CORS-preflight response does not allow \(header.name)"
    }
    for name in request.headerList.corsUnsafeRequestHeaderNames
    where !allows(name) && (hasCredentials || !headerNames.contains("*")) {
      return "the CORS-preflight response does not allow \(name)"
    }
    return nil
  }

  /// Steps 7.8 and 7.9: `Access-Control-Max-Age` in seconds, 5 when absent or invalid, at most
  /// the cache's limit.
  static func maxAge(_ headerList: HeaderList) -> Int {
    guard case .values(let values) = headerList.extractTokens("Access-Control-Max-Age"),
      values.count == 1, values[0].allSatisfy(\.isASCIIDigit)
    else { return 5 }
    // Digits too many for an `Int` are past the limit too.
    let seconds = Int(values[0]) ?? CORSPreflightCache.maxAgeLimit
    return min(seconds, CORSPreflightCache.maxAgeLimit)
  }

  /// Null as an empty list, failure as `nil`.
  private static func list(_ values: ExtractedHeaderValues) -> [String]? {
    switch values {
    case .absent: []
    case .failure: nil
    case .values(let values): values
    }
  }
}

extension Character {
  fileprivate var isASCIIDigit: Bool { isASCII && isNumber }
}
