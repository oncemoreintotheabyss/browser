import Fetch
import WebURL

/// RFC 9111's rules for what a private cache may store, what a request may be given, and
/// when a stored response must be validated first.
///
/// https://www.rfc-editor.org/rfc/rfc9111
enum CachePolicy {
  /// Section 3: a `GET` response (or a `POST` one that represents its URL) with a final
  /// status other than 304 (a 206 only with `Content-Range`, section 3.4), without
  /// `no-store` in the request or the response, and with something that makes it reusable:
  /// `public`, `private`, `max-age`, `Expires`, or a status that allows a heuristic
  /// freshness lifetime. `Vary: *` never matches, so it is not stored.
  static func mayStore(_ response: Response, for request: Request) -> Bool {
    guard request.method == .get || isRepresentationOfItsURL(response, for: request),
      (200...599).contains(response.status),
      response.status != 304,
      response.status != 206 || response.headerList.contains("Content-Range")
    else { return false }
    let responseDirectives = CacheControl(response.headerList)
    if isForbidden(response.status, by: responseDirectives)
      || CacheControl(request.headerList).contains("no-store")
    {
      return false
    }
    if varyNames(response.headerList).contains("*") { return false }
    return responseDirectives.contains("public") || responseDirectives.contains("private")
      || responseDirectives.contains("max-age") || response.headerList.contains("Expires")
      || Freshness.heuristicallyCacheable.contains(response.status)
  }

  /// Whether a `POST` response may be stored as the response to a `GET` of its URL: it has
  /// explicit freshness and a `Content-Location` naming that URL (RFC 9110 section 9.3.3,
  /// RFC 9111 section 4).
  ///
  /// https://www.rfc-editor.org/rfc/rfc9110#section-9.3.3
  static func isRepresentationOfItsURL(_ response: Response, for request: Request) -> Bool {
    guard request.method == .post,
      let location = response.headerList.get("Content-Location"),
      let url = WebURL(location, base: request.currentURL),
      PrivateCache.primaryKey(url, for: request)
        == PrivateCache.primaryKey(request.currentURL, for: request)
    else { return false }
    return CacheControl(response.headerList).contains("max-age")
      || response.headerList.contains("Expires")
  }

  /// The statuses whose caching rules this cache follows, for `must-understand`: the ones it
  /// may store by default (RFC 9110 section 15.1), and the redirects it stores when told to.
  static let understoodStatuses = Freshness.heuristicallyCacheable.union([302, 303, 307])

  /// Section 5.2.2: whether the response's directives forbid storing it. With
  /// `must-understand`, that is whether its status is not understood, and `no-store` is
  /// ignored (section 5.2.2.3); without, whether it has `no-store`.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-5.2.2.3
  private static func isForbidden(_ status: Int, by directives: CacheControl) -> Bool {
    guard directives.contains("must-understand") else { return directives.contains("no-store") }
    return !understoodStatuses.contains(status)
  }

  /// Sections 4.2 and 5.2: whether a stored response must be validated before it is used for
  /// `request`: it is stale and the request's `max-stale` does not cover it; it is older than
  /// the request's `max-age` or not fresh enough for its `min-fresh`; or `no-cache` in either
  /// (`Pragma: no-cache` in a request without `Cache-Control`, section 5.4).
  static func needsValidation(_ freshness: Freshness, response: HeaderList, request: HeaderList)
    -> Bool
  {
    let stored = CacheControl(response)
    let asked = CacheControl(request)
    // A `no-cache` that names fields only keeps those fields from being reused.
    let isUnqualifiedNoCache = stored.contains("no-cache") && stored.argument("no-cache") == nil
    if isUnqualifiedNoCache || asked.contains("no-cache") { return true }
    if !request.contains("Cache-Control"),
      request.getDecodeAndSplit("Pragma")?.contains(where: { $0.lowercased() == "no-cache" })
        == true
    {
      return true
    }
    if isOlderThanAsked(freshness, asked: asked, stored: stored) { return true }
    if let minFresh = asked.seconds("min-fresh"),
      freshness.lifetime - freshness.currentAge < minFresh
    {
      return true
    }
    guard !freshness.isFresh else { return false }
    guard asked.contains("max-stale"), !stored.contains("must-revalidate") else { return true }
    guard let maxStale = asked.seconds("max-stale") else {
      return asked.argument("max-stale") != nil
    }
    return freshness.currentAge - freshness.lifetime > maxStale
  }

  /// Section 5.2.1.1: whether the stored response is older than the request's `max-age`.
  /// `max-age=0` asks for validation even of an age of 0, which in whole seconds may be up to
  /// a second old; Fetch's "no-cache" mode sends it to ask for exactly that. A fresh
  /// `immutable` one (RFC 8246) never is, so a reload's `max-age=0` does not validate it.
  ///
  /// https://www.rfc-editor.org/rfc/rfc8246
  private static func isOlderThanAsked(
    _ freshness: Freshness, asked: CacheControl, stored: CacheControl
  ) -> Bool {
    guard let maxAge = asked.seconds("max-age"), maxAge == 0 || freshness.currentAge > maxAge
    else { return false }
    return !(stored.contains("immutable") && freshness.isFresh)
  }

  /// The field names a response's `Vary` lists, lowercased (section 4.1).
  static func varyNames(_ headerList: HeaderList) -> [String] {
    (headerList.getDecodeAndSplit("Vary") ?? []).map { $0.lowercased() }.filter { !$0.isEmpty }
  }

  /// Section 4.1: whether `request` has the header fields the stored response was selected
  /// with, each the same, or absent in both.
  static func matches(_ entry: CacheEntry, _ request: Request) -> Bool {
    let names = varyNames(entry.headerList)
    if names.contains("*") { return false }
    let asked = selectingHeaders(names: names, request: request)
    guard asked.count == entry.selectingHeaders.count else { return false }
    let contentLanguage = entry.headerList.get("Content-Language")
    return zip(entry.selectingHeaders, asked).allSatisfy {
      fieldMatches(stored: $0, asked: $1, contentLanguage: contentLanguage)
    }
  }

  /// Whether a request's selecting field matches the stored one: the same value, or for
  /// `Accept-Language`, the same languages in any order and case, or a first choice of the
  /// stored response's `Content-Language`.
  private static func fieldMatches(
    stored: CacheEntry.Field, asked: CacheEntry.Field, contentLanguage: String?
  ) -> Bool {
    guard stored.name == asked.name else { return false }
    if stored.value == asked.value { return true }
    guard stored.name == "accept-language", let askedLanguages = AcceptLanguage(asked.value)
    else { return false }
    if AcceptLanguage(stored.value) == askedLanguages { return true }
    return contentLanguage.map(askedLanguages.prefers) ?? false
  }

  /// The request's values of the fields `names` lists, combined and with whitespace around
  /// commas removed, for the ones it has.
  static func selectingHeaders(names: [String], request: Request) -> [CacheEntry.Field] {
    names.sorted().compactMap { name in
      guard let values = request.headerList.getDecodeAndSplit(name) else { return nil }
      return CacheEntry.Field(name: name, value: values.joined(separator: ","))
    }
  }
}
