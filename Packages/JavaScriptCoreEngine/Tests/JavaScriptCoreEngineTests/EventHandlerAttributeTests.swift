import Testing

@MainActor
@Suite struct EventHandlerAttributeTests {
  @Test func aHandlersAccessorsAreNamedAndCheckTheirObject() throws {
    let page = DocumentPage("bindings.html")
    try page.run("event-handler-attribute.js")

    #expect(page.messages == ["get onload set onload 1 TypeError TypeError"])
  }
}
