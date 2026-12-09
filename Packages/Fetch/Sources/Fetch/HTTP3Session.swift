/// A QUIC connection's streams, as HTTP/3 uses them: Network.framework's in the app, a
/// scripted server in the tests. It knows nothing of HTTP.
protocol HTTP3Session: AnyObject, Sendable {
  /// Opens a bidirectional stream, for a request.
  func openBidirectionalStream() async throws(NetworkError) -> any HTTP3Stream

  /// Opens a unidirectional stream that this end sends on.
  func openUnidirectionalStream() async throws(NetworkError) -> any HTTP3Stream

  /// The next unidirectional stream the server opened, or nil once the connection has ended.
  func acceptUnidirectionalStream() async -> (any HTTP3Stream)?

  /// Closes the connection with an HTTP/3 error code.
  func close(code: UInt64)
}

/// One QUIC stream.
protocol HTTP3Stream: AnyObject, Sendable {
  /// The QUIC stream ID, which QPACK's decoder stream names.
  var id: UInt64 { get }

  /// Writes `bytes`, and ends this end's side of the stream when `isFinal`.
  func send(_ bytes: [UInt8], isFinal: Bool) async throws(NetworkError)

  /// The next bytes the server sent, never empty, or nil once it ended its side.
  func receive() async throws(NetworkError) -> [UInt8]?

  /// Abandons the stream with an HTTP/3 error code, both ways.
  func reset(code: UInt64)
}
