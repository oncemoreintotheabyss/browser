import Synchronization

@testable import Fetch

/// A fake `HTTPNetwork` for a server that challenges with Digest (RFC 7616) and Basic. It
/// answers 401 with both challenges, nonce `first-nonce`, to a request with no `Digest`
/// `Authorization`; with `stale=true` and nonce `second-nonce` to one that answers
/// `first-nonce` when `isNonceStale`; otherwise 200. It checks the user name, not the hash:
/// `DigestAuthorizationTests` checks that. Every request it is sent is kept in `requests`.
final class DigestServer: HTTPNetwork {
  private let sent = Mutex<[Request]>([])
  let isNonceStale: Bool

  init(isNonceStale: Bool = false) {
    self.isNonceStale = isNonceStale
  }

  var requests: [Request] { sent.withLock { $0 } }

  /// The `Authorization` value of each request, in order.
  var authorizations: [String?] { requests.map { $0.headerList.get("Authorization") } }

  func send(_ request: Request) async throws -> Response {
    sent.withLock { $0.append(request) }
    let authorization = request.headerList.get("Authorization") ?? ""
    guard authorization.hasPrefix("Digest username=\"user\"") else {
      return Self.challenge(nonce: "first-nonce", isStale: false)
    }
    if isNonceStale, authorization.contains("nonce=\"first-nonce\"") {
      return Self.challenge(nonce: "second-nonce", isStale: true)
    }
    return Response(status: 200, body: .bytes(Array("welcome".utf8)))
  }

  private static func challenge(nonce: String, isStale: Bool) -> Response {
    var headerList = HeaderList()
    headerList.append(name: "WWW-Authenticate", value: "Basic realm=\"digest\"")
    headerList.append(
      name: "WWW-Authenticate",
      value: "Digest realm=\"digest\", qop=\"auth\", algorithm=SHA-256, nonce=\"\(nonce)\", "
        + "opaque=\"opaque-value\"" + (isStale ? ", stale=true" : ""))
    return Response(status: 401, headerList: headerList, body: .bytes(Array("denied".utf8)))
  }
}
