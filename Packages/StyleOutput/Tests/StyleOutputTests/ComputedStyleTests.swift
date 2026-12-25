import StyleOutput
import Testing

@Suite struct ComputedStyleTests {
  @Test func startsWithInitialValues() {
    let style = ComputedStyle()

    #expect(style.display == .inline)
    #expect(style.position == .static)
    #expect(style.width == .auto)
    #expect(style.minWidth == .auto)
    #expect(style.maxWidth == .none)
    #expect(style.marginTop == .zero)
    #expect(style.paddingTop == .zero)
    #expect(style.borderTopWidth == 0)
    #expect(style.borderTopStyle == .none)
    #expect(style.borderTopColor == .currentColor)
    #expect(style.backgroundColor == .transparent)
    #expect(style.color == .black)
    #expect(style.fontSize == 16)
    #expect(style.fontWeight == 400)
    #expect(style.lineHeight == .normal)
    #expect(style.zIndex == .auto)
    #expect(style.scale == .none)
    #expect(style.transform.isEmpty)
    #expect(style.transitionDelay == [0])
    #expect(style.orphans == 2)
    #expect(style.widows == 2)
    #expect(style.animationDuration == [0])
    #expect(style.animationTimingFunction == [.ease])
    #expect(style.transitionTimingFunction == [.ease])
    #expect(style == .initial)
  }

  @Test func changingACopyLeavesTheOriginalAlone() {
    let original = ComputedStyle()
    var copy = original

    copy.marginTop = .length(pixels: 10)
    copy.fontSize = 20

    #expect(original.marginTop == .zero)
    #expect(original.fontSize == 16)
    #expect(copy.marginTop == .length(pixels: 10))
    #expect(copy.fontSize == 20)
    #expect(copy != original)
  }

  @Test func stylesWithTheSameValuesAreEqualAndHashAlike() {
    var first = ComputedStyle()
    var second = ComputedStyle()

    first.display = .block
    second.display = .block

    #expect(first == second)
    #expect(first.hashValue == second.hashValue)
  }

  @Test func inheritingCopiesInheritedPropertiesOnly() {
    var parent = ComputedStyle()
    parent.color = AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1)
    parent.fontSize = 24
    parent.display = .block
    parent.marginTop = .length(pixels: 10)

    let child = ComputedStyle(inheritingFrom: parent)

    #expect(child.color == parent.color)
    #expect(child.fontSize == 24)
    #expect(child.display == .inline)
    #expect(child.marginTop == .zero)
  }

  @Test func resolvesLengthsAndPercentages() {
    #expect(LengthPercentage.length(pixels: 12).resolved(against: 200) == 12)
    #expect(LengthPercentage.percentage(percent: 25).resolved(against: 200) == 50)
    #expect(LengthPercentage.calculation(pixels: 10, percent: 50).resolved(against: 200) == 110)
    #expect(!LengthPercentage.length(pixels: 12).hasPercentage)
    #expect(LengthPercentage.calculation(pixels: 10, percent: 0).hasPercentage)
  }

  @Test func resolvesLineHeight() {
    #expect(LineHeight.normal.resolved(fontSize: 20) == nil)
    #expect(LineHeight.number(1.5).resolved(fontSize: 20) == 30)
    #expect(LineHeight.length(pixels: 18).resolved(fontSize: 20) == 18)
  }

  @Test func resolvesCurrentColor() {
    let red = AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1)

    #expect(StyleColor.currentColor.resolved(currentColor: red) == red)
    #expect(StyleColor.transparent.resolved(currentColor: red) == .transparent)
  }

  @Test func everyDisplayKeywordNamesItsOwnValue() {
    for entry in Display.keywords {
      #expect(Display(keyword: entry.keyword) == entry.display)
      #expect(entry.display.keyword == entry.keyword)
    }
    #expect(Display.keywords.map(\.keyword) == Display.keywords.map(\.keyword).sorted())
    #expect(Display(keyword: "flow") == nil)
    #expect(Display.box(outside: .block, inside: .flex, isListItem: true).keyword == nil)
  }

  @Test func rubyAndRunInHaveTheirShortestSpellings() {
    #expect(Display(keyword: "ruby") == .box(outside: .inline, inside: .ruby, isListItem: false))
    #expect(Display(keyword: "run-in") == .box(outside: .runIn, inside: .flow, isListItem: false))
    #expect(
      Display(keyword: "run-in flow-root list-item")
        == .box(outside: .runIn, inside: .flowRoot, isListItem: true))
    #expect(Display(keyword: "ruby-text-container") == .layoutInternal(.rubyTextContainer))
  }
}
