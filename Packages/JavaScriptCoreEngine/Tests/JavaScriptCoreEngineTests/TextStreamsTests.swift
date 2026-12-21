import Testing

@MainActor
@Suite struct TextStreamsTests {
  @Test func decoderAndEncoderStreamsCarryCharactersAcrossChunks() throws {
    let page = DocumentPage("bindings.html", encodings: PageEncodings())
    try page.run("text-streams.js")

    #expect(
      page.messages == [
        "utf-8 true false [object TextDecoderStream]",
        "utf-8 [object TextEncoderStream]",
        "fatal TypeError",
        "decoded [\"h\",\"é\"]",
        "encoded 104,195,169 | 240,159,152,128 | 239,191,189",
      ]
    )
  }
}
