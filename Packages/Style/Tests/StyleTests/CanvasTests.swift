import DOM
import Style
import StyleOutput
import Testing

/// `canvas` elements are replaced elements sized by their `width` and
/// `height` attributes when scripting is enabled, and show their fallback
/// content when it is not. The computed styles are in
/// `Documents/canvas.styled`.
struct CanvasTests {
  @Test func canvasElementsAreReplacedWithTheirBitmapSize() throws {
    let (dom, styled) = try Self.style(scripting: .enabled)

    let sizes = Self.replacedContent(of: "canvas", in: dom, styled: styled).map { content in
      content.map { "\($0.naturalWidth ?? -1) by \($0.naturalHeight ?? -1)" } ?? "not replaced"
    }

    #expect(
      sizes == ["300.0 by 150.0", "40.0 by 20.0", "7.0 by 2.0", "300.0 by 150.0", "0.0 by 150.0"])
  }

  @Test func aCanvasHasNothingToDraw() throws {
    let (dom, styled) = try Self.style(scripting: .enabled)

    let contents = Self.replacedContent(of: "canvas", in: dom, styled: styled)

    #expect(contents.allSatisfy { $0 != nil && $0?.image == nil })
  }

  @Test func aCanvasIsReplacedWhenScriptsRanWhileThePageLoaded() throws {
    let (dom, styled) = try Self.style(scripting: .initialOnly)

    let contents = Self.replacedContent(of: "canvas", in: dom, styled: styled)

    #expect(contents.count == 5)
    #expect(contents.allSatisfy { $0 != nil })
  }

  /// HTML, section 15.4.1: without scripting, a `canvas` represents its
  /// fallback content, so it is an ordinary element.
  @Test func aCanvasShowsItsFallbackContentWithoutScripting() throws {
    let (dom, styled) = try Self.style(scripting: .none)

    let contents = Self.replacedContent(of: "canvas", in: dom, styled: styled)

    #expect(contents.count == 5)
    #expect(contents.allSatisfy { $0 == nil })
  }

  @Test func otherElementsAreNotReplaced() throws {
    let (dom, styled) = try Self.style(scripting: .enabled)

    let contents = Self.replacedContent(of: "span", in: dom, styled: styled)

    #expect(contents.count == 2)
    #expect(contents.allSatisfy { $0 == nil })
  }

  private static func style(scripting: MediaScripting) throws -> (DOMTree, StyledDocument) {
    let environment = MediaEnvironment(width: 800, height: 600, scripting: scripting)
    return try DocumentFixtureTests.style("Documents/canvas.html", environment: environment)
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
