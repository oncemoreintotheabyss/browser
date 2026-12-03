import CSSParser
import Foundation
import Testing

/// Hand-written tokenizer fixtures: each `<name>.css` comes with a
/// `<name>.tokens` holding one line per token, the token's UTF-8 source range
/// followed by its kind, and then one line per parse error.
///
/// - `Tests/Fixtures/Tokenizer/` is tokenized the usual way.
/// - `Tests/Fixtures/TokenizerUnicodeRanges/` is tokenized with unicode
///   ranges allowed.
/// - `Tests/Fixtures/TokenizerEndOfFile/` is tokenized without the final
///   newline of the file, for input that has to end in the middle of a token.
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
    let source = try source(ofFixture: name, in: "Tokenizer")
    try expectTokens(of: source, fixture: name, in: "Tokenizer")
  }

  @Test(arguments: names(in: "TokenizerUnicodeRanges"))
  func fixtureProducesItsTokensWithUnicodeRangesAllowed(name: String) throws {
    let source = try source(ofFixture: name, in: "TokenizerUnicodeRanges")
    try expectTokens(
      of: source, fixture: name, in: "TokenizerUnicodeRanges", unicodeRangesAllowed: true)
  }

  @Test(arguments: names(in: "TokenizerEndOfFile"))
  func fixtureWithoutItsFinalNewlineProducesItsTokens(name: String) throws {
    let source = try source(ofFixture: name, in: "TokenizerEndOfFile")
    try #require(source.hasSuffix("\n"))
    try expectTokens(of: String(source.dropLast()), fixture: name, in: "TokenizerEndOfFile")
  }

  @Test(arguments: ["Tokenizer", "TokenizerEndOfFile", "TokenizerUnicodeRanges"])
  func fixturesExist(folder: String) {
    #expect(!Self.names(in: folder).isEmpty)
  }

  private func source(ofFixture name: String, in folder: String) throws -> String {
    let file = Self.fixtures.appending(path: folder).appending(path: "\(name).css")
    return try String(contentsOf: file, encoding: .utf8)
  }

  private func expectTokens(
    of source: String,
    fixture name: String,
    in folder: String,
    unicodeRangesAllowed: Bool = false
  ) throws {
    var tokenizer = CSSTokenizer(source)
    var actual = ""
    while true {
      let token = tokenizer.nextToken(unicodeRangesAllowed: unicodeRangesAllowed)
      if token.kind == .endOfFile { break }
      actual += "\(token.sourceRange) \(token.kind)\n"
    }
    for error in tokenizer.parseErrors {
      actual += "error at \(error.offset): \(error.kind)\n"
    }

    let tokensFile = Self.fixtures.appending(path: folder).appending(path: "\(name).tokens")
    if ProcessInfo.processInfo.environment["CSS_PARSER_RECORD_FIXTURES"] != nil {
      try actual.write(to: tokensFile, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: tokensFile, encoding: .utf8)
    #expect(actual == expected)
  }
}
