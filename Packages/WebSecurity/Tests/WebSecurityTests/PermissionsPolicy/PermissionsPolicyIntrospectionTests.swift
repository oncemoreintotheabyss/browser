import Testing
import WebURL

@testable import WebSecurity

@Suite struct PermissionsPolicyIntrospectionTests {
  static let top = WebURL("https://a.example")!.origin
  static let other = WebURL("https://b.example")!.origin

  static func document(header: String?, reportOnly: String? = nil) -> PermissionsPolicyDocument {
    PermissionsPolicyDocument(
      policy: PermissionsPolicy(container: nil, origin: top, header: header),
      reportOnlyPolicy: reportOnly.map {
        PermissionsPolicy(container: nil, origin: top, header: $0, isReportOnly: true)
      },
      origin: top
    )
  }

  @Test func listsTheSupportedFeaturesAlphabetized() {
    let introspection = PermissionsPolicyIntrospection(document: Self.document(header: nil))

    #expect(introspection.features().first == "autoplay")
    #expect(introspection.features() == introspection.features().sorted())
  }

  @Test func aDocumentAllowsByItsDeclarationsThenItsDefaults() {
    let introspection = PermissionsPolicyIntrospection(
      document: Self.document(header: "payment=*"))

    #expect(introspection.allowsFeature("payment", origin: Self.other))
    #expect(introspection.allowsFeature("fullscreen"))
    #expect(introspection.allowsFeature("fullscreen", origin: Self.other) == false)
    #expect(introspection.allowsFeature("no-such-feature") == false)
  }

  @Test func anUndeclaredFeaturesAllowlistIsItsDefault() {
    let introspection = PermissionsPolicyIntrospection(document: Self.document(header: nil))

    #expect(introspection.allowlist(for: "picture-in-picture") == ["*"])
    #expect(introspection.allowlist(for: "fullscreen") == ["https://a.example"])
    #expect(introspection.allowlist(for: "no-such-feature") == [])
  }

  @Test func theDeclaredOriginFollowsSandboxThenSrcdocThenSrc() {
    let src = WebURL("https://b.example/frame.html")

    let sandboxed = PermissionsPolicyDeclaredOrigin.of(
      documentOrigin: Self.top, sandbox: "allow-scripts", src: src)
    let sameOriginSandbox = PermissionsPolicyDeclaredOrigin.of(
      documentOrigin: Self.top, sandbox: "allow-scripts ALLOW-SAME-ORIGIN", src: src)
    let srcdoc = PermissionsPolicyDeclaredOrigin.of(
      documentOrigin: Self.top, hasSrcdoc: true, src: src)
    let none = PermissionsPolicyDeclaredOrigin.of(documentOrigin: Self.top)

    #expect(sandboxed.serialized == "null")
    #expect(sameOriginSandbox.serialized == "https://b.example")
    #expect(srcdoc.serialized == "https://a.example")
    #expect(none.serialized == "https://a.example")
  }

  @Test func aContainerReportsWhatItsFrameWouldInheritDisabled() {
    let parent = Self.document(header: "fullscreen=self;report-to=main")
    let container = PermissionsPolicy.Container(
      documentPolicy: parent.policy, documentOrigin: Self.top)

    let violations = container.potentialViolations(
      declaredOrigin: Self.other, allowAttribute: nil, srcAttribute: "https://b.example/")

    let fullscreen = violations.first { $0.feature == "fullscreen" }
    #expect(fullscreen?.disposition == .enforce)
    #expect(fullscreen?.endpoint == "main")
    #expect(fullscreen?.srcAttribute == "https://b.example/")
    #expect(violations.contains { $0.feature == "picture-in-picture" } == false)
  }

  @Test func aContainerReportsWhatOnlyTheReportOnlyPolicyDisables() {
    let parent = Self.document(header: nil, reportOnly: "picture-in-picture=()")
    let container = PermissionsPolicy.Container(
      documentPolicy: parent.policy,
      documentReportOnlyPolicy: parent.reportOnlyPolicy,
      documentOrigin: Self.top,
      containerPolicy: ["fullscreen": .all]
    )

    let violations = container.potentialViolations(
      declaredOrigin: Self.top, allowAttribute: "fullscreen", srcAttribute: nil)

    #expect(violations.map(\.feature) == ["picture-in-picture"])
    #expect(violations.first?.disposition == .report)
    #expect(violations.first?.allowAttribute == "fullscreen")
  }

  @Test func aRequestUsesAFeatureOnlyFromAWindowThatEnablesItForTheRequestsOrigin() {
    let client = Self.document(header: "payment=(self \"https://b.example\")")

    let allowed = PermissionsPolicyDocument.shouldRequestBeAllowed(
      toUse: "payment", requestOrigin: Self.other, client: client)
    let disallowed = PermissionsPolicyDocument.shouldRequestBeAllowed(
      toUse: "fullscreen", requestOrigin: Self.other, client: client)
    let noWindow = PermissionsPolicyDocument.shouldRequestBeAllowed(
      toUse: "payment", requestOrigin: Self.top, client: nil)

    #expect(allowed.isAllowed)
    #expect(disallowed.isAllowed == false)
    #expect(disallowed.violation?.disposition == .enforce)
    #expect(noWindow.isAllowed == false)
  }
}
