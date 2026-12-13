import DOM
import Style
import StyleOutput
import Testing

/// Text-entry `input` elements and `textarea` elements are replaced
/// elements sized in characters. Each element's `title` in
/// `Documents/form-controls.html` says what its natural size must be.
struct FormControlTests {
  @Test func formControlsHaveTheSizesTheirTitlesGive() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/form-controls.html")

    let elements = styled.nodes.filter {
      ["input", "span", "textarea"].contains(dom.localName(of: $0))
    }

    #expect(elements.count == 14)
    for element in elements {
      let title = dom.attribute(localName: "title", namespace: nil, of: element)
      #expect(Self.describe(element, in: styled) == title)
    }
  }

  @Test func aFormControlHasNothingToDraw() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/form-controls.html")

    let textarea = try #require(styled.nodes.first { dom.localName(of: $0) == "textarea" })
    let styledTextarea = try #require(styled.styledNode(for: textarea))

    let content = try #require(styled.tree.replacedContent(of: styledTextarea))
    #expect(content.image == nil)
  }

  private static func describe(_ element: NodeID, in styled: StyledDocument) -> String {
    guard let node = styled.styledNode(for: element),
      let content = styled.tree.replacedContent(of: node)
    else { return "not replaced" }
    return "\(number(content.naturalWidth)) by \(number(content.naturalHeight))"
  }

  private static func number(_ value: Double?) -> String {
    guard let value else { return "none" }
    let rounded = (value * 1000).rounded() / 1000
    return rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
  }
}
