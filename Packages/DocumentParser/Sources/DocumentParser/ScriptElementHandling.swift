import DOM

/// What runs scripts while a document is parsed.
///
/// The parser pauses after each `</script>` end tag and hands the `script` element to
/// ``runScript(_:startLine:in:)`` before it reads on. Whatever the handler does to the tree
/// is there when parsing resumes, so a script sees the document only as far as it has been
/// parsed, and the nodes it inserts come before the ones that follow it in the markup.
///
/// Deciding whether the element is a script to run, fetching it, and running it are the
/// handler's: this package only pauses in the right place.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#scriptEndTag
public protocol ScriptElementHandling {
  /// A `</script>` end tag closed `script` (an HTML or an SVG `script`). `startLine` is the
  /// 1-based line of its start tag in the parsed text, when the parser knows it.
  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree)
}

/// The handler of a parse that runs no scripts.
struct IgnoredScripts: ScriptElementHandling {
  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {}
}
