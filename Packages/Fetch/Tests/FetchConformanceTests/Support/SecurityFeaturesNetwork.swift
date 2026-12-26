import Synchronization
import WebURL

@testable import Fetch

/// A fake `HTTPNetwork` standing in for wptserve and the security-features tests'
/// `common/security-features/subresource/` handlers. A connection succeeds only when a secure
/// scheme reaches a secure port, as the tests' "downgrade" origins rely on
/// (`http://web-platform.test:8443` only loads when upgraded). A URL with a `redirection` query
/// redirects once, as `subresource.py` does, to the same path without it; every other URL
/// answers 200. Every request it is sent is kept in `requests`.
///
/// https://github.com/web-platform-tests/wpt/blob/master/common/security-features/subresource/subresource.py
final class SecurityFeaturesNetwork: HTTPNetwork {
  static let securePorts: Set<UInt16> = [8443, 8667]

  private let sent = Mutex<[Request]>([])

  var requests: [Request] { sent.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    sent.withLock { $0.append(request) }
    let url = request.currentURL
    guard (url.scheme == "https") == Self.securePorts.contains(url.port ?? 0) else {
      throw NetworkError(.secureConnectionFailed, "the scheme does not match the port")
    }
    var response = Response()
    guard let redirection = Self.redirection(of: url), let target = Self.target(url, redirection)
    else {
      response.status = 200
      return response
    }
    response.status = 302
    response.headerList.append(name: "Location", value: target.serialized)
    return response
  }

  /// A WebSocket's handshake is answered as any request: the tests ask only whether it would
  /// be blocked.
  func openWebSocket(_ request: Request) async throws -> Response {
    try await send(request)
  }

  static func redirection(of url: WebURL) -> String? {
    guard let query = url.query, query.hasPrefix("redirection=") else { return nil }
    return String(query.dropFirst("redirection=".count))
  }

  /// `subresource.py`'s redirect targets, without the query, so they load.
  static func target(_ url: WebURL, _ redirection: String) -> WebURL? {
    var target = url
    target.attributes.search = ""
    let isSecure = url.scheme == "https"
    switch redirection {
    case "keep-scheme":
      return target
    case "swap-scheme":
      target.attributes.protocol = isSecure ? "http" : "https"
      target.attributes.port = "8443"
      return target
    case "downgrade":
      guard isSecure else { return nil }

      target.attributes.protocol = "http"
      target.attributes.port = String(url.port ?? 443)
      return target
    default:
      return nil
    }
  }
}
