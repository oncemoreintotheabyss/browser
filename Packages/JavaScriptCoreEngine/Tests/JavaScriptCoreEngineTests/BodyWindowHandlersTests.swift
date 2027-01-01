import ScriptEngineInterface
import Testing

@MainActor
@Suite struct BodyWindowHandlersTests {
  @Test func theBodysWindowHandlersAreTheWindows() throws {
    let page = DocumentPage("event-handlers.html")

    try page.run("body-window-handlers.js")

    #expect(
      page.messages == [
        "true [object HTMLBodyElement] true onload null",
        "true", "resized",
        "message true", "null",
        "5", "error boom a.js 1 2 thrown",
        "null null null",
      ])
  }

  @Test func theBodysLoadHandlerRunsWhenNoScriptHasReachedTheBody() {
    let page = DocumentPage("body-load-handler.html")

    page.host.finishLoading()

    #expect(page.messages == ["body onload load true"])
  }

  @Test func aFramesetsWindowHandlersAreTheWindows() throws {
    let page = DocumentPage("event-handlers.html")

    try page.run("frameset-window-handlers.js")

    #expect(page.messages == ["true [object HTMLFrameSetElement]", "hash changed", "true"])
  }
}
