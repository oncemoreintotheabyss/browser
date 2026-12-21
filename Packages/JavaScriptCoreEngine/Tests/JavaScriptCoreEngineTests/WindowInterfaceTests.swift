import Testing

@MainActor
@Suite struct WindowInterfaceTests {
  @Test func theGlobalIsAWindowAndAnEventTarget() throws {
    let page = DocumentPage("bindings.html")
    try page.run("window-interface.js")

    #expect(page.messages == ["[object Window] true true true false TypeError"])
  }
}
