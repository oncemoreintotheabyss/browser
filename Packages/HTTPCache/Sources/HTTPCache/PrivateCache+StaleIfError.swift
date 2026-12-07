import Fetch

extension PrivateCache {
  /// The error statuses that `stale-if-error` covers (RFC 5861 section 4).
  static let errorStatuses: Set<Int> = [500, 502, 503, 504]

  /// The stored response to serve instead of an error `response`, when `stale-if-error` in
  /// the stored response or the request allows it for the stored response's staleness (RFC 5861
  /// section 4) and neither `must-revalidate` nor `no-cache` forbids serving it stale (RFC 9111
  /// section 4.2.4); otherwise nil.
  ///
  /// https://www.rfc-editor.org/rfc/rfc5861#section-4
  func staleResponse(forError response: Response, to request: Request) async -> Response? {
    guard Self.errorStatuses.contains(response.status),
      request.method == .get || request.method == .head
    else { return nil }
    let entries = await store.entries(for: Self.primaryKey(request.currentURL, for: request))
    guard let entry = entries.last(where: { CachePolicy.matches($0, request) }) else { return nil }
    let stored = CacheControl(entry.headerList)
    guard !stored.contains("must-revalidate"), !stored.contains("no-cache") else { return nil }
    let windows = [
      stored.seconds("stale-if-error"), CacheControl(request.headerList).seconds("stale-if-error"),
    ]
    guard let window = windows.compactMap({ $0 }).max() else { return nil }
    let freshness = Freshness(entry, now: clock.now())
    guard freshness.currentAge <= freshness.lifetime + window else { return nil }
    return Self.response(entry, age: freshness.currentAge, for: request)
  }
}
