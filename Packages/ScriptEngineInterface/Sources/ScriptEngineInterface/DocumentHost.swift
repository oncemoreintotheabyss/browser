import DOM
import DocumentParser

/// The document a window realm's scripts read and change, and what an engine's DOM
/// bindings need from outside the DOM to do it: selectors, computed style, timers, and the
/// page's Fetch.
///
/// The page's ``DocumentTree`` is a value with one owner. While scripts can run, that owner
/// is the host, so that a binding called from a script reaches the same tree the page has.
/// Whoever holds the tree `inout` (the parser, while it is paused at a `</script>`) lends it
/// with ``lending(_:_:)`` for as long as a script runs.
@MainActor
public final class DocumentHost {
  /// The page's tree, while the host holds it.
  public var tree: DocumentTree

  /// The realm's `Document`: the node `document` names. Nil until the page has one.
  public var document: NodeID?

  /// Parses the selectors that `querySelector()`, `matches()`, and `closest()` are given.
  public let selectors: any SelectorParsing

  /// Answers `getComputedStyle()`.
  public let computedStyle: any ComputedStyleReading

  /// Schedules the window's timers. Without one, the realm has no `setTimeout()` or
  /// `setInterval()`.
  public let timers: (any TimerScheduling)?

  /// The Fetch Standard's header rules. Without them, the realm has no `Headers` class.
  public let headerRules: (any FetchHeaderRules)?

  /// The URL parser. Without it, the realm has no `Request` class.
  public let urls: (any URLParsing)?

  /// The page's Fetch. Without it, the realm has no `fetch()`.
  public let fetcher: (any ResourceFetching)?

  public init(
    tree: DocumentTree = DocumentTree(),
    document: NodeID? = nil,
    selectors: any SelectorParsing,
    computedStyle: any ComputedStyleReading,
    timers: (any TimerScheduling)? = nil,
    headerRules: (any FetchHeaderRules)? = nil,
    urls: (any URLParsing)? = nil,
    fetcher: (any ResourceFetching)? = nil
  ) {
    self.tree = tree
    self.document = document
    self.selectors = selectors
    self.computedStyle = computedStyle
    self.timers = timers
    self.headerRules = headerRules
    self.urls = urls
    self.fetcher = fetcher
  }

  /// Runs `body` with `tree` held by the host, then gives it back with whatever `body`
  /// changed. The two trees are swapped rather than copied, so neither side copies the
  /// nodes when it next changes them; the host holds an empty tree outside `body`.
  public func lending<Result, Failure: Error>(
    _ tree: inout DocumentTree,
    _ body: () throws(Failure) -> Result
  ) throws(Failure) -> Result {
    swap(&self.tree, &tree)
    defer { swap(&self.tree, &tree) }
    return try body()
  }
}
