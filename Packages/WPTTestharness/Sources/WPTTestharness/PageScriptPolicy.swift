import DOM
import Foundation
import PageScripts
import ScriptEngineInterface

/// The run's Content Security Policy checks of a document's `script` elements, through the
/// caller's `ScriptPolicyChecking`; without one, every script runs.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
struct PageScriptPolicy {
  let checking: (any ScriptPolicyChecking)?

  /// Whether the inline script `element`, whose text is `text`, may run.
  func allowsInline(
    _ element: NodeID, text: String, isParserInserted: Bool, in tree: DOMTree
  ) -> Bool {
    guard let checking else { return true }
    return !checking.inlineScript(
      element, text: text, isParserInserted: isParserInserted, in: tree
    ).isBlocked
  }

  /// Whether the external script `element` may be fetched, from `url`, by `client`.
  func allowsRequest(
    for element: NodeID, url: String, isParserInserted: Bool, client: ResourceClient?,
    in tree: DOMTree
  ) -> Bool {
    guard let checking else { return true }
    let request = ScriptRequest(element, url: url, in: tree, client: client)
    return !checking.scriptRequest(
      request.resourceRequest, element: element, isParserInserted: isParserInserted, in: tree
    ).isBlocked
  }

  /// Whether the parser's `script` element `element` may run: an inline one by its text is
  /// asked by the runner, an external one here, by its `src` resolved against its document's
  /// URL as the page's scripts are read. The request names no client: the host does not
  /// hold the tree while it is parsed.
  func allowsParserScript(_ element: NodeID, in tree: DOMTree) -> Bool {
    guard checking != nil, case .external(let source) = InsertedScript(element, in: tree)
    else { return true }
    let documentURL = URL(string: tree.url(of: tree.nodeDocument(of: element)))
    guard let url = URL(string: source, relativeTo: documentURL)?.absoluteString else {
      return true
    }
    return allowsRequest(
      for: element, url: url, isParserInserted: true, client: nil, in: tree)
  }
}
