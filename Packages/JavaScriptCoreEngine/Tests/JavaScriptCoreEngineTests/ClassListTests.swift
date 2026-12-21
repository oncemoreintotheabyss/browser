import Testing

@MainActor
@Suite struct ClassListTests {
  @Test func classListReadsAndChangesTheClassAttribute() throws {
    let page = DocumentPage("bindings.html")
    try page.run("class-list.js")

    #expect(
      page.messages == [
        "2 box first true box first box first",
        "box third false true false",
        "true third third true",
        "2 a  b a 0,1 false",
        "SyntaxError,InvalidCharacterError,TypeError [object DOMTokenList]",
        "false",
      ])
  }
}
