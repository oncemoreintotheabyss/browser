import Synchronization

/// The proxy-authentication entries (Fetch's term) the provider's credentials become, one per
/// proxy, kept as long as the network layer is, and shared by its copies. An entry holds the
/// challenge it answers, so a Digest entry can hash each request with the proxy's nonce.
///
/// https://fetch.spec.whatwg.org/#proxy-authentication-entry
final class ProxyAuthentication: Sendable {
  private struct Entry {
    var credential: ProxyCredential
    /// The Digest challenge answered, nil for Basic.
    var digest: AuthenticationChallenge?
    /// How many requests have answered `digest`'s nonce.
    var nonceCount = 0
    var isAccepted = false
  }

  /// A request's `Proxy-Authorization` value, and the credential it was made from.
  struct Authorization {
    var credential: ProxyCredential
    var value: String
  }

  let provider: any ProxyCredentialProvider
  private let entries = Mutex<[ProxyServer: Entry]>([:])

  init(provider: any ProxyCredentialProvider) {
    self.provider = provider
  }

  /// What to send `proxy` with a request whose method and target are `method` and `uri`, if
  /// it has an entry. Counts a Digest entry's nonce once more.
  func authorization(for proxy: ProxyServer, method: String, uri: String) -> Authorization? {
    entries.withLock { entries in
      guard var entry = entries[proxy] else { return nil }
      guard let challenge = entry.digest else {
        return Authorization(
          credential: entry.credential, value: entry.credential.basicAuthorization)
      }
      entry.nonceCount += 1
      entries[proxy] = entry
      let digest = DigestAuthorization(
        challenge: challenge, credential: entry.credential, method: method, uri: uri,
        nonceCount: entry.nonceCount, clientNonce: Self.clientNonce())
      return digest.map { Authorization(credential: entry.credential, value: $0.value) }
    }
  }

  /// Keeps `credential` as `proxy`'s entry, answering `challenge`.
  func store(
    _ credential: ProxyCredential, answering challenge: AuthenticationChallenge,
    for proxy: ProxyServer
  ) {
    let digest = challenge.isScheme("Digest") ? challenge : nil
    entries.withLock { entries in
      let isAccepted = entries[proxy].map { $0.isAccepted && $0.credential == credential } ?? false
      entries[proxy] = Entry(credential: credential, digest: digest, isAccepted: isAccepted)
    }
  }

  func forget(_ proxy: ProxyServer) {
    _ = entries.withLock { $0.removeValue(forKey: proxy) }
  }

  /// Notes that `proxy` let a request with `credential` through, telling the provider the
  /// first time, in a task of its own, so the response does not wait while it saves.
  func accept(_ credential: ProxyCredential, for proxy: ProxyServer) {
    let isNew = entries.withLock { entries in
      guard var entry = entries[proxy], entry.credential == credential, !entry.isAccepted else {
        return false
      }
      entry.isAccepted = true
      entries[proxy] = entry
      return true
    }
    guard isNew else { return }
    Task { [provider] in await provider.accept(credential, for: proxy) }
  }

  /// A Digest client nonce: 16 random bytes, in hex.
  private static func clientNonce() -> String {
    (0..<16).map { _ in
      let byte = UInt8.random(in: 0...255)
      return (byte < 16 ? "0" : "") + String(byte, radix: 16)
    }.joined()
  }
}
