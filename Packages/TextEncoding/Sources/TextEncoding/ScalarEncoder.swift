/// What an encoder's handler returns for one item of input.
///
/// https://encoding.spec.whatwg.org/#handler
enum EncoderResult: Equatable, Sendable {
  /// One byte was encoded.
  case byte(UInt8)
  /// More than one byte was encoded.
  case bytes([UInt8])
  /// These bytes (an escape sequence) were emitted, and the same scalar
  /// value has to be handled again: the standard's "restore" (ISO-2022-JP only).
  case bytesThenRestore([UInt8])
  /// The encoding cannot represent this scalar value.
  case error(Unicode.Scalar)
  /// End-of-queue was handled; the encoder is done.
  case finished
}

/// An instance of an encoding's encoder: the handler algorithm and its state.
///
/// https://encoding.spec.whatwg.org/#encoder
protocol ScalarEncoder: Sendable {
  /// Runs the handler on one item of input.
  ///
  /// - Parameter scalar: The next scalar value, or `nil` for end-of-queue.
  mutating func handle(_ scalar: Unicode.Scalar?) -> EncoderResult
}
