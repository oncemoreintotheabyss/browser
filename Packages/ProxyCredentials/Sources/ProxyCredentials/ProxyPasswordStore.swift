public import Fetch

/// Saved proxy passwords, one per proxy and realm: the Keychain in the app
/// (`KeychainProxyPasswords`), memory in tests and private windows
/// (`InMemoryProxyPasswords`).
public protocol ProxyPasswordStore: Sendable {
  /// The password saved for `proxy` and `realm`, if any.
  func password(for proxy: ProxyServer, realm: String?) async -> ProxyCredential?

  /// Saves `credential` for `proxy` and `realm`, replacing what was there.
  func save(_ credential: ProxyCredential, for proxy: ProxyServer, realm: String?) async
}

/// Proxy passwords kept only while the store is.
public actor InMemoryProxyPasswords: ProxyPasswordStore {
  private struct Key: Hashable {
    var proxy: ProxyServer
    var realm: String?
  }

  private var passwords: [Key: ProxyCredential] = [:]

  public init() {}

  public func password(for proxy: ProxyServer, realm: String?) -> ProxyCredential? {
    passwords[Key(proxy: proxy, realm: realm)]
  }

  public func save(_ credential: ProxyCredential, for proxy: ProxyServer, realm: String?) {
    passwords[Key(proxy: proxy, realm: realm)] = credential
  }
}
