import ScriptEngineInterface

/// A response's body as a test page reads it, from a `WPTReadAhead` that reads it from the
/// connection ahead of the page. Cancelling drops the stream, which closes the connection.
@MainActor
final class WPTStreamedBody: ResourceBodyReading {
  private let readAhead: WPTReadAhead

  init(_ readAhead: WPTReadAhead) {
    self.readAhead = readAhead
  }

  func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
    guard let piece = readAhead.take(orWait: completion) else { return }
    completion(piece)
  }

  func cancel() {
    readAhead.cancel()
  }
}
