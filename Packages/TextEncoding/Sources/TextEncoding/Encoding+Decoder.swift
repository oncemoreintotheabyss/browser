extension Encoding {
  /// Returns a new instance of this encoding's decoder.
  ///
  /// The standard sorts the encodings into families, and so does this: the
  /// legacy single-byte encodings, the legacy multi-byte encodings, and the rest.
  func makeDecoder() -> any ByteDecoder {
    if let index = SingleByteIndex.indexes[self] { return SingleByteDecoder(index: index) }
    if let decoder = makeLegacyMultiByteDecoder() { return decoder }
    switch self {
    case .replacement: return ReplacementDecoder()
    case .utf16BE: return UTF16Decoder(isBigEndian: true)
    case .utf16LE: return UTF16Decoder(isBigEndian: false)
    case .xUserDefined: return XUserDefinedDecoder()
    default: return UTF8Decoder()
    }
  }

  /// Returns a new decoder if this is one of the legacy multi-byte encodings.
  private func makeLegacyMultiByteDecoder() -> (any ByteDecoder)? {
    switch self {
    case .big5: PendingDecoder()
    case .eucJP: PendingDecoder()
    case .eucKR: PendingDecoder()
    case .gb18030: GB18030Decoder()
    case .gbk: GB18030Decoder()
    case .iso2022JP: PendingDecoder()
    case .shiftJIS: PendingDecoder()
    default: nil
    }
  }
}
