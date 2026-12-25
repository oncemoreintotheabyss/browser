import ScriptEngineInterface
import Testing

@MainActor
@Suite struct NodeComparisonTests {
  @Test func nodesCompareTheirPositionsEqualityAndNamespaces() throws {
    let page = DocumentPage("bindings.html")

    try page.run("node-comparison.js")

    #expect(
      page.messages == [
        "20 10 4 2 0 true 16 32",
        "false true false false",
        "http://www.w3.org/1999/xhtml http://www.w3.org/2000/svg s null true true",
      ])
  }

  @Test func nodeMethodsTakeAttributeNodes() throws {
    let page = DocumentPage("bindings.html")

    try page.run("attribute-node-comparison.js")

    #expect(
      page.messages == [
        "36 34 20 10 2 4 true true 0 32",
        "http://www.w3.org/2000/svg x true null",
        "true false false false false",
        "HierarchyRequestError HierarchyRequestError HierarchyRequestError NotFoundError"
          + " NotFoundError NotFoundError HierarchyRequestError TypeError",
      ])
  }
}
