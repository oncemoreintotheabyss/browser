import DOM
import Foundation
import Selectors
import SelectorsTestSupport
import Testing

/// Selectors with the elements of a tree they match:
/// `Tests/Fixtures/Matching/`. Each `<name>.json` lists the cases and
/// `<name>.xml` is the tree, read into a real `DOMTree` and matched through
/// ``DOMSelectorTree``.
///
/// Most are ported by hand from web-platform-tests, where a case is a
/// `querySelectorAll()`, `querySelector()`, `matches()`, or `closest()`
/// call, or a style rule that colors what it matches. Each file names where
/// it came from. See AGENT.md, "Conformance".
struct MatchingFixtureTests {
  /// One JSON file of `Tests/Fixtures/Matching/`.
  struct File: Decodable {
    /// Where the cases came from: paths in web-platform-tests, or a section
    /// of a specification for cases written here.
    var source: String
    /// The web-platform-tests commit, for a file ported from there.
    var commit: String?
    /// `html` for an HTML document, the default, or `xml`.
    var document: String?
    /// Whether the document is in quirks mode.
    var quirksMode: Bool?
    /// The stylesheet's default namespace.
    var defaultNamespace: String?
    /// The stylesheet's namespace prefixes.
    var namespacePrefixes: [String: String]?
    var cases: [Case]
  }

  /// One selector and what it is expected to match. Which elements are
  /// candidates depends on the call the case stands for: by default every
  /// element of the document, with no scoping root.
  struct Case: Decodable {
    var selector: String
    /// The IDs of the candidates that match, in any order.
    var matches: [String]?
    /// Instead of `matches`: the ID of the first candidate that matches, as
    /// `querySelector()` returns it.
    var first: String?
    /// `querySelectorAll()` on the element with this ID: its descendants
    /// are the candidates and it is the scoping root.
    var within: String?
    /// `matches()` on the element with this ID: it is the only candidate
    /// and the scoping root.
    var element: String?
    /// `closest()` on the element with this ID: the candidates are it and
    /// its ancestors, nearest first, only the first match counts, and it is
    /// the scoping root.
    var closestFrom: String?
    /// Why this package does not do what the source expects, for a case
    /// that is a known deviation. Such a case has to fail.
    var deviation: String?
  }

  @Test(arguments: Fixtures.names(in: "Matching"))
  func selectorsMatchTheirElements(name: String) throws {
    let file = try Fixtures.decode(File.self, from: name, in: "Matching")
    #expect(!file.cases.isEmpty)
    let fixture = try XMLFixtureDocument(
      contentsOf: Fixtures.folder.appending(path: "Matching/\(name).xml"),
      language: file.document == "xml" ? .xml : .html,
      mode: file.quirksMode == true ? .quirks : .noQuirks
    )
    let namespaces = SelectorNamespaces(
      defaultNamespace: file.defaultNamespace,
      prefixes: file.namespacePrefixes ?? [:]
    )
    let parser = SelectorParser(namespaces: namespaces)
    for testCase in file.cases {
      let expected = (testCase.first.map { [$0] } ?? testCase.matches ?? []).sorted()
      let actual = try Self.matches(of: testCase, in: fixture, parser: parser)
      if testCase.deviation == nil {
        #expect(actual == expected, "\(testCase.selector)")
      } else {
        #expect(actual != expected, "\(testCase.selector) is no longer a deviation")
      }
    }
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Matching").isEmpty)
  }

  /// The IDs of the candidates the case's selector matches, sorted. An
  /// element without an ID is reported as its local name in angle
  /// brackets.
  private static func matches(
    of testCase: Case,
    in fixture: XMLFixtureDocument,
    parser: SelectorParser
  ) throws -> [String] {
    let parsed = parser.parseSelectorList(testCase.selector)
    let selectors = try #require(parsed, "\(testCase.selector)")
    let (candidates, scope) = try candidates(of: testCase, in: fixture)
    let tree = DOMSelectorTree(
      tree: fixture.tree,
      states: fixture.states,
      customStates: fixture.customStates
    )
    let matcher = SelectorMatcher(tree: tree, scope: scope)
    var matching = candidates.filter { matcher.matches(selectors, $0) }
    if testCase.first != nil || testCase.closestFrom != nil {
      matching = Array(matching.prefix(1))
    }
    let ids = matching.map {
      fixture.tree.id(of: $0) ?? "<\(fixture.tree.localName(of: $0) ?? "")>"
    }
    return ids.sorted()
  }

  /// The elements the case's selector is tried on, in the order the call
  /// the case stands for tries them, and the scoping root.
  private static func candidates(
    of testCase: Case,
    in fixture: XMLFixtureDocument
  ) throws -> ([NodeID], scope: NodeID?) {
    func element(_ id: String) throws -> NodeID {
      try #require(fixture.element(withID: id), "no element with ID \(id)")
    }
    if let id = testCase.element {
      let only = try element(id)
      return ([only], only)
    }
    if let id = testCase.closestFrom {
      let start = try element(id)
      let ancestors = fixture.tree.ancestors(of: start).filter {
        fixture.tree.kind(of: $0) == .element
      }
      return ([start] + ancestors, start)
    }
    if let id = testCase.within {
      let root = try element(id)
      let inside = fixture.elements.filter { $0 != root && fixture.tree.contains($0, within: root) }
      return (inside, root)
    }
    return (fixture.elements, nil)
  }
}
