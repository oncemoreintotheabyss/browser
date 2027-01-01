import DOM
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct BlobURLTests {
  private func run(_ fixture: String = "blob-urls.js", frames: ManualFrames? = nil) throws
    -> (DocumentPage, ManualFetcher)
  {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      forms: PageForms(), frames: frames, url: "https://example.org/dir/page.html")
    page.host.tree.dom.setOrigin(
      .tuple("https://example.org"), of: try #require(page.host.document))
    try page.run(fixture)
    return (page, fetcher)
  }

  private func blob(_ text: String) -> ResourceBlob {
    ResourceBlob(bytes: Array(text.utf8), type: "")
  }

  @Test func createObjectURLNamesABlobInThePagesOrigin() throws {
    let (page, _) = try run()

    #expect(page.messages == ["true", "TypeError"])
  }

  @Test func aRequestCarriesTheBlobItsURLNamedWhenItWasParsed() throws {
    let (_, fetcher) = try run()
    let blob = ResourceBlob(bytes: Array("Blob's data".utf8), type: "text/plain")

    #expect(fetcher.requests.map(\.blobURLEntry) == [blob, blob, nil])
  }

  @Test func anElementsRequestCarriesTheBlobItsURLNames() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, forms: PageForms(),
      url: "https://example.org/dir/page.html")
    try page.run("blob-url-elements.js")
    let blob = ResourceBlob(bytes: Array("Blob's data".utf8), type: "image/png")

    let images = fetcher.requests.filter { $0.destination == "image" }
    #expect(images.map(\.blobURLEntry) == [blob, blob, nil])
    let others = fetcher.requests.filter { $0.destination != "image" }
    #expect(Set(others.map(\.destination)) == ["style", "video"])
    #expect(others.allSatisfy { $0.blobURLEntry == blob })
  }

  @Test func aScriptElementAndANavigationCarryTheBlobTheirURLNamedBeforeItWasRevoked() throws {
    let frames = ManualFrames()
    let scripts = ManualScripts()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), forms: PageForms(), frames: frames,
      url: "https://example.org/dir/page.html", scripts: scripts)
    try page.run("blob-url-documents.js")
    let blob = ResourceBlob(bytes: Array("Blob's data".utf8), type: "text/html")

    #expect(scripts.preparations.map(\.blobURLEntry) == [blob, nil])
    #expect(frames.navigations.map(\.destination) == ["iframe", "document", "iframe", "document"])
    #expect(frames.navigations.map(\.blobURLEntry) == [blob, blob, blob, nil])
  }

  @Test func aURLNamesItsBlobInEveryWindowOfItsOriginUntilItsOwnWindowUnloads() throws {
    let (page, fetcher) = try run("blob-url-windows.js")

    #expect(page.messages == ["true"])
    #expect(
      fetcher.requests.map(\.blobURLEntry) == [blob("parent's"), nil, blob("child's"), nil, nil])
  }

  @Test func anotherOriginsWindowNeitherReadsNorRevokesAURL() throws {
    let frames = ManualFrames()
    let (page, fetcher) = try run("blob-url-other-origin.js", frames: frames)
    try frames.load(
      0, page: "bindings.html", url: "https://example.org/dir/child.html",
      script: "blob-url-other-origin-child.js")

    #expect(page.messages == ["true"])
    #expect(
      fetcher.requests.map(\.blobURLEntry) == [nil, blob("parent's"), blob("child's"), nil])
  }
}
