import CSSParser
import Foundation
import Testing

/// Hand-written tokenizer fixtures: each `<name>.css` comes with a
/// `<name>.tokens` holding one line per token, the token's UTF-8 source range
/// followed by its kind.
///
/// `Tests/Fixtures/Tokenizer/` is tokenized the usual way, and
/// `Tests/Fixtures/TokenizerUnicodeRanges/` with unicode ranges allowed.
///
/// To record the `.tokens` file of a new fixture, run
/// `CSS_PARSER_RECORD_FIXTURES=1 script/test`, then read the result: it is
/// only as right as the tokenizer that wrote it.
struct TokenizerFixtureTests {
  static let fixtures = TokenizerCorpus.packageFolder.appending(path: "Tests/Fixtures")

  static func names(in folder: String) -> [String] {
    let path = fixtures.appending(path: folder).path
    let files = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
    return files.filter { $0.hasSuffix(".css") }.map { String($0.dropLast(4)) }.sorted()
  }

  @Test(arguments: names(in: "Tokenizer"))
  func fixtureProducesItsTokens(name: String) throws {
    try expectTokens(ofFixture: name, in: "Tokenizer", unicodeRangesAllowed: false)
  }

  @Test(arguments: names(in: "TokenizerUnicodeRanges"))
  func fixtureProducesItsTokensWithUnicodeRangesAllowed(name: String) throws {
    try expectTokens(ofFixture: name, in: "TokenizerUnicodeRanges", unicodeRangesAllowed: true)
  }

  @Test(arguments: ["Tokenizer", "TokenizerUnicodeRanges"])
  func fixturesExist(folder: String) {
    #expect(!Self.names(in: folder).isEmpty)
  }

  private func expectTokens(
    ofFixture name: String,
    in folder: String,
    unicodeRangesAllowed: Bool
  ) throws {
    let folder = Self.fixtures.appending(path: folder)
    let source = try String(contentsOf: folder.appending(path: "\(name).css"), encoding: .utf8)
    var tokenizer = CSSTokenizer(source)
    var actual = ""
    while true {
      let token = tokenizer.nextToken(unicodeRangesAllowed: unicodeRangesAllowed)
      if token.kind == .endOfFile { break }
      actual += "\(token.sourceRange) \(token.kind)\n"
    }

    let tokensFile = folder.appending(path: "\(name).tokens")
    if ProcessInfo.processInfo.environment["CSS_PARSER_RECORD_FIXTURES"] != nil {
      try actual.write(to: tokensFile, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: tokensFile, encoding: .utf8)
    #expect(actual == expected)
  }
}
