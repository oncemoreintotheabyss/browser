/// What a decoder's handler returns for one item of input.
///
/// https://encoding.spec.whatwg.org/#handler
enum DecoderResult: Equatable, Sendable {
  /// More input is needed before anything can be emitted.
  case `continue`
  /// The input is malformed at this point.
  case error
  /// End-of-queue was handled; the decoder is done.
  case finished
  /// One scalar value was decoded.
  case scalar(Unicode.Scalar)
  /// Two scalar values were decoded at once (Big5 only).
  case twoScalars(Unicode.Scalar, Unicode.Scalar)
}

/// An instance of an encoding's decoder: the handler algorithm and its state.
///
/// https://encoding.spec.whatwg.org/#decoder
protocol ByteDecoder: Sendable {
  /// Runs the handler on one item of input.
  ///
  /// - Parameters:
  ///   - byte: The next byte, or `nil` for end-of-queue.
  ///   - restored: Where the handler puts bytes back to be read again.
  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult
}
