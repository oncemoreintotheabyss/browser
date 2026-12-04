import Testing
import WebIDL

/// Tokenizes every fixture in `Tests/Fixtures/Lexer/` and compares the tokens, one per line, with
/// the `.tokens` listing next to it.
@Suite struct LexerTests {
  static let fixtures = Fixture.all(in: "Lexer", listing: "tokens")

  @Test func fixturesExist() {
    #expect(!Self.fixtures.isEmpty)
  }

  @Test(arguments: Self.fixtures)
  func tokensMatch(fixture: Fixture) throws {
    let tokens = Lexer(source: try fixture.source(), sourceName: fixture.sourceName).tokens()
    let listing = tokens.map { token in
      "\(token.location.line):\(token.location.column) \(token.kind.rawValue) \(token.text)"
    }
    try fixture.expectListing(listing.joined(separator: "\n") + "\n")
  }
}
