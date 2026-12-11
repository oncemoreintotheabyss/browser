extension Encoding {
  /// Returns a new instance of this encoding's encoder.
  ///
  /// The standard gives no encoder to replacement, UTF-16BE, and UTF-16LE;
  /// callers ask for the encoder of the output encoding, so those get UTF-8's.
  func makeEncoder() -> any ScalarEncoder {
    if let index = SingleByteIndex.indexes[self] { return SingleByteEncoder(index: index) }
    switch self {
    case .big5: return Big5Encoder()
    case .eucJP: return EUCJPEncoder()
    case .eucKR: return EUCKREncoder()
    case .gb18030: return GB18030Encoder(isGBK: false)
    case .gbk: return GB18030Encoder(isGBK: true)
    case .iso2022JP: return ISO2022JPEncoder()
    case .shiftJIS: return ShiftJISEncoder()
    case .xUserDefined: return XUserDefinedEncoder()
    default: return UTF8Encoder()
    }
  }
}
