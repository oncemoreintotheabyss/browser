/// Reads the start of a body stream without losing it: the bytes peeked at are handed out
/// again, first, by `stream`, followed by the rest as it arrives.
actor PeekingBodyReader {
  private var source: AsyncThrowingStream<[UInt8], any Error>.AsyncIterator
  private var buffered: [UInt8] = []
  private var isDone = false

  init(_ stream: AsyncThrowingStream<[UInt8], any Error>) {
    source = stream.makeAsyncIterator()
  }

  /// The body's first `count` bytes, or all of it when it is shorter.
  func peek(_ count: Int) async throws -> [UInt8] {
    while buffered.count < count, !isDone {
      try await pull()
    }
    return Array(buffered.prefix(count))
  }

  /// The whole body.
  func readAll() async throws -> [UInt8] {
    while !isDone { try await pull() }
    return buffered
  }

  private func pull() async throws {
    var iterator = source
    let chunk = try await iterator.next(isolation: self)
    source = iterator
    if let chunk { buffered += chunk } else { isDone = true }
  }

  /// The next bytes: what was peeked at first, then the rest; `nil` at the end.
  func next() async throws -> [UInt8]? {
    if !buffered.isEmpty {
      defer { buffered = [] }
      return buffered
    }
    guard !isDone else { return nil }
    var iterator = source
    let chunk = try await iterator.next(isolation: self)
    source = iterator
    if chunk == nil { isDone = true }
    return chunk
  }

  /// A stream of the whole body, from its first byte.
  nonisolated var stream: AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { try await self.next() }
  }
}
