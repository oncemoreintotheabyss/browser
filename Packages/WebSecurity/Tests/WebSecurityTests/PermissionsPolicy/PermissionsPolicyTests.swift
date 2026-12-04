import Testing
import WebURL

@testable import WebSecurity

@Suite struct PermissionsPolicyTests {
  static let top = WebURL("https://a.example/")!.origin
  static let cross = WebURL("https://b.example/")!.origin

  @Test func headersAreStructuredFieldDictionaries() {
    let declared = DeclaredPermissionsPolicy(
      parsingHeader:
        #"fullscreen=(self "https://b.example");report-to=ep, payment=*, camera=(), unknown=*, autoplay="https://b.example""#,
      origin: Self.top,
      registry: .standard
    )
    #expect(declared.declarations.keys.sorted() == ["autoplay", "fullscreen", "payment"])
    #expect(declared.reportingConfiguration == ["fullscreen": "ep"])
    #expect(declared.declarations["fullscreen"]?.matches(Self.cross) == true)
    #expect(declared.declarations["fullscreen"]?.matches(Self.top) == true)
    #expect(declared.declarations["payment"]?.isAll == true)
    #expect(declared.declarations["autoplay"]?.matches(Self.cross) == true)
    let malformed = DeclaredPermissionsPolicy(
      parsingHeader: "fullscreen=self;", origin: Self.top, registry: .standard)
    #expect(malformed.declarations.isEmpty)
  }

  @Test func allowAttributesDefaultToSrcAndSkipWhatIsNotAnOrigin() {
    let parse = { (value: String) in
      PermissionsPolicyDirective.parse(
        value, containerOrigin: Self.top, targetOrigin: Self.cross, registry: .standard)
    }
    let directive = parse("fullscreen; payment 'none'; autoplay *; fullscreen 'none'; nope")
    #expect(directive.keys.sorted() == ["autoplay", "fullscreen", "payment"])
    #expect(directive["fullscreen"]?.matches(Self.cross) == true)
    #expect(directive["fullscreen"]?.matches(Self.top) == false)
    #expect(directive["payment"]?.matches(Self.cross) == false)
    #expect(directive["autoplay"]?.isAll == true)
    let skipped = parse("payment blob:https://b.example/x https://u:p@b.example/ 'SELF'")
    #expect(skipped["payment"]?.expressions.isEmpty == true)
    #expect(skipped["payment"]?.matches(Self.top) == true)
  }

  @Test func allowFullscreenAllowsEverywhereUnlessAllowNamedIt() {
    let named = PermissionsPolicyDirective.containerPolicy(
      allow: "fullscreen 'none'",
      allowFullscreen: true,
      documentOrigin: Self.top,
      declaredOrigin: Self.cross,
      registry: .standard
    )
    #expect(named["fullscreen"]?.matches(Self.cross) == false)
    let unnamed = PermissionsPolicyDirective.containerPolicy(
      allow: nil,
      allowFullscreen: true,
      documentOrigin: Self.top,
      declaredOrigin: Self.cross,
      registry: .standard
    )
    #expect(unnamed["fullscreen"]?.isAll == true)
  }

  /// `picture-in-picture` defaults to `*`, `payment` to `'self'`: web-platform-tests'
  /// `*-default-permissions-policy.https.sub.html`.
  @Test func defaultAllowlistsDecideCrossOriginFrames() {
    let topPolicy = PermissionsPolicy(container: nil, origin: Self.top)
    let container = PermissionsPolicy.Container(documentPolicy: topPolicy, documentOrigin: Self.top)
    let frame = PermissionsPolicy(container: container, origin: Self.cross)
    let document = PermissionsPolicyDocument(policy: frame, origin: Self.cross)
    #expect(document.isFeatureEnabled("picture-in-picture", for: Self.cross).isEnabled)
    #expect(!document.isFeatureEnabled("payment", for: Self.cross).isEnabled)
    #expect(!document.isFeatureEnabled("not-a-feature", for: Self.cross).isEnabled)
    #expect(
      PermissionsPolicyDocument(policy: topPolicy, origin: Self.top).isFeatureEnabled(
        "payment", for: Self.top
      ).isEnabled)
  }

  @Test func violationsNameTheirDispositionAndEndpoint() {
    let policy = PermissionsPolicy(
      container: nil, origin: Self.top, header: "payment=();report-to=enforced")
    let reportOnly = PermissionsPolicy(
      container: nil,
      origin: Self.top,
      header: "fullscreen=();report-to=watching",
      isReportOnly: true
    )
    let document = PermissionsPolicyDocument(
      policy: policy, reportOnlyPolicy: reportOnly, origin: Self.top)
    let payment = document.isFeatureEnabled("payment", for: Self.top)
    #expect(!payment.isEnabled)
    #expect(
      payment.violation
        == PermissionsPolicyViolation(
          feature: "payment", disposition: .enforce, endpoint: "enforced"))
    let fullscreen = document.isFeatureEnabled("fullscreen", for: Self.top)
    #expect(fullscreen.isEnabled)
    #expect(
      fullscreen.violation
        == PermissionsPolicyViolation(
          feature: "fullscreen", disposition: .report, endpoint: "watching"))
    #expect(document.isFeatureEnabled("payment", for: Self.top, report: false).violation == nil)
  }
}
