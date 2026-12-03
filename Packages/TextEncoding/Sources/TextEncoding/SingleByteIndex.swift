/// Index single-byte: the code points of bytes 0x80 to 0xFF in one single-byte
/// encoding. The indexes themselves are generated, one file per encoding, in
/// `Generated/`.
///
/// https://encoding.spec.whatwg.org/#index-single-byte
struct SingleByteIndex: Sendable {
  /// Stands for "no code point" in `codePoints`. U+FFFF is a noncharacter that
  /// no index maps to.
  static let unmapped: UInt16 = 0xFFFF

  /// 128 code points, for pointers 0 to 127.
  let codePoints: [UInt16]

  /// The index of each single-byte encoding. ISO-8859-8-I has no index of its
  /// own; it differs from ISO-8859-8 only in how its text is laid out.
  static let indexes: [Encoding: SingleByteIndex] = [
    .ibm866: .ibm866,
    .iso8859Part2: .iso8859Part2,
    .iso8859Part3: .iso8859Part3,
    .iso8859Part4: .iso8859Part4,
    .iso8859Part5: .iso8859Part5,
    .iso8859Part6: .iso8859Part6,
    .iso8859Part7: .iso8859Part7,
    .iso8859Part8: .iso8859Part8,
    .iso8859Part8I: .iso8859Part8,
    .iso8859Part10: .iso8859Part10,
    .iso8859Part13: .iso8859Part13,
    .iso8859Part14: .iso8859Part14,
    .iso8859Part15: .iso8859Part15,
    .iso8859Part16: .iso8859Part16,
    .koi8R: .koi8R,
    .koi8U: .koi8U,
    .macintosh: .macintosh,
    .windows874: .windows874,
    .windows1250: .windows1250,
    .windows1251: .windows1251,
    .windows1252: .windows1252,
    .windows1253: .windows1253,
    .windows1254: .windows1254,
    .windows1255: .windows1255,
    .windows1256: .windows1256,
    .windows1257: .windows1257,
    .windows1258: .windows1258,
    .xMacCyrillic: .xMacCyrillic,
  ]

  /// The index code point for `pointer`, or `nil` when the index has none.
  func scalar(pointer: Int) -> Unicode.Scalar? {
    let codePoint = codePoints[pointer]
    guard codePoint != SingleByteIndex.unmapped else { return nil }
    return Unicode.Scalar(codePoint)
  }
}
