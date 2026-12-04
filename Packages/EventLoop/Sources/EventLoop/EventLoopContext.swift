/// Everything of a window event loop but its script engine: its task queues,
/// microtask queue, documents, timers, and animation frame callbacks.
///
/// The engine gets this `inout` whenever it runs script, so script can queue
/// work. Host code reaches it as ``WindowEventLoop/context``.
public struct EventLoopContext<Engine: ScriptEngine & ~Copyable> {
  let clock: any EventLoopClock
  var taskQueues = TaskQueues<Engine>()
  var microtaskQueue = FIFOQueue<Microtask<Engine>>()
  var documents: [DocumentID: DocumentState<Engine>] = [:]

  /// Timeouts that have not completed, in the order they started.
  var pendingTimeouts: [PendingTimeout<Engine>] = []
  var lastTimeoutKey: UInt64 = 0

  /// The loop's documents, in the order they were added. Update the rendering
  /// processes documents in this order, so a host adds a container document
  /// before the documents nested in it.
  public internal(set) var documentsInOrder: [DocumentID] = []
  private var nextDocumentNumber = 0

  /// The currently running task, or nil
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#currently-running-task).
  var currentlyRunningTask: RunningTask?

  /// The performing a microtask checkpoint boolean, which keeps the
  /// checkpoint from running inside itself.
  public internal(set) var isPerformingMicrotaskCheckpoint = false

  /// How many entries the loop has pushed on the JavaScript execution context
  /// stack: callbacks and jobs it called that have not returned. Calls script
  /// makes within the engine are the engine's own business.
  public internal(set) var scriptDepth = 0

  /// The last render opportunity time, on the loop's clock.
  public internal(set) var lastRenderOpportunityTime: Duration = .zero

  /// The documents whose navigables had the last rendering opportunity; nil
  /// for all of them.
  var documentsWithRenderingOpportunity: Set<DocumentID>?

  /// Whether a task to update the rendering is queued and has not run.
  var isRenderingUpdateQueued = false

  /// Tasks that spun the event loop and wait for their goals.
  var spinningTasks: [SuspendedTask<Engine>] = []

  /// The task that paused, if one did; no other task runs until it resumes.
  var pausedTask: SuspendedTask<Engine>?

  /// Whether a task has paused the loop.
  public var isPaused: Bool { pausedTask != nil }

  init(clock: any EventLoopClock) {
    self.clock = clock
  }

  /// The unsafe shared current time.
  public var now: Duration { clock.now }

  /// Whether some task queue has a runnable task.
  public var hasRunnableTask: Bool {
    taskQueues.hasRunnableTask(isRunnable: isRunnable)
  }

  func isRunnable(_ document: DocumentID?) -> Bool {
    guard let document else { return true }
    return documents[document]?.isFullyActive ?? false
  }

  // MARK: Documents

  /// Adds a document, with its window's time origin now.
  public mutating func addDocument(fullyActive: Bool = true) -> DocumentID {
    let document = DocumentID(number: nextDocumentNumber)
    nextDocumentNumber += 1
    documents[document] = DocumentState(timeOrigin: now, isFullyActive: fullyActive)
    documentsInOrder.append(document)
    return document
  }

  /// Whether `document` is fully active
  /// (https://html.spec.whatwg.org/multipage/document-sequences.html#fully-active).
  public func isFullyActive(_ document: DocumentID) -> Bool {
    documents[document]?.isFullyActive ?? false
  }

  /// Makes `document` fully active or not. Its tasks wait while it is not,
  /// and so do its timers.
  public mutating func setFullyActive(_ fullyActive: Bool, document: DocumentID) {
    let now = now
    documents[document]?.setFullyActive(fullyActive, at: now)
  }

  /// The window's time origin.
  public func timeOrigin(of document: DocumentID) -> Duration? {
    documents[document]?.timeOrigin
  }

  // MARK: Queuing

  /// Queue a task on `source` to perform `steps`, given `document`
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#queue-a-task).
  /// Pass the window's document to queue a global task, or an element's node
  /// document to queue an element task.
  public mutating func queueTask(
    on source: TaskSource,
    document: DocumentID?,
    steps: @escaping TaskSteps<Engine>
  ) {
    taskQueues.append(source: source, document: document, steps: steps)
  }

  /// Queue a microtask
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#queue-a-microtask).
  public mutating func queueMicrotask(_ microtask: Microtask<Engine>) {
    microtaskQueue.enqueue(microtask)
  }
}

/// What the loop remembers of the currently running task.
struct RunningTask {
  let source: TaskSource
  let document: DocumentID?
  let timerNestingLevel: Int?
}
