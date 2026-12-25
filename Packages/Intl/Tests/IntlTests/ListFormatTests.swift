import Intl
import Testing

@Suite struct ListFormatTests {
  static func format(
    _ list: [String], locale: String = "en", type: ListFormatType = .conjunction,
    style: ListFormatStyle = .long
  ) -> String {
    ListFormat(locale: locale, type: type, style: style).parts(of: list).map(\.value).joined()
  }

  @Test(arguments: [
    ([], ""),
    (["a"], "a"),
    (["a", "b"], "a and b"),
    (["a", "b", "c"], "a, b, and c"),
    (["a", "b", "c", "d"], "a, b, c, and d"),
  ])
  func englishConjunction(list: [String], expected: String) {
    #expect(Self.format(list) == expected)
  }

  @Test(arguments: [
    (ListFormatType.conjunction, ListFormatStyle.short, "a, b, & c"),
    (.conjunction, .narrow, "a, b, c"),
    (.disjunction, .long, "a, b, or c"),
    (.unit, .long, "a, b, c"),
    (.unit, .narrow, "a b c"),
  ])
  func englishTypesAndStyles(type: ListFormatType, style: ListFormatStyle, expected: String) {
    #expect(Self.format(["a", "b", "c"], type: type, style: style) == expected)
  }

  @Test func spanishFallsBackFromARegion() {
    #expect(Self.format(["a", "b", "c"], locale: "es-ES") == "a, b y c")
    #expect(Self.format(["a", "b"], locale: "es-ES", type: .disjunction) == "a o b")
  }

  @Test func aLocaleWithoutDataTakesTheRoots() {
    #expect(Self.format(["a", "b", "c"], locale: "und") == "a, b, c")
  }

  @Test func partsAlternateElementsAndLiterals() {
    let parts = ListFormat(locale: "en", type: .conjunction, style: .long)
      .parts(of: ["a", "b", "c"])
    #expect(
      parts == [
        ListFormatPart(type: .element, value: "a"),
        ListFormatPart(type: .literal, value: ", "),
        ListFormatPart(type: .element, value: "b"),
        ListFormatPart(type: .literal, value: ", and "),
        ListFormatPart(type: .element, value: "c"),
      ])
  }

  @Test func anElementThatLooksLikeAPlaceholderStaysAsItIs() {
    #expect(Self.format(["{1}", "{0}"]) == "{1} and {0}")
  }
}
