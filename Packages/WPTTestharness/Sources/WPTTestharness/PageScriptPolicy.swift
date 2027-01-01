import DOM
import Foundation
import PageScripts
import ScriptEngineInterface

/// The run's Content Security Policy checks of a document's `script` elements, through the
/// caller's `ScriptPolicyChecking`, each check's violations reported to the document's
/// host, whose engine fires them at the document; without one, every script runs.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
struct PageScriptPolicy {
  let checking: (any ScriptPolicyChecking)?

  /// Whether the inline script `element`, whose text is `text`, may run.
  func allowsInline(
    _ element: NodeID, text: String, isParserInserted: Bool, in tree: DOMTree,
    reportingTo host: DocumentHost?
  ) -> Bool {
    guard let checking else { return true }
    let check = checking.inlineScript(
      element, text: text, nonce: Self.nonce(of: element, in: tree, host: host),
      isParserInserted: isParserInserted, in: tree)
    return Self.allows(check, reportingTo: host)
  }

  /// The element's cryptographic nonce: the slot the engine keeps, which nonce hiding leaves
  /// it in, or its `nonce` attribute when no change reached the slot.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
  static func nonce(of element: NodeID, in tree: DOMTree, host: DocumentHost?) -> String {
    host?.cryptographicNonces?.cryptographicNonce(of: element)
      ?? tree.attribute(localName: "nonce", namespace: nil, of: element) ?? ""
  }

  /// Whether the external script `element` may be fetched, from `url`. A script a script
  /// inserted names its host's document as the request's client; the parser's names none,
  /// as the host does not hold the tree while it is parsed.
  func allowsRequest(
    for element: NodeID, url: String, isParserInserted: Bool, in tree: DOMTree,
    reportingTo host: DocumentHost?
  ) -> Bool {
    guard let checking else { return true }
    let client = isParserInserted ? nil : host?.resourceClient
    let request = ScriptRequest(element, url: url, in: tree, client: client)
    let check = checking.scriptRequest(
      request.resourceRequest, element: element,
      nonce: Self.nonce(of: element, in: tree, host: host), isParserInserted: isParserInserted,
      in: tree)
    return Self.allows(check, reportingTo: host)
  }

  /// Whether the parser's `script` element `element` may run: an inline one by its text is
  /// asked by the runner, an external one here, by its `src` resolved against its document's
  /// URL as the page's scripts are read.
  func allowsParserScript(
    _ element: NodeID, in tree: DOMTree, reportingTo host: DocumentHost?
  ) -> Bool {
    guard checking != nil, case .external(let source) = InsertedScript(element, in: tree)
    else { return true }
    let document = tree.nodeDocument(of: element)
    let documentURL = URL(string: tree.aboutBaseURL(of: document) ?? tree.url(of: document))
    guard let url = URL(string: source, relativeTo: documentURL)?.absoluteString else {
      return true
    }
    return allowsRequest(
      for: element, url: url, isParserInserted: true, in: tree, reportingTo: host)
  }

  private static func allows(_ check: ScriptPolicyCheck, reportingTo host: DocumentHost?) -> Bool {
    if !check.violations.isEmpty { host?.violationReporting?.report(check.violations) }
    return !check.isBlocked
  }
}
