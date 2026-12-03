/// The replacement encoding's decoder: any input at all becomes a single error.
///
/// The encoding exists so that labels of encodings that are dangerous to
/// support (such as ISO-2022-KR) decode to nothing useful instead of being
/// misread as another encoding.
///
/// https://encoding.spec.whatwg.org/#replacement-decoder
struct ReplacementDecoder: ByteDecoder {
  private var hasReturnedError = false

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard byte != nil else { return .finished }
    guard hasReturnedError else {
      hasReturnedError = true
      return .error
    }
    return .finished
  }
}
