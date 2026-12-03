extension Encoding {
  /// Returns a new instance of this encoding's decoder.
  func makeDecoder() -> any ByteDecoder {
    switch self {
    case .utf8: UTF8Decoder()
    default: PendingDecoder()
    }
  }
}
