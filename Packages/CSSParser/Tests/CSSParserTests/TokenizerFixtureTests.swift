import CSSParser
import Foundation
import Testing

/// Hand-written tokenizer fixtures in `Tests/Fixtures/Tokenizer/`: each
/// `<name>.css` comes with a `<name>.tokens` holding one line per token, the
/// token's UTF-8 source range followed by its kind.
///
/// To record the `.tokens` file of a new fixture, run
/// `CSS_PARSER_RECORD_FIXTURES=1 script/test`, then read the result: it is
/// only as right as the tokenizer that wrote it.
struct TokenizerFixtureTests {
  static let folder = TokenizerCorpus.packageFolder.appending(path: "Tests/Fixtures/Tokenizer")

  static let names: [String] = {
    let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    return files.filter { $0.hasSuffix(".css") }.map { String($0.dropLast(4)) }.sorted()
  }()

  @Test(arguments: names)
  func fixtureProducesItsTokens(name: String) throws {
    let source = try String(contentsOf: Self.folder.appending(path: "\(name).css"), encoding: .utf8)
    var tokenizer = CSSTokenizer(source)
    let actual = tokenizer.remainingTokens().map { "\($0.sourceRange) \($0.kind)\n" }.joined()

    let tokensFile = Self.folder.appending(path: "\(name).tokens")
    if ProcessInfo.processInfo.environment["CSS_PARSER_RECORD_FIXTURES"] != nil {
      try actual.write(to: tokensFile, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: tokensFile, encoding: .utf8)
    #expect(actual == expected)
  }

  @Test func fixturesExist() {
    #expect(!Self.names.isEmpty)
  }
}
