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

  /// `headers/plain.html` has an `X-Directory: all` and an `X-Plain: one` of its own.
  @Test func aHeaderPipeSetsAHeaderAndAppendsWhenAsked() throws {
    let fetcher = CheckoutFetcher(
      page: TestharnessPage(path: "headers/plain.html", root: Self.fixtures))
    let pipes =
      "header(x-plain,two)|header(X-Plain,a%5C,%20(b,True)|sub|header(X-Directory,some,False)"
    let url = TestharnessPage.origin + "/headers/plain.html?word=x&pipe=" + pipes

    let response = try #require(fetcher.fetchSynchronously(ResourceRequest(url: url)))

    let headers = response.headers.filter { $0.name.lowercased().hasPrefix("x-") }
    #expect(
      headers == [
        HeaderEntry(name: "x-plain", value: "two"),
        HeaderEntry(name: "X-Plain", value: "a, (b"),
        HeaderEntry(name: "X-Directory", value: "some"),
      ])
  }
}
