/// The line endings of one head: all CRLF or all bare LF, whichever its first line uses, and
/// no CR anywhere else. RFC 9112 section 2.2 lets a recipient take a bare LF as a line
/// terminator, and lets it reject a bare CR; a head that mixes the two terminators, or holds a
/// bare CR, is one that recipients could split into lines differently, so it is rejected
/// (WPT `fetch/h1-parsing`).
struct HTTP1LineEndings: Sendable {
  private var usesCRLF: Bool?

  /// The line's content, its CR removed.
  ///
  /// - Parameter line: a line as `HTTP1InputBuffer.takeLineKeepingCR` returns it.
  mutating func content(of line: [UInt8]) throws(HTTP1Failure) -> [UInt8] {
    let endsWithCR = line.last == 0x0D
    if let usesCRLF, usesCRLF != endsWithCR {
      throw .malformed("the head mixes CRLF and bare LF line endings")
    }
    usesCRLF = endsWithCR
    let content = endsWithCR ? Array(line.dropLast()) : line
    if content.contains(0x0D) { throw .malformed("a CR in the head is not followed by LF") }
    return content
  }
}
