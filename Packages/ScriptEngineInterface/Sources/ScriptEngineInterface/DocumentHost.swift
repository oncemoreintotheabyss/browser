import DOM
import DocumentParser

/// The document a window realm's scripts read and change, and what an engine's DOM
/// bindings need from outside the DOM to do it: selectors and computed style.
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

  public init(
    tree: DocumentTree = DocumentTree(),
    document: NodeID? = nil,
    selectors: any SelectorParsing,
    computedStyle: any ComputedStyleReading
  ) {
    self.tree = tree
    self.document = document
    self.selectors = selectors
    self.computedStyle = computedStyle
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
