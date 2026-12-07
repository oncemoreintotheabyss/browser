import Fetch

extension PrivateCache {
  /// A fresh stored response that holds the bytes a `Range` request asks for, served as a 206
  /// with those bytes (RFC 9111 section 3.4 and RFC 9110 section 14). A request with several
  /// ranges, or one the stored bytes do not cover, or a stored response that needs
  /// validation, gets nothing: it goes to the network.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-3.4
  func storedPartialResponse(for request: Request) async -> StoredResponse? {
    guard request.method == .get,
      let value = request.headerList.get("Range"),
      let range = RangeHeaderValue(parsing: value, allowingWhitespace: true)
    else { return nil }
    let entries = await store.entries(for: Self.primaryKey(request.currentURL, for: request))
    let now = clock.now()
    for entry in entries.reversed() where CachePolicy.matches(entry, request) {
      guard
        let stored = StoredRange(
          status: entry.status, headerList: entry.headerList, bodyLength: entry.body.count),
        let span = stored.answering(range)
      else { continue }
      let freshness = Freshness(entry, now: now)
      let needsValidation = CachePolicy.needsValidation(
        freshness, response: entry.headerList, request: request.headerList)
      guard !needsValidation else { continue }
      var response = Self.response(entry, age: freshness.currentAge, for: request)
      let slice = Array(entry.body[span.first - stored.first...span.last - stored.first])
      response.status = 206
      response.statusMessage = "Partial Content"
      response.headerList.set(name: "Content-Range", value: span.contentRange)
      response.headerList.set(name: "Content-Length", value: String(slice.count))
      response.body = .bytes(slice)
      return StoredResponse(response: response, needsValidation: false, key: entry.id)
    }
    return nil
  }

  /// Whether a 206 entry may be stored beside the entries the same request selects: its
  /// `Content-Range` matches its body, and no complete response is stored for it already.
  static func mayStorePartial(_ entry: CacheEntry, beside matching: [CacheEntry]) -> Bool {
    StoredRange(status: entry.status, headerList: entry.headerList, bodyLength: entry.body.count)
      != nil && !matching.contains { $0.status != 206 }
  }
}
