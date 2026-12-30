import ScriptEngineInterface

/// The page's cookies as these tests need them: it keeps what it is given and answers at
/// once, matching cookies by name only. It rejects a set with an empty name as a `TypeError`
/// and a delete of `secret` as a `SecurityError`, so that both rejections reach the script.
@MainActor
final class FakeCookieStore: CookieStoreAccess {
  private(set) var sets: [ScriptCookieInit] = []
  private(set) var deletions: [ScriptCookieDeletion] = []
  private(set) var queries: [CookieStoreQuery] = []
  private var cookies: [ScriptCookie] = []
  private var observers: [@MainActor (ScriptCookieChanges) -> Void] = []

  func get(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<ScriptCookie?, CookieStoreRejection>) -> Void
  ) {
    queries.append(options)
    completion(.success(matching(options).first))
  }

  func getAll(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<[ScriptCookie], CookieStoreRejection>) -> Void
  ) {
    queries.append(options)
    completion(.success(matching(options)))
  }

  func set(
    _ cookie: ScriptCookieInit, completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    sets.append(cookie)
    guard !cookie.name.isEmpty else { return completion(.typeError("The name is empty.")) }
    cookies.removeAll { $0.name == cookie.name }
    cookies.append(ScriptCookie(name: cookie.name, value: cookie.value))
    completion(nil)
  }

  func delete(
    _ options: ScriptCookieDeletion,
    completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    deletions.append(options)
    guard options.name != "secret" else { return completion(.securityError("Not here.")) }
    cookies.removeAll { $0.name == options.name }
    completion(nil)
  }

  func observeChanges(_ handler: @escaping @MainActor (ScriptCookieChanges) -> Void) {
    observers.append(handler)
  }

  /// Tells every window that asked of a change, as the page's event loop would.
  func report(_ changes: ScriptCookieChanges) {
    for observer in observers { observer(changes) }
  }

  private func matching(_ options: CookieStoreQuery) -> [ScriptCookie] {
    cookies.filter { options.name == nil || $0.name == options.name }
  }
}
