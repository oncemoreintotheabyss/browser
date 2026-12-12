import WebURL

@testable import WebSecurity

/// One subresource request of the security-features tests, run through main fetch's security
/// steps in order: upgrade-insecure-requests, the mixed content upgrade, the mixed content
/// request check, then each redirect the same way, then the response check. wptserve's ports
/// are written out: a load succeeds only when a secure scheme reaches a secure port, as the
/// tests' "downgrade" origins rely on (`http://host:8443` only loads when upgraded).
///
/// https://github.com/web-platform-tests/wpt/blob/master/common/security-features/resources/common.sub.js
struct SecurityFeaturesFetch {
  enum Outcome: Equatable {
    case blocked
    case loaded(upgraded: Bool)
  }

  static let document = WebURL("https://web-platform.test:8443/mixed-content/test.html")!

  static let origins: [String: String] = [
    "same-https": "https://web-platform.test:8443",
    "same-http": "http://web-platform.test:8000",
    "cross-https": "https://not-web-platform.test:8443",
    "cross-http": "http://not-web-platform.test:8000",
    "same-wss": "wss://web-platform.test:8667",
    "same-ws": "ws://web-platform.test:8666",
    "cross-wss": "wss://not-web-platform.test:8667",
    "cross-ws": "ws://not-web-platform.test:8666",
    "same-http-downgrade": "http://web-platform.test:8443",
    "cross-http-downgrade": "http://not-web-platform.test:8443",
    "same-ws-downgrade": "ws://web-platform.test:8667",
    "cross-ws-downgrade": "ws://not-web-platform.test:8667",
  ]

  static let securePorts: Set<UInt16> = [8443, 8667]

  var mixedContent = MixedContent(clientOrigin: document.origin)
  var insecureRequests = InsecureRequestsPolicy()

  /// Fetches the subresource at `origin` with `redirection` ("no-redirect", "keep-scheme",
  /// "swap-scheme", or "downgrade").
  func fetch(_ subresource: Subresource, origin: String, redirection: String) -> Outcome? {
    guard let base = Self.origins[origin],
      var url = WebURL(base + "/common/security-features/subresource/x")
    else { return nil }

    let original = url
    var redirects = redirection == "no-redirect" ? 0 : 1
    while true {
      url = upgraded(url, subresource)
      if mixedContent.shouldBlockRequest(
        currentURL: url,
        destination: subresource.destination,
        isTopLevelNavigation: false
      ) {
        return .blocked
      }
      guard redirects > 0 else { break }

      redirects -= 1
      guard let target = Self.redirect(url, redirection) else { return .blocked }

      url = target
    }
    if mixedContent.shouldBlockResponse(
      responseURL: url, destination: subresource.destination, isTopLevelNavigation: false)
    {
      return .blocked
    }
    guard Self.isSecure(url.scheme) == Self.securePorts.contains(url.port ?? 0) else {
      return .blocked
    }

    return .loaded(upgraded: !Self.isSecure(original.scheme) && Self.isSecure(url.scheme))
  }

  /// A WebSocket's URL is fetched as `http` or `https`.
  private func upgraded(_ url: WebURL, _ subresource: Subresource) -> WebURL {
    var url = url
    if url.scheme == "ws" { url.attributes.protocol = "http" }
    if url.scheme == "wss" { url.attributes.protocol = "https" }
    url = insecureRequests.upgraded(
      url, isNavigation: subresource.isNavigation, targetIsNested: true)
    return mixedContent.upgraded(
      url, destination: subresource.destination, initiator: subresource.initiator)
  }

  /// `subresource.py`'s redirect targets.
  static func redirect(_ url: WebURL, _ redirection: String) -> WebURL? {
    var target = url
    switch redirection {
    case "keep-scheme":
      return target
    case "swap-scheme":
      target.attributes.protocol = isSecure(url.scheme) ? "http" : "https"
      target.attributes.port = "8443"
      return target
    case "downgrade":
      guard isSecure(url.scheme) else { return nil }

      target.attributes.protocol = "http"
      target.attributes.port = String(url.port ?? 443)
      return target
    default:
      return nil
    }
  }

  static func isSecure(_ scheme: String) -> Bool {
    scheme == "https" || scheme == "wss"
  }
}

/// A subresource kind of the security-features tests, as a request's destination and
/// initiator. Imports and worklets are scripts; `link-prefetch-tag` is a prefetch.
struct Subresource {
  var destination: RequestDestination
  var initiator: RequestInitiator = .none
  var isNavigation = false

  init?(_ name: String) {
    switch name {
    case "audio-tag": destination = .audio
    case "beacon", "fetch", "websocket", "xhr": destination = .none
    // `svg-a-tag` follows a link into an `<iframe>`.
    case "iframe-tag", "svg-a-tag":
      destination = .iframe
      isNavigation = true
    case "img-tag": destination = .image
    case "link-css-tag": destination = .style
    case "link-prefetch-tag":
      destination = .none
      initiator = .prefetch
    case "object-tag": destination = .object
    case "picture-tag":
      destination = .image
      initiator = .imageset
    case "sharedworker-classic", "sharedworker-module": destination = .sharedworker
    case "video-tag": destination = .video
    case "worker-classic", "worker-module": destination = .worker
    case "worklet-audio", "worklet-audio-import-data": destination = .audioworklet
    case "worklet-paint", "worklet-paint-import-data": destination = .paintworklet
    default:
      guard name.contains("import") || name.hasPrefix("worklet-") || name.hasPrefix("script-tag")
      else {
        return nil
      }

      destination = .script
    }
  }
}
