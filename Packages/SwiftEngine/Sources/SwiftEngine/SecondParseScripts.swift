import DOM
import DocumentLoader
import DocumentParser
import PageScripts

/// The scripts of a document that is parsed again to run them: before its first script, the
/// new document gets what loading gave the one it replaces, its URL, origin, and encoding.
@MainActor
struct SecondParseScripts: ScriptElementHandling {
  var runner: PageScriptRunner
  let loaded: LoadedDocument

  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    prepare(tree.dom.nodeDocument(of: script), in: &tree)
    runner.runScript(script, startLine: startLine, in: &tree)
  }

  /// Gives `document` the loaded document's URL, origin, and encoding, unless it has them.
  func prepare(_ document: NodeID, in tree: inout DocumentTree) {
    let origin = loaded.tree.dom.origin(of: loaded.document)
    guard tree.dom.origin(of: document) != origin else { return }
    tree.dom.setURL(loaded.url.serialized, of: document)
    tree.dom.setOrigin(origin, of: document)
    tree.dom.setEncodingName(loaded.encoding.name, of: document)
  }
}
