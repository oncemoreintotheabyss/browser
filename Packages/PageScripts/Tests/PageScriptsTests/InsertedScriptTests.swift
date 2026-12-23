import DOM
import DocumentParser
import PageScripts
import Testing

/// What becomes of a `script` element a script inserts: the same steps of "prepare the script
/// element" as for the parser's, without the parser's waiting.
@Suite struct InsertedScriptTests {
  @Test func decidesWhatEachKindOfScriptElementRuns() {
    var tree = DocumentTree()
    let document = tree.parseDocument(Fixture.page("script-kinds.html"))
    let scripts = tree.dom.elements(
      withLocalName: "script", namespace: .htmlNamespace, in: document)

    let inserted = scripts.map { InsertedScript($0, in: tree.dom) }

    #expect(
      inserted == [
        .inline("log(\"inline\")"),
        .external(source: "deferred.js"),
        .external(source: "async.js"),
        .external(source: "blocking.js"),
        nil,
        nil,
        nil,
        .inline("log(\"type with spaces\")"),
        .inline("log(\"language\")"),
        nil,
        .emptySource,
        .external(source: "missing.js"),
        nil,
        .inline("throw \"thrown\""),
        .inline("log(\"after the throw\")"),
        .external(source: "blocking.js"),
      ]
    )
  }
}
