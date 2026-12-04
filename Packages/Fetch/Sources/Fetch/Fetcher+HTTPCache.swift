extension Fetcher {
  /// HTTP-network-or-cache fetch from "set httpCache to the result of determining the HTTP
  /// cache partition" to storing the response: a stored response if it may be used as it is,
  /// else the network, with a conditional request when a stored response needs validation.
  ///
  /// There is no client, so a stale-while-revalidate response is validated like any stale
  /// one (the standard serves it at once only for a request with a client). A network error
  /// is not stored.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func cacheOrNetworkFetch(_ httpRequest: inout Request, includeCredentials: Bool) async
    -> Response
  {
    guard let httpCache else {
      httpRequest.cacheMode = .noStore
      return await httpNetworkFetch(httpRequest, includeCredentials: includeCredentials)
    }
    let mode = httpRequest.cacheMode
    var storedResponse: StoredResponse?
    if mode != .noStore, mode != .reload {
      storedResponse = await httpCache.storedResponse(for: httpRequest)
      if let stored = storedResponse {
        let revalidates = stored.needsValidation && mode != .forceCache && mode != .onlyIfCached
        guard revalidates else { return stored.response }
        Self.appendValidators(of: stored.response, to: &httpRequest)
      }
    }
    if mode == .onlyIfCached {
      return .networkError("nothing is cached, and the cache mode is \"only-if-cached\"")
    }
    let forwardResponse = await httpNetworkFetch(
      httpRequest, includeCredentials: includeCredentials)
    if forwardResponse.isNetworkError { return forwardResponse }
    if !httpRequest.method.isSafe, (200...399).contains(forwardResponse.status) {
      await httpCache.invalidate(for: httpRequest, response: forwardResponse)
      storedResponse = nil
    }
    if let storedResponse, forwardResponse.status == 304 {
      return await httpCache.freshen(storedResponse, with: forwardResponse, for: httpRequest)
    }
    if mode == .noStore { return forwardResponse }
    return await httpCache.store(forwardResponse, for: httpRequest)
  }

  /// The conditional request headers for a stored response that needs validation: its
  /// `ETag` as `If-None-Match`, and its `Last-Modified` as `If-Modified-Since`.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-4.3.1
  static func appendValidators(of storedResponse: Response, to request: inout Request) {
    if let etag = storedResponse.headerList.get("ETag") {
      request.headerList.append(name: "If-None-Match", value: etag)
    }
    if let lastModified = storedResponse.headerList.get("Last-Modified") {
      request.headerList.append(name: "If-Modified-Since", value: lastModified)
    }
  }
}
