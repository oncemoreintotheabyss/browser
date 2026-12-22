import Testing

@MainActor
@Suite struct EventHandlerAttributeTests {
  @Test func aHandlersAccessorsAreNamedAndCheckTheirObject() throws {
    let page = DocumentPage("bindings.html")
    try page.run("event-handler-attribute.js")

    #expect(page.messages == ["get onload set onload 1 TypeError TypeError"])
  }

  @Test func elementsTheDocumentAndTheWindowHaveEventHandlers() throws {
    let page = DocumentPage("bindings.html")
    try page.run("event-handlers.js")

    #expect(
      page.messages == [
        "function null null",
        "frame load, window load, document true null true true",
      ])
  }
}
