import Cookies

/// The app's cookie store, which holds back every call until the launch
/// has decided whether the last session's cookies end.
///
/// The decision needs the settings, which are read asynchronously, while the
/// engines are made at once. Without the wait, a page loading in the first
/// instant after launch could send a session cookie from the run before.
struct SessionStartingCookieStore: CookieStore {
  let store: any CookieStore

  /// Ends the last session, or decides not to. Every call waits for it.
  let sessionStart: Task<Void, Never>

  @discardableResult
  func receive(setCookie: String, for request: CookieRequest) async throws -> Cookie? {
    await sessionStart.value
    return try await store.receive(setCookie: setCookie, for: request)
  }

  func cookieString(for request: CookieRequest) async throws -> String {
    await sessionStart.value
    return try await store.cookieString(for: request)
  }

  func cookieList(for request: CookieRequest) async throws -> [Cookie] {
    await sessionStart.value
    return try await store.cookieList(for: request)
  }

  func set(_ cookie: CookieInit, for request: CookieRequest) async throws -> Bool {
    await sessionStart.value
    return try await store.set(cookie, for: request)
  }

  func cookies() async throws -> [Cookie] {
    await sessionStart.value
    return try await store.cookies()
  }

  func endSession() async throws {
    await sessionStart.value
    try await store.endSession()
  }

  func removeAll() async throws {
    await sessionStart.value
    try await store.removeAll()
  }
}
