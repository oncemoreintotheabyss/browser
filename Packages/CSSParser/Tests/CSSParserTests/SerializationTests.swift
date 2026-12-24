import CSSParser
import Foundation
import Testing

/// The CSSOM's "serialize an identifier" and "serialize a string", against
/// `Tests/Fixtures/Serialization/`: JSON arrays of pairs, a value and its
/// expected serialization. JSON so that control characters can be written
/// as escapes.
struct SerializationTests {
  @Test
  func identifiersSerialize() throws {
    for pair in try Self.pairs(in: "identifiers") {
      let serialization = CSSSerialization.identifier(pair.value)
      #expect(serialization == pair.serialization, "\(pair.value.debugDescription)")
    }
  }

  @Test
  func stringsSerialize() throws {
    for pair in try Self.pairs(in: "strings") {
      let serialization = CSSSerialization.string(pair.value)
      #expect(serialization == pair.serialization, "\(pair.value.debugDescription)")
    }
  }

  @Test
  func serializedIdentifiersTokenizeBackToThemselves() throws {
    // Not the empty name, which is no identifier; not U+0000, which becomes
    // U+FFFD; and not U+0080, which the CSSOM writes as it is although CSS
    // Syntax no longer counts it as an ident code point.
    let unrepresentable = ["", "\0", "\u{80}"]
    let pairs = try Self.pairs(in: "identifiers")
    for pair in pairs where !unrepresentable.contains(pair.value) {
      var tokenizer = CSSTokenizer(pair.serialization)
      let kinds = tokenizer.remainingTokens().map(\.kind)
      #expect(kinds == [.identifier(pair.value)], "\(pair.value.debugDescription)")
    }
  }

  @Test
  func anPlusBSerializes() throws {
    for pair in try Self.pairs(in: "an-plus-b") {
      var parser = CSSSyntaxParser(pair.value)
      let anPlusB = try #require(CSSAnPlusB(parser.parseComponentValueList()), "\(pair.value)")
      #expect(CSSSerialization.anPlusB(anPlusB) == pair.serialization, "\(pair.value)")
    }
  }

  @Test
  func componentValuesSerialize() throws {
    for pair in try Self.pairs(in: "component-values") {
      var parser = CSSSyntaxParser(pair.value)
      let values = parser.parseComponentValueList()
      #expect(CSSSerialization.componentValues(values) == pair.serialization, "\(pair.value)")
    }
  }

  @Test
  func serializedComponentValuesTokenizeBackToTheirTokens() throws {
    for pair in try Self.pairs(in: "component-values") {
      #expect(Self.tokenKinds(pair.serialization) == Self.tokenKinds(pair.value), "\(pair.value)")
    }
  }

  /// The kinds of the text's tokens, as a parser reads them: without the
  /// comments, which leave no token.
  private static func tokenKinds(_ text: String) -> [CSSToken.Kind] {
    var tokenizer = CSSTokenizer(text)
    return tokenizer.remainingTokens().map(\.kind)
  }

  private struct Pair {
    var value: String
    var serialization: String
  }

  private static func pairs(in name: String) throws -> [Pair] {
    let file = TokenizerFixtureTests.fixtures.appending(path: "Serialization/\(name).json")
    let pairs = try JSONDecoder().decode([[String]].self, from: Data(contentsOf: file))
    #expect(!pairs.isEmpty)
    return pairs.map { Pair(value: $0[0], serialization: $0[1]) }
  }
}
