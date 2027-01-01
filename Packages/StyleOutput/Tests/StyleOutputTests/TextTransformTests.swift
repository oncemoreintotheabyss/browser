import Foundation
import StyleOutput
import Testing

/// `text-transform` as `every-property.json` gives it, its keywords, its JSON forms, its
/// initial value, and that it inherits.
@Suite struct TextTransformTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.textTransform == TextTransform(letterCase: .uppercase, isFullWidth: true))
  }

  @Test(arguments: [
    (["full-size-kana", "uppercase"], ["uppercase", "full-size-kana"]),
    (
      ["full-width", "full-size-kana", "lowercase"],
      ["lowercase", "full-width", "full-size-kana"]
    ),
    (["math-auto"], ["math-auto"]),
    ([], []),
  ])
  func ordersItsKeywords(given: [String], expected: [String]) throws {
    #expect(try #require(TextTransform(keywords: given)).keywords == expected)
  }

  @Test(arguments: [
    ["uppercase", "lowercase"], ["full-width", "full-width"], ["math-auto", "uppercase"],
    ["full-width", "math-auto"], ["none"], ["large"],
  ])
  func refusesKeywordsThatDoNotGoTogether(keywords: [String]) {
    #expect(TextTransform(keywords: keywords) == nil)
  }

  @Test(arguments: [
    (#""none""#, TextTransform.none),
    (#"["capitalize"]"#, TextTransform(letterCase: .capitalize)),
    (#"["math-auto"]"#, TextTransform.mathAuto),
  ])
  func readsAndWrites(json: String, expected: TextTransform) throws {
    let decoded = try JSONDecoder().decode(TextTransform.self, from: Data(json.utf8))
    let encoded = String(decoding: try JSONEncoder().encode(expected), as: UTF8.self)

    #expect(decoded == expected)
    #expect(encoded == json)
  }

  @Test(arguments: [#""uppercase""#, "[]", #"["uppercase", "capitalize"]"#])
  func refusesOtherJSON(json: String) {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(TextTransform.self, from: Data(json.utf8))
    }
  }

  @Test func inheritsAndStartsAsNone() {
    var parent = ComputedStyle()
    #expect(parent.textTransform == .none)
    parent.textTransform = TextTransform(letterCase: .lowercase)

    #expect(ComputedStyle(inheritingFrom: parent).textTransform == parent.textTransform)
  }
}
