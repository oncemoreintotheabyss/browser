import Testing

@MainActor
@Suite struct ReadableByteStreamTests {
  @Test func aByteStreamFillsTheViewsItsBYOBReaderBrings() throws {
    let page = DocumentPage("bindings.html")
    try page.run("byte-stream.js")

    #expect(
      page.messages == [
        "[object ReadableByteStreamController] [object ReadableStreamBYOBReader]",
        "request [object ReadableStreamBYOBRequest] Uint8Array 4",
        "respond Uint16Array 1 false",
        "remainder 2,0,3,0",
        "tee 7,8 7,8",
        "auto 9 TypeError TypeError",
      ]
    )
  }
}
