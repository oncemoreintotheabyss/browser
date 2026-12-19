import Infra

/// How a response's body is delimited (RFC 9112 section 6.3).
enum HTTP1BodyFraming: Sendable, Equatable {
  /// No body: a response to `HEAD`, a 1xx, 204, or 304.
  case none
  case length(Int)
  case chunked
  /// The body ends when the connection does.
  case untilClose

  /// The framing for `head`, and whether the connection must close afterwards whatever the
  /// response says.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9112#section-6.3
  static func of(_ head: HTTP1Head, isHeadRequest: Bool) throws(HTTP1Failure) -> (
    framing: HTTP1BodyFraming, mustClose: Bool
  ) {
    let response = head.response
    // Rule 1.
    if isHeadRequest || (100...199).contains(response.status) { return (.none, false) }
    if response.status == 204 || response.status == 304 {
      // A body the head declares may follow it; kept, the connection would hand it to the
      // next response.
      return (.none, declaresContent(response.headerList))
    }
    if let codings = response.headerList.getDecodeAndSplit("Transfer-Encoding") {
      let framing = try transferCodingFraming(codings, head: head)
      // Rule 3: with `Content-Length` as well, the connection closes afterwards.
      let mustClose = framing == .untilClose || response.headerList.contains("Content-Length")
      return (framing, mustClose)
    }
    if let length = try contentLength(response.headerList) { return (.length(length), false) }
    return (.untilClose, true)
  }

  /// Rule 4 with rule 3: `Transfer-Encoding` overrides `Content-Length`. Section 6.1: an
  /// HTTP/1.0 message with `Transfer-Encoding` has faulty framing. Nothing here asks for a
  /// transfer coding with `TE`, so a coding other than `chunked` cannot be decoded and is an
  /// error; `identity`, which older servers send, means none.
  private static func transferCodingFraming(_ codings: [String], head: HTTP1Head)
    throws(HTTP1Failure) -> HTTP1BodyFraming
  {
    if head.minorVersion == 0 {
      throw .malformed("an HTTP/1.0 response has Transfer-Encoding")
    }
    let lowercased = codings.map { $0.asciiLowercased() }.filter { $0 != "identity" }
    if lowercased.isEmpty { return .untilClose }
    guard lowercased == ["chunked"] else {
      throw .malformed("unsupported transfer coding: \(codings.joined(separator: ", "))")
    }
    return .chunked
  }

  /// Whether a response with no body says it has one: `Transfer-Encoding`, or a
  /// `Content-Length` that is not 0.
  private static func declaresContent(_ headerList: HeaderList) -> Bool {
    if headerList.contains("Transfer-Encoding") { return true }
    guard headerList.contains("Content-Length") else { return false }
    return (try? contentLength(headerList)) != 0
  }

  /// Rule 5, as the Fetch standard's "extract a length" replaces it: `Content-Length` values,
  /// across fields and lists, that disagree make the framing unrecoverable; a value that is
  /// not a run of digits is ignored, so the body ends with the connection. `nil` without one.
  static func contentLength(_ headerList: HeaderList) throws(HTTP1Failure) -> Int? {
    switch headerList.extractLength() {
    case .none: return nil
    case .length(let length): return length
    case .failure:
      let values = headerList.getDecodeAndSplit("Content-Length") ?? []
      throw .malformed("Content-Length is not one length: \(values.joined(separator: ", "))")
    }
  }
}
