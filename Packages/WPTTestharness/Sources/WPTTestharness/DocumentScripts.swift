import DOM
import DocumentParser
import PageScripts

/// A document's scripts as the parser reaches them: run by `runner`, after giving the
/// document its origin and its about base URL, so its scripts fetch from its origin, and a
/// srcdoc document's resolve URLs against its parent's base URL, while it parses, not only
/// once it has (#2288, #2283).
@MainActor
struct DocumentScripts: ScriptElementHandling {
  var runner: PageScriptRunner

  /// The about base URL of an about:srcdoc document; nil for any other.
  let aboutBaseURL: String?

  /// The document's origin; nil to leave it the new opaque one it was made with.
  var origin: DocumentOrigin?

  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    prepare(tree.dom.nodeDocument(of: script), in: &tree)
    runner.runScript(script, startLine: startLine, in: &tree)
  }

  /// Gives `document` its origin and, when it is a srcdoc document, its about base URL, when
  /// it does not have them yet.
  func prepare(_ document: NodeID, in tree: inout DocumentTree) {
    if let origin, tree.dom.origin(of: document) != origin {
      tree.dom.setOrigin(origin, of: document)
    }
    guard let aboutBaseURL, tree.dom.aboutBaseURL(of: document) == nil else { return }
    tree.dom.setAboutBaseURL(aboutBaseURL, of: document)
  }
}
