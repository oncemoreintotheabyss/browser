import Testing

@MainActor
@Suite struct TransferredStreamTests {
  @Test func aTransferredStreamWorksAtTheOtherEndOfAChannel() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("transfer-streams.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(
      page.messages == [
        "true true true DataCloneError DataCloneError DataCloneError",
        "0 true true chunk true 42 DataCloneError written closed,cancelled DataCloneError",
      ])
  }

  @Test func aStreamPostedToAnotherWindowIsThatWindows() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("frame-transfer-stream.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(page.messages == ["true across true"])
  }
}
