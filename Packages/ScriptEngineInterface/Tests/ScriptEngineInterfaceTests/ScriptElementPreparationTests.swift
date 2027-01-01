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
    #expect(preparation.sourceText == nil)
  }

  @Test func aPreparationCarriesTheTextToRunWhenItIsNotTheElementsOwn() {
    var tree = DocumentTree()
    let preparation = ScriptElementPreparation(
      element: tree.parseDocument("<script>1</script>"), sourceURL: nil, sourceText: "2",
      run: { _ in }, finish: { _ in })

    #expect(preparation.sourceText == "2")
    #expect(preparation.blobURLEntry == nil)
  }

  @Test func aPreparationCarriesTheBlobItsURLNamed() {
    var tree = DocumentTree()
    let blob = ResourceBlob(bytes: Array("1 + 1".utf8), type: "text/javascript")
    let url = "blob:https://example.org/6d1f1c7e-0d6f-4c7e-9d0e-3b1f8a5c2e47"
    let preparation = ScriptElementPreparation(
      element: tree.parseDocument("<script></script>"), sourceURL: url, blobURLEntry: blob,
      run: { _ in }, finish: { _ in })

    #expect(preparation.blobURLEntry == blob)
  }
}
