import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct TimersTests {
  @Test func timersRunWhenThePageSchedulesThem() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("timers.js")
    timers.runAll()

    #expect(
      page.messages == [
        "ids number true",
        "microtask",
        "tick 1",
        "timeout a b",
        "tick 2",
        "string handler",
        "reported thrown in a timer",
      ]
    )
  }

  @Test func aRealmWithoutTimersHasNoSetTimeout() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-timers.js")

    #expect(page.messages == ["undefined undefined"])
  }
}
