import WebURL

@testable import WebSecurity

/// The environment a generated security-features scenario fetches its subresource from: the
/// top-level page, or the nested contexts of the scenario's `source_context_list` inside it,
/// as `common/security-features/resources/common.sub.js` makes them. Each context gets what
/// HTML and the specs give it, through this package's calls.
///
/// - A frame loaded from the network (`iframe`) is a same-origin `https` document with only its
///   own policies; `iframe-blank` (`about:blank`), `srcdoc`, and `iframe-data` (`data:`, opaque
///   origin) keep their creator's CSP list (HTML's policy container inheritance).
///   Mixed content looks at their ancestors' origins (section 4.3).
/// - A worker (`worker-*`, `sharedworker-*`) is a same-origin `https` script with only its own
///   policies; a `-data` worker is a `data:` script with an opaque origin, which keeps its
///   creator's CSP list. A worker has no ancestors (section 4.3 looks at them for a window);
///   its mixed content follows its owner's.
/// - Every nested context inherits its creator's insecure requests policy (Upgrade Insecure
///   Requests section 3.3, for nested browsing contexts and for workers).
struct SecurityFeaturesContext {
  static let nestedDocument = WebURL(
    "https://web-platform.test:8443/common/security-features/scope/document.py")!
  static let workerScript = WebURL(
    "https://web-platform.test:8443/common/security-features/scope/worker.py")!

  var url: WebURL
  var origin: WebURL.Origin
  var ancestorOrigins: [WebURL.Origin] = []
  var policies: [String]
  var insecureRequests: InsecureRequestsPolicy
  var mixedContent: MixedContent

  /// The top-level page, delivered with `policy`.
  init(pagePolicy policy: String?) {
    url = SecurityFeaturesFetch.document
    origin = url.origin
    policies = policy.map { [$0] } ?? []
    insecureRequests = InsecureRequestsPolicy(cspList: Self.cspList(policies, url: url), url: url)
    mixedContent = MixedContent(clientOrigin: origin)
  }

  /// The context `source` creates inside this one, or nil for a kind this does not know.
  func nested(_ source: TestCaseCall.SourceContext) -> SecurityFeaturesContext? {
    guard let kind = Kind(source.type) else { return nil }

    var nested = self
    let delivered = source.policyDeliveries.compactMap(Self.policy)
    switch kind {
    case .frame(let inherits, let isOpaque):
      nested.url = inherits ? url : Self.nestedDocument
      nested.ancestorOrigins = ancestorOrigins + [origin]
      nested.origin = isOpaque ? .opaque : nested.url.origin
      nested.policies = (inherits ? policies : []) + delivered
      nested.mixedContent = MixedContent(
        clientOrigin: nested.origin, ancestorOrigins: nested.ancestorOrigins)
    case .worker(let isData):
      nested.url = Self.workerScript
      nested.ancestorOrigins = []
      nested.origin = isData ? .opaque : nested.url.origin
      nested.policies = (isData ? policies : []) + delivered
      nested.mixedContent = MixedContent(
        workerOrigin: nested.origin,
        ownerProhibitsMixedSecurityContexts: mixedContent.prohibitsMixedSecurityContexts)
    }
    let list = Self.cspList(nested.policies, url: nested.url)
    nested.insecureRequests = InsecureRequestsPolicy(
      cspList: list, url: nested.url, inherited: insecureRequests)
    return nested
  }

  /// The fetch this context's subresource requests go through.
  var fetch: SecurityFeaturesFetch {
    var fetch = SecurityFeaturesFetch()
    fetch.mixedContent = mixedContent
    fetch.insecureRequests = insecureRequests
    return fetch
  }

  private enum Kind {
    case frame(inherits: Bool, isOpaque: Bool)
    case worker(isData: Bool)

    init?(_ type: String) {
      switch type {
      case "iframe": self = .frame(inherits: false, isOpaque: false)
      case "iframe-blank", "srcdoc": self = .frame(inherits: true, isOpaque: false)
      case "iframe-data": self = .frame(inherits: true, isOpaque: true)
      case "sharedworker-classic", "sharedworker-module", "worker-classic", "worker-module":
        self = .worker(isData: false)
      case "sharedworker-classic-data", "sharedworker-module-data", "worker-classic-data",
        "worker-module-data":
        self = .worker(isData: true)
      default: return nil
      }
    }
  }

  /// The `Content-Security-Policy` a policy delivery stands for: `mixedContent` `opt-in` is
  /// `block-all-mixed-content`, `upgradeInsecureRequests` `upgrade` is
  /// `upgrade-insecure-requests`.
  static func policy(_ delivery: [String: String]) -> String? {
    switch (delivery["key"], delivery["value"]) {
    case ("mixedContent", "opt-in"): "block-all-mixed-content"
    case ("upgradeInsecureRequests", "upgrade"): "upgrade-insecure-requests"
    default: nil
    }
  }

  private static func cspList(_ policies: [String], url: WebURL) -> CSPList {
    CSPList(contentSecurityPolicy: policies, contentSecurityPolicyReportOnly: [], responseURL: url)
  }
}
