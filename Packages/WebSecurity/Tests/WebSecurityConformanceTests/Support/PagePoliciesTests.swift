import Foundation
import Testing

@Suite struct PagePoliciesTests {
  private func policies(_ path: String) -> PagePolicies {
    PagePolicies(headersFile: Suite.url("wpt/\(path).headers"))
  }

  @Test func hasHeaderPoliciesWhenTheHeadersFileGivesOne() {
    #expect(policies("content-security-policy/nonce-hiding/nonces.html").hasHeaderPolicies)
  }

  @Test func hasNoHeaderPoliciesWithoutAHeadersFile() {
    #expect(
      !policies("content-security-policy/nonce-hiding/nonce-hiding-move-document.html")
        .hasHeaderPolicies)
  }
}
