import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ReportedExceptionTests {
  @Test func anUncaughtExceptionIsReportedAtTheWindowAndStillThrown() {
    let page = DocumentPage("bindings.html")
    try? page.run("error-listener.js")

    #expect(throws: ScriptError.self) { try page.run("throws.js") }
    #expect(page.messages == ["error event: true Can't find variable: undefinedFunction"])
  }

  @Test func anUnheardExceptionIsLeftToTheCallerToLog() {
    let page = DocumentPage("bindings.html")

    #expect(throws: ScriptError.self) { try page.run("throws.js") }
    #expect(page.messages == [])
  }

  @Test func anErrorHandlerThatThrowsIsReportedOnceToTheConsole() throws {
    let page = DocumentPage("bindings.html")
    try page.run("error-listener-throws.js")

    let oneReport = [
      "Uncaught Error: from onerror", "Uncaught Error: from the listener",
      "error event: from the page", "next listener",
    ]
    #expect(page.messages == oneReport + oneReport)
  }
}
