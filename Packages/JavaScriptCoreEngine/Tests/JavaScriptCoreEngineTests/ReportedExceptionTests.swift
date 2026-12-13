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
}
