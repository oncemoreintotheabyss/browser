import DOM
import DocumentParser
import Selectors
import Style
import Testing

/// `:heading()` sees HTML's computed heading level, `headingoffset` and
/// `headingreset` included. Each element's `title` in
/// `Tests/Fixtures/Headings/heading-offset.html` says its level.
struct HeadingLevelTests {
  @Test func headingLevelsFollowTheOffsetsOfTheirAncestors() throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("Headings/heading-offset.html"))
    let dom = document.dom
    let tree = DOMSelectorTree(tree: dom)

    let elements = dom.descendants(of: root).filter {
      dom.kind(of: $0) == .element && dom.localName(of: $0) != "title"
        && dom.attribute("title", of: $0) != nil
    }

    #expect(elements.count == 13)
    for element in elements {
      let level = tree.headingLevel(of: element).map(String.init) ?? "none"
      #expect(level == dom.attribute("title", of: element))
    }
  }

  @Test func headingSelectorsMatchTheOffsetLevel() throws {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("Headings/heading-offset.html"))
    let dom = document.dom
    let sheet = Stylesheet(parsing: ":heading(5) { color: rgb(5, 0, 0) }", origin: .author)
    let resolver = StyleResolver(
      stylesheets: [sheet],
      environment: MediaEnvironment(width: 800, height: 600))
    let styled = resolver.style(dom, document: root)

    let matched = dom.descendants(of: root).filter {
      styled.style(of: $0).map { Int(($0.color.red * 255).rounded()) == 5 } ?? false
    }

    #expect(matched.map { dom.attribute("title", of: $0) } == ["5", "5"])
  }
}
