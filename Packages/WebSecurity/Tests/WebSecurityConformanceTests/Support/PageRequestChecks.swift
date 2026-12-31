import DOM
import Foundation
import ScriptEngineInterface
import WPTTestharness
import WebSecurity
import WebURL

/// This package's Content Security Policy checks of the requests a page's window makes
/// (`CSPList`), as a page run through `WPTTestharness` asks for them, over the page's
/// policies (`PagePolicies`): "report violations for request" and "should request be
/// blocked", by the directive the request's destination names.
@MainActor
final class PageRequestChecks: RequestPolicyChecking {
  private let policies: PagePolicies

  /// The policies of the headers the server sends with the page.
  init(servedHeaders: [HeaderEntry]) {
    policies = PagePolicies(servedHeaders: servedHeaders)
  }

  func request(
    _ request: ResourceRequest, document: NodeID, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    guard let url = WebURL(request.url) else { return ScriptPolicyCheck(isBlocked: false) }
    let cspRequest = CSPRequest(
      url: url, destination: RequestDestination(rawValue: request.destination) ?? .none,
      integrityMetadata: request.integrity)
    return PageScriptChecks.check(cspRequest, by: policies.list(of: document, in: tree))
  }
}
