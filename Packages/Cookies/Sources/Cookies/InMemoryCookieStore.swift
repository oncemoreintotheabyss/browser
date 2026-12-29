import Synchronization

/// A cookie store that keeps its cookies in memory and forgets them when it
/// is released: for private browsing, and for other packages' tests.
public actor InMemoryCookieStore: SynchronousCookieStore {
  private let jar: CookieJar

  /// The table, behind a lock as well as the actor, so that a call that cannot wait for the
  /// actor is atomic against every other call too.
  private let table = Mutex(InMemoryCookieTable())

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

  @discardableResult
  public func receive(setCookie: String, for request: CookieRequest) throws -> Cookie? {
    try table.withLock { try jar.receive(setCookie: setCookie, for: request, in: $0) }
  }

  public func cookieString(for request: CookieRequest) throws -> String {
    try table.withLock { try jar.cookieString(for: request, in: $0) }
  }

  @discardableResult
  public nonisolated func receiveSynchronously(setCookie: String, for request: CookieRequest)
    throws -> Cookie?
  {
    try table.withLock { try jar.receive(setCookie: setCookie, for: request, in: $0) }
  }

  public nonisolated func cookieStringSynchronously(for request: CookieRequest) throws -> String {
    try table.withLock { try jar.cookieString(for: request, in: $0) }
  }

  public func cookieList(for request: CookieRequest) throws -> [Cookie] {
    try table.withLock { try jar.cookieList(for: request, in: $0) }
  }

  public func set(_ cookie: CookieInit, for request: CookieRequest) throws -> Bool {
    try table.withLock { try jar.set(cookie, for: request, in: $0) }
  }

  public func cookies() throws -> [Cookie] {
    try table.withLock { try jar.cookies(in: $0) }
  }

  public func endSession() {
    table.withLock { $0.removeSessionCookies() }
  }

  public func removeAll() {
    table.withLock { $0.removeAll() }
  }
}
