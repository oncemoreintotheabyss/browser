import Foundation
import ScriptEngineInterface
import Testing
import WPTTestharness

/// What the server would answer a request with, from the page's checkout.
@MainActor
@Suite struct CheckoutFetcherTests {
  private static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures/wpt")

  /// A URL's serialization leaves `[` in a query as it is, which Foundation's `URL` does not
  /// take for an encoded query.
  @Test func aQuerysBracketsAndEscapesAreDecodedOnce() throws {
    let fetcher = CheckoutFetcher(
      page: TestharnessPage(path: "fetched-scripts.html", root: Self.fixtures))
    let url =
      TestharnessPage.origin + "/support/request.sub.js?logs=[%22Pass%22,%20%22a=b%22]&word=one+two"

    let response = try #require(fetcher.fetchSynchronously(ResourceRequest(url: url)))

    let text = String(decoding: response.body, as: UTF8.self)
    #expect(text.contains(#"["Pass", "a=b"]"#), "\(text)")
  }
}
