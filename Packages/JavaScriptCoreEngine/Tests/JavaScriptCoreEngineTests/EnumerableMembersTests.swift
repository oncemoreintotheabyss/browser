import Testing

@MainActor
@Suite struct EnumerableMembersTests {
  @Test func anInterfacesAttributesAndOperationsAreEnumerable() throws {
    let page = DocumentPage("bindings.html")
    try page.run("enumerable-members.js")

    #expect(page.messages == ["true true true true false false false"])
  }
}
