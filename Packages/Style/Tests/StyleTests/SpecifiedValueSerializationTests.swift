import CSSParser
import Style
import Testing

/// Specified values as CSSOM's "serialize a CSS value" writes them, for the values that have a
/// serialization here, and the `flex` and `flex-flow` shorthands from their longhands.
struct SpecifiedValueSerializationTests {
  private func serialized(_ text: String) -> [String?] {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return DeclarationParser.parse(declaration).map {
      SpecifiedValueSerialization.value(of: $0.value)
    }
  }

  @Test func numbersAreWrittenWithoutExponentsOrExtraDigits() {
    #expect(serialized("flex-grow: 23.4e5") == ["2340000"])
    #expect(serialized("flex-grow: .0") == ["0"])
    #expect(serialized("flex-grow: 1.50") == ["1.5"])
  }

  @Test func integersAreWrittenAsIntegers() {
    #expect(serialized("order: +3") == ["3"])
  }

  @Test func keywordsAreLowercase() {
    #expect(serialized("flex-direction: COLUMN") == ["column"])
  }

  @Test func lengthsInOneUnitKeepTheirUnit() {
    #expect(serialized("flex-basis: 2.50EM") == ["2.5em"])
    #expect(serialized("flex-basis: 0") == ["0px"])
    #expect(serialized("flex-basis: 7%") == ["7%"])
  }

  @Test func displayIsItsShortestSpelling() {
    #expect(serialized("display: flow") == ["block"])
    #expect(serialized("display: inline flow-root") == ["inline-block"])
    #expect(serialized("display: list-item block flow-root") == ["flow-root list-item"])
    #expect(serialized("display: flow list-item inline") == ["inline list-item"])
  }

  @Test func cssWideKeywordsAreThemselves() {
    #expect(serialized("flex-grow: INHERIT") == ["inherit"])
  }

  @Test func aSumOfUnitsIsACalcButOtherCalculationsHaveNoSerializationHere() {
    #expect(serialized("flex-basis: calc(10px + 5%)") == ["calc(5% + 10px)"])
    #expect(serialized("flex-basis: min(10px, 5%)") == [nil])
  }

  @Test func flexIsItsThreeLonghands() {
    let longhands = ["flex-grow": "2", "flex-shrink": "3", "flex-basis": "0px"]

    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "flex", longhands: longhands) == "2 3 0px")
  }

  @Test func flexFlowLeavesOutInitialValues() {
    func flexFlow(_ direction: String, _ wrap: String) -> String? {
      SpecifiedValueSerialization.shorthandValue(
        of: "flex-flow", longhands: ["flex-direction": direction, "flex-wrap": wrap])
    }

    #expect(flexFlow("column", "nowrap") == "column")
    #expect(flexFlow("row", "wrap") == "wrap")
    #expect(flexFlow("row", "nowrap") == "row")
    #expect(flexFlow("row-reverse", "wrap") == "row-reverse wrap")
  }

  @Test func whiteSpaceTrimIsItsKeywordsInOrder() {
    #expect(
      serialized("white-space-trim: discard-inner discard-before")
        == ["discard-before discard-inner"])
  }

  @Test func whiteSpaceIsItsKeywordOrItsLonghandsThatAreNotInitial() {
    func whiteSpace(_ text: String) -> String? {
      let names = ["white-space-collapse", "text-wrap-mode", "white-space-trim"]
      let values = serialized("white-space: \(text)").map { $0 ?? "" }
      return SpecifiedValueSerialization.shorthandValue(
        of: "white-space", longhands: Dictionary(uniqueKeysWithValues: zip(names, values)))
    }

    #expect(whiteSpace("wrap collapse") == "normal")
    #expect(whiteSpace("nowrap preserve") == "pre")
    #expect(whiteSpace("nowrap preserve-breaks") == "preserve-breaks nowrap")
    #expect(whiteSpace("discard-after nowrap") == "nowrap discard-after")
  }

  @Test func textWrapLeavesOutInitialValues() {
    func textWrap(_ text: String) -> String? {
      let values = serialized("text-wrap: \(text)").map { $0 ?? "" }
      return SpecifiedValueSerialization.shorthandValue(
        of: "text-wrap",
        longhands: ["text-wrap-mode": values[0], "text-wrap-style": values[1]])
    }

    #expect(textWrap("auto") == "wrap")
    #expect(textWrap("balance wrap") == "balance")
    #expect(textWrap("stable nowrap") == "nowrap stable")
  }

  @Test func marginLeavesOutTheSidesThatCopyAnother() {
    let longhands = [
      "margin-top": "1px", "margin-right": "2px", "margin-bottom": "3px", "margin-left": "2px",
    ]

    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "margin", longhands: longhands)
        == "1px 2px 3px")
  }

  @Test func gapOfTwoEqualGapsIsOneValue() {
    let longhands = ["row-gap": "10px", "column-gap": "10px"]

    #expect(SpecifiedValueSerialization.shorthandValue(of: "gap", longhands: longhands) == "10px")
  }

  @Test func marginBlockIsStartThenEnd() {
    let longhands = ["margin-block-start": "1px", "margin-block-end": "auto"]

    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "margin-block", longhands: longhands)
        == "1px auto")
  }

  @Test func fontVariantWritesItsLonghandsThatAreNotNormalInGrammarOrder() {
    #expect(
      serialized("font-variant: sub ruby small-caps slashed-zero no-contextual")
        == ["no-contextual", "small-caps", "slashed-zero", "ruby", "sub", "normal"])
    let longhands = Dictionary(
      uniqueKeysWithValues: zip(
        [
          "font-variant-ligatures", "font-variant-caps", "font-variant-numeric",
          "font-variant-east-asian", "font-variant-position", "font-variant-emoji",
        ],
        ["no-contextual", "small-caps", "slashed-zero", "ruby", "sub", "normal"]))

    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "font-variant", longhands: longhands)
        == "no-contextual small-caps slashed-zero ruby sub")
  }

  @Test func fontVariantOfNoneBesideAnotherValueIsEmpty() {
    var longhands = [
      "font-variant-ligatures": "none", "font-variant-caps": "normal",
      "font-variant-numeric": "normal", "font-variant-east-asian": "normal",
      "font-variant-position": "normal", "font-variant-emoji": "normal",
    ]
    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "font-variant", longhands: longhands)
        == "none")
    longhands["font-variant-caps"] = "small-caps"
    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "font-variant", longhands: longhands) == "")
  }

  @Test func aShorthandWithALonghandMissingHasNoValue() {
    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "flex", longhands: ["flex-grow": "2"]) == nil)
  }
}
