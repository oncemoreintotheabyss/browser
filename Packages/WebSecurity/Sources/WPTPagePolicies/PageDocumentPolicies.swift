public import DOM
public import PageStyle
public import ScriptEngineInterface
public import WPTTestharness
public import WebSecurity

/// The Content Security Policies of one document of a page run through `WPTTestharness`
/// (`PagePolicies`) and every check of them this package has, which the page and each of its
/// frames' documents has one of.
@MainActor
public final class PageDocumentPolicies: DocumentPolicies {
  private let policies: PagePolicies

  /// The inline styles blocked in any of the run's documents, and the computed style they
  /// share.
  private let inlineStyles: BlockedInlineStyles

  /// The computed style of the run's documents, where no blocked inline style applies.
  public var computedStyle: PageComputedStyle { inlineStyles.computedStyle }

  public let scriptPolicy: (any ScriptPolicyChecking)?
  public let requestPolicy: (any RequestPolicyChecking)?

  /// The page's, which the headers the server sends with it deliver.
  public convenience init(page: TestharnessPage) {
    self.init(
      policies: PagePolicies(servedHeaders: page.servedHeaders),
      inlineStyles: BlockedInlineStyles())
  }

  private init(policies: PagePolicies, inlineStyles: BlockedInlineStyles) {
    self.policies = policies
    self.inlineStyles = inlineStyles
    scriptPolicy = PageScriptChecks(policies: policies)
    requestPolicy = PageRequestChecks(policies: policies)
  }

  public var sandboxesOrigin: Bool { policies.sandboxesOrigin }

  public func allowsFraming(
    at url: String, origin: DocumentOrigin, ancestorOrigins: [DocumentOrigin]
  ) -> Bool {
    policies.allowsFraming(at: url, origin: origin, ancestorOrigins: ancestorOrigins)
  }

  /// The document's CSP list as it is now, for a caller whose fetcher checks each request
  /// itself, at each redirect and on its response too, in place of ``requestPolicy``.
  public func cspList(of document: NodeID, in tree: DOMTree) -> CSPList {
    policies.list(of: document, in: tree)
  }

  public func setServices(of host: DocumentHost) {
    host.baseURLs = PageBaseURLs(policies: policies)
    host.eventHandlerAttributes = PageHandlerChecks(policies: policies)
    host.inlineStyles = PageInlineStyles(policies: policies, blocked: inlineStyles)
    host.policyDelivery = PagePolicyDelivery(policies: policies)
    host.trustedTypes = PageTrustedTypes(policies: policies)
    host.webSockets = PageWebSockets(policies: policies)
  }

  public func delivered(by headers: [HeaderEntry]) -> any DocumentPolicies {
    PageDocumentPolicies(
      policies: PagePolicies(servedHeaders: headers), inlineStyles: inlineStyles)
  }

  public func inherited(from document: NodeID, in tree: DOMTree) -> any DocumentPolicies {
    PageDocumentPolicies(
      policies: PagePolicies(inheriting: policies.list(of: document, in: tree)),
      inlineStyles: inlineStyles)
  }
}
