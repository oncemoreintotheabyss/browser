import WebURL

extension Fetcher {
  /// "HTTP fetch". Service workers and the TAO check are seams.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-fetch
  func httpFetch(_ request: inout Request, makeCORSPreflight: Bool = false) async -> Response {
    if makeCORSPreflight, needsPreflightFetch(request) {
      let preflightResponse = await corsPreflightFetch(request)
      if preflightResponse.isNetworkError { return preflightResponse }
    }
    if request.redirectMode == .follow { request.serviceWorkersMode = .none }
    let response = await httpNetworkOrCacheFetch(request)
    guard !response.isNetworkError else { return response }
    if request.responseTainting == .cors, !Self.passesCORSCheck(request, response.unfiltered) {
      return .networkError("the CORS check failed")
    }
    if Self.isBlockedByResourcePolicy(request, response.unfiltered) {
      return .networkError("blocked by Cross-Origin-Resource-Policy")
    }
    guard Status.isRedirect(response.status) else { return response }
    switch request.redirectMode {
    case .error:
      return .networkError("redirected, and the redirect mode is \"error\"")
    case .manual:
      // For a navigation, HTML follows the redirect itself from the unfiltered response.
      if request.mode == .navigate { return response }
      return Response(filtering: response, as: .opaqueRedirect)
    case .follow:
      return await httpRedirectFetch(&request, response: response)
    }
  }

  /// "HTTP-redirect fetch", steps 1 to 22. Timing info (steps 15 to 17) is not kept.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-redirect-fetch
  func httpRedirectFetch(_ request: inout Request, response: Response) async -> Response {
    let internalResponse = response.unfiltered
    let locationURL: WebURL
    switch internalResponse.locationURL(requestFragment: request.currentURL.fragment) {
    case .none: return response
    case .failure:
      return .networkError(NetworkError(.badServerResponse, "the Location header does not parse"))
    case .url(let url): locationURL = url
    }
    if let reason = Self.redirectRefusal(request, to: locationURL, status: internalResponse.status)
    {
      return .networkError(reason)
    }
    // The redirect's body is read to its end and dropped, so that its connection is free
    // for the next hop rather than held until the whole chain returns.
    _ = try? await internalResponse.body?.allBytes()
    request.redirectCount += 1
    Self.adjustForRedirect(&request, to: locationURL, status: internalResponse.status)
    request.urlList.append(locationURL)
    let policy = ReferrerPolicy(header: internalResponse.headerList)
    if policy != .none { request.referrerPolicy = policy }
    return await mainFetch(&request, isRecursive: request.redirectMode != .manual)
  }

  /// Steps 6, 7, and 9 to 11: why the redirect is a network error, or `nil`.
  static func redirectRefusal(_ request: Request, to locationURL: WebURL, status: Int) -> String? {
    if locationURL.scheme != "http" && locationURL.scheme != "https" {
      return "redirected to a \(locationURL.scheme): URL"
    }
    if request.redirectCount == 20 { return "more than 20 redirects" }
    if request.mode == .cors, locationURL.includesCredentials,
      !SameOrigin.check(request.origin, locationURL)
    {
      return "a CORS request redirected to a URL with credentials"
    }
    if request.responseTainting == .cors, locationURL.includesCredentials {
      return "a CORS response redirected to a URL with credentials"
    }
    // Step 11 is about a body whose source is null (a stream); a body here is always bytes.
    return nil
  }

  /// Steps 12 and 13: 301 and 302 turn `POST` into `GET`, and 303 turns anything but `GET`
  /// and `HEAD` into `GET`, dropping the body and its headers; another origin drops
  /// `Authorization`.
  static func adjustForRedirect(_ request: inout Request, to locationURL: WebURL, status: Int) {
    let method = request.method
    let isPostRedirectedByStatus = (status == 301 || status == 302) && method == .post
    let isSeeOther = status == 303 && method != .get && method != .head
    if isPostRedirectedByStatus || isSeeOther {
      request.method = .get
      request.body = nil
      for name in Header.requestBodyNames { request.headerList.delete(name) }
    }
    if !SameOrigin.check(request.currentURL.origin, locationURL.origin) {
      for name in Header.corsNonWildcardNames { request.headerList.delete(name) }
    }
  }
}
