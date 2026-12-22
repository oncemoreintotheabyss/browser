import Testing
import WPTPageFetching

/// web-platform-tests' `eventsource/` files, run whole through `WPTTestharness` as
/// `WPTFetchClassesTests` runs `fetch/api/`: in JavaScriptCore, where the bindings'
/// `EventSource` reads its event stream through `fetch()` going to wptserve. The `.htm` files,
/// which open other windows, the worker folders, `event-data.any.js`, whose stream never ends
/// while a test page's fetch answers with the body whole (#1911), and
/// `format-field-retry-bogus-2.any.js`, which allows 250 ms of real time for a reconnection
/// the virtual clock times (#2159), are not run yet (`WPTNotRunYetTests` counts them).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(5)))
struct WPTEventSourceTests {
  static let files = [
    "eventsource/eventsource-close.window.js",
    "eventsource/eventsource-constructor-document-domain.window.js",
    "eventsource/eventsource-constructor-empty-url.any.js",
    "eventsource/eventsource-constructor-non-same-origin.window.js",
    "eventsource/eventsource-constructor-stringify.window.js",
    "eventsource/eventsource-constructor-url-bogus.any.js",
    "eventsource/eventsource-cross-origin-redirect-origin.any.js",
    "eventsource/eventsource-cross-origin.window.js",
    "eventsource/eventsource-eventtarget.any.js",
    "eventsource/eventsource-onmessage-trusted.any.js",
    "eventsource/eventsource-onmessage.any.js",
    "eventsource/eventsource-onopen.any.js",
    "eventsource/eventsource-prototype.any.js",
    "eventsource/eventsource-reconnect.window.js",
    "eventsource/eventsource-request-cancellation.window.js",
    "eventsource/eventsource-url.any.js",
    "eventsource/format-bom-2.any.js",
    "eventsource/format-bom-split.any.js",
    "eventsource/format-bom-utf-16.any.js",
    "eventsource/format-bom.any.js",
    "eventsource/format-comments.any.js",
    "eventsource/format-data-before-final-empty-line.any.js",
    "eventsource/format-field-data.any.js",
    "eventsource/format-field-event-empty.any.js",
    "eventsource/format-field-event.any.js",
    "eventsource/format-field-id-2.any.js",
    "eventsource/format-field-id-3.window.js",
    "eventsource/format-field-id-null.window.js",
    "eventsource/format-field-id-redirect.any.js",
    "eventsource/format-field-id.any.js",
    "eventsource/format-field-parsing.any.js",
    "eventsource/format-field-retry-bogus.any.js",
    "eventsource/format-field-retry-empty.any.js",
    "eventsource/format-field-retry.any.js",
    "eventsource/format-field-unknown.any.js",
    "eventsource/format-leading-space.any.js",
    "eventsource/format-mime-bogus.any.js",
    "eventsource/format-mime-trailing-semicolon.any.js",
    "eventsource/format-mime-valid-bogus.any.js",
    "eventsource/format-newlines.any.js",
    "eventsource/format-null-character.any.js",
    "eventsource/format-utf-8.any.js",
    "eventsource/request-accept.any.js",
    "eventsource/request-cache-control.any.js",
    "eventsource/request-credentials.window.js",
    "eventsource/request-redirect.window.js",
    "eventsource/request-status-error.window.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
