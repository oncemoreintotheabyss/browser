import Foundation
import Testing

/// The `content-security-policy` pages Fetch runs whole against wptserve and reports in this
/// package's row (`WPTContentSecurityPolicyTests`, #3906): they need a redirect, a handler's
/// response, or a `blob:` or `data:` URL's, which `CheckoutFetcher` does not give, and this
/// package cannot depend on Fetch.
enum PagesRunInFetch {
  static let paths = Set(
    [
      "blob/blob-urls-match-blob.sub.html",
      "child-src/child-src-redirect-blocked.sub.html",
      "connect-src/connect-src-beacon-redirect-to-blocked.sub.html",
      "connect-src/connect-src-eventsource-allowed.sub.html",
      "connect-src/connect-src-eventsource-redirect-to-blocked.sub.html",
      "connect-src/connect-src-fetch-keepalive-redirect-to-blocked.sub.html",
      "connect-src/connect-src-syncxmlhttprequest-redirect-to-blocked.sub.html",
      "connect-src/connect-src-xmlhttprequest-redirect-to-blocked.sub.html",
      "form-action/form-action-src-allowed.sub.html",
      "form-action/form-action-src-default-ignored.sub.html",
      "form-action/form-action-src-redirect-allowed-target-blank.sub.html",
      "form-action/form-action-src-redirect-allowed-target-frame.sub.html",
      "frame-src/frame-src-redirect.html",
      "frame-src/frame-src-self-unique-origin.html",
      "generic/304-response-should-update-csp.sub.html",
      "inheritance/blob-inherits-from-meta-http-equiv-with-invalid-characters.html",
      "media-src/media-src-blocked-blob-url.html",
      "sandbox/iframe-self-after-redirect.sub.html",
      "sandbox/sandbox-allow-scripts-subframe.sub.html",
      "script-src/script-src-1_10_1.html",
      "script-src/scriptnonce-redirect.sub.html",
      "securitypolicyviolation/img-src-redirect-upgrade-reporting.https.html",
      "securitypolicyviolation/img-src-redirect.sub.html",
    ].map { "content-security-policy/" + $0 })
}

@Suite struct PagesRunInFetchTests {
  @Test func everyPageIsUpstream() {
    let missing = PagesRunInFetch.paths.filter { path in
      let file = WPTNotRunYetTests.suiteFolder.appending(path: path)
      return !FileManager.default.fileExists(atPath: file.path())
    }

    #expect(missing.sorted() == [])
  }
}
