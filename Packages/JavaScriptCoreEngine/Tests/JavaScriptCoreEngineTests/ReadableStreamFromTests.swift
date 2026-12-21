import Testing

@MainActor
@Suite struct ReadableStreamFromTests {
  @Test func aStreamReadsAnIterablesValuesAndCancelsItsIterator() throws {
    let page = DocumentPage("bindings.html")
    try page.run("readable-stream-from.js")

    #expect(
      Set(page.messages) == [
        "1,2,3 a,b x,y",
        "again returned why",
        "TypeError TypeError TypeError TypeError",
      ]
    )
  }
}
