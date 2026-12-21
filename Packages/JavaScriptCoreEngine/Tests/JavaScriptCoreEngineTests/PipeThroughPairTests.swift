import Testing

@MainActor
@Suite struct PipeThroughPairTests {
  @Test func pipeThroughReadsAndBrandChecksTheReadableBeforeTheWritable() throws {
    let page = DocumentPage("bindings.html")
    try page.run("pipe-through-pair.js")

    #expect(
      page.messages == [
        "TypeError TypeError readable,readable,readable,writable [object ReadableStream]"
      ]
    )
  }
}
