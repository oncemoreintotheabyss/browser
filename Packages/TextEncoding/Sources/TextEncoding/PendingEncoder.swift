/// Stands in for the encoder of a legacy multi-byte encoding that is not
/// written yet: ASCII is encoded, and every other scalar value is an error,
/// which the "html" error mode turns into a character reference.
///
/// Rejected: trapping (a crash on web content) and a failable encoder
/// constructor (an API to remove again once every encoder exists).
struct PendingEncoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    return .error(scalar)
  }
}
