import ScriptEngineInterface

/// The page's fetches, sent to the fetcher the page's caller gives: each answer, and each
/// answer to a read of a streamed body, is held until the page's run hands it to the realm as
/// a task, so that answers and timers run one at a time, in an order the run chooses.
@MainActor
final class PageFetches: ResourceFetching {
  private struct Answer {
    let owner: ObjectIdentifier?
    let deliver: @MainActor () -> Void
  }

  private let fetcher: any ResourceFetching
  private var pending = 0
  private var answers: [Answer] = []
  private var waiting: CheckedContinuation<Void, Never>?
  /// How many times the run has waited for an answer, so a deadline ends only its own wait.
  private var waits = 0
  /// The clock the run's waits are timed on, when a test gives one; else the real one.
  private let wallClock: (any PageWallClock)?

  init(fetcher: any ResourceFetching, wallClock: (any PageWallClock)? = nil) {
    self.fetcher = fetcher
    self.wallClock = wallClock
  }

  private var now: ContinuousClock.Instant { wallClock?.now ?? .now }

  /// Whether a fetch or a body read is waiting for its answer, or an answer for its task.
  var isBusy: Bool { pending > 0 || !answers.isEmpty }

  /// Whether an answer has come and waits for its task.
  var hasAnswer: Bool { !answers.isEmpty }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let wait = startWaiting()
    fetcher.fetch(request) { [weak self] response in
      self?.answered(wait, owner: nil) { completion(response) }
    }
  }

  /// The fetches `fetchInRequestOrder` sent whose answers are not yet queued, oldest first.
  private var inRequestOrder: [HeldAnswer] = []

  /// A fetch whose answer is queued only after the answers of every earlier fetch sent this
  /// way, whichever the network answers first: popup windows' navigations, so a page that
  /// counts its popups' messages sees them in the order it opened the popups, on every run.
  func fetchInRequestOrder(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let held = HeldAnswer(wait: startWaiting())
    inRequestOrder.append(held)
    fetcher.fetch(request) { [weak self] response in
      held.deliver = { completion(response) }
      self?.queueAnswersInRequestOrder()
    }
  }

  /// Queues the held answers from the oldest up to the first that has not come.
  private func queueAnswersInRequestOrder() {
    while let held = inRequestOrder.first, let deliver = held.deliver {
      inRequestOrder.removeFirst()
      answered(held.wait, owner: nil, deliver: deliver)
    }
  }

  /// A synchronous request goes straight to the caller's fetcher: the page waits for it.
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    fetcher.fetchSynchronously(request)
  }

  /// The caller's fetcher decides what the page blocks as mixed content.
  func blocksAsMixedContent(_ url: String) -> Bool {
    fetcher.blocksAsMixedContent(url)
  }

  func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    let fetch = PageStreamedFetch(fetches: self)
    let wait = startWaiting()
    fetch.wait = wait
    fetch.inner = fetcher.fetchStreaming(request) { [weak self] response in
      guard let self else { return }
      fetch.wait = nil
      answered(wait, owner: ObjectIdentifier(fetch)) {
        completion(response.map { fetch.wrapping($0, fetches: self) })
      }
    }
    return fetch
  }

  /// Told how long the run waited for an answer, after the wait and before the answer runs.
  var onWaited: (@MainActor (Duration) -> Void)?

  /// Hands the oldest answer to the realm, waiting for one first when none has come, until
  /// `deadline` when one is given. False when no answer came.
  @discardableResult
  func deliverNext(until deadline: ContinuousClock.Instant? = nil) async -> Bool {
    if answers.isEmpty, pending > 0 {
      let start = now
      waits += 1
      let sleeper = deadline.map { sleep(until: $0, wait: waits) }
      await withCheckedContinuation { waiting = $0 }
      sleeper?.cancel()
      onWaited?(now - start)
    }
    guard !answers.isEmpty else { return false }
    answers.removeFirst().deliver()
    return true
  }

  /// Lets an answer that has come reach the page's fetches, without running it: a wait for the
  /// network, however short, so the time it takes is told as one.
  func yieldToAnswers() async {
    let start = now
    await Task.yield()
    onWaited?(now - start)
  }

  /// Ends wait number `wait` at `deadline`, unless an answer ended it first.
  private func sleep(until deadline: ContinuousClock.Instant, wait: Int) -> Task<Void, Never> {
    Task { @MainActor [weak self] in
      guard (try? await Task.sleep(until: deadline, clock: .continuous)) != nil else { return }
      guard let self, waits == wait else { return }
      waiting?.resume()
      waiting = nil
    }
  }

  /// Counts one more answer to wait for, and returns the token its arrival gives back.
  func startWaiting() -> PendingAnswer {
    pending += 1
    return PendingAnswer()
  }

  /// Queues an answer that has come, unless its wait was given up.
  func answered(
    _ wait: PendingAnswer, owner: ObjectIdentifier?, deliver: @escaping @MainActor () -> Void
  ) {
    guard stopWaiting(wait) else { return }
    answers.append(Answer(owner: owner, deliver: deliver))
    waiting?.resume()
    waiting = nil
  }

  /// Gives up a wait whose answer will not be wanted, once: false when it already ended.
  @discardableResult
  func stopWaiting(_ wait: PendingAnswer) -> Bool {
    guard !wait.isOver else { return false }
    wait.isOver = true
    pending -= 1
    if pending == 0, answers.isEmpty {
      waiting?.resume()
      waiting = nil
    }
    return true
  }

  /// Drops the answers of a cancelled fetch that are queued but not yet run.
  func dropAnswers(of owner: ObjectIdentifier) {
    answers.removeAll { $0.owner == owner }
  }
}
