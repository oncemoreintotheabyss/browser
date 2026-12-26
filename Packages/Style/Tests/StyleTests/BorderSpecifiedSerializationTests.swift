import CSSParser
import Style
import Testing

/// `border` and its sides, written into their longhands and back, as CSSOM writes them.
struct BorderSpecifiedSerializationTests {
  private func serialized(_ text: String) -> [String]? {
    var parser = CSSSyntaxParser(text)
    let declaration = parser.parseDeclarationList()[0]
    return ComponentSpecifiedSerialization.longhandValues(
      of: declaration.name, value: declaration.value)
  }

  private func shorthand(_ name: String, _ longhands: [String: String]) -> String? {
    SpecifiedValueSerialization.shorthandValue(of: name, longhands: longhands)
  }

  private func side(_ name: String, width: String, style: String, color: String)
    -> [String: String]
  {
    ["\(name)-width": width, "\(name)-style": style, "\(name)-color": color]
  }

  @Test func aSideSetsWidthStyleAndColorWithTheRestInitial() {
    #expect(serialized("border-top: thin") == ["thin", "none", "currentcolor"])
    #expect(serialized("border-bottom: Green") == ["medium", "none", "green"])
    #expect(serialized("border-left: 1PX DOTTED #f00") == ["1px", "dotted", "rgb(255, 0, 0)"])
    #expect(
      serialized("border-block-end: calc(10px - 0.5em) dotted red")
        == ["calc(-0.5em + 10px)", "dotted", "red"])
  }

  @Test func borderSetsTheSameLineOnEverySide() {
    let line = ["5px", "dotted", "blue"]
    #expect(serialized("border: blue 5px dotted") == line + line + line + line)
    let double = ["medium", "double", "currentcolor"]
    #expect(serialized("border-inline: double") == double + double)
  }

  @Test func aSideIsWrittenWidthStyleColorLeavingOutInitialValues() {
    #expect(
      shorthand(
        "border-top", side("border-top", width: "thin", style: "none", color: "currentcolor"))
        == "thin")
    #expect(
      shorthand(
        "border-block-start",
        side("border-block-start", width: "thin", style: "double", color: "green"))
        == "thin double green")
    #expect(
      shorthand(
        "border-right", side("border-right", width: "medium", style: "none", color: "currentcolor"))
        == "none")
  }

  @Test func borderIsWrittenOnlyWhenEverySideHasTheSameLine() {
    let sides = ["top", "right", "bottom", "left"]
    var longhands: [String: String] = [:]
    for name in sides {
      longhands.merge(side("border-\(name)", width: "1px", style: "solid", color: "red")) { $1 }
    }
    #expect(shorthand("border", longhands) == "1px solid red")
    longhands["border-left-style"] = "dashed"
    #expect(shorthand("border", longhands) == "")
  }
}
