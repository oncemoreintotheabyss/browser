import Foundation
import ScriptEngineInterface
import Testing

/// A 2D canvas draws an `img` and reads its pixels back, as `common/security-features`'
/// `decodeImageData` does (#2508).
@MainActor
@Suite struct CanvasTests {
  @Test func aCanvasReadsBackTheImageItDrewUnlessTheImageTaintedIt() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html",
      images: PageImages())
    try page.run("canvas-image.js")
    #expect(page.messages == ["300x150 true null true true 24 IndexSizeError 0"])

    fetcher.answer(0, with: try Self.response("rgba-4x2.png"))
    var opaque = try Self.response("rgba-4x2.png")
    opaque.type = "opaque"
    fetcher.answer(1, with: opaque)
    fetcher.answer(2, with: nil)

    #expect(
      page.messages.dropFirst() == [
        "clean 4x2 255,0,0,255,0,255,0,255 0,0,0,0",
        "tainted SecurityError",
        "broken InvalidStateError",
      ])
  }

  private static func response(_ fixture: String) throws -> ResourceResponse {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let body = try Data(contentsOf: folder.appending(path: "Fixtures/Images/\(fixture)"))
    return ResourceResponse(
      status: 200, headers: [HeaderEntry(name: "Content-Type", value: "image/png")],
      body: Array(body), urlList: ["https://example.org/\(fixture)"])
  }
}
