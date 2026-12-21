import ScriptEngineInterface

/// A realm's streamed fetches in flight and the bodies they answered, by the small integer
/// the binding scripts hold for each: a fetch until it is answered or aborted, a body until
/// it ends, fails, or is cancelled.
@MainActor
final class StreamedFetches {
  private var fetches: [Int: any ResourceFetchCancelling] = [:]
  private var bodies: [Int: any ResourceBodyReading] = [:]
  private var answeredBeforeKept: Set<Int> = []
  private var lastID = 0

  /// A new ID, shared by a fetch and the body it answers with.
  func nextID() -> Int {
    lastID += 1
    return lastID
  }

  /// Keeps the fetch until it answers, unless it already has: a page may answer before
  /// `fetchStreaming` returns.
  func keep(_ fetch: any ResourceFetchCancelling, as id: Int) {
    guard answeredBeforeKept.remove(id) == nil else { return }
    fetches[id] = fetch
  }

  /// Forgets the fetch, which has answered, and keeps its body, if it has one.
  func answered(_ id: Int, body: (any ResourceBodyReading)?) {
    if fetches.removeValue(forKey: id) == nil { answeredBeforeKept.insert(id) }
    bodies[id] = body
  }

  /// Reads the body's next piece; the body is forgotten after its last.
  func read(_ id: Int, completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
    guard let body = bodies[id] else {
      completion(.failure)
      return
    }
    body.read { [weak self] piece in
      if piece == .end || piece == .failure { self?.bodies[id] = nil }
      completion(piece)
    }
  }

  /// Aborts the fetch, or cancels its body once it has answered.
  func cancel(_ id: Int) {
    fetches.removeValue(forKey: id)?.cancel()
    bodies.removeValue(forKey: id)?.cancel()
  }
}
