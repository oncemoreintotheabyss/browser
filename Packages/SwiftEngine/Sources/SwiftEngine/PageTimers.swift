import EventLoop
import ScriptEngineInterface

/// A document's `setTimeout()` and `setInterval()`, on the HTML event loop (`EventLoop`), which
/// gives nested timers their least delay. They wait until `start(running:)`, and stop for good
/// at `stop()`.
@MainActor
final class PageTimers: TimerScheduling {
  /// How often a page that is not showing wakes for its timers, as other browsers do.
  static let hiddenInterval = Duration.seconds(1)

  private let eventLoop: MainActorHost<TimerCallbacks>
  private let window: DocumentID
  private let lent: LentContext
  private let runner = TaskRunner()
  private var isStopped = false

  /// Whether the page is showing: its timers fire when they are due, and otherwise together,
  /// every `hiddenInterval`.
  var isShowing = false {
    didSet { eventLoop.leastSleep = isShowing ? nil : Self.hiddenInterval }
  }

  init() {
    let lent = LentContext()
    self.lent = lent
    let runner = runner
    let eventLoop = MainActorHost(
      engine: TimerCallbacks(lent: lent) { runner.run($0) }, frameInterval: nil)
    // The reader's input gets in between any two of the page's tasks.
    eventLoop.taskBatchSize = 1
    eventLoop.leastSleep = Self.hiddenInterval
    window = eventLoop.loop.context.addDocument()
    self.eventLoop = eventLoop
  }

  /// Starts the timers set so far and from now on, each fired inside `run`.
  func start(running run: @escaping @MainActor (() -> Void) -> Void) {
    guard !isStopped else { return }
    runner.around = run
    eventLoop.start()
  }

  /// Stops every timer and forgets its handler. One set after this never fires.
  func stop() {
    guard !isStopped else { return }
    isStopped = true
    eventLoop.stop()
    guard lent.context != nil else { return eventLoop.loop.discard(window) }
    // Stopped by the timer that is firing, while the loop is in use.
    Task { [eventLoop, window] in eventLoop.loop.discard(window) }
  }

  func startTimer(
    timeout: Int, isRepeating: Bool, fire: @escaping @MainActor () -> Void
  ) -> Int32 {
    let timeout = Int32(clamping: timeout)
    let id = withContext { context in
      isRepeating
        ? context.setInterval(fire, timeout: timeout, document: window)
        : context.setTimeout(fire, timeout: timeout, document: window)
    }
    if lent.context == nil { eventLoop.wake() }
    return id
  }

  func clearTimer(_ id: Int32) {
    _ = withContext { $0.clearTimer(id, document: window) }
  }

  /// The loop's context: lent to the timer that is firing, or else the loop's own.
  private func withContext<Result>(
    _ body: (inout EventLoopContext<TimerCallbacks>) -> Result
  ) -> Result {
    guard lent.context == nil else { return body(&lent.context!) }
    return body(&eventLoop.loop.context)
  }
}

/// Runs each timer as one of the page's tasks, once the page has said how.
@MainActor
private final class TaskRunner {
  var around: (@MainActor (() -> Void) -> Void)?

  func run(_ task: @MainActor () -> Void) {
    around? { task() }
  }
}
