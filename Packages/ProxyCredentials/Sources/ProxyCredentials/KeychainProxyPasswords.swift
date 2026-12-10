public import Fetch
import Foundation
import Security

/// Proxy passwords in the Keychain, as internet-password items for an HTTP proxy with Basic
/// authentication, by host, port, and realm (the item's security domain), as Safari keeps
/// them. A Keychain error reads as no password and saves nothing.
public struct KeychainProxyPasswords: ProxyPasswordStore {
  public init() {}

  public func password(for proxy: ProxyServer, realm: String?) async -> ProxyCredential? {
    var query = Self.query(for: proxy, realm: realm)
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    query[kSecReturnAttributes as String] = true
    query[kSecReturnData as String] = true
    var result: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
      let item = result as? [String: Any],
      let user = item[kSecAttrAccount as String] as? String,
      let data = item[kSecValueData as String] as? Data,
      let password = String(data: data, encoding: .utf8)
    else { return nil }
    return ProxyCredential(user: user, password: password)
  }

  public func save(_ credential: ProxyCredential, for proxy: ProxyServer, realm: String?) async {
    let query = Self.query(for: proxy, realm: realm)
    SecItemDelete(query as CFDictionary)
    var item = query
    item[kSecAttrAccount as String] = credential.user
    item[kSecValueData as String] = Data(credential.password.utf8)
    item[kSecAttrLabel as String] = "\(proxy.host) (proxy)"
    SecItemAdd(item as CFDictionary, nil)
  }

  /// The attributes that name a proxy's item: the class, server, port, protocol, scheme,
  /// and realm.
  private static func query(for proxy: ProxyServer, realm: String?) -> [String: Any] {
    var query: [String: Any] = [
      kSecClass as String: kSecClassInternetPassword,
      kSecAttrServer as String: proxy.host,
      kSecAttrPort as String: Int(proxy.port),
      kSecAttrProtocol as String: kSecAttrProtocolHTTPProxy,
      kSecAttrAuthenticationType as String: kSecAttrAuthenticationTypeHTTPBasic,
    ]
    if let realm { query[kSecAttrSecurityDomain as String] = realm }
    return query
  }
}
