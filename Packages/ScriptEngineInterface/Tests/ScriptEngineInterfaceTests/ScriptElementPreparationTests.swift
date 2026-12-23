import DocumentParser
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ScriptElementPreparationTests {
  @Test func aPreparationRunsScriptsAndFiresEventsThroughTheEngine() {
    var tree = DocumentTree()
    let element = tree.parseDocument("<script src=a.js></script>")
    var ran: [String] = []
    var events: [Bool] = []
    let preparation = ScriptElementPreparation(
      element: element, sourceURL: "https://example.org/a.js",
      run: { ran.append($0.text) }, finish: { events.append($0) })

    preparation.run(ScriptSource(text: "1 + 1", url: "https://example.org/a.js"))
    preparation.fireLoad()
    preparation.fireError()

    #expect(preparation.element == element)
    #expect(preparation.sourceURL == "https://example.org/a.js")
    #expect(ran == ["1 + 1"])
    #expect(events == [true, false])
  }
}
