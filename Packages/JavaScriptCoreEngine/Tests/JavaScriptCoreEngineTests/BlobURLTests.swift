import ScriptEngineInterface
import Testing

@MainActor
@Suite struct BlobURLTests {
  private func run() throws -> (DocumentPage, ManualFetcher) {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      forms: PageForms(), url: "https://example.org/dir/page.html")
    try page.run("blob-urls.js")
    return (page, fetcher)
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
}
