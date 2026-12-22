import Testing

@MainActor
@Suite struct TrustedEventTests {
  @Test func eventsTheBindingsFireAreTrustedAndThoseAScriptMakesAreNot() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("trusted-events.js")
    timers.runAll()

    #expect(page.messages == ["abort true, made false, loadend true"])
  }
}
