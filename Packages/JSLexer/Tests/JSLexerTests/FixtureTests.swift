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
  /// never reads past the end, never loops, and always moves forward.
  @Test(arguments: Fixture.all(in: ""))
  func everyPrefixIsScannedToTheEnd(fixture: Fixture) throws {
    let scalars = Array(try fixture.source().unicodeScalars)
    for length in 0...scalars.count {
      var prefix = String.UnicodeScalarView()
      prefix.append(contentsOf: scalars[..<length])
      for goal in JSLexicalGoal.allCases {
        var lexer = JSLexer(source: String(prefix), sourceType: .script)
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
