import StyleOutput
import Testing

/// The styled tree names each HTML element by its local name, for the
/// rendering rules HTML gives particular elements: `Documents/element-names.html`.
struct ElementNameTests {
  @Test
  func namesHTMLElementsButNotPseudoElementsOrForeignElements() throws {
    let (_, styled) = try DocumentFixtureTests.style("Documents/element-names.html")
    let tree = styled.tree
    let elements = (0..<tree.count).map(StyledNodeID.init(index:))
      .filter { tree.kind(of: $0) == .element }

    #expect(
      elements.map { tree.elementName(of: $0) } == [
        "html", "head", "title", "style", "body", "fieldset", nil, "legend", nil, nil,
      ])
  }
}
