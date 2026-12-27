import Testing

@MainActor
@Suite struct ElementInterfaceTests {
  @Test func svgAndMathMLElementsHaveInterfacesOfTheirOwn() throws {
    let page = DocumentPage("bindings.html")
    try page.run("element-interfaces.js")

    #expect(page.messages == ["SVGElement MathMLElement Element true true"])
  }
}
