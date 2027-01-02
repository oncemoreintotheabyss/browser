import DOM
import PageFetching
import ScriptEngineInterface
import WPTPagePolicies
import WPTTestharness
import WebSecurity
import WebURL

/// The Content Security Policies of a page run against wptserve whose requests `Fetcher`
/// checks: before each goes out, at each redirect, and on its response. WebSecurity's
/// `PageDocumentPolicies` makes every other check, its scripts' requests among them, which it
/// checks with their elements' nonces before they are made.
@MainActor
final class FetchedPagePolicies {
  /// A document of the run, with its policies.
  private struct Document {
    weak var host: DocumentHost?
    let policies: PageDocumentPolicies
  }

  /// The page's document, then its frames' and popups', in the order they were made.
  private var documents: [Document] = []

  /// What the run asks of the page's own document.
  let page: PageDocumentPolicies

  init(page: TestharnessPage) {
    self.page = PageDocumentPolicies(page: page)
  }

  fileprivate func add(_ host: DocumentHost, policies: PageDocumentPolicies) {
    documents.append(Document(host: host, policies: policies))
  }

  /// The policies of the document `request` names as its client, the page's own when it names
  /// none. Two documents a request cannot tell apart, such as two srcdoc ones in one frame's
  /// place, have those of the later.
  func policies(for request: ResourceRequest) -> DocumentRequestPolicies? {
    let maker =
      request.client == nil
      ? documents.first
      : documents.last { $0.host?.resourceClient == request.client }
    guard let maker, let host = maker.host, let document = host.document else { return nil }
    let list =
      request.destination == "script"
      ? CSPList(selfOrigin: .opaque)
      : maker.policies.cspList(of: document, in: host.tree.dom)
    return DocumentRequestPolicies(cspList: list) { [weak host] in
      host?.violationReporting?.report([$0])
    }
  }
}

/// One document's policies as its run asks for them: `PageDocumentPolicies`, less the check of
/// its requests, which `Fetcher` makes.
@MainActor
final class FetchedDocumentPolicies: DocumentPolicies {
  private let run: FetchedPagePolicies
  private let policies: any DocumentPolicies

  init(run: FetchedPagePolicies, policies: any DocumentPolicies) {
    self.run = run
    self.policies = policies
  }

  var scriptPolicy: (any ScriptPolicyChecking)? { policies.scriptPolicy }
  var requestPolicy: (any RequestPolicyChecking)? { nil }
  var sandboxesOrigin: Bool { policies.sandboxesOrigin }

  func allowsFraming(
    at url: String, origin: DocumentOrigin, ancestorOrigins: [DocumentOrigin]
  ) -> Bool {
    policies.allowsFraming(at: url, origin: origin, ancestorOrigins: ancestorOrigins)
  }

  func setServices(of host: DocumentHost) {
    policies.setServices(of: host)
    if let policies = policies as? PageDocumentPolicies { run.add(host, policies: policies) }
  }

  func delivered(by headers: [HeaderEntry]) -> any DocumentPolicies {
    FetchedDocumentPolicies(run: run, policies: policies.delivered(by: headers))
  }

  func inherited(from document: NodeID, in tree: DOMTree) -> any DocumentPolicies {
    FetchedDocumentPolicies(run: run, policies: policies.inherited(from: document, in: tree))
  }
}
