/// The line endings of one head, set by its first line. RFC 9112 section 2.2 lets a recipient
/// take a bare LF as a line terminator, and lets it reject a bare CR.
///
/// A head whose first line ends in a bare LF holds no CR at all. A head whose first line ends in
/// CRLF may end a non-empty line in a bare LF, as browsers read WPT
/// `cors/resources/cors-headers.asis`, but its empty line must be a CRLF that follows a CRLF:
/// where a bare LF ends the head, or sits right before the CRLF that does, recipients could
/// disagree on where the head ends, so it is rejected (WPT `fetch/h1-parsing`).
struct HTTP1LineEndings: Sendable {
  private var usesCRLF: Bool?
  private var lastEndedWithCR = true

  /// The line's content, its CR removed.
  ///
  /// - Parameter line: a line as `HTTP1InputBuffer.takeLineKeepingCR` returns it.
  mutating func content(of line: [UInt8]) throws(HTTP1Failure) -> [UInt8] {
    let endsWithCR = line.last == 0x0D
    let content = endsWithCR ? Array(line.dropLast()) : line
    if content.contains(0x0D) { throw .malformed("a CR in the head is not followed by LF") }
    let usesCRLF = usesCRLF ?? endsWithCR
    if !usesCRLF, endsWithCR {
      throw .malformed("the head mixes CRLF and bare LF line endings")
    }
    if usesCRLF, content.isEmpty, !(endsWithCR && lastEndedWithCR) {
      throw .malformed("a bare LF next to the head's end makes where it ends unclear")
    }
    self.usesCRLF = usesCRLF
    lastEndedWithCR = endsWithCR
    return content
  }
}
