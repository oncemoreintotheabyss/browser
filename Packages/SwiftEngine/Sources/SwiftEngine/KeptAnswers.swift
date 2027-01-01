import Synchronization

/// What a document asked for and was answered, kept so that asking again, when a script has
/// changed the document, fetches only what is new: a question still waiting for its answer
/// joins the wait, and one that got none stays without.
final class KeptAnswers<Question: Hashable & Sendable, Answer: Sendable>: Sendable {
  /// The answer, or nil when there was none to have.
  typealias Ending = Answer?

  private struct State {
    var waits: [Question: Task<Ending, Never>] = [:]
    var endings: [Question: Ending] = [:]
  }

  private let state = Mutex(State())

  /// The answer to `question`, from `ask` the first time.
  func answer(
    to question: Question, asking ask: @escaping @Sendable () async -> Ending
  ) async -> Ending {
    let wait = state.withLock { state in
      if let wait = state.waits[question] { return wait }
      let wait = Task {
        let ending = await ask()
        self.state.withLock { $0.endings[question] = .some(ending) }
        return ending
      }
      state.waits[question] = wait
      return wait
    }
    return await wait.value
  }

  /// How `question` ended, or nil while it is waiting or was never asked.
  func ending(of question: Question) -> Ending? {
    state.withLock { $0.endings[question] }
  }

  /// Stops waiting: what has no answer yet gets none.
  func cancel() {
    for wait in state.withLock({ Array($0.waits.values) }) { wait.cancel() }
  }
}
