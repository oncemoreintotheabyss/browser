import Testing
import WPTPageFetching

/// web-platform-tests' hand-written `referrer-policy/generic/` pages, run whole through
/// `WPTTestharness` against wptserve, with their Content Security Policies enforced: several
/// `Referrer-Policy` headers, `<meta name="referrer">` added, changed, and removed, and the
/// policy a nested document or an opened window inherits.
///
/// Not run: the pages that need a refresh or `history.back()` across documents (#4287), or a
/// worker (#4288).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTReferrerPolicyGenericTests {
  static let files = [
    "referrer-policy/generic/first-meta-changed-after-second-added.http.html",
    "referrer-policy/generic/iframe-src-change.html",
    "referrer-policy/generic/iframe-upgrade-request-to-cross-origin.sub.html",
    "referrer-policy/generic/iframe-upgrade-request-to-same-origin.sub.https.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-about-blank.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-data.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-document-write.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-javascript-child.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-javascript.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-srcdoc-child.html",
    "referrer-policy/generic/inheritance/iframe-inheritance-srcdoc.html",
    "referrer-policy/generic/inheritance/popup-inheritance-about-blank.html",
    "referrer-policy/generic/inheritance/popup-inheritance-form-submission.html",
    "referrer-policy/generic/link-rel-prefetch.html",
    "referrer-policy/generic/meta-referrer-domparser.html",
    "referrer-policy/generic/meta-referrer-outofhead-fetch.http.html",
    "referrer-policy/generic/meta-referrer-removed-1.http.html",
    "referrer-policy/generic/meta-referrer-removed-2.http.html",
    "referrer-policy/generic/meta-tag-in-svg-image.html",
    "referrer-policy/generic/multiple-headers-and-values.html",
    "referrer-policy/generic/multiple-headers-combined.html",
    "referrer-policy/generic/multiple-headers-one-invalid.html",
    "referrer-policy/generic/multiple-headers-one-unknown-token.html",
    "referrer-policy/generic/multiple-headers.html",
    "referrer-policy/generic/sandboxed-iframe-with-opaque-origin.html",
    "referrer-policy/generic/second-meta-referrer-added-before-first.http.html",
    "referrer-policy/generic/subresource-test/area-navigate.html",
    "referrer-policy/generic/subresource-test/attr-referrer-invalid-value.html",
    "referrer-policy/generic/subresource-test/fetch-messaging.html",
    "referrer-policy/generic/subresource-test/iframe-messaging.html",
    "referrer-policy/generic/subresource-test/image-decoding.html",
    "referrer-policy/generic/subresource-test/link-navigate.html",
    "referrer-policy/generic/subresource-test/script-messaging.html",
    "referrer-policy/generic/subresource-test/xhr-messaging.html",
    "referrer-policy/generic/unsupported-csp-referrer-directive.html",
    "referrer-policy/generic/unsupported-elements.html",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path, enforcesPolicies: true).check()
  }
}
