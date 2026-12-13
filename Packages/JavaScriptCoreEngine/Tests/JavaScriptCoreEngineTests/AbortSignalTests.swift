import Testing

@MainActor
@Suite struct AbortSignalTests {
  @Test func aControllerAbortsItsSignalAndTheSignalsThatFollowIt() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("abort.js")
    timers.runAll()

    #expect(
      page.messages == [
        "false undefined [object AbortSignal] true",
        "handler abort, listener true, dependent AbortError true",
        "why 1 thrown",
        "TypeError TypeError TypeError",
        "timeout TimeoutError",
      ]
    )
  }
}
