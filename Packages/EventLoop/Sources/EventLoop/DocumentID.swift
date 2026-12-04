/// Names one document of an event loop, and the `Window` whose associated
/// document it is.
///
/// The loop keeps what the standard keeps per document or per window: whether
/// it is fully active, its time origin, its timers, and its animation frame
/// callbacks. It knows nothing else about the document.
public struct DocumentID: Hashable, Sendable {
  let number: Int
}
