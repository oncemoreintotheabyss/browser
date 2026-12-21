import Testing

@MainActor
@Suite struct CSSNamespaceTests {
  @Test func supportsAsksThePagesStyleDeclarations() throws {
    let page = DocumentPage("bindings.html", styleDeclarations: FakeStyleDeclarations())
    try page.run("css-supports.js")

    #expect(
      page.messages == [
        "object [object CSS] 1 supports",
        "true false false",
        "true false false",
        "TypeError",
      ])
  }

  @Test func withoutStyleDeclarationsThereIsNoCSSNamespace() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-css.js")

    #expect(page.messages == ["undefined"])
  }
}
