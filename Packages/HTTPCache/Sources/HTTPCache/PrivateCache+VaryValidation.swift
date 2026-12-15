import Fetch

extension PrivateCache {
  /// Sections 4.1 and 4.3.1: when no stored response's `Vary`ing fields match `request`, a
  /// stored one with an entity tag is offered for validation only, so that the request asks
  /// the server whether it is the representation the server selects; a 304 to that says it
  /// is. Its `Last-Modified` is left out, so it is not sent: a date cannot tell variants
  /// apart.
  ///
  /// Not offered in a cache mode that would use it without asking (Fetch's "force-cache" and
  /// "only-if-cached", and `only-if-cached` in the request), and never served stale.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-4.3.1
  func storedVariantToValidate(for request: Request, among entries: [CacheEntry])
    -> StoredResponse?
  {
    guard request.cacheMode == .default || request.cacheMode == .noCache,
      !CacheControl(request.headerList).contains("only-if-cached"),
      let entry = entries.last(where: { $0.status != 206 && $0.headerList.contains("ETag") })
    else { return nil }
    var response = Self.response(
      entry, age: Freshness(entry, now: clock.now()).currentAge, for: request)
    response.headerList.delete("Last-Modified")
    return StoredResponse(response: response, needsValidation: true, key: entry.id)
  }
}
