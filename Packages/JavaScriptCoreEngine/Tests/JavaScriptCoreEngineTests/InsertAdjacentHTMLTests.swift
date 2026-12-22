import Testing

@MainActor
@Suite struct InsertAdjacentHTMLTests {
  @Test func insertAdjacentHTMLParsesInItsContextAndInsertsAtItsPosition() throws {
    let page = DocumentPage("bindings.html")
    try page.run("insert-adjacent-html.js")

    #expect(
      page.messages == [
        #"<i>1</i><p id="target"><b>2</b>middle<b>3</b>4</p><i>5</i>"#,
        "<tbody><tr><td>cell</td></tr></tbody>",
        "SyntaxError NoModificationAllowedError NoModificationAllowedError",
      ]
    )
  }

  @Test func getElementsByNameFindsTheHTMLElementsWithThatName() throws {
    let page = DocumentPage("bindings.html")
    try page.run("get-elements-by-name.js")

    #expect(page.messages == ["true first second", "0 #text", "TypeError"])
  }
}
