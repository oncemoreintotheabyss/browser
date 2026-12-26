import Foundation
import Testing
import WPTPageFetching

@testable import FetchTestSupport

/// The generated `referrer-policy` pages whose scenarios send a `fetch()`, an
/// `XMLHttpRequest`, a `script` element's request, an `img` element's request (whose headers
/// come back in the image's pixels, read through a canvas), a nested iframe's navigation, or a
/// link's navigation of a nested iframe (an HTML, SVG, or MathML link clicked with a script's
/// `MouseEvent`, #2820) from an iframe or a srcdoc document, run
/// whole through `WPTTestharness` against wptserve, as the `fetch/` pages
/// `WPTFetchClassesTests` runs are: `common/security-features/`' scripts make the frame, its
/// policy delivered by its `<meta name="referrer">` or its response's `Referrer-Policy`, or a
/// srcdoc document's inherited from the page, and send each request from it. The other kinds
/// need workers.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTReferrerPolicyFrameTests {
  static let folders = [
    "referrer-policy/gen/iframe.http-rp",
    "referrer-policy/gen/iframe.meta",
    "referrer-policy/gen/srcdoc-inherit.http-rp",
    "referrer-policy/gen/srcdoc-inherit.meta",
    "referrer-policy/gen/srcdoc.meta",
  ]

  /// The kinds of request run, by their file's name.
  static let names: Set = [
    "a-tag.http.html",
    "fetch.http.html",
    "iframe-tag.http.html",
    "img-tag.http.html",
    "mathml-a-tag.http.html",
    "script-tag.http.html",
    "svg-a-tag.http.html",
    "xhr.http.html",
  ]

  static let files: [String] = folders.flatMap { folder in
    let root = Fixtures.suites.appending(path: "wpt/\(folder)")
    let policies =
      (try? FileManager.default.contentsOfDirectory(atPath: root.path(percentEncoded: false)))
      ?? []
    return policies.flatMap { policy in names.map { "\(folder)/\(policy)/\($0)" } }
  }.sorted()

  @Test func everyFolderHasItsFiles() {
    #expect(Self.files.count == 448, "Suites/wpt is missing referrer-policy: run script/bootstrap")
  }

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
