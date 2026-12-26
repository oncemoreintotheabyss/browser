import Testing

@MainActor
@Suite struct OuterHTMLTests {
  @Test func settingOuterHTMLReplacesTheElementWithTheFragmentParsedInItsParent() throws {
    let page = DocumentPage("bindings.html")
    try page.run("outer-html.js")

    #expect(
      page.messages == [
        "<i>1</i>text<b>2</b>",
        "<tbody><tr><td>b</td><td>c</td></tr></tbody>",
        "<div></div>",
        "x<i>y</i>",
        "text<b>2</b>",
        "NoModificationAllowedError",
      ]
    )
  }
}
