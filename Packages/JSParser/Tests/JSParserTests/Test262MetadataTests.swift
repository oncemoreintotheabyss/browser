import Foundation
import Testing

/// The front matter reader, against `Tests/Fixtures/FrontMatter/`.
@Suite struct Test262MetadataTests {
  private func frontMatter(_ name: String) throws -> String {
    let url = Fixture.root.appending(path: "FrontMatter/\(name).yaml")
    return try String(contentsOf: url, encoding: .utf8)
  }

  @Test func readsEveryShapeOfValue() throws {
    var parser = YAMLSubsetParser(text: try frontMatter("negative"))
    let document = parser.parse()
    #expect(document["esid"]?.string == "sec-example")
    #expect(
      document["description"]?.string
        == "A key: inside a plain scalar, continued on the next line")
    #expect(document["info"]?.string == "flags: [not, these]\n\nnegative: nor this")
    #expect(document["negative"]?["phase"]?.string == "parse")
    #expect(document["negative"]?["type"]?.string == "SyntaxError")
    #expect(document["features"]?.strings == ["class", "arrow-function", "generators"])
    #expect(document["flags"]?.strings == ["onlyStrict", "async"])
  }

  @Test func readsMetadataFromASourceFile() throws {
    let source = "// Copyright\n/*---" + (try frontMatter("negative")) + "---*/\nvar x;\n"
    let metadata = Test262Metadata(source: source)
    #expect(metadata.isNegativeSyntax)
    #expect(metadata.negativeType == "SyntaxError")
    #expect(metadata.features == ["class", "arrow-function", "generators"])
    #expect(metadata.modes == [.strict])
  }

  @Test func sourceWithoutFrontMatterRunsInBothModes() {
    let metadata = Test262Metadata(source: "var x;\n")
    #expect(!metadata.isNegativeSyntax)
    #expect(metadata.modes == [.sloppy, .strict])
  }
}
