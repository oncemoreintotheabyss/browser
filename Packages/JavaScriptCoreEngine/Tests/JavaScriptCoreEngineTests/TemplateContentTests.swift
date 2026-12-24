import ScriptEngineInterface
import Testing

@MainActor
@Suite struct TemplateContentTests {
  @Test func aTemplatesContentIsItsInertFragmentThatScriptsCanClone() throws {
    let page = DocumentPage("templates.html")

    try page.run("template-content.js")

    #expect(
      page.messages == ["true true 0 inside true", "true 1 false", "0 true", "0 b <b>bold</b>"])
  }
}
