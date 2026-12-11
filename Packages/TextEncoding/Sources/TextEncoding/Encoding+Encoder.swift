extension Encoding {
  /// Returns a new instance of this encoding's encoder.
  ///
  /// The standard gives no encoder to replacement, UTF-16BE, and UTF-16LE;
  /// callers ask for the encoder of the output encoding, so those get UTF-8's.
  func makeEncoder() -> any ScalarEncoder {
    if let index = SingleByteIndex.indexes[self] { return SingleByteEncoder(index: index) }
    switch self {
    case .big5, .eucJP, .gb18030, .gbk, .iso2022JP, .shiftJIS: return PendingEncoder()
    case .eucKR: return EUCKREncoder()
    case .xUserDefined: return XUserDefinedEncoder()
    default: return UTF8Encoder()
    }
  }
}
