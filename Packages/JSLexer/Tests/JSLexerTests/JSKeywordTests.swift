import JSLexer
import Testing

/// `JSKeyword.reservation` against the specification's lists, which are fixture files.
@Suite struct JSKeywordTests {
  /// The keywords of every identifier name in a fixture.
  private func keywords(in path: String) throws -> [JSKeyword] {
    var lexer = JSLexer(source: try Fixture(path: path).source(), sourceType: .script)
    var keywords: [JSKeyword] = []
    while case .identifierName(let identifier) = try lexer.nextToken(goal: .inputElementDiv).kind {
      keywords.append(try #require(identifier.keyword, "\(identifier.name) has no keyword"))
    }
    return keywords
  }

  @Test func reservedWordsAreAlwaysReservedExceptAwaitAndYield() throws {
    let reservedWords = try keywords(in: "IdentifierNames/reserved-words.js")
    let alwaysReserved = Set(reservedWords).subtracting([.await, .yield])
    #expect(reservedWords.count == 38)
    #expect(Set(JSKeyword.allCases.filter { $0.reservation == .always }) == alwaysReserved)
    #expect(JSKeyword.await.reservation == .contextual)
    #expect(JSKeyword.yield.reservation == .contextual)
  }

  @Test func strictModeReservedWordsAreReservedInStrictMode() throws {
    let reservedWords = try keywords(in: "IdentifierNames/strict-mode-reserved-words.js")
    #expect(reservedWords.count == 8)
    #expect(Set(JSKeyword.allCases.filter { $0.reservation == .strictMode }) == Set(reservedWords))
  }

  @Test func everyKeywordIsFoundByItsName() {
    for keyword in JSKeyword.allCases {
      #expect(JSKeyword(name: keyword.rawValue) == keyword)
    }
    #expect(JSKeyword(name: "If") == nil)
    #expect(JSKeyword(name: "constructor") == nil)
  }
}
