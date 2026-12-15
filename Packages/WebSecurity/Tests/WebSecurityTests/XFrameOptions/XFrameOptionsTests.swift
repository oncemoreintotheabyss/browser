import Testing
import WebURL

@testable import WebSecurity

@Suite struct XFrameOptionsTests {
  private let site = WebURL("https://a.example/page")!.origin
  private let other = WebURL("https://b.example/page")!.origin

  private func allows(
    _ values: [String]?, policy: String? = nil, containers: [WebURL.Origin]? = nil
  ) -> Bool {
    let list = CSPList(
      contentSecurityPolicy: policy.map { [$0] } ?? [], contentSecurityPolicyReportOnly: [],
      responseURL: WebURL("https://a.example/frame")!)
    return XFrameOptions.allowsFraming(
      values: values, cspList: list, destinationOrigin: site,
      containerOrigins: containers ?? [site])
  }

  @Test func aTopLevelDocumentIsNeverChecked() {
    #expect(allows(["DENY"], containers: []))
  }

  @Test func noHeaderAllows() {
    #expect(allows(nil))
  }

  @Test func denyBlocksWhateverItsCase() {
    #expect(!allows(["DENY"]))
    #expect(!allows(["denY"]))
  }

  @Test func sameOriginAllowsOnlyWhenEveryContainerIsSameOrigin() {
    #expect(allows(["SAMEORIGIN"]))
    #expect(!allows(["SAMEORIGIN"], containers: [other]))
    #expect(!allows(["SAMEORIGIN"], containers: [site, other]))
  }

  @Test func anInvalidValueAllows() {
    #expect(allows(["ALLOWALL"]))
    #expect(allows(["INVALID", "INVALID"]))
    #expect(allows(["INVALID", ""]))
  }

  @Test func severalValuesIncludingAKnownOneBlock() {
    #expect(!allows(["SAMEORIGIN", "INVALID"]))
    #expect(!allows(["ALLOWALL", ""]))
    #expect(allows(["SAMEORIGIN", "sameOrigin"]))
  }

  @Test func anEnforcedFrameAncestorsDirectiveOverridesIt() {
    #expect(allows(["DENY"], policy: "frame-ancestors 'self'"))
    #expect(!allows(["DENY"], policy: "default-src 'self'"))
  }
}
