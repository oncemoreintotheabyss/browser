import Testing
import WPTPageFetching

/// web-platform-tests' `content-security-policy/` pages that need what only a fetch through
/// wptserve gives: a redirect, a handler's response, or a `blob:` or `data:` URL's. They run
/// whole through `WPTTestharness` with their policies and their frames' enforced
/// (`FetchedPagePolicies`), and are reported in the "wpt content-security-policy" row.
/// WebSecurity runs the rest of the directory; its tests cannot depend on Fetch, which depends
/// on WebSecurity.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTContentSecurityPolicyTests {
  /// Each is in WebSecurity's `WPTCSPPageTests.filesRunInFetch` too, so that only one package
  /// counts it.
  static let files = [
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
  ].map { "content-security-policy/" + $0 }

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path, enforcesPolicies: true).check()
  }
}
