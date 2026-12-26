import Testing

/// The binding rules Web IDL gives attributes with [PutForwards] and [Replaceable].
@MainActor
@Suite struct WebIDLAttributeTests {
  @Test func putForwardsAndReplaceableFollowWebIDL() throws {
    let page = DocumentPage("bindings.html")
    try page.run("web-idl-attributes.js")

    #expect(
      page.messages == [
        "a b c",
        "none kept",
        "TypeError",
        "set classList",
        "true noreferrer",
        "true noreferrer",
        "function function get self",
        "1",
        "TypeError 1",
      ]
    )
  }
}
