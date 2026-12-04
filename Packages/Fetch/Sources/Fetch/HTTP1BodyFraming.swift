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
    if isHeadRequest || (100...199).contains(response.status) || response.status == 204
      || response.status == 304
    {
      return (.none, false)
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
    let lowercased = codings.map(HTTPByte.lowercased).filter { $0 != "identity" }
    if lowercased.isEmpty { return .untilClose }
    guard lowercased == ["chunked"] else {
      throw .malformed("unsupported transfer coding: \(codings.joined(separator: ", "))")
    }
    return .chunked
  }

  /// Rule 5: every `Content-Length` value, across fields and lists, must be the same run of
  /// digits (RFC 9110 section 8.6), else the framing is unrecoverable. `nil` without one.
  static func contentLength(_ headerList: HeaderList) throws(HTTP1Failure) -> Int? {
    guard let values = headerList.getDecodeAndSplit("Content-Length") else { return nil }
    guard let first = values.first, values.allSatisfy({ $0 == first }), !first.isEmpty,
      first.utf8.allSatisfy({ (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0) }),
      let length = Int(first)
    else {
      throw .malformed("Content-Length is not one length: \(values.joined(separator: ", "))")
    }
    return length
  }
}
