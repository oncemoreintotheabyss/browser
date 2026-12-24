import DOM
import Selectors
import SelectorsTestSupport
import Testing

/// `:has()` asked about one anchor by many elements, as
/// `css/selectors/invalidation/has-complexity.html` asks it: a matcher answers each anchor
/// once, so matching every element of a large subtree is not quadratic.
struct RelativeMatchCacheTests {
  private static let spanCount = 30_000

  @Test(.timeLimit(.minutes(1)))
  func manyElementsAskingAboutOneAnchorWalkItsSubtreeOnce() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let main = tree.createElement(localName: "main", namespace: .htmlNamespace, in: document)
    try tree.append(main, to: document)
    var spans: [NodeID] = []
    for _ in 0..<Self.spanCount {
      let span = tree.createElement(localName: "span", namespace: .htmlNamespace, in: document)
      try tree.append(span, to: main)
      spans.append(span)
    }
    let parser = SelectorParser()
    let absent = try #require(parser.parseSelectorList("main:has(nonexistent) span"))
    let present = try #require(parser.parseSelectorList("main:has(span + span) span"))
    let matcher = SelectorMatcher(tree: DOMSelectorTree(tree: tree))

    #expect(spans.filter { matcher.matches(absent, $0) }.isEmpty)
    #expect(spans.allSatisfy { matcher.matches(present, $0) })
  }

  @Test
  func aChangedScopeForgetsTheAnswers() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let main = tree.createElement(localName: "main", namespace: .htmlNamespace, in: document)
    try tree.append(main, to: document)
    let span = tree.createElement(localName: "span", namespace: .htmlNamespace, in: document)
    try tree.append(span, to: main)
    let list = try #require(SelectorParser().parseSelectorList("main:has(:scope)"))
    var matcher = SelectorMatcher(tree: DOMSelectorTree(tree: tree), scope: main)

    #expect(matcher.matches(list, main) == false)
    matcher.scope = span
    #expect(matcher.matches(list, main))
  }
}
