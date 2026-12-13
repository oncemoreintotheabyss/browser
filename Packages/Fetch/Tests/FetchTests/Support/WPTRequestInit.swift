import WebURL

@testable import Fetch

/// The members of a `RequestInit` the ported tests pass to `fetch(input, init)`, as the
/// `Request` constructor reads them. The binding converts a body to bytes and a type ("extract
/// a body"); a port gives both.
///
/// https://fetch.spec.whatwg.org/#requestinit
struct WPTRequestInit {
  /// A body as "extract a body" gives it: the bytes, and the `Content-Type` it implies.
  struct Body {
    var bytes: [UInt8]
    var type: String?

    /// A string body: UTF-8, `text/plain;charset=UTF-8`.
    static func text(_ text: String) -> Body {
      Body(bytes: Array(text.utf8), type: "text/plain;charset=UTF-8")
    }
  }

  var method: String?
  var headers: [(name: String, value: String)] = []
  var body: Body?
  var mode: RequestMode = .cors
  var credentials: CredentialsMode = .sameOrigin
  var integrity = ""

  /// The `referrer` member: `""` for none, `about:client` for the page, or a URL.
  var referrer: String?
}

extension WPTPage {
  /// The request `new Request(input, requestInit)` makes, relative to the page; `nil` where
  /// the constructor throws a `TypeError`.
  ///
  /// https://fetch.spec.whatwg.org/#dom-request
  func request(_ input: String, _ requestInit: WPTRequestInit) -> Request? {
    guard var request = request(input, mode: requestInit.mode) else { return nil }
    request.credentialsMode = requestInit.credentials
    request.integrityMetadata = requestInit.integrity
    if let referrer = requestInit.referrer {
      guard let parsed = self.referrer(referrer) else { return nil }
      request.referrer = parsed
    }
    if let method = requestInit.method {
      guard let normalized = Method(normalizing: method), !normalized.isForbidden else {
        return nil
      }
      request.method = normalized
    }
    for header in requestInit.headers {
      guard append(header, to: &request) else { return nil }
    }
    if let body = requestInit.body {
      guard request.method != .get, request.method != .head else { return nil }
      request.body = body.bytes
      if let type = body.type, !request.headerList.contains("Content-Type") {
        request.headerList.append(name: "Content-Type", value: type)
      }
    }
    return request
  }

  /// Steps 17 and 18 of the constructor: `""` is no referrer; a URL of another origin, and
  /// `about:client`, is the client's.
  private func referrer(_ referrer: String) -> Referrer? {
    if referrer.isEmpty { return .noReferrer }
    guard let parsed = WebURL(referrer, base: url) else { return nil }
    // `about:client` has an opaque origin, which is never the page's.
    return SameOrigin.check(parsed.origin, url.origin) ? .url(parsed) : .url(url)
  }

  /// "Append" to a `Headers` whose guard is "request", or "request-no-cors" in mode
  /// "no-cors": `false` where it throws, and a forbidden header silently dropped.
  ///
  /// https://fetch.spec.whatwg.org/#concept-headers-append
  private func append(_ header: (name: String, value: String), to request: inout Request) -> Bool {
    let value = Header.normalize(header.value)
    guard Header.isName(header.name), Header.isValue(value) else { return false }
    let normalized = Header(name: header.name, value: value)
    if normalized.isForbiddenRequestHeader { return true }
    if request.mode == .noCORS {
      var combined = request.headerList
      combined.append(name: header.name, value: value)
      let joined = Header(name: header.name, value: combined.get(header.name) ?? value)
      if !joined.isNoCORSSafelistedRequestHeader { return true }
    }
    request.headerList.append(name: header.name, value: value)
    return true
  }
}
