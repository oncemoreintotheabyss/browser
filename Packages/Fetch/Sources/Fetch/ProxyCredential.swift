import Foundation

/// A user name and password for a proxy that asks for them.
public struct ProxyCredential: Sendable, Hashable {
  public var user: String
  public var password: String

  public init(user: String, password: String) {
    self.user = user
    self.password = password
  }

  /// `Proxy-Authorization`'s value for the Basic scheme: the user and password joined by a
  /// colon, as UTF-8, in base64 (RFC 7617 section 2, with the `UTF-8` charset).
  var basicAuthorization: String {
    let userPass = Data("\(user):\(password)".utf8)
    return "Basic \(userPass.base64EncodedString())"
  }
}

/// Where Fetch gets credentials for a proxy that answers 407 Proxy Authentication Required:
/// the browser, which looks in the Keychain and asks the user. Fetch keeps what it is given for
/// each proxy and sends it with every request after.
///
/// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
public protocol ProxyCredentialProvider: Sendable {
  /// Credentials for `proxy`, which answered 407 with `challenges`. `rejected` is the
  /// credential it just refused, nil when none was sent. Nil gives up, and the 407 is the
  /// response.
  func credential(
    for proxy: ProxyServer, challenges: [AuthenticationChallenge], rejected: ProxyCredential?
  ) async -> ProxyCredential?

  /// `proxy` let a request with `credential` through, the first time it does: the moment to
  /// offer to save it.
  func accept(_ credential: ProxyCredential, for proxy: ProxyServer) async
}
