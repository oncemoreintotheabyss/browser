import Foundation
import StyleOutput
import Testing

/// `AbsoluteColor` and its JSON form.
@Suite struct AbsoluteColorTests {
  @Test func isLegacyUnlessSaidOtherwise() {
    #expect(AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1).isLegacy)
    #expect(AbsoluteColor.black.isLegacy)
    #expect(!AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1, isLegacy: false).isLegacy)
  }

  @Test func aColorOfTheOtherSyntaxIsAnotherColor() {
    let legacy = AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1)
    let modern = AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1, isLegacy: false)
    #expect(legacy != modern)
  }

  @Test(arguments: [
    (
      #"{ "red": 1, "green": 0, "blue": 0, "alpha": 1 }"#,
      AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1)
    ),
    (
      #"{ "red": 1, "green": 0, "blue": 0, "alpha": 1, "legacy": false }"#,
      AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1, isLegacy: false)
    ),
  ])
  func readsAndWritesColors(json: String, expected: AbsoluteColor) throws {
    let color = try JSONDecoder().decode(AbsoluteColor.self, from: Data(json.utf8))
    #expect(color == expected)
    let again = try JSONDecoder().decode(AbsoluteColor.self, from: try JSONEncoder().encode(color))
    #expect(again == expected)
  }

  @Test func writesNoLegacyKeyForALegacyColor() throws {
    let data = try JSONEncoder().encode(AbsoluteColor.black)
    #expect(!String(decoding: data, as: UTF8.self).contains("legacy"))
  }
}
