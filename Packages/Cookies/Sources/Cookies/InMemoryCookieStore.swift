import Synchronization

/// A cookie store that keeps its cookies in memory and forgets them when it
/// is released: for private browsing, and for other packages' tests.
public actor InMemoryCookieStore: SynchronousCookieStore, ObservableCookieStore {
  private let jar: CookieJar

  /// The table, behind a lock as well as the actor, so that a call that cannot wait for the
  /// actor is atomic against every other call too.
  private let table = Mutex(InMemoryCookieTable())

  private let observers = CookieChangeObservers()

  /// - Parameters:
  ///   - clock: the source of the current time.
  ///   - publicSuffixList: the list whose suffixes may not hold cookies.
  ///   - limits: when to remove excess cookies.
  public init(
    clock: any CookieClock = SystemCookieClock(),
    publicSuffixList: PublicSuffixList = .bundled,
    limits: CookieStoreLimits = CookieStoreLimits()
  ) {
    jar = CookieJar(clock: clock, publicSuffixList: publicSuffixList, limits: limits)
  }

  public nonisolated func changes() -> AsyncStream<[CookieChange]> {
    observers.stream()
  }

  public nonisolated func observeChanges(
    _ observer: @escaping @Sendable ([CookieChange]) -> Void
  ) -> CookieChangeObservation {
    observers.observe(observer)
  }

  @discardableResult
  public func receive(setCookie: String, for request: CookieRequest) throws -> Cookie? {
    try changing { try jar.receive(setCookie: setCookie, for: request, in: $0) }
  }

  public func cookieString(for request: CookieRequest) throws -> String {
    try changing { try jar.cookieString(for: request, in: $0) }
  }

  @discardableResult
  public nonisolated func receiveSynchronously(setCookie: String, for request: CookieRequest)
    throws -> Cookie?
  {
    try changing { try jar.receive(setCookie: setCookie, for: request, in: $0) }
  }

  public nonisolated func cookieStringSynchronously(for request: CookieRequest) throws -> String {
    try changing { try jar.cookieString(for: request, in: $0) }
  }

  public func cookieList(for request: CookieRequest) throws -> [Cookie] {
    try changing { try jar.cookieList(for: request, in: $0) }
  }

  public func set(_ cookie: CookieInit, for request: CookieRequest) throws -> Bool {
    try changing { try jar.set(cookie, for: request, in: $0) }
  }

  public func cookies() throws -> [Cookie] {
    try changing { try jar.cookies(in: $0) }
  }

  // A table in memory never throws, so neither do these.

  public func endSession() {
    _ = try? changing { try $0.removeSessionCookies() }
  }

  public func removeAll() {
    _ = try? changing { try $0.removeAll() }
  }

  /// Runs `body` on the table, holding its lock, and tells the observers the changes it made.
  private nonisolated func changing<Result: Sendable>(
    _ body: (RecordingCookieTable<InMemoryCookieTable>) throws -> Result
  ) throws -> Result {
    try table.withLock { table in
      let recording = RecordingCookieTable(table)
      let result = try body(recording)
      observers.publish(recording.changes)
      return result
    }
  }
}
