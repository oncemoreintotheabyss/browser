import Testing

@MainActor
@Suite struct MouseEventTests {
  @Test func uiEventAndMouseEventCarryTheirInitAndKeys() throws {
    let page = DocumentPage("bindings.html")
    try page.run("mouse-events.js")

    #expect(
      page.messages == [
        "true true 2 0 [object UIEvent]",
        "TypeError TypeError null",
        "true true 10.5 20 10.5 20 1 2 3 true false true true false true",
        "TypeError TypeError 0",
        "click true 1 5 true true",
      ])
  }
}
