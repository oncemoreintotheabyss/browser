import Testing

@MainActor
@Suite struct BlobStreamTests {
  @Test func aBlobsStreamGivesItsBytes() throws {
    let page = DocumentPage("bindings.html")
    try page.run("blob-stream.js")

    #expect(page.messages == ["PASS Uint8Array true", "text h\u{e9}"])
  }
}
