import PageStyle
import ScriptEngineInterface
import Testing

/// `element.style` and `CSS.supports()` as a page's scripts see them.
struct PageStyleDeclarationsTests {
  private let declarations = PageStyleDeclarations()

  @Test func aLaterDeclarationReplacesAnEarlierOneUnlessOnlyThatIsImportant() {
    #expect(
      declarations.declarations(in: "color: red; color: lime; width: 1px !important; width: 2px")
        == [
          StyleDeclaration(property: "color", value: "lime"),
          StyleDeclaration(property: "width", value: "1px", isImportant: true),
        ])
  }

  @Test func settingAnInvalidValueGivesNothing() {
    #expect(declarations.declarations(setting: "width", to: "red") == nil)
    #expect(
      declarations.declarations(setting: "width", to: " 10px ")
        == [StyleDeclaration(property: "width", value: "10px")])
  }

  @Test func aShorthandIsWrittenBackWhileItsLonghandsKeepItsValue() {
    let set = declarations.declarations(in: "margin: 1px 2px")
    #expect(declarations.longhands(of: "margin").count == 4)
    #expect(declarations.value(of: "margin", in: set) == "1px 2px")
  }

  @Test func supportsDeclarationsAndConditions() {
    #expect(declarations.supports(property: "display", value: "grid"))
    #expect(!declarations.supports(property: "display", value: "nonsense"))
    #expect(declarations.supports(condition: "display: grid"))
    #expect(declarations.supports(condition: "(display: grid) and (color: red)"))
  }
}
