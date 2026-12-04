/// Reads an encoded body stream and hands out its decoded bytes, pulling the next encoded
/// piece only when asked for the next decoded one, so decoding keeps the source's pace.
actor DecodingBodyReader {
  private var source: AsyncThrowingStream<[UInt8], any Error>.AsyncIterator
  private let chain: ContentDecoderChain
  private var isDone = false

  init(_ stream: AsyncThrowingStream<[UInt8], any Error>, codings: [ContentCoding])
    throws(ContentDecodingFailure)
  {
    source = stream.makeAsyncIterator()
    chain = try ContentDecoderChain(codings)
  }

  /// The next decoded bytes, never empty, or `nil` at the end of the body.
  func next() async throws -> [UInt8]? {
    while !isDone {
      var iterator = source
      let encoded = try await iterator.next(isolation: self)
      source = iterator
      guard let encoded else {
        isDone = true
        let rest = try decoding { () throws(ContentDecodingFailure) in try chain.finish() }
        return rest.isEmpty ? nil : rest
      }
      let decoded = try decoding { () throws(ContentDecodingFailure) in
        try chain.decode(encoded)
      }
      if !decoded.isEmpty { return decoded }
    }
    return nil
  }

  /// A decoding failure as the network error a body stream throws.
  private func decoding(_ body: () throws(ContentDecodingFailure) -> [UInt8]) throws(NetworkError)
    -> [UInt8]
  {
    do {
      return try body()
    } catch {
      isDone = true
      throw NetworkError(.badServerResponse, error.description)
    }
  }

  /// A stream of the decoded body.
  nonisolated var stream: AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { try await self.next() }
  }
}
