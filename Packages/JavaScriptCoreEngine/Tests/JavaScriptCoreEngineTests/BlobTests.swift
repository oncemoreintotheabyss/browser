import Testing

@MainActor
@Suite struct BlobTests {
  @Test func blobsAndFilesHoldBytesFromTheirParts() throws {
    let page = DocumentPage("bindings.html")
    try page.run("blob.js")

    #expect(
      page.messages == [
        "6 text/plain [object Blob] true",
        "name.txt 42 \"\" 3 [object File] true number",
        "TypeError TypeError TypeError TypeError",
        "\"h\u{e9}!\\r\\n\" \"a\\nb\\nc\" x/y 2 33,13 true",
      ]
    )
  }

  @Test func aDetachedBufferGivesNoBytesAndASelectIsASequenceOfItsOptions() throws {
    let page = DocumentPage("bindings.html")
    try page.run("blob-parts.js")

    #expect(
      page.messages == [
        "0,0,5 2", "[object HTMLOptionElement][object HTMLOptionElement],[object Attr]",
      ])
  }
}
