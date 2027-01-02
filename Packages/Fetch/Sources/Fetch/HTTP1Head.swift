import Infra

/// A response's status line and header section (RFC 9112 sections 4 and 5).
struct HTTP1Head: Sendable {
  var majorVersion: Int
  var minorVersion: Int
  var response: Response

  /// Parses the status line, `HTTP-version SP status-code SP [ reason-phrase ]`. The space
  /// before an empty reason phrase may be missing, as many servers leave it out. The status
  /// code may have one to three digits, as browsers allow (WPT
  /// `fetch/h1-parsing/status-code.window.js`); the reason phrase may hold no control
  /// character but HTAB.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9112#section-4
  init(statusLine: [UInt8]) throws(HTTP1Failure) {
    let text = statusLine.isomorphicDecoded()
    let parts = text.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: false)
    guard parts.count >= 2, let version = Self.version(parts[0]),
      let status = Self.statusCode(parts[1]),
      parts.count < 3 || parts[2].unicodeScalars.allSatisfy(Self.isReasonPhraseCharacter)
    else { throw .malformed("not an HTTP/1 status line: \(text.prefix(100))") }
    majorVersion = version.major
    minorVersion = version.minor
    response = Response(status: status, statusMessage: parts.count > 2 ? String(parts[2]) : "")
  }

  /// `HTTP/` DIGIT `.` DIGIT, with a major version of 1: anything else is not HTTP/1.
  private static func version(_ text: Substring) -> (major: Int, minor: Int)? {
    let bytes = Array(text.utf8)
    guard bytes.count == 8, text.hasPrefix("HTTP/"), bytes[6] == UInt8(ascii: "."),
      bytes[5] == UInt8(ascii: "1"), isDigit(bytes[7])
    else { return nil }
    return (1, Int(bytes[7] - UInt8(ascii: "0")))
  }

  /// One to three digits.
  private static func statusCode(_ text: Substring) -> Int? {
    guard (1...3).contains(text.utf8.count), text.utf8.allSatisfy(isDigit) else { return nil }
    return Int(text)
  }

  /// `HTAB / SP / VCHAR / obs-text`.
  private static func isReasonPhraseCharacter(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\t" || (scalar.value >= 0x20 && scalar.value != 0x7F)
  }

  private static func isDigit(_ byte: UInt8) -> Bool {
    (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte)
  }

  /// Adds the field lines of the header section to the response's header list.
  ///
  /// A line that starts with whitespace continues the field before it (obsolete line folding,
  /// replaced by a space, RFC 9112 section 5.2). As browsers do, whitespace between a name and
  /// its colon is dropped, and a field whose name is still not a token is skipped, with the
  /// lines that continue it. Every other line is an error, as WPT `fetch/h1-parsing` expects:
  /// whitespace before the first field (section 2.2), a line with no colon, and a NUL anywhere
  /// (RFC 9110 section 5.5). The line endings have already turned away CR and LF.
  mutating func addFieldLines(_ lines: [[UInt8]]) throws(HTTP1Failure) {
    var fields: [Header] = []
    for line in lines {
      let text = line.isomorphicDecoded()
      guard !line.contains(0x00) else { throw .malformed("a NUL in a field line") }
      if let first = text.unicodeScalars.first, HTTPByte.isTabOrSpace(first) {
        guard !fields.isEmpty else { throw .malformed("whitespace before the first field") }
        fields[fields.count - 1].value += " " + Header.normalize(text)
        continue
      }
      guard let colon = text.firstIndex(of: ":") else {
        throw .malformed("not a field line: \(text.prefix(100))")
      }
      // The line starts with no whitespace, so only what is before the colon is dropped.
      let name = Header.normalize(String(text[..<colon]))
      let value = Header.normalize(String(text[text.index(after: colon)...]))
      fields.append(Header(name: name, value: value))
    }
    response.headerList = HeaderList(fields.filter { Header.isName($0.name) })
  }

  /// Whether the connection stays open after this response (RFC 9112 section 9.3): not when
  /// `Connection` has `close`; for HTTP/1.1, otherwise yes; for HTTP/1.0, only with
  /// `keep-alive`.
  var isPersistent: Bool {
    let options = (response.headerList.getDecodeAndSplit("Connection") ?? []).map {
      $0.asciiLowercased()
    }
    if options.contains("close") { return false }
    if minorVersion >= 1 { return true }
    return options.contains("keep-alive")
  }
}
