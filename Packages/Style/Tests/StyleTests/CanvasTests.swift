import DOM
import Style
import StyleOutput
import Testing

/// `canvas` elements are replaced elements sized by their `width` and
/// `height` attributes. The computed styles are in `Documents/canvas.styled`.
struct CanvasTests {
  @Test func canvasElementsAreReplacedWithTheirBitmapSize() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/canvas.html")

    let sizes = Self.replacedContent(of: "canvas", in: dom, styled: styled).map { content in
      content.map { "\($0.naturalWidth ?? -1) by \($0.naturalHeight ?? -1)" } ?? "not replaced"
    }

    #expect(
      sizes == ["300.0 by 150.0", "40.0 by 20.0", "7.0 by 2.0", "300.0 by 150.0", "0.0 by 150.0"])
  }

  @Test func aCanvasHasNothingToDraw() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/canvas.html")

    let contents = Self.replacedContent(of: "canvas", in: dom, styled: styled)

    #expect(contents.allSatisfy { $0 != nil && $0?.image == nil })
  }

  @Test func otherElementsAreNotReplaced() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/canvas.html")

    let contents = Self.replacedContent(of: "span", in: dom, styled: styled)

    #expect(contents.count == 2)
    #expect(contents.allSatisfy { $0 == nil })
  }

  private static func replacedContent(
    of localName: String,
    in dom: DOMTree,
    styled: StyledDocument
  ) -> [ReplacedContent?] {
    styled.nodes.filter { dom.localName(of: $0) == localName }.compactMap { element in
      styled.styledNode(for: element).map { styled.tree.replacedContent(of: $0) }
    }
  }
}
