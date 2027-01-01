import DocumentLoader
import PageStyle
import ScriptEngineInterface
import Style

/// A document whose scripts can still run: the realm they run in, and the tree, which the
/// scripts' host holds from the end of the parse on. The page shows copies of it.
@MainActor
final class LiveDocument {
  let realm: any ScriptRealm
  private let host: DocumentHost
  private let parsed: LoadedDocument
  private let computedStyle: PageComputedStyle
  private let timers: PageTimers

  /// Hears the end of each task that may have run the document's scripts, and so may have
  /// changed it.
  var taskEnded: (@MainActor () -> Void)?

  init(
    _ parsed: LoadedDocument, realm: any ScriptRealm, host: DocumentHost,
    computedStyle: PageComputedStyle, timers: PageTimers
  ) {
    self.parsed = parsed
    self.realm = realm
    self.host = host
    self.computedStyle = computedStyle
    self.timers = timers
    host.tree = parsed.tree
    host.document = parsed.document
  }

  /// The timers' handlers hold the realm, which holds the timers, so they are stopped for the
  /// document to be freed.
  isolated deinit {
    timers.stop()
  }

  /// Whether the page is showing, which decides how often its timers fire.
  var isShowing: Bool {
    get { timers.isShowing }
    set { timers.isShowing = newValue }
  }

  /// Starts the document's timers, now that it is the page's.
  func start() {
    timers.start { [weak self] fire in self?.run(fire) }
  }

  /// Fires the document's `load`, once, now that its stylesheets and images have landed.
  func finishLoading() {
    guard host.readiness != .complete else { return }
    run { host.finishLoading() }
  }

  /// Stops them for good, when it no longer is.
  func stop() {
    taskEnded = nil
    timers.stop()
  }

  /// The document as it is now.
  var loaded: LoadedDocument {
    var loaded = parsed
    loaded.tree = host.tree
    return loaded
  }

  /// How many changes the document has had, to compare with a copy's tree's.
  var mutationCount: UInt64 { host.tree.dom.mutationCount }

  /// What the document is styled for, which its scripts read.
  var environment: MediaEnvironment {
    get { computedStyle.environment }
    set { computedStyle.environment = newValue }
  }

  /// The stylesheets that have been loaded for it, which its scripts read its style with.
  var stylesheets: LoadedStylesheets {
    get { computedStyle.stylesheets }
    set { computedStyle.stylesheets = newValue }
  }

  /// Runs `task`, a task that may run the document's scripts: an event, a timer, an answer.
  func run(_ task: () -> Void) {
    task()
    taskEnded?()
  }
}
