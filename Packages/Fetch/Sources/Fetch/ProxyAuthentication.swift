import Synchronization

/// The proxy-authentication entries (Fetch's term) the provider's credentials become, one per
/// proxy, kept as long as the network layer is, and shared by its copies.
///
/// https://fetch.spec.whatwg.org/#proxy-authentication-entry
final class ProxyAuthentication: Sendable {
  private struct Entry {
    var credential: ProxyCredential
    var isAccepted = false
  }

  let provider: any ProxyCredentialProvider
  private let entries = Mutex<[ProxyServer: Entry]>([:])

  init(provider: any ProxyCredentialProvider) {
    self.provider = provider
  }

  /// The credential to send to `proxy`, if there is one.
  func credential(for proxy: ProxyServer) -> ProxyCredential? {
    entries.withLock { $0[proxy]?.credential }
  }

  func store(_ credential: ProxyCredential, for proxy: ProxyServer) {
    entries.withLock { $0[proxy] = Entry(credential: credential) }
  }

  func forget(_ proxy: ProxyServer) {
    _ = entries.withLock { $0.removeValue(forKey: proxy) }
  }

  /// Notes that `proxy` let a request with `credential` through, telling the provider the
  /// first time.
  func accept(_ credential: ProxyCredential, for proxy: ProxyServer) async {
    let isNew = entries.withLock { entries in
      guard var entry = entries[proxy], entry.credential == credential, !entry.isAccepted else {
        return false
      }
      entry.isAccepted = true
      entries[proxy] = entry
      return true
    }
    if isNew { await provider.accept(credential, for: proxy) }
  }
}
