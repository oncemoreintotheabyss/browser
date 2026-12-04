import Selectors
import Testing

/// Selectors with the bucket key of their subject:
/// `Tests/Fixtures/BucketKeys/`.
struct BucketKeyFixtureTests {
  struct File: Decodable {
    var source: String
    var cases: [Case]
  }

  struct Case: Decodable {
    var selector: String
    var id: String?
    var classes: [String]
    var localName: String?
  }

  @Test(arguments: Fixtures.names(in: "BucketKeys"))
  func selectorsHaveTheirBucketKey(name: String) throws {
    let file = try Fixtures.decode(File.self, from: name, in: "BucketKeys")
    #expect(!file.cases.isEmpty)
    let parser = SelectorParser(namespaces: SelectorNamespaces(prefixes: ["svg": "svg"]))
    for testCase in file.cases {
      let list = try #require(parser.parseSelectorList(testCase.selector), "\(testCase.selector)")
      let key = try #require(list.selectors.first).bucketKey
      #expect(key.id == testCase.id, "\(testCase.selector)")
      #expect(key.classes == testCase.classes, "\(testCase.selector)")
      #expect(key.localName?.name == testCase.localName, "\(testCase.selector)")
    }
  }
}
