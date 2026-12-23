import MIMESniffing
import WebURL

extension Fetcher {
  /// "Main fetch". The filtering of step 14 is applied after the steps that change the
  /// internal response, and step 22's integrity check after that.
  ///
  /// https://fetch.spec.whatwg.org/#concept-main-fetch
  func mainFetch(_ request: inout Request, isRecursive: Bool) async -> Response {
    var response: Response?
    if request.isLocalURLsOnly, !Self.isLocal(request.currentURL) {
      response = .networkError("only local URLs may be fetched")
    }
    await applySecurityUpgrades(&request)
    if BadPort.isBlocked(request.currentURL) {
      response = .networkError("port \(request.currentURL.port ?? 0) is blocked")
    } else if let reason = await Self.securityBlockedReason(request) {
      response = .networkError(reason)
    }
    if request.referrerPolicy == .none {
      request.referrerPolicy =
        request.client?.referrerPolicy ?? request.policyContainerReferrerPolicy
    }
    if request.referrer != .noReferrer {
      request.referrer = Self.determineReferrer(request)
    }
    await upgradeKnownHSTSHost(&request)
    var fetched: Response
    if let response {
      fetched = response
    } else {
      fetched = await fetchForMode(&request)
    }
    if isRecursive { return fetched }
    if request.responseTainting == .opaque, !fetched.isNetworkError,
      ["http", "https"].contains(request.currentURL.scheme)
    {
      fetched = await applyingOpaqueResponseBlocking(fetched)
    }
    if !fetched.isNetworkError, let reason = await Self.securityBlockedReason(fetched, for: request)
    {
      return Self.finish(.networkError(reason), for: request)
    }
    let checked = await Self.checkIntegrity(Self.finish(fetched, for: request), for: request)
    let digestChecked = await Self.checkUnencodedDigest(checked)
    return Self.checkSignatures(digestChecked, for: request)
  }

  /// Step 12: the fetch the request's mode and URL call for.
  private func fetchForMode(_ request: inout Request) async -> Response {
    let url = request.currentURL
    let isSameOriginBasic =
      (SameOrigin.check(request.origin, url) || request.namesOwnBlob)
      && request.responseTainting == .basic
    let basicModes: Set<RequestMode> = [.navigate, .webSocket, .webTransport]
    if isSameOriginBasic || url.scheme == "data" || basicModes.contains(request.mode) {
      request.responseTainting = .basic
      return await schemeFetch(&request)
    }
    switch request.mode {
    case .sameOrigin:
      return .networkError("a same-origin request to another origin")
    case .noCORS:
      guard request.redirectMode == .follow else {
        return .networkError("a no-cors request must follow redirects")
      }
      request.responseTainting = .opaque
      return await schemeFetch(&request)
    default:
      guard url.scheme == "http" || url.scheme == "https" else {
        return .networkError("\(url.scheme): URLs cannot be fetched with CORS")
      }
      request.responseTainting = .cors
      guard Self.needsCORSPreflight(request) else { return await httpFetch(&request) }
      let response = await httpFetch(&request, makeCORSPreflight: true)
      if response.isNetworkError { corsPreflightCache?.clear(for: request) }
      return response
    }
  }

  /// Steps 14 to 22, on a response from step 12.
  static func finish(_ fetched: Response, for request: Request) -> Response {
    guard !fetched.isNetworkError else {
      var error = fetched
      if error.urlList.isEmpty { error.urlList = request.urlList }
      return error
    }
    var internalResponse = fetched.unfiltered
    if internalResponse.urlList.isEmpty { internalResponse.urlList = request.urlList }
    if request.responseTainting == .cors {
      internalResponse.corsExposedHeaderNames = corsExposedHeaderNames(internalResponse, request)
    }
    if let reason = blockedReason(internalResponse, for: request) {
      return .networkError(reason)
    }
    let bodilessMethods: Set<Method> = ["HEAD", "CONNECT"]
    if bodilessMethods.contains(request.method) || Status.isNullBody(internalResponse.status) {
      internalResponse.body = nil
    }
    if fetched.internalResponse != nil {
      // Already filtered: an opaque-redirect filtered response from HTTP fetch.
      return Response(filtering: internalResponse, as: fetched.type)
    }
    switch request.responseTainting {
    case .basic: return Response(filtering: internalResponse, as: .basic)
    case .cors: return Response(filtering: internalResponse, as: .cors)
    case .opaque: return Response(filtering: internalResponse, as: .opaque)
    }
  }

  /// Step 20's checks that this package has: "should response to request be blocked due to
  /// its MIME type" and "due to nosniff". Mixed content and CSP are seams.
  ///
  /// https://fetch.spec.whatwg.org/#should-response-to-request-be-blocked-due-to-mime-type?
  /// https://fetch.spec.whatwg.org/#should-response-to-request-be-blocked-due-to-nosniff?
  static func blockedReason(_ response: Response, for request: Request) -> String? {
    let mimeType = response.mimeType
    if request.destination.isScriptLike, let essence = mimeType?.essence,
      essence == "text/csv" || ["audio/", "image/", "video/"].contains(where: essence.hasPrefix)
    {
      return "a script of type \(essence)"
    }
    guard response.isNoSniff else { return nil }
    if request.destination.isScriptLike, mimeType.map(\.isJavaScript) != true {
      return "nosniff: a script that is not a JavaScript MIME type"
    }
    if request.destination == .style, mimeType?.essence != "text/css" {
      return "nosniff: a style sheet that is not text/css"
    }
    return nil
  }

  /// A URL whose scheme is "about", "blob", or "data".
  ///
  /// https://fetch.spec.whatwg.org/#is-local
  static func isLocal(_ url: WebURL) -> Bool {
    ["about", "blob", "data"].contains(url.scheme)
  }

  /// Step 9, "determine request's referrer". "client" is the client's URL (for a srcdoc
  /// document, its nearest other ancestor's), or no referrer when there is no client or it is
  /// a document with an opaque origin.
  ///
  /// https://w3c.github.io/webappsec-referrer-policy/#determine-requests-referrer
  static func determineReferrer(_ request: Request) -> Referrer {
    let source: WebURL
    switch request.referrer {
    case .noReferrer: return .noReferrer
    case .client:
      guard let client = request.client else { return .noReferrer }
      // A document with an opaque origin sends none; a srcdoc document, its nearest other
      // ancestor's URL.
      if client.isWindow, case .opaque = client.origin { return .noReferrer }
      source = (client.isWindow ? client.srcdocAncestorURL : nil) ?? client.creationURL
    case .url(let url): source = url
    }
    let referrer = request.referrerPolicy.referrer(source: source, currentURL: request.currentURL)
    return referrer.map(Referrer.url) ?? .noReferrer
  }
}
