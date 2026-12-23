import DOM
import DocumentParser

/// The external classic scripts a document will run, found in a first parse without
/// scripts, so that they can be fetched before the parse that runs them.
///
/// A script inserted by another script is not found this way; nothing inserts scripts that
/// run yet.
public enum ExternalScripts {
  /// The `src` values of the document's external classic scripts, as written, in tree
  /// order, each once.
  public static func sources(in tree: DocumentTree, document: NodeID) -> [String] {
    var seen: Set<String> = []
    return tree.dom.descendants(of: document)
      .filter { tree.dom.localName(of: $0) == "script" }
      .compactMap { source(of: PreparedScript($0, in: tree.dom)) }
      .filter { seen.insert($0).inserted }
  }

  private static func source(of script: PreparedScript?) -> String? {
    switch script {
    case .asynchronous(let source), .blocking(let source), .deferred(let source): source
    case .emptySource, .inline, nil: nil
    }
  }
}
