import DOM
import DocumentParser
import PageScripts

/// A frame document's scripts as the parser reaches them: run by `runner`, after giving the
/// document its about base URL, so a srcdoc document's scripts resolve URLs against its
/// parent's base URL while it parses, not only once it has (#2288).
@MainActor
struct FrameScripts: ScriptElementHandling {
  var runner: PageScriptRunner

  /// The about base URL of an about:srcdoc document; nil for any other.
  let aboutBaseURL: String?

  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    setAboutBaseURL(of: tree.dom.nodeDocument(of: script), in: &tree)
    runner.runScript(script, startLine: startLine, in: &tree)
  }

  /// Gives `document` its about base URL, when it is a srcdoc document without one yet.
  func setAboutBaseURL(of document: NodeID, in tree: inout DocumentTree) {
    guard let aboutBaseURL, tree.dom.aboutBaseURL(of: document) == nil else { return }
    tree.dom.setAboutBaseURL(aboutBaseURL, of: document)
  }
}
