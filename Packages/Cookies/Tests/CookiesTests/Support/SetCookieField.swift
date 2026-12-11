/// What a `Set-Cookie` value a test server sends becomes once an HTTP/1.1 response is parsed,
/// the way `Fetch`'s parser reads one (`HTTP1InputBuffer` and `HTTP1Head`): a bare LF ends the
/// field line (RFC 9112 section 2.2), dropping a CR right before it; a following line that
/// starts with whitespace continues the field (obsolete line folding, joined by a space), and
/// one that does not is another field line, not part of this value; CR and NUL become spaces
/// (RFC 9110 section 5.5); and the value loses its leading and trailing whitespace.
///
/// It works on scalars, not `Character`s, since a CR and LF together are one `Character`.
enum SetCookieField {
  static func received(_ sent: String) -> String {
    let lines = Array(sent.unicodeScalars).split(separator: "\n", omittingEmptySubsequences: false)
      .map(line)
    var value = normalized(lines[0])
    for continuation in lines.dropFirst() {
      guard continuation.first == " " || continuation.first == "\t" else { break }

      value += " " + normalized(continuation)
    }
    return value
  }

  private static func line(_ scalars: ArraySlice<Unicode.Scalar>) -> [Unicode.Scalar] {
    let withoutCR = scalars.last == "\r" ? scalars.dropLast() : scalars
    return withoutCR.map { $0 == "\r" || $0 == "\u{0}" ? " " : $0 }
  }

  private static func normalized(_ scalars: [Unicode.Scalar]) -> String {
    let whitespace: Set<Unicode.Scalar> = [" ", "\t"]
    let trimmed = scalars.drop { whitespace.contains($0) }.reversed()
      .drop { whitespace.contains($0) }.reversed()
    var text = ""
    text.unicodeScalars.append(contentsOf: trimmed)
    return text
  }
}
