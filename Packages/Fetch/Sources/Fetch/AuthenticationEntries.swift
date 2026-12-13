import Synchronization
import WebURL

/// The authentication entries (Fetch's term) credentials that got through become, shared by a
/// fetcher's copies. Clear them with cookies. Fetch keeps one per origin; this keeps one per
/// realm's protection space (RFC 9110 section 11.5), as browsers do: the origin, and the paths
/// at or under the directory of the URL challenged, so a second realm on an origin does not
/// get the first's credentials. An entry holds the Digest challenge it answered, so each
/// request is hashed with the server's nonce.
///
/// https://fetch.spec.whatwg.org/#authentication-entry
public final class AuthenticationEntries: Sendable {
  private struct Entry {
    var credential: ServerCredential
    var realm: String?
    /// The path, up to and including its last `/`, that the entry covers and everything under.
    var directory: String
    /// The Digest challenge answered, nil for Basic.
    var digest: AuthenticationChallenge?
    /// How many requests have answered `digest`'s nonce.
    var nonceCount: Int
  }

  /// A request's `Authorization` value, and the credential it was made from.
  struct Authorization {
    var credential: ServerCredential
    var value: String
  }

  /// Entries by serialized origin.
  private let entries = Mutex<[String: [Entry]]>([:])

  public init() {}

  /// What to send with a request to `url` with `method`: the entry with the deepest directory
  /// over `url`'s path, if there is one. Counts a Digest entry's nonce once more.
  func authorization(for url: WebURL, method: String) -> Authorization? {
    guard let key = Self.key(for: url) else { return nil }
    let path = url.path.serialized
    return entries.withLock { entries in
      guard var list = entries[key],
        let index = list.indices.filter({ path.hasPrefix(list[$0].directory) })
          .max(by: { list[$0].directory.count < list[$1].directory.count })
      else { return nil }
      list[index].nonceCount += 1
      entries[key] = list
      let entry = list[index]
      let value = entry.credential.authorization(
        answering: entry.digest, method: method, url: url, nonceCount: entry.nonceCount)
      return Authorization(credential: entry.credential, value: value)
    }
  }

  /// Keeps `credential`, which answered `challenge` (nil when it was sent unasked) for `url`,
  /// as the entry for that realm. A realm's entry already kept widens to cover both
  /// directories. Whether it is new: not the credential the realm's entry already held. An
  /// opaque origin keeps none.
  func store(
    _ credential: ServerCredential, answering challenge: AuthenticationChallenge?, for url: WebURL
  ) -> Bool {
    guard let key = Self.key(for: url) else { return false }
    let digest = challenge.flatMap { DigestAuthorization.canAnswer($0) ? $0 : nil }
    var entry = Entry(
      credential: credential, realm: challenge?.realm, directory: Self.directory(of: url),
      digest: digest, nonceCount: digest == nil ? 0 : 1)
    return entries.withLock { entries in
      var list = entries[key] ?? []
      guard let index = list.firstIndex(where: { $0.realm == entry.realm }) else {
        entries[key] = list + [entry]
        return true
      }
      let isNew = list[index].credential != credential
      entry.directory = Self.commonDirectory(list[index].directory, entry.directory)
      list[index] = entry
      entries[key] = list
      return isNew
    }
  }

  /// Forgets every entry, as clearing cookies does.
  public func removeAll() {
    entries.withLock { $0.removeAll() }
  }

  /// The serialized origin of `url`, nil when it is opaque.
  private static func key(for url: WebURL) -> String? {
    guard case .tuple = url.origin else { return nil }
    return url.origin.serialized
  }

  /// `url`'s path up to and including its last `/`.
  private static func directory(of url: WebURL) -> String {
    let path = url.path.serialized
    guard let slash = path.lastIndex(of: "/") else { return "/" }
    return String(path[...slash])
  }

  /// The deepest directory both `first` and `second` are at or under.
  private static func commonDirectory(_ first: String, _ second: String) -> String {
    let shared = String(zip(first, second).prefix { $0 == $1 }.map(\.0))
    guard let slash = shared.lastIndex(of: "/") else { return "/" }
    return String(shared[...slash])
  }
}
