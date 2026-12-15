/// Where a window realm's `cookieStore` goes: the page's cookies, behind the Cookie Store API.
///
/// The engine converts each method's arguments as Web IDL says and hands them over as plain
/// data; the page runs the method steps and the algorithms behind them (Cookies'
/// `ScriptCookieStore`) and calls `completion` once, as a task of its event loop, which the
/// engine turns into the promise's settling.
///
/// https://cookiestore.spec.whatwg.org/#CookieStore
@MainActor
public protocol CookieStoreAccess: AnyObject {
  /// `get(name)` and `get(options)`: the first cookie that matches, or nil.
  func get(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<ScriptCookie?, CookieStoreRejection>) -> Void)

  /// `getAll(name)` and `getAll(options)`.
  func getAll(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<[ScriptCookie], CookieStoreRejection>) -> Void)

  /// `set(name, value)` and `set(options)`.
  func set(
    _ cookie: ScriptCookieInit, completion: @escaping @MainActor (CookieStoreRejection?) -> Void)

  /// `delete(name)` and `delete(options)`.
  func delete(
    _ options: ScriptCookieDeletion,
    completion: @escaping @MainActor (CookieStoreRejection?) -> Void)
}
