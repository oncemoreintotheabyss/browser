import Foundation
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
}
