import ScriptEngineInterface

/// A streamed response's body as `PageFetches` hands it to the engine: each read's answer
/// waits to run as a task of the page's run, as a fetch's answer does.
@MainActor
final class PageStreamedBody: ResourceBodyReading {
  private let inner: any ResourceBodyReading
  private weak var fetches: PageFetches?
  private let owner: ObjectIdentifier
  private var wait: PendingAnswer?
  private var isCancelled = false

  init(inner: any ResourceBodyReading, fetches: PageFetches, owner: AnyObject) {
    self.inner = inner
    self.fetches = fetches
    self.owner = ObjectIdentifier(owner)
  }

  func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
    guard !isCancelled, let fetches else { return }
    let wait = fetches.startWaiting()
    self.wait = wait
    inner.read { [weak self] piece in
      guard let self else { return }
      if self.wait === wait { self.wait = nil }
      self.fetches?.answered(wait, owner: owner) { completion(piece) }
    }
  }

  func cancel() {
    guard !isCancelled else { return }
    isCancelled = true
    inner.cancel()
    if let wait { fetches?.stopWaiting(wait) }
    wait = nil
    fetches?.dropAnswers(of: owner)
  }
}
