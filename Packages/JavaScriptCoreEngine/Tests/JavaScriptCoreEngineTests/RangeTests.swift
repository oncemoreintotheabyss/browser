import Testing

@MainActor
@Suite struct RangeTests {
  @Test func aRangeHoldsItsBoundaryPointsAndComparesThem() throws {
    let page = DocumentPage("bindings.html")
    try page.run("range.js")

    #expect(
      page.messages == [
        " true 0 true true 3",
        "e two threefou true false",
        "one two three 3",
        "true 1 2",
        "1 -1",
        "-1 0 true false true",
        "true true 1",
        "[object StaticRange] true 1 false",
        "on<u></u>e <b>two</b> three true 2 false",
        "HierarchyRequestError IndexSizeError InvalidNodeTypeError NotSupportedError"
          + " WrongDocumentError InvalidNodeTypeError",
      ]
    )
  }

  @Test func createContextualFragmentParsesInTheStartsContextAndItsScriptsRunOnceInserted()
    throws
  {
    let scripts = ManualScripts()
    let page = DocumentPage("bindings.html", scripts: scripts)
    try page.run("contextual-fragment.js")

    #expect(page.messages == ["2 #text I", "TD 1", "P"])
    #expect(scripts.preparations.count == 1)
  }
}
