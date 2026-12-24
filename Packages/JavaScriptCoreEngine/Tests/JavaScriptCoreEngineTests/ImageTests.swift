import Foundation
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ImageTests {
  @Test func anImageFetchesTheLastSourceItWasGivenAsAnImage() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("image-requests.js")

    let requests = fetcher.requests.map {
      [$0.url, $0.destination, $0.mode, $0.credentials, $0.referrerPolicy].joined(separator: " ")
    }
    #expect(
      requests == [
        "https://example.org/dir/a.png image cors include no-referrer",
        "https://example.org/dir/b.png image no-cors include ",
        "https://example.org/dir/d.png image cors same-origin ",
      ])
    #expect(page.messages == ["true https://example.org/dir/a.png use-credentials"])
  }

  @Test func anImageFiresLoadForAnAnswerAndErrorForANetworkError() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("image-requests.js")

    let image = ResourceResponse(status: 200, urlList: ["https://example.org/dir/a.png"])
    fetcher.answer(0, with: image)
    fetcher.answer(1, with: nil)

    #expect(page.messages.dropFirst() == ["load true", "picture error"])
  }

  @Test func aDecodedImageLoadsWithItsNaturalSizeAndOneThatIsNotAnImageErrors() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/page.html",
      images: PageImages())
    try page.run("image-decoding.js")

    fetcher.answer(0, with: try Self.response("rgba-4x2.png", contentType: "image/png"))
    fetcher.answer(1, with: try Self.response("rgba-4x2.png", contentType: nil))
    fetcher.answer(2, with: try Self.response("not-an-image.txt", contentType: "image/png"))

    #expect(
      page.messages == [
        "false 0 true", "load 4x2 4x2 true", "sized 10x20", "error 0 true",
      ])
  }

  private static func response(_ fixture: String, contentType: String?) throws
    -> ResourceResponse
  {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let body = try Data(contentsOf: folder.appending(path: "Fixtures/Images/\(fixture)"))
    let headers = contentType.map { [HeaderEntry(name: "Content-Type", value: $0)] } ?? []
    return ResourceResponse(
      status: 200, headers: headers, body: Array(body), urlList: ["https://example.org/\(fixture)"])
  }

  @Test func theImageFactoryMakesAnImageThatFetches() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("new-image.js")

    #expect(fetcher.requests.map(\.url) == ["https://example.org/dir/made.png"])
    #expect(page.messages == ["true img 10 4294967295 true", "TypeError"])
  }

  @Test func anImageButtonFetchesItsSourceAsAnImage() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("image-button.js")
    let image = ResourceResponse(status: 200, urlList: ["https://example.org/dir/button.png"])
    fetcher.answer(0, with: image)

    let requests = fetcher.requests.map {
      [$0.url, $0.destination, $0.mode].joined(separator: " ")
    }
    #expect(requests == ["https://example.org/dir/button.png image no-cors"])
    #expect(page.messages == ["load true"])
  }

  @Test func thePageDecoderGivesAnImagesPixelsUnpremultipliedAndNoneForWhatIsNotAnImage() throws {
    let image = try Self.response("rgba-4x2.png", contentType: "image/png")
    let pixels = try #require(PageImages().pixels(of: image.body, contentType: "image/png"))
    #expect(pixels.width == 4 && pixels.height == 2)
    #expect(pixels.rgba.prefix(4) == [255, 0, 0, 255])
    #expect(pixels.rgba.suffix(4) == [0, 0, 0, 0])

    let text = try Self.response("not-an-image.txt", contentType: "text/plain")
    #expect(PageImages().pixels(of: text.body, contentType: "text/plain") == nil)
  }
}
