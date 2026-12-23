import Testing
import WPTPageFetching

/// The `subresource-integrity/` files that check responses only through `fetch()`, run whole
/// through `WPTTestharness` against wptserve as `WPTFetchClassesTests` runs `fetch/api/`, and
/// reported as "wpt subresource-integrity" (#2116). The signature files that also load script
/// elements run for their `fetch()` subtests; their `<script>` subtests fail, since script
/// elements do not load here. The files that need WebCrypto or CSP are not run.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(5)))
struct WPTSubresourceIntegrityTests {
  static let files = [
    "subresource-integrity/signatures/tentative/client-initiated.cross-origin.window.js",
    "subresource-integrity/signatures/tentative/client-initiated.same-origin.window.js",
    "subresource-integrity/signatures/tentative/header-component.window.js",
    "subresource-integrity/signatures/tentative/path.window.js",
    "subresource-integrity/signatures/tentative/query.window.js",
    "subresource-integrity/signatures/tentative/scheme.window.js",
    "subresource-integrity/signatures/tentative/server-initiated.window.js",
    "subresource-integrity/signatures/tentative/status.window.js",
    "subresource-integrity/signatures/tentative/unknown-parameter.window.js",
    "subresource-integrity/unencoded-digest/tentative/fetch.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
