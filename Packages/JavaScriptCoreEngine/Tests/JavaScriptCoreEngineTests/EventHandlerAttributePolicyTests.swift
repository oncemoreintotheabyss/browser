import ScriptEngineInterface
import Testing

@MainActor
@Suite struct EventHandlerAttributePolicyTests {
  @Test func aBlockedAttributeLeavesTheHandlerAsItWasAndFiresItsViolationInATask() throws {
    let timers = ManualTimers()
    let page = DocumentPage(
      "event-handler-policy.html", timers: timers, eventHandlerAttributes: MarkerHandlerPolicy())

    try page.run("event-handler-policy.js")
    #expect(page.messages == ["null", "allowed ran", "allowed ran"])
    timers.runAll()

    #expect(
      page.messages == [
        "null", "allowed ran", "allowed ran",
        "violation script-src-attr console.log('parsed blocked ran')",
        "violation script-src-attr console.log('blocked ran')",
      ])
  }

  @Test func theCheckIsAskedForEachAttributeSet() throws {
    let policy = MarkerHandlerPolicy()
    let page = DocumentPage("event-handler-policy.html", eventHandlerAttributes: policy)

    try page.run("event-handler-policy.js")

    #expect(policy.asked == ["onclick", "onclick", "onclick"])
  }

  @Test func aChildWindowAsksThePagesCheck() throws {
    let policy = MarkerHandlerPolicy()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), url: "https://example.org/a/",
      eventHandlerAttributes: policy)

    try page.run("child-window-event-handler-policy.js")

    #expect(policy.asked == ["onclick"])
    #expect(page.messages == ["null"])
  }
}
