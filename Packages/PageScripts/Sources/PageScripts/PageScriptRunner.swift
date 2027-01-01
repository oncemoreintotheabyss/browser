import DOM
import DocumentParser
import ScriptEngineInterface

/// Runs a document's classic scripts in a realm while the document is parsed: inline and
/// parser-blocking scripts at their `</script>`, then, from ``finishParsing()``, the
/// `defer` scripts in order and the `async` ones in order.
///
/// External scripts are fetched before the parse (``ExternalScripts``) and handed in by
/// their `src` as written; one that is missing failed to load and is skipped.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
public struct PageScriptRunner: ScriptElementHandling {
  private let realm: any ScriptRealm
  private let documentURL: String

  /// The fetched scripts, by `src` as written. Each ``runScript(_:startLine:in:)`` reads its
  /// own, so a caller that can fetch while the parser waits may set a script just before the
  /// call that needs it, instead of every script before the parse.
  public var externalScripts: [String: ScriptSource]

  private let reportError: @MainActor (ScriptError) -> Void
  private let allowsInlineScript: @MainActor (NodeID, String, DOMTree) -> Bool
  private let document: DocumentHost?
  private var deferredScripts: [ScriptSource] = []
  private var asynchronousScripts: [ScriptSource] = []

  /// `externalScripts` maps each `src` attribute value, as written, to the fetched script.
  /// Uncaught exceptions go to `reportError`. An inline script runs only when
  /// `allowsInlineScript` allows its element and text: the document's Content Security Policy
  /// ("should element's inline behavior be blocked", in "prepare the script element").
  /// When the realm's bindings reach the page through `document`, the tree being parsed is
  /// lent to it while each script runs.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-inline
  public init(
    realm: any ScriptRealm,
    documentURL: String,
    externalScripts: [String: ScriptSource],
    reportError: @escaping @MainActor (ScriptError) -> Void,
    allowsInlineScript: @escaping @MainActor (NodeID, String, DOMTree) -> Bool = { _, _, _ in
      true
    },
    document: DocumentHost? = nil
  ) {
    self.realm = realm
    self.documentURL = documentURL
    self.externalScripts = externalScripts
    self.reportError = reportError
    self.allowsInlineScript = allowsInlineScript
    self.document = document
  }

  public mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    let scriptDocument = tree.dom.nodeDocument(of: script)
    // The parser makes the document without a URL; scripts resolve theirs against it.
    if tree.dom.url(of: scriptDocument) == "about:blank" {
      tree.dom.setURL(documentURL, of: scriptDocument)
    }
    document?.document = scriptDocument
    document?.readiness = .loading
    switch PreparedScript(script, in: tree.dom) {
    case nil, .emptySource:
      break
    case .inline(let text):
      guard allowsInlineScript(script, text, tree.dom) else { break }
      let inline = ScriptSource(
        text: text, url: documentURL, startLine: startLine ?? 1, element: script)
      run(inline, in: &tree)
    case .blocking(let source):
      if let blocking = external(source, of: script) { run(blocking, in: &tree) }
    case .deferred(let source):
      deferredScripts += external(source, of: script).map { [$0] } ?? []
    case .asynchronous(let source):
      asynchronousScripts += external(source, of: script).map { [$0] } ?? []
    }
  }

  /// The fetched script of `element`'s `src`, as `element`'s; nil when it failed to load.
  private func external(_ source: String, of element: NodeID) -> ScriptSource? {
    guard var script = externalScripts[source] else { return nil }
    script.element = element
    return script
  }

  /// Runs the scripts that wait for the end of parsing: "the end", step 3, then the
  /// `async` scripts, which are ready by then. With a document host, the document is
  /// interactive before them and `DOMContentLoaded` fires after them; its `load` is left to
  /// whoever knows what it waits for (`DocumentHost.finishLoading()`).
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-end
  public mutating func finishParsing() {
    document?.readiness = .interactive
    for script in deferredScripts + asynchronousScripts {
      run(script)
    }
    deferredScripts = []
    asynchronousScripts = []
    document?.loadEvents?.fireDOMContentLoaded()
  }

  /// ``finishParsing()`` for a runner with a document host: `tree` is the parsed tree,
  /// lent to the host while the scripts run.
  public mutating func finishParsing(in tree: inout DocumentTree) {
    guard let document else { return finishParsing() }
    document.lending(&tree) { finishParsing() }
  }

  /// Runs `script` with `tree` lent to the document host, if there is one.
  private func run(_ script: ScriptSource, in tree: inout DocumentTree) {
    guard let document else { return run(script) }
    document.lending(&tree) { run(script) }
  }

  private func run(_ script: ScriptSource) {
    do {
      try realm.runClassicScript(script)
    } catch {
      reportError(error)
    }
  }
}
