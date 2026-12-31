import ScriptEngineInterface

/// The page's `cookieStore`, sent to the cookies the page's caller gives: as with
/// ``PageFetches``, each answer is held until the page's run hands it to the realm as a task, and
/// so is each change of the cookies.
@MainActor
final class PageCookies: CookieStoreAccess {
  private let cookies: any PageCookieStoreAccess
  private var pending = 0
  private var answers: [@MainActor () -> Void] = []
  private var waiting: CheckedContinuation<Void, Never>?

  /// The clock the run's waits are timed on, when a test gives one; else the real one.
  private let wallClock: (any PageWallClock)?

  init(cookies: any PageCookieStoreAccess, wallClock: (any PageWallClock)? = nil) {
    self.cookies = cookies
    self.wallClock = wallClock
  }

  private var now: ContinuousClock.Instant { wallClock?.now ?? .now }

  /// Whether a call is waiting for its answer, or an answer for its task.
  var isBusy: Bool { pending > 0 || !answers.isEmpty }

  func get(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<ScriptCookie?, CookieStoreRejection>) -> Void
  ) {
    cookies.get(options, completion: held(completion))
  }

  func getAll(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<[ScriptCookie], CookieStoreRejection>) -> Void
  ) {
    cookies.getAll(options, completion: held(completion))
  }

  func set(
    _ cookie: ScriptCookieInit, completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    cookies.set(cookie, completion: held(completion))
  }

  func delete(
    _ options: ScriptCookieDeletion,
    completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    cookies.delete(options, completion: held(completion))
  }

  func observeChanges(_ handler: @escaping @MainActor (ScriptCookieChanges) -> Void) {
    cookies.observeChanges { [weak self] changes in
      self?.deliverLater { handler(changes) }
    }
  }

  /// Told how long the run waited for an answer, after the wait and before the answer runs.
  var onWaited: (@MainActor (Duration) -> Void)?

  /// Hands the oldest answer to the realm, waiting for one first when none has come.
  func deliverNext() async {
    if answers.isEmpty, pending > 0 {
      let start = now
      await withCheckedContinuation { waiting = $0 }
      onWaited?(now - start)
    }
    guard !answers.isEmpty else { return }
    answers.removeFirst()()
  }

  /// Has every change made so far reported, each held for its task. The run asks before each
  /// task, so a change made without a call, such as by `document.cookie`, comes before the
  /// page's clock moves.
  func reportChanges() {
    cookies.reportChanges()
  }

  /// `completion`, counted as pending until it is called and then held for its task, after
  /// those of the changes the call made.
  private func held<Answer>(_ completion: @escaping @MainActor (Answer) -> Void)
    -> @MainActor (Answer) -> Void
  {
    pending += 1
    return { [weak self] answer in
      guard let self else { return }
      pending -= 1
      reportChanges()
      deliverLater { completion(answer) }
    }
  }

  /// Holds `task` until the page's run runs it, waking the run when it waits for one.
  private func deliverLater(_ task: @escaping @MainActor () -> Void) {
    answers.append(task)
    waiting?.resume()
    waiting = nil
  }
}
