extension TypePattern {
  /// The first table of the rules for identifying an unknown MIME type, used only when the
  /// sniff-scriptable flag is set: HTML, XML, and PDF.
  ///
  /// https://mimesniff.spec.whatwg.org/#identifying-a-resource-with-an-unknown-mime-type
  static let scriptable: [TypePattern] =
    [
      "<!DOCTYPE HTML", "<HTML", "<HEAD", "<SCRIPT", "<IFRAME", "<H1", "<DIV", "<FONT", "<TABLE",
      "<A", "<STYLE", "<TITLE", "<B", "<BODY", "<BR", "<P",
    ].flatMap(htmlTag)
    + htmlComment
    + [
      TypePattern(
        bytes: BytePattern(
          pattern: Array("<?xml".utf8),
          mask: Array(repeating: 0xFF, count: 5),
          ignored: whitespaceBytes
        ),
        essence: "text/xml"
      ),
      TypePattern(exactly: Array("%PDF-".utf8), essence: "application/pdf"),
    ]

  /// The second table: types that cannot run script.
  static let nonScriptable: [TypePattern] = [
    TypePattern(exactly: Array("%!PS-Adobe-".utf8), essence: "application/postscript"),
    // The UTF-16BE, UTF-16LE, and UTF-8 byte order marks, each followed by bytes of any value
    // to make the pattern four bytes long, as the standard writes them.
    TypePattern(
      bytes: BytePattern(pattern: [0xFE, 0xFF, 0, 0], mask: [0xFF, 0xFF, 0, 0]),
      essence: "text/plain"
    ),
    TypePattern(
      bytes: BytePattern(pattern: [0xFF, 0xFE, 0, 0], mask: [0xFF, 0xFF, 0, 0]),
      essence: "text/plain"
    ),
    TypePattern(
      bytes: BytePattern(pattern: [0xEF, 0xBB, 0xBF, 0], mask: [0xFF, 0xFF, 0xFF, 0]),
      essence: "text/plain"
    ),
  ]

  /// A row for "<TAG" in any ASCII case, after whitespace, followed by a tag-terminating byte:
  /// one row per tag-terminating byte. Letters are masked with 0xDF; the rest must match.
  private static func htmlTag(_ tag: String) -> [TypePattern] {
    let tagBytes = Array(tag.utf8)
    let mask = tagBytes.map { byte in (0x41...0x5A).contains(byte) ? UInt8(0xDF) : 0xFF }
    return tagTerminatingBytes.map { terminator in
      TypePattern(
        bytes: BytePattern(
          pattern: tagBytes + [terminator],
          mask: mask + [0xFF],
          ignored: whitespaceBytes
        ),
        essence: "text/html"
      )
    }
  }

  /// "<!--", case-sensitive, followed by any byte: the standard asks for a tag-terminating
  /// byte, but Chrome, Firefox, and Safari do not (whatwg/mimesniff#205).
  private static let htmlComment: [TypePattern] = [
    TypePattern(
      bytes: BytePattern(
        pattern: Array("<!--".utf8),
        mask: Array(repeating: 0xFF, count: 4),
        ignored: whitespaceBytes
      ),
      essence: "text/html"
    )
  ]
}
