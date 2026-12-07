/// A response on a request stream (RFC 9114 section 4.1): interim heads skipped, the final head,
/// then the body's DATA read as it is asked for, trailers decoded and dropped. Dropping the
/// reader before the end resets the stream.
///
/// https://www.rfc-editor.org/rfc/rfc9114#section-4.1
actor HTTP3ResponseReader {
  private let stream: any HTTP3Stream
  private let connection: HTTP3Connection
  private var parser = HTTP3FrameParser()
  private var isFinished = false

  init(stream: any HTTP3Stream, connection: HTTP3Connection) {
    self.stream = stream
    self.connection = connection
  }

  deinit {
    if !isFinished { stream.reset(code: HTTP3Error.requestCancelled) }
  }

  /// The final response head.
  func head() async throws -> Response {
    while true {
      switch try await nextFrame() {
      case .headers(let block):
        let fields = try await connection.decodeFieldSection(block, streamID: stream.id)
        let response: Response
        do {
          response = try HTTP2ResponseHead.response(from: fields, streamID: 0)
        } catch {
          throw streamError(HTTP3Error.messageError, error.message)
        }
        if (100...199).contains(response.status) { continue }
        return response
      case .data:
        throw streamError(HTTP3Error.frameUnexpected, "DATA before the response head")
      case .unknown:
        continue
      case nil:
        throw streamError(HTTP3Error.requestIncomplete, "the stream ended before the response head")
      default:
        throw streamError(
          HTTP3Error.frameUnexpected, "a frame that does not belong on a request stream")
      }
    }
  }

  nonisolated var body: AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { try await self.nextPiece() }
  }

  /// The next piece of the body, or nil at its end.
  func nextPiece() async throws -> [UInt8]? {
    while true {
      switch try await nextFrame() {
      case .data(let piece, _) where !piece.isEmpty: return piece
      case .data, .unknown: continue
      case .headers(let block):
        _ = try await connection.decodeFieldSection(block, streamID: stream.id)
      case nil:
        isFinished = true
        return nil
      default:
        throw streamError(
          HTTP3Error.frameUnexpected, "a frame that does not belong on a request stream")
      }
    }
  }

  /// The next frame, or nil when the server ended the stream between frames.
  private func nextFrame() async throws -> HTTP3Frame? {
    while true {
      do {
        if let frame = try parser.next() {
          HTTP3Connection.logger.debug(
            "stream \(self.stream.id): frame \(String(describing: frame).prefix(60), privacy: .public)"
          )
          return frame
        }
      } catch {
        await connection.fail(error)
        throw NetworkError(.badServerResponse, "HTTP/3: \(error.message)")
      }
      HTTP3Connection.logger.debug("stream \(self.stream.id): waiting for bytes")
      guard let bytes = try await stream.receive() else {
        HTTP3Connection.logger.debug("stream \(self.stream.id): ended")
        guard parser.isAtFrameBoundary else {
          throw streamError(HTTP3Error.frameError, "a frame cut short")
        }
        return nil
      }
      HTTP3Connection.logger.debug("stream \(self.stream.id): \(bytes.count) octets")
      parser.append(bytes)
    }
  }

  /// Resets the stream with `code` and returns the error to throw.
  private func streamError(_ code: UInt64, _ message: String) -> NetworkError {
    isFinished = true
    stream.reset(code: code)
    return NetworkError(.badServerResponse, "HTTP/3: \(message)")
  }
}
