import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ScriptElementEventsTests {
  @Test func theBindingsFireErrorAtAParserScriptInATask() throws {
    let timers = ManualTimers()
    let page = DocumentPage("scripts.html", timers: timers)
    try page.run("script-element-events.js")
    let document = try #require(page.host.document)
    let scripts = page.host.tree.dom.elements(withTagName: "script", in: document)
    let parsed = try #require(scripts.first)

    page.host.scriptElementEvents?.fireError(at: parsed)
    #expect(page.messages == ["listening"])
    timers.runAll()

    #expect(page.messages == ["listening", "error true true"])
  }
}
