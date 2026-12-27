import Testing

@MainActor
@Suite struct ClientSizeTests {
  @Test func theRootsClientAreaIsTheViewport() throws {
    let page = DocumentPage("bindings.html", windowGeometry: FixedWindowGeometry())

    try page.run("client-size.js")

    #expect(page.messages == ["1280 720 0 0 0 0"])
  }

  @Test func inQuirksModeTheBodysClientAreaIsTheViewport() throws {
    let page = DocumentPage("quirks.html", windowGeometry: FixedWindowGeometry())

    try page.run("client-size.js")

    #expect(page.messages == ["0 0 1280 720 0 0"])
  }

  @Test func withoutThePagesGeometryTheRootHasNoClientArea() throws {
    let page = DocumentPage("bindings.html")

    try page.run("client-size.js")

    #expect(page.messages == ["0 0 0 0 0 0"])
  }
}
