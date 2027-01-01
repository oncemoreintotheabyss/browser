import Testing
import WPTPageFetching

/// The `subresource-integrity/` files that check responses through `fetch()` and the script
/// elements a script inserts or the markup holds (#4066), run whole through `WPTTestharness` against wptserve as
/// `WPTFetchClassesTests` runs `fetch/api/`, and reported as "wpt subresource-integrity"
/// (#2116, #2369). The files that need WebCrypto or CSP are not run. `subresource-integrity.html`
/// runs too (#2487): its style cases that expect a sheet to load fail until a page applies the
/// stylesheets its `link` elements load (#2504).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTSubresourceIntegrityTests {
  static let files = [
    "subresource-integrity/signatures/tentative/accept-signature.parser-inserted.html",
    "subresource-integrity/signatures/tentative/accept-signature.window.js",
    "subresource-integrity/signatures/tentative/client-initiated.cross-origin.window.js",
    "subresource-integrity/signatures/tentative/client-initiated.same-origin.window.js",
    "subresource-integrity/signatures/tentative/header-component.window.js",
    "subresource-integrity/signatures/tentative/path.window.js",
    "subresource-integrity/signatures/tentative/query.window.js",
    "subresource-integrity/signatures/tentative/scheme.window.js",
    "subresource-integrity/signatures/tentative/script.window.js",
    "subresource-integrity/signatures/tentative/server-initiated.window.js",
    "subresource-integrity/signatures/tentative/status.window.js",
    "subresource-integrity/signatures/tentative/unknown-parameter.window.js",
    "subresource-integrity/subresource-integrity-after-load-without-integrity.html",
    "subresource-integrity/subresource-integrity.html",
    "subresource-integrity/unencoded-digest/tentative/fetch.any.js",
    "subresource-integrity/unencoded-digest/tentative/script.window.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
