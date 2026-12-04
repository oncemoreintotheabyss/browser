import Foundation
import JSParser
import Testing

/// Parses every source in `Tests/Fixtures/` and compares the tree's dump with the listing next to it.
///
/// To add a case, add `name.js` (or `name.mjs` for a Module), run the tests once with
/// `JSPARSER_RECORD_FIXTURES=1` to write `name.js.ast`, then read the listing and check it against
/// the specification before committing it.
@Suite struct FixtureTests {
  /// Every fixture but the scope analysis ones, which `ScopeAnalysisTests` runs.
  static let fixtures = Fixture.all(in: "", listing: .syntaxTree)
    .filter { !$0.path.hasPrefix("Scopes/") }

  @Test func fixturesExist() {
    #expect(!Self.fixtures.isEmpty)
  }

  @Test(arguments: Self.fixtures)
  func syntaxTreeMatches(fixture: Fixture) throws {
    if ProcessInfo.processInfo.environment["JSPARSER_RECORD_FIXTURES"] != nil {
      try fixture.recordIfMissing()
    }
    #expect(try fixture.actualListing() == fixture.expectedListing())
  }

  /// Source text cut off anywhere gives a tree or a syntax error: the parser never traps and never
  /// loops.
  @Test(arguments: Self.fixtures)
  func everyPrefixParsesOrIsRejected(fixture: Fixture) throws {
    let scalars = Array(try fixture.source().unicodeScalars)
    for length in 0...scalars.count {
      var prefix = String.UnicodeScalarView()
      prefix.append(contentsOf: scalars[..<length])
      _ = try? JSParser(source: String(prefix), sourceType: .script).parse()
      _ = try? JSParser(source: String(prefix), sourceType: .module).parse()
    }
  }

  /// A node stays small: the tree of a large script is millions of them.
  @Test func nodesAreCompact() {
    #expect(MemoryLayout<JSNode>.stride <= 40)
  }
}
