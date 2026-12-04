import Testing

@testable import Typesetting

/// Script resolution for itemization: characters of no script of their own
/// take a neighbor's, so that spaces and punctuation do not split runs.
@Suite struct ScriptResolverTests {
  static func scripts(_ text: String) -> [ScriptCode] {
    ScriptResolver.scripts(of: Array(text.unicodeScalars))
  }

  static let latin = Unicode.Scalar("a").scriptCode
  static let hebrew = Unicode.Scalar(0x05D0)!.scriptCode

  @Test func lettersHaveTheirOwnScripts() {
    #expect(Self.latin != Self.hebrew)
    #expect(Self.latin != ScriptResolver.common)
    #expect(Unicode.Scalar(" ").scriptCode == ScriptResolver.common)
    #expect(Unicode.Scalar(0x0301)!.scriptCode == ScriptResolver.inherited)
  }

  @Test func spacesAndPunctuationTakeTheScriptBeforeThem() {
    #expect(Self.scripts("ab, cd") == Array(repeating: Self.latin, count: 6))
    #expect(
      Self.scripts("ab \u{05D0}\u{05D1}") == [
        Self.latin, Self.latin, Self.latin, Self.hebrew, Self.hebrew,
      ])
  }

  @Test func leadingCommonCharactersTakeTheFirstScriptAfterThem() {
    #expect(Self.scripts("12 \u{05D0}") == Array(repeating: Self.hebrew, count: 4))
  }

  @Test func combiningMarksTakeTheirBaseScript() {
    #expect(Self.scripts("\u{05D0}e\u{0301}") == [Self.hebrew, Self.latin, Self.latin])
  }

  @Test func textWithNoScriptIsCommon() {
    #expect(Self.scripts("1, 2!") == Array(repeating: ScriptResolver.common, count: 5))
    #expect(Self.scripts("").isEmpty)
  }
}
