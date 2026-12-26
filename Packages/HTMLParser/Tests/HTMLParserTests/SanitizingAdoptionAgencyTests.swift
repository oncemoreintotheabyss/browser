import HTMLParser
import Testing

/// The adoption agency algorithm with a parser sanitizer configuration. The inputs and trees
/// are cases of web-platform-tests' `sanitizer-api/sanitizer-in-adoption-agency.sub.dat`.
@Suite struct SanitizingAdoptionAgencyTests {
  static func fragment(_ markup: String, _ sanitizer: FakeSanitizerConfiguration) throws -> String {
    try SanitizingTreeBuilderTests.fragment(markup, sanitizer)
  }

  @Test func replacesTheFormattingElement() throws {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["b"])

    let tree = try Self.fragment("<b><div>Text</b></div>", sanitizer)

    #expect(
      tree == """
        | <div>
        |   "Text"
        """
    )
  }

  @Test func replacesAnElementBetweenTheFormattingElementAndTheFurthestBlock() throws {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["i"])

    let tree = try Self.fragment("<b><i><div>Text</b></div>", sanitizer)

    #expect(
      tree == """
        | <b>
        | <div>
        |   <b>
        |     "Text"
        """
    )
  }

  @Test func removesTheFurthestBlock() throws {
    let sanitizer = FakeSanitizerConfiguration(removedElements: ["div"])

    let tree = try Self.fragment("<b><div>Text</b>", sanitizer)

    #expect(tree == "| <b>")
  }

  @Test func replacesTheFormattingElementAroundTextThatCoalesces() throws {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["b"])

    let tree = try Self.fragment("<b>1<p>foo</b>bar", sanitizer)

    #expect(
      tree == """
        | "1"
        | <p>
        |   "foobar"
        """
    )
  }

  @Test func replacesTheFurthestBlock() throws {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["div"])

    let tree = try Self.fragment("<b><div>Text</b>", sanitizer)

    #expect(
      tree == """
        | <b>
        |   "Text"
        | <b>
        """
    )
  }

  @Test func removesAnElementBetweenTheFormattingElementAndTheFurthestBlock() throws {
    let sanitizer = FakeSanitizerConfiguration(removedElements: ["i"])

    let tree = try Self.fragment("<b><i><p>foo</b>bar</i>", sanitizer)

    #expect(
      tree == """
        | <b>
        | <p>
        """
    )
  }

  @Test func removesTheFurthestBlockInsideAReplacedElement() throws {
    let sanitizer = FakeSanitizerConfiguration(removedElements: ["div"], replacedElements: ["i"])

    let tree = try Self.fragment("<b><i><div>Text</b></i>", sanitizer)

    #expect(tree == "| <b>")
  }

  @Test func replacesTwoElementsInARow() throws {
    let sanitizer = FakeSanitizerConfiguration(replacedElements: ["div", "s"])

    let tree = try Self.fragment("<b><em><s><div>Text</b>after</div>more", sanitizer)

    #expect(
      tree == """
        | <b>
        |   <em>
        |     "Text"
        | <em>
        |   <b>
        |   "aftermore"
        """
    )
  }
}
