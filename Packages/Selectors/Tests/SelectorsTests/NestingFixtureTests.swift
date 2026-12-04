import Selectors
import Testing

/// Nested style rules' selectors: `Tests/Fixtures/Nesting/`.
struct NestingFixtureTests {
  struct File: Decodable {
    var source: String
    var cases: [Case]
  }

  struct Case: Decodable {
    /// The parent rule's selector list.
    var parent: String
    /// The nested rule's prelude.
    var nested: String
    /// What the prelude serializes to once every selector says `&`, or
    /// absent when the prelude is invalid.
    var absolute: String?
    /// What it serializes to once `&` is replaced with the parent's list.
    var resolved: String?
    /// The specificity of each resolved selector.
    var specificities: [[Int]]?
  }

  @Test(arguments: Fixtures.names(in: "Nesting"))
  func nestedSelectorsResolveAgainstTheirParent(name: String) throws {
    let file = try Fixtures.decode(File.self, from: name, in: "Nesting")
    #expect(!file.cases.isEmpty)
    let parser = SelectorParser()
    for testCase in file.cases {
      let parent = try #require(parser.parseSelectorList(testCase.parent), "\(testCase.parent)")
      let nested = parser.parseNestedSelectorList(testCase.nested)
      #expect(nested?.serialization == testCase.absolute, "\(testCase.nested)")
      // Every selector of a nested rule says `&` once it is absolute, and
      // the parent's, which is not nested, does not.
      #expect(nested?.selectors.allSatisfy(\.containsNestingSelector) != false)
      #expect(!parent.containsNestingSelector)

      let resolved = nested?.replacingNestingSelector(with: parent)
      #expect(resolved?.serialization == testCase.resolved, "\(testCase.nested)")
      #expect(resolved?.containsNestingSelector != true, "\(testCase.nested)")
      let specificities = resolved?.selectors.map(\.specificity).map {
        [$0.identifiers, $0.classes, $0.types]
      }
      #expect(specificities == testCase.specificities, "\(testCase.nested)")
    }
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Nesting").isEmpty)
  }
}
