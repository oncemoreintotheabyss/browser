import DOM
import ScriptEngineInterface
import Testing

/// A request's client names the origins of the documents its own is framed in.
@MainActor
@Suite struct FrameAncestorTests {
  private let fetcher = ManualFetcher()
  private let frames = ManualFrames()
  private let pageOrigin = DocumentOrigin.tuple("https://example.org")
  private let frameOrigin = DocumentOrigin.tuple("https://example.com")
  private let frameURL = "https://example.com/child.html"

  private func makePage() throws -> DocumentPage {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      frames: frames, url: "https://example.org/dir/page.html")
    page.host.tree.dom.setOrigin(pageOrigin, of: try #require(page.host.document))
    return page
  }

  @Test func aFramesDocumentNamesThePage() throws {
    let page = try makePage()
    try page.run("frame-src.js")
    try frames.load(
      0, page: "bindings.html", url: frameURL, script: "frame-own-fetch.js", origin: frameOrigin)

    #expect(frames.navigations.map(\.client?.ancestorOrigins) == [[]])
    #expect(fetcher.requests.map(\.client?.ancestorOrigins) == [[pageOrigin]])
  }

  @Test func aNestedFramesDocumentNamesItsParentFirstAndThePageLast() throws {
    let page = try makePage()
    try page.run("frame-src.js")
    try frames.load(
      0, page: "bindings.html", url: frameURL, script: "frame-beacon.js", origin: frameOrigin)

    #expect(fetcher.requests.map(\.client?.ancestorOrigins) == [[frameOrigin, pageOrigin]])
  }

  @Test func anOpenedWindowsDocumentHasNoAncestors() throws {
    let page = try makePage()
    try page.run("window-open-reload.js")
    try frames.load(
      0, page: "bindings.html", url: frameURL, script: "frame-own-fetch.js", origin: frameOrigin)

    #expect(fetcher.requests.map(\.client?.ancestorOrigins) == [[]])
  }
}
