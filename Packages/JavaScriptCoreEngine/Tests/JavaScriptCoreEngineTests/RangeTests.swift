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

  @Test func aRangesContentsAreClonedExtractedDeletedAndSurroundedByTheDOM() throws {
    let page = DocumentPage("bindings.html")
    try page.run("range-contents.js")

    let fragment = #"<p id="a"><em>wo</em>three</p><p id="b">fo</p>"#
    #expect(
      page.messages == [
        "true \(fragment) true",
        #"\#(fragment) <p id="a">one<em>t</em></p><p id="b">ur</p>"#,
        "true true 1",
        "oree true 1 true",
        "one<span><em>two</em></span>three true 1 2",
        "InvalidStateError InvalidNodeTypeError TypeError",
        "HierarchyRequestError HierarchyRequestError",
        "HierarchyRequestError one",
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
