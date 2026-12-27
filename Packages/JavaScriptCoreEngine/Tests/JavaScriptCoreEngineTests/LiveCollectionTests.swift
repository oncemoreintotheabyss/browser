import Testing

/// `childNodes`, `children`, the `getElementsBy` methods, and the document's element
/// collections are live: they give the nodes the tree holds when read, not when made.
///
/// https://dom.spec.whatwg.org/#concept-collection
@MainActor
@Suite struct LiveCollectionTests {
  @Test func collectionsFollowTheTreeAndQuerySelectorAllDoesNot() throws {
    let page = DocumentPage("collections.html")
    try page.run("live-collections.js")

    #expect(
      page.messages == [
        "2 2 2 2 0 2 1",
        "3 3 3 3 1 3 2 true",
        "true true true",
        "2 b",
        "0 0 0",
        "0 1",
      ])
  }
}
