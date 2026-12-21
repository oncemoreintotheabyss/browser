/// One answer `PageFetches` waits for: a fetch's response or a body read's piece. It ends
/// once, when the answer comes or when the page cancels what asked for it.
@MainActor
final class PendingAnswer {
  var isOver = false
}
