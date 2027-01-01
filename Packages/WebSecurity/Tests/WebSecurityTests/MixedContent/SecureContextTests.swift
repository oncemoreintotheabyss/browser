import Testing
import WebURL

@testable import WebSecurity

@Suite struct SecureContextTests {
  static func url(_ text: String) -> WebURL { WebURL(text)! }

  @Test(arguments: [
    ("https://a.example/", true), ("wss://a.example/", true), ("http://a.example/", false),
    ("ws://a.example/", false), ("http://127.0.0.1/", true), ("http://127.255.0.9:81/", true),
    ("http://128.0.0.1/", false), ("http://[::1]/", true), ("http://[::2]/", false),
    ("http://localhost/", true), ("http://localhost./", true), ("http://a.localhost/", true),
    ("http://localhost.example/", false), ("file:///tmp/a.html", true), ("data:text/html,x", true),
    ("about:blank", true), ("about:srcdoc", true), ("about:other", false),
    ("blob:https://a.example/uuid", true), ("blob:http://a.example/uuid", false),
  ])
  func potentiallyTrustworthyURLs(text: String, expected: Bool) {
    #expect(Trustworthiness.standard.isPotentiallyTrustworthy(Self.url(text)) == expected)
  }

  @Test func theBrowserCanTrustMoreSchemesAndOrigins() {
    let configured = Trustworthiness(
      authenticatedSchemes: ["app"],
      trustworthyOrigins: ["http://dev.example:8080"]
    )
    #expect(configured.isPotentiallyTrustworthy(Self.url("http://dev.example:8080/x").origin))
    #expect(!configured.isPotentiallyTrustworthy(Self.url("http://dev.example/x").origin))
    #expect(!Trustworthiness.standard.isPotentiallyTrustworthy(WebURL.Origin.opaque))
  }

