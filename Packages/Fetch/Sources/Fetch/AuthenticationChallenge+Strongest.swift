import Infra

extension AuthenticationChallenge {
  /// The challenge to answer among `challenges`: the strongest one answered, as RFC 9110
  /// section 11.6.1 leaves to the client. Digest with SHA-256, then Digest with MD5, then
  /// Basic; nil when none is answered. It is the one Fetch answers a 407 with, so a
  /// `ProxyCredentialProvider` reads its realm.
  public static func strongest(in challenges: [AuthenticationChallenge])
    -> AuthenticationChallenge?
  {
    let digests = challenges.filter(DigestAuthorization.canAnswer)
    return digests.first { DigestAlgorithm(of: $0) == .sha256 } ?? digests.first
      ?? challenges.first { $0.isScheme("Basic") }
  }

  /// A Digest challenge's `stale=true`: the credential was right, only its nonce was old, so
  /// the request goes again with the new nonce and the same credential (RFC 7616 section 3.3).
  var isStale: Bool {
    guard isScheme("Digest"), let stale = parameters["stale"] else { return false }
    return stale.isASCIICaseInsensitiveMatch("true")
  }
}
