/// A response body on an HTTP/2 stream, read piece by piece from the connection. Dropping it
/// before the end cancels the stream.
final class HTTP2BodyReader: Sendable {
  private let connection: HTTP2Connection
  private let streamID: UInt32

  init(connection: HTTP2Connection, streamID: UInt32) {
    self.connection = connection
    self.streamID = streamID
  }

  deinit {
    Task { [connection, streamID] in await connection.cancel(streamID) }
  }

  var stream: AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { try await self.connection.nextBodyPiece(self.streamID) }
  }
}
