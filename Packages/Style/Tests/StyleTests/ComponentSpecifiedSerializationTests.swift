import CSSParser
import Style
import Testing

/// Specified values written from a declaration's component values, for the values whose parsed
/// form loses what CSSOM writes.
struct ComponentSpecifiedSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)
  }

  @Test func namedColorsKeepTheirKeywordInLowercase() {
    #expect(serialized("background-color: Teal") == ["teal"])
    #expect(serialized("background-color: currentColor") == ["currentcolor"])
  }

  @Test func otherColorsAreWrittenAsTheirDeclaredValue() {
    #expect(serialized("background-color: #00FF00") == ["rgb(0, 255, 0)"])
    #expect(serialized("background-color: rgb(100%, 100%, 0%)") == ["rgb(255, 255, 0)"])
  }

  @Test func eachSideOfAShorthandIsWrittenFromItsComponent() {
    #expect(serialized("border-block-color: #234") == ["rgb(34, 51, 68)", "rgb(34, 51, 68)"])
    #expect(serialized("inset-block: calc(10px - 0.5em) -20%") == ["calc(-0.5em + 10px)", "-20%"])
    #expect(serialized("margin: 1px 2PX 3px") == ["1px", "2px", "3px", "2px"])
  }

  @Test func gridTemplatesDropEmptyLineNames() {
    #expect(
      serialized("grid-template-columns: [] 1PX [a] repeat(1, [] 2fr [])") == [
        "1px [a] repeat(1, 2fr)"
      ])
    #expect(serialized("grid-template-rows: repeat(AUTO-FIT, 5%)") == ["repeat(auto-fit, 5%)"])
    #expect(serialized("grid-template-areas: \"a ...\" \"b  c\"") == ["\"a .\" \"b c\""])
  }

  @Test func gridTemplateShorthandsWriteASumOfUnitsAsCalc() {
    let value = "fit-content(calc(10PX - 0.5em)) / minmax(calc(50% + 1in), 1fr)"
    #expect(
      serialized("grid-template: \(value)") == [
        "fit-content(calc(-0.5em + 10px))", "minmax(calc(50% + 96px), 1fr)", "none",
      ])
  }

  @Test func aGridTemplateWithACalcOfOneValueKeepsItsText() {
    #expect(serialized("grid-template: calc(100% - 10px) / calc(10px)") == nil)
    #expect(serialized("grid-template-columns: fit-content(calc(10px))") == nil)
  }

  @Test func shadowsAreColorThenLengthsThenInset() {
    #expect(serialized("box-shadow: inset 4px -4px 0 green") == ["green 4px -4px 0px inset"])
    #expect(
      serialized("box-shadow: inset 1px -2px, -3px 4px red") == ["1px -2px inset, red -3px 4px"])
    #expect(serialized("box-shadow: NONE") == ["none"])
  }

  @Test func countersLeftWithoutAValueGetTheirDefault() {
    #expect(serialized("counter-increment: first -1 second") == ["first -1 second 1"])
    #expect(
      serialized("counter-reset: chapter reversed(chapter)") == ["chapter 0 reversed(chapter)"])
    #expect(serialized("counter-set: none") == ["none"])
  }

  @Test func backgroundPositionsAreHorizontalThenVertical() {
    #expect(serialized("background-position: top 17px right 18px") == ["right 18px", "top 17px"])
    #expect(serialized("background-position: bottom") == ["center", "bottom"])
    #expect(serialized("background-position: left") == ["left", "center"])
    #expect(serialized("background-position: center right 7%") == ["right 7%", "center"])
    #expect(serialized("background-position: 5% top, 0 1px") == ["5%, 0px", "top, 1px"])
    #expect(serialized("background-position-x: right 10px, center") == ["right 10px, center"])
    #expect(
      SpecifiedValueSerialization.shorthandValue(
        of: "background-position",
        longhands: ["background-position-x": "5%, 0px", "background-position-y": "top"])
        == "5% top, 0px top")
  }

  @Test func backgroundSizesWriteAutoOnceItIsImplied() {
    #expect(serialized("background-size: 1px") == ["1px auto"])
    #expect(serialized("background-size: auto auto, cover") == ["auto, cover"])
    #expect(serialized("background-size: auto 4%") == ["auto 4%"])
  }

  @Test func backgroundRepeatsAreTheirShortestForm() {
    #expect(serialized("background-repeat: round round") == ["round"])
    #expect(serialized("background-repeat: repeat no-repeat") == ["repeat-x"])
    #expect(serialized("background-repeat: space repeat, repeat-y") == ["space repeat, repeat-y"])
  }

  @Test func backgroundClipsPutBorderAreaBeforeText() {
    #expect(serialized("background-clip: text border-area") == ["border-area text"])
    #expect(serialized("background-clip: Text, Content-Box") == ["text, content-box"])
  }

  @Test func alignmentKeywordsAreWrittenAsTheirShortestForm() {
    #expect(serialized("justify-items: first baseline") == ["baseline"])
    #expect(serialized("justify-items: right LEGACY") == ["legacy right"])
    #expect(serialized("justify-self: left") == ["left"])
    #expect(serialized("align-self: unsafe center") == ["unsafe center"])
  }

  @Test func placeShorthandsSplitBetweenTheirLonghands() {
    #expect(serialized("place-self: last baseline") == ["last baseline", "last baseline"])
    #expect(serialized("place-items: first baseline right legacy") == ["baseline", "legacy right"])
    #expect(serialized("place-content: safe flex-start") == ["safe flex-start", "safe flex-start"])
    #expect(serialized("place-content: first baseline") == ["baseline", "start"])
  }

  @Test func textDecorationLinesAreInTheGrammarsOrder() {
    #expect(
      serialized("text-decoration-line: blink overline UNDERLINE")
        == ["underline overline blink"])
  }

  @Test func textDecorationSetsEachLonghandFromItsPart() {
    #expect(
      serialized("text-decoration: overline green from-font")
        == ["overline", "from-font", "solid", "green"])
    #expect(serialized("text-decoration: dotted") == ["none", "auto", "dotted", "currentcolor"])
    let longhands = [
      "text-decoration-line": "overline", "text-decoration-thickness": "from-font",
      "text-decoration-style": "solid", "text-decoration-color": "green",
    ]

    #expect(
      SpecifiedValueSerialization.shorthandValue(of: "text-decoration", longhands: longhands)
        == "overline from-font green")
  }

  @Test func colorSchemeWritesOnlyLast() {
    #expect(serialized("color-scheme: only LIGHT purple") == ["light purple only"])
  }

  @Test func objectPositionIsAPosition() {
    #expect(serialized("object-position: bottom 10% right 20%") == ["right 20% bottom 10%"])
    #expect(serialized("object-position: top 20px x-end 10px") == ["x-end 10px top 20px"])
  }

  @Test func borderRadiusSpreadsEachListOverTheCorners() {
    #expect(
      serialized("border-radius: 10px 20px / 15px")
        == ["10px 15px", "20px 15px", "10px 15px", "20px 15px"])
    #expect(
      SpecifiedValueSerialization.shorthandValue(
        of: "border-radius",
        longhands: [
          "border-top-left-radius": "1px", "border-top-right-radius": "1px 2%",
          "border-bottom-right-radius": "1px", "border-bottom-left-radius": "2% 2%",
        ]) == "1px 1px 1px 2% / 1px 2%")
  }

  @Test func verticalAlignSetsSourceThenAlignmentThenShift() {
    #expect(serialized("vertical-align: 0") == ["auto", "baseline", "0px"])
    #expect(serialized("vertical-align: last baseline sub") == ["last", "baseline", "sub"])
    #expect(serialized("vertical-align: text-top FIRST 10%") == ["first", "text-top", "10%"])
    #expect(
      serialized("vertical-align: calc(20% - 10px)") == ["auto", "baseline", "calc(20% - 10px)"])
  }

  @Test func verticalAlignLeavesOutLonghandsAtTheirInitialValues() {
    let longhands = ["baseline-source": "auto", "alignment-baseline": "baseline"]
    #expect(
      SpecifiedValueSerialization.shorthandValue(
        of: "vertical-align", longhands: longhands.merging(["baseline-shift": "0px"]) { $1 })
        == "baseline")
    #expect(
      SpecifiedValueSerialization.shorthandValue(
        of: "vertical-align",
        longhands: [
          "baseline-source": "last", "alignment-baseline": "middle", "baseline-shift": "1em",
        ])
        == "last middle 1em")
  }

  @Test func backgroundSetsEachLayersPartsAndTheFinalColor() {
    #expect(
      serialized("background: url(a.png) top left / 10px no-repeat, Red content-box")
        == [
          "red", #"url("a.png"), none"#, "left, 0%", "top, 0%", "10px auto, auto",
          "no-repeat, repeat", "scroll, scroll", "padding-box, content-box",
          "border-box, content-box",
        ])
  }

  @Test func backgroundIsWrittenFromItsLonghandsWithoutInitialParts() {
    let names = [
      "background-color", "background-image", "background-position-x",
      "background-position-y", "background-size", "background-repeat",
      "background-attachment", "background-origin", "background-clip",
    ]
    func shorthand(_ values: [String]) -> String? {
      SpecifiedValueSerialization.shorthandValue(
        of: "background", longhands: Dictionary(uniqueKeysWithValues: zip(names, values)))
    }
    let initial = [
      "transparent", "none", "0%", "0%", "auto", "repeat", "scroll", "padding-box", "border-box",
    ]
    #expect(shorthand(initial) == "none")
    var sized = initial
    sized[4] = "contain"
    #expect(shorthand(sized) == "0% 0% / contain")
    var edge = initial
    edge[2] = "right 10px"
    edge[0] = "white"
    #expect(shorthand(edge) == "right 10px top 0% white")
  }

  @Test func aValueWithAFunctionThisCannotWriteHasNoSerialization() {
    #expect(serialized("width: fit-content(10%)") == nil)
  }
}
