import Foundation
import Testing
import WPTTestharness

@Suite struct PagePoliciesTests {
  private func policies(_ path: String) -> PagePolicies {
    let page = TestharnessPage(path: path, root: Suite.url("wpt"), origin: TestharnessPage.origin)
    return PagePolicies(servedHeaders: page.servedHeaders)
  }

  @Test func hasHeaderPoliciesWhenTheHeadersFileGivesOne() {
    #expect(policies("content-security-policy/nonce-hiding/nonces.html").hasHeaderPolicies)
  }

  @Test func hasHeaderPoliciesWhenASubstitutedHeadersFileGivesOne() {
    let path =
      "content-security-policy/script-src/"
      + "script-src-multiple-policies-one-using-hashing-algorithms.html"

    #expect(policies(path).hasHeaderPolicies)
  }

  @Test func hasNoHeaderPoliciesWithoutAHeadersFile() {
    #expect(
      !policies("content-security-policy/nonce-hiding/nonce-hiding-move-document.html")
        .hasHeaderPolicies)
  }
}
