/// An answer `PageFetches` holds back until the answers to the fetches sent before it have
/// come: its wait, and once its own answer has come, what hands it to the page.
@MainActor
final class HeldAnswer {
  let wait: PendingAnswer
  var deliver: (@MainActor () -> Void)?

  init(wait: PendingAnswer) {
    self.wait = wait
  }
}
