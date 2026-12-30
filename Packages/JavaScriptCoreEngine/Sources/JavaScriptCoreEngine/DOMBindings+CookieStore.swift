import JavaScriptCore
import ScriptEngineInterface

/// Native functions behind `cookieStore`: `Bindings/CookieStore.js` converts the arguments,
/// the page's ``CookieStoreAccess`` answers, and the answer goes back to the script's callback
/// as the rejection's name (`""` for none), its message, and for a query the cookies as one
/// flat array of strings, name then value. Changes come the same way, for the script to fire.
///
/// https://cookiestore.spec.whatwg.org/#CookieStore
extension DOMBindings {
  func installCookieStoreFunctions() {
    define("hasCookieStore") { [unowned self] _ in .boolean(self.host.cookieStore != nil) }
    // `cookieStoreQuery(name, url, isGetAll, answer)`.
    define("cookieStoreQuery") { [unowned self] arguments in
      guard let cookies = self.host.cookieStore, arguments.values.count > 3 else {
        return .nothing
      }
      let answer = arguments.values[3]
      let options = CookieStoreQuery(
        name: arguments.optionalString(0), url: arguments.optionalString(1))
      if arguments.boolean(2) {
        cookies.getAll(options) { Self.answer(answer, $0.map { $0 }) }
      } else {
        cookies.get(options) { Self.answer(answer, $0.map { $0.map { [$0] } ?? [] }) }
      }
      return .nothing
    }
    // `cookieStoreSet([name, value, path, sameSite], domain, expires, maxAge, partitioned,
    // answer)`.
    define("cookieStoreSet") { [unowned self] arguments in
      guard let cookies = self.host.cookieStore, arguments.values.count > 5 else {
        return .nothing
      }
      let answer = arguments.values[5]
      let fields = arguments.strings(0)
      guard fields.count == 4 else { return .nothing }
      let cookie = ScriptCookieInit(
        name: fields[0], value: fields[1], expires: arguments.optionalNumber(2),
        domain: arguments.optionalString(1), path: fields[2], sameSite: fields[3],
        partitioned: arguments.boolean(4), maxAge: arguments.optionalNumber(3).map(Self.longLong))
      cookies.set(cookie) { Self.answer(answer, $0) }
      return .nothing
    }
    // `cookieStoreDelete(name, domain, path, partitioned, answer)`.
    define("cookieStoreDelete") { [unowned self] arguments in
      guard let cookies = self.host.cookieStore, arguments.values.count > 4 else {
        return .nothing
      }
      let answer = arguments.values[4]
      let options = ScriptCookieDeletion(
        name: arguments.string(0), domain: arguments.optionalString(1),
        path: arguments.string(2), partitioned: arguments.boolean(3))
      cookies.delete(options) { Self.answer(answer, $0) }
      return .nothing
    }
    // Weak: the page may keep the handler longer than the realm.
    host.cookieStore?.observeChanges { [weak self] in self?.fireCookieChange($0) }
  }

  /// Fires `change` at the window's `cookieStore` with the cookies that changed. The page
  /// calls this as a task.
  ///
  /// https://cookiestore.spec.whatwg.org/#fire-a-change-event
  private func fireCookieChange(_ changes: ScriptCookieChanges) {
    guard let fire = shared.forProperty("fireCookieChange") else { return }
    callFromHost(
      fire, withArguments: [changes.changed.flatMap { [$0.name, $0.value] }, changes.deleted])
  }

  /// A whole number the script has truncated, held to the range of a `long long`: past it, a
  /// `maxAge` means the same at either end.
  private static func longLong(_ number: Double) -> Int64 {
    if number >= 0x1p63 { return .max }
    if number < -0x1p63 { return .min }
    return Int64(number)
  }

  private static func answer(
    _ callback: JSValue, _ result: Result<[ScriptCookie], CookieStoreRejection>
  ) {
    switch result {
    case .success(let cookies):
      _ = callback.call(withArguments: ["", "", cookies.flatMap { [$0.name, $0.value] }])
    case .failure(let rejection):
      answer(callback, rejection)
    }
  }

  private static func answer(_ callback: JSValue, _ rejection: CookieStoreRejection?) {
    switch rejection {
    case nil: _ = callback.call(withArguments: ["", ""])
    case .securityError(let message): _ = callback.call(withArguments: ["SecurityError", message])
    case .typeError(let message): _ = callback.call(withArguments: ["TypeError", message])
    }
  }
}

extension NativeArguments {
  /// A number, or nil for `null` and `undefined`.
  func optionalNumber(_ index: Int) -> Double? {
    guard index < values.count, values[index].isNumber else { return nil }
    return values[index].toDouble()
  }
}
