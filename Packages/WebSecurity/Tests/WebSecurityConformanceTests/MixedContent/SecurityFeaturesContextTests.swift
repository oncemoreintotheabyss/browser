import Testing
import WebURL

@testable import WebSecurity

@Suite struct SecurityFeaturesContextTests {
  private let page = SecurityFeaturesContext(pagePolicy: "upgrade-insecure-requests")

  private func source(_ type: String, _ deliveries: [[String: String]] = [])
    -> TestCaseCall.SourceContext
  {
    TestCaseCall.SourceContext(type: type, policyDeliveries: deliveries)
  }

  @Test func aFrameFromTheNetworkInheritsTheInsecureRequestsPolicyButNotTheCSPList() throws {
    let frame = try #require(page.nested(source("iframe")))

    #expect(frame.policies == [])
    #expect(frame.insecureRequests.upgradesRequests)
    #expect(frame.ancestorOrigins.map(\.serialized) == ["https://web-platform.test:8443"])
  }

  @Test func aSrcdocDocumentKeepsItsCreatorsCSPListAndOrigin() throws {
    let srcdoc = try #require(page.nested(source("srcdoc")))

    #expect(srcdoc.policies == ["upgrade-insecure-requests"])
    #expect(srcdoc.origin.serialized == "https://web-platform.test:8443")
  }

  @Test func aDataFrameHasAnOpaqueOriginAndProhibitsMixedContentThroughItsAncestor() throws {
    let frame = try #require(page.nested(source("iframe-data")))

    #expect(frame.origin.serialized == "null")
    #expect(frame.fetch.mixedContent.prohibitsMixedSecurityContexts)
  }

  @Test func aWorkerHasItsOwnDeliveredPolicyAndNoAncestors() throws {
    let delivery = ["deliveryType": "http-rp", "key": "mixedContent", "value": "opt-in"]
    let worker = try #require(
      SecurityFeaturesContext(pagePolicy: nil).nested(source("worker-classic", [delivery])))

    #expect(worker.policies == ["block-all-mixed-content"])
    #expect(worker.ancestorOrigins.isEmpty)
    #expect(worker.insecureRequests.upgradesRequests == false)
  }

  @Test func aDataWorkerHasAnOpaqueOriginAndProhibitsMixedContentThroughItsOwner() throws {
    let worker = try #require(page.nested(source("worker-classic-data")))

    #expect(worker.origin.serialized == "null")
    #expect(worker.fetch.mixedContent.prohibitsMixedSecurityContexts)
  }

  @Test func anUnknownContextIsNil() {
    #expect(page.nested(source("iframe-elsewhere")) == nil)
  }
}
