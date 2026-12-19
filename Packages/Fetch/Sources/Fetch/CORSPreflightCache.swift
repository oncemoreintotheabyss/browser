import Infra
import Synchronization

/// The CORS-preflight cache: which methods and header names a server's CORS-preflight
/// responses allowed, per network partition key, request origin, and URL, each until its
/// max-age runs out. Kept in memory, with a clock passed in.
///
/// https://fetch.spec.whatwg.org/#cors-preflight-cache
public final class CORSPreflightCache: Sendable {
  /// The imposed limit on max-age, Chromium's: two hours.
  static let maxAgeLimit = 7200

  /// A cache entry's key, credentials, method or header name, and when it runs out.
  struct Entry {
    var key: Key
    var hasCredentials: Bool
    var method: String?
    var headerName: String?
    var until: Duration
  }

  /// The network partition key, the byte-serialized origin, and the URL.
  struct Key: Hashable {
    var partition: String?
    var origin: String
    var url: String

    init?(_ request: Request) {
      guard let origin = Fetcher.serializedOrigin(request) else { return nil }
      partition = request.networkPartitionKey
      self.origin = origin
      url = request.currentURL.serialized
    }
  }

  private let entries = Mutex<[Entry]>([])
  private let uptime: @Sendable () -> Duration

  public init(uptime: (@Sendable () -> Duration)? = nil) {
    if let uptime {
      self.uptime = uptime
    } else {
      let start = ContinuousClock.now
      self.uptime = { ContinuousClock.now - start }
    }
  }

  /// "Method cache entry match": an entry for `method` or `*`.
  func hasMethodMatch(_ method: Method, for request: Request) -> Bool {
    matches(request) { $0.method == method.rawValue || $0.method == "*" }
  }

  /// "Header-name cache entry match": an entry for `name`, or `*` when `name` is not a CORS
  /// non-wildcard request-header name.
  func hasHeaderNameMatch(_ name: String, for request: Request) -> Bool {
    let isWildcardable = !Header.corsNonWildcardNames.contains {
      $0.isASCIICaseInsensitiveMatch(name)
    }
    return matches(request) { entry in
      guard let headerName = entry.headerName else { return false }
      return headerName.isASCIICaseInsensitiveMatch(name)
        || (headerName == "*" && isWildcardable)
    }
  }

  /// CORS-preflight fetch steps 7.11 to 7.14: each method and header name gets a new max-age,
  /// in its matching entry or a new one.
  func store(methods: [String], headerNames: [String], maxAge: Int, for request: Request) {
    guard let key = Key(request) else { return }
    let until = uptime() + .seconds(maxAge)
    let hasCredentials = request.credentialsMode == .include
    entries.withLock { entries in
      for method in methods {
        let index = entries.firstIndex { Self.matches($0, key, request) && $0.method == method }
        if let index {
          entries[index].until = until
        } else {
          entries.append(
            Entry(key: key, hasCredentials: hasCredentials, method: method, until: until))
        }
      }
      for name in headerNames {
        let index = entries.firstIndex {
          Self.matches($0, key, request)
            && $0.headerName.map { $0.isASCIICaseInsensitiveMatch(name) } == true
        }
        if let index {
          entries[index].until = until
        } else {
          entries.append(
            Entry(key: key, hasCredentials: hasCredentials, headerName: name, until: until))
        }
      }
    }
  }

  /// "Clear cache entries": every entry for the request's key, credentials or not.
  ///
  /// https://fetch.spec.whatwg.org/#concept-cache-clear
  func clear(for request: Request) {
    guard let key = Key(request) else { return }
    entries.withLock { $0.removeAll { $0.key == key } }
  }

  /// Whether an entry that has not run out matches the request and `condition`.
  private func matches(_ request: Request, where condition: (Entry) -> Bool) -> Bool {
    guard let key = Key(request) else { return false }
    let now = uptime()
    return entries.withLock { entries in
      entries.removeAll { $0.until <= now }
      return entries.contains { Self.matches($0, key, request) && condition($0) }
    }
  }

  /// "Cache entry match": the same key, and credentials, or none and a request without them.
  private static func matches(_ entry: Entry, _ key: Key, _ request: Request) -> Bool {
    entry.key == key && (entry.hasCredentials || request.credentialsMode != .include)
  }
}
