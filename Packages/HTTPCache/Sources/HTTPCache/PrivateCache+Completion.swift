import Fetch

extension PrivateCache {
  /// A fresh stored part that starts the resource, offered to a request for all of it with
  /// the range that asks for the rest (RFC 9111 section 3.4); nil when there is none.
  func storedPartToComplete(for request: Request, among entries: [CacheEntry]) -> StoredResponse? {
    let now = clock.now()
    for entry in entries.reversed() where entry.status == 206 && CachePolicy.matches(entry, request)
    {
      guard
        let stored = StoredRange(
          status: entry.status, headerList: entry.headerList, bodyLength: entry.body.count),
        stored.first == 0, let length = stored.completeLength, stored.last < length - 1
      else { continue }
      let freshness = Freshness(entry, now: now)
      guard
        !CachePolicy.needsValidation(
          freshness, response: entry.headerList, request: request.headerList)
      else { continue }
      return StoredResponse(
        response: Self.response(entry, age: freshness.currentAge, for: request),
        needsValidation: false, key: entry.id, rangeToRequest: "bytes=\(stored.last + 1)-")
    }
    return nil
  }

  /// Combines a stored part with the 206 that holds the rest (RFC 9111 section 3.4): the 206
  /// must start where the part ends and run to the end of the same complete length. The whole
  /// is stored as a 200, its fields the part's freshened with the 206's, and returned.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-3.4
  public func complete(
    _ storedResponse: StoredResponse, with partial: Response, for request: Request
  )
    async -> Response?
  {
    let primaryKey = Self.primaryKey(request.currentURL, for: request)
    let entries = await store.entries(for: primaryKey)
    guard var entry = entries.first(where: { $0.id == storedResponse.key }),
      let stored = StoredRange(
        status: entry.status, headerList: entry.headerList, bodyLength: entry.body.count),
      let rest = try? await partial.body?.allBytes(),
      let received = StoredRange(
        status: 206, headerList: partial.headerList, bodyLength: rest.count),
      received.first == stored.last + 1, let length = stored.completeLength,
      received.completeLength == length, received.last == length - 1
    else { return nil }
    entry.status = 200
    entry.statusMessage = "OK"
    entry.body += rest
    entry.headers = Self.freshenedHeaders(entry.headers, with: partial.headerList)
      .filter {
        $0.name.lowercased() != "content-range" && $0.name.lowercased() != "content-length"
      }
    entry.headers.append(CacheEntry.Field(name: "Content-Length", value: String(entry.body.count)))
    let now = clock.now()
    entry.requestTime = now
    entry.responseTime = now
    await store.put(entry, replacing: [])
    return Self.response(entry, age: 0, for: request)
  }
}
