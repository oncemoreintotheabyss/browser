import Fetch

extension PrivateCache {
  /// Freshening a stored `GET` response with a 200 response to `HEAD` (RFC 9111 section
  /// 4.3.5): when the stored response the request selects has the same `ETag`, `Last-Modified`,
  /// and `Content-Length` as the `HEAD` response says (those it says), its fields are updated
  /// as with a 304, and the `HEAD` is answered from it; when they differ, the stored responses
  /// for the URL are out of date and removed. Nil when there is nothing to freshen.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-4.3.5
  func freshen(withHead response: Response, for request: Request) async -> Response? {
    guard request.method == .head, response.status == 200 else { return nil }
    let primaryKey = Self.primaryKey(request.currentURL, for: request)
    let entries = await store.entries(for: primaryKey)
    guard var entry = entries.last(where: { CachePolicy.matches($0, request) }) else { return nil }
    guard Self.describesSameContent(response.headerList, entry) else {
      // The resource has changed: every stored variant of it is out of date.
      await store.removeAll(for: primaryKey)
      return nil
    }
    entry.headers = Self.freshenedHeaders(entry.headers, with: response.headerList)
    let now = clock.now()
    entry.requestTime = now
    entry.responseTime = now
    await store.put(entry, replacing: [])
    return Self.response(entry, age: Freshness(entry, now: now).currentAge, for: request)
  }

  /// Whether a `HEAD` response's validators and length, where it has them, match the stored
  /// response's.
  static func describesSameContent(_ head: HeaderList, _ entry: CacheEntry) -> Bool {
    let stored = entry.headerList
    for name in ["ETag", "Last-Modified"] {
      if let value = head.get(name), let storedValue = stored.get(name), value != storedValue {
        return false
      }
    }
    if let length = head.get("Content-Length").flatMap(Int.init), length != entry.body.count {
      return false
    }
    return true
  }
}
