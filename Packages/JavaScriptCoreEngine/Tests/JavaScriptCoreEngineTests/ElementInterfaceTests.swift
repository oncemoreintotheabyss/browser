import Testing

@MainActor
@Suite struct ElementInterfaceTests {
  @Test func svgAndMathMLElementsHaveInterfacesOfTheirOwn() throws {
    let page = DocumentPage("bindings.html")
    try page.run("element-interfaces.js")

    #expect(page.messages == ["SVGElement MathMLElement Element true true"])
  }

  @Test func aMetaElementReflectsItsAttributes() throws {
    let page = DocumentPage("bindings.html")
    try page.run("meta-element.js")

    #expect(
      page.messages == [
        "true [object HTMLMetaElement]",
        #"["","","","",""]"#,
        "content http-equiv media name scheme",
        "Content-Security-Policy | img-src 'none'",
        "img-src 'none'|Content-Security-Policy|print|robots|W3CDTF",
        "viewport",
      ])
  }
}
