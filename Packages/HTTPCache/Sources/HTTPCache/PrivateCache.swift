import Fetch
import Foundation
import WebURL

/// A private HTTP cache (RFC 9111): one user's, so `private` responses and responses to
/// requests with `Authorization` may be stored. It is an `HTTPCachePartition` for Fetch, over
/// a `CacheStore` in memory or on disk, with a clock passed in.
///
/// Only `GET` responses are stored (and `POST` or `PATCH` ones whose `Content-Location` names
/// their own URL), whole or as the part a 206 holds; a `HEAD` request may be answered from a
/// stored `GET`, and a 200 response to one freshens it. A request with one range is answered from a
/// stored response that holds its bytes, complete or a stored 206.
///
/// https://www.rfc-editor.org/rfc/rfc9111
public struct PrivateCache: HTTPCachePartition {
  public let store: any CacheStore
  public let clock: any CacheClock
  /// The largest body stored, in bytes.
  public var maximumBodySize: Int

  public init(
    store: any CacheStore = MemoryCacheStore(),
    clock: any CacheClock = SystemCacheClock(),
    maximumBodySize: Int = 16 * 1024 * 1024
  ) {
    self.store = store
    self.clock = clock
    self.maximumBodySize = maximumBodySize
  }

  /// The cache key (section 2): the URL without its fragment, in the request's partition.
  /// Only `GET` is stored, so the method is left out. A request with a network partition key
  /// has it first, then a space, which a serialized URL never holds; one without a client has
  /// the URL alone, so entries stored before partitioning are still found.
  ///
  /// https://fetch.spec.whatwg.org/#determine-the-http-cache-partition
  static func primaryKey(_ url: WebURL, for request: Request) -> String {
    primaryKey(url, for: request, includingCredentials: includesCredentials(request))
  }

  /// The cache key with or without credentials: a request without them has `anonymous` and a
  /// space before the URL, which neither a partition key nor a URL can be, so the two never
  /// share stored responses (whatwg/fetch#1253).
  static func primaryKey(_ url: WebURL, for request: Request, includingCredentials: Bool)
    -> String
  {
    primaryKey(serialized(url), for: request, includingCredentials: includingCredentials)
  }

  /// The cache key for `key`, which is a URL or ends with one.
  static func primaryKey(_ key: String, for request: Request, includingCredentials: Bool)
    -> String
  {
    let key = includingCredentials ? key : "anonymous \(key)"
    return request.networkPartitionKey.map { "\($0) \(key)" } ?? key
  }

  /// The URL serialized without its fragment. A serialized URL's first `#` starts its
  /// fragment: earlier ones are percent-encoded.
  static func serialized(_ url: WebURL) -> String {
    String(url.serialized.prefix { $0 != "#" })
  }

  /// HTTP-network-or-cache fetch's includeCredentials: the credentials mode is "include", or
  /// "same-origin" with response tainting "basic".
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  static func includesCredentials(_ request: Request) -> Bool {
    switch request.credentialsMode {
    case .include: true
    case .sameOrigin: request.responseTainting == .basic
    case .omit: false
    }
  }

  /// Whether `first` and `second` have the same tuple origin.
  static func isSameOrigin(_ first: WebURL, _ second: WebURL) -> Bool {
    guard case .tuple = first.origin, case .tuple = second.origin else { return false }
    return first.origin.serialized == second.origin.serialized
  }

  public func storedResponse(for request: Request) async -> StoredResponse? {
    guard request.method == .get || request.method == .head else { return nil }
    let directives = CacheControl(request.headerList)
    if directives.contains("no-store") { return nil }
    let stored = await selectedResponse(for: request)
    guard directives.contains("only-if-cached") else { return stored }
    return Self.onlyIfCached(stored)
  }

  /// Section 4: the stored response `request` selects, if any, with whether it needs
  /// validation.
  private func selectedResponse(for request: Request) async -> StoredResponse? {
    if request.headerList.contains("Range") { return await storedPartialResponse(for: request) }
    let entries = await store.entries(for: Self.primaryKey(request.currentURL, for: request))
    // A stored 206 holds only part of the resource: it answers only `Range` requests.
    var entry = entries.last { $0.status != 206 && CachePolicy.matches($0, request) }
    if entry == nil { entry = await noVarySearchEntry(for: request) }
    guard let entry else {
      return storedPartToComplete(for: request, among: entries)
        ?? storedVariantToValidate(for: request, among: entries)
    }
    let freshness = Freshness(entry, now: clock.now())
    let needsValidation = CachePolicy.needsValidation(
      freshness, response: entry.headerList, request: request.headerList)
    let response = Self.response(entry, age: freshness.currentAge, for: request)
    return StoredResponse(
      response: response, needsValidation: needsValidation, key: entry.id,
      isStaleWhileRevalidate: needsValidation
        && Self.isWithinStaleWhileRevalidate(entry, freshness, request))
  }

