extension Encoding {
  /// Returns a new instance of this encoding's decoder.
  func makeDecoder() -> any ByteDecoder {
    switch self {
    case .replacement: ReplacementDecoder()
    case .utf16BE: UTF16Decoder(isBigEndian: true)
    case .utf16LE: UTF16Decoder(isBigEndian: false)
    case .utf8: UTF8Decoder()
    case .xUserDefined: XUserDefinedDecoder()
    default: PendingDecoder()
    }
  }
}
