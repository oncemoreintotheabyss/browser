import ScriptEngineInterface

/// A response's body as a page reads it, from a `ResponseReadAhead` that reads it from the
/// connection ahead of the page. Cancelling drops the stream, which closes the connection.
@MainActor
final class PageResponseBody: ResourceBodyReading {
  private let readAhead: ResponseReadAhead
  private let runTask: PageFetcher.TaskRunner

  /// `runTask` runs the answer to a read that had to wait.
  init(_ readAhead: ResponseReadAhead, runTask: @escaping PageFetcher.TaskRunner) {
    self.readAhead = readAhead
    self.runTask = runTask
  }

  func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
    let waiting: ResponseReadAhead.PendingRead = { [runTask] piece in
      runTask { completion(piece) }
    }
    guard let piece = readAhead.take(orWait: waiting) else { return }
    completion(piece)
  }

  func cancel() {
    readAhead.cancel()
  }
}
