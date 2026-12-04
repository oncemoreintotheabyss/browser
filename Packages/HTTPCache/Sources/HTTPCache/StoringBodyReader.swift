/// Passes a body stream through to its reader and keeps a copy; when the body ends, hands the
/// copy over to be stored, before the reader sees the end. A body larger than the limit, or
/// one that fails or is dropped, is not stored.
actor StoringBodyReader {
  private var source: AsyncThrowingStream<[UInt8], any Error>.AsyncIterator
  private var collected: [UInt8] = []
  private var isTooLarge = false
  private var isDone = false
  private let limit: Int
  private let store: @Sendable ([UInt8]) async -> Void

  init(
    _ stream: AsyncThrowingStream<[UInt8], any Error>,
    limit: Int,
    store: @escaping @Sendable ([UInt8]) async -> Void
  ) {
    source = stream.makeAsyncIterator()
    self.limit = limit
    self.store = store
  }

  nonisolated var stream: AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { try await self.next() }
  }

  func next() async throws -> [UInt8]? {
    guard !isDone else { return nil }
    var iterator = source
    let chunk: [UInt8]?
    do {
      chunk = try await iterator.next(isolation: self)
    } catch {
      isDone = true
      throw error
    }
    source = iterator
    guard let chunk else {
      isDone = true
      if !isTooLarge { await store(collected) }
      return nil
    }
    if !isTooLarge {
      collected += chunk
      if collected.count > limit {
        isTooLarge = true
        collected = []
      }
    }
    return chunk
  }
}
