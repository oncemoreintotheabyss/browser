import Testing

@MainActor
@Suite struct ReadableStreamTests {
  @Test func aStreamPullsFromItsSourceForItsReader() throws {
    let page = DocumentPage("bindings.html")
    try page.run("readable-stream.js")

    #expect(
      page.messages == [
        "true [object ReadableStream] [object ReadableStreamDefaultReader]",
        "read a,p1,p2 true",
        "tee 1,2 1",
        "errors RangeError stop TypeError false",
      ]
    )
  }

  @Test func streamsWorkWithoutWhatAPageHasPatched() throws {
    let page = DocumentPage("bindings.html")
    try page.run("stream-patched-globals.js")

    #expect(page.messages == ["quiet, 0 looks | 1,2,3,1,2,3"])
  }

  @Test func aPipeReadsAtOnceWhileItsDestinationHasRoom() throws {
    let page = DocumentPage("bindings.html")
    try page.run("stream-pipe-pulls.js")

    #expect(page.messages == ["1 pull"])
  }

  @Test func aStreamOfOneRealmWorksInAnother() throws {
    let page = DocumentPage("bindings.html")
    try page.run("frame-streams.js")

    #expect(page.messages == ["true true true true true true chunk true true PIPED"])
  }
}
