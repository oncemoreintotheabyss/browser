import Synchronization
import WebURL

/// The authentication entries (Fetch's term) credentials that got through become: one per
/// origin, shared by a fetcher's copies. Clear them with cookies.
///
/// https://fetch.spec.whatwg.org/#authentication-entry
public final class AuthenticationEntries: Sendable {
  private let entries = Mutex<[String: ServerCredential]>([:])

  public init() {}

  /// The entry for `url`'s origin, if there is one.
  func credential(for url: WebURL) -> ServerCredential? {
    guard let key = Self.key(for: url) else { return nil }
    return entries.withLock { $0[key] }
  }

  /// Keeps `credential` as the entry for `url`'s origin. Whether it is new: not the credential
  /// the entry already held. An opaque origin keeps none.
  func store(_ credential: ServerCredential, for url: WebURL) -> Bool {
    guard let key = Self.key(for: url) else { return false }
    return entries.withLock { entries in
      let isNew = entries[key] != credential
      entries[key] = credential
      return isNew
    }
  }

  /// The serialized origin of `url`, nil when it is opaque.
  private static func key(for url: WebURL) -> String? {
    guard case .tuple = url.origin else { return nil }
    return url.origin.serialized
  }

  /// Forgets every entry, as clearing cookies does.
  public func removeAll() {
    entries.withLock { $0.removeAll() }
  }
}
