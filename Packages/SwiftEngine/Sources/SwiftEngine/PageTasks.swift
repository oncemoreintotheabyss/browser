/// The tasks a document's scripts wait for from outside it: the answers to its fetches. They
/// wait until `start(running:)`, when the document is the page's, and none runs after
/// `stop()`.
@MainActor
final class PageTasks {
  private var waiting: [@MainActor () -> Void] = []
  private var around: (@MainActor (() -> Void) -> Void)?
  private var isStopped = false

  /// Runs `task` as one of the document's tasks, now or once they start.
  func run(_ task: @escaping @MainActor () -> Void) {
    guard !isStopped else { return }
    guard let around, waiting.isEmpty else { return waiting.append(task) }
    around { task() }
  }

  /// Runs the tasks that wait, in order, and from now on each as it comes, all inside `run`.
  func start(running run: @escaping @MainActor (() -> Void) -> Void) {
    guard !isStopped else { return }
    around = run
    while !waiting.isEmpty {
      let task = waiting[0]
      run { task() }
      if !waiting.isEmpty { waiting.removeFirst() }
    }
  }

  func stop() {
    isStopped = true
    waiting = []
    around = nil
  }
}
