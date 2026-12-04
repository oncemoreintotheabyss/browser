/// A list of hosts the browser ships as Known HSTS Hosts before it has ever visited them (RFC
/// 6797 section 12.3). This package bundles none: the browser supplies one, or uses
/// `EmptyHSTSPreloadList`.
///
/// https://www.rfc-editor.org/rfc/rfc6797.html#section-12.3
public protocol HSTSPreloadList: Sendable {
  /// The preloaded entry for exactly `host` (ASCII lowercase, no trailing dot), if any.
  func entry(forHost host: String) -> HSTSPreloadEntry?
}

/// One preloaded host and whether its subdomains are included.
public struct HSTSPreloadEntry: Sendable, Hashable {
  public var host: String
  public var includeSubDomains: Bool

  public init(host: String, includeSubDomains: Bool) {
    self.host = host
    self.includeSubDomains = includeSubDomains
  }
}

/// A preload list with no hosts.
public struct EmptyHSTSPreloadList: HSTSPreloadList {
  public init() {}

  public func entry(forHost host: String) -> HSTSPreloadEntry? {
    nil
  }
}

/// A preload list held in memory, from entries the browser read from wherever it keeps them.
public struct InMemoryHSTSPreloadList: HSTSPreloadList {
  private let entries: [String: HSTSPreloadEntry]

  public init(_ entries: [HSTSPreloadEntry]) {
    self.entries = Dictionary(entries.map { ($0.host, $0) }) { first, _ in first }
  }

  public func entry(forHost host: String) -> HSTSPreloadEntry? {
    entries[host]
  }
}
