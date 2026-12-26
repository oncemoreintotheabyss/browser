import Testing

@MainActor
@Suite struct WindowAttributeTests {
  @Test func theWindowsGeometryIsThePagesAndReplaceable() throws {
    let page = DocumentPage("bindings.html", windowGeometry: FixedWindowGeometry())

    try page.run("window-geometry.js")

    #expect(
      page.messages == [
        "1280 720 1280 800 0 300 0 300 0 25 0 25 2",
        "true true 1440 900 1440 875 24 24",
        "5 5",
        "null",
      ])
  }

  @Test func withoutThePagesGeometryTheWindowHasNone() throws {
    let page = DocumentPage("bindings.html")

    try page.run("window-geometry.js")

    #expect(page.messages.first == "0 0 0 0 0 0 0 0 0 0 0 0 1")
    #expect(page.messages.dropFirst().first == "true true 0 0 0 0 24 24")
  }

  @Test func windowEventIsTheEventItsListenersAreHandling() throws {
    let page = DocumentPage("bindings.html")

    try page.run("window-event.js")

    #expect(page.messages == ["[true,true,true] undefined", "replaced"])
  }
}
