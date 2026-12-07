/// Why QPACK failed. Each is an HTTP/3 connection error with the code named (RFC 9204
/// section 6).
public enum QPACKError: Error, Sendable, Hashable {
  /// A field section that cannot be decoded: QPACK_DECOMPRESSION_FAILED (0x200).
  case decompressionFailed(String)
  /// An instruction on the peer's encoder stream that cannot be carried out:
  /// QPACK_ENCODER_STREAM_ERROR (0x201).
  case encoderStreamError(String)

  /// The HTTP/3 error code.
  public var code: UInt64 {
    switch self {
    case .decompressionFailed: 0x200
    case .encoderStreamError: 0x201
    }
  }
}
