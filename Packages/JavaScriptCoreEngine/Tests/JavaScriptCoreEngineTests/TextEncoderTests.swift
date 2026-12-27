import Testing

@MainActor
@Suite struct TextEncoderTests {
  @Test func anEncoderWritesUTF8() throws {
    let page = DocumentPage("bindings.html")
    try page.run("text-encoder.js")

    #expect(
      page.messages == [
        "utf-8 true 104,195,169,240,159,152,128,239,191,189 0 [object TextEncoder]",
        "2 3 97,195,169,0",
        "TypeError",
        "0 0",
      ]
    )
  }

  @Test func withoutTextEncodingsThereIsNoTextEncoderAndNoUTF8() throws {
    let page = DocumentPage("bindings.html", encodings: nil)
    try page.run("no-text-encoder.js")

    #expect(page.messages == ["undefined TypeError"])
  }

  @Test func withTextEncodingsUTF8GoesThroughThePage() throws {
    let encodings = RecordingEncodings()
    let page = DocumentPage("bindings.html", encodings: encodings)
    try page.run("text-encoder-seam.js")

    #expect(page.messages == ["104,239,191,189 2 3 97,195,169,0", "2 b\u{e9}"])
    #expect(encodings.encoded == ["a\u{e9}\u{1f600}", "h\u{fffd}", "\u{feff}b"])
    #expect(encodings.decoderLabels == ["utf-8"])
  }
}