  /// Whether a stored response that needs validation may be used while it is validated (RFC
  /// 5861 section 3): it would not need validation if its freshness lifetime were longer by
  /// its `stale-while-revalidate` window, and `must-revalidate` does not forbid serving it
  /// stale.
  ///
  /// https://www.rfc-editor.org/rfc/rfc5861#section-3
  static func isWithinStaleWhileRevalidate(
    _ entry: CacheEntry, _ freshness: Freshness, _ request: Request
  ) -> Bool {
    let stored = CacheControl(entry.headerList)
    guard let window = stored.seconds("stale-while-revalidate"), !stored.contains("must-revalidate")
    else { return false }
    let extended = Freshness(
      lifetime: freshness.lifetime + window, currentAge: freshness.currentAge)
    return !CachePolicy.needsValidation(
      extended, response: entry.headerList, request: request.headerList)
  }

  public func store(_ response: Response, for request: Request) async -> Response {
    if let stale = await staleResponse(forError: response, to: request) { return stale }
    if let freshened = await freshen(withHead: response, for: request) { return freshened }
    guard CachePolicy.mayStore(response, for: request) else { return response }
    let entry = newEntry(response, for: request)
    switch response.body {
    case .stream(let stream):
      var passedOn = response
      let reader = StoringBodyReader(stream, limit: maximumBodySize) { [self] body in
        var complete = entry
        complete.body = body
        await put(complete, for: request)
      }
      passedOn.body = .stream(reader.stream)
      return passedOn
    case .bytes(let bytes):
      guard bytes.count <= maximumBodySize else { return response }
      var complete = entry
      complete.body = bytes
      await put(complete, for: request)
      return response
    case nil:
      await put(entry, for: request)
      return response
    }
  }

  public func freshen(
    _ storedResponse: StoredResponse,
    with notModified: Response,
    for request: Request
  ) async -> Response {
    guard var entry = await self.entry(withID: storedResponse.key, for: request) else {
      return storedResponse.response
    }
    entry.headers = Self.freshenedHeaders(entry.headers, with: notModified.headerList)
    let now = clock.now()
    entry.requestTime = now
    entry.responseTime = now
    await store.put(entry, replacing: [])
    return Self.response(entry, age: Freshness(entry, now: now).currentAge, for: request)
  }

  public func invalidate(for request: Request, response: Response) async {
    await removeAll(for: request.currentURL, in: request)
    // Section 4.4: and the URLs in `Location` and `Content-Location`, when same-origin.
    for name in ["Location", "Content-Location"] {
      guard let value = response.headerList.get(name),
        let url = WebURL(value, base: request.currentURL),
        Self.isSameOrigin(url, request.currentURL)
      else { continue }
      await removeAll(for: url, in: request)
    }
  }

  /// Removes the responses stored for `url` in the request's partition, with credentials and
  /// without, and those with `No-Vary-Search` for any query, which the draft allows.
  private func removeAll(for url: WebURL, in request: Request) async {
    for includingCredentials in [true, false] {
      await store.removeAll(
        for: Self.primaryKey(url, for: request, includingCredentials: includingCredentials))
      await store.removeAll(
        for: Self.noVarySearchKey(url, for: request, includingCredentials: includingCredentials))
    }
  }

  /// An entry for `response` to `request`, without its body, received now.
  private func newEntry(_ response: Response, for request: Request) -> CacheEntry {
    let names = CachePolicy.varyNames(response.headerList)
    let now = clock.now()
    var entry = CacheEntry(
      id: UUID().uuidString,
      primaryKey: Self.primaryKey(request.currentURL, for: request),
      selectingHeaders: CachePolicy.selectingHeaders(names: names, request: request),
      status: response.status,
      statusMessage: response.statusMessage,
      headers: Self.storedFields(response.headerList),
      body: [],
      requestTime: now,
      responseTime: now
    )
    Self.place(&entry, for: request)
    return entry
  }

  /// Stores `entry`, replacing the entries the same request would have selected. One with
  /// `No-Vary-Search` also replaces those stored for its exact URL, which would be found first.
  private func put(_ entry: CacheEntry, for request: Request) async {
    if entry.url != nil {
      await store.removeAll(for: Self.primaryKey(request.currentURL, for: request))
    }
    let existing = await store.entries(for: entry.primaryKey)
    let matching = existing.filter { Self.selects($0, request) }
    guard entry.status == 206 else {
      await store.put(entry, replacing: Set(matching.map(\.id)))
      return
    }
    guard Self.mayStorePartial(entry, beside: matching) else { return }
    await store.put(entry, replacing: Set(matching.map(\.id)))
  }
}
