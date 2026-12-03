extension Encoding {
  /// Returns the encoding announced by a byte order mark at the start of
  /// `bytes`, or `nil` when there is none.
  ///
  /// Only the first three bytes are read. The result is `.utf8` for
  /// 0xEF 0xBB 0xBF, `.utf16BE` for 0xFE 0xFF, and `.utf16LE` for 0xFF 0xFE.
  ///
  /// https://encoding.spec.whatwg.org/#bom-sniff
  public static func sniffBOM(_ bytes: some Sequence<UInt8>) -> Encoding? {
    let firstThreeBytes = Array(bytes.prefix(3))
    if firstThreeBytes == [0xEF, 0xBB, 0xBF] { return .utf8 }
    if firstThreeBytes.prefix(2) == [0xFE, 0xFF] { return .utf16BE }
    if firstThreeBytes.prefix(2) == [0xFF, 0xFE] { return .utf16LE }
    return nil
  }

  /// How many bytes this encoding's byte order mark takes: three for UTF-8,
  /// two for UTF-16BE/LE. Only meaningful for a result of `sniffBOM`.
  var byteOrderMarkLength: Int {
    self == .utf8 ? 3 : 2
  }
}
