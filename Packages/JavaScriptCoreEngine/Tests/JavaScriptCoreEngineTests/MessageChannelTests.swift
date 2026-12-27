import Testing

@MainActor
@Suite struct MessageChannelTests {
  @Test func aPortDeliversItsMessagesAsTasksOnceStarted() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("message-channel.js")
    timers.runAll()
    try page.run("message-channel-report.js")
    try page.run("message-channel-start.js")
    try page.run("message-channel-report.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(
      page.messages == [
        "true true true TypeError",
        "0: ",
        "0: ",
        "2: first true null 0 true true, second true null 0 true true",
      ])
  }

  @Test func aMessageTransfersBuffersAndPorts() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("message-channel-transfer.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(
      page.messages == [
        "true DataCloneError DataCloneError DataCloneError",
        "1,2,3 true true, inner through",
      ])
  }

  @Test func aClosedPortNeitherSendsNorReceives() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("message-channel-close.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(page.messages == ["port2 before"])
  }

  @Test func aWindowsMessageCarriesPortsToAnotherWindow() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("frame-message-ports.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(page.messages == ["child hello 1 true, parent reply"])
  }
}
