extension TypePattern {
  /// The font type pattern table, in its order.
  ///
  /// https://mimesniff.spec.whatwg.org/#matching-a-font-type-pattern
  static let font: [TypePattern] = [
    // 34 bytes, then "LP": the Embedded OpenType signature.
    TypePattern(
      bytes: BytePattern(
        pattern: Array(repeating: 0, count: 34) + Array("LP".utf8),
        mask: Array(repeating: 0, count: 34) + [0xFF, 0xFF]
      ),
      essence: "application/vnd.ms-fontobject"
    ),
    // The version number 1.0, a TrueType signature.
    TypePattern(exactly: [0x00, 0x01, 0x00, 0x00], essence: "font/ttf"),
    TypePattern(exactly: Array("OTTO".utf8), essence: "font/otf"),
    TypePattern(exactly: Array("ttcf".utf8), essence: "font/collection"),
    TypePattern(exactly: Array("wOFF".utf8), essence: "font/woff"),
    TypePattern(exactly: Array("wOF2".utf8), essence: "font/woff2"),
  ]

  /// The archive type pattern table, in its order.
  ///
  /// https://mimesniff.spec.whatwg.org/#matching-an-archive-type-pattern
  static let archive: [TypePattern] = [
    // The GZIP signature.
    TypePattern(exactly: [0x1F, 0x8B, 0x08], essence: "application/x-gzip"),
    // "PK", ETX, EOT: the ZIP signature.
    TypePattern(exactly: [0x50, 0x4B, 0x03, 0x04], essence: "application/zip"),
    // "Rar!", SUB, BEL, NUL: the RAR 4.x signature.
    TypePattern(
      exactly: [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x00], essence: "application/x-rar-compressed"
    ),
  ]
}
