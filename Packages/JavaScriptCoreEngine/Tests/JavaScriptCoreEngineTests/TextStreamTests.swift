import Testing

@MainActor
@Suite struct TextStreamTests {
  @Test func textStreamDecodesTheBodyAsUTF8() throws {
    let page = DocumentPage("bindings.html", headerRules: FakeHeaderRules())
    try page.run("text-stream.js")

    #expect(
      page.messages == [
        "true true",
        "true false",
        "TypeError",
        "empty 0",
        "text h\u{e9}",
      ]
    )
  }
}
