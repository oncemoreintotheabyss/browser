/// A body read whole before the answer, given to the engine as one piece, then its end.
@MainActor
final class WholeResourceBody: ResourceBodyReading {
  private var pieces: [ResourceBodyPiece]

  init(bytes: [UInt8]) {
    pieces = bytes.isEmpty ? [.end] : [.bytes(bytes), .end]
  }

  func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
    guard let piece = pieces.first else { return }
    if pieces.count > 1 { pieces.removeFirst() }
    completion(piece)
  }

  func cancel() {
    pieces = []
  }
}
