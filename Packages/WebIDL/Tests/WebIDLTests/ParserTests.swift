import Foundation
import Testing
import WebIDL

/// Parses every fixture in `Tests/Fixtures/Parser/` and compares the definitions, written back as
/// IDL with their locations, and the syntax errors with the `.parsed` listing next to it.
@Suite struct ParserTests {
  static let fixtures = Fixture.all(in: "Parser", listing: "parsed")

  @Test func fixturesExist() {
    #expect(!Self.fixtures.isEmpty)
  }

  @Test(arguments: Self.fixtures)
  func definitionsMatch(fixture: Fixture) throws {
    let fragment = IDLParser(source: try fixture.source(), sourceName: fixture.sourceName).parse()
    var listing = IDLWriter(showsLocations: true).write(fragment.definitions)
    for diagnostic in fragment.diagnostics {
      listing += "\n\(diagnostic)"
    }
    try fixture.expectListing(listing + "\n")
  }

  /// Writing the definitions back and parsing that gives the same definitions, and the same
  /// errors but for the syntax errors in definitions that were left out.
  @Test(arguments: Self.fixtures)
  func writtenDefinitionsParseTheSame(fixture: Fixture) throws {
    let fragment = IDLParser(source: try fixture.source(), sourceName: fixture.sourceName).parse()
    let written = IDLWriter().write(fragment.definitions)
    let reparsed = IDLParser(source: written, sourceName: fixture.sourceName).parse()
    let keptRules = fragment.diagnostics.map(\.rule).filter { $0 != "syntax" }
    #expect(reparsed.diagnostics.map(\.rule) == keptRules)
    #expect(IDLWriter().write(reparsed.definitions) == written)
  }

  /// The model survives a round trip through JSON.
  @Test(arguments: Self.fixtures)
  func fragmentRoundTripsThroughJSON(fixture: Fixture) throws {
    let fragment = IDLParser(source: try fixture.source(), sourceName: fixture.sourceName).parse()
    let data = try JSONEncoder().encode(fragment)
    #expect(try JSONDecoder().decode(IDLFragment.self, from: data) == fragment)
  }

  /// Source text cut off anywhere parses or gives syntax errors: the parser never traps and never
  /// loops.
  @Test(arguments: Self.fixtures)
  func everyPrefixParsesOrIsRejected(fixture: Fixture) throws {
    let scalars = Array(try fixture.source().unicodeScalars)
    for length in 0...scalars.count {
      var prefix = String.UnicodeScalarView()
      prefix.append(contentsOf: scalars[..<length])
      _ = IDLParser(source: String(prefix), sourceName: fixture.sourceName).parse()
    }
  }
}
