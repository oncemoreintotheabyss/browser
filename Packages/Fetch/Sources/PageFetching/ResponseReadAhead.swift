import Fetch
import ScriptEngineInterface
import Synchronization

/// A response's body read from `Fetcher`'s body stream ahead of the page, up to `bufferLimit`
/// bytes, as a browser's network layer reads into a buffer, so a body the page never reads
/// still frees its connection once it has all come.
///
/// It reads off the main actor, from as soon as the response arrives: a synchronous request
/// blocks the main thread, and the connections of bodies read there would stay busy until it
/// ended, which a request waiting for one of them never does (#2476).
final class ResponseReadAhead: Sendable {
  /// How many bytes are read ahead of the page before reading waits for it.
  static let bufferLimit = 1 << 20

  /// The page's read waiting for the next piece.
  typealias PendingRead = @MainActor @Sendable (ResourceBodyPiece) -> Void

  /// The reading waiting for the page to read the buffer below `bufferLimit`.
  private typealias Drained = CheckedContinuation<Void, Never>

  private struct State {
    var pieces: [ResourceBodyPiece] = []
    var bufferedBytes = 0
    var pendingRead: PendingRead?
    var drained: Drained?
    var reading: Task<Void, Never>?
    var isCancelled = false
  }

  private let state = Mutex(State())

  /// Starts reading `body` ahead of the page.
  init(_ body: ResponseBody?) {
    switch body {
    case .stream(let stream):
      let reading = Task.detached { [self] in await read(stream) }
      state.withLock { $0.reading = reading }
    case .bytes(let bytes) where !bytes.isEmpty:
      state.withLock { $0.pieces = [.bytes(bytes), .end] }
    case .bytes, nil:
      state.withLock { $0.pieces = [.end] }
    }
  }

  /// An opaque response's body, hidden from the page: the page reads none of it, but it is
  /// read from the connection all the same until it ends or the page cancels, as a browser
  /// goes on fetching it, so aborting the request is what closes the connection (#2162).
  init(hiding body: ResponseBody?) {
    state.withLock { $0.pieces = [.end] }
    guard case .stream(let stream) = body else { return }
    let reading = Task.detached { [self] in await drain(stream) }
    state.withLock { $0.reading = reading }
  }

  /// The next piece, or nil when none has come yet, and `completion` is called with it when
  /// it does; nil, and no call, once cancelled.
  func take(orWait completion: @escaping PendingRead) -> ResourceBodyPiece? {
    let (piece, drained) = state.withLock { state -> (ResourceBodyPiece?, Drained?) in
      guard !state.isCancelled else { return (nil, nil) }
      guard !state.pieces.isEmpty else {
        state.pendingRead = completion
        return (nil, nil)
      }
      let piece = state.pieces.removeFirst()
      if case .bytes(let bytes) = piece { state.bufferedBytes -= bytes.count }
      guard state.bufferedBytes < Self.bufferLimit else { return (piece, nil) }
      defer { state.drained = nil }
      return (piece, state.drained)
    }
    drained?.resume()
    return piece
  }

  /// Stops reading: drops what was read and the read waiting, and closes the connection.
  func cancel() {
    let (reading, drained) = state.withLock { state in
      state.isCancelled = true
      state.pieces = []
      state.pendingRead = nil
      defer { state.drained = nil }
      return (state.reading, state.drained)
    }
    reading?.cancel()
    drained?.resume()
  }

  private var isCancelled: Bool { state.withLock { $0.isCancelled } }

  /// Reads `stream` into the buffer, waiting while the buffer is full, until it ends, fails,
  /// or the page cancels.
  private func read(_ stream: AsyncThrowingStream<[UInt8], any Error>) async {
    do {
      for try await chunk in stream where !chunk.isEmpty {
        add(.bytes(chunk), size: chunk.count)
        await waitWhileFull()
        if isCancelled { return }
      }
      add(.end)
    } catch {
      add(.failure)
    }
  }

  /// Reads `stream` to its end, dropping what it reads, until the page cancels.
  private func drain(_ stream: AsyncThrowingStream<[UInt8], any Error>) async {
    do {
      for try await _ in stream where isCancelled { return }
    } catch {
      return
    }
  }

  /// Hands `piece` to the page's read waiting for it, on the main actor, or buffers it.
  private func add(_ piece: ResourceBodyPiece, size: Int = 0) {
    let pendingRead = state.withLock { state -> PendingRead? in
      guard !state.isCancelled else { return nil }
      if let pendingRead = state.pendingRead {
        state.pendingRead = nil
        return pendingRead
      }
      state.pieces.append(piece)
      state.bufferedBytes += size
      return nil
    }
    guard let pendingRead else { return }
    Task { @MainActor [self] in
      if !isCancelled { pendingRead(piece) }
    }
  }

  /// Waits until the page has read the buffer below `bufferLimit`, or cancelled.
  private func waitWhileFull() async {
    while true {
      let isFull = state.withLock { $0.bufferedBytes >= Self.bufferLimit && !$0.isCancelled }
      guard isFull else { return }
      await withCheckedContinuation { continuation in
        let resumesNow = state.withLock { state in
          guard state.bufferedBytes >= Self.bufferLimit, !state.isCancelled else { return true }
          state.drained = continuation
          return false
        }
        if resumesNow { continuation.resume() }
      }
    }
  }
}
