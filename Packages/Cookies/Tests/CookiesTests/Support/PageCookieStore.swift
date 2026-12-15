import Cookies
import ScriptEngineInterface

/// A page's `cookieStore` as the page glue connects it: `ScriptEngineInterface`'s seam over
/// this package's `ScriptCookieStore`, each answer coming from a task once the store's actor
/// has run the call.
@MainActor
final class PageCookieStore: CookieStoreAccess {
  let scripts: ScriptCookieStore

  init(_ scripts: ScriptCookieStore) {
    self.scripts = scripts
  }

  func get(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<ScriptCookie?, CookieStoreRejection>) -> Void
  ) {
    let scripts = scripts
    Task { @MainActor in
      completion(
        await Self.result {
          try await scripts.get(Self.getOptions(options)).map(Self.scriptCookie)
        })
    }
  }

  func getAll(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<[ScriptCookie], CookieStoreRejection>) -> Void
  ) {
    let scripts = scripts
    Task { @MainActor in
      completion(
        await Self.result {
          try await scripts.getAll(Self.getOptions(options)).map(Self.scriptCookie)
        })
    }
  }

  func set(
    _ cookie: ScriptCookieInit, completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    let scripts = scripts
    let converted = CookieInit(
      name: cookie.name, value: cookie.value, expires: cookie.expires, domain: cookie.domain,
      path: cookie.path, sameSite: Self.sameSite(cookie.sameSite),
      partitioned: cookie.partitioned, maxAge: cookie.maxAge)
    Task { @MainActor in
      completion(Self.rejection(await Self.result { try await scripts.set(converted) }))
    }
  }

  func delete(
    _ options: ScriptCookieDeletion,
    completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    let scripts = scripts
    let converted = CookieStoreDeleteOptions(
      name: options.name, domain: options.domain, path: options.path,
      partitioned: options.partitioned)
    Task { @MainActor in
      completion(Self.rejection(await Self.result { try await scripts.delete(converted) }))
    }
  }

  private static func getOptions(_ options: CookieStoreQuery) -> CookieStoreGetOptions {
    CookieStoreGetOptions(name: options.name, url: options.url)
  }

  private static func scriptCookie(_ item: CookieListItem) -> ScriptCookie {
    ScriptCookie(name: item.name, value: item.value)
  }

  private static func sameSite(_ value: String) -> SameSite {
    switch value {
    case "lax": .lax
    case "none": .none
    default: .strict
    }
  }

  private static func result<Value>(_ body: () async throws -> Value) async -> Result<
    Value, CookieStoreRejection
  > {
    do {
      return .success(try await body())
    } catch ScriptCookieError.securityError {
      return .failure(.securityError("The origin is opaque."))
    } catch ScriptCookieError.typeError(let message) {
      return .failure(.typeError(message))
    } catch {
      return .failure(.typeError("\(error)"))
    }
  }

  private static func rejection(_ result: Result<Void, CookieStoreRejection>)
    -> CookieStoreRejection?
  {
    if case .failure(let rejection) = result { return rejection }
    return nil
  }
}
