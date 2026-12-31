import ScriptEngineInterface
import WPTTestharness

/// Cookies that answer each call later, from a task of its own as a cookie store's actor
/// would, matching cookies by name only: enough to show that a page's `cookieStore` goes to
/// the cookies its caller gives and that the page waits for the answers. A set is a change,
/// reported when the page's run asks.
@MainActor
final class LaterCookies: PageCookieStoreAccess {
  private var cookies: [ScriptCookie] = []
  private var observers: [@MainActor (ScriptCookieChanges) -> Void] = []
  private var unreported: [ScriptCookieChanges] = []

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
      self.keep(ScriptCookie(name: cookie.name, value: cookie.value))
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

  func reportChanges() {
    let changes = unreported
    unreported = []
    for change in changes {
      for observer in observers { observer(change) }
    }
  }

  /// Keeps a cookie at once, as `document.cookie` would.
  func keep(_ cookie: ScriptCookie) {
    cookies.append(cookie)
    unreported.append(ScriptCookieChanges(changed: [cookie]))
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
