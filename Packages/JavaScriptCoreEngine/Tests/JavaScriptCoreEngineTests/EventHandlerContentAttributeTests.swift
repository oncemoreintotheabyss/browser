import ScriptEngineInterface
import Testing

@MainActor
@Suite struct EventHandlerContentAttributeTests {
  @Test func aHandlerTheParserSetRunsWithItsElementFormAndDocumentInScope() throws {
    let page = DocumentPage("event-handlers.html")

    try page.run("event-handler-scopes.js")

    #expect(page.messages == ["input click INPUT html 1", "false", "undefined"])
  }

  @Test func settingTheAttributeReplacesTheHandlerAndRemovingItClearsIt() throws {
    let page = DocumentPage("event-handlers.html")

    try page.run("event-handler-set-attribute.js")

    #expect(
      page.messages == [
        "function onclick", "clicked later", "property", "attribute again", "null",
      ])
  }

  @Test func aHandlerThatDoesNotCompileIsReportedAndNull() throws {
    let page = DocumentPage("event-handlers.html")

    try page.run("event-handler-syntax-error.js")

    #expect(page.messages == ["error true", "null"])
  }

  @Test func theBodysWindowHandlersAreNotItsOwn() throws {
    let page = DocumentPage("event-handlers.html")

    try page.run("event-handler-body.js")

    #expect(page.messages == ["body clicked", "done", "not the body's"])
  }
}
