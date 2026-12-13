import DOM
import Style
import StyleOutput
import Testing

/// `object` elements: the ones that fetch their `data`, and marking those
/// that show an image replaced. The computed sizes are in
/// `Documents/objects.styled`.
struct ObjectTests {
  @Test func findsTheRenderedObjectsWithDataInTreeOrder() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/objects.html")

    let data = styled.objectElements(in: dom).compactMap {
      dom.attribute(localName: "data", namespace: nil, of: $0)
    }

    #expect(data == ["a.png", "b.html", "c.png"])
  }

  @Test func marksOnlyTheObjectsTheCallerHasAnImageFor() throws {
    let (dom, original) = try DocumentFixtureTests.style("Documents/objects.html")
    var styled = original
    let loaded = ReplacedContent(image: 1, naturalWidth: 100, naturalHeight: 100)

    styled.markObjects(in: dom) { element in
      dom.attribute(localName: "data", namespace: nil, of: element) == "a.png" ? loaded : nil
    }

    let contents = styled.nodes.filter { dom.localName(of: $0) == "object" }.compactMap {
      styled.styledNode(for: $0).map { styled.tree.replacedContent(of: $0) }
    }
    #expect(contents == [loaded, nil, nil, nil, nil])
  }
}
