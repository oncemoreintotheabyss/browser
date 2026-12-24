import ScriptEngineInterface
import Testing

@MainActor
@Suite struct TextEditingTests {
  @Test func scriptsEditCharacterDataByOffsetAndInsertNextToElements() throws {
    let page = DocumentPage("scripts.html")

    try page.run("text-editing.js")

    #expect(
      page.messages == [
        "world world",
        "Jello, world",
        "IndexSizeError",
        "\"Jello\" \", world\" true true",
        "true",
        "true !",
        "null",
        "SyntaxError",
      ])
  }
}
