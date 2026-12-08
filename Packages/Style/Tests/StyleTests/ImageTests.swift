import DOM
import Style
import StyleOutput
import Testing

/// `img` elements: their dimension attributes, and marking them replaced.
/// The computed sizes are in `Documents/images.styled`.
struct ImageTests {
  @Test func findsTheImageElementsInTreeOrder() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/images.html")

    let sources = styled.imageElements(in: dom).compactMap {
      dom.attribute(localName: "src", namespace: nil, of: $0)
    }

    #expect(sources == ["a.png", "b.png", "c.png", "d.png", "e.png", "f.png"])
  }

  @Test func marksImageElementsReplacedWithWhatTheCallerLoaded() throws {
    let (dom, original) = try DocumentFixtureTests.style("Documents/images.html")
    var styled = original
    let loaded = ReplacedContent(image: 1, naturalWidth: 4, naturalHeight: 2)

    styled.markImages(in: dom) { element in
      dom.attribute(localName: "src", namespace: nil, of: element) == "a.png"
        ? loaded : ReplacedContent()
    }

    let replaced = (0..<styled.tree.count).map(StyledNodeID.init(index:))
      .compactMap { styled.tree.replacedContent(of: $0) }
    #expect(replaced.first == loaded)
    #expect(replaced.count == 6)
    #expect(replaced.dropFirst().allSatisfy { $0 == ReplacedContent() })
  }
}
