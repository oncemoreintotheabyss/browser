import Infra
public import WebURL

/// The Cookie Store API as one global's scripts use it: the method steps of `CookieStore`'s
/// `get()`, `getAll()`, `set()`, and `delete()` and the algorithms behind them, over a store.
/// A script engine's binding converts the arguments and settles the promise; this does the
/// rest. Change events and service worker subscriptions are not here.
/// https://cookiestore.spec.whatwg.org/#CookieStore
public struct ScriptCookieStore: Sendable {
  public let store: any CookieStore

  /// The global's creation URL.
  public let url: WebURL

  /// The global's API base URL, which a `url` option is parsed against.
  public let baseURL: WebURL

  /// Whether the global is same-site with its top-level site, for the retrieval.
  public let sameSiteStatus: SameSiteStatus

  public init(
    store: any CookieStore, url: WebURL, baseURL: WebURL? = nil,
    sameSiteStatus: SameSiteStatus = .sameSite
  ) {
    self.store = store
    self.url = url
    self.baseURL = baseURL ?? url
    self.sameSiteStatus = sameSiteStatus
  }

  /// `get(name)`.
  public func get(name: String) async throws -> CookieListItem? {
    try await get(CookieStoreGetOptions(name: name))
  }

  /// `get(options)`: the first cookie `getAll(options)` gives, or nil.
  public func get(_ options: CookieStoreGetOptions) async throws -> CookieListItem? {
    try checkOrigin()
    guard !options.isEmpty else { throw ScriptCookieError.typeError("The options are empty.") }

    return try await query(url: queryURL(options), name: options.name).first
  }

  /// `getAll(name)` and `getAll(options)`.
  public func getAll(_ options: CookieStoreGetOptions) async throws -> [CookieListItem] {
    try checkOrigin()
    return try await query(url: queryURL(options), name: options.name)
  }

  /// `set(name, value)` and `set(options)`.
  public func set(_ cookie: CookieInit) async throws {
    try checkOrigin()
    guard try await store.set(cookie, for: request(url)) else {
      throw ScriptCookieError.typeError("The cookie cannot be set.")
    }
  }

  /// `delete(name)` and `delete(options)`: "delete a cookie", which sets it expired.
  public func delete(_ options: CookieStoreDeleteOptions) async throws {
    let name = ScriptCookieSetting.normalized(options.name)
    let expired = CookieInit(
      name: name, value: name.isEmpty ? "deleted" : "", domain: options.domain,
      path: options.path, partitioned: options.partitioned, maxAge: 0)
    try await set(expired)
  }

  private func checkOrigin() throws {
    guard case .tuple = url.origin else { throw ScriptCookieError.securityError }
  }

  /// The creation URL, or the `url` option when it is that URL.
  private func queryURL(_ options: CookieStoreGetOptions) throws -> WebURL {
    guard let option = options.url else { return url }
    guard let parsed = WebURL(option, base: baseURL),
      parsed.serialized(excludingFragment: true) == url.serialized(excludingFragment: true),
      parsed.origin.serialized == url.origin.serialized
    else {
      throw ScriptCookieError.typeError("The URL is not the global's own.")
    }
    return parsed
  }

  /// "Query cookies".
  private func query(url: WebURL, name: String?) async throws -> [CookieListItem] {
    let wanted = name.map(ScriptCookieSetting.normalized)
    return try await store.cookieList(for: request(url)).compactMap { cookie in
      let item = CookieListItem(
        name: Self.utf8Decoded(cookie.name), value: Self.utf8Decoded(cookie.value))
      guard wanted == nil || item.name == wanted else { return nil }
      return item
    }
  }

  private func request(_ url: WebURL) -> CookieRequest {
    CookieRequest(url: url, sameSiteStatus: sameSiteStatus, api: .nonHTTP)
  }

  /// UTF-8 decode without BOM, of a byte string held as code points.
  private static func utf8Decoded(_ isomorphic: String) -> String {
    guard isomorphic.isIsomorphicString else { return "" }

    let bytes = isomorphic.isomorphicEncoded()
    return String(decoding: bytes, as: UTF8.self)
  }
}
