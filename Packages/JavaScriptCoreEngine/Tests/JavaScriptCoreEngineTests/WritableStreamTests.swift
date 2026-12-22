import Testing

@MainActor
@Suite struct WritableStreamTests {
  @Test func aWriterWritesToItsSinkAndAPipeFeedsOne() throws {
    let page = DocumentPage("bindings.html")
    try page.run("writable-stream.js")

    #expect(
      page.messages == [
        "true 2 [object WritableStream] [object WritableStreamDefaultWriter]",
        "written a,b,closed",
        "errors RangeError full stop",
        "piping true",
        "piped 1,2,end false",
        "through r",
        "pipe error source source",
      ]
    )
  }

  @Test func theStrategyIsConvertedFirstAndASinksMethodsAreCalledDirectly() throws {
    let page = DocumentPage("bindings.html")
    try page.run("stream-arguments.js")

    #expect(
      page.messages == [
        "null source TypeError",
        "readable order strategy",
        "writable order strategy",
        "size first TypeError",
        "written a",
      ]
    )
  }
}
