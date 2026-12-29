import Foundation
import StyleOutput
import Testing

/// `text-size-adjust` as `every-property.json` gives it, its JSON forms, its
/// initial value, and that it inherits.
@Suite struct TextSizeAdjustTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.textSizeAdjust == .percent(150))
  }

  @Test(arguments: [
    (#""auto""#, TextSizeAdjust.auto),
    (#""none""#, TextSizeAdjust.none),
    (#"{"percent":80}"#, TextSizeAdjust.percent(80)),
  ])
  func readsAndWrites(json: String, expected: TextSizeAdjust) throws {
    let decoded = try JSONDecoder().decode(TextSizeAdjust.self, from: Data(json.utf8))
    let encoded = String(decoding: try JSONEncoder().encode(expected), as: UTF8.self)

    #expect(decoded == expected)
    #expect(encoded == json)
  }

  @Test func refusesAnUnknownKeyword() {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(TextSizeAdjust.self, from: Data(#""large""#.utf8))
    }
  }

  @Test func initialValueIsAuto() {
    #expect(ComputedStyle().textSizeAdjust == .auto)
  }

  @Test func inherits() {
    var parent = ComputedStyle()
    parent.textSizeAdjust = .none

    #expect(ComputedStyle(inheritingFrom: parent).textSizeAdjust == .none)
  }
}
