import Fetch
import ScriptEngineInterface

/// A response's body as a test page reads it: read from `Fetcher`'s body stream ahead of the
/// page, up to `bufferLimit` bytes, as a browser's network layer reads into a buffer, so a
/// body the page never reads still frees its connection once it has all come. Cancelling
/// drops the stream, which closes the connection.
@MainActor
final class WPTStreamedBody: ResourceBodyReading {
  /// How many bytes are read ahead of the page before reading waits for it.
  static let bufferLimit = 1 << 20

  private var pieces: [ResourceBodyPiece] = []
  private var bufferedBytes = 0
  private var pendingRead: (@MainActor (ResourceBodyPiece) -> Void)?
  private var drained: CheckedContinuation<Void, Never>?
  private var reading: Task<Void, Never>?
  private var isCancelled = false

  init(_ body: ResponseBody?) {
    switch body {
    case .stream(let stream): reading = Task { await self.read(stream) }
    case .bytes(let bytes) where !bytes.isEmpty: pieces = [.bytes(bytes), .end]
    case .bytes, nil: pieces = [.end]
    }
  }

  /// An opaque response's body, hidden from the page: the page reads none of it, but it is
  /// read from the connection all the same until it ends or the page cancels, as a browser
  /// goes on fetching it, so aborting the request is what closes the connection (#2162).
  init(hiding body: ResponseBody?) {
    pieces = [.end]
    if case .stream(let stream) = body { reading = Task { await self.drain(stream) } }
  }

  func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
    guard !isCancelled else { return }
    guard !pieces.isEmpty else {
      pendingRead = completion
      return
    }
    let piece = pieces.removeFirst()
    if case .bytes(let bytes) = piece { bufferedBytes -= bytes.count }
    if bufferedBytes < Self.bufferLimit { resumeReading() }
    completion(piece)
  }

  func cancel() {
    isCancelled = true
    pieces = []
    pendingRead = nil
    reading?.cancel()
    resumeReading()
  }

  /// Reads `stream` into the buffer, waiting while the buffer is full, until it ends, fails,
  /// or the page cancels.
  private func read(_ stream: AsyncThrowingStream<[UInt8], any Error>) async {
    do {
      for try await chunk in stream where !chunk.isEmpty {
        add(.bytes(chunk), size: chunk.count)
        while bufferedBytes >= Self.bufferLimit, !isCancelled {
          await withCheckedContinuation { drained = $0 }
        }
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

  /// Hands `piece` to the page's read waiting for it, or buffers it.
  private func add(_ piece: ResourceBodyPiece, size: Int = 0) {
    guard !isCancelled else { return }
    if let completion = pendingRead {
      pendingRead = nil
      completion(piece)
      return
    }
    pieces.append(piece)
    bufferedBytes += size
  }

  private func resumeReading() {
    drained?.resume()
    drained = nil
  }
}
