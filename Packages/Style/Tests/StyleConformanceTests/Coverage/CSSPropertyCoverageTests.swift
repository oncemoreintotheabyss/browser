import CSSParser
import ConformanceRunner
import Style
import Testing

/// Every CSS property a spec defines, as webref lists them, is one Style parses, or is in its
/// spec's gap list in `Tests/CoverageGaps/css-properties/` with an issue or a support decision
/// (#3437).
struct CSSPropertyCoverageTests {
  /// Whether `DeclarationParser` knows the property: it accepts `initial` for every one it does.
  static func parses(_ property: String) -> Bool {
    var parser = CSSSyntaxParser("\(property): initial")
    guard let declaration = parser.parseDeclarationList().first else { return false }
    return !DeclarationParser.parse(declaration).isEmpty
  }

  @Test func aPropertyStyleParsesIsImplemented() {
    #expect(Self.parses("color"))
    #expect(Self.parses("margin"))
    #expect(!Self.parses("no-such-property"))
  }

  @Test func everyCSSPropertyIsImplementedOrListed() throws {
    let properties = try Webref(folders: PackageFolders(containing: #filePath)).cssProperties()
    let implemented = Set(properties.map(\.name).filter(Self.parses))
    let upstream = properties.map { CoverageFeature(id: $0.name, module: $0.spec) }
    try CoverageCheck(name: "css-properties", upstream: upstream, implemented: implemented)
      .check()
  }
}
