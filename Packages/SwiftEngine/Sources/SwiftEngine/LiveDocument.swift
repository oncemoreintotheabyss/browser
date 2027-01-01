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

  /// Hears the end of each task that may have run the document's scripts, and so may have
  /// changed it.
  var taskEnded: (@MainActor () -> Void)?

  init(
    _ parsed: LoadedDocument, realm: any ScriptRealm, host: DocumentHost,
    computedStyle: PageComputedStyle
  ) {
    self.parsed = parsed
    self.realm = realm
    self.host = host
    self.computedStyle = computedStyle
    host.tree = parsed.tree
    host.document = parsed.document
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

  /// Runs `task`, a task that may run the document's scripts: an event, a timer, an answer.
  func run(_ task: () -> Void) {
    task()
    taskEnded?()
  }
}
