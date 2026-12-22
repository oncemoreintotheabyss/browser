import Testing

@MainActor
@Suite struct FileReaderTests {
  @Test func aReaderReadsABlobInTasksAndFiresItsEvents() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers, base64: PageBase64())
    try page.run("file-reader.js")
    timers.runAll()

    #expect(
      page.messages == [
        "1 1 InvalidStateError TypeError",
        "loadstart:1 progress:1 load:2 loadend:2 hi",
        "data:application/octet-stream;base64,aGk=",
      ]
    )
  }

  @Test func aMicrotaskCheckpointFollowsEachListenerOfALoad() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers, base64: PageBase64())
    try page.run("file-reader-microtasks.js")
    timers.runAll()

    #expect(page.messages == ["load, microtask after load, second load listener, loadend"])
  }
}
