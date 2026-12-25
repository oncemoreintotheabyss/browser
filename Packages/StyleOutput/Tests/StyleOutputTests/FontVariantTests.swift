import Foundation
import StyleOutput
import Testing

/// The `font-variant-*` longhands whose values are sets of keywords, and their JSON form.
@Suite struct FontVariantTests {
  @Test func isNormalInitially() {
    let style = ComputedStyle()
    #expect(style.fontVariantCaps == .normal)
    #expect(style.fontVariantEastAsian == .normal)
    #expect(style.fontVariantEmoji == .normal)
    #expect(style.fontVariantLigatures == .normal)
    #expect(style.fontVariantNumeric == .normal)
    #expect(style.fontVariantPosition == .normal)
  }

  @Test func numericKeywordsComeInGrammarOrder() throws {
    let numeric = try #require(
      FontVariantNumeric(keywords: ["slashed-zero", "ordinal", "tabular-nums", "lining-nums"]))
    #expect(numeric.keywords == ["lining-nums", "tabular-nums", "ordinal", "slashed-zero"])
  }

  @Test(arguments: [
    ["lining-nums", "oldstyle-nums"], ["ordinal", "ordinal"], ["normal"], ["sub"],
  ])
  func refusesNumericKeywordsThatClash(keywords: [String]) {
    #expect(FontVariantNumeric(keywords: keywords) == nil)
  }

  @Test func ligatureKeywordsComeInGrammarOrder() throws {
    let ligatures = try #require(
      FontVariantLigatures(keywords: ["no-contextual", "common-ligatures"]))
    #expect(ligatures == FontVariantLigatures(common: true, contextual: false))
    #expect(ligatures.keywords == ["common-ligatures", "no-contextual"])
  }

  @Test(arguments: [
    ["common-ligatures", "no-common-ligatures"], ["none", "contextual"], ["no-none"],
  ])
  func refusesLigatureKeywordsThatClash(keywords: [String]) {
    #expect(FontVariantLigatures(keywords: keywords) == nil)
  }

  @Test func eastAsianKeywordsComeInGrammarOrder() throws {
    let eastAsian = try #require(
      FontVariantEastAsian(keywords: ["ruby", "full-width", "traditional"]))
    #expect(eastAsian.keywords == ["traditional", "full-width", "ruby"])
  }

  @Test(arguments: [
    (#""normal""#, FontVariantLigatures.normal),
    (#""none""#, FontVariantLigatures.none),
    (
      #"["no-common-ligatures", "contextual"]"#,
      FontVariantLigatures(common: false, contextual: true)
    ),
  ])
  func readsAndWritesLigatures(json: String, expected: FontVariantLigatures) throws {
    let ligatures = try JSONDecoder().decode(FontVariantLigatures.self, from: Data(json.utf8))
    #expect(ligatures == expected)
    let written = String(decoding: try JSONEncoder().encode(ligatures), as: UTF8.self)
    #expect(written.filter { $0 != " " } == json.filter { $0 != " " })
  }

  @Test func readsAndWritesNumericAndEastAsian() throws {
    let numeric = try JSONDecoder().decode(
      FontVariantNumeric.self, from: Data(#"["stacked-fractions", "ordinal"]"#.utf8))
    #expect(numeric == FontVariantNumeric(fraction: .stackedFractions, ordinal: true))
    let eastAsian = try JSONDecoder().decode(
      FontVariantEastAsian.self, from: Data(#""normal""#.utf8))
    #expect(eastAsian == .normal)
    #expect(String(decoding: try JSONEncoder().encode(eastAsian), as: UTF8.self) == #""normal""#)
  }

  @Test(arguments: [#"[]"#, #"["none"]"#, #""ruby""#, #"["jis78", "jis04"]"#])
  func refusesJSONThatIsNotAValue(json: String) {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(FontVariantEastAsian.self, from: Data(json.utf8))
    }
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(FontVariantNumeric.self, from: Data(json.utf8))
    }
  }
}
