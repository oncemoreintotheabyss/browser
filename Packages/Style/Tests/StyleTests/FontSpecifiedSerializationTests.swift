import CSSParser
import Style
import Testing

/// The font properties' specified values as CSSOM writes them for `element.style`, and the
/// `font` shorthand's longhands.
struct FontSpecifiedSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return FontSpecifiedSerialization.longhandValues(
      of: declaration.name.lowercased(), value: declaration.value)
  }

  @Test func weightKeepsItsKeywordAndSimplifiesMath() {
    #expect(serialized("font-weight: BOLD") == ["bold"])
    #expect(serialized("font-weight: 150.25") == ["150.25"])
    #expect(serialized("font-weight: calc(100 + 100)") == ["calc(200)"])
  }

  @Test func widthKeepsItsKeywordOrPercentage() {
    #expect(serialized("font-stretch: Condensed") == ["condensed"])
    #expect(serialized("font-width: 234.5%") == ["234.5%"])
    #expect(serialized("font-width: calc(100% + 100%)") == ["calc(200%)"])
  }

  @Test func styleKeepsTheAngleAsWritten() {
    #expect(serialized("font-style: oblique") == ["oblique"])
    #expect(serialized("font-style: oblique 10grad") == ["oblique 10grad"])
    #expect(serialized("font-style: oblique 0deg") == ["normal"])
    #expect(serialized("font-style: oblique calc(30deg * 2)") == ["oblique calc(60deg)"])
  }

  @Test func familiesAreGenericKeywordsOrNamesAsCSSOMWritesThem() {
    #expect(serialized("font-family: Sans-Serif") == ["sans-serif"])
    #expect(
      serialized("font-family: \"New Century Schoolbook\", serif") == [
        "New Century Schoolbook, serif"
      ])
    #expect(serialized("font-family: '21st Century', fantasy") == ["\"21st Century\", fantasy"])
    #expect(serialized("font-family: \"Serif\"") == ["\"Serif\""])
    #expect(serialized("font-family: FB   Armada, UI-Serif") == ["FB Armada, ui-serif"])
  }

  @Test func featureSettingsAreInCanonicalForm() {
    #expect(
      serialized("font-feature-settings: 'dlig' 1, \"smcp\" on, \"liga\" off") == [
        "\"dlig\", \"smcp\", \"liga\" 0"
      ])
    #expect(serialized("font-feature-settings: \"swsh\" 2") == ["\"swsh\" 2"])
    #expect(serialized("font-feature-settings: \"liga\" calc(2)") == nil)
  }

  @Test func sizeAndLineHeightSimplifyMath() {
    #expect(serialized("font-size: calc(30% - 40px)") == ["calc(30% - 40px)"])
    #expect(serialized("line-height: calc(120% + 1.2em)") == ["calc(120% + 1.2em)"])
    #expect(serialized("line-height: 1.20") == ["1.2"])
  }

  @Test func fontSetsEveryLonghandTheOnesLeftOutToNormal() throws {
    let values = try #require(serialized("font: normal italic bold 10px/1.2 serif"))

    #expect(values.count == 12)
    #expect(Array(values[0..<7]) == ["italic", "normal", "bold", "normal", "10px", "1.2", "serif"])
    #expect(values[7...].allSatisfy { $0 == "normal" })
  }

  @Test func systemFontsAndInvalidValuesHaveNoSerializationHere() {
    #expect(serialized("font: caption") == nil)
    #expect(serialized("font: 10px") == nil)
    #expect(serialized("font-weight: var(--weight)") == nil)
  }

  @Test func fontIsWrittenFromItsLonghands() throws {
    let values = try #require(serialized("font: oblique small-caps 900 condensed 20%/normal Menu"))
    let names = [
      "font-style", "font-variant-caps", "font-weight", "font-stretch", "font-size",
      "line-height", "font-family", "font-variant-east-asian", "font-variant-emoji",
      "font-variant-ligatures", "font-variant-numeric", "font-variant-position",
    ]
    let longhands = Dictionary(uniqueKeysWithValues: zip(names, values))

    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "font", longhands: longhands)
        == "oblique small-caps 900 condensed 20% Menu")
  }

  @Test func fontIsEmptyWhenALonghandIsOutsideItsGrammar() {
    var longhands = [
      "font-style": "normal", "font-variant-caps": "normal", "font-weight": "normal",
      "font-stretch": "50%", "font-size": "10px", "line-height": "calc(1.2em)",
      "font-family": "serif", "font-variant-east-asian": "normal", "font-variant-emoji": "normal",
      "font-variant-ligatures": "normal", "font-variant-numeric": "normal",
      "font-variant-position": "normal",
    ]

    #expect(SpecifiedValueSerialization.shorthandValue(of: "font", longhands: longhands) == "")
    longhands["font-stretch"] = "normal"
    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "font", longhands: longhands)
        == "10px / calc(1.2em) serif")
    longhands["font-variant-numeric"] = "ordinal"
    #expect(SpecifiedValueSerialization.shorthandValue(of: "font", longhands: longhands) == "")
  }
}
