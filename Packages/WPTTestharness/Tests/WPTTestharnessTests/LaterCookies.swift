import ScriptEngineInterface

/// Cookies that answer each call later, from a task of its own as a cookie store's actor
/// would, matching cookies by name only: enough to show that a page's `cookieStore` goes to
/// the cookies its caller gives and that the page waits for the answers. A set is reported as
/// a change before it is answered.
@MainActor
final class LaterCookies: CookieStoreAccess {
  private var cookies: [ScriptCookie] = []
  private var observers: [@MainActor (ScriptCookieChanges) -> Void] = []

  func get(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<ScriptCookie?, CookieStoreRejection>) -> Void
  ) {
    later { completion(.success(self.matching(options).first)) }
  }

  func getAll(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<[ScriptCookie], CookieStoreRejection>) -> Void
  ) {
    later { completion(.success(self.matching(options))) }
  }

  func set(
    _ cookie: ScriptCookieInit, completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    later {
      self.cookies.removeAll { $0.name == cookie.name }
      let changed = ScriptCookie(name: cookie.name, value: cookie.value)
      self.cookies.append(changed)
      for observer in self.observers { observer(ScriptCookieChanges(changed: [changed])) }
      completion(nil)
    }
  }

  func delete(
    _ options: ScriptCookieDeletion,
    completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    later {
      self.cookies.removeAll { $0.name == options.name }
      completion(nil)
    }
  }

  func observeChanges(_ handler: @escaping @MainActor (ScriptCookieChanges) -> Void) {
    observers.append(handler)
  }

  private func matching(_ options: CookieStoreQuery) -> [ScriptCookie] {
    cookies.filter { options.name == nil || $0.name == options.name }
  }

  private func later(_ body: @escaping @MainActor () -> Void) {
    Task { @MainActor in
      await Task.yield()
      body()
    }
  }
}
