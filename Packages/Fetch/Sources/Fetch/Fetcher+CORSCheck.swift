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
