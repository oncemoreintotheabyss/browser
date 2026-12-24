import ScriptEngineInterface
import Testing

@MainActor
@Suite struct NamespacedAttributeTests {
  @Test func scriptsReadAndWriteAttributesByNamespaceAndLocalName() throws {
    let page = DocumentPage("scripts.html")

    try page.run("namespaced-attributes.js")

    #expect(
      page.messages == [
        "#target #target red true false ",
        "#moved xlink:href,fill",
        "false fill",
        "NamespaceError", "NamespaceError", "InvalidCharacterError",
      ])
  }
}
