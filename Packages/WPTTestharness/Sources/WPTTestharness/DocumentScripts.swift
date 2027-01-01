import DOM
import DocumentParser
import PageScripts
import ScriptEngineInterface

/// A document's scripts as the parser reaches them: run by `runner`, after giving the
/// document its origin, its about base URL, and its referrer policy, so its scripts fetch
/// from its origin with its policy, and a srcdoc document's resolve URLs against its parent's
/// base URL, while it parses, not only once it has (#2288, #2283).
@MainActor
struct DocumentScripts: ScriptElementHandling {
  var runner: PageScriptRunner

  /// The about base URL of an about:srcdoc document; nil for any other.
  let aboutBaseURL: String?

  /// The document's origin; nil to leave it the new opaque one it was made with.
  var origin: DocumentOrigin?

  /// The host whose `referrerPolicy` is the document's, or nil to leave it.
  var host: DocumentHost?

  /// The referrer policy the document's response gave it, or a srcdoc document inherited,
  /// which its `<meta name="referrer">` elements replace.
  var referrerPolicy = ""

  /// The document's URL, which it has before its first script is checked and runs; nil to
  /// leave it to the runner.
  var documentURL: String?

  /// The Content Security Policy checks of its external scripts; the runner asks its own of
  /// the inline ones.
  var policy = PageScriptPolicy(checking: nil)

  /// What fetches its external scripts; nil to run those the runner was given, read from the
  /// checkout.
  var fetches: ParserScriptFetches?

  /// Runs `script` unless the page's policy blocks it; a blocked external script's result is
  /// null, so its `error` fires, as "execute the script element" does.
  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    prepare(tree.dom.nodeDocument(of: script), in: &tree)
    guard policy.allowsParserScript(script, in: tree.dom, reportingTo: host) else {
      host?.scriptElementEvents?.fireError(at: script)
      return
    }
    prepareExternal(script, in: &tree)
    runner.runScript(script, startLine: startLine, in: &tree)
  }

  /// Fetches `script` when it is external and the run has a fetcher and a URL parser. An
  /// empty `src` names no script, and fires `error`.
  private mutating func prepareExternal(_ script: NodeID, in tree: inout DocumentTree) {
    guard let fetches, let host, host.urls != nil else { return }
    switch InsertedScript(script, in: tree.dom) {
    case .external(let source):
      fetches.fetch(source, of: script, for: &runner, in: &tree, host: host)
    case .emptySource:
      host.scriptElementEvents?.fireError(at: script)
    case nil, .inline:
      break
    }
  }

  /// Gives `document` its URL and its origin and, when it is a srcdoc document, its about
  /// base URL, when it does not have them yet, and its host the referrer policy its `<meta>`
  /// elements parsed so far set.
  func prepare(_ document: NodeID, in tree: inout DocumentTree) {
    if let documentURL, tree.dom.url(of: document) == "about:blank" {
      tree.dom.setURL(documentURL, of: document)
    }
    host?.referrerPolicy = DocumentReferrerPolicy.applyingMetaElements(
      in: document, of: tree.dom, to: referrerPolicy)
    if let origin, tree.dom.origin(of: document) != origin {
      tree.dom.setOrigin(origin, of: document)
    }
    guard let aboutBaseURL, tree.dom.aboutBaseURL(of: document) == nil else { return }
    tree.dom.setAboutBaseURL(aboutBaseURL, of: document)
  }
}
