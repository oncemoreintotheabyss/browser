import Testing

@MainActor
@Suite struct InnerTextTests {
  @Test func innerTextAndOuterTextReadTheTextAndWriteTextAndLineBreaks() throws {
    let page = DocumentPage("bindings.html")
    try page.run("inner-text.js")

    #expect(
      page.messages == [
        "bold text bold text",
        "one<br>two<br>three<br>four",
        "0",
        "ax<br>yc 3",
        "a 1",
        "NoModificationAllowedError",
      ]
    )
  }
}
