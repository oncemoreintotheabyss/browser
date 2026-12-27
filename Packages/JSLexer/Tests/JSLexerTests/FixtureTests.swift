import Foundation
import JSLexer
import Testing

/// Tokenizes every source in `Tests/Fixtures/` and compares the result with the listing next to it.
///
/// To add a case, add `name.js` (or `name.mjs` for a Module), run the tests once with
/// `JSLEXER_RECORD_FIXTURES=1` to write `name.tokens`, then read the listing and check it against the
/// specification before committing it.
@Suite struct FixtureTests {
  @Test func fixturesExist() {
    #expect(!Fixture.all(in: "").isEmpty)
  }

  @Test(arguments: Fixture.all(in: ""))
  func tokenListingMatches(fixture: Fixture) throws {
    if ProcessInfo.processInfo.environment["JSLEXER_RECORD_FIXTURES"] != nil {
      try fixture.recordIfMissing()
    }
    #expect(try fixture.actualListing() == fixture.expectedListing())
  }

  /// Source text cut off anywhere, scanned under any goal, gives tokens or a lexical error: the lexer
  /// never reads past the end, never loops, and always moves forward. The source is cut by code
  /// units, so a cut through a surrogate pair leaves a lone surrogate at the end.
  @Test(arguments: Fixture.all(in: ""))
  func everyPrefixIsScannedToTheEnd(fixture: Fixture) throws {
    let codeUnits = try fixture.codeUnits()
    for length in 0...codeUnits.count {
      for goal in JSLexicalGoal.allCases {
        var lexer = JSLexer(codeUnits: codeUnits[..<length], sourceType: .script)
        var previousEnd = 0
        while let token = try? lexer.nextToken(goal: goal), token.kind != .endOfFile {
          #expect(token.endOffset > previousEnd, "\(fixture.path) cut at \(length) under \(goal)")
          guard token.endOffset > previousEnd else { break }
          previousEnd = token.endOffset
        }
      }
    }
  }
}
