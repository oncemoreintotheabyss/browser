import Testing

@MainActor
@Suite struct FragmentNavigationTests {
  @Test func aHashChangeEventCarriesItsOldAndNewURLs() throws {
    let page = DocumentPage("bindings.html")
    try page.run("hash-change-event.js")

    #expect(
      page.messages == [
        "true [object HashChangeEvent] hashchange https://a.example/#x https://a.example/#y "
          + "\"\" \"\" false",
        "TypeError",
      ])
  }
}
