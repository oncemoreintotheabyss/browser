/// What one read of a streamed response body gives: the next bytes, the end of the body, or a
/// failure, when the body cannot be read to its end (the connection broke, or its content
/// coding is bad).
///
/// https://fetch.spec.whatwg.org/#concept-body-stream
public enum ResourceBodyPiece: Equatable, Sendable {
  /// The next bytes of the body, never empty.
  case bytes([UInt8])

  /// The body ended: no more reads are answered with bytes.
  case end

  /// The body cannot be read further: the page errors its stream with a `TypeError`.
  case failure
}
