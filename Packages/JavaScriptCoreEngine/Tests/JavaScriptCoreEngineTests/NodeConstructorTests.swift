import ScriptEngineInterface
import Testing

@MainActor
@Suite struct NodeConstructorTests {
  @Test func theNodeConstructorsMakeNodesInTheWindowsDocumentOrANewOne() throws {
    let page = DocumentPage("scripts.html")

    try page.run("node-constructors.js")

    #expect(
      page.messages == [
        "true words \"\" true  true note 8 true 0 true",
        "true 0",
        "true subclassed 8",
        "true application/xml 0  about:blank Mixed",
      ])
  }
}