  /// web-platform-tests `secure-contexts/basic-popup-and-iframe-tests.https.js`: an `https:`
  /// document is a secure context in a popup (its own top-level creation URL) and in an
  /// `https:` creator's iframe, not in an `http:` creator's iframe; a `blob:` document follows
  /// its creator's origin; `srcdoc` follows the top-level document.
  @Test func popupsAndFramesFollowTheirTopLevelCreationURL() {
    let secure = { (topLevel: String) in
      SecureContext.isSecureContext(.window, topLevelCreationURL: Self.url(topLevel))
    }
    #expect(secure("https://a.example/popup.html"))
    #expect(!secure("http://a.example/"))  // an https: iframe in an http: creator
    #expect(secure("blob:https://a.example/uuid"))
    #expect(!secure("blob:http://a.example/uuid"))
    #expect(!secure("data:text/html,x"))  // nested-data-url-iframe: a data: top level never is
    #expect(
      SecureContext.isSecureContext(.worklet, topLevelCreationURL: Self.url("http://a.example/")))
    #expect(
      !SecureContext.isSecureContext(
        .worker(ownerIsSecureContext: false),
        topLevelCreationURL: Self.url("https://a.example/")
      )
    )
  }

  @Test func mixedContentFollowsTheClientAndItsAncestors() {
    let https = Self.url("https://a.example/").origin
    let http = Self.url("http://a.example/").origin
    #expect(MixedContent(clientOrigin: https).prohibitsMixedSecurityContexts)
    #expect(!MixedContent(clientOrigin: http).prohibitsMixedSecurityContexts)
    // An http: frame of an https: page, and a data: frame of one, still prohibit.
    #expect(
      MixedContent(clientOrigin: http, ancestorOrigins: [https]).prohibitsMixedSecurityContexts)
    #expect(
      MixedContent(clientOrigin: .opaque, ancestorOrigins: [https]).prohibitsMixedSecurityContexts)
  }

  @Test func aWorkersMixedContentFollowsItsOriginAndItsOwner() {
    let https = Self.url("https://a.example/").origin
    let prohibits = { (origin: WebURL.Origin, owner: Bool) in
      MixedContent(workerOrigin: origin, ownerProhibitsMixedSecurityContexts: owner)
        .prohibitsMixedSecurityContexts
    }
    #expect(prohibits(https, false))
    // A data: worker of an https: page, and of an http: one.
    #expect(prohibits(.opaque, true))
    #expect(!prohibits(.opaque, false))
  }

  @Test func onlyUpgradeableRequestsToDomainsAreUpgraded() {
    let mixed = MixedContent(clientOrigin: Self.url("https://a.example/").origin)
    let upgrade = { (text: String, destination: RequestDestination, initiator: RequestInitiator) in
      mixed.upgraded(Self.url(text), destination: destination, initiator: initiator).serialized
    }
    #expect(upgrade("http://b.example/i.png", .image, .none) == "https://b.example/i.png")
    #expect(upgrade("http://b.example:8080/v", .video, .none) == "https://b.example:8080/v")
    #expect(upgrade("http://b.example/i.png", .image, .imageset) == "http://b.example/i.png")
    #expect(upgrade("http://b.example/s.js", .script, .none) == "http://b.example/s.js")
    #expect(upgrade("http://10.0.0.1/i.png", .image, .none) == "http://10.0.0.1/i.png")
    let insecure = MixedContent(clientOrigin: Self.url("http://a.example/").origin)
    #expect(
      insecure.upgraded(Self.url("http://b.example/i"), destination: .image, initiator: .none)
        .scheme == "http")
  }

  @Test func topLevelNavigationsAndUserChoicesAreNotBlocked() {
    let mixed = MixedContent(clientOrigin: Self.url("https://a.example/").origin)
    let target = Self.url("http://b.example/")
    #expect(
      mixed.shouldBlockRequest(
        currentURL: target, destination: .iframe, isTopLevelNavigation: false))
    #expect(
      !mixed.shouldBlockRequest(
        currentURL: target, destination: .document, isTopLevelNavigation: true))
    #expect(
      mixed.shouldBlockResponse(
        responseURL: target, destination: .script, isTopLevelNavigation: false))
    var allowed = mixed
    allowed.userAllowsMixedContent = true
    #expect(
      !allowed.shouldBlockRequest(
        currentURL: target, destination: .script, isTopLevelNavigation: false))
    #expect(
      mixed.shouldAbortNavigationOrDownload(
        sourceDocumentURL: Self.url("https://a.example/"),
        responseURLList: [Self.url("https://b.example/file"), target]
      )
    )
  }

  @Test func upgradeInsecureRequestsSparesOtherHostsTopLevelNavigations() throws {
    let document = Self.url("https://a.example/")
    let list = CSPList(
      contentSecurityPolicy: ["upgrade-insecure-requests"],
      contentSecurityPolicyReportOnly: [],
      responseURL: document
    )
    let policy = InsecureRequestsPolicy(cspList: list, url: document)
    #expect(policy.upgradesRequests)
    let upgrade = { (text: String, isNavigation: Bool, isForm: Bool, isNested: Bool) in
      policy.upgraded(
        Self.url(text),
        isNavigation: isNavigation,
        isFormSubmission: isForm,
        targetIsNested: isNested
      ).scheme
    }
    #expect(upgrade("http://b.example/i.png", false, false, false) == "https")
    #expect(upgrade("http://b.example/", true, false, false) == "http")
    #expect(upgrade("http://a.example/", true, false, false) == "https")
    #expect(upgrade("http://b.example/submit", true, true, false) == "https")
    #expect(upgrade("http://b.example/frame", true, false, true) == "https")
    let reportOnly = CSPList(
      contentSecurityPolicy: [],
      contentSecurityPolicyReportOnly: ["upgrade-insecure-requests"],
      responseURL: document
    )
    #expect(!InsecureRequestsPolicy(cspList: reportOnly, url: document).upgradesRequests)
    let nested = InsecureRequestsPolicy(
      cspList: CSPList(selfOrigin: .opaque), url: document, inherited: policy)
    #expect(nested.upgradesRequests)
  }
}
