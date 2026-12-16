import ScriptEngineInterface

/// The page's fetches, sent to the fetcher the page's caller gives: each answer is held
/// until the page's run hands it to the realm as a task, so that answers and timers run one
/// at a time, in an order the run chooses.
@MainActor
final class PageFetches: ResourceFetching {
  private struct Answer {
    let completion: @MainActor (ResourceResponse?) -> Void
    let response: ResourceResponse?
  }

  private let fetcher: any ResourceFetching
  private var pending = 0
  private var answers: [Answer] = []
  private var waiting: CheckedContinuation<Void, Never>?

  init(fetcher: any ResourceFetching) {
    self.fetcher = fetcher
  }

  /// Whether a fetch is waiting for its answer, or an answer for its task.
  var isBusy: Bool { pending > 0 || !answers.isEmpty }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    pending += 1
    fetcher.fetch(request) { [weak self] response in
      guard let self else { return }
      pending -= 1
      answers.append(Answer(completion: completion, response: response))
      waiting?.resume()
      waiting = nil
    }
  }

  /// A synchronous request goes straight to the caller's fetcher: the page waits for it.
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    fetcher.fetchSynchronously(request)
  }

  /// Hands the oldest answer to the realm, waiting for one first when none has come.
  func deliverNext() async {
    if answers.isEmpty, pending > 0 {
      await withCheckedContinuation { waiting = $0 }
    }
    guard !answers.isEmpty else { return }
    let answer = answers.removeFirst()
    answer.completion(answer.response)
  }
}
