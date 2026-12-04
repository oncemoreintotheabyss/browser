import Foundation
import Selectors
import Testing

/// Selector lists that are valid, with what they serialize to, and ones
/// that are invalid: `Tests/Fixtures/Parsing/`, one file per source.
///
/// Most files are ported by hand from web-platform-tests, whose parsing
/// tests are `test_valid_selector(selector, serialization)` and
/// `test_invalid_selector(selector)` calls. Each file names the wpt file
/// and commit it came from. See AGENT.md, "Conformance".
struct ParsingFixtureTests {
  /// One file of `Tests/Fixtures/Parsing/`.
  struct File: Decodable {
    /// Where the cases came from: a path in web-platform-tests, or a
    /// section of a specification for cases written here.
    var source: String
    /// The web-platform-tests commit, for a file ported from there.
    var commit: String?
    /// The stylesheet's default namespace.
    var defaultNamespace: String?
    /// The stylesheet's namespace prefixes.
    var namespacePrefixes: [String: String]?
    var cases: [Case]
  }

  struct Case: Decodable {
    var selector: String
    /// What a valid selector serializes to, when not `selector` itself.
    var serialization: String?
    /// Whether the selector list is invalid.
    var invalid: Bool?
    /// Why this package does not do what the source expects, for a case
    /// that is a known deviation. Such a case has to fail: when it passes,
    /// the deviation is gone and so should this be.
    var deviation: String?
  }

  @Test(arguments: Fixtures.names(in: "Parsing"))
  func selectorsParseAndSerialize(name: String) throws {
    let file = try Fixtures.decode(File.self, from: name, in: "Parsing")
    #expect(!file.cases.isEmpty)
    let namespaces = SelectorNamespaces(
      defaultNamespace: file.defaultNamespace,
      prefixes: file.namespacePrefixes ?? [:]
    )
    let parser = SelectorParser(namespaces: namespaces)
    for testCase in file.cases {
      let problem = Self.problem(with: testCase, parser: parser)
      if testCase.deviation == nil {
        #expect(problem == nil, "\(testCase.selector.debugDescription)")
      } else {
        #expect(problem != nil, "\(testCase.selector.debugDescription) is no longer a deviation")
      }
    }
  }

  @Test
  func fixturesExist() {
    #expect(!Fixtures.names(in: "Parsing").isEmpty)
  }

  /// What is wrong with how `parser` treats a case, or `nil` when it does
  /// what the case expects.
  private static func problem(with testCase: Case, parser: SelectorParser) -> String? {
    let list = parser.parseSelectorList(testCase.selector)
    if testCase.invalid == true {
      return list.map { "parsed as \($0.serialization)" }
    }
    guard let list else { return "did not parse" }
    let expected = testCase.serialization ?? testCase.selector
    guard list.serialization == expected else {
      return "serialized as \(list.serialization), not \(expected)"
    }
    // What was serialized parses, and serializes the same again. It need
    // not be an equal list: a redundant `*` is not written back.
    guard parser.parseSelectorList(expected)?.serialization == expected else {
      return "\(expected) does not serialize to itself"
    }
    return nil
  }
}
