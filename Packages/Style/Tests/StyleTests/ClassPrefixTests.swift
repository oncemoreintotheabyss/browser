import DOM
import DocumentParser
import Style
import StyleOutput
import Testing

/// Class prefix selectors (`.card-*`) match through `DOMSelectorTree`.
/// Each element's `title` in `Tests/Fixtures/ClassPrefix/class-prefix.html`
/// says whether `.card-*` matches it; the `span` is matched only through
/// its ancestor.
struct ClassPrefixTests {
  @Test func classPrefixSelectorsMatchTheClassesTheyPrefix() throws {
    let matched = try matchedTitles(of: ".card-* { background-color: rgb(1, 0, 0) }")

    #expect(matched == ["match", "match", "match", "match"])
  }

  @Test func classPrefixSelectorsMatchAncestors() throws {
    let matched = try matchedTitles(of: ".card-* span { background-color: rgb(1, 0, 0) }")

    #expect(matched == ["descendant"])
  }

  private func matchedTitles(of css: String) throws -> [String?] {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("ClassPrefix/class-prefix.html"))
    let dom = document.dom
    let sheet = Stylesheet(parsing: css, origin: .author)
    let resolver = StyleResolver(
      stylesheets: [sheet],
      environment: MediaEnvironment(width: 800, height: 600))
    let styled = resolver.style(dom, document: root)

    return dom.descendants(of: root).filter { node in
      guard case .absolute(let color) = styled.style(of: node)?.backgroundColor else {
        return false
      }
      return Int((color.red * 255).rounded()) == 1
    }.map { dom.attribute("title", of: $0) }
  }
}
