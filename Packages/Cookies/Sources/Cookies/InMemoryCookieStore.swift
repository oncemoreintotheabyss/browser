/// A cookie store that keeps its cookies in memory and forgets them when it
/// is released: for private browsing, and for other packages' tests.
public actor InMemoryCookieStore: CookieStore {
  private let jar: CookieJar
  private let table = InMemoryCookieTable()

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
    try jar.receive(setCookie: setCookie, for: request, in: table)
  }

  public func cookieString(for request: CookieRequest) throws -> String {
    try jar.cookieString(for: request, in: table)
  }

  public func cookieList(for request: CookieRequest) throws -> [Cookie] {
    try jar.cookieList(for: request, in: table)
  }

  public func set(_ cookie: CookieInit, for request: CookieRequest) throws -> Bool {
    try jar.set(cookie, for: request, in: table)
  }

  public func cookies() throws -> [Cookie] {
    try jar.cookies(in: table)
  }

  public func endSession() {
    table.removeSessionCookies()
  }

  public func removeAll() {
    table.removeAll()
  }
}
