import Testing

@MainActor
@Suite struct InlineStyleTests {
  @Test func elementStyleReadsAndRewritesTheStyleAttribute() throws {
    let page = DocumentPage("bindings.html", styleDeclarations: FakeStyleDeclarations())
    try page.run("inline-style.js")

    #expect(
      page.messages == [
        "true 0 \"\" false",
        "color: red; margin-top: 1px !important; margin-right: 1px !important; "
          + "margin-bottom: 1px !important; margin-left: 1px !important; background-color: lime;",
        "6 color background-color \"\" red lime",
        "1px important  red",
        "red true false true false undefined",
        "1px 2 color: red; background-color: lime;",
        "\"background-color: lime;\"",
        "left teal 2",
        "color: green; null",
        "NoModificationAllowedError true false",
      ])
  }

  @Test func withoutStyleDeclarationsElementsHaveNoStyle() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-inline-style.js")

    #expect(page.messages == ["false undefined"])
  }
}
