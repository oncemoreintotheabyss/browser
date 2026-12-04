import WebURL

/// A browser's Known HSTS Hosts (RFC 6797), usable from any actor. Fetch calls
/// `receive(_:for:overSecureTransport:)` with each response's `Strict-Transport-Security` field
/// values and `upgraded(_:)` on each request's current URL.
public protocol HSTSStore: Sendable {
  /// Processes a response's `Strict-Transport-Security` field values, one per field line, in
  /// order (8.1). Returns the entry stored, or nil when nothing was stored.
  @discardableResult
  func receive(_ fieldValues: [String], for url: WebURL, overSecureTransport: Bool) async throws
    -> HSTSEntry?

  /// Whether the host is a Known HSTS Host, from the store or the preload list (8.2).
  func isKnownHSTSHost(_ host: WebURL.Host?) async throws -> Bool

  /// Whether the host is on the preload list: Upgrade Insecure Requests' "preloadable HSTS
  /// host".
  func isPreloaded(_ host: WebURL.Host?) async -> Bool

  /// `url` with `https` when it is an `http` URL to a Known HSTS Host (8.3); otherwise `url`.
  func upgraded(_ url: WebURL) async throws -> WebURL

  /// The unexpired entries, in no particular order (the preload list is not included).
  func entries() async throws -> [HSTSEntry]

  /// Forgets a host: the user deleting its policy (12.5).
  func remove(host: String) async throws

  /// Forgets every host.
  func removeAll() async throws
}

/// A store that keeps its hosts in memory: for private browsing, and for tests.
public actor InMemoryHSTSStore: HSTSStore {
  private let policy: HSTSPolicy
  private let table = InMemoryHSTSTable()

  public init(
    clock: any HSTSClock = SystemHSTSClock(),
    preloadList: any HSTSPreloadList = EmptyHSTSPreloadList()
  ) {
    policy = HSTSPolicy(clock: clock, preloadList: preloadList)
  }

  @discardableResult
  public func receive(_ fieldValues: [String], for url: WebURL, overSecureTransport: Bool) throws
    -> HSTSEntry?
  {
    try policy.receive(fieldValues, for: url, overSecureTransport: overSecureTransport, in: table)
  }

  public func isKnownHSTSHost(_ host: WebURL.Host?) throws -> Bool {
    try policy.isKnownHSTSHost(host, in: table)
  }

  public func isPreloaded(_ host: WebURL.Host?) -> Bool {
    policy.isPreloaded(host)
  }

  public func upgraded(_ url: WebURL) throws -> WebURL {
    try policy.upgraded(url, in: table)
  }

  public func entries() throws -> [HSTSEntry] {
    try policy.entries(in: table)
  }

  public func remove(host: String) {
    table.remove(host: host)
  }

  public func removeAll() {
    table.removeAll()
  }
}
