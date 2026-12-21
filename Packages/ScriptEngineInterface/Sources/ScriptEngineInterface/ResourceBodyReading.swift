/// A streamed response's body, read a piece at a time as the script's body stream pulls: the
/// page reads the network only as fast as the script reads the body.
///
/// https://fetch.spec.whatwg.org/#concept-body-stream
@MainActor
public protocol ResourceBodyReading: AnyObject {
  /// Reads the next piece and calls `completion` once with it: as a task of the page's event
  /// loop, or before returning for a body the page has already read. The engine reads again
  /// only after the answer comes, and after `.end` or `.failure` not at all.
  func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void)

  /// Stops reading the body: the page drops the rest, and answers no read from then on, the
  /// pending one included. The body stream's cancel, or the fetch's abort.
  func cancel()
}
