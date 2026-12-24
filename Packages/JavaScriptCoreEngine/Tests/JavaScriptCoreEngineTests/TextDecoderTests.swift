import Testing

@MainActor
@Suite struct TextDecoderTests {
  @Test func aDecoderReadsEveryEncodingThroughThePage() throws {
    let page = DocumentPage("bindings.html", encodings: PageEncodings())
    try page.run("text-decoder.js")

    #expect(
      page.messages == [
        "utf-8 false false [object TextDecoder]",
        "h\u{e9}\u{fffd} h\u{e9}\u{fffd} 0 h\u{e9}",
        "\u{20ac}",
        "iso-2022-jp 0 \u{4e9c} \u{20ac}",
        "utf-16le true true \u{feff}a",
        "RangeError RangeError TypeError TypeError TypeError",
      ]
    )
  }

  @Test func anInputDetachedWhileItsOptionsAreConvertedDecodesAsEmpty() throws {
    let page = DocumentPage("bindings.html", encodings: PageEncodings())
    try page.run("text-decoder-detached.js")

    #expect(page.messages == ["\"\"", "\"\""])
  }

  @Test func withoutTextEncodingsThereIsNoTextDecoderClass() throws {
    let page = DocumentPage("bindings.html", encodings: nil)
    try page.run("no-text-decoder.js")

    #expect(page.messages == ["undefined"])
  }
}
