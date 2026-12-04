/// One row of one of the MIME Sniffing Standard's pattern tables: a byte pattern, its mask, the
/// leading bytes to be ignored, and the MIME type a match means.
///
/// https://mimesniff.spec.whatwg.org/#matching-a-mime-type-pattern
struct TypePattern: Sendable {
  let bytes: BytePattern
  let essence: String

  /// Every byte significant.
  init(exactly pattern: [UInt8], essence: String) {
    self.bytes = BytePattern(exactly: pattern)
    self.essence = essence
  }

  init(bytes: BytePattern, essence: String) {
    self.bytes = bytes
    self.essence = essence
  }

  /// The MIME type of the first row in `table` that `header` matches, or `nil` for undefined.
  static func firstMatch(in table: [TypePattern], _ header: [UInt8]) -> MIMEType? {
    guard let row = table.first(where: { $0.bytes.matches(header) }) else { return nil }
    return MIMEType(parsing: row.essence)
  }

  /// "Whitespace bytes": 0x09 (HT), 0x0A (LF), 0x0C (FF), 0x0D (CR), 0x20 (SP).
  ///
  /// https://mimesniff.spec.whatwg.org/#whitespace-byte
  static let whitespaceBytes: Set<UInt8> = [0x09, 0x0A, 0x0C, 0x0D, 0x20]

  /// "Tag-terminating bytes": 0x20 (SP) and 0x3E (">").
  ///
  /// https://mimesniff.spec.whatwg.org/#tag-terminating-byte
  static let tagTerminatingBytes: [UInt8] = [0x20, 0x3E]
}
