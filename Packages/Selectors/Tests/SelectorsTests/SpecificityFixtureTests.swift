import Selectors
import Testing

/// Selectors with their specificity: `Tests/Fixtures/Specificity/`.
struct SpecificityFixtureTests {
  struct File: Decodable {
    var source: String
    var commit: String?
    var cases: [Case]
  }

  struct Case: Decodable {
    /// A selector list.
    var selector: String
    /// The specificity of the list's only selector, as the
    /// specification's A, B, and C.
    var specificity: [Int]?
    /// The specificity of each selector of a list of several.
    var specificities: [[Int]]?
  }

  @Test(arguments: Fixtures.names(in: "Specificity"))
  func selectorsHaveTheirSpecificity(name: String) throws {
    let file = try Fixtures.decode(File.self, from: name, in: "Specificity")
    #expect(!file.cases.isEmpty)
    let parser = SelectorParser(namespaces: SelectorNamespaces(prefixes: ["svg": "svg"]))
    for testCase in file.cases {
      let list = try #require(parser.parseSelectorList(testCase.selector), "\(testCase.selector)")
      let expected = testCase.specificities ?? testCase.specificity.map { [$0] } ?? []
      let actual = list.selectors.map(\.specificity).map {
        [$0.identifiers, $0.classes, $0.types]
      }
      #expect(actual == expected, "\(testCase.selector)")
    }
  }

  @Test
  func specificitiesCompareByIdentifiersThenClassesThenTypes() {
    let ordered = [
      SelectorSpecificity(identifiers: 0, classes: 0, types: 0),
      SelectorSpecificity(identifiers: 0, classes: 0, types: 9),
      SelectorSpecificity(identifiers: 0, classes: 1, types: 0),
      SelectorSpecificity(identifiers: 0, classes: 9, types: 9),
      SelectorSpecificity(identifiers: 1, classes: 0, types: 0),
    ]
    #expect(ordered.sorted() == ordered)
    #expect(ordered.shuffled().max() == ordered.last)
    #expect(SelectorSpecificity.zero == ordered.first)
  }

  @Test
  func listsReportTheirMostSpecificSelector() throws {
    let parser = SelectorParser()
    let list = try #require(parser.parseSelectorList("a, #b.c, .d"))
    let expected = SelectorSpecificity(identifiers: 1, classes: 1, types: 0)
    #expect(list.maximumSpecificity == expected)
    #expect(SelectorList([]).maximumSpecificity == .zero)
  }
}
