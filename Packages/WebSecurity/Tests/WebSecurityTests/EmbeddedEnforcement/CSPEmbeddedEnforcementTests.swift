import Testing
import WebURL

@testable import WebSecurity

@Suite struct CSPEmbeddedEnforcementTests {
  private let embedder = WebURL("https://embedder.example/")!.origin
  private let response = WebURL("https://embedee.example/page")!

  private func policies(_ values: String...) -> [ContentSecurityPolicy] {
    ContentSecurityPolicy.policies(parsingHeaderValues: values, disposition: .enforce)
  }

  private func isBlocked(
    _ required: String?, by values: [ContentSecurityPolicy], allowCSPFrom: String? = nil
  ) -> Bool {
    CSPEmbeddedEnforcement.isBlocked(
      responseURL: response, responsePolicies: values, allowCSPFrom: allowCSPFrom,
      requestOrigin: embedder, requiredCSP: required)
  }

  @Test(arguments: [
    ("script-src 'none'", true),
    ("not-a-directive https://whatever.not-a-tld", true),
    ("", false),
    ("script-src *\nInjected-Header: XSS!", false),
    ("script-src 'self', object-src 'none'", false),
    ("script-src 'self'; report-uri /report", false),
    ("💩", false),
  ])
  func validAttributeValues(value: String, isValid: Bool) {
    #expect(
      CSPEmbeddedEnforcement.isValidAttributeValue(
        value, containerRequiredCSP: nil, containerOrigin: embedder) == isValid)
  }

  @Test func aNestedFrameMayOnlyTightenTheRequiredCSP() {
    let required = "script-src 'self'"
    #expect(
      CSPEmbeddedEnforcement.requiredCSP(
        attribute: "script-src 'none'", containerRequiredCSP: required, containerOrigin: embedder)
        == "script-src 'none'")
    #expect(
      CSPEmbeddedEnforcement.requiredCSP(
        attribute: "img-src 'none'", containerRequiredCSP: required, containerOrigin: embedder)
        == required)
  }

  @Test func noRequiredCSPBlocksNothing() {
    #expect(!isBlocked(nil, by: []))
  }

  @Test func theResponsesPoliciesMustSubsumeTheRequiredOne() {
    #expect(isBlocked("script-src 'none'", by: []))
    #expect(!isBlocked("script-src https://a.example", by: policies("script-src 'none'")))
    #expect(isBlocked("script-src 'none'", by: policies("script-src https://a.example")))
  }

  @Test func policiesTogetherSubsumeWhatNeitherDoesAlone() {
    let together = policies("script-src https://a.example https://b.example", "script-src https:")
    #expect(!isBlocked("script-src https://a.example https://b.example", by: together))
    #expect(!isBlocked("default-src https:", by: policies("default-src https://a.example")))
  }

  @Test func allowCSPFromAllowsBlanketEnforcement() {
    #expect(!isBlocked("script-src 'none'", by: [], allowCSPFrom: "*"))
    #expect(!isBlocked("script-src 'none'", by: [], allowCSPFrom: embedder.serialized))
    #expect(isBlocked("script-src 'none'", by: [], allowCSPFrom: "https://other.example"))
  }

  @Test func theRequiredPolicyIsEnforcedOnlyWhenNotAlreadySubsumed() {
    let required = "script-src 'none'"
    #expect(
      CSPEmbeddedEnforcement.policyToEnforce(
        requiredCSP: required, responseURL: response, responsePolicies: [])?.serialized
        == required)
    #expect(
      CSPEmbeddedEnforcement.policyToEnforce(
        requiredCSP: required, responseURL: response,
        responsePolicies: policies("script-src 'none'")) == nil)
  }
}
