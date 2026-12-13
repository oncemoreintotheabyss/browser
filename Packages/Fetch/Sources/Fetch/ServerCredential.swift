import Foundation
import WebURL

/// A user name and password for a server that answers 401 Unauthorized.
public struct ServerCredential: Sendable, Hashable {
  public var user: String
  public var password: String

  public init(user: String, password: String) {
    self.user = user
    self.password = password
  }

  /// The credentials a URL includes, percent-decoded; nil when it includes none.
  init?(url: WebURL) {
    guard url.includesCredentials else { return nil }
    user = url.username.removingPercentEncoding ?? url.username
    password = url.password.removingPercentEncoding ?? url.password
  }

  /// `Authorization`'s value for the Basic scheme: the user and password joined by a colon, as
  /// UTF-8, in base64 (RFC 7617 section 2, with the `UTF-8` charset).
  var basicAuthorization: String {
    let userPass = Data("\(user):\(password)".utf8)
    return "Basic \(userPass.base64EncodedString())"
  }

  /// `Authorization`'s value for a request to `url` with `method`: a Digest hash when
  /// `challenge` is a Digest challenge answered, with its nonce counted `nonceCount` times;
  /// Basic otherwise.
  func authorization(
    answering challenge: AuthenticationChallenge?, method: String, url: WebURL, nonceCount: Int
  ) -> String {
    guard let challenge,
      let digest = DigestAuthorization(
        challenge: challenge, user: user, password: password, method: method,
        uri: HTTP1Request.target(of: url, isAbsoluteForm: false), nonceCount: nonceCount,
        clientNonce: DigestAuthorization.clientNonce())
    else { return basicAuthorization }
    return digest.value
  }
}

/// Where Fetch gets credentials for a server that answers 401 Unauthorized: the browser, which
/// looks in the Keychain and prompts the user in the request's traversable for user prompts.
/// Fetch keeps what gets through as an authentication entry for the origin and sends it with
/// every request there after.
///
/// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
public protocol ServerCredentialProvider: Sendable {
  /// Credentials for `url`, which answered 401 with `challenges`. `rejected` is the credential
  /// it just refused, nil when none was sent. Nil gives up, and the 401 is the response.
  func credential(
    for url: WebURL, challenges: [AuthenticationChallenge], rejected: ServerCredential?
  ) async -> ServerCredential?

  /// `origin` let a request with `credential` through, the first time it does: the moment to
  /// offer to save it.
  func accept(_ credential: ServerCredential, for origin: WebURL.Origin) async
}
