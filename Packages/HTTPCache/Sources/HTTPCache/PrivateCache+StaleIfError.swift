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
    var entry = entries.last { CachePolicy.matches($0, request) }
    if entry == nil { entry = await noVarySearchEntry(for: request) }
    guard let entry else { return nil }
    return staleResponse(entry, for: request, isDisconnected: false)
  }

  /// When the request validating a stored response gets no response at all, the cache is
  /// disconnected (RFC 9111 section 4.2.4) and may serve it stale: as stale as it is, or
  /// within its `stale-if-error` window if it has one. A stored variant whose `Vary`ing fields
  /// do not match the request, offered only to be validated, is not.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-4.2.4
  public func responseAfterNetworkError(
    validating storedResponse: StoredResponse, for request: Request
  ) async -> Response? {
    guard let entry = await entry(withID: storedResponse.key, for: request),
      CachePolicy.matches(entry, request)
    else { return nil }
    return staleResponse(entry, for: request, isDisconnected: true)
  }

  /// `entry` served stale, unless `must-revalidate` or `no-cache` forbids it, or it is staler
  /// than a `stale-if-error` window in it or the request allows. Without a window, it is
  /// served only when the cache is disconnected.
  private func staleResponse(_ entry: CacheEntry, for request: Request, isDisconnected: Bool)
    -> Response?
  {
    let stored = CacheControl(entry.headerList)
    guard !stored.contains("must-revalidate"), !stored.contains("no-cache") else { return nil }
    let windows = [
      stored.seconds("stale-if-error"), CacheControl(request.headerList).seconds("stale-if-error"),
    ]
    let freshness = Freshness(entry, now: clock.now())
    guard let window = windows.compactMap({ $0 }).max() else {
      return isDisconnected ? Self.response(entry, age: freshness.currentAge, for: request) : nil
    }
    guard freshness.currentAge <= freshness.lifetime + window else { return nil }
    return Self.response(entry, age: freshness.currentAge, for: request)
  }
}
