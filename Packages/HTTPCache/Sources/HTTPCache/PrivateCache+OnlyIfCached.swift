import Fetch

extension PrivateCache {
  /// What a request with `Cache-Control: only-if-cached` gets (RFC 9111 section 5.2.1.7): the
  /// stored response when it may be used without going to the network, else a 504 made by the
  /// cache, which needs no validation so that Fetch serves it.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-5.2.1.7
  static func onlyIfCached(_ stored: StoredResponse?) -> StoredResponse {
    if let stored, !stored.needsValidation, stored.rangeToRequest == nil { return stored }
    return StoredResponse(
      response: Response(status: 504, statusMessage: "Gateway Timeout"),
      needsValidation: false,
      key: "")
  }
}
