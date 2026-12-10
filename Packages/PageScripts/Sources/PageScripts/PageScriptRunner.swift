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
  private let externalScripts: [String: ScriptSource]
  private let reportError: @MainActor (ScriptError) -> Void
  private let allowsInlineScript: @MainActor (NodeID, String, DOMTree) -> Bool
  private var deferredScripts: [ScriptSource] = []
  private var asynchronousScripts: [ScriptSource] = []

  /// `externalScripts` maps each `src` attribute value, as written, to the fetched script.
  /// Uncaught exceptions go to `reportError`. An inline script runs only when
  /// `allowsInlineScript` allows its element and text: the document's Content Security Policy
  /// ("should element's inline behavior be blocked", in "prepare the script element").
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-inline
  public init(
    realm: any ScriptRealm,
    documentURL: String,
    externalScripts: [String: ScriptSource],
    reportError: @escaping @MainActor (ScriptError) -> Void,
    allowsInlineScript: @escaping @MainActor (NodeID, String, DOMTree) -> Bool = { _, _, _ in
      true
    }
  ) {
    self.realm = realm
    self.documentURL = documentURL
    self.externalScripts = externalScripts
    self.reportError = reportError
    self.allowsInlineScript = allowsInlineScript
  }

  public mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    switch PreparedScript(script, in: tree.dom) {
    case nil:
      break
    case .inline(let text):
      guard allowsInlineScript(script, text, tree.dom) else { break }
      run(ScriptSource(text: text, url: documentURL, startLine: startLine ?? 1))
    case .blocking(let source):
      externalScripts[source].map(run)
    case .deferred(let source):
      deferredScripts += externalScripts[source].map { [$0] } ?? []
    case .asynchronous(let source):
      asynchronousScripts += externalScripts[source].map { [$0] } ?? []
    }
  }

  /// Runs the scripts that wait for the end of parsing: "the end", step 3, then the
  /// `async` scripts, which are ready by then.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-end
  public mutating func finishParsing() {
    for script in deferredScripts + asynchronousScripts {
      run(script)
    }
    deferredScripts = []
    asynchronousScripts = []
  }

  private func run(_ script: ScriptSource) {
    do {
      try realm.runClassicScript(script)
    } catch {
      reportError(error)
    }
  }
}
