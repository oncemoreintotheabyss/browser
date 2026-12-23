import WebURL

extension Fetcher {
  /// "HTTP-network-or-cache fetch": the request headers the standard adds, cookies and
  /// `Authorization`, then the HTTP cache or the network. A 401 is fetched again with
  /// credentials (`isAuthenticationFetch`), and a 421 once more on a new connection
  /// (`isNewConnectionFetch`). Keepalive quotas are a seam.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func httpNetworkOrCacheFetch(
    _ request: Request, isAuthenticationFetch: Bool = false, isNewConnectionFetch: Bool = false
  ) async -> Response {
    var httpRequest = request
    httpRequest.forcesNewConnection = isNewConnectionFetch
    appendRequestHeaders(&httpRequest)
    let includeCredentials = Self.includesCredentials(httpRequest)
    var sent: ServerCredential?
    if includeCredentials {
      await appendCookie(&httpRequest)
      sent = appendAuthorization(&httpRequest, isAuthenticationFetch: isAuthenticationFetch)
    }
    var response = await cacheOrNetworkFetch(&httpRequest, includeCredentials: includeCredentials)
    if response.isNetworkError { return response }
    // A body is always bytes here, so it can always be sent again.
    if let answered = await answerUnauthorized(
      response, to: request, sent: sent, isAuthenticationFetch: isAuthenticationFetch)
    {
      return answered
    }
    if response.status == 421, !isNewConnectionFetch {
      if Task.isCancelled {
        return .networkError(NetworkError(.cancelled, "the fetch was cancelled"))
      }
      return await httpNetworkOrCacheFetch(
        request, isAuthenticationFetch: isAuthenticationFetch, isNewConnectionFetch: true)
    }
    if isAuthenticationFetch { createAuthenticationEntry(sent, for: request, response: response) }
    response.urlList = httpRequest.urlList
    response.requestIncludesCredentials = includeCredentials
    return response
  }

  /// The headers added before credentials: `Content-Length`, `Referer`, `Origin`, fetch
  /// metadata, `User-Agent`, `Accept-Language`, the cache mode's, and `Accept-Encoding`.
  func appendRequestHeaders(_ httpRequest: inout Request) {
    Self.appendContentLength(&httpRequest)
    if case .url(let referrer) = httpRequest.referrer {
      httpRequest.headerList.append(name: "Referer", value: referrer.serialized)
    }
    Self.appendOrigin(&httpRequest)
    Self.appendFetchMetadata(&httpRequest)
    if !httpRequest.headerList.contains("User-Agent") {
      httpRequest.headerList.append(name: "User-Agent", value: userAgent)
    }
    // Fetch step 13, here so that it does not count toward the CORS-safelist's 1,024 bytes.
    if let acceptLanguage, !httpRequest.headerList.contains("Accept-Language") {
      httpRequest.headerList.append(name: "Accept-Language", value: acceptLanguage)
    }
    Self.appendCacheHeaders(&httpRequest)
    Self.appendAcceptSignature(to: &httpRequest)
    if httpRequest.headerList.contains("Range") {
      httpRequest.headerList.append(name: "Accept-Encoding", value: "identity")
    }
    // "Modify httpRequest's header list per HTTP": the codings decoded here.
    if !httpRequest.headerList.contains("Accept-Encoding") {
      httpRequest.headerList.append(
        name: "Accept-Encoding", value: ContentCoding.acceptEncodingValue)
    }
  }

  /// Steps 5 to 9: `Content-Length` for a body, and `0` for a `POST` or `PUT` without one.
  static func appendContentLength(_ request: inout Request) {
    var value: String?
    let emptyBodyMethods: Set<Method> = ["POST", "PUT"]
    if request.body == nil, emptyBodyMethods.contains(request.method) {
      value = "0"
    }
    if let body = request.body { value = String(body.count) }
    if let value { request.headerList.append(name: "Content-Length", value: value) }
  }

  /// "Append a request `Origin` header".
  ///
  /// https://fetch.spec.whatwg.org/#append-a-request-origin-header
  static func appendOrigin(_ request: inout Request) {
    guard case .origin(let origin) = request.origin, var serialized = serializedOrigin(request)
    else { return }
    let originModes: Set<RequestMode> = [.webSocket, .webTransport]
    if request.responseTainting == .cors || originModes.contains(request.mode) {
      request.headerList.append(name: "Origin", value: serialized)
      return
    }
    guard request.method != .get, request.method != .head else { return }
    if request.mode != .cors {
      switch request.referrerPolicy {
      case .noReferrer:
        serialized = "null"
      case .noReferrerWhenDowngrade, .strictOrigin, .strictOriginWhenCrossOrigin:
        if case .tuple(let scheme, _, _) = origin, scheme == "https",
          request.currentURL.scheme != "https"
        {
          serialized = "null"
        }
      case .sameOrigin:
        if !SameOrigin.check(origin, request.currentURL.origin) { serialized = "null" }
      default:
        break
      }
    }
    request.headerList.append(name: "Origin", value: serialized)
  }

  /// "Byte-serializing a request origin": "null" when the redirect-taint is not
  /// "same-origin", the origin's serialization otherwise; `nil` while the origin is "client".
  ///
  /// https://fetch.spec.whatwg.org/#byte-serializing-a-request-origin
  static func serializedOrigin(_ request: Request) -> String? {
    guard case .origin(let origin) = request.origin else { return nil }
    return isRedirectTainted(request) ? "null" : origin.serialized
  }

  /// Whether the request's redirect-taint is not "same-origin": some URL in its URL list is of
  /// another origin than the one before it, and the request's origin is not the same as that
  /// earlier one either.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-tainted-origin
  static func isRedirectTainted(_ request: Request) -> Bool {
    for (lastURL, url) in zip(request.urlList, request.urlList.dropFirst())
    where !SameOrigin.check(url.origin, lastURL.origin)
      && !SameOrigin.check(request.origin, lastURL)
    {
      return true
    }
    return false
  }

  /// Steps 16 to 18 and 25, the cache mode's request headers. With no HTTP cache, only the
  /// modes a caller chose add them.
  static func appendCacheHeaders(_ request: inout Request) {
    let conditionalNames = [
      "If-Modified-Since", "If-None-Match", "If-Unmodified-Since", "If-Match", "If-Range",
    ]
    if request.cacheMode == .default, conditionalNames.contains(where: request.headerList.contains)
    {
      request.cacheMode = .noStore
    }
    if request.cacheMode == .noCache, !request.headerList.contains("Cache-Control") {
      request.headerList.append(name: "Cache-Control", value: "max-age=0")
    }
    if request.cacheMode == .noStore || request.cacheMode == .reload {
      if !request.headerList.contains("Pragma") {
        request.headerList.append(name: "Pragma", value: "no-cache")
      }
      if !request.headerList.contains("Cache-Control") {
        request.headerList.append(name: "Cache-Control", value: "no-cache")
      }
    }
  }
}
