import Testing

@MainActor
@Suite struct TransformStreamTests {
  @Test func aTransformerTurnsWrittenChunksIntoReadOnes() throws {
    let page = DocumentPage("bindings.html")
    try page.run("transform-stream.js")

    #expect(
      Set(page.messages) == [
        "[object TransformStream] [object ReadableStream] [object WritableStream]",
        "type RangeError",
        "identity same",
        "write bad chunk",
        "read bad chunk",
        "transformed A,B,!",
      ]
    )
  }
}
