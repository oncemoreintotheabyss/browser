import ScriptEngineInterface

/// The page's `cookieStore`, sent to the cookies the page's caller gives: as with
/// ``PageFetches``, each answer is held until the page's run hands it to the realm as a task.
@MainActor
final class PageCookies: CookieStoreAccess {
  private let cookies: any CookieStoreAccess
  private var pending = 0
  private var answers: [@MainActor () -> Void] = []
  private var waiting: CheckedContinuation<Void, Never>?

  init(cookies: any CookieStoreAccess) {
    self.cookies = cookies
  }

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

  /// Told how long the run waited for an answer, after the wait and before the answer runs.
  var onWaited: (@MainActor (Duration) -> Void)?

  /// Hands the oldest answer to the realm, waiting for one first when none has come.
  func deliverNext() async {
    if answers.isEmpty, pending > 0 {
      let start = ContinuousClock.now
      await withCheckedContinuation { waiting = $0 }
      onWaited?(ContinuousClock.now - start)
    }
    guard !answers.isEmpty else { return }
    answers.removeFirst()()
  }

  /// `completion`, counted as pending until it is called and then held for its task.
  private func held<Answer>(_ completion: @escaping @MainActor (Answer) -> Void)
    -> @MainActor (Answer) -> Void
  {
    pending += 1
    return { [weak self] answer in
      guard let self else { return }
      pending -= 1
      answers.append { completion(answer) }
      waiting?.resume()
      waiting = nil
    }
  }
}
